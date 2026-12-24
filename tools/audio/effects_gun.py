"""Firearms, bullets, explosions. Every shot is built from a pressure wave, a crack, a body, the action and the street."""
from catalogue import sound
from dsp import *
from effects_object import clack, plate, shards


def blast(r, seconds, wave_ms, punch, body, body_t60, crack, sub, drop):
    """The muzzle report itself, before any space around it."""
    out = silence(seconds)
    t = times(0.05)
    w = wave_ms / 1000
    add(out, (1 - t / w) * np.exp(-1.6 * t / w), 0, punch)  # overpressure, then suction
    add(out, bp(noise(r, 0.3), 300, 2600, 1) * decay(0.3, body_t60, 0.0002), 0, body)
    add(out, hp(noise(r, 0.16), 1500, 1) * decay(0.16, body_t60 * .8, 0.0001), 0, crack)
    low = smooth_curve(0.4, [(0, drop[0]), (0.04, drop[1]), (0.4, drop[2])])
    add(out, np.sin(TAU * phase(low)) * decay(0.4, body_t60 * 2.0, 0.001), 0.0005, sub)
    return out


def outdoors(r, dry, seconds, level, bright, first=0.028, last=0.4):
    """Street slap plus a tail that rolls off as it dies."""
    out = np.zeros(count(seconds))
    out[:len(dry)] += dry[:len(out)]
    wet = signal.oaconvolve(hp(dry, 260, 1), street_ir(r, seconds * 0.8, 9, first, last, bright))[:len(out)]
    n = len(out)
    t = np.arange(n) / SR
    air = hp(svf(r.standard_normal(n), 350 + bright * np.exp(-t / (seconds * 0.16)), 0.6), 160, 1)
    air *= np.exp(-6.908 * t / (seconds * 0.85)) * np.minimum(t / 0.012, 1)
    return out + wet * level + air * level * 0.55


GUNS = {
    #           wave  punch body  t60   crack sub  drop            tail  level bright  drive
    "pistol":  (0.55, 1.6, 1.5, 0.080, 1.5, 0.55, (280, 130, 70), 1.1, 0.16, 5200, 1.7),
    "shotgun": (1.10, 2.0, 2.0, 0.140, 1.3, 1.10, (210, 90, 46), 1.6, 0.20, 4200, 2.0),
    "rifle":   (0.45, 2.0, 1.7, 0.095, 2.2, 0.65, (320, 120, 58), 1.7, 0.21, 6500, 2.0),
}
ACTION = {"pistol": 2300, "shotgun": 1300, "rifle": 1750}


def _near(name):
    wave, punch, body, t60, crack, sub, drop, tail, level, bright, push = GUNS[name]

    def make(r, i):
        v = lambda x: x * r.uniform(0.9, 1.1)
        dry = blast(r, 0.5, v(wave), v(punch), v(body), v(t60), v(crack), v(sub), drop)
        if name == "rifle":  # bullet's own shock, slightly ahead of the report
            add(dry, hp(noise(r, 0.02), 3000, 1) * decay(0.02, 0.008, 0.00005), 0, 1.0)
        out = outdoors(r, drive(dry * 0.7, push), tail, level, bright)
        if name != "shotgun":
            add(out, clack(r, ACTION[name], 0.07, 0.03, 0.3), r.uniform(0.045, 0.06), 0.2)
        out = drive(out, 1.1)
        return fade(out, 0.0001, tail * 0.35)
    return make


def _far(name):
    wave, punch, body, t60, crack, sub, drop, tail, level, bright, push = GUNS[name]

    def make(r, i):
        dry = drive(blast(r, 0.5, wave * 2.2, punch, body, t60 * 1.6, crack * 0.25, sub * 1.4, drop), 1.6)
        dry = hp(lp(dry, 1700 if name != "rifle" else 2400, 1), 75, 1)
        out = np.zeros(count(tail + 1.4))
        # Air smears the report; hills and towers return it late.
        smear = np.r_[1.0, r.standard_normal(count(0.03)) * np.exp(-np.arange(count(0.03)) / 300) * 0.1]
        dry = signal.oaconvolve(dry, smear)
        out[:len(dry)] += dry
        wet = signal.oaconvolve(dry, street_ir(r, tail + 1.0, 8, 0.12, 1.15, 1300))[:len(out)]
        out += wet * 0.75
        return fade(lp(out, 3200, 1), 0.001, 0.9)
    return make


for _name in GUNS:
    # Chosen by ear on 24 Dec 2026: the pistol is made here, the shotgun only close by. The rest is in effects_recorded.py.
    if _name in ("pistol", "shotgun"):
        sound(_name + "_shot", "gun", 5, far="pistol_shot_far" if _name == "pistol" else "shotgun_real_far", far_from=85)(_near(_name))
    if _name == "pistol":
        sound(_name + "_shot_far", "gun_far", 3)(_far(_name))


def _sequence(r, seconds, events):
    out = silence(seconds)
    for at, part, gain in events:
        add(out, part, at + r.uniform(-0.006, 0.006) if at > 0.01 else at, gain)
    return fade(out, 0.001, 0.08)


def slide(r, seconds, low, high):
    """Metal running in a channel."""
    env = np.sin(np.linspace(0, math.pi, count(seconds))) ** 0.7
    return (bp(noise(r, seconds), low, high, 1) * env * 0.5
            + grains(r, seconds, 900, low, high, (0.0002, 0.001), env) * 0.5)


@sound("pistol_reload", "foley", 2, pitch=0.02)
def _(r, i):
    return _sequence(r, 1.5, [
        (0.00, clack(r, 2100, 0.06, 0.025), 0.5), (0.04, slide(r, 0.13, 1200, 5000), 0.35),
        (0.66, slide(r, 0.09, 900, 4200), 0.4), (0.76, clack(r, 1250, 0.1, 0.04, 1.0), 0.9),
        (1.10, slide(r, 0.08, 1500, 6000), 0.5), (1.20, clack(r, 1800, 0.1, 0.04, 0.8), 1.0)])


@sound("rifle_reload", "foley", 2, pitch=0.02)
def _(r, i):
    return _sequence(r, 2.2, [
        (0.00, clack(r, 1500, 0.07, 0.03, 0.4), 0.6), (0.05, slide(r, 0.18, 800, 3800), 0.4),
        (0.95, clack(r, 900, 0.09, 0.04, 0.8), 0.5), (1.07, clack(r, 1050, 0.12, 0.05, 1.2), 1.0),
        (1.58, slide(r, 0.12, 1000, 4500), 0.6), (1.71, clack(r, 1300, 0.08, 0.04, 0.6), 0.7),
        (1.84, clack(r, 1150, 0.13, 0.05, 1.1), 1.0)])


@sound("shotgun_shell", "foley", 4, pitch=0.03)
def _(r, i):
    return _sequence(r, 0.42, [
        (0.00, slide(r, 0.1, 700, 3000), 0.4), (0.1, clack(r, 780, 0.1, 0.035, 1.0), 0.8), (0.16, clack(r, 1700, 0.06, 0.02), 0.4)])


@sound("shotgun_pump", "foley", 3, pitch=0.02)
def _(r, i):
    return _sequence(r, 0.62, [
        (0.00, slide(r, 0.11, 700, 4000), 0.6), (0.11, clack(r, 820, 0.12, 0.05, 1.2), 1.0),
        (0.25, slide(r, 0.1, 800, 4400), 0.6), (0.35, clack(r, 980, 0.12, 0.05, 1.3), 1.0)])


@sound("gun_empty", "foley", 3, pitch=0.03, volume=-10)
def _(r, i):
    return _sequence(r, 0.14, [(0, clack(r, 2600, 0.05, 0.015), 0.8), (0.03, clack(r, 1900, 0.06, 0.02, 0.4), 0.5)])


@sound("gun_draw", "foley", 2, volume=-10)
def _(r, i):
    return _sequence(r, 0.5, [(0.0, slide(r, 0.2, 700, 4500), 0.5), (0.2, clack(r, 1600, 0.06, 0.025, 0.3), 0.5)])


@sound("shell_drop", "foley", 6, volume=-9, reach=18)
def _(r, i):
    out = silence(0.7)
    f, at, g = r.uniform(3300, 4300), 0.002, 1.0
    for _ in range(5):
        add(out, modes(0.2, [f, f * 1.53, f * 2.4], [0.09, 0.06, 0.04], [1, .6, .4], r, 0.0001), at, g)
        at += r.uniform(0.07, 0.13) * g ** 0.5
        g *= r.uniform(0.35, 0.6)
    return fade(out, 0.0002, 0.1)


# ---- bullets ----------------------------------------------------------------------------------------------

@sound("ricochet", "impact", 6, volume=-5, reach=90)
def _(r, i):
    length = r.uniform(0.55, 0.95)
    out = silence(length + 0.1)
    add(out, clack(r, 2400, 0.06, 0.03), 0, 0.7)
    t = times(length)
    top = r.uniform(2300, 4200)
    pitch = top * np.exp(-t / length * r.uniform(0.7, 1.3))
    spin = 1 + 0.02 * np.sin(TAU * phase(curve(length, [(0, 95), (length, 38)])))  # tumbling slug
    c = phase(pitch * spin)
    tone = np.sin(TAU * c) + 0.4 * np.sin(TAU * 2.01 * c) + 0.2 * np.sin(TAU * 3.02 * c)
    air = svf(noise(r, length), pitch, 9, "bp") * 1.4
    env = np.minimum(t / 0.02, 1) * np.exp(-3.6 * t / length)
    add(out, (0.4 * tone + air) * env, 0.004, 0.8)
    return fade(out, 0.0002, 0.12)


@sound("bullet_pass", "impact", 5, volume=-6, level=-18, reach=20)
def _(r, i):
    out = silence(0.32)
    add(out, hp(noise(r, 0.02), 2500, 1) * decay(0.02, 0.008, 0.00005), 0.03, 1.0)
    arc = np.exp(-((times(0.3) - 0.035) / 0.05) ** 2)
    add(out, svf(noise(r, 0.3), curve(0.3, [(0, 5200), (0.04, 3600), (0.3, 900)]), 2.5, "bp") * arc, 0, 1.1)
    return fade(out, 0.004, 0.08)


def _hit(material):
    def make(r, i):
        out = silence(0.55)
        add(out, bp(noise(r, 0.03), 500, 7000, 1) * decay(0.03, 0.014, 0.0001), 0, 0.9)
        add(out, modes(0.12, [r.uniform(130, 190)], [0.06], [1], r, 0.0008), 0, 0.6)
        if material == "stone":
            add(out, grains(r, 0.45, 520, 1300, 8000, (0.0002, 0.0012), decay(0.45, 0.35, 0.004)), 0.004, 0.55)
        elif material == "metal":
            add(out, plate(r, 0.5, r.uniform(420, 640), 20, 0.4, 1.0, 0.45), 0, 0.55)
        elif material == "wood":
            f = r.uniform(260, 380)
            add(out, modes(0.2, [f, f * 1.7, f * 2.6, f * 4.1], [0.07, 0.05, 0.04, 0.02], [1, .8, .6, .4], r), 0, 0.8)
            add(out, grains(r, 0.2, 180, 1200, 5000, (0.0005, 0.003), decay(0.2, 0.15)), 0.004, 0.5)
        elif material == "dirt":
            out = lp(out, 1500, 1)
            add(out, grains(r, 0.45, 900, 500, 4000, (0.0003, 0.002), decay(0.45, 0.3, 0.01)), 0.006, 0.4)
        elif material == "body":
            out = lp(out, 1300, 1) * 1.4
            add(out, bp(noise(r, 0.12), 250, 1100, 1) * decay(0.12, 0.08, 0.002), 0.002, 0.7)
        elif material == "water":
            env = curve(0.45, [(0, 0), (0.01, 1), (0.45, 0)]) ** 2
            add(out, bp(noise(r, 0.45), 700, 6000, 1) * env, 0, 0.7)
        return fade(out, 0.0002, 0.15)
    return make


for _material in ("stone", "metal", "wood", "dirt", "body", "water"):
    sound("bullet_" + _material, "impact", 5, volume=-8, level=-17, reach=60)(_hit(_material))


@sound("explosion", "gun", 3, level=-9, unit=24.0, reach=450, far="explosion_far", far_from=160)
def _(r, i):
    dry = blast(r, 1.2, 4.0, 2.6, 3.0, 0.4, 1.3, 1.0, (120, 52, 30))
    add(dry, bp(noise(r, 1.2), 45, 330, 1) * decay(1.2, 0.9, 0.003), 0, 3.6)
    out = outdoors(r, drive(dry * 0.6, 3.2), 3.4, 0.5, 2600, 0.04, 0.7)
    debris = curve(2.6, [(0, 0), (.25, 1), (1.1, .5), (2.6, 0)]) ** 1.5
    add(out, grains(r, 2.6, 260, 500, 5000, (0.0006, 0.004), debris), 0.15, 0.35)
    add(out, shards(r, 1.8, 90, 0.6), 0.2, 0.2)
    return fade(drive(out, 1.4), 0.0003, 1.2)


@sound("explosion_far", "gun_far", 2, unit=180.0, reach=1600)
def _(r, i):
    dry = drive(blast(r, 1.2, 9.0, 1.6, 1.2, 0.7, 0.1, 2.6, (75, 42, 24)), 1.5)
    add(dry, lp(noise(r, 1.2), 160, 1) * decay(1.2, 1.1, 0.02), 0, 2.0)
    out = np.zeros(count(5.0))
    dry = lp(dry, 700, 1)
    out[:len(dry)] += dry
    out += 0.7 * signal.oaconvolve(dry, street_ir(r, 4.0, 8, 0.3, 2.4, 600))[:len(out)]
    return fade(out, 0.004, 2.0)
