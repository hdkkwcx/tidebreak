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


# ---- locks, safes and what they guard ----

@sound("pin_tick", "interface", 3, level=-30)
def _(r, i):
    """A pin moving against its spring."""
    out = silence(0.08)
    add(out, modes(0.06, [3100, 4700], [.012, .008], [1, .5], r, 0.0002), 0.001, 0.5)
    return fade(out, 0.0003, 0.02)


@sound("pin_set", "interface", 2, level=-22)
def _(r, i):
    """It catches."""
    out = silence(0.2)
    f = [1480, 1560][i]
    add(out, modes(0.16, [f, f * 1.9, f * 3.1], [.05, .03, .015], [1, .6, .4], r, 0.0002), 0.002, 0.7)
    add(out, bp(noise(r, 0.012), 1500, 6000, 1) * decay(0.012, 0.004), 0.001, 0.4)
    return fade(out, 0.0003, 0.05)


@sound("pick_snap", "interface", 2, level=-18)
def _(r, i):
    out = silence(0.4)
    add(out, hp(noise(r, 0.02), 2200, 1) * decay(0.02, 0.005), 0.001, 0.9)
    add(out, modes(0.3, [2350, 3900, 6100], [.09, .06, .03], [1, .7, .5], r, 0.0002), 0.002, 0.6)
    add(out, modes(0.2, [2900, 5200], [.05, .03], [1, .5], r, 0.0002), 0.12, 0.25)  # the end of it on the step
    return fade(out, 0.0003, 0.08)


@sound("lock_opens", "foley", 2)
def _(r, i):
    out = silence(0.7)
    add(out, modes(0.2, [620, 1130, 2050], [.05, .035, .02], [1, .7, .5], r, 0.0004), 0.004, 0.7)
    add(out, modes(0.3, [310, 540, 1240], [.09, .06, .03], [1, .6, .4], r, 0.0006), 0.16, 0.9)
    add(out, lp(noise(r, 0.05), 700) * decay(0.05, 0.02), 0.16, 0.9)
    return fade(out, 0.0004, 0.1)


@sound("dial_tick", "interface", 3, level=-31)
def _(r, i):
    out = silence(0.06)
    add(out, modes(0.05, [r.uniform(1900, 2100), 3300], [.010, .006], [1, .5], r, 0.0002), 0.001, 0.5)
    return fade(out, 0.0003, 0.015)


@sound("dial_near", "interface", 2, level=-28)
def _(r, i):
    out = silence(0.09)
    add(out, modes(0.07, [r.uniform(1150, 1250), 2300], [.018, .010], [1, .5], r, 0.0002), 0.001, 0.6)
    return fade(out, 0.0003, 0.02)


@sound("dial_heavy", "interface", 2, level=-21)
def _(r, i):
    """The wheel behind the right number has weight."""
    out = silence(0.24)
    add(out, modes(0.2, [410, 690, 1500], [.06, .035, .015], [1, .6, .3], r, 0.0004), 0.001, 0.9)
    add(out, lp(noise(r, 0.03), 900) * decay(0.03, 0.01), 0.001, 0.8)
    return fade(out, 0.0003, 0.05)


@sound("safe_opens", "foley", 1, volume=2)
def _(r, i):
    """Bolts drawn back, then a heavy door on good hinges."""
    out = silence(2.2)
    for k, at in enumerate((0.01, 0.15, 0.27)):
        add(out, modes(0.5, [170 - 9 * k, 295, 610, 1320], [.16, .11, .06, .03], [1, .7, .4, .25], r, 0.0006), at, 0.8)
        add(out, lp(noise(r, 0.05), 1200) * decay(0.05, 0.02), at, 0.6)
    swing = lp(noise(r, 1.3), 240) * np.sin(np.linspace(0, np.pi, count(1.3))) ** 2
    add(out, swing, 0.55, 1.1)
    return fade(out, 0.0005, 0.4)


@sound("glass_cut", "foley", 2, volume=-4)
def _(r, i):
    """A wheel drawn round on glass, then a tap."""
    out = silence(1.9)
    seconds = 1.4
    sing = svf(noise(r, seconds), curve(seconds, [(0, 3600), (0.5, 4300), (seconds, 3900)]), 16.0, "bp")
    grain = 0.5 + 0.5 * np.clip(lp(noise(r, seconds), 60) * 7, -1, 1)
    add(out, sing * grain * np.sin(np.linspace(0, np.pi, count(seconds))) ** 0.5, 0.01, 0.55)
    add(out, modes(0.3, [2100, 3700, 5900], [.05, .03, .02], [1, .7, .4], r, 0.0003), 1.5, 0.5)
    return fade(out, 0.004, 0.1)


@sound("wire_snip", "foley", 2)
def _(r, i):
    out = silence(0.2)
    add(out, hp(noise(r, 0.012), 2600, 1) * decay(0.012, 0.004), 0.002, 0.8)
    add(out, modes(0.12, [2700, 4400], [.02, .012], [1, .6], r, 0.0002), 0.006, 0.5)
    return fade(out, 0.0004, 0.04)


@sound("alarm_bell", "foley", 1, loop=True, volume=8, reach=140)
def _(r, i):
    """A bell on a wall, struck by a hammer twenty times a second. One second, and round again."""
    seconds = 1.0
    out = np.zeros(count(seconds) * 2)
    for k in range(40):
        f = 1240 + r.uniform(-4, 4)
        hit_ = modes(0.45, [f, f * 1.48, f * 2.27, f * 3.4], [.32, .2, .1, .05], [1, .7, .5, .3], r, 0.0003) * r.uniform(0.8, 1.0)
        add(out, hit_, k * 0.05, 0.25)
    return out[count(seconds):]  # the second half already carries the tail of the first


@sound("cabinet_slide", "foley", 1, volume=2)
def _(r, i):
    """Heavy oak on hidden rollers, and dust."""
    out = silence(2.4)
    roll = lp(noise(r, 2.0), 420) * (0.7 + 0.3 * lp(noise(r, 2.0), 14) * 8) * np.sin(np.linspace(0, np.pi, count(2.0))) ** 0.6
    add(out, roll, 0.12, 0.9)
    creak = svf(noise(r, 1.2), curve(1.2, [(0, 310), (0.6, 420), (1.2, 290)]), 22.0, "bp")
    add(out, creak * np.sin(np.linspace(0, np.pi, count(1.2))) ** 2, 0.5, 0.5)
    add(out, modes(0.4, [120, 210, 380], [.12, .08, .04], [1, .6, .4], r, 0.001), 0.01, 0.9)
    add(out, modes(0.4, [95, 180, 330], [.14, .08, .04], [1, .6, .4], r, 0.001), 2.08, 1.0)
    return fade(out, 0.001, 0.2)


@sound("cell_door", "foley", 2, volume=4, reach=50)
def _(r, i):
    """Bars into their frame, and the room answers."""
    out = silence(2.0)
    f = [148, 156][i]
    add(out, modes(1.6, [f, f * 2.31, f * 3.9, f * 6.2, f * 9.1], [.9, .6, .35, .2, .1], [1, .8, .6, .4, .25], r, 0.0006), 0.01, 0.8)
    add(out, lp(noise(r, 0.09), 1500) * decay(0.09, 0.03), 0.008, 0.9)
    add(out, modes(0.6, [f * 1.9, f * 4.4, f * 7.0], [.3, .15, .08], [1, .7, .4], r, 0.0005), 0.13, 0.45)
    return fade(out, 0.0005, 0.5)


@sound("shower", "foley", 1, volume=-2, reach=14)
def _(r, i):
    """Water on tiles: a steady hiss, drops over it, and the pipe knocking as it is turned off."""
    seconds = 5.0
    out = bp(noise(r, seconds), 1400, 9000, 1) * 0.42 + bp(noise(r, seconds), 300, 1200, 1) * 0.16
    for _ in range(150):
        f = r.uniform(700, 2600)
        add(out, modes(0.05, [f, f * 1.6], [.010, .006], [1, .4], r, 0.0008), r.uniform(0.1, seconds - 0.5), r.uniform(0.05, 0.2))
    out = out * curve(seconds, [(0, 0.0), (0.35, 1.0), (seconds - 0.7, 1.0), (seconds - 0.25, 0.05), (seconds, 0.0)])
    add(out, modes(0.2, [140, 310, 520], [.06, .04, .02], [1, .6, .3], r, 0.001), seconds - 0.3, 0.35)
    return fade(out, 0.05, 0.05)


@sound("frying", "foley", 1, reach=12)
def _(r, i):
    """Something goes into a hot pan and spits."""
    seconds = 3.4
    out = hp(noise(r, seconds), 3500, 1) * 0.22 * curve(seconds, [(0, 0.0), (0.12, 1.0), (0.8, 0.55), (seconds - 0.4, 0.5), (seconds, 0.0)])
    add(out, modes(0.3, [420, 980, 1730], [.08, .06, .03], [1, .6, .3], r, 0.001), 0.01, 0.3)
    for _ in range(90):
        add(out, hp(noise(r, 0.012), 2500, 1) * decay(0.012, 0.003), r.uniform(0.15, seconds - 0.4), r.uniform(0.15, 0.7))
    return fade(out, 0.004, 0.2)


@sound("washing_drum", "foley", 1, reach=18)
def _(r, i):
    """A drum of wet shirts: a motor's hum, and a soft fall with every turn."""
    seconds = 5.5
    level = curve(seconds, [(0, 0.0), (0.5, 1.0), (seconds - 0.9, 1.0), (seconds, 0.0)])
    t = np.arange(len(level)) / SR
    out = (np.sin(2 * np.pi * 50 * t) * 0.16 + np.sin(2 * np.pi * 100 * t) * 0.09 + lp(noise(r, seconds), 260) * 0.3) * level
    at = 0.35
    while at < seconds - 0.8:
        add(out, lp(noise(r, 0.3), 420) * decay(0.3, 0.07), at, 1.1)
        add(out, bp(noise(r, 0.35), 500, 2200, 1) * decay(0.35, 0.10), at + 0.03, 0.22)
        at += 0.62 + r.uniform(-0.02, 0.02)
    return fade(out, 0.02, 0.3)


@sound("trunk_lid", "foley", 1)
def _(r, i):
    """Two clasps, then a heavy lid leaning back on its hinges."""
    out = silence(1.0)
    for at in (0.01, 0.13):
        add(out, modes(0.12, [1900, 3100, 4700], [.02, .015, .01], [1, .7, .4], r, 0.0004), at, 0.5)
    creak = svf(noise(r, 0.4), curve(0.4, [(0, 380), (0.4, 620)]), 14.0, "bp") * curve(0.4, [(0, 0.0), (0.1, 1.0), (0.4, 0.0)])
    add(out, creak, 0.26, 0.5)
    add(out, modes(0.3, [95, 170, 260], [.08, .05, .04], [1, .7, .4], r, 0.002), 0.62, 0.9)
    return fade(out, 0.0004, 0.1)


@sound("card_deal", "foley", 3, volume=-2, reach=10)
def _(r, i):
    """One card off the pack, over cloth."""
    out = silence(0.24)
    add(out, bp(noise(r, 0.11), 1800, 7500, 1) * curve(0.11, [(0, 0.0), (0.03, 1.0), (0.11, 0.0)]), 0.002, 0.5)
    add(out, hp(noise(r, 0.02), 2600, 1) * decay(0.02, 0.004), r.uniform(0.085, 0.1), 0.7)
    add(out, lp(noise(r, 0.05), 500) * decay(0.05, 0.012), 0.1, 0.6)
    return fade(out, 0.0006, 0.05)


@sound("chips_down", "foley", 2, volume=-1, reach=12)
def _(r, i):
    """Marks pushed into the middle: a few coins, not quite together."""
    out = silence(0.6)
    for k in range(5):
        f = r.uniform(3100, 4300)
        add(out, modes(0.22, [f, f * 1.47, f * 2.2], [.05, .03, .02], [1, .6, .3], r, 0.0004), 0.01 + k * r.uniform(0.03, 0.055), r.uniform(0.25, 0.5))
    add(out, lp(noise(r, 0.06), 700) * decay(0.06, 0.015), 0.012, 0.5)
    return fade(out, 0.0004, 0.12)


@sound("car_keys", "foley", 2)
def _(r, i):
    """Two keys and a tag on a ring, picked up and closed in a hand."""
    out = silence(0.62)
    at = 0.004
    while at < 0.40:
        f = r.uniform(3600, 6400)
        gain = r.uniform(0.18, 0.42) * (1.0 - at * 1.6)
        add(out, modes(0.16, [f, f * 1.37, f * 1.93], [.05, .032, .018], [1, .55, .3], r, 0.0003), at, gain)
        at += r.uniform(0.03, 0.085)
    add(out, bp(noise(r, 0.09), 500, 2600, 1) * decay(0.09, 0.03), 0.43, 0.35)
    return fade(out, 0.0004, 0.08)


@sound("cab_radio", "foley", 3, volume=1, reach=18)
def _(r, i):
    """Rafe on the radio: the key goes down, a narrow voice nobody could write down, a squelch tail."""
    seconds = [1.25, 1.6, 1.0][i]
    out = silence(seconds + 0.35)
    add(out, modes(0.05, [1700, 2900], [.010, .006], [1, .6], r, 0.0004), 0.0, 0.5)
    add(out, bp(noise(r, seconds + 0.2), 700, 3200, 1) * curve(seconds + 0.2, [(0, 0.0), (0.03, 0.5), (0.1, 0.16), (seconds, 0.16), (seconds + 0.05, 0.7), (seconds + 0.2, 0.0)]), 0.02, 0.35)
    at = 0.14
    while at < seconds - 0.15:  # syllables: a buzz through two formants that move
        long = r.uniform(0.07, 0.17)
        n = int(long * SR)
        t = np.arange(n) / SR
        f = r.uniform(98, 138) * (1 - 0.12 * t / long)
        buzz = np.sign(np.sin(2 * np.pi * np.cumsum(np.full(n, 1.0) * f) / SR)) * 0.5 + noise(r, long)[:n] * 0.12
        low, high = r.uniform(420, 760), r.uniform(1100, 2100)
        voice = bp(buzz, low * 0.8, low * 1.25, 1) + bp(buzz, high * 0.85, high * 1.18, 1) * 0.8
        add(out, voice * np.sin(np.pi * t / long) ** 0.6, at, r.uniform(0.7, 1.0))
        at += long + (r.uniform(0.09, 0.16) if r.random() < 0.25 else r.uniform(0.0, 0.035))
    out = np.tanh(bp(out, 450, 2900, 1) * 2.2) * 0.5
    add(out, modes(0.05, [1500, 2500], [.012, .006], [1, .5], r, 0.0004), seconds + 0.16, 0.5)
    return fade(out, 0.0006, 0.05)


@sound("station_bell", "foley", 1, volume=8, reach=120)
def _(r, i):
    """The bell of a fire house: a heavy cup, rung fast by hand and left to hang in the room."""
    out = silence(6.0)
    f = 612.0
    at = 0.02
    for k in range(17):
        partials = [f * m * (1 + r.uniform(-0.0006, 0.0006)) for m in (0.5, 1.0, 1.19, 1.52, 2.03, 2.71, 3.74)]
        tone = modes(2.6, partials, [1.5, 1.2, .8, .6, .4, .22, .12], [.45, 1, .55, .5, .42, .3, .2], r, 0.0004)
        add(out, tone, at, 0.34 * r.uniform(0.82, 1.0))
        add(out, hp(noise(r, 0.01), 3000, 1) * decay(0.01, 0.002), at, 0.25)
        at += 0.155 + (0.02 if k % 2 else -0.01) + r.uniform(-0.006, 0.006)
    return fade(out, 0.0005, 1.4)


@sound("fire_hose", "foley", 1, loop=True, volume=3, reach=45)
def _(r, i):
    """Water under pressure out of a brass nozzle: a broad hiss, a hollow in the pipe, and a pump that beats underneath."""
    seconds = 4.0
    n = count(seconds)
    t = np.arange(n) / SR
    flutter = 1.0 + 0.10 * np.sin(2 * np.pi * 6.5 * t) + 0.05 * np.sin(2 * np.pi * 11.25 * t)
    body = np.zeros(n * 2)
    air = bp(noise(r, seconds * 2), 900, 8500, 1)[: n * 2] * 0.42
    pipe = bp(noise(r, seconds * 2), 220, 620, 2)[: n * 2] * 0.5
    low = lp(noise(r, seconds * 2), 130)[: n * 2] * 0.5
    body = air + pipe + low
    k = count(0.5)  # the end runs over into the beginning
    out = body[: n].copy()
    ramp = np.sqrt(np.linspace(0, 1, k))
    out[:k] = out[:k] * ramp + body[n: n + k] * ramp[::-1]
    return out * flutter


@sound("fire_burns", "foley", 1, loop=True, volume=4, reach=75)
def _(r, i):
    """A fire out of doors: a low roar that breathes, and wood that cracks in it."""
    seconds = 7.0
    n = count(seconds)
    k = count(0.7)
    roar = lp(noise(r, seconds + 1.0), 240)[: n + k] * 1.1 + bp(noise(r, seconds + 1.0), 300, 1400, 1)[: n + k] * 0.18
    breath = 1.0 + 0.55 * lp(noise(r, seconds + 1.0), 2.5)[: n + k] * 14
    roar = roar * np.clip(breath, 0.35, 1.9)
    out = roar[:n].copy()
    ramp = np.sqrt(np.linspace(0, 1, k))
    out[:k] = out[:k] * ramp + roar[n: n + k] * ramp[::-1]
    for _ in range(85):
        f = r.uniform(900, 4200)
        crack = hp(noise(r, 0.02), 1200, 1) * decay(0.02, r.uniform(0.0015, 0.005))
        add(out, crack, r.uniform(0.0, seconds - 0.2), r.uniform(0.1, 0.8) ** 1.6)
        if r.random() < 0.25:
            add(out, modes(0.08, [f * 0.4, f * 0.9], [.02, .01], [1, .5], r, 0.0006), r.uniform(0.0, seconds - 0.2), 0.3)
    return out[:n]


@sound("vault_wheel", "foley", 1, volume=2, reach=18)
def _(r, i):
    """A spoked wheel spun by hand, slowing, and twelve bolts coming home into the door one after another."""
    seconds = 2.6
    out = silence(seconds)
    at, step = 0.02, 0.055
    while at < 1.5:
        add(out, modes(0.09, [r.uniform(720, 780), 1430, 2650], [.022, .014, .008], [1, .5, .3], r, 0.0004), at, 0.34)
        at += step
        step *= 1.06
    whirr = svf(noise(r, 1.6), curve(1.6, [(0, 520), (0.5, 640), (1.6, 260)]), 7.0, "bp") * curve(1.6, [(0, 0.0), (0.12, 1.0), (1.0, 0.6), (1.6, 0.0)])
    add(out, whirr, 0.0, 1.1)
    for k in range(4):
        f = 118 - 5 * k
        add(out, modes(0.6, [f, f * 1.9, f * 3.3, f * 6.1], [.17, .11, .06, .02], [1, .7, .4, .2], r, 0.0008), 1.45 + k * 0.13, 0.42)
        add(out, lp(noise(r, 0.05), 900) * decay(0.05, 0.02), 1.45 + k * 0.13, 0.2)
    return fade(out, 0.0005, 0.4)


@sound("vault_door", "foley", 1, volume=4, reach=30)
def _(r, i):
    """Six tons on a pin: air drawn past the rim, a low groan, and the stop."""
    seconds = 5.6
    out = silence(seconds)
    add(out, modes(0.7, [64, 121, 207, 390], [.30, .2, .1, .04], [1, .7, .4, .2], r, 0.002), 0.01, 0.9)
    body = curve(4.6, [(0, 0.0), (0.7, 1.0), (3.6, 0.8), (4.6, 0.0)])
    add(out, lp(noise(r, 4.6), 150) * body, 0.1, 1.2)
    add(out, bp(noise(r, 1.4), 500, 1900, 1) * np.sin(np.linspace(0, np.pi, count(1.4))) ** 2, 0.12, 0.22)
    groan = svf(noise(r, 3.4), curve(3.4, [(0, 92), (1.1, 128), (2.4, 104), (3.4, 84)]), 26.0, "bp") * np.sin(np.linspace(0, np.pi, count(3.4))) ** 2
    add(out, groan, 0.7, 0.8)
    add(out, modes(0.9, [52, 99, 178, 330], [.34, .22, .1, .05], [1, .7, .4, .2], r, 0.002), 4.62, 1.0)
    return fade(out, 0.002, 0.3)
