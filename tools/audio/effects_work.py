"""Bus, refuse lorry and the armed helicopter: doors, the press and a rocket leaving. All synthesised.

Chosen by the user by ear on 28 Dec 2026: do not change them without asking."""
from catalogue import sound
from dsp import *
from effects_object import clack
from engines import _roar


@sound("bus_doors", "foley", 2, level=-22, unit=5.0, reach=55, pitch=0.02)
def _(r, i):
    """Air into the cylinders, two pairs of leaves swinging round, rubber edges meeting, and the valve letting go."""
    out = silence(1.75)
    add(out, clack(r, 520, .1, .04, .8), 0, .5)
    s = .95
    air = curve(s, [(0, 0), (.015, 1), (.16, .55), (.7, .4), (s, 0)])
    add(out, svf(noise(r, s), 1700 + 1500 * air, .8, "bp") * air, .01, .5)
    swing = np.sin(np.linspace(0, math.pi, count(s))) ** .8
    add(out, bp(noise(r, s), 130, 600, 1) * swing, .1, .5)
    for at, gain in ((.98, .9), (1.05, .65)):  # the second pair is a little late
        thud = modes(.22, [74, 118, 205], [.10, .07, .04], [1, .7, .4], r, .002) + lp(noise(r, .22), 700, 1) * decay(.22, .05, .002) * .5
        add(out, thud, at + r.uniform(-.01, .01), gain)
    add(out, bp(noise(r, .4), 2200, 8000, 1) * curve(.4, [(0, 0), (.01, 1), (.09, .3), (.4, 0)]), 1.18, .5)
    return fade(out, .001, .15)


@sound("refuse_press", "machine", loop=True, ogg=True, level=-20, unit=7.0, reach=110, pitch=0.0)
def _(r, i):
    """The pump under the hopper: a whine that sags as the load comes on, oil in the pipes, and sheet metal giving way."""
    seconds = 5.0
    n = count(seconds)
    t = np.arange(n) / SR
    strain = .5 - .5 * np.cos(TAU * t / seconds)
    cycles = np.cumsum(268 - 34 * strain) / SR
    cycles *= round(cycles[-1]) / cycles[-1]
    whine = sum(a * np.sin(TAU * k * cycles + k) for k, a in ((1, 1), (2, .7), (3, .5), (4, .22), (7, .16), (9, .12)))
    drone = sum(a * np.sin(TAU * round(f * seconds) / seconds * t) for f, a in ((43, 1), (86, .8), (129, .45), (172, .3)))
    oil = ring_shape(n, band(500, 3200, 1, -4), r)
    out = whine / np.std(whine) * (.5 + .4 * strain) + drone / np.std(drone) * .7 + oil / np.std(oil) * (.22 + .25 * strain)
    for _ in range(7):
        at = r.uniform(.25, .7) * seconds
        crunch = modes(.35, r.uniform(140, 900, 6), r.uniform(.05, .16, 6), r.uniform(.4, 1, 6), r, .002) + grains(r, .35, 90, 500, 3500) * .6
        ring_add(out, crunch / (np.std(crunch) + 1e-9) * decay(.35, .3, .003), at, r.uniform(.3, .75))
    return out


@sound("craft_rocket_away", "impact", 2, level=-11, unit=18.0, reach=520, pitch=0.03)
def _(r, i):
    """Out of the tube with a crack, then a tearing hiss that falls as it draws away."""
    s = 1.9
    out = silence(s)
    add(out, clack(r, 900, .06, .03, .9), 0, .5)
    kick = np.sin(TAU * phase(curve(.35, [(0, 150), (.06, 70), (.35, 45)]))) * decay(.35, .22, .001)
    add(out, kick, .012, 1.0)
    away = curve(s, [(0, 0), (.02, 1), (.12, .85), (.5, .4), (1.1, .13), (s, 0)])
    tear = _roar(r, count(s), ring=False)
    add(out, svf(tear, 500 + 5200 * away, .8, "lp") * away, .012, 1.2)
    add(out, svf(noise(r, s), 900 + 4200 * away ** .7, 1.8, "bp") * away, .012, .55)
    return fade(drive(out, 1.4), .0005, .3)
