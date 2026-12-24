"""Signal building blocks shared by every Tidebreak sound script.

Signals are float64 arrays, mono (n,) or stereo (n, 2), at 44.1 kHz. Names starting with `ring_` work on a
circular time axis: the last sample flows into the first, so whatever they produce loops without a seam.
"""
import math

import numpy as np
from numba import njit
from scipy import signal

SR = 44100
TAU = 2 * math.pi


# ---- helpers ----------------------------------------------------------------------------------------------

def count(seconds):
    return int(round(seconds * SR))


def times(seconds):
    return np.arange(count(seconds)) / SR


def db(value):
    return 10.0 ** (value / 20.0)


def silence(seconds, channels=1):
    return np.zeros(count(seconds)) if channels == 1 else np.zeros((count(seconds), channels))


def add(out, sound, at=0.0, gain=1.0):
    """Mixes `sound` into `out` in place, starting at `at` seconds; whatever does not fit is dropped."""
    start = count(at)
    if start < 0:
        sound, start = sound[-start:], 0
    size = min(len(sound), len(out) - start)
    if size > 0:
        out[start:start + size] += sound[:size] * gain
    return out


def ring_add(out, sound, at=0.0, gain=1.0):
    """Like add(), but wraps around the end."""
    index = (count(at) + np.arange(len(sound))) % len(out)
    np.add.at(out, index, sound * gain)
    return out


def pan(mono, position):
    """Equal-power pan, -1 left to 1 right. `position` may be an array."""
    angle = (np.asarray(position) + 1) * math.pi / 4
    return np.stack([mono * np.cos(angle), mono * np.sin(angle)], axis=-1) * math.sqrt(2) * 0.7071


def fade(x, attack=0.002, release=0.01):
    x = x.copy()
    a, r = min(count(attack), len(x) // 2), min(count(release), len(x) // 2)
    shape = (lambda w: w[:, None]) if x.ndim == 2 else (lambda w: w)
    if a:
        x[:a] *= shape(np.sin(np.linspace(0, math.pi / 2, a)) ** 2)
    if r:
        x[-r:] *= shape(np.cos(np.linspace(0, math.pi / 2, r)) ** 2)
    return x


def decay(seconds, t60, attack=0.0005):
    t = times(seconds)
    return np.exp(-6.908 * t / t60) * np.minimum(1.0, t / max(attack, 1e-6))


def curve(seconds, points):
    """Linear breakpoints [(time, value), ...]."""
    p = np.array(points, float)
    return np.interp(times(seconds), p[:, 0], p[:, 1])


def smooth_curve(seconds, points):
    """Breakpoints joined by cosine easing, for pitch and gesture."""
    p = np.array(points, float)
    t = times(seconds)
    i = np.clip(np.searchsorted(p[:, 0], t, side="right") - 1, 0, len(p) - 2)
    span = np.maximum(p[i + 1, 0] - p[i, 0], 1e-9)
    f = np.clip((t - p[i, 0]) / span, 0, 1)
    f = 0.5 - 0.5 * np.cos(math.pi * f)
    return p[i, 1] + (p[i + 1, 1] - p[i, 1]) * f


def phase(freq):
    """Running phase in cycles for a frequency array."""
    return np.cumsum(freq) / SR


def drive(x, amount):
    return np.tanh(x * amount) / math.tanh(amount)


# ---- noise and filters ------------------------------------------------------------------------------------

def noise(r, seconds):
    return r.standard_normal(count(seconds))


def filt(x, kind, cutoff, order=2):
    nyquist = SR / 2 * 0.98
    cutoff = np.clip(cutoff, 8, nyquist)
    sos = signal.butter(order, cutoff, kind, fs=SR, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def lp(x, f, order=2):
    return filt(x, "lowpass", f, order)


def hp(x, f, order=2):
    return filt(x, "highpass", f, order)


def bp(x, low, high, order=2):
    return filt(x, "bandpass", [low, high], order)


def shelf(x, f, gain_db, high=True):
    """First-order-feeling shelf built from a split band; phase-coherent enough for tone shaping."""
    a = 10 ** (gain_db / 40)
    w = TAU * f / SR
    alpha = math.sin(w) / 2 * math.sqrt(2)
    c, k = math.cos(w), 2 * math.sqrt(a) * alpha
    s = 1 if high else -1
    b = [a * ((a + 1) + s * (a - 1) * c + k), -2 * s * a * ((a - 1) + s * (a + 1) * c), a * ((a + 1) + s * (a - 1) * c - k)]
    d = [(a + 1) - s * (a - 1) * c + k, 2 * s * ((a - 1) - s * (a + 1) * c), (a + 1) - s * (a - 1) * c - k]
    return signal.lfilter(np.array(b) / d[0], np.array(d) / d[0], x, axis=0)


def peak(x, f, gain_db, q=1.0):
    a = 10 ** (gain_db / 40)
    w = TAU * f / SR
    alpha = math.sin(w) / (2 * q)
    b = np.array([1 + alpha * a, -2 * math.cos(w), 1 - alpha * a])
    d = np.array([1 + alpha / a, -2 * math.cos(w), 1 - alpha / a])
    return signal.lfilter(b / d[0], d / d[0], x, axis=0)


@njit(cache=True)
def _svf(x, cutoff, q, mode):
    out = np.empty_like(x)
    a = b = 0.0
    for i in range(len(x)):
        g = math.tan(math.pi * min(cutoff[i], 20000.0) / 44100.0)
        k = 1.0 / q[i]
        h = 1.0 / (1.0 + g * (g + k))
        v3 = x[i] - b
        v1 = h * (a + g * v3)
        v2 = b + g * v1
        a, b = 2 * v1 - a, 2 * v2 - b
        out[i] = v2 if mode == 0 else (v1 * k if mode == 1 else x[i] - k * v1 - v2)
    return out


def svf(x, cutoff, q=0.7, mode="lp"):
    """State-variable filter whose cutoff and resonance may be arrays."""
    n = len(x)
    c = np.broadcast_to(np.asarray(cutoff, float), (n,)).copy()
    k = np.broadcast_to(np.asarray(q, float), (n,)).copy()
    m = {"lp": 0, "bp": 1, "hp": 2}[mode]
    if x.ndim == 2:
        return np.stack([_svf(x[:, i].copy(), c, k, m) for i in range(x.shape[1])], axis=1)
    return _svf(x.copy(), c, k, m)


def ring_shape(n, response, r, channels=1):
    """Circular noise with magnitude `response(freqs)`; unit RMS."""
    freqs = np.fft.rfftfreq(n, 1 / SR)
    out = []
    for _ in range(channels):
        spectrum = r.standard_normal(len(freqs)) + 1j * r.standard_normal(len(freqs))
        magnitude = response(np.maximum(freqs, 1.0))
        spectrum *= magnitude
        spectrum[0] = 0
        x = np.fft.irfft(spectrum, n)
        out.append(x / (np.std(x) + 1e-12))
    return out[0] if channels == 1 else np.stack(out, axis=1)


def band(low, high, slope=2, tilt=0.0):
    """Magnitude response for ring_shape: a band with `slope` order edges and `tilt` dB per octave inside."""
    centre = math.sqrt(low * high)
    return lambda f: (1 / np.sqrt(1 + (low / f) ** (2 * slope)) / np.sqrt(1 + (f / high) ** (2 * slope))
                      * (f / centre) ** (tilt / 6.02))


def ring_filter(x, response):
    """Applies a real magnitude response circularly."""
    freqs = np.fft.rfftfreq(len(x), 1 / SR)
    shape = response(np.maximum(freqs, 1.0))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * (shape if x.ndim == 1 else shape[:, None]), len(x), axis=0)


def ring_convolve(x, ir):
    n = len(x)
    folded = np.zeros((n,) + ir.shape[1:])
    for start in range(0, len(ir), n):
        part = ir[start:start + n]
        folded[:len(part)] += part
    return np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(folded, axis=0), n, axis=0)


def ring_lfo(n, r, low, high, slowest=1, fastest=6):
    """Smooth random movement between low and high that repeats exactly every n samples."""
    t = np.arange(n) / n
    x = np.zeros(n)
    for k in range(slowest, fastest + 1):
        x += r.normal() / math.sqrt(k) * np.cos(TAU * (k * t + r.random()))
    x = (x - x.min()) / (x.max() - x.min() + 1e-12)
    return low + (high - low) * x


# ---- resonators -------------------------------------------------------------------------------------------

def modes(seconds, freqs, t60s, amps, r=None, attack=0.0003):
    """Struck object: a sum of decaying partials."""
    t = times(seconds)
    out = np.zeros(len(t))
    for f, d, a in zip(freqs, t60s, amps):
        if f >= SR * 0.46:
            continue
        start = r.random() * TAU if r is not None else 0.0
        out += a * np.exp(-6.908 * t / d) * np.sin(TAU * f * t + start)
    return out * np.minimum(1.0, t / attack)


def plate(r, seconds, base, n=24, t60=0.4, spread=1.0, bright=0.7):
    """Inharmonic sheet: mode density rises like a thin plate, high modes die first."""
    k = np.arange(1, n + 1)
    freqs = base * k ** 1.12 * (1 + spread * 0.13 * r.standard_normal(n))
    freqs = np.abs(freqs) + 20
    t60s = t60 * (base / freqs) ** 0.55 * r.uniform(0.6, 1.4, n)
    amps = k ** -bright * r.uniform(0.3, 1.0, n)
    return modes(seconds, freqs, t60s, amps, r)


def grains(r, seconds, rate, low, high, size=(0.0006, 0.004), envelope=None, skew=2.5):
    """Sand, gravel, shards, droplets: many tiny band-limited ticks. `rate` is grains per second."""
    n = count(seconds)
    env = np.ones(n) if envelope is None else envelope
    total = r.poisson(rate * seconds)
    out = np.zeros(n + count(0.05))
    probability = env / (env.sum() + 1e-12)
    starts = r.choice(n, size=total, p=probability) if total else []
    for s in starts:
        f = math.exp(r.uniform(math.log(low), math.log(high)))
        length = r.uniform(*size)
        m = max(8, count(length * 4))
        t = np.arange(m) / SR
        out[s:s + m] += (r.random() ** skew * np.exp(-t / length) * np.sin(TAU * f * t + r.random() * TAU))[:len(out) - s]
    return out[:n]


@njit(cache=True)
def _pluck(burst, n, delay, loss, damp, stretch):
    line = np.zeros(int(delay) + 4)
    size = len(line)
    frac = delay - int(delay)
    whole = int(delay)
    out = np.empty(n)
    last = 0.0
    w = 0
    for i in range(n):
        a = line[(w - whole) % size]
        b = line[(w - whole - 1) % size]
        y = a + (b - a) * frac
        last = y * (1 - damp) + last * damp
        v = last * loss + (burst[i] if i < len(burst) else 0.0)
        line[w % size] = v
        w = (w + 1) % size
        out[i] = v
    return out


def pluck(r, freq, seconds, t60=2.0, damp=0.3, bright=6000.0, position=0.2):
    """Karplus-Strong string. `damp` darkens as it rings, `position` is where the string is plucked."""
    delay = SR / freq - damp / (1 - damp + 1e-9) * 0.999
    period = max(2, int(SR / freq))
    burst = lp(r.standard_normal(period * 2), bright, 1)[period:]
    burst -= burst.mean()
    comb = max(1, int(period * position))
    burst = np.concatenate([burst, np.zeros(comb)])
    burst[comb:] -= burst[:-comb].copy() * 0.9
    loss = 10 ** (-3 / (freq * t60))
    out = _pluck(burst, count(seconds), delay, loss, damp, 0.0)
    return out / (np.max(np.abs(out)) + 1e-9)


# ---- space ------------------------------------------------------------------------------------------------

def room_ir(r, seconds, bright=6000.0, dark=1200.0, predelay=0.01, early=8, spread=0.05, low_cut=120.0, density=0.03):
    """Stereo impulse response: a few discrete early echoes, then a diffuse tail that darkens as it decays."""
    n = count(seconds * 1.25)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    edges = [low_cut, 400, 1200, 3500, 9000, 16000]
    for low, high in zip(edges[:-1], edges[1:]):
        centre = math.sqrt(low * high)
        length = seconds * (1.0 if centre < dark else (dark / centre) ** 0.5)
        level = 1.0 if centre < bright else (bright / centre) ** 1.5
        wet = bp(r.standard_normal((n, 2)), low, high, 1)
        out += wet * (np.exp(-6.908 * t / length) * (1 - np.exp(-t / density)))[:, None] * level
    out *= 1 / math.sqrt(np.sum(out ** 2) / 2)
    for _ in range(early):
        at = count(r.uniform(0.004, spread))
        side = r.integers(2)
        out[at, side] += r.uniform(0.15, 0.5) * r.choice([-1, 1])
        out[min(at + r.integers(4, 40), n - 1), 1 - side] += r.uniform(0.05, 0.3)
    return np.concatenate([np.zeros((count(predelay), 2)), out])


def convolve(x, ir):
    """Full-length convolution. Mono in with a stereo response gives stereo out."""
    if ir.ndim == 2:
        channels = x if x.ndim == 2 else np.stack([x, x], axis=1)
        return np.stack([signal.oaconvolve(channels[:, c], ir[:, c]) for c in (0, 1)], axis=1)
    return signal.oaconvolve(x, ir, axes=0)


def street_ir(r, seconds=0.9, walls=7, first=0.03, last=0.32, bright=3500.0):
    """Mono outdoor slap: separate wall echoes, each duller than the last, over a thin tail."""
    n = count(seconds * 1.2)
    t = np.arange(n) / SR
    out = bp(r.standard_normal(n), 250, 1600, 1) * np.exp(-6.908 * t / seconds) * np.minimum(t / 0.05, 1) * 0.05
    for i in range(walls):
        at = first + (last - first) * (i + r.random() * 0.8) / walls
        tap = lp(np.r_[1.0, np.zeros(400)], bright / (1 + i * 0.35), 1)
        spreaded = np.convolve(tap, r.standard_normal(90) * np.exp(-np.arange(90) / 25)) * 0.5
        add(out, spreaded, at, 0.75 * math.exp(-i * 0.42))
    return out


# ---- level ------------------------------------------------------------------------------------------------

_K = None


def weight(x):
    """ITU-R BS.1770 K-weighting."""
    global _K
    if _K is None:
        def design(f0, g, q, high):
            k = math.tan(math.pi * f0 / SR)
            if high:
                vh, vb = 10 ** (g / 20), 10 ** (g / 20 * 0.4996667741545416)
                a0 = 1 + k / q + k * k
                return [(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0,
                        1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
            a0 = 1 + k / q + k * k
            return [1, -2, 1, 1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
        _K = np.array([design(1681.974450955533, 3.999843853973347, 0.7071752369554196, True),
                       design(38.13547087602444, 0, 0.5003270373238773, False)])
    return signal.sosfilt(_K, x, axis=0)


def _power(x):
    k = weight(x)
    p = k ** 2
    return p.sum(axis=1) if p.ndim == 2 else p


def loudness(x):
    """Integrated loudness in LUFS with the standard gates. Mono counts as one channel."""
    p = _power(x)
    size, hop = count(0.4), count(0.1)
    if len(p) < size:
        return -0.691 + 10 * math.log10(p.mean() + 1e-12)
    c = np.r_[0, np.cumsum(p)]
    starts = np.arange(0, len(p) - size + 1, hop)
    blocks = (c[starts + size] - c[starts]) / size
    level = -0.691 + 10 * np.log10(blocks + 1e-12)
    kept = blocks[level > -70]
    if len(kept) == 0:
        return -99.0
    gate = -0.691 + 10 * math.log10(kept.mean()) - 10
    kept = blocks[(level > -70) & (level > gate)]
    return -0.691 + 10 * math.log10(kept.mean())


def burst_level(x):
    """Loudness of the loudest 100 ms, for short effects."""
    p = np.r_[_power(x), np.zeros(count(0.1))]
    c = np.r_[0, np.cumsum(p)]
    size = count(0.1)
    return -0.691 + 10 * math.log10(np.max(c[size:] - c[:-size]) / size + 1e-12)


def true_peak(x):
    """Peak after 4x oversampling, in dBFS."""
    up = signal.resample_poly(x, 4, 1, axis=0)
    return 20 * math.log10(max(np.max(np.abs(up)), np.max(np.abs(x))) + 1e-12)


@njit(cache=True)
def _limit(level, ceiling, look, release):
    n = len(level)
    gain = np.ones(n)
    need = np.minimum(1.0, ceiling / np.maximum(level, 1e-9))
    # Minimum over the look-ahead window, then a slow release and a box average so gain never jumps.
    held = np.empty(n)
    for i in range(n):
        m = 1.0
        for j in range(i, min(n, i + look)):
            if need[j] < m:
                m = need[j]
        held[i] = m
    g = 1.0
    for i in range(n):
        g = held[i] if held[i] < g else g + (held[i] - g) * release
        gain[i] = g
    out = np.empty(n)
    acc = 0.0
    for i in range(n):
        acc += gain[i]
        if i >= look:
            acc -= gain[i - look]
        out[i] = acc / min(i + 1, look)
    return np.minimum(out, 1.0)


def limit(x, ceiling_db=-1.0, look=0.002, release=0.08):
    """Look-ahead peak limiter on the oversampled envelope; leaves quiet signals untouched."""
    up = np.abs(signal.resample_poly(x, 4, 1, axis=0))
    if up.ndim == 2:
        up = up.max(axis=1)
    level = up[:len(x) * 4].reshape(-1, 4).max(axis=1)
    ceiling = db(ceiling_db)
    if level.max() <= ceiling:
        return x
    n = count(look)
    pad = np.zeros(n)
    gain = _limit(np.r_[level, pad], ceiling, n, 1 - math.exp(-1 / (release * SR)))[:len(x)]
    y = x * (gain if x.ndim == 1 else gain[:, None])
    top = db(true_peak(y))
    return y * min(1.0, ceiling / top)


def compress(x, threshold_db, ratio, attack=0.01, release=0.15, knee=6.0, key=None, makeup=0.0):
    """Feed-forward RMS-ish compressor linked across channels."""
    source = x if key is None else key
    mono = np.abs(source) if source.ndim == 1 else np.sqrt((source ** 2).mean(axis=1))
    level = _follow(mono, 1 - math.exp(-1 / (attack * SR)), 1 - math.exp(-1 / (release * SR)))
    over = 20 * np.log10(level + 1e-9) - threshold_db
    soft = np.where(over < -knee / 2, 0, np.where(over > knee / 2, over, (over + knee / 2) ** 2 / (2 * knee)))
    gain = 10 ** ((-soft * (1 - 1 / ratio) + makeup) / 20)
    return x * (gain if x.ndim == 1 else gain[:, None])


@njit(cache=True)
def _follow(x, attack, release):
    out = np.empty_like(x)
    y = 0.0
    for i in range(len(x)):
        y += (x[i] - y) * (attack if x[i] > y else release)
        out[i] = y
    return out


def follow(x, attack=0.005, release=0.1):
    return _follow(np.abs(x), 1 - math.exp(-1 / (attack * SR)), 1 - math.exp(-1 / (release * SR)))
