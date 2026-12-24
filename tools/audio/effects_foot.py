"""Footsteps, landings, cloth, punches and falls."""
from catalogue import sound
from dsp import *


def _contact(r, surface, weight):
    """One part of the shoe meeting one surface. `weight` 0 to 1."""
    n = 0.5
    out = silence(n)
    thump = lambda f, t, a: add(out, modes(0.2, [f * r.uniform(.92, 1.08), f * 2.1], [t, t * .6], [a * .42, a * .3], r, 0.002), 0, weight)
    if surface == "tarmac":
        thump(88, 0.09, 0.9)
        slap = bp(noise(r, 0.06), 320, 1500, 1) * decay(0.06, 0.035)
        add(out, slap, 0, 0.55 * weight)
        env = decay(0.16, 0.12, 0.004)
        add(out, grains(r, 0.16, 520, 1500, 7000, (0.0002, 0.0009), env), 0.002, 0.6 * weight)
        add(out, bp(noise(r, 0.16), 1800, 6500, 1) * env, 0.002, 0.13 * weight)
    elif surface == "stone":
        thump(120, 0.06, 0.6)
        f = r.uniform(780, 980)
        add(out, modes(0.12, [f, f * 1.83, f * 2.71, f * 4.1], [0.05, 0.035, 0.025, 0.018], [0.5, 0.4, 0.3, 0.25], r), 0, weight)
        add(out, bp(noise(r, 0.03), 900, 5200, 1) * decay(0.03, 0.016), 0, 0.9 * weight)
        add(out, grains(r, 0.1, 160, 2500, 8000, (0.0002, 0.0007), decay(0.1, 0.08, 0.003)), 0.003, 0.2 * weight)
    elif surface == "metal":
        thump(105, 0.12, 0.55)
        f = r.uniform(175, 215)
        add(out, plate(r, 0.5, f, 26, 0.55, 0.9, 0.55), 0, 0.42 * weight)
        add(out, bp(noise(r, 0.02), 1500, 6000, 1) * decay(0.02, 0.012), 0, 0.5 * weight)
        add(out, plate(r, 0.2, f * 5.1, 8, 0.12, 1.0, 0.4), r.uniform(0.018, 0.035), 0.12 * weight)  # loose panel
    elif surface == "wood":
        f = r.uniform(128, 158)
        ratios = [1, 1.62, 2.31, 3.18, 4.4, 6.1]
        add(out, modes(0.3, [f * q * r.uniform(.96, 1.04) for q in ratios], [0.16, 0.12, 0.09, 0.06, 0.04, 0.03],
                       [.6, .7, .8, .7, .5, .4], r, 0.0006), 0, 0.5 * weight)
        add(out, bp(noise(r, 0.04), 500, 4200, 1) * decay(0.04, 0.024), 0, 0.75 * weight)
        add(out, grains(r, 0.12, 120, 900, 4000, (0.0004, 0.0015), decay(0.12, 0.1, 0.004)), 0.004, 0.18 * weight)
    elif surface == "sand":
        env = curve(0.24, [(0, 0), (0.025, 1), (0.08, 0.6), (0.24, 0)]) ** 1.5
        add(out, grains(r, 0.24, 3800, 700, 6500, (0.0002, 0.0012), env, 1.5), 0, 0.3 * weight)
        add(out, bp(noise(r, 0.24), 450, 3200, 1) * env, 0, 0.16 * weight)
        thump(70, 0.07, 0.35)
    elif surface == "grass":
        env = curve(0.26, [(0, 0), (0.02, 0.8), (0.07, 1), (0.14, 0.35), (0.26, 0)]) ** 1.4
        add(out, bp(noise(r, 0.26), 1800, 8500, 1) * env * (0.6 + 0.4 * np.abs(lp(noise(r, 0.26), 60) * 8)), 0, 0.11 * weight)
        add(out, grains(r, 0.26, 420, 1200, 8500, (0.0003, 0.0014), env, 2.2), 0, 0.45 * weight)
        thump(76, 0.08, 0.5)
    elif surface == "water":
        env = curve(0.4, [(0, 0), (0.012, 1), (0.1, 0.45), (0.4, 0)]) ** 1.6
        add(out, bp(noise(r, 0.4), 500, 6500, 1) * env, 0, 0.3 * weight)
        add(out, bubbles(r, 0.4, 60, 350, 2200, env), 0.01, 0.5 * weight)
        thump(95, 0.07, 0.4)
    return out


def bubbles(r, seconds, rate, low, high, envelope=None):
    """Rising chirps of trapped air (Minnaert bubbles)."""
    out = silence(seconds + 0.12)
    env = np.ones(count(seconds)) if envelope is None else envelope
    chance = env / env.sum()
    for start in r.choice(len(env), r.poisson(rate * seconds), p=chance):
        f = math.exp(r.uniform(math.log(low), math.log(high)))
        t = times(min(0.11, 28 / f))
        rise = f * (1 + t * r.uniform(1, 9))
        add(out, np.sin(TAU * phase(rise)) * np.exp(-t * f * 0.16) * np.minimum(t / 0.0008, 1), start / SR, r.random() ** 2)
    return out[:len(env)]


def _step(surface):
    def make(r, i):
        out = silence(0.55)
        roll = r.uniform(0.07, 0.105)
        add(out, _contact(r, surface, 1.0), 0.003)
        add(out, _contact(r, surface, r.uniform(0.4, 0.62)), roll)
        if surface in ("tarmac", "stone"):  # sole scuffing between heel and toe
            add(out, bp(noise(r, 0.07), 1200, 5000, 1) * np.hanning(count(0.07)), roll * 0.45, r.uniform(0.01, 0.045))
        out = hp(out, 45)
        end = {"metal": 0.5, "water": 0.45, "sand": 0.36, "grass": 0.38}.get(surface, 0.32)
        return fade(out[:count(end)], 0.0008, 0.06)
    return make


# ---- shoes on hard ground ---------------------------------------------------------------------------------

def _knock(r, body, thud, t60, low, high, length, grit, weight):
    """A soft-soled shoe on something hard: a dull body, the sole's short slap and a trace of grit. Nothing rings:
    every partial is gone within `t60`, too soon to be heard as a note."""
    out = silence(0.2)
    f = body * r.uniform(.92, 1.08)
    add(out, modes(0.12, [f, f * 1.7, f * 2.9], [t60, t60 * .7, t60 * .45], [.7, .6, .5], r, 0.0015), 0, thud * weight)
    slap = bp(noise(r, length * 2), low, high, 1) * decay(length * 2, length, 0.0012)
    add(out, slap, 0.0005, 1.6 * weight)
    add(out, grains(r, 0.09, 260, 1400, 4200, (0.0002, 0.0007), decay(0.09, 0.07, 0.004)), 0.004, grit * weight)
    return out


def _road(r, weight):
    return lp(_knock(r, 105, 0.42, 0.06, 280, 1100, 0.045, 0.3, weight), 3800, 1)


def _paving(r, weight):
    return _knock(r, 165, 0.5, 0.036, 480, 2000, 0.022, 0.14, weight)


def _splash(r, weight, dark=1.0):
    """The film of water a sole presses out sideways, then a few drops falling back."""
    out = silence(0.3)
    env = curve(0.16, [(0, 0), (0.006, 1), (0.03, 0.5), (0.16, 0)]) ** 1.5
    add(out, bp(noise(r, 0.16), 700 * dark, 5200 * dark, 1) * env, 0.002, 0.42 * weight)
    add(out, bubbles(r, 0.2, 45, 500 * dark, 2400 * dark, curve(0.2, [(0, 0.2), (0.03, 1), (0.2, 0.1)])), 0.012, 0.3 * weight)
    return out


HARD = {"road": _road, "paving": _paving}
SOAKED = {"sand": (0.45, 2600), "grass": (0.6, 4200), "wood": (0.8, 3600), "metal": (0.9, 5200)}  # splash darkness, top of the dry sound


def step(surface, wet=False, running=False):
    """A step: heel then toe when walking, one firm hit when running on hard ground."""
    def make(r, i):
        out = silence(0.6)
        roll = r.uniform(0.07, 0.105)
        hits = [(0.003, 1.0), (0.003 + roll, r.uniform(0.34, 0.5))]
        if running and surface in HARD:
            hits = [(0.003, 1.0), (0.003 + r.uniform(0.012, 0.02), 0.45)]  # the foot lands almost flat
        for at, weight in hits:
            if surface in HARD:
                add(out, HARD[surface](r, weight), at)
                if wet:
                    add(out, _splash(r, weight, 0.8 if surface == "road" else 1.0), at, 0.9)
            else:
                dark, top = SOAKED[surface]
                dry = _contact(r, surface, weight)
                add(out, lp(dry, top, 1) if wet else dry, at)
                if wet:
                    add(out, _splash(r, weight, dark), at, 0.8)
        out = hp(out, 45)
        end = 0.5 if surface == "metal" else (0.42 if wet else 0.32)
        return fade(out[:count(end)], 0.0008, 0.06)
    return make


for _surface in ("tarmac", "stone", "metal", "wood", "sand", "grass", "water"):
    sound("step_" + _surface, "step", variations=8)(_step(_surface))


@sound("land", "foley", 3)
def _(r, i):
    out = silence(0.5)
    for at, w in ((0.002, 1.0), (r.uniform(0.02, 0.05), 0.8)):
        add(out, modes(0.3, [62, 104, 171], [0.16, 0.1, 0.07], [1, .6, .3], r, 0.003), at, w)
        add(out, _contact(r, "tarmac", 0.8), at)
    add(out, cloth(r, 0.3), 0.01, 0.25)
    return fade(out, 0.001, 0.1)


def cloth(r, seconds):
    env = np.abs(lp(noise(r, seconds), 14)) * 20 * np.hanning(count(seconds)) ** 0.7
    return bp(noise(r, seconds), 900, 5200, 1) * env


@sound("cloth", "foley", 4, volume=-8)
def _(r, i):
    return fade(cloth(r, 0.35), 0.02, 0.08)


@sound("jump", "foley", 3, volume=-7)
def _(r, i):
    out = cloth(r, 0.32) * 0.6
    add(out, _contact(r, "tarmac", 0.5), 0.01)
    return fade(out, 0.004, 0.08)


# ---- melee ------------------------------------------------------------------------------------------------

def _flesh(r, weight, crack):
    out = silence(0.42)
    drop = smooth_curve(0.2, [(0, 190), (0.05, 88), (0.2, 58)])
    add(out, np.sin(TAU * phase(drop)) * decay(0.2, 0.15, 0.0015), 0.002, 0.7 * weight)
    slap = bp(noise(r, 0.09), 420, 2100, 1) * decay(0.09, 0.06, 0.0006)
    add(out, slap, 0, 1.5)
    add(out, bp(noise(r, 0.03), 1800, 7000, 1) * decay(0.03, 0.02), 0, 1.2 * crack)
    add(out, lp(noise(r, 0.2), 420, 1) * decay(0.2, 0.15, 0.004), 0.004, 0.7 * weight)
    for _ in range(int(3 * crack)):
        add(out, modes(0.03, [r.uniform(700, 1900)], [0.014], [0.5], r), r.uniform(0.0, 0.018), crack)
    return drive(out, 1.6)


@sound("punch_light", "melee", 5, volume=-6)
def _(r, i):
    return fade(_flesh(r, 0.55, 0.45), 0.0005, 0.1)


@sound("punch_heavy", "melee", 5)
def _(r, i):
    out = _flesh(r, 1.0, 1.0)
    add(out, cloth(r, 0.25), 0.01, 0.12)
    return fade(out, 0.0005, 0.1)


@sound("punch_block", "melee", 4, volume=-7)
def _(r, i):
    out = _flesh(r, 0.4, 0.2)
    add(out, cloth(r, 0.2), 0, 0.4)
    return fade(lp(out, 2600), 0.0005, 0.1)


@sound("swing", "melee", 5, volume=-9, level=-22)
def _(r, i):
    length = r.uniform(0.2, 0.28)
    arc = np.sin(np.linspace(0, math.pi, count(length))) ** 2
    air = svf(noise(r, length), 350 + 1500 * arc, 1.6, "bp") * arc ** 1.4
    return fade(air + 0.25 * hp(noise(r, length), 3500) * arc ** 3, 0.01, 0.03)


@sound("body_fall", "melee", 4, volume=-4)
def _(r, i):
    out = silence(0.95)
    at = 0.004
    for w in (0.75, 1.0, 0.45, 0.25)[: 3 + i % 2]:  # knees, torso, arm, settle
        add(out, _flesh(r, w, 0.1), at, w)
        add(out, _contact(r, "tarmac", w), at, 0.6)
        at += r.uniform(0.09, 0.19)
    add(out, cloth(r, 0.6), 0.02, 0.3)
    return fade(lp(out, 5500, 1), 0.001, 0.15)
