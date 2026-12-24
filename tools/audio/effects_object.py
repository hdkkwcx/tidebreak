"""Doors, vehicles' bodywork, horns, glass, scrapes, sirens and machines."""
from catalogue import sound
from dsp import *
from effects_foot import bubbles


def clack(r, base, seconds=0.06, t60=0.03, weight=0.0):
    """Small hard parts meeting: latches, triggers, bolts."""
    ratios = np.array([1, 1.47, 2.09, 2.83, 3.71, 5.2]) * r.uniform(0.95, 1.05, 6)
    out = modes(seconds, base * ratios, t60 * r.uniform(0.6, 1.3, 6) / ratios ** 0.4, [1, .8, .7, .5, .4, .3], r, 0.0002) * 0.35
    out += hp(noise(r, seconds), base, 1) * decay(seconds, 0.006, 0.0001) * 0.55
    if weight:
        out += modes(seconds, [base * 0.16, base * 0.29], [0.05, 0.035], [weight, weight * .6], r, 0.0008)
    return out


def creak(r, seconds, low, high, strength=1.0):
    """Stick-slip: irregular clicks exciting wooden or hinge resonances."""
    out = silence(seconds)
    rate = smooth_curve(seconds, [(0, r.uniform(20, 40)), (seconds * .5, r.uniform(60, 110)), (seconds, r.uniform(25, 45))])
    turns = np.floor(phase(rate * (1 + 0.25 * lp(noise(r, seconds), 12) * 20)))
    clicks = np.r_[0, np.diff(turns) > 0].astype(float) * r.uniform(0.4, 1.0, len(turns))
    body = modes(0.06, [r.uniform(low, high) for _ in range(5)], [0.03] * 5, [1, .8, .7, .5, .4], r)
    out += signal.oaconvolve(clicks, body)[:len(out)]
    return out * np.sin(np.linspace(0, math.pi, len(out))) ** 0.6 * strength


@sound("door_open", "foley", 3)
def _(r, i):
    out = silence(0.95)
    add(out, clack(r, 1500, 0.08, 0.04, 0.5), 0.004, 0.8)
    add(out, clack(r, 1100, 0.08, 0.04, 0.6), 0.075, 0.6)
    add(out, creak(r, 0.6, 380, 1500), 0.16, 0.09)
    add(out, bp(noise(r, 0.6), 200, 900, 1) * np.hanning(count(0.6)), 0.14, 0.05)
    return fade(out, 0.001, 0.15)


@sound("door_close", "foley", 3)
def _(r, i):
    out = silence(0.7)
    add(out, bp(noise(r, 0.14), 150, 900, 1) * np.linspace(0, 1, count(0.14)) ** 2, 0, 0.18)
    add(out, modes(0.5, [84, 131, 212, 340, 505], [0.22, 0.17, 0.11, 0.07, 0.05], [1, .8, .6, .4, .3], r, 0.001), 0.14, 0.7)
    add(out, bp(noise(r, 0.07), 300, 2400, 1) * decay(0.07, 0.04), 0.14, 0.5)
    add(out, clack(r, 1350, 0.08, 0.04, 0.5), 0.158, 0.6)
    return fade(out, 0.004, 0.15)


@sound("door_metal", "foley", 3)
def _(r, i):
    out = silence(1.5)
    add(out, clack(r, 900, 0.1, 0.06, 0.6), 0.003, 0.6)
    add(out, plate(r, 1.4, r.uniform(72, 86), 44, 1.5, 0.9, 0.3), 0.09, 0.4)
    add(out, bp(noise(r, 0.05), 200, 2500, 1) * decay(0.05, 0.03), 0.09, 0.6)
    return fade(out, 0.001, 0.4)


@sound("door_locked", "foley", 2)
def _(r, i):
    out = silence(0.45)
    for at in (0.004, 0.11, 0.2):
        add(out, clack(r, r.uniform(1000, 1200), 0.08, 0.035, 0.7), at + r.uniform(0, 0.01), r.uniform(0.6, 1))
    return fade(out, 0.001, 0.1)


@sound("car_door_open", "foley", 3, unit=5.0, reach=60)
def _(r, i):
    out = silence(0.6)
    add(out, clack(r, 1250, 0.07, 0.03, 0.8), 0.003, 0.9)
    add(out, clack(r, 760, 0.09, 0.05, 0.9), 0.042, 0.8)
    air = bp(noise(r, 0.4), 220, 1300, 1) * np.hanning(count(0.4))
    add(out, air, 0.05, 0.09)
    add(out, creak(r, 0.3, 300, 900), 0.09, 0.05)
    return fade(out, 0.001, 0.12)


@sound("car_door_close", "foley", 4, level=-17, unit=6.0, reach=80)
def _(r, i):
    out = silence(0.65)
    f = r.uniform(66, 76)
    add(out, modes(0.5, [f, f * 1.72, f * 2.9, f * 4.4, f * 6.3], [0.17, 0.13, 0.09, 0.06, 0.05], [.75, .7, .6, .5, .35], r, 0.0012), 0.03, 1)
    add(out, bp(noise(r, 0.08), 250, 2600, 1) * decay(0.08, 0.05, 0.0006), 0.03, 1.2)
    add(out, clack(r, 980, 0.08, 0.03, 0.4), 0.036, 0.45)
    add(out, clack(r, 1700, 0.05, 0.02), 0.052, 0.25)
    add(out, plate(r, 0.3, 190, 14, 0.12, 0.8, 0.9), 0.034, 0.16)  # window and trim
    add(out, lp(noise(r, 0.03), 700, 1) * np.linspace(0, 1, count(0.03)) ** 2, 0.0, 0.3)  # air squeezed out
    return fade(out, 0.003, 0.15)


@sound("car_enter", "foley", 2, volume=-9)
def _(r, i):
    out = silence(0.7)
    add(out, lp(noise(r, 0.25), 600, 1) * np.hanning(count(0.25)), 0.02, 0.6)
    add(out, creak(r, 0.35, 260, 700), 0.08, 0.1)
    add(out, bp(noise(r, 0.3), 900, 4500, 1) * np.hanning(count(0.3)), 0.2, 0.07)
    add(out, clack(r, 1900, 0.05, 0.02, 0.3), 0.55, 0.35)
    return fade(out, 0.01, 0.08)


# ---- bodywork ---------------------------------------------------------------------------------------------

def crash(r, seconds, base, heft, crumple, glass, rattle):
    out = silence(seconds)
    drop = smooth_curve(0.35, [(0, 150), (0.04, 74), (0.35, 40)])
    add(out, np.sin(TAU * phase(drop)) * decay(0.35, 0.24, 0.001), 0.002, heft * 0.7)
    add(out, lp(noise(r, 0.3), 700, 1) * decay(0.3, 0.2, 0.001), 0.002, heft * 0.9)
    add(out, bp(noise(r, 0.09), 700, 7000, 1) * decay(0.09, 0.055, 0.0003), 0.001, 1.3)
    for _ in range(3):  # separate panels, each with its own set of modes
        add(out, plate(r, seconds, base * r.uniform(0.75, 1.5), 44, 0.7, 1.0, 0.3), r.uniform(0, 0.02), 0.3)
    if crumple:
        buckles = np.sort(r.exponential(crumple * 0.35, int(26 * crumple / 0.3)))
        for at in buckles:
            level = math.exp(-at / crumple * 1.4)
            hit = plate(r, 0.14, r.uniform(170, 900), 9, 0.1, 1.0, 0.3) + clack(r, r.uniform(600, 2400), 0.14, 0.03) * 0.6
            add(out, hit, at, 0.55 * level * r.uniform(0.3, 1))
        tear = bp(noise(r, crumple), 500, 4200, 1) * np.abs(lp(noise(r, crumple), 70)) * 14 * np.linspace(1, 0, count(crumple))
        add(out, tear, 0.01, 0.5)
    if glass:
        add(out, shards(r, seconds - 0.05, 170, 0.35), 0.03, glass)
    if rattle:
        for at in np.cumsum(r.uniform(0.05, 0.13, 7)):
            add(out, clack(r, r.uniform(900, 3000), 0.1, 0.05), 0.12 + at, rattle * math.exp(-at * 3))
    return drive(out * 0.8, 1.7)


def shards(r, seconds, amount, settle):
    """Falling glass: high, sparse, lightly damped pings that thin out."""
    out = silence(seconds)
    for _ in range(amount):
        at = r.exponential(settle * 0.55)
        f = math.exp(r.uniform(math.log(2100), math.log(11500)))
        t60 = r.uniform(0.02, 0.16) * (4000 / f) ** 0.5
        add(out, modes(0.2, [f, f * r.uniform(1.3, 1.7), f * r.uniform(2.1, 2.6)], [t60, t60 * .7, t60 * .5],
                       [1, .5, .3], r, 0.0001), at, r.random() ** 2.2 * 0.5 * math.exp(-at / settle * 0.5))
    return out


@sound("impact_light", "impact", 5, volume=-9, level=-18, reach=80)
def _(r, i):
    return fade(crash(r, 0.6, 210, 0.45, 0, 0, 0.1), 0.0004, 0.2)


@sound("impact_medium", "impact", 5, volume=-4)
def _(r, i):
    return fade(crash(r, 1.1, 150, 0.9, 0.2, 0.12, 0.2), 0.0004, 0.35)


@sound("impact_heavy", "impact", 4, level=-11, reach=220, unit=11.0)
def _(r, i):
    return fade(crash(r, 2.0, 105, 1.4, 0.55, 0.5, 0.3), 0.0004, 0.6)


@sound("impact_wall", "impact", 4)
def _(r, i):
    out = crash(r, 0.8, 120, 1.2, 0.1, 0, 0)
    env = decay(0.6, 0.45, 0.01)
    add(out, grains(r, 0.6, 700, 900, 6000, (0.0003, 0.002), env), 0.02, 0.4)
    return fade(out, 0.0004, 0.25)


@sound("impact_prop", "impact", 5, volume=-7, level=-18, reach=70)
def _(r, i):
    out = silence(0.5)
    f = r.uniform(150, 240)
    add(out, modes(0.3, [f, f * 1.51, f * 2.38, f * 3.6], [0.11, 0.08, 0.05, 0.03], [1, .7, .5, .3], r, 0.0008), 0, 1)
    add(out, bp(noise(r, 0.05), 400, 4000, 1) * decay(0.05, 0.03), 0, 0.6)
    add(out, clack(r, 700, 0.1, 0.05), r.uniform(0.05, 0.12), 0.3)
    return fade(out, 0.0005, 0.12)


@sound("glass_break", "impact", 4, volume=-3)
def _(r, i):
    out = silence(1.5)
    add(out, hp(noise(r, 0.07), 1800, 1) * decay(0.07, 0.05, 0.0002), 0, 0.8)
    add(out, modes(0.2, [r.uniform(500, 900), 1430, 2380], [0.05, 0.06, 0.05], [.7, .6, .5], r), 0, 0.6)
    add(out, shards(r, 1.4, 260, 0.3), 0.004, 1.0)
    for _ in range(9):  # larger pieces landing
        add(out, shards(r, 0.25, 14, 0.04), r.uniform(0.28, 0.75), 0.55)
    return fade(out, 0.0002, 0.4)


@sound("glass_hit", "impact", 3, volume=-6, level=-18)
def _(r, i):
    out = silence(0.5)
    add(out, modes(0.4, [820, 1390, 2260, 3480, 5120], [0.09, 0.08, 0.07, 0.05, 0.04], [1, .8, .7, .5, .4], r, 0.0002), 0, 0.7)
    add(out, hp(noise(r, 0.03), 2500, 1) * decay(0.03, 0.015, 0.0001), 0, 0.5)
    add(out, shards(r, 0.4, 28, 0.08), 0.004, 0.5)
    return fade(out, 0.0002, 0.15)


@sound("scrape_metal", "machine", loop=True, volume=-3)
def _(r, i):
    n = count(2.4)
    judder = ring_shape(n, band(8, 45, 1), r) * 0.5 + 0.9
    grit = ring_shape(n, band(700, 9000, 1, -2), r) * np.abs(judder) ** 1.5
    comb = lambda f: 0.12 + sum(np.exp(-((f / c - 1) * 26) ** 2) * g for c, g in
                                zip([310, 545, 830, 1240, 1770, 2380, 3120, 4300, 5700], [1, .7, 1, .9, 1, .7, .6, .5, .3]))
    return drive(ring_filter(grit, comb) * 1.2, 1.2) + 0.12 * ring_shape(n, band(90, 260), r) * np.abs(judder)


@sound("scrape_body", "foley", 2)
def _(r, i):
    env = np.hanning(count(0.6)) ** 0.5
    return fade(bp(noise(r, 0.6), 500, 3600, 1) * env * np.abs(lp(noise(r, 0.6), 40)) * 12, 0.02, 0.1)


# ---- tyres ------------------------------------------------------------------------------------------------

def _squeal(r, seconds, base, rough):
    """Rubber stick-slip: a strongly periodic screech whose pitch wanders, over torn-rubber noise."""
    n = count(seconds)
    out = np.zeros(n)
    for ratio, level, seed in ((1.0, 1.0, 0), (1.19, 0.65, 1), (1.52, 0.35, 2)):
        wander = 1 + ring_lfo(n, r, -0.035, 0.035, 2, 24)
        wander += rough * ring_shape(n, band(25, 160, 1), r) * 0.006
        cycles = np.cumsum(base * ratio * wander) / SR
        cycles *= round(cycles[-1]) / cycles[-1]
        tone = sum(np.sin(TAU * k * cycles + k) / k ** 1.15 for k in range(1, 11) if base * ratio * k < 12000)
        out += level * tone * ring_lfo(n, r, 0.45, 1.0, 3, 20)
    air = ring_shape(n, band(900, 7000, 1, -3), r) * ring_lfo(n, r, 0.6, 1.0, 5, 40)
    out = ring_filter(out, lambda f: 0.35 + np.exp(-(np.log2(f / 1900) / 1.0) ** 2))
    return out / np.std(out) + (0.55 + rough) * air


@sound("tyre_squeal", "engine", loop=True, reach=140)
def _(r, i):
    return drive(_squeal(r, 3.2, 745, 0.4) * 0.35, 1.1)


@sound("tyre_scrub", "engine", loop=True, reach=90)
def _(r, i):
    n = count(2.6)
    return (_squeal(r, 2.6, 520, 1.2) * 0.12 + ring_shape(n, band(260, 2600, 1, -3), r) * ring_lfo(n, r, .7, 1, 4, 30))


@sound("tyre_roll", "engine", loop=True, reach=70)
def _(r, i):
    n = count(3.0)
    tread = ring_shape(n, band(320, 1250, 1, -2), r)
    rumble = ring_shape(n, band(45, 190, 1), r)
    grit = ring_shape(n, band(1800, 6500, 1, -4), r)
    return tread * ring_lfo(n, r, .8, 1, 6, 40) + 0.8 * rumble + 0.22 * grit


@sound("tyre_gravel", "engine", loop=True, reach=70)
def _(r, i):
    n = count(3.0)
    stones = np.zeros(n)
    ring_add(stones, grains(r, 3.0, 2600, 600, 6500, (0.0002, 0.0016), None, 3.5))
    return stones / np.std(stones) + 0.6 * ring_shape(n, band(70, 700, 1, -3), r) * ring_lfo(n, r, .6, 1, 8, 50)


@sound("car_wind", "engine", loop=True, reach=40)
def _(r, i):
    n = count(4.0)
    low = ring_shape(n, band(60, 420, 1, -3), r) * ring_lfo(n, r, .75, 1, 2, 14)
    hiss = ring_shape(n, band(700, 4200, 1, -4), r) * ring_lfo(n, r, .6, 1, 2, 18)
    return low + 0.5 * hiss


@sound("boat_wash", "engine", loop=True, reach=90)
def _(r, i):
    """Water torn open by a hull: a broad rush, a hollow rumble under the bottom and loose drops."""
    n = count(4.0)
    rush = ring_shape(n, band(380, 3600, 1, -4), r) * ring_lfo(n, r, .7, 1, 3, 16)
    hollow = ring_shape(n, band(60, 260, 1, -2), r) * ring_lfo(n, r, .55, 1, 3, 12)
    drops = np.zeros(n)
    ring_add(drops, grains(r, 4.0, 900, 1500, 7000, (0.0004, 0.002), None, 2.5))
    return rush + 0.8 * hollow + 0.16 * drops / np.std(drops)


@sound("boat_slap", "impact", 3, reach=90)
def _(r, i):
    """The flat of a hull landing on a wave."""
    out = silence(1.3)
    f = r.uniform(68, 88)
    add(out, modes(0.6, [f, f * 1.72, f * 2.9], [.22, .14, .08], [1, .6, .35], r, 0.002), 0, 1.0)
    add(out, bp(noise(r, 0.5), 180, 2200, 1) * decay(0.5, 0.25, 0.003), 0, 0.7)
    env = curve(1.2, [(0, 0), (0.05, 1), (0.4, .35), (1.2, 0)])
    add(out, bp(noise(r, 1.2), 700, 6000, 1) * env, 0.02, 0.32)
    return fade(out, 0.001, 0.4)


# ---- horns ------------------------------------------------------------------------------------------------

def _horn(r, seconds, notes, brightness, buzz):
    """Electric diaphragm horn: a steady, slightly rough pulse per note. Whole cycles, so it loops."""
    t = np.arange(count(seconds)) / SR
    out = np.zeros(len(t))
    for f in notes:
        f = round(f * seconds) / seconds
        x = sum(np.sin(TAU * f * k * t + 0.7 * k * k) * math.exp(-((math.log2(f * k / brightness)) / 1.35) ** 2) / k ** 0.15
                for k in range(1, 40) if f * k < 14000)
        out += x / np.std(x)
    out += buzz * ring_shape(len(t), band(1500, 5000), r)
    return drive(out * 0.45, 1.3)


@sound("horn_small", "signal", loop=True)
def _(r, i):
    return _horn(r, 1.0, (466, 571), 2300, 0.06)


@sound("horn_large", "signal", loop=True)
def _(r, i):
    return _horn(r, 1.0, (349, 415, 523), 1500, 0.05)


@sound("horn_truck", "signal", loop=True, unit=16.0)
def _(r, i):
    return _horn(r, 1.0, (147, 185, 233), 760, 0.1)


# ---- Port Maren Constabulary ------------------------------------------------------------------------------

def _siren(r, points, seconds, tremble):
    """Port Maren's own pattern: three climbing steps, a trembling hold, then a long fall, like a lamp turning."""
    n = count(seconds)
    pitch = smooth_curve(seconds, points)
    t = np.arange(n) / SR
    cycles = np.cumsum(pitch) / SR
    cycles *= round(cycles[-1]) / cycles[-1]
    x = sum(np.sin(TAU * k * cycles) * a for k, a in ((1, 1), (2, .55), (3, .5), (4, .22), (5, .25), (6, .1), (7, .13), (9, .07)))
    hold = curve(seconds, tremble)
    x *= 1 - hold * (0.5 - 0.5 * np.cos(TAU * round(11 * seconds) / seconds * t))
    x = drive(x * 0.6, 1.8)
    # Horn loudspeaker: narrow band with two bumps, plus the slap of the street behind it.
    x = ring_filter(x, lambda f: 1 / np.sqrt(1 + (430 / f) ** 6) / np.sqrt(1 + (f / 3900) ** 6)
                    * (1 + 0.8 * np.exp(-(np.log2(f / 1300) * 2) ** 2) + 0.5 * np.exp(-(np.log2(f / 2700) * 3) ** 2)))
    slap = np.zeros(count(0.5))
    slap[0] = 1
    for at, g in ((0.071, .16), (0.113, .11), (0.19, .08), (0.31, .05)):
        slap[count(at)] = g
    return ring_convolve(x, slap)


@sound("siren", "signal", loop=True, level=-14, unit=18.0, reach=550)
def _(r, i):
    a, b, c = 587, 698, 880
    return _siren(r, [(0, a), (.30, a), (.36, b), (.66, b), (.72, c), (1.5, c), (2.9, a * .72), (3.2, a)], 3.2,
                  [(0, 0), (.72, 0), (.8, .75), (1.5, .75), (1.62, 0), (3.2, 0)])


@sound("siren_close", "signal", loop=True, level=-14, unit=18.0, reach=550)
def _(r, i):
    a, b, c = 659, 831, 1047
    one = [(0, a), (.12, a), (.15, b), (.27, b), (.30, c), (.5, c), (.8, a)]
    return _siren(r, one + [(t + .8, f) for t, f in one[1:]], 1.6,
                  [(0, 0), (.3, 0), (.32, .6), (.5, .6), (.52, 0), (1.1, 0), (1.12, .6), (1.3, .6), (1.32, 0), (1.6, 0)])


# ---- machines and harbour ---------------------------------------------------------------------------------

@sound("ferry_horn", "spot", 2, level=-14, unit=60.0, reach=1200, pitch=0.01)
def _(r, i):
    length = (3.4, 1.7)[i]
    n = count(length + 0.4)
    t = np.arange(n) / SR
    env = np.interp(t, [0, 0.22, length, length + 0.35], [0, 1, 0.94, 0])
    out = np.zeros(n)
    for f, g in ((92.5, 1), (138.6, .8), (164.8, .55)):
        bend = f * (1 - 0.035 * np.exp(-t / 0.12) - 0.05 * np.clip((t - length) / 0.35, 0, 1))
        cycles = phase(bend * (1 + 0.0015 * lp(noise(r, n / SR), 6) * 30))
        x = sum(np.sin(TAU * k * cycles + k) * math.exp(-k / 6.5) for k in range(1, 26))
        out += g * x
    out = drive(out * env * 0.35, 1.5) + lp(noise(r, n / SR), 900, 1) * env * 0.08
    space = street_ir(r, 3.2, 9, 0.25, 1.9, 900)
    wet = signal.oaconvolve(out, space)
    out = np.r_[out, np.zeros(len(wet) - n)] + wet * 0.5
    return fade(lp(out, 2600, 1)[:count(length + 3.0)], 0.02, 1.2)


@sound("steam_vent", "machine", loop=True, ogg=True)
def _(r, i):
    n = count(6.0)
    hiss = ring_shape(n, band(1400, 9000, 1, -2), r) * ring_lfo(n, r, .6, 1, 2, 24)
    throat = ring_shape(n, band(280, 800, 2), r) * ring_lfo(n, r, .5, 1, 1, 12)
    return hiss + 0.7 * throat + 0.25 * ring_shape(n, band(50, 130), r)


@sound("steam_burst", "spot", 3, level=-18, reach=160, unit=9.0)
def _(r, i):
    length = r.uniform(1.6, 2.6)
    env = curve(length, [(0, 0), (0.03, 1), (length * .55, .7), (length, 0)]) ** 1.5
    x = svf(noise(r, length), 2200 + 4200 * env, 0.8, "bp") * env + 0.4 * bp(noise(r, length), 250, 700) * env
    out = silence(length + 0.6)
    add(out, clack(r, 420, 0.1, 0.06, 0.8), 0, 0.5)
    add(out, x, 0.01)
    for k in range(5):
        add(out, clack(r, 1500, 0.05, 0.02), length + 0.05 + k * 0.07 * (1 + k * .2), 0.12 * 0.7 ** k)
    return fade(out, 0.001, 0.2)


@sound("cable_car", "machine", loop=True, ogg=True, reach=120)
def _(r, i):
    seconds = 6.0
    n = count(seconds)
    t = np.arange(n) / SR
    whole = lambda f: round(f * seconds) / seconds
    x = sum(a * np.sin(TAU * whole(f) * t + p + 0.4 * np.sin(TAU * whole(w) * t))
            for f, a, p, w in ((49, .4, 0, .5), (98, .6, 1, .67), (147, .45, 2, .33), (196, .5, .5, .83), (311, .3, 2, .5),
                               (392, .3, 1, .33), (623, .16, 0, .67), (1244, .06, 0, .5)))
    cable = ring_shape(n, band(500, 2600, 1, -3), r) * (0.6 + 0.4 * np.sin(TAU * whole(3.0) * t) ** 2)
    out = x / np.std(x) + 0.5 * cable
    for k in range(6):  # rollers passing over cable splices
        ring_add(out, clack(r, 640, 0.25, 0.09, 0.8), k * 1.0 + 0.1, 2.6 if k % 2 else 1.9)
        ring_add(out, clack(r, 640, 0.25, 0.09, 0.8), k * 1.0 + 0.19, 1.6)
    return out


@sound("cable_car_bell", "spot", 1, level=-18, reach=160, unit=10.0)
def _(r, i):
    out = silence(2.2)
    for at in (0.0, 0.34):
        f = 1175
        add(out, modes(1.8, [f, f * 2.01, f * 2.83, f * 4.17, f * 5.6], [1.5, .9, .6, .35, .2], [1, .6, .5, .3, .2], r), at, 1)
        add(out, clack(r, 2400, 0.03, 0.02), at, 0.3)
    return fade(out, 0.0003, 0.4)


@sound("buoy_bell", "spot", 3, level=-22, reach=350)
def _(r, i):
    f = 622 * r.uniform(0.995, 1.005)
    out = silence(4.0)
    for at, g in ((0, 1), (r.uniform(.7, 1.1), r.uniform(.3, .6))):
        add(out, modes(3.0, [f * q for q in (.5, 1, 1.19, 1.5, 2.0, 2.61, 3.4)], [2.8, 2.4, 1.6, 1.2, .9, .6, .4],
                       [.5, 1, .6, .4, .5, .25, .15], r, 0.001), at, g)
    return fade(out, 0.0005, 0.9)


@sound("splash", "impact", 3)
def _(r, i):
    out = silence(1.6)
    env = curve(1.4, [(0, 0), (0.02, 1), (0.25, .5), (0.6, .2), (1.4, 0)]) ** 1.5
    add(out, bp(noise(r, 1.4), 250, 5500, 1) * env, 0, 0.6)
    add(out, lp(noise(r, 0.4), 260, 1) * decay(0.4, 0.3, 0.004), 0, 1.0)
    add(out, bubbles(r, 1.4, 150, 250, 2400, env), 0.05, 0.5)
    add(out, grains(r, 1.4, 400, 1500, 7000, (0.0004, 0.002), curve(1.4, [(0, 0), (.3, 1), (1.4, 0)])), 0.05, 0.2)
    return fade(out, 0.001, 0.4)


@sound("gull", "spot", 6, level=-20, reach=260, unit=16.0)
def _(r, i):
    """Harsh voiced cry: rises, breaks and falls; the tract resonances stay put while the pitch moves."""
    calls = (1, 3, 2, 5, 1, 4)[i]
    out = silence(0.5 + calls * 0.48)
    at, base = 0.02, r.uniform(620, 780)
    for k in range(calls):
        length = r.uniform(0.26, 0.4) if calls > 1 else r.uniform(0.6, 0.8)
        top = base * r.uniform(1.42, 1.62) * (1 - 0.03 * k)
        pitch = smooth_curve(length, [(0, base * .8), (length * .22, top), (length * .5, top * .93), (length, base * .7)])
        pitch *= 1 + 0.012 * lp(noise(r, length), 50) * 12
        c = phase(pitch)
        rasp = 1 + 0.35 * np.sin(TAU * c * 0.5) * curve(length, [(0, 0), (length * .5, 1), (length, 1)])
        x = sum(np.sin(TAU * h * c + h) / h ** 0.7 for h in range(1, 12)) * rasp
        x = x + 0.5 * bp(noise(r, length), 1500, 6000) * 0.8
        x = bp(x, 1100, 2100, 1) * 1.0 + bp(x, 2700, 3900, 1) * 0.7 + 0.15 * x
        env = curve(length, [(0, 0), (0.03, .7), (length * .3, 1), (length * .7, .7), (length, 0)])
        add(out, x * env, at, 0.9 ** k)
        at += length + r.uniform(0.04, 0.1)
    air = street_ir(r, 0.9, 5, 0.08, 0.5, 2400)
    wet = signal.oaconvolve(out, air)[:len(out)]
    return fade(out + 0.3 * wet, 0.005, 0.2)
