"""Engines built from their firing order: pressure pulses drive a pipe, breath and moving parts sit on top.

Each character gets loops at several engine speeds, once under load and once coasting. A loop holds a whole number of
four-stroke cycles and is filtered on a circular time axis, so it repeats without a click.

Every loop of a character is stored with the same number of samples per cycle, as if the engine always turned at `base`.
The game therefore plays all of them at one shared pitch, base times rpm, and they stay in phase for as long as they run:
a crossfade between two speeds never cancels a harmonic.
"""
import numpy as np

from catalogue import sound
from dsp import *
from effects_object import clack

LOOP = 2.1
LEVEL = -18.0

#   offsets: firing angles as fractions of one cycle (two turns). uneven: fixed difference between cylinders.
#   pipe: (frequency, ring time, level) resonances of exhaust and silencer.
SPECS = {
    "four": dict(
        name="Small four", rpms=[900, 1500, 2400, 3500, 4800, 6300], base=2400, idle=850, redline=6800,
        offsets=[0, .25, .5, .75], uneven=.13, width=.050, jitter=.05, knock=0.0, whistle=0.0,
        pipe=[(92, .055, 1.0), (184, .04, .75), (276, .035, .8), (415, .028, .6), (640, .02, .55), (980, .014, .4), (1500, .01, .26), (2350, .007, .16)],
        intake=(260, 780, .5), ticks=.30, push=1.5, dark=4200),
    "six": dict(
        name="Large six", rpms=[700, 1250, 2100, 3200, 4500, 6000], base=2000, idle=700, redline=6400,
        offsets=[0, .1667, .3333, .5, .6667, .8333], uneven=.2, width=.042, jitter=.035, knock=0.0, whistle=0.0,
        pipe=[(61, .075, 1.1), (122, .055, 1.0), (205, .045, .9), (330, .035, .75), (505, .026, .7), (790, .018, .5), (1250, .012, .36), (2050, .008, .2)],
        intake=(190, 620, .6), ticks=.16, push=2.1, dark=3800),
    "diesel": dict(
        name="Diesel", rpms=[650, 1000, 1550, 2250, 3100, 4100], base=1600, idle=650, redline=4400,
        offsets=[0, .25, .5, .75], uneven=.17, width=.038, jitter=.06, knock=1.0, whistle=.10,
        pipe=[(54, .08, 1.2), (108, .06, .9), (170, .045, .7), (265, .035, .6), (430, .025, .4), (720, .016, .25), (1200, .01, .12)],
        intake=(150, 480, .4), ticks=.35, push=1.6, dark=3000),
    "ten": dict(
        name="Large ten", rpms=[950, 1700, 2900, 4400, 6300, 8400], base=2900, idle=950, redline=9000,
        offsets=[0, .075, .2, .275, .4, .475, .6, .675, .8, .875], uneven=.10, width=.024, jitter=.03, knock=0.0, whistle=0.0,
        pipe=[(74, .07, .9), (150, .055, .9), (262, .045, 1.0), (430, .035, 1.0), (690, .026, .95), (1080, .018, .75), (1650, .012, .5), (2700, .007, .28)],
        intake=(320, 1100, .7), ticks=.14, push=2.3, dark=5200),
    "electric": dict(name="Electric", rpms=[900, 2200, 4200, 7000, 10500, 14500], base=5000, idle=0, redline=15000),
}
CHARACTERS = {id: dict(name=s["name"], idle=s["idle"], redline=s["redline"], base=s["base"], rpms=s["rpms"],
                       layers=[dict(load=f"engine_{id}_load_{k}", coast=f"engine_{id}_coast_{k}") for k in range(len(s["rpms"]))])
              for id, s in SPECS.items()}


def combustion(r, spec, cycles, load, ring):
    """`cycles` is engine phase per sample. Works for a steady loop (ring) or any speed curve."""
    n = len(cycles)
    per_sample = np.gradient(cycles)
    rpm = float(np.mean(per_sample)) * SR * 120
    total = int(round(cycles[-1] + per_sample[-1])) if ring else int(cycles[-1])
    pulses, breath, knocks = np.zeros(n), np.zeros(n), np.zeros(n)
    strength = 1 + spec["uneven"] * r.uniform(-1, 1, len(spec["offsets"]))
    lean = r.normal(0, .0035, len(spec["offsets"]))
    loose = spec["jitter"] * (1.6 if load < .5 else 1.0)
    for k in range(total):
        for j, offset in enumerate(spec["offsets"]):
            at = np.interp(k + offset + lean[j] * .6 + r.normal(0, .0012), cycles, np.arange(n))
            local = per_sample[min(int(at), n - 1)]
            wide = spec["width"] * (1.35 - .45 * load) / local * .55 + .0009 * SR
            m = int(wide * 9)
            x = (np.arange(m) + 1 - (at % 1)) / wide
            shape = (x * np.exp(1 - x)) ** (1.2 + 1.3 * load) - .22 * np.exp(-((x - 3.4) / 1.3) ** 2)
            force = strength[j] * (1 + loose * r.normal())
            where = (int(at) + np.arange(m))
            if ring:
                where %= n
            else:
                keep = where < n
                where, shape = where[keep], shape[keep]
            np.add.at(pulses, where, shape * force)
            np.add.at(breath, where, np.exp(-x[:len(where)] * .55) * force)
            if spec["knock"]:
                knocks[where[0] if len(where) else 0] += force * r.uniform(.5, 1.2)
    conv = ring_convolve if ring else (lambda a, b: signal.oaconvolve(a, b)[:n])

    pipe = np.zeros(count(.2))
    for f, t60, level in spec["pipe"]:
        lift = (f / 300) ** (.35 * load - .28)  # more upper pipe tone when the throttle is open
        pipe += modes(.2, [f], [t60 * 2.2], [level * lift * f / 260], None, 0.0001)
    exhaust = conv(np.diff(pulses, prepend=pulses[-1] if ring else 0), pipe)
    exhaust = exhaust / (np.std(exhaust) + 1e-9) + .25 * (pulses - pulses.mean()) / (np.std(pulses) + 1e-9)
    exhaust = np.tanh(exhaust * .42 * spec["push"] * (.55 + .75 * load))
    # An open throttle speaks in the upper harmonics, a closed one hums.
    tilt = .3 + .45 * load
    if ring:
        exhaust = ring_filter(exhaust, lambda f: (np.clip(f, 30, 2500) / 200) ** tilt)
    else:
        exhaust = shelf(exhaust, 400, 14 * tilt)
    exhaust *= .6 / np.std(exhaust)

    white = (lambda low, high, tilt: ring_shape(n, band(low, high, 1, tilt), r)) if ring else (lambda low, high, tilt: _plain(r, n, low, high))
    breath = breath / (breath.max() + 1e-9)
    low, high, level = spec["intake"]
    speed = min(1.0, rpm / 6000)
    intake = white(low, high, -2) * (.35 + breath) * level * (.12 + .75 * load) * (.35 + .65 * speed)
    rush = white(900, 5200, -4) * (.3 + breath) * (.05 + .13 * load) * (.3 + speed)

    # Valve gear: light ticks at eight or so points in the cycle, blending into a whirr at speed.
    turns = cycles * len(spec["offsets"]) * 2
    tick = np.maximum(0, np.cos(TAU * turns)) ** 24 * (1 + .5 * np.cos(TAU * turns / 4 + 1))
    top = white(2100, 7600, -2) * (tick + .12) * spec["ticks"] * (.55 + .4 * speed)
    gear_order = 23
    top += np.sin(TAU * cycles * gear_order * 2) * .02 * speed

    out = exhaust + intake + rush + top * .5
    if spec["knock"]:
        clatter = np.zeros(count(.03))
        for f in (820, 1350, 1980, 2700, 3600):
            clatter += modes(.03, [f * r.uniform(.97, 1.03)], [r.uniform(.008, .016)], [(900 / f) ** .5], r, .0002)
        out += conv(knocks, clatter) * spec["knock"] * (.55 + .25 * load) * (1.15 - .6 * speed)
    if spec["whistle"]:
        order = round(38 + 0) * 2  # turbine tone, whole number of waves per cycle so the loop still closes
        out += np.sin(TAU * cycles * order) * spec["whistle"] * load * speed * .5
    shape = lambda f: 1 / np.sqrt(1 + (28 / f) ** 4) / np.sqrt(1 + (f / (spec["dark"] * (.75 + .6 * load))) ** 3)
    return ring_filter(out, shape) if ring else lp(hp(out, 28), spec["dark"] * (.75 + .6 * load), 1)


def _plain(r, n, low, high):
    x = bp(r.standard_normal(n), low, high, 1)
    return x / np.std(x)


def motor(r, revs, load, ring):
    """Electric drive: magnetic orders, gear mesh, and an inverter tone that moves against them."""
    n = len(revs)
    rpm = float(np.mean(np.gradient(revs))) * SR * 60
    speed = rpm / 15000
    out = np.zeros(n)
    for order, level in ((4, .5), (8, .8), (12, .35), (16, .3), (24, .55), (48, .22), (9, .3), (18, .16), (27, .1)):
        f = rpm / 60 * order
        if f > 9000:
            continue
        shade = math.exp(-(math.log2(max(f, 30) / 900) / 2.1) ** 2)
        out += level * shade * np.sin(TAU * revs * order + order) * (1 + .15 * np.sin(TAU * revs * 1 + order))
    out *= .35 + .65 * load
    out = out + .12 * np.tanh(out * 3)
    if ring:
        rush = ring_shape(n, band(150, 1800, 1, -4), r)
    else:
        rush = _plain(r, n, 150, 1800)
    return out + rush * (.10 + .22 * speed) + np.sin(TAU * revs * round(8500 / max(rpm / 60, 12))) * .02 * load


def loop(id, rpm, load):
    def make(r, i):
        spec = SPECS[id]
        per_minute = 60 if id == "electric" else 120  # turns, or four-stroke cycles
        whole = max(1, round(LOOP * rpm / per_minute))
        n = round(whole * per_minute / rpm * SR)
        phase_now = np.arange(n) * whole / n
        x = motor(r, phase_now, load, True) if id == "electric" else combustion(r, spec, phase_now, load, True)
        for _ in range(3):
            x = limit(np.r_[x, x, x] * db(LEVEL - loudness(x)), -2.0)[n:2 * n]
        return signal.resample(x, whole * round(per_minute / spec["base"] * SR))
    return make


for _id, _spec in SPECS.items():
    for _k, _rpm in enumerate(_spec["rpms"]):
        for _name, _load in (("load", 1.0), ("coast", 0.12)):
            sound(f"engine_{_id}_{_name}_{_k}", "engine", loop=True, stretch=_rpm / _spec["base"])(loop(_id, _rpm, _load))


def _start(id):
    def make(r, i):
        spec = SPECS[id]
        s = 1.9
        out = silence(s)
        t = times(s)
        crank = .62 if id != "diesel" else .85
        # Starter motor straining against each compression.
        beat = phase(curve(s, [(0, 6), (crank, 9.5), (s, 9.5)]))
        motor_phase = phase(curve(s, [(0, 120), (.06, 300), (crank, 350), (s, 350)]) * (1 - .16 * np.maximum(0, np.sin(TAU * beat))))
        whirr = sum(np.sin(TAU * motor_phase * h + h) / h for h in range(1, 9))
        strain = (.6 + .4 * np.sin(TAU * beat)) * np.interp(t, [0, .02, crank, crank + .05], [0, 1, 1, 0])
        out += (bp(whirr, 300, 3200, 1) * .35 + bp(noise(r, s), 400, 2500, 1) * .3 + modes(s, [70], [9], [.25])) * strain
        add(out, clack(r, 900, .08, .04, .9), 0, .5)
        rpm = smooth_curve(s - crank, [(0, 250), (.18, spec["idle"] * 2.1), (.65, spec["idle"] * 1.25), (s - crank, spec["idle"] * 1.03)])
        body = combustion(r, spec, np.cumsum(rpm) / 120 / SR, .55, False)
        add(out, body * np.minimum(1, times(s - crank) / .05)[:len(body)], crank - .02, .75)
        return fade(out, .002, .45)
    return make


for _id in ("four", "six", "diesel", "ten"):
    sound(f"engine_{_id}_start", "foley", level=-18, unit=6.0, reach=70, pitch=0.01)(_start(_id))


@sound("engine_electric_start", "foley", level=-22, reach=40, pitch=0.0)
def _(r, i):
    s = 1.2
    f = smooth_curve(s, [(0, 180), (.5, 392), (s, 392)])
    c = phase(f)
    x = (np.sin(TAU * c) + .4 * np.sin(TAU * 1.5 * c) + .2 * np.sin(TAU * 3 * c)) * curve(s, [(0, 0), (.3, 1), (.7, .6), (s, 0)])
    return fade(add(x * .5, clack(r, 1200, .08, .03, .6), .01, .4), .005, .2)


@sound("gear_shift", "foley", 4, level=-24, volume=-7, reach=25)
def _(r, i):
    out = silence(.2)
    add(out, clack(r, 640, .1, .035, 1.0), 0, .7)
    add(out, lp(noise(r, .09), 1200, 1) * decay(.09, .06, .004), .012, .35)
    return fade(out, .001, .06)


@sound("exhaust_pop", "impact", 5, level=-16, volume=-8, reach=90)
def _(r, i):
    out = silence(.6)
    at = 0.0
    for _ in range(r.integers(1, 5)):
        t = times(.12)
        burst = (1 - t / .0022) * np.exp(-1.5 * t / .0022) + bp(noise(r, .12), 150, 1900, 1) * decay(.12, .05, .0003) * .8
        add(out, burst + modes(.12, [r.uniform(105, 135), 270, 480], [.07, .04, .03], [.8, .5, .3], r), at, r.uniform(.4, 1))
        at += r.uniform(.035, .12)
    return fade(drive(out, 1.8), .0003, .15)


@sound("turbo_release", "impact", 3, level=-22, volume=-10, reach=45)
def _(r, i):
    s = r.uniform(.28, .4)
    env = curve(s, [(0, 0), (.012, 1), (s, 0)]) ** 1.4
    flutter = 1 - .35 * np.maximum(0, np.sin(TAU * phase(curve(s, [(0, 34), (s, 20)]))))
    return fade(svf(noise(r, s), 1500 + 3200 * env, 1.4, "bp") * env * flutter, .002, .05)


# Chosen by the user by ear on 26 Dec 2026, like the ten-cylinder engine: do not change them without asking.
# ---- the truck's rocket ------------------------------------------------------------------------------------

def _roar(r, n, ring=True):
    """A torn, crackling roar: a deep column of noise whose steepest swings turn into cracks."""
    deep = ring_shape(n, band(28, 160, 1, -2), r) * ring_lfo(n, r, .7, 1, 3, 20)
    body = ring_shape(n, band(110, 900, 1, -3), r) * ring_lfo(n, r, .65, 1, 5, 40)
    hiss = ring_shape(n, band(1200, 7500, 1, -4), r) * ring_lfo(n, r, .7, 1, 4, 30)
    x = deep * 1.0 + body * .75 + hiss * .2
    x = x / np.std(x)
    skew = np.where(x > 0, np.abs(x) ** 1.45, -np.abs(x) ** .8)  # sharp above, blunt below: that is what crackles
    crack = ring_filter(skew - skew.mean(), lambda f: 1 / (1 + (300 / np.maximum(f, 1)) ** 2) / np.sqrt(1 + (f / 5200) ** 4))
    out = x * .8 + crack * .7
    return np.tanh(out * .5)


@sound("rocket_burn", "engine", loop=True, level=-13, unit=16.0, reach=420, volume=1)
def _(r, i):
    return _roar(r, count(5.0))


@sound("rocket_light", "impact", level=-11, unit=16.0, reach=420, pitch=.02)
def _(r, i):
    s = 1.5
    out = silence(s)
    add(out, bp(noise(r, .3), 1800, 7000, 1) * curve(.3, [(0, 0), (.16, .5), (.2, 1), (.3, 0)]), 0, .3)  # fuel first, then the bang
    thump = np.sin(TAU * phase(curve(1.1, [(0, 95), (.12, 48), (1.1, 34)]))) * decay(1.1, .8, .003)
    add(out, thump, .18, 1.3)
    burst = _roar(r, count(1.3)) * curve(1.3, [(0, 0), (.012, 1), (.2, .7), (1.3, 0)])
    add(out, burst, .18, 1.2)
    return fade(drive(out, 1.5), .003, .3)


@sound("rocket_stop", "impact", level=-17, unit=14.0, reach=300, pitch=.02)
def _(r, i):
    s = 1.6
    n = count(s)
    tail = svf(_roar(r, n), 300 + 3200 * curve(s, [(0, 1), (.25, .3), (s, 0)]), .8, "lp") * curve(s, [(0, 1), (.2, .45), (s, 0)])
    add(tail, clack(r, 420, .2, .09, .8), .03, .5)
    return fade(tail, .002, .4)
