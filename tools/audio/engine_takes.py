"""Recorded engines taken apart: finds the revs in a recording and puts its crank cycles on a common grid.

An engine's strongest regular sound is its firing: with N cylinders, N pulses in one cycle of two turns. That note and its multiples
are followed through the take, and the running phase says where each cycle begins. Everything after that is counted in cycles.
"""
from dataclasses import dataclass
from functools import cached_property, lru_cache
from pathlib import Path

import soundfile as sf

from dsp import *

HERE = Path(__file__).resolve().parent / "recordings"
STEP = 0.01  # seconds between two readings of the revs


def firing_note(x, low, high, orders, guide=None, quickest=2.5):
    """Firing frequency every STEP seconds: the path through the spectrogram that collects most of the given multiples.

    `guide` is a rough curve [(second, hertz), ...] read off a spectrogram, for takes with other cars in them.
    """
    y = signal.decimate(x, 10, ftype="fir")
    rate = SR / 10
    size, hop = int(0.16 * rate), int(STEP * rate)
    pad = np.r_[np.zeros(size // 2), y, np.zeros(size)]
    frames = np.lib.stride_tricks.sliding_window_view(pad, size)[::hop][:len(y) // hop + 1] * np.hanning(size)
    level = 20 * np.log10(np.abs(np.fft.rfft(frames, 4096)) + 1e-9)
    level = np.maximum(level - level.max(axis=1, keepdims=True), -50)
    bins = rate / 4096
    notes = np.exp(np.arange(math.log(low), math.log(high), 0.004))
    score = sum(weight * np.stack([np.interp(notes * k / bins, np.arange(level.shape[1]), row) for row in level]) for k, weight in orders)
    if guide:
        about = np.interp(np.arange(len(score)) * STEP, *np.array(guide, float).T)
        score[np.abs(np.log(notes[None] / about[:, None])) > 0.1] = -1e3
    reach = max(1, int(quickest * STEP / 0.004))
    best, back = score[0].copy(), []
    for row in score[1:]:
        padded = np.pad(best, reach, constant_values=-1e9)
        moved = np.stack([padded[reach + s:reach + s + len(best)] - 0.35 * abs(s) for s in range(-reach, reach + 1)])
        pick = moved.argmax(axis=0)
        back.append(pick - reach)
        best = moved.max(axis=0) + row
    path = [int(best.argmax())]
    for shift in reversed(back):
        path.append(path[-1] + shift[path[-1]])
    return notes[np.array(path[::-1])]


def refine(x, note, multiples, rounds=((0.10, 0.05), (0.20, 0.02))):
    """Reads the note again against its own first estimate, where it stands almost still. Returns it for every sample.

    Several multiples vote together, because the note itself may be weaker than its neighbours half a turn away.
    """
    n = len(x)
    centres = np.minimum(np.arange(len(note)) * count(STEP), n - 1)
    smooth = lambda v: signal.savgol_filter(signal.medfilt(v, 5), 9, 2)
    curve = np.interp(np.arange(n), centres, smooth(note))
    offsets = np.linspace(-1, 1, 41)
    for seconds, width in rounds:
        size = count(seconds) // 20 * 20
        window, power = np.hanning(size), 0
        for k in multiples:
            turned = np.r_[np.zeros(size // 2), x * np.exp(-1j * TAU * k * np.cumsum(curve) / SR), np.zeros(size)]
            # What is left hardly moves, so 2 kHz will do.
            parts = np.stack([(turned[c:c + size] * window).reshape(-1, 20).sum(axis=1) for c in centres])
            trial = np.exp(-1j * TAU * k * width * curve[centres][:, None, None] * offsets[None, :, None] * (np.arange(size // 20) * 20 / SR)[None, None])
            power = power + np.abs(np.einsum("cot,ct->co", trial, parts)) ** 2
        curve = np.interp(np.arange(n), centres, smooth(curve[centres] * (1 + width * offsets[np.argmax(power, axis=1)])))
    return curve


@dataclass(eq=False)
class Take:
    x: np.ndarray
    note: np.ndarray  # firing frequency per sample
    cylinders: int

    @cached_property
    def cycles(self):
        """Running count of crank cycles. Summing the note alone would drift, so the count is held to the firing itself."""
        phase_now = np.cumsum(self.note) / SR
        size = count(0.2)
        turned = signal.oaconvolve(self.x * np.exp(-1j * TAU * phase_now), np.hanning(size), "same")
        slip = np.unwrap(np.angle(turned)) / TAU
        return (phase_now + signal.savgol_filter(slip, count(0.06) | 1, 1)) / self.cylinders

    @cached_property
    def rpm(self):
        return self.note / self.cylinders * 120


@lru_cache(None)
def take(name, cylinders, low, high, guide=None, orders=((1, 1.0), (2, 1.0), (3, 0.5), (4, 0.5))):
    x, rate = sf.read(HERE / (name + ".flac"))
    assert rate == SR
    x = hp(x, 24)
    return Take(x, refine(x, firing_note(x, low, high, orders, guide), [k for k, _ in orders[:3]]), cylinders)


# ---- loops ------------------------------------------------------------------------------------------------

FINE = 4  # working samples per stored one, so that nothing is lost where the recording turns slower than `base`


@lru_cache(None)
def change(t, seconds):
    """How fast the revs rise, as a fraction per second."""
    return np.gradient(signal.savgol_filter(np.log(t.rpm), count(seconds) | 1, 2)) * SR


def grid(t, first, last, per_cycle):
    """The take from cycle `first` to cycle `last`, stretched so that every cycle has the same number of samples."""
    wanted = np.arange(round(first * per_cycle), round(last * per_cycle)) / per_cycle
    at = np.interp(wanted, t.cycles, np.arange(len(t.x)))
    return _cubic(t.x, at)


def _cubic(x, at):
    i = np.clip(at.astype(int), 1, len(x) - 3)
    f = at - i
    a, b, c, d = x[i - 1], x[i], x[i + 1], x[i + 2]
    return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))


def spans(t, rpm, near, state, shortest):
    """Stretches of whole cycles whose revs lie within the factor `near` of `rpm`. state: "up", "down", "level" or "any"."""
    rise = change(t, 0.4 if state == "level" else 0.08)
    good = np.abs(np.log(t.rpm / rpm)) < math.log(near)
    if state != "any":
        good &= {"up": rise > 0.15, "down": rise < 0.05, "level": np.abs(rise) < 0.12}[state]
    good[:count(0.08)] = good[-count(0.08):] = False
    edges = np.flatnonzero(np.diff(np.r_[0, good.astype(int), 0]))
    cycles = t.cycles
    out = [(cycles[a], cycles[b - 1]) for a, b in zip(edges[::2], edges[1::2])]
    return [(math.ceil(a), b) for a, b in out if b - math.ceil(a) >= shortest]


def mean_cycle(x, per_cycle):
    return x[:len(x) // per_cycle * per_cycle].reshape(-1, per_cycle).mean(axis=0)


def turn_to(x, model, per_cycle):
    """Rolls a loop so that its average cycle lies on the model's: two loops then add up when the game fades between them."""
    dull = lambda c: ring_filter(c, lambda f: 1 / (1 + (f / (SR / per_cycle * 14)) ** 4))
    a, b = dull(mean_cycle(x, per_cycle)), dull(model)
    match = np.fft.irfft(np.conj(np.fft.rfft(a)) * np.fft.rfft(b), per_cycle)
    return np.roll(x, int(match.argmax()))


def splice(r, pieces, whole, per_cycle, longest, overlap=0.5):
    """A ring of `whole` cycles from pieces of grid, each a little over its whole number of cycles, faded into one another."""
    out, n = np.zeros(whole * per_cycle), int(overlap * per_cycle)
    model = mean_cycle(np.concatenate([p[:len(p) // per_cycle * per_cycle] for p in pieces]), per_cycle)
    loud = np.median([np.std(p) for p in pieces])
    order, at = [], 0
    while at < whole:
        if not order:
            order = list(r.permutation(len(pieces)))
        p = pieces[order.pop()]
        most = int((len(p) - n) // per_cycle)
        size = min(longest, most, whole - at)
        start = int(r.integers(0, most - size + 1)) * per_cycle
        part = p[start:start + size * per_cycle + n].copy()
        ramp = np.sin(np.linspace(0, math.pi / 2, n)) ** 1.4  # between the laws for like and for unlike sounds
        part[:n] *= ramp
        part[-n:] *= ramp[::-1]
        ring_part = (at * per_cycle + np.arange(len(part))) % len(out)
        np.add.at(out, ring_part, part * loud / (np.std(part) + 1e-9))
        at += size
    return turn_to(out, model, per_cycle)


def evened(x, per_cycle, edges):
    """Holds the upper bands of a spliced loop at one level: pieces from different moments are not equally bright, and that flutters."""
    window = np.hanning(2 * per_cycle)[:len(x)]
    bands, left = [], x
    for edge in edges:
        low = ring_filter(left, lambda f: 1 / (1 + (f / edge) ** 6))
        bands.append(low)
        left = left - low
    out = bands[0]
    for high in bands[1:] + [left]:
        level = np.sqrt(np.maximum(np.roll(ring_convolve(high ** 2, window / window.sum()), -len(window) // 2), 1e-20))
        out = out + high * (np.sqrt(np.mean(high ** 2)) / level) ** 0.85
    return out


def strikes(t, spots):
    """Single firings, each with the ringing around it: [(samples, centre, cylinder)]. For revs the recording never reached."""
    cycles, out = t.cycles, []
    power = np.convolve(t.x ** 2, np.hanning(count(0.004)), "same")
    # The pulse sits at the same place after every firing; find it once for the take.
    places = np.concatenate([np.arange(a, b, 1 / t.cylinders) for a, b in spots])
    at = np.interp(places[:, None] + np.linspace(0, 1, 24, endpoint=False)[None] / t.cylinders, cycles, np.arange(len(cycles)))
    late = np.linspace(0, 1, 24, endpoint=False)[np.mean(power[at.astype(int)], axis=0).argmax()] / t.cylinders
    for place, centre in zip(places, np.interp(places + late, cycles, np.arange(len(cycles)))):
        half = int(SR / t.note[int(centre)])
        c = int(round(centre))
        if c - half < 0 or c + half >= len(t.x):
            continue
        out.append((t.x[c - half:c + half] * np.hanning(2 * half), half, round(place * t.cylinders) % t.cylinders))
    return out


def steadied(found, share):
    """Firings caught while the revs were moving, put in step and at one loudness, with `share` of the average firing in each.

    Without this, chance differences between them drown the note when they follow one another quickly.
    """
    half = int(np.median([h for _, h, _ in found]))
    same = [signal.resample(x, 2 * half) for x, _, _ in found]
    mean = np.mean(same, axis=0)
    for _ in range(3):
        same = [x / (np.std(x) + 1e-9) for x in same]
        lags = [int(np.argmax(np.correlate(np.pad(x, half // 5), mean, "valid"))) - half // 5 for x in same]
        same = [np.roll(x, -lag) for x, lag in zip(same, lags)]
        mean = np.mean(same, axis=0)
    mean /= np.std(mean)
    return [(share * mean + (1 - share) * x, half, c) for x, (_, _, c) in zip(same, found)]


def restrike(r, found, cylinders, rpm, whole, per_cycle, wander=0.004):
    """The recorded firings fired again at another speed. Their own tone stays; only the time between them changes."""
    n = round(whole * 120 / rpm * SR)
    out = np.zeros(n * 2)  # twice the rate, so that firings need not fall on whole samples
    by = [[f for f in found if f[2] == c] for c in range(cylinders)]
    by = [b if len(b) > 5 else found for b in by]
    last = -1
    for k in range(whole * cylinders):
        pool = by[k % cylinders]
        pick = int(r.integers(len(pool)))
        while pick == last:
            pick = int(r.integers(len(pool)))
        last = pick
        x, half, _ = pool[pick]
        x = signal.resample_poly(x, 2, 1)
        at = round((k + r.normal(0, wander)) * n * 2 / (whole * cylinders)) - 2 * half
        np.add.at(out, (at + np.arange(len(x))) % len(out), x)
    return signal.resample(out, whole * per_cycle)
