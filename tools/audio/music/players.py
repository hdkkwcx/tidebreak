"""Recorded players: the same calls as in instruments.py, answered by the CC0 orchestra that tools/fetch_orchestra.py brings.

Used when PLAYERS=recorded is set. What the orchestra lacks (vibraphone, ride, brushes, nylon strings, pads) stays synthesised.
"""
import re
from functools import lru_cache
from pathlib import Path

import soundfile as sf

from dsp import *

ORCHESTRA = Path(__file__).resolve().parents[1] / "orchestra"
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
LOUDNESS = {"pp": 1, "mf": 2, "f": 3}


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def _pitch(x):
    """Fundamental in Hz just after the attack, or 0 where nothing repeats clearly."""
    part = x[count(.08):count(.43)]
    if len(part) < 2000:
        return 0.0
    part = part - part.mean()
    n = len(part)
    same = np.fft.irfft(np.abs(np.fft.rfft(part, 4 * n)) ** 2)[:n] / np.arange(n, 0, -1)
    low, high = int(SR / 1500), int(SR / 30)
    peaks = signal.find_peaks(same[low:high], height=.88 * same[low:high].max())[0]
    if not len(peaks):
        return 0.0
    k = peaks[0] + low
    return SR / (k + (same[k - 1] - same[k + 1]) / (2 * (same[k - 1] - 2 * same[k] + same[k + 1]) + 1e-12))


@lru_cache(None)
def takes(folder, octaves):
    """[(true note, loudness, samples)]. Files name octaves by local habit, hence `octaves`; small mistunings are measured and put right."""
    out = []
    for path in sorted((ORCHESTRA / folder).glob("*.wav")):
        named = re.search(r"_([A-G])(#?)(\d)_.*?(v\d|pp|mf|f)(?=_|\.)", path.name)
        if not named:
            continue
        x, rate = sf.read(path, always_2d=True)
        assert rate == SR, path
        x = x.mean(axis=1)
        level = np.abs(x)
        x = x[max(0, int(np.argmax(level > .15 * level[:SR].max())) - 200):]  # a slow breath before the note would drag behind the beat
        note = NAMES[named[1]] + len(named[2]) + 12 * (int(named[3]) + 1 + octaves)
        heard = _pitch(x)
        off = 69 + 12 * np.log2(heard / 440) - note if heard else 0.0
        out.append((note + (off if abs(off) < .3 else 0.0), LOUDNESS.get(named[4]) or int(named[4][1]), x / (np.sqrt(np.mean(x[:count(.5)] ** 2)) + 1e-9) * .16))
    assert out, f"no recordings in {ORCHESTRA / folder}: run tools/fetch_orchestra.py"
    return out


def _take(r, folder, octaves, note, v):
    """The nearest recorded note, as loud as the moment asks, brought to the wanted pitch."""
    all_ = takes(folder, octaves)
    nearest = min(abs(t[0] - note) for t in all_)
    near = [t for t in all_ if abs(t[0] - note) < nearest + .5]
    marks = sorted({t[1] for t in near})
    mark = marks[min(int(v * len(marks) * .95), len(marks) - 1)]
    near = [t for t in near if t[1] == mark]
    found, _, x = near[r.integers(len(near))]
    ratio = 2 ** ((note - found) / 12)
    at = np.arange(int(min(len(x), SR * 12) / ratio) - 2) * ratio
    return np.interp(at, np.arange(len(x)), x) if abs(ratio - 1) > 1e-4 else x


def _held(x, seconds, release):
    """A note let go of after `seconds`, dying away as the room would let it."""
    n, m = count(seconds), count(release)
    x = x[:n + m].copy()
    if len(x) > n:
        tail = np.arange(len(x) - n)
        x[n:] *= np.exp(-4.5 * tail / m) * np.linspace(1, 0, len(tail))
    return fade(x, .001, min(.05, len(x) / SR / 4))


def _blown(long, short, octaves, note, r, seconds, v, release=.13):
    """Short notes are played short, not cut out of long ones."""
    folder = short if short and seconds < .34 else long
    x = _held(_take(r, folder, octaves, note, v), max(seconds, .09), release)
    return x * (.35 + .65 * v)


def trumpet(r, note, seconds, v, **_):
    return _blown("Brass/Trumpet/sus", "Brass/Trumpet/stac", 1, note, r, seconds, v)


def flugel(r, note, seconds, v, **_):
    """A trumpet played softly, with the wide bell's darkness."""
    return lp(_blown("Brass/Trumpet/sus", None, 1, note, r, seconds, v * .5, .18), 2300, 1) * 1.5


def muted(r, note, seconds, v, **_):
    return _blown("Brass/Trumpet/harmonM-sus", None, 1, note, r, seconds, v, .18)


def trombone(r, note, seconds, v, **_):
    if note > 67:  # above the slide's comfort: the horn takes the line
        return shelf(_blown("Brass/F Horn/sus", None, 1, note, r, seconds, v), 1200, 5.0)
    return _blown("Brass/Tenor Trombone/sus", "Brass/Tenor Trombone/stac", 1, note, r, seconds, v)


def baritone(r, note, seconds, v, **_):
    return _blown("Brass/F Horn/sus", None, 1, note, r, seconds, v)


def tuba(r, note, seconds, v, **_):
    return shelf(_blown("Brass/Tuba/sus", "Brass/Tuba/stac", 1, note, r, seconds, v), 90, 4.0, high=False)


def upright(r, note, seconds, v, **_):
    return _held(_take(r, "Strings/Solo Contrabass/Pizz", 1, note, v), seconds, .16) * (.35 + .65 * v)


def felt(r, note, seconds, v, **_):
    return lp(_held(_take(r, "Keys/Upright Nr1", 0, note, v * .8), seconds, .3), 7000, 1) * (.3 + .7 * v)


def epiano(r, note, seconds, v, **_):
    return felt(r, note, seconds, v)


# ---- drums ------------------------------------------------------------------------------------------------

@lru_cache(None)
def hits(prefix):
    """{loudness: [samples]} of one drum."""
    out = {}
    for path in sorted((ORCHESTRA / "Percussion").glob(prefix + "*.wav")):
        named = re.search(r"_(v\d+|pp|p|mp|mf|f|ff)(?=_|\.)", path.name)
        x, rate = sf.read(path, always_2d=True)
        x = x.mean(axis=1)
        level = np.abs(x)
        x = x[max(0, int(np.argmax(level > .08 * level.max())) - 60):]
        mark = named[1] if named else "v1"
        order = int(mark[1:]) if mark[0] == "v" else ["pp", "p", "mp", "mf", "f", "ff"].index(mark)
        out.setdefault(order, []).append(x / np.abs(x).max() * .8)
    assert out, f"no {prefix} in {ORCHESTRA}: run tools/fetch_orchestra.py"
    return [out[k] for k in sorted(out)]


def _drum(prefix, longest, speed=1.0, gain=1.0, deep=0.0):
    def play(r, note, seconds, v, **_):
        marks = hits(prefix)
        near = marks[min(int(v * len(marks)), len(marks) - 1)]
        x = near[r.integers(len(near))]
        pace = speed * r.uniform(.99, 1.01)
        x = np.interp(np.arange(int(len(x) / pace) - 1) * pace, np.arange(len(x)), x)[:count(longest)]
        if deep:  # a concert drum in a hall wants help to carry a band
            x = shelf(x, 90, deep, high=False)
        return fade(x, .0003, longest * .4) * v * gain
    return play


big_drum = _drum("BDrumNewhit", 1.2, deep=8.0)
snare = _drum("Snare2-HitSN", .5)
crash = _drum("cymbal-crash1", 3.0)
conga = _drum("Conga-HitN", .5)
conga_slap = _drum("Quinto-HitN", .4, 1.05)
conga_mute = _drum("Conga-Tap1", .3)
clave = _drum("Claves1", .3)
cowbell = _drum("Cowbell1", .4)
tambourine = _drum("Tamb1-Hit", .4)
scraper = _drum("Guiro-Hit", .4)

PLAYERS = [trumpet, flugel, muted, trombone, baritone, tuba, upright, felt, epiano]
DRUMS = ["big_drum", "snare", "crash", "conga", "conga_slap", "conga_mute", "clave", "cowbell", "tambourine", "scraper"]
EVERY = {f.__name__: f for f in PLAYERS} | {name: globals()[name] for name in DRUMS}
for _name in DRUMS:
    EVERY[_name].__name__ = _name
