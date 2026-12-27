"""Helicopters: the beat of the blades, the turbine, and blades that hit something. All synthesised.

The loops are made at full speed, and the game slows them while the rotor spins up or runs down."""
from catalogue import sound
from dsp import *
from effects_object import clack


def beat(r, rate, beats, deep, slap, seconds):
    """One push of air for each blade that passes, no two quite alike, over the wash they leave behind."""
    n = count(seconds)
    out = np.zeros(n)
    for k in range(beats):
        length = min(0.9 / rate, 0.11)
        t = times(length)
        g = r.uniform(0.82, 1.0) * (1.0 if k % 2 else 0.9)
        body = np.sin(TAU * (deep * t + deep * 0.030 * (1 - np.exp(-t / 0.030)))) * np.exp(-t / (0.24 / rate)) * np.minimum(t / 0.004, 1.0)
        snap = band_noise(r, len(t), 260, 1500) * np.exp(-t / 0.013) * np.minimum(t / 0.002, 1.0)
        ring_add(out, g * (body + slap * snap), k / rate, 1.0)
    air = ring_shape(n, band(70, 900, 2, -4), r)
    pulse = 0.55 + 0.45 * np.cos(TAU * rate * np.arange(n) / SR - 0.7)
    return out / np.std(out) + 0.42 * air / np.std(air) * pulse


def band_noise(r, n, low, high):
    x = ring_shape(max(n, 64), band(low, high, 2, -2), r)[:n]
    return x / max(np.std(x), 1e-9)


@sound("rotor_light", "machine", loop=True, ogg=True, level=-17, unit=16.0, reach=700, pitch=0.0)
def _(r, i):
    """Four short blades: a quick, dry flutter."""
    return beat(r, 20.0, 60, 74.0, 0.30, 3.0)


@sound("rotor_heavy", "machine", loop=True, ogg=True, level=-15, unit=22.0, reach=900, pitch=0.0)
def _(r, i):
    """Five long ones: slower, and felt in the chest."""
    return beat(r, 13.0, 52, 48.0, 0.22, 4.0)


@sound("turbine", "machine", loop=True, ogg=True, level=-24, unit=8.0, reach=200, pitch=0.0)
def _(r, i):
    """Compressor tones that waver a little against each other, gears below them and a steady rush of hot air."""
    seconds = 5.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    x = np.zeros(n)
    for f, a, wobble in ((412, .35, .4), (824, .22, .6), (1846, .5, .8), (2790, .34, .6), (3692, .22, 1.0), (5538, .08, 1.2)):
        for off in (-0.4, 0.4):
            x += 0.5 * a * np.sin(TAU * whole(f + off) * t + r.uniform(0, TAU) + 0.5 * np.sin(TAU * whole(wobble) * t + r.uniform(0, TAU)))
    rush = ring_shape(n, band(500, 5200, 1, -3), r) * ring_lfo(n, r, .85, 1, 2, 14)
    return 0.6 * x / np.std(x) + 1.0 * rush / np.std(rush)


@sound("blade_strike", "foley", 3, level=-13, unit=12.0, reach=220)
def _(r, i):
    """Blades against something hard: a run of cracks, each a little weaker, with a splintering edge."""
    out = silence(0.7)
    for k in range(3 + i):
        at = 0.055 * k + r.uniform(0, 0.008)
        add(out, clack(r, 760 + 190 * i, 0.12, 0.035, 0.9), at, 1.0 - 0.16 * k)
        add(out, clack(r, 2600, 0.05, 0.02, 1.4), at + 0.002, 0.5 - 0.08 * k)
    out = np.tanh(3.5 * out / np.max(np.abs(out)))  # bare cracks are all peak, and would come out too quiet
    return fade(out, 0.0004, 0.2)


@sound("propellers", "machine", loop=True, ogg=True, level=-15, unit=26.0, reach=1100, pitch=0.0)
def _(r, i):
    """Two big propellers turning almost together: a deep drone that swells and sinks as they drift apart."""
    seconds = 6.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    x = np.zeros(n)
    for base, side in ((84.0, 1.0), (84.67, 0.86)):
        for k, a in enumerate((1.0, .62, .44, .25, .16, .10, .06), 1):
            x += side * a * np.sin(TAU * whole(base * k) * t + r.uniform(0, TAU))
    air = ring_shape(n, band(120, 1600, 1, -5), r)
    pulse = 0.7 + 0.3 * np.sin(TAU * whole(84.0) * t)
    whine = sum(a * np.sin(TAU * whole(f) * t + r.uniform(0, TAU)) for f, a in ((1310, .5), (2620, .3), (3480, .2)))
    return np.tanh(0.9 * x / np.std(x)) + 0.38 * pulse * air / np.std(air) + 0.07 * whine


@sound("field_siren", "signal", loop=True, level=-13, unit=60.0, reach=1300)
def _(r, i):
    """The alarm of Sollen Field: a rotor siren that winds up, holds and runs down, with a second one a third above."""
    seconds = 9.0
    n = count(seconds)
    t = np.arange(n) / SR
    rise = np.interp(t, [0, 3.2, 5.6, 9.0], [0.0, 1.0, 1.0, 0.0])
    rise = 0.5 - 0.5 * np.cos(np.pi * rise)
    out = np.zeros(n)
    for low, high, g in ((196.0, 415.0, 1.0), (246.0, 520.0, 0.6)):
        cycles = np.cumsum(low + (high - low) * rise) / SR
        cycles *= round(cycles[-1]) / cycles[-1]
        out += g * sum(a * np.sin(TAU * k * cycles) for k, a in ((1, 1), (2, .45), (3, .42), (4, .15), (5, .2), (7, .1), (9, .05)))
    out *= 0.45 + 0.55 * rise
    out = drive(out * 0.5, 1.5)
    far = np.zeros(count(1.2))  # it comes back off the hangars and the hill
    far[0] = 1
    for at, g in ((0.16, .22), (0.31, .16), (0.52, .12), (0.86, .08)):
        far[count(at)] = g
    return ring_convolve(out, far)
