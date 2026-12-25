"""Skelmar's trams: motor, wheels, the squeal of a bend, the bell, the doors and their chime.

The three loops are recorded, so to speak, at 4 m/s, and the game changes their pitch with the speed."""
from catalogue import sound
from dsp import *
from effects_object import clack


@sound("tram_motor", "machine", loop=True, ogg=True, level=-23, unit=7.0, reach=110, pitch=0.0)
def _(r, i):
    """Gears and an inverter: a row of tones that rise with the wheels, slightly out of tune with each other."""
    seconds = 5.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    x = np.zeros(n)
    for f, a, wobble in ((62, .5, .4), (124, .75, .6), (186, .4, .2), (248, .55, .8), (372, .42, .4), (497, .3, .6), (744, .2, 1.0), (993, .16, .8), (1488, .07, 1.2), (2236, .035, 1.0)):
        for off in (-0.2, 0.2):
            x += 0.5 * a * np.sin(TAU * whole(f + off) * t + r.uniform(0, TAU) + 0.35 * np.sin(TAU * whole(wobble) * t + r.uniform(0, TAU)))
    x *= 0.88 + 0.12 * ring_lfo(n, r, 0.0, 1.0, 1, 7)
    air = ring_shape(n, band(180, 1500, 2, -3), r)
    return x / np.std(x) + 0.32 * air / np.std(air)


@sound("tram_rails", "machine", loop=True, ogg=True, level=-22, unit=6.0, reach=90, pitch=0.0)
def _(r, i):
    """Steel on steel: a low rolling roar, a singing rail, and the joints of a street track now and then."""
    seconds = 6.0
    n = count(seconds)
    roar = ring_shape(n, band(45, 260, 2, -2), r) * ring_lfo(n, r, .7, 1, 2, 18)
    grind = ring_shape(n, band(500, 2300, 1, -3), r) * ring_lfo(n, r, .45, 1, 3, 26)
    ring = ring_shape(n, band(2900, 3500, 4), r) * ring_lfo(n, r, .1, 1, 1, 9)
    out = roar / np.std(roar) + 0.4 * grind / np.std(grind) + 0.1 * ring / np.std(ring)
    for at, g in ((0.35, 1.0), (0.62, .8), (2.9, .7), (3.17, .6), (4.8, .45), (5.07, .4)):
        ring_add(out, clack(r, 520, 0.2, 0.05, 1.4), at, 2.4 * g)
    return out


@sound("tram_squeal", "machine", loop=True, ogg=True, level=-25, unit=6.0, reach=85, pitch=0.0)
def _(r, i):
    """Flanges in a bend: a few wavering whistles that come and go."""
    seconds = 7.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    out = np.zeros(n)
    for f, a in ((1130, 1.0), (1690, .5), (2270, .55), (3390, .22), (4110, .12)):
        waver = 5.0 * np.sin(TAU * whole(0.43) * t + r.uniform(0, 6)) + 2.4 * np.sin(TAU * whole(3.7) * t + r.uniform(0, 6))
        out += a * np.sin(TAU * whole(f) * t + waver) * ring_lfo(n, r, .0, 1, 1, 6) ** 1.5
    rub = ring_shape(n, band(900, 3800, 1, -2), r) * ring_lfo(n, r, .3, 1, 2, 16)
    return out / np.std(out) + 0.35 * rub / np.std(rub)


@sound("tram_bell", "signal", 2, level=-17, unit=9.0, reach=160)
def _(r, i):
    """A foot gong under the cab: two strokes, or three when it is in a hurry."""
    out = silence(1.9)
    f = 932
    for k, at in enumerate(((0.0, 0.21), (0.0, 0.15, 0.30))[i]):
        add(out, modes(1.5, [f, f * 1.52, f * 2.41, f * 2.98, f * 4.3, f * 5.7], [1.1, .8, .55, .4, .22, .12], [1, .55, .5, .3, .2, .1], r, 0.0004), at, 0.9 if k else 1.0)
        add(out, clack(r, 1900, 0.04, 0.02, 0.3), at, 0.35)
    return fade(out, 0.0003, 0.4)


@sound("tram_chime", "signal", 1, level=-23, unit=5.0, reach=60)
def _(r, i):
    """The doors are about to shut: three falling notes, soft enough to hear all day."""
    out = silence(1.6)
    for f, at in ((880.0, 0.0), (698.5, 0.22), (587.3, 0.44)):
        length = 0.9
        t = times(length)
        tone = sum(a * np.sin(TAU * f * k * t) for k, a in ((1, 1.0), (2, .22), (3, .1), (4.02, .05)))
        add(out, tone * decay(length, 0.7, 0.006), at, 0.5)
    return fade(out, 0.002, 0.2)


@sound("tram_doors", "foley", 2, level=-23, unit=5.0, reach=55)
def _(r, i):
    """The leaves are pushed out, then run along the side on rollers and meet their stops."""
    out = silence(1.7)
    hiss = curve(0.5, [(0, 0), (0.02, 1), (0.2, .4), (0.5, 0)])
    add(out, bp(noise(r, 0.5), 1500, 7000, 1) * hiss, 0.0, 0.28)
    add(out, clack(r, 700, 0.12, 0.05, 0.9), 0.05, 0.55)
    run = 1.05
    roll = bp(noise(r, run), 250, 1500, 1) * np.sin(np.linspace(0, math.pi, count(run))) ** 0.7
    add(out, roll * (0.8 + 0.2 * np.sin(TAU * 17 * times(run))), 0.18, 0.22)
    t = times(run)
    whirr = np.sin(TAU * phase(smooth_curve(run, [(0, 210), (0.25, 330), (0.8, 330), (run, 240)]))) * np.sin(np.linspace(0, math.pi, len(t))) ** 0.6
    add(out, whirr, 0.18, 0.07)
    add(out, clack(r, 430, 0.18, 0.07, 1.3), 1.2, 0.7)
    return fade(out, 0.001, 0.2)
