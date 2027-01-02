"""Sounds that wait for the user's ear. Only listen.py imports this, so the game does not know them.

Once chosen, a sound moves to the module of its kind (engines.py, effects_air.py, effects_object.py) under the same id and seed.
"""
import engines
from catalogue import sound
from dsp import *
from effects_air import band_noise
from effects_object import _horn, clack

# ---- cars --------------------------------------------------------------------------------------------------

NEW = {
    # Five cylinders under a big empty box: a warble between four and six, deep, with a turbine one can hear.
    "van_diesel": dict(
        name="Van diesel", rpms=[750, 1150, 1700, 2450, 3350, 4400], base=1700, idle=750, redline=4600,
        offsets=[0, .2, .4, .6, .8], uneven=.16, width=.036, jitter=.05, knock=.75, whistle=.16,
        pipe=[(47, .10, 1.3), (94, .075, 1.1), (148, .055, .9), (225, .04, .75), (360, .03, .5), (610, .018, .32), (1050, .011, .16)],
        intake=(140, 520, .55), ticks=.26, push=1.8, dark=2700),
    # Two banks of two that share one short pipe unevenly: a low burble, rough on the pedal.
    "off_road": dict(
        name="Off-roader", rpms=[750, 1250, 1950, 2850, 3900, 5100], base=1950, idle=750, redline=5400,
        offsets=[0, .215, .5, .715], uneven=.24, width=.044, jitter=.055, knock=0.0, whistle=0.0,
        pipe=[(66, .085, 1.1), (132, .065, 1.1), (215, .05, 1.0), (340, .036, .85), (540, .025, .65), (860, .016, .42), (1400, .01, .24), (2200, .007, .12)],
        intake=(210, 760, .75), ticks=.36, push=2.2, dark=3600),
}
engines.SPECS.update(NEW)
for _id, _spec in NEW.items():
    engines.CHARACTERS[_id] = dict(name=_spec["name"], idle=_spec["idle"], redline=_spec["redline"], base=_spec["base"], rpms=_spec["rpms"],
                                   layers=[dict(load=f"engine_{_id}_load_{k}", coast=f"engine_{_id}_coast_{k}") for k in range(len(_spec["rpms"]))])
    for _k, _rpm in enumerate(_spec["rpms"]):
        for _name, _load in (("load", 1.0), ("coast", 0.12)):
            sound(f"engine_{_id}_{_name}_{_k}", "engine", loop=True, stretch=_rpm / _spec["base"])(engines.loop(_id, _rpm, _load))
    sound(f"engine_{_id}_start", "foley", level=-18, unit=6.0, reach=70, pitch=0.01)(engines._start(_id))


@sound("horn_bus", "signal", loop=True, unit=14.0)
def _(r, i):
    """Two round trumpets a fourth apart, blown by air: softer at the edge than the lorry's three and a little higher."""
    x = _horn(r, 1.0, (208, 277), 980, 0.03)
    breath = ring_shape(len(x), band(500, 3200, 1, -4), r)
    return x / np.std(x) + 0.10 * breath


# ---- the light plane -------------------------------------------------------------------------------------------
# Its engine turns the propeller without gears: 2300 a minute, two blades, so both loops share one pitch in the game.

TURNS = 2300 / 60.0

engines.SPECS["flat_four"] = dict(
    name="Light plane", rpms=[2300], base=2300, idle=700, redline=2500,
    offsets=[0, .25, .5, .75], uneven=.20, width=.052, jitter=.045, knock=0.0, whistle=0.0,
    pipe=[(77, .05, .8), (153, .05, 1.1), (250, .038, 1.1), (400, .028, .95), (640, .018, .7), (1020, .012, .5), (1650, .008, .28), (2500, .006, .14)],
    intake=(240, 900, .5), ticks=.22, push=2.4, dark=4200)


@sound("plane_engine", "machine", loop=True, ogg=True, level=-17, unit=14.0, reach=600, pitch=0.0)
def _(r, i):
    """Four big cylinders with hardly a silencer: a flat, hoarse blare."""
    whole = 100  # cycles, 5.2 s
    n = round(whole * 120 / 2300 * SR)
    return engines.combustion(r, engines.SPECS["flat_four"], np.arange(n) * whole / n, 0.9, True)


@sound("propeller_light", "machine", loop=True, ogg=True, level=-17, unit=18.0, reach=800, pitch=0.0)
def _(r, i):
    """Two blades, twice each turn. The tips come near the speed of sound, which makes a thin buzz over the hum."""
    turns = 200
    n = round(turns / TURNS * SR)
    at = np.arange(n) * turns / n
    blade = at * 2
    x = np.zeros(n)
    for k in range(1, 26):
        x += math.exp(-k / 7.0) * np.cos(TAU * k * blade + 0.35 * k) * (1 + 0.10 * np.cos(TAU * at + k))  # one blade is a little better than the other
    x *= ring_lfo(n, r, 0.82, 1, 3, 16)
    air = ring_shape(n, band(180, 2600, 1, -4), r) * (0.55 + 0.45 * np.cos(TAU * blade - 0.8))
    return np.tanh(0.8 * x / np.std(x)) + 0.45 * air / np.std(air)


@sound("stall_horn", "signal", loop=True, level=-20, unit=5.0, reach=60, pitch=0.0)
def _(r, i):
    """A reed in the wing that the thinning air sucks on: a nasal, unsteady wail."""
    seconds = 3.0
    n = count(seconds)
    f = 610 * (1 + 0.012 * (ring_lfo(n, r, -1, 1, 4, 22)))
    cycles = np.cumsum(f) / SR
    cycles *= round(cycles[-1]) / cycles[-1]
    x = sum(a * np.sin(TAU * k * cycles + 0.4 * k) for k, a in ((1, .7), (2, 1), (3, .8), (4, .35), (5, .4), (6, .15), (7, .18), (9, .08)))
    x *= ring_lfo(n, r, 0.6, 1, 6, 30)
    return x + 0.22 * np.std(x) * ring_shape(n, band(700, 4500, 1, -3), r)


# ---- the cargo plane ---------------------------------------------------------------------------------------

@sound("turboprop", "machine", loop=True, ogg=True, level=-20, unit=14.0, reach=500, pitch=0.0)
def _(r, i):
    """Two turbines that drive propellers through gears: a hard whistle on top, a growl from the gears, and hot gas roaring out of the sides."""
    seconds = 6.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    x = np.zeros(n)
    for side, off in ((1.0, 0.0), (0.8, 3.5)):  # the second engine a hair quicker, so that the two beat
        for f, a in ((231, .5), (462, .4), (693, .22), (1120, .35), (2240, .5), (3360, .22), (4480, .10)):
            f += off * f / 1120
            x += side * a * np.sin(TAU * whole(f) * t + r.uniform(0, TAU) + 0.6 * np.sin(TAU * whole(r.uniform(.3, .9)) * t + r.uniform(0, TAU)))
    roar = ring_shape(n, band(90, 1400, 1, -3), r) * ring_lfo(n, r, .8, 1, 3, 20)
    hiss = ring_shape(n, band(1800, 7000, 1, -4), r)
    return 0.55 * x / np.std(x) + 1.0 * roar / np.std(roar) + 0.25 * hiss / np.std(hiss)


# ---- landing ----------------------------------------------------------------------------------------------------------

def _touch(r, i, low, seconds, heft):
    """A wheel that stands still meets the runway: one short chirp that slides up as it spins up, then the weight comes down."""
    out = silence(seconds + 0.35)
    for at, g in ((0.0, 1.0), (0.07 + 0.05 * i, 0.75)):  # one leg after the other
        t = times(seconds)
        pitch = low * (1 + 0.28 * (1 - np.exp(-t / 0.05))) * r.uniform(0.95, 1.05)
        cycles = phase(pitch * (1 + 0.03 * lp(noise(r, seconds), 60, 1)[:len(t)]))
        cry = sum(np.sin(TAU * k * cycles + k) / k ** 1.1 for k in range(1, 7))
        rub = bp(noise(r, seconds), low * 0.9, low * 4.5, 1)
        env = np.minimum(t / 0.004, 1) * np.exp(-t / (seconds * 0.24))
        add(out, (0.5 * cry / np.std(cry) + 0.8 * rub / np.std(rub)) * env, at, 0.4 * g)
        add(out, modes(0.3, [heft, heft * 1.9, heft * 3.1], [0.16, 0.09, 0.05], [1, .5, .25], r, 0.003), at + 0.01, 0.8 * g)
    return fade(out, 0.001, 0.1)


@sound("touchdown_light", "impact", 3, level=-19, unit=8.0, reach=120)
def _(r, i):
    return _touch(r, i, 900, 0.22, 95)


@sound("touchdown_heavy", "impact", 3, level=-15, unit=16.0, reach=300)
def _(r, i):
    return _touch(r, i, 560, 0.42, 52)
