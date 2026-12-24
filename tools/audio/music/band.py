"""Score paper and mixing desk: notes go in by bar and beat, a finished stereo master comes out."""
import re

import numpy as np

from dsp import *
from .instruments import hz

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUALITIES = {
    "": (0, 4, 7), "m": (0, 3, 7), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10),
    "maj7": (0, 4, 7, 11), "9": (0, 4, 7, 10, 2), "m9": (0, 3, 7, 10, 2), "maj9": (0, 4, 7, 11, 2), "m11": (0, 3, 7, 10, 2, 5),
    "13": (0, 4, 10, 2, 9), "69": (0, 4, 7, 9, 2), "sus": (0, 5, 7, 10), "9sus": (0, 5, 7, 10, 2), "7b9": (0, 4, 7, 10, 1),
    "7#5": (0, 4, 8, 10), "m7b5": (0, 3, 6, 10), "dim7": (0, 3, 6, 9), "maj7#11": (0, 4, 7, 11, 6), "add9": (0, 4, 7, 2),
    "madd9": (0, 3, 7, 2), "mmaj7": (0, 3, 7, 11), "5": (0, 7), "sus2": (0, 2, 7), "7alt": (0, 4, 10, 3, 8), "maj13": (0, 4, 11, 2, 9),
}


def pitch(name):
    """'F#4' -> 66."""
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]*)(-?\d)", name).groups()
    return NAMES[letter] + sign.count("#") - sign.count("b") + 12 * (int(octave) + 1)


def parse_chord(symbol):
    """'Bbmaj7/D' -> (bass pitch class, root, pitch classes)."""
    head, _, slash = symbol.partition("/")
    letter, sign, quality = re.fullmatch(r"([A-G])([#b]?)(.*)", head).groups()
    of = lambda l, s: (NAMES[l] + s.count("#") - s.count("b")) % 12
    root = of(letter, sign)
    bass = of(slash[0], slash[1:]) if slash else root
    return bass, root, [(root + i) % 12 for i in QUALITIES[quality]]


def near(pitch_class, centre):
    """The note of this pitch class closest to `centre`."""
    return centre + (pitch_class - centre + 6) % 12 - 6


def voicing(symbol, previous=None, size=4, low=52, high=74, rootless=True):
    """Chord tones in close position, chosen to move as little as possible from the previous chord."""
    bass, root, tones = parse_chord(symbol)
    if rootless and len(tones) > 3:
        tones = [t for t in tones if t != root]
    if len(tones) > size:  # the fifth is the first to go
        tones = [t for t in tones if t != (root + 7) % 12] or tones
    tones = tones[:size]
    best, best_cost = None, 1e9
    centre = (low + high) / 2 if previous is None else sum(previous) / len(previous)
    for start in range(low, high - 5):
        if start % 12 not in tones:
            continue
        notes, n = [start], start
        while len(notes) < min(size, len(tones)):
            n += 1
            if n % 12 in tones and n % 12 not in [x % 12 for x in notes]:
                notes.append(n)
        while len(notes) < size:
            notes.append(notes[len(notes) - len(tones)] + 12)
        if notes[-1] > high:
            continue
        cost = abs(sum(notes) / len(notes) - centre) * .8 + abs(sum(notes) / len(notes) - (low + high) / 2) * .25
        if previous:
            cost += sum(min(abs(a - b) for b in previous) for a in notes) / len(notes)
        if notes[1] - notes[0] == 1:
            cost += 1.5  # a semitone at the bottom is muddy
        if best is None or cost < best_cost:
            best, best_cost = notes, cost
    return best


def line(text):
    """'D5:1 F5:.5 .:.5 A5!:2' -> [(beat, note, length, accent)]; '.' rests, '!' accents, ',' plays softly."""
    out, at = [], 0.0
    for token in text.split():
        if token == "|":
            assert abs(at / BAR[0] - round(at / BAR[0])) < 1e-6, f"bar line at beat {at} in {text[:60]}"
            continue
        name, length = token.rsplit(":", 1)
        length = float(length)
        if name != ".":
            weight = 1.18 if name.endswith("!") else (.72 if name.endswith(",") else 1.0)
            out.append((at, pitch(name.rstrip("!,")), length, weight))
        at += length
    return out


def under(note, symbol, step):
    """The `step`-th chord tone below a melody note, leaving at least a minor third under the tune."""
    tones, n = parse_chord(symbol)[2], note - 2
    while step:
        n -= 1
        if n % 12 in tones:
            step -= 1
    return n


BAR = [4.0]
HELD = [(0, 99, 1)]
HITS = {"X": 1.0, "x": .78, "o": .55, "-": .32}


class Track:
    def __init__(self, song, name, level, pan, reverb, echo, low, high, squash, duck, late, tight, width, tremolo, lift):
        self.song, self.name, self.level, self.pan = song, name, level, pan
        self.reverb, self.echo, self.low, self.high = reverb, echo, low, high
        self.squash, self.duck, self.late, self.tight = squash, duck, late, tight
        self.width, self.tremolo, self.lift = width, tremolo, lift
        self.buffer = np.zeros((song.size, 2))
        self.notes = []
        self.cache = {}

    def play(self, instrument, bar, beat, note, length, velocity=.8, side=None, gate=.94, **options):
        song, r = self.song, self.song.r
        velocity = float(np.clip(velocity * r.uniform(.94, 1.06), .05, 1.15))
        start = song.time(bar, beat)
        end = song.time(bar, beat + length)
        seconds = max(.03, (end - start) * gate)
        key = None
        if instrument.__module__.endswith("instruments") and instrument.__name__ in song.DRUMS:
            key = (instrument.__name__, note, round(velocity * 8), int(r.integers(5)), round(seconds, 2) if instrument.__name__ in ("scraper", "brush_sweep") else 0)
        if key is None or key not in self.cache:
            x = instrument(r, note, seconds, velocity, **options)
            if key:
                self.cache[key] = x
        else:
            x = self.cache[key]
        at = max(0.0, start + self.late + r.normal(0, self.tight))
        position = self.pan if side is None else side
        song.lay(self.buffer, pan(x, position) if x.ndim == 1 else x, at)
        if key is None:
            self.notes.append((bar * song.beats + beat, note, length))
        return self

    def melody(self, instrument, bar, text, velocity=.8, shift=0, **options):
        for beat, note, length, weight in line(text):
            self.play(instrument, bar, beat, note + shift, length, velocity * weight, **options)
        return self

    def section(self, instruments, bar, text, velocity=.8, sides=None, shift=0, **options):
        """A block of horns: the first plays the tune, the others take chord tones beneath it."""
        for beat, note, length, weight in line(text):
            symbol, note = self.song.chord_at(bar, beat), note + shift
            for k, instrument in enumerate(instruments):
                n = note if k == 0 else under(note, symbol, k)
                self.play(instrument, bar, beat, n, length, velocity * weight * (1 if k == 0 else .82),
                          side=None if sides is None else sides[k % len(sides)], **options)
        return self

    def drum(self, instrument, bars, pattern, note=60, velocity=.9, step=.25, **options):
        """Repeats a step pattern over every bar in `bars`. A pattern may span several bars."""
        steps = pattern.replace("|", "").replace(" ", "")
        per_bar = round(self.song.beats / step)
        span = len(steps) // per_bar
        assert len(steps) == span * per_bar, f"{self.name}: {len(steps)} steps"
        for k, bar in enumerate(bars):
            offset = k % span * per_bar
            for i in range(per_bar):
                hit = steps[offset + i]
                if hit != ".":
                    self.play(instrument, bar, i * step, note, step, velocity * HITS[hit], **options)
        return self


class Song:
    DRUMS = {"kick", "kick_deep", "kick_tight", "snare", "rim", "clap", "hat", "hat_open", "ride", "crash", "shaker", "tambourine",
             "brush_tap", "conga", "conga_slap", "conga_mute", "timbale", "big_drum", "tom", "clave", "cowbell", "scraper", "brush_sweep"}

    def __init__(self, title, bpm, bars, beats=4, swing=0.0, grid=.5, seed=1, tail=5.0, loop=False):
        self.title, self.bpm, self.bars, self.beats = title, bpm, bars, beats
        self.swing, self.grid, self.loop = swing, grid, loop
        self.r = np.random.default_rng(seed)
        self.length = count(bars * beats * 60 / bpm)
        self.size = self.length if loop else self.length + count(tail)
        self.tracks, self.harmony = {}, {}
        self.room = room_ir(np.random.default_rng(seed + 1), 1.8, 4500, 1400, .018, 8, .05, 180)
        self.echo = None
        self.fade_out = 0.0
        BAR[0] = float(beats)

    def changes(self, bar, symbols):
        """Writes the harmony on the score so that parts, and the check for clashes, can read it back."""
        for k, group in enumerate(symbols.split("|")):
            self.harmony[bar + k] = group.split()
        return symbols

    def chord_at(self, bar, beat=0.0):
        bar, beat = bar + int(beat // self.beats), beat % self.beats
        names = self.harmony[bar]
        return names[min(int(beat / (self.beats / len(names))), len(names) - 1)]

    def clashes(self, names):
        """Long or accented melody notes a semitone above a chord tone: the ones that sound like mistakes."""
        found = []
        for name in names:
            for at, note, length in self.tracks[name].notes:
                bar, beat = int(at // self.beats), at % self.beats
                if bar not in self.harmony or (length < .75 and beat % 1):
                    continue
                symbol = self.chord_at(bar, beat)
                bass, root, tones = parse_chord(symbol)
                if note % 12 in tones or note % 12 == bass:
                    continue
                if (note - 1) % 12 in tones or (length >= 1 and (note + 1) % 12 in tones and (note + 1) % 12 != root):
                    found.append(f"{name} bar {bar + 1} beat {beat + 1:g}: {note} over {symbol}")
        return found

    def bass(self, track, instrument, bar, bars, cells, centre=36, velocity=.85, **options):
        """Bass figures by chord degree: each cell is [(beat, degree, length, weight)], with degrees r, 3, 5, 7, 8 (octave)
        or 'a' (a semitone into the next root). Cells take turns bar by bar; a bar with two chords plays half a cell each."""
        for k in range(bars):
            names = self.harmony[bar + k]
            span = self.beats / len(names)
            for j, name in enumerate(names):
                bass, root, tones = parse_chord(name)
                low = near(bass, centre)
                after = self.chord_at(bar + k + (1 if j == len(names) - 1 else 0), 0) if j == len(names) - 1 and bar + k + 1 in self.harmony else names[min(j + 1, len(names) - 1)]
                goal = near(parse_chord(after)[0], centre)
                third = low + (tones[1] - root) % 12 if len(tones) > 1 else low + 7
                fifth = next((t for t in tones if (t - root) % 12 in (6, 7, 8)), (root + 7) % 12)
                seventh = next((t for t in tones if (t - root) % 12 in (9, 10, 11)), root)
                notes = {"r": low, "8": low + 12, "3": third, "5": low + (fifth - low) % 12, "5-": low + (fifth - low) % 12 - 12,
                         "7": low + (seventh - low) % 12, "7-": low + (seventh - low) % 12 - 12, "a": goal + (1 if goal < low else -1)}
                for beat, degree, length, weight in cells[k % len(cells)]:
                    if beat < span:
                        track.play(instrument, bar + k, j * span + beat, notes[degree], min(length, span - beat), velocity * weight, **options)
        return self

    def time(self, bar, beat):
        """Seconds at a musical position; swing pushes every second grid step late."""
        at = bar * self.beats + beat
        cell = self.grid * 2
        inside = at % cell / cell
        split = .5 + self.swing * .5 * .667
        warped = inside / .5 * split if inside < .5 else split + (inside - .5) / .5 * (1 - split)
        return (at // cell + warped) * cell * 60 / self.bpm

    def lay(self, buffer, x, at):
        ring_add(buffer, x, at) if self.loop else add(buffer, x, at)

    def track(self, name, level, pan=0.0, reverb=0.0, echo=0.0, low=None, high=None, squash=None, duck=0.0, late=0.0,
              tight=.0035, width=1.0, tremolo=0.0, lift=()):
        """`level` is the loudness the finished track should have, in LUFS, before effects sends."""
        self.tracks[name] = Track(self, name, level, pan, reverb, echo, low, high, squash, duck, late, tight, width, tremolo, lift)
        return self.tracks[name]

    def chords(self, track, instrument, bar, symbols, rhythm, size=4, low=52, high=74, velocity=.7, spread=0.0, strum=0.0, **options):
        """Voice-led comping. `symbols` is 'Dm9 | Gm9 C13', one group per bar; `rhythm` lists (beat, length, weight)
        within a chord's own span, or is a function of the span in beats."""
        previous = getattr(track, "last", None)
        if rhythm == HELD:
            return self._held(track, instrument, bar, symbols, size, low, high, velocity, spread, options)
        for k, group in enumerate(symbols.split("|")):
            names = group.split()
            span = self.beats / len(names)
            for j, name in enumerate(names):
                notes = voicing(name, previous, size, low, high)
                previous = notes
                hits = rhythm(span) if callable(rhythm) else rhythm
                for beat, length, weight in hits:
                    if beat >= span:
                        continue
                    for m, note in enumerate(notes):
                        side = None if not spread else (m / (len(notes) - 1) * 2 - 1) * spread
                        track.play(instrument, bar + k, j * span + beat + m * strum, note, min(length, span - beat) if length < 90 else span - beat,
                                   velocity * weight, side=side, **options)
        track.last = previous
        return self

    def _held(self, track, instrument, bar, symbols, size, low, high, velocity, spread, options):
        """Sustained chords; a chord that lasts several bars is played once and held."""
        runs = []
        for k, group in enumerate(symbols.split("|")):
            names = group.split()
            for j, name in enumerate(names):
                beat, length = (bar + k) * self.beats + j * self.beats / len(names), self.beats / len(names)
                if runs and runs[-1][0] == name and runs[-1][2] < self.beats * 2:
                    runs[-1][2] += length
                else:
                    runs.append([name, beat, length])
        for name, beat, length in runs:
            track.last = voicing(name, getattr(track, "last", None), size, low, high)
            for m, note in enumerate(track.last):
                side = None if not spread else (m / (size - 1) * 2 - 1) * spread
                track.play(instrument, int(beat // self.beats), beat % self.beats, note, length, velocity, side=side, **options)
        return self

    # ---- mixing -------------------------------------------------------------------------------------------

    def _finish_track(self, t):
        x = t.buffer
        if not np.any(x):
            return None
        turn = self.length // 2 if self.loop else 0
        if self.loop:  # filters settle on material that is really there before the join
            x = np.concatenate([x[-SR * 2:], x])
        if t.low:
            x = hp(x, t.low)
        if t.high:
            x = lp(x, t.high)
        for f, gain, q in t.lift:
            x = peak(x, f, gain, q)
        if t.squash:
            x = x * db(-18 - loudness(x))
            x = compress(x, -20, t.squash, .012, .14)
        if self.loop:
            x = x[SR * 2:]
        if t.tremolo:
            wave = np.sin(TAU * np.arange(len(x)) / SR * (round(4.1 * len(x) / SR) / (len(x) / SR)))
            x = x * np.stack([1 + t.tremolo * wave, 1 - t.tremolo * wave], 1)
        if t.width != 1.0:
            mid, side = x.mean(axis=1, keepdims=True), (x[:, :1] - x[:, 1:]) / 2 * t.width
            x = np.concatenate([mid + side, mid - side], axis=1)
        return x * db(t.level - loudness(x))

    def _space(self, x, ir):
        return ring_convolve(x, ir) if self.loop else convolve(x, ir)[:len(x)]

    def mix(self, target=-16.0, ceiling=-1.5, tone=(), glue=True):
        done = {name: x for name, t in self.tracks.items() if (x := self._finish_track(t)) is not None}
        key = done.get("kick")
        out = np.zeros((self.size, 2))
        wet_room, wet_echo = np.zeros_like(out), np.zeros_like(out)
        for name, x in done.items():
            t = self.tracks[name]
            if t.duck and key is not None:
                pump = follow(key.mean(axis=1), .002, .12)
                x = x * (1 - t.duck * np.minimum(pump / (np.percentile(pump, 98) + 1e-9), 1))[:, None]
            out += x
            wet_room += x * t.reverb
            wet_echo += x * t.echo
        if self.echo:
            echoes = tape_echo(wet_echo, 60 / self.bpm * self.echo["beats"], self.echo.get("feedback", .5), self.echo.get("tone", 1800),
                               self.loop, self.echo.get("spread", .6))
            out += echoes
            wet_room += echoes * .35
        out += hp(self._space(wet_room, self.room), 160, 1) * .8
        low = lp(out, 120)  # bass stays in the middle
        out = out - low + low.mean(axis=1, keepdims=True)
        out = hp(out, 28)
        for f, gain, q in tone:
            out = peak(out, f, gain, q)
        out *= db(-17 - loudness(out))
        if glue:
            out = compress(out, -19, 1.7, .03, .22, 8)
            out = np.tanh(out * 1.1) / 1.1
        if self.fade_out:
            n = count(self.fade_out)
            out[self.length - n:self.length] *= np.linspace(1, 0, n)[:, None] ** 1.5
            out[self.length:] = 0
        for _ in range(3):
            out = out * db(target - loudness(out))
            if self.loop:
                out = limit(np.concatenate([out[-SR:], out, out[:SR]]), ceiling)[SR:-SR]
            else:
                out = limit(out, ceiling)
        return out if self.loop else fade(_trim(out), 0.0, .4)


def _trim(x):
    loud = np.nonzero(np.max(np.abs(x), axis=1) > db(-62))[0]
    return x[:min(len(x), loud[-1] + SR // 2)]


def tape_echo(x, seconds, feedback, tone, loop, spread):
    """Repeats that lose top and bottom each time round and swap sides."""
    out = np.zeros_like(x)
    tap = x.copy()
    shift = count(seconds)
    for k in range(14):
        gain = feedback ** (k + 1)
        if gain < .01:
            break
        tap = np.roll(tap, shift, axis=0)
        if not loop:
            tap[:shift] = 0
        tap = hp(lp(tap, tone, 1), 160, 1)
        mid, side = tap.mean(axis=1), (tap[:, 0] - tap[:, 1]) / 2
        out += np.stack([mid + side, mid - side], 1) * gain * np.array([1 + spread, 1 - spread]) if k % 2 == 0 else \
            np.stack([mid + side, mid - side], 1) * gain * np.array([1 - spread, 1 + spread])
    return out


def spring_ir(r, seconds=2.2):
    """Spring tank: every pass round the coil spreads into a chirp."""
    out = silence(seconds)
    for coil, gap in enumerate((.037, .043, .051)):
        for k in range(1, int(seconds / gap)):
            length = min(.012 + .007 * k, .16)
            t = times(length)
            sweep = 3600 * np.exp(-t / length * 2.6) + 160
            chirp = np.sin(TAU * phase(sweep) + r.random()) * np.hanning(len(t)) ** .5
            add(out, chirp, k * gap, math.exp(-k * gap / seconds * 5.5) / math.sqrt(k) * r.choice([-1, 1]))
    out = bp(out, 180, 3600, 1)
    other = np.roll(out, count(.0061)) * .8 + bp(noise(r, seconds), 200, 3000, 1) * decay(seconds, seconds) * .05
    x = np.stack([out, other], 1)
    return x / math.sqrt(np.sum(x ** 2) / 2)
