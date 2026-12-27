"""Rooms one can use: bells and bowls, the arcade's voices, darts, scissors and a piano."""
from catalogue import sound
from dsp import *
from interface import phrase
from music.instruments import felt


@sound("kitchen_bell", "foley", 2, volume=2, reach=60)
def _(r, i):
    """A small ship's bell, struck once."""
    f = [742, 748][i]
    out = modes(2.6, [f, f * 1.51, f * 2.01, f * 2.74, f * 3.76, f * 5.1], [2.1, 1.3, .9, .5, .3, .15], [1, .5, .55, .35, .22, .12], r, 0.0004)
    add(out, hp(noise(r, 0.02), 2500, 1) * decay(0.02, 0.006), 0, 0.25)
    return fade(out, 0.0004, 0.4)


@sound("bowl_down", "foley", 3)
def _(r, i):
    out = silence(0.4)
    f = r.uniform(1500, 1850)
    add(out, modes(0.3, [f, f * 1.72, f * 2.9], [.09, .06, .03], [1, .6, .35], r, 0.0004), 0.003, 0.5)
    add(out, modes(0.2, [170, 290, 430], [.05, .04, .03], [1, .7, .4], r, 0.001), 0.003, 0.7)
    add(out, modes(0.2, [f * 1.05, f * 1.8], [.05, .03], [1, .5], r, 0.0004), r.uniform(0.05, 0.08), 0.2)
    return fade(out, 0.0004, 0.08)


@sound("pour", "foley", 2)
def _(r, i):
    """A glass filling: the note climbs as the air above gets shorter."""
    seconds = 1.1
    rise = curve(seconds, [(0, 480), (seconds, 1150)])
    out = svf(noise(r, seconds), rise, 7.0, "bp") * 0.8 + bp(noise(r, seconds), 1800, 6000, 1) * 0.10
    return fade(out * (0.75 + 0.25 * lp(noise(r, seconds), 18) * 6), 0.06, 0.16)


@sound("scissors", "foley", 3)
def _(r, i):
    out = silence(0.75)
    at = 0.01
    while at < 0.6:
        add(out, hp(noise(r, 0.05), 3800, 1) * np.linspace(0.2, 1, count(0.05)) ** 2, at, 0.22)
        add(out, modes(0.08, [4100, 6300, 8800], [.03, .02, .012], [1, .6, .4], r, 0.0003), at + 0.05, 0.3)
        at += r.uniform(0.13, 0.2)
    return fade(out, 0.002, 0.06)


@sound("dart_hit", "interface", 2, level=-20)
def _(r, i):
    out = silence(0.3)
    add(out, modes(0.2, [190, 330, 540], [.05, .035, .02], [1, .6, .4], r, 0.0008), 0.002, 0.9)
    add(out, bp(noise(r, 0.03), 700, 3500, 1) * decay(0.03, 0.01), 0.002, 0.6)
    return fade(out, 0.0004, 0.05)


@sound("coin", "foley", 3)
def _(r, i):
    out = silence(0.6)
    f = r.uniform(3300, 3900)
    for at, gain in ((0.002, 1.0), (0.11, .5), (0.19, .35), (0.31, .5)):
        add(out, modes(0.2, [f, f * 1.43, f * 2.2], [.07, .05, .03], [1, .6, .4], r, 0.0003), at, gain * 0.5)
    return fade(out, 0.0004, 0.08)


def pip(freq, seconds, shape=0.3):
    """An old machine's voice: a square with its edges taken off."""
    x = np.sign(np.sin(phase(np.full(count(seconds), float(freq)))) + shape)
    return lp(x - x.mean(), 4200) * decay(seconds, seconds * 0.7, 0.002)


@sound("arcade_start", "interface", level=-24)
def _(r, i):
    out = silence(0.62)
    for k, f in enumerate((293.7, 440.0, 587.3, 880.0)):
        add(out, pip(f, 0.2), k * 0.09, 0.4)
    return fade(out, 0.001, 0.08)


@sound("arcade_good", "interface", level=-27)
def _(r, i):
    out = silence(0.2)
    add(out, pip(880, 0.07), 0, 0.4)
    add(out, pip(1174.7, 0.11), 0.06, 0.4)
    return fade(out, 0.001, 0.03)


@sound("arcade_bad", "interface", level=-23)
def _(r, i):
    seconds = 0.36
    x = np.sign(np.sin(phase(curve(seconds, [(0, 220), (seconds, 70)])))) * 0.4 + lp(noise(r, seconds), 1800) * 0.7
    return fade(lp(x, 2600) * decay(seconds, 0.2, 0.002), 0.001, 0.06)


@sound("arcade_over", "interface", level=-24)
def _(r, i):
    out = silence(1.05)
    for k, f in enumerate((440.0, 349.2, 293.7, 220.0)):
        add(out, pip(f, 0.3), k * 0.17, 0.4)
    return fade(out, 0.001, 0.2)


# The piano at the Pilot's Rest: D4 to F5, a little out of tune, as Halina's mother left it.
NOTES = [62, 64, 65, 67, 69, 71, 72, 74, 76, 77]
for number, note in enumerate(NOTES):
    def make(r, i, note=note):
        x = felt(r, note + r.uniform(-0.09, 0.09), 1.7, 0.72)
        return fade(np.asarray(x, float), 0.001, 0.4)
    sound(f"piano_{number + 1}", "interface", level=-19, bus="Effects", voices=2)(make)
