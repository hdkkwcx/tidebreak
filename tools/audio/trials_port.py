"""Sounds of the port of Tarrowmouth that wait for the user's ear. Only listen.py imports this, so the game does not know them.

Once chosen, a sound moves to effects_object.py or effects_places.py under the same id and seed.
"""
from catalogue import sound
from dsp import *
from effects_object import clack


@sound("ship_horn", "spot", 2, level=-13, unit=90.0, reach=2500, pitch=0.01)
def _(r, i):
    """A ship of two hundred metres: one plate the size of a table, blown by steam. So low that one hears the overtones and feels the rest."""
    length = (4.6, 2.2)[i]
    n = count(length + 0.7)
    t = np.arange(n) / SR
    env = np.interp(t, [0, 0.10, 0.45, length, length + 0.6], [0, 0.35, 1, 0.95, 0])
    out = np.zeros(n)
    for f, g in ((55.0, 1), (69.3, .75), (82.4, .5)):
        bend = f * (1 - 0.05 * np.exp(-t / 0.2) - 0.06 * np.clip((t - length) / 0.6, 0, 1))
        cycles = phase(bend * (1 + 0.04 * lp(noise(r, n / SR), 5)[:n]))
        # The plate slaps its seat once a cycle: strongest from the second to the fifth partial.
        out += g * sum(np.sin(TAU * k * cycles + 0.6 * k * k) * (k / (1 + (k / 2.6) ** 3)) for k in range(1, 34))
    out = out / np.std(out)
    breath = bp(noise(r, n / SR), 250, 1900, 1)[:n]
    out = drive((out + 0.22 * breath / np.std(breath)) * env * 0.5, 1.6)
    wet = signal.oaconvolve(out, street_ir(r, 4.5, 11, 0.5, 2.9, 620))  # the far side of the basin, and the hills
    out = np.r_[out, np.zeros(len(wet) - n)] + wet * 0.55
    return fade(lp(out, 1900, 1)[:count(length + 4.2)], 0.02, 1.6)


@sound("crane_motor", "machine", loop=True, ogg=True, level=-22, unit=12.0, reach=220, pitch=0.0)
def _(r, i):
    """A winch in a steel house far up: gears that growl, a motor that whines over them, and ropes that run over wheels."""
    seconds = 6.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    x = np.zeros(n)
    for f, a, wobble in ((48, .6, .5), (96, .5, .3), (143, .55, .8), (286, .4, .5), (429, .22, .9), (861, .20, .6), (1722, .10, 1.1), (2583, .04, .7)):
        for off in (-0.17, 0.17):
            x += 0.5 * a * np.sin(TAU * whole(f + off) * t + r.uniform(0, TAU) + 0.5 * np.sin(TAU * whole(wobble) * t + r.uniform(0, TAU)))
    teeth = ring_shape(n, band(300, 2400, 1, -3), r) * (0.55 + 0.45 * np.cos(TAU * whole(23.8) * t)) ** 2
    ropes = ring_shape(n, band(900, 4200, 1, -4), r) * (0.7 + 0.3 * np.cos(TAU * whole(3.1) * t))
    return x / np.std(x) + 0.5 * teeth / np.std(teeth) + 0.22 * ropes / np.std(ropes)


@sound("container_down", "impact", 3, level=-12, unit=18.0, reach=450, pitch=0.03)
def _(r, i):
    """Twenty tonnes on concrete: the four corners one after the other, a box of sheet steel that booms, doors that rattle after it."""
    out = silence(3.2)
    for k, at in enumerate(np.cumsum([0.004, *r.uniform(0.018, 0.07, 3)])):
        add(out, clack(r, r.uniform(420, 620), 0.12, 0.05, 0.8), at, 0.7 - 0.1 * k)
        add(out, modes(0.5, [41, 63, 88], [.30, .22, .14], [1, .7, .4], r, 0.002), at, 0.5 - 0.08 * k)
    add(out, plate(r, 2.6, r.uniform(62, 74), 52, 1.9, 1.0, 0.35), 0.01, 1.1)
    add(out, modes(2.0, [58, 74.5, 97, 121], [1.1, .9, .7, .5], [1, .8, .6, .4], r, 0.004), 0.012, 0.35)
    for at in 0.16 + np.sort(r.uniform(0, 0.5, 7)):
        add(out, clack(r, r.uniform(1300, 2300), 0.06, 0.025, 0.6), at, 0.16 * math.exp(-(at - 0.16) * 3))
    wet = signal.oaconvolve(out, street_ir(r, 1.8, 7, 0.12, 0.9, 1800))
    return fade(out + 0.28 * wet[:len(out)], 0.0008, 0.9)


@sound("twistlock", "foley", 3, level=-17, unit=9.0, reach=220, pitch=0.03)
def _(r, i):
    """Four cones turn by a quarter in the corners of the box and strike their stops, nearly together."""
    out = silence(1.3)
    hiss = bp(noise(r, 0.22), 700, 5200, 1)
    add(out, hiss / np.std(hiss) * 0.05 * np.interp(np.arange(len(hiss)) / SR, [0, .03, .17, .22], [0, 1, .8, 0]), 0.0, 1)
    for at in 0.19 + np.sort(r.uniform(0, 0.055, 4)):
        add(out, clack(r, r.uniform(700, 950), 0.1, 0.045, 0.7), at, 0.6)
        add(out, modes(0.7, [310 * r.uniform(.97, 1.03), 742, 1180, 1905], [.45, .3, .2, .12], [1, .6, .5, .25], r), at, 0.35)
    add(out, plate(r, 0.9, r.uniform(95, 115), 30, 0.7, 0.9, 0.5), 0.2, 0.22)
    return fade(out, 0.002, 0.35)


@sound("crane_gong", "spot", 1, level=-17, reach=260, unit=12.0)
def _(r, i):
    """When a box comes down over people's heads: a gong under the cab, struck twice."""
    out = silence(2.6)
    for at, g in ((0.0, 1.0), (0.27, 0.8)):
        f = 622
        add(out, modes(2.2, [f * .5, f, f * 1.52, f * 2.44, f * 3.41, f * 4.9], [1.2, 1.6, 1.0, .6, .35, .2], [.35, 1, .55, .4, .25, .12], r), at, g)
        add(out, clack(r, 1500, 0.03, 0.02), at, 0.35)
    return fade(out, 0.0004, 0.5)
