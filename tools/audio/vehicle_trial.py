"""Sounds on trial for the newer vehicles. Only listen.py loads this file, so the game does not have them.
Whatever the user picks by ear moves into engines.py or an effects file; the rest goes.

Idle and redline are those of the vehicles, so the loops are used at the speeds they were made for."""
import engines
from catalogue import sound
from dsp import *
from effects_gun import blast, outdoors
from effects_object import clack

#   As in engines.SPECS. afloat: how much of the exhaust comes up through water.
SPECS = {
    # One cylinder, one bang every other turn, a small silencer and a lot of valve gear.
    "single": dict(
        name="Small single", rpms=[1500, 2400, 3600, 5100, 6900, 8800], base=3600, idle=1500, redline=8800,
        offsets=[0], uneven=0, width=.045, jitter=.05, knock=0.0, whistle=0.0,
        pipe=[(118, .05, .8), (236, .04, 1.0), (395, .03, .9), (640, .022, .7), (1050, .014, .5), (1700, .009, .3), (2600, .006, .16)],
        intake=(420, 1300, .55), ticks=.42, push=1.3, dark=4600),
    # Two cylinders that fire 270 and 450 degrees apart: a loping beat low down, a hard bark high up.
    "twin": dict(
        name="Motorcycle twin", rpms=[1250, 2200, 3600, 5500, 8000, 11500], base=3600, idle=1250, redline=11500,
        offsets=[0, .375], uneven=.12, width=.036, jitter=.035, knock=0.0, whistle=0.0,
        pipe=[(82, .07, 1.0), (165, .055, 1.0), (280, .042, .95), (450, .032, .95), (720, .024, .8), (1150, .016, .6), (1850, .01, .4), (2900, .006, .22)],
        intake=(300, 1000, .8), ticks=.22, push=2.2, dark=5200),
    # Six cylinders whose exhaust leaves under water: a hum with a bubbling edge.
    "outboard": dict(
        name="Outboard", rpms=[750, 1400, 2300, 3400, 4700, 6200], base=2300, idle=750, redline=6200,
        offsets=[0, .1667, .3333, .5, .6667, .8333], uneven=.10, width=.055, jitter=.05, knock=0.0, whistle=0.0,
        pipe=[(88, .05, 1.0), (176, .04, .9), (300, .03, .7), (480, .022, .45), (800, .014, .25)],
        intake=(380, 1500, .75), ticks=.12, push=1.5, dark=2600, afloat=.7),
    # Four big slow cylinders one can count, and a funnel.
    "slow_diesel": dict(
        name="Slow boat diesel", rpms=[420, 560, 740, 960, 1220, 1500], base=740, idle=420, redline=1500,
        offsets=[0, .25, .5, .75], uneven=.22, width=.030, jitter=.05, knock=.7, whistle=.0,
        pipe=[(46, .11, .6), (92, .09, .8), (150, .07, 1.1), (240, .05, 1.1), (390, .03, .8), (640, .018, .5), (1000, .012, .25)],
        intake=(160, 700, .5), ticks=.3, push=2.2, dark=2900, afloat=.18),
    # Six cylinders behind a closed flap at the far end of the bus: more hum and turbine than clatter.
    "bus_diesel": dict(
        name="Bus diesel", rpms=[600, 900, 1300, 1800, 2400, 3200], base=1300, idle=600, redline=3200,
        offsets=[0, .1667, .3333, .5, .6667, .8333], uneven=.12, width=.044, jitter=.045, knock=.42, whistle=.16,
        pipe=[(58, .08, .7), (116, .065, .8), (190, .05, 1.0), (300, .036, .95), (480, .024, .7), (780, .015, .45), (1200, .01, .2)],
        intake=(180, 850, .6), ticks=.16, push=2.0, dark=2900),
}


def _bubbles(r, x, spec, load):
    """Exhaust that breaks the surface: the hum trembles, and gulps of gas come up beside it."""
    share = spec.get("afloat", 0) * (1.0 - .45 * load)  # under way the wake carries most of it off
    if share <= 0:
        return x
    n = len(x)
    quick = max(4, int(26 * n / SR))
    x = x * (1 - share * .55 * (1 - ring_lfo(n, r, 0, 1, max(2, quick // 4), quick)))
    gulps = ring_shape(n, band(180, 950, 2, -3), r) * ring_lfo(n, r, 0, 1, quick // 2, quick * 2) ** 2.5
    return x + gulps / (np.std(gulps) + 1e-9) * np.std(x) * share * .55


def _loop(id, rpm, load):
    def make(r, i):
        spec = SPECS[id]
        whole = max(1, round(engines.LOOP * rpm / 120))
        n = round(whole * 120 / rpm * SR)
        x = engines.combustion(r, spec, np.arange(n) * whole / n, load, True)
        x = _bubbles(r, x, spec, load)
        for _ in range(3):
            x = limit(np.r_[x, x, x] * db(engines.LEVEL - loudness(x)), -2.0)[n:2 * n]
        return signal.resample(x, whole * round(120 / spec["base"] * SR))
    return make


engines.SPECS.update(SPECS)
for _id, _spec in SPECS.items():
    engines.CHARACTERS[_id] = dict(name=_spec["name"], idle=_spec["idle"], redline=_spec["redline"], base=_spec["base"], rpms=_spec["rpms"],
                                   layers=[dict(load=f"engine_{_id}_load_{k}", coast=f"engine_{_id}_coast_{k}") for k in range(len(_spec["rpms"]))])
    for _k, _rpm in enumerate(_spec["rpms"]):
        for _name, _load in (("load", 1.0), ("coast", 0.12)):
            sound(f"engine_{_id}_{_name}_{_k}", "engine", loop=True, stretch=_rpm / _spec["base"])(_loop(_id, _rpm, _load))
    sound(f"engine_{_id}_start", "foley", level=-18, unit=6.0, reach=70, pitch=0.01)(engines._start(_id))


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


@sound("craft_gun", "gun", 4, level=-11, unit=18.0, reach=420, pitch=0.02)
def _(r, i):
    """A heavy gun under a hull: a lower, shorter thump than the rifle's, the bolt, and the belt pulled on."""
    v = lambda x: x * r.uniform(.93, 1.07)
    dry = blast(r, .4, v(.8), v(1.7), v(2.6), v(.085), v(.6), v(1.0), (210, 82, 46))
    out = outdoors(r, drive(dry * .75, 2.2), .8, .16, 4200)
    out = lp(out, 4200, 1)
    add(out, clack(r, 620, .09, .035, 1.1), r.uniform(.028, .036), .35)
    add(out, clack(r, 1900, .04, .02, .2), r.uniform(.05, .058), .14)
    return fade(drive(out, 1.15), .0001, .3)


@sound("craft_rocket_away", "impact", 2, level=-11, unit=18.0, reach=520, pitch=0.03)
def _(r, i):
    """Out of the tube with a crack, then a tearing hiss that falls as it draws away."""
    s = 1.9
    out = silence(s)
    add(out, clack(r, 900, .06, .03, .9), 0, .5)
    kick = np.sin(TAU * phase(curve(.35, [(0, 150), (.06, 70), (.35, 45)]))) * decay(.35, .22, .001)
    add(out, kick, .012, 1.0)
    away = curve(s, [(0, 0), (.02, 1), (.12, .85), (.5, .4), (1.1, .13), (s, 0)])
    tear = engines._roar(r, count(s), ring=False)
    add(out, svf(tear, 500 + 5200 * away, .8, "lp") * away, .012, 1.2)
    add(out, svf(noise(r, s), 900 + 4200 * away ** .7, 1.8, "bp") * away, .012, .55)
    return fade(drive(out, 1.4), .0005, .3)
