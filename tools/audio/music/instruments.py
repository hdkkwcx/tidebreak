"""The players. Each instrument is `f(r, note, seconds, velocity) -> samples`, note as a MIDI number, tail included."""
import os
from functools import lru_cache

from dsp import *


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


@njit(cache=True)
def _saw(freq, start, width):
    """Band-limited saw (width 0) or pulse, using polynomial step correction."""
    out = np.empty(len(freq))
    p = start
    def_width = width
    for i in range(len(freq)):
        d = freq[i] / 44100.0
        def_blep = 0.0
        x = 2 * p - 1
        if p < d:
            t = p / d
            def_blep = t + t - t * t - 1
        elif p > 1 - d:
            t = (p - 1) / d
            def_blep = t * t + t + t + 1
        x -= def_blep
        if def_width > 0:
            q = p + def_width
            q -= math.floor(q)
            y = 2 * q - 1
            blep = 0.0
            if q < d:
                t = q / d
                blep = t + t - t * t - 1
            elif q > 1 - d:
                t = (q - 1) / d
                blep = t * t + t + t + 1
            x = x - (y - blep) + (2 * def_width - 1)
        out[i] = x
        p += d
        if p >= 1:
            p -= 1
    return out


def saw(f, r, seconds=None, width=0.0):
    f = np.full(count(seconds), float(f)) if np.isscalar(f) else f
    return _saw(f, r.random(), width)


def adsr(seconds, a, d, s, rel):
    n, m = count(seconds), count(rel)
    t = np.arange(n) / SR
    env = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4)))
    return np.r_[env, env[-1] * np.exp(-5 * np.arange(m) / max(m, 1)) * np.linspace(1, 0, m)]


# ---- keys and pads ----------------------------------------------------------------------------------------

def epiano(r, note, seconds, v):
    """Struck tine beside a pickup: a pure tone bent by an uneven magnet, with a short bell on the attack."""
    f = hz(note)
    s = seconds + .35
    t = times(s)
    ring = 5.5 * (220 / f) ** .5
    body = np.exp(-t / ring * 1.6) * .6 + np.exp(-t / (ring * .25)) * .4
    c = f * t
    index = (.35 + 1.5 * v ** 1.6) * np.exp(-t / .5) + .18
    x = np.sin(TAU * c + index * np.sin(TAU * c)) * body
    x += np.sin(TAU * f * 7.13 * t) * np.exp(-t / .07) * .16 * v ** 2 * (f < 1800)
    x = x + .22 * v * x * x  # the pickup sits off centre
    x += lp(noise(r, s), 500) * np.exp(-t / .012) * .35 * v
    release = np.interp(t, [0, seconds, s], [1, 1, 0]) ** 2
    return hp(x, 40, 1) * release * np.minimum(t / .0015, 1) * v ** .8


def felt(r, note, seconds, v):
    """Soft upright piano: slightly stretched partials, two strings per note, hammer felt."""
    f = hz(note)
    s = seconds + .5
    t = times(s)
    out = np.zeros(len(t))
    stiff = .00018 * (f / 220) ** 1.2
    for h in range(1, 15):
        g = f * h * math.sqrt(1 + stiff * h * h)
        if g > 9000:
            break
        level = math.exp(-h / (1.8 + 3.2 * v)) * abs(math.sin(math.pi * h * .13)) * 2.2
        life = 3.6 * (220 / f) ** .45 / (1 + .32 * h)
        for d in (-.35, .4):
            out += level * np.sin(TAU * (g + d * (1 + .02 * h)) * t + r.random() * .6) * (np.exp(-t / life) * .75 + np.exp(-t / (life * .15)) * .25)
    out += bp(noise(r, s), 180, 1500, 1) * np.exp(-t / .018) * .5 * v
    release = np.interp(t, [0, seconds, s], [1, 1, 0]) ** 2.5
    return out * release * np.minimum(t / .003, 1) * v * .5


def organ(r, note, seconds, v):
    f = hz(note)
    env = adsr(seconds, .004, .05, .8, .03)
    t = np.arange(len(env)) / SR
    x = sum(a * np.sin(TAU * f * h * t + h) for h, a in ((.5, .5), (1, 1), (1.5, .35), (2, .6), (3, .3), (4, .25), (6, .1)) if f * h < 9000)
    return (np.tanh(x * .5) + bp(noise(r, len(env) / SR), 1500, 4000, 1) * np.exp(-t / .004) * .2) * env * v


def pad(r, note, seconds, v, bright=900, attack=1.2, release=2.2, voices=6):
    f = hz(note)
    env = adsr(seconds, min(attack, seconds * .6), 3, .85, release)
    n = len(env)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for k in range(voices):
        d = (k / (voices - 1) - .5) * 2
        wander = 1 + d * .0045 + .0012 * np.sin(TAU * (r.uniform(.07, .3) * t + r.random()))
        out += pan(saw(f * wander, r), d * .85)
    cut = bright * (.7 + .5 * v) * (1 + .35 * np.sin(TAU * (r.uniform(.05, .12) * t + r.random()))) * (.55 + .45 * env)
    return svf(out, cut, .75) * env[:, None] * v / voices * 1.6


def glass_pad(r, note, seconds, v):
    """Bowed glass: near-sine partials beating slowly."""
    f = hz(note)
    env = adsr(seconds, min(1.8, seconds * .5), 4, .9, 3.0)
    t = np.arange(len(env)) / SR
    out = np.zeros((len(env), 2))
    for h, a in ((1, 1), (2, .32), (3, .16), (4.02, .1), (5.98, .05)):
        if f * h > 10000:
            continue
        for d in (-1, 1):
            beat = 1 + .3 * np.sin(TAU * (r.uniform(.08, .35) * t + r.random()))
            out += pan(a * np.sin(TAU * (f * h + d * r.uniform(.15, .7)) * t + r.random() * 6) * beat, d * .7)
    return out * env[:, None] * v * .4


def stab(r, note, seconds, v, bright=2200, body=.16):
    """Short dub chord tone: detuned saws snapped shut by a filter."""
    f = hz(note)
    env = adsr(seconds, .003, .28, .12, .18)
    n = len(env)
    x = saw(f * .997, r, n / SR + .01)[:n] + saw(f * 1.004, r, n / SR + .01)[:n] + .6 * saw(f * .5, r, n / SR + .01, .5)[:n]
    t = np.arange(n) / SR
    return svf(x, 220 + bright * (.4 + .6 * v) * np.exp(-t / body), 1.6) * env * v * .4


def reed(r, note, seconds, v):
    """Blown free reed: buzzy, a little sour, breath pressure leaning into the pitch."""
    f = hz(note)
    env = adsr(seconds, .045, .2, .85, .09)
    n = len(env)
    t = np.arange(n) / SR
    bend = 1 - .012 * np.exp(-t / .05) + .004 * np.sin(TAU * 5.1 * t) * np.clip((t - .25) / .4, 0, 1)
    x = .6 * saw(f * bend, r, width=.28) + .5 * saw(f * bend * 1.003, r)
    x = lp(peak(peak(x, 780, 7, 1.4), 2100, 5, 1.6), 3400, 1)
    return hp(x + .05 * bp(noise(r, n / SR), 1500, 5000, 1), 180, 1) * env * (.9 + .1 * np.sin(TAU * 5.1 * t)) * v * .4


# ---- struck -----------------------------------------------------------------------------------------------

def vibes(r, note, seconds, v):
    f = hz(note)
    s = max(seconds + .8, 1.2)
    t = times(s)
    x = modes(s, [f, f * 4.0, f * 9.7], [4.2 * (260 / f) ** .4, 1.1, .25], [1, .22 * v, .10 * v], None, .0015)
    x += bp(noise(r, s), 500, 2500, 1) * np.exp(-t / .006) * .15 * v
    x *= 1 + .22 * np.sin(TAU * (4.6 * t + r.random()))
    return x * np.interp(t, [0, seconds + .3, s], [1, 1, 0]) * v * .7


def marimba(r, note, seconds, v):
    f = hz(note)
    s = .9
    x = modes(s, [f, f * 3.93, f * 9.3], [.75 * (260 / f) ** .5, .16, .05], [1, .28, .12 * v], None, .0008)
    return (x + bp(noise(r, s), 400, 2200, 1) * decay(s, .012) * .3) * v * .8


def bell(r, note, seconds, v):
    f = hz(note)
    return modes(4.0, [f, f * 2.0, f * 2.98, f * 4.21, f * 5.43], [3.6, 2.2, 1.4, .8, .4], [1, .4, .3, .15, .1], None, .002) * v * .5


# ---- strings and basses -----------------------------------------------------------------------------------

def upright(r, note, seconds, v):
    f = hz(note)
    s = seconds + .16
    x = pluck(r, f, s, 2.6, .52, 700 + 1500 * v, .22)
    t = times(s)
    x = x + .8 * np.sin(TAU * f * t + .3) * np.exp(-t / .9) * np.minimum(t / .008, 1) * .5
    x = peak(peak(x, 105, 4, 1), 720, 3, 1.2)
    x += bp(noise(r, s), 700, 2600, 1) * np.exp(-t / .008) * .10 * v
    return x * np.interp(t, [0, seconds, s], [1, 1, 0]) ** 1.5 * np.minimum(t / .003, 1) * v * .7


def nylon(r, note, seconds, v):
    f = hz(note)
    s = seconds + .5
    x = pluck(r, f, s, 2.8 * (200 / f) ** .3, .28, 1800 + 3200 * v, .16)
    x = peak(peak(x, 110, 3, 1.2), 230, 3, 1.4)
    t = times(s)
    return x * np.interp(t, [0, seconds + .1, s], [1, 1, 0]) ** 1.5 * v * .7


def sub(r, note, seconds, v):
    """Round dub bass: a sine with just enough warmth to be heard on small speakers."""
    f = hz(note)
    env = adsr(seconds, .008, .6, .75, .05)
    t = np.arange(len(env)) / SR
    pitch = f * (1 + .35 * np.exp(-t / .012))
    x = np.sin(TAU * phase(pitch))
    return (np.tanh(x * (1.1 + .9 * v)) * .8 + .34 * lp(saw(pitch, r), 520)) * env * v


def pulse_bass(r, note, seconds, v):
    f = hz(note)
    env = adsr(seconds, .004, .25, .55, .04)
    n = len(env)
    t = np.arange(n) / SR
    x = saw(np.full(n, f), r) * .6 + saw(np.full(n, f * 1.004), r, width=.4) * .5 + .6 * np.sin(TAU * f * t)
    return drive(svf(x, 130 + (500 + 1500 * v) * np.exp(-t / .11), 1.5) * .7, 1.3) * env * v


def tuba(r, note, seconds, v):
    return brass(r, note, seconds, v, bright=3.0, formant=(230, 480), attack=.028, scoop=.03, vibrato=0, air=.05)


# ---- wind -------------------------------------------------------------------------------------------------

def brass(r, note, seconds, v, bright=7.0, formant=(1150, 2300), attack=.022, scoop=.022, vibrato=.004, air=.03):
    """Lip-driven tube: the louder the moment, the more upper harmonics; the note is approached from just below."""
    f = hz(note)
    env = adsr(seconds, attack, .09, .78, .055)
    n = len(env)
    t = np.arange(n) / SR
    bend = 1 - scoop * np.exp(-t / .025) + vibrato * np.sin(TAU * (5.3 * t + r.random())) * np.clip((t - .28) / .3, 0, 1)
    bend *= 1 + .0008 * lp(noise(r, n / SR + .01)[:n], 9) * 25
    c = phase(f * bend)
    power = env * (.35 + .65 * v)
    reach = 1.1 + bright * power ** 1.4 * (330 / f) ** .45
    out = np.zeros(n)
    for h in range(1, 26):
        g = f * h
        if g > 11000:
            break
        lift = 1 + 1.1 * math.exp(-(math.log2(g / formant[0]) / .7) ** 2) + .7 * math.exp(-(math.log2(g / formant[1]) / .6) ** 2)
        out += lift * np.exp(-(h - 1) / reach) * np.sin(TAU * h * c + h * .4)
    out += bp(noise(r, n / SR + .01)[:n], 900, 4500, 1) * (air + .10 * np.exp(-t / .02))
    return out * env * v * .28


def trumpet(r, note, seconds, v):
    return brass(r, note, seconds, v, 8.0, (1250, 2500), .018)


def trombone(r, note, seconds, v):
    return brass(r, note, seconds, v, 8.5, (560, 1500), .026, .03)


def flugel(r, note, seconds, v):
    return brass(r, note, seconds, v, 3.2, (620, 1300), .05, .02, .006, .06)


def muted(r, note, seconds, v):
    """Trumpet into a stemless mute: thin, close, breathy."""
    x = brass(r, note, seconds, v, 7.0, (1500, 3200), .035, .018, .007, .09)
    return peak(hp(x, 520, 1), 1750, 7, 1.6) * 1.1


def baritone(r, note, seconds, v):
    """Low reed for the brass band's bottom end."""
    f = hz(note)
    env = adsr(seconds, .03, .1, .8, .06)
    n = len(env)
    t = np.arange(n) / SR
    pitch = f * (1 - .02 * np.exp(-t / .03) + .003 * np.sin(TAU * 5 * t) * np.clip((t - .3) / .3, 0, 1))
    x = saw(pitch, r) + .4 * saw(pitch, r, width=.35)
    x = peak(peak(lp(x, 900 + 2200 * v, 1), 480, 6, 1.3), 1150, 5, 1.5)
    return (x + .08 * bp(noise(r, n / SR + .01)[:n], 800, 4000, 1)) * env * v * .35


# ---- drums ------------------------------------------------------------------------------------------------
# The note argument tunes the drum where that makes sense; seconds is ignored.

def kick(r, note, seconds, v, top=150, low=48, length=.42, click=.35):
    f = smooth_curve(length, [(0, top * 2.2), (.012, top), (.07, low * 1.18), (length, low)])
    x = np.sin(TAU * phase(f)) * decay(length, length * .85, .001)
    x += click * bp(noise(r, length), 900, 5000, 1) * decay(length, .008)
    return drive(x, 1.4) * v


def kick_deep(r, note, seconds, v):
    return kick(r, note, seconds, v, 95, 43, .6, .12)


def kick_tight(r, note, seconds, v):
    return kick(r, note, seconds, v, 170, 56, .28, .5)


def snare(r, note, seconds, v):
    s = .32
    head = modes(s, [186, 331, 442], [.13, .09, .06], [1, .5, .3], r)
    wires = bp(noise(r, s), 1400, 9500, 1) * decay(s, .19) * (.45 + .4 * v)
    return drive(head * .7 + wires, 1.4) * v * .8


def rim(r, note, seconds, v):
    return (modes(.12, [820, 1710, 2480], [.045, .03, .02], [1, .7, .5], r, .0002) + bp(noise(r, .12), 900, 6000, 1) * decay(.12, .012)) * v * .8


def clap(r, note, seconds, v):
    out = silence(.3)
    for at in (0, .011, .021, .034):
        add(out, bp(noise(r, .25), 900, 5200, 1) * decay(.25, .025 if at < .03 else .17), at + r.uniform(0, .002))
    return out * v * .9


def _metal(r, seconds, freqs):
    t = times(seconds)
    return sum(np.sign(np.sin(TAU * f * r.uniform(.995, 1.005) * t + r.random() * 6)) for f in freqs) / len(freqs)


def hat(r, note, seconds, v):
    s = .09
    return hp(_metal(r, s, (317, 451, 587, 739, 863, 1021)) + .8 * noise(r, s), 7200) * decay(s, .045 + .03 * v) * v * .7


def hat_open(r, note, seconds, v):
    s = .42
    return hp(_metal(r, s, (317, 451, 587, 739, 863, 1021)) + .8 * noise(r, s), 6500) * decay(s, .34) * v * .6


def ride(r, note, seconds, v):
    s = 1.6
    freqs = np.sort(np.exp(r.uniform(math.log(420), math.log(9500), 60)))
    x = modes(s, freqs, 1.5 * (900 / freqs) ** .35 + .15, r.uniform(.2, 1, 60) * (freqs / 3000) ** .35, r, .0006) * .06
    ping = modes(s, [2950, 4380, 5600], [.35, .25, .2], [.18, .14, .1], r)
    return hp(x + ping * v + hp(noise(r, s), 6000) * decay(s, .5) * .05, 500, 1) * v


def crash(r, note, seconds, v):
    s = 2.6
    x = hp(noise(r, s), 2600) * decay(s, 1.9, .002) + .5 * hp(_metal(r, s, (283, 419, 541, 677, 811, 1103, 1301)), 3000) * decay(s, 1.5)
    return lp(x, 13000, 1) * v * .45


def shaker(r, note, seconds, v):
    s = .11
    t = times(s)
    return bp(noise(r, s), 4200, 11500, 1) * np.exp(-((t - .028) / .02) ** 2) * v


def tambourine(r, note, seconds, v):
    return (grains(r, .2, 900, 5500, 13000, (.0008, .004), decay(.2, .13, .004)) + hp(noise(r, .2), 7000) * decay(.2, .08) * .2) * v * .7


def brush_tap(r, note, seconds, v):
    return (bp(noise(r, .22), 900, 7500, 1) * decay(.22, .13, .003) + .3 * modes(.22, [205, 340], [.08, .05], [1, .5], r)) * v * .6


def brush_sweep(r, note, seconds, v):
    n = count(seconds)
    env = np.sin(np.linspace(0, math.pi, n)) ** 1.2
    return bp(r.standard_normal(n), 1300, 6500, 1) * env * (1 + .3 * lp(r.standard_normal(n), 30) * 10) * v * .3


def _skin(r, f, t60, bend, slap, v, s=.5):
    t = times(s)
    p = phase(f * (1 + bend * v * np.exp(-t / .03)))
    x = np.sin(TAU * p) * decay(s, t60, .0008) + .45 * np.sin(TAU * 1.59 * p) * decay(s, t60 * .5) + .25 * np.sin(TAU * 2.3 * p) * decay(s, t60 * .3)
    return x + bp(noise(r, s), 700, 5500, 1) * decay(s, .02) * slap


def conga(r, note, seconds, v):
    return _skin(r, hz(note), .28, .10, .3, v) * v * .8


def conga_slap(r, note, seconds, v):
    return (_skin(r, hz(note) * 1.3, .07, .06, 1.3, v, .2) + bp(noise(r, .2), 1200, 4500, 1) * decay(.2, .05) * .8) * v * .7


def conga_mute(r, note, seconds, v):
    return _skin(r, hz(note), .06, .04, .4, v, .2) * v * .7


def timbale(r, note, seconds, v):
    f = hz(note)
    return (_skin(r, f, .3, .05, .8, v) + .35 * plate(r, .5, f * 2.4, 14, .25, .8, .4)) * v * .7


def big_drum(r, note, seconds, v):
    f = hz(note)
    return drive(_skin(r, f, .55, .25, .25, v, .9), 1.3) * v


def tom(r, note, seconds, v):
    return drive(_skin(r, hz(note), .36, .18, .5, v, .6), 1.3) * v * .9


def clave(r, note, seconds, v):
    return modes(.12, [2210, 4730], [.06, .025], [1, .3], r, .0002) * v * .7


def cowbell(r, note, seconds, v):
    x = modes(.35, [612, 921, 1522, 2380], [.16, .14, .08, .05], [1, .9, .4, .3], r, .0003)
    return drive(x, 1.5) * v * .6


def scraper(r, note, seconds, v):
    s = max(.08, min(seconds, .32))
    out = silence(s + .05)
    n = int(s * 85)
    for k in range(n):
        add(out, clave_tick(r), (k / n) ** .85 * s, .4 + .6 * k / n)
    return out * v * .6


def clave_tick(r):
    return modes(.02, [r.uniform(2300, 2700), 4100], [.008, .005], [1, .5], r, .0001)


if os.environ.get("PLAYERS") == "recorded":  # the same tunes by the CC0 orchestra, see players.py
    from .players import EVERY
    globals().update(EVERY)
