"""Car doors, glass and crashes made from recordings (CC0, see docs/CREDITS.md). cut_cars.py cut the takes in recordings/.

Prepared but not used by the game: build.py does not import this module, only listen.py does. Each id is the present one with `_real`
behind it, with the same level, variations and options. To adopt sounds chosen by ear, import this module in build.py, delete the
recipes that were not chosen, and play the new ids where the game plays the old ones (game_audio.gd, engine_sound.gd, dispatch.gd,
side_jobs.gd, stage.gd, shot_effects.gd, bridge_gates.gd).
"""
from functools import lru_cache
from pathlib import Path

import soundfile as sf

from catalogue import sound
from dsp import *

HERE = Path(__file__).resolve().parent / "recordings"


@lru_cache(None)
def raw(name):
    x, rate = sf.read(HERE / (name + ".flac"))
    assert rate == SR, name
    return x


def clean(x, low, strength=2.0):
    """Takes the steady noise of the place out: whatever a band never falls below is not the sound itself."""
    f, t, s = signal.stft(np.pad(x, 1024), SR, nperseg=1024, noverlap=768)
    level = np.abs(s)
    still = np.percentile(level, 15, axis=1, keepdims=True) * strength
    gain = np.clip(1 - (still / (level + 1e-12)) ** 2, 0, 1)
    gain = signal.convolve2d(gain, np.ones((3, 3)) / 9, "same", "symm")  # without this, single bands would twinkle
    y = signal.istft(s * gain, SR, nperseg=1024, noverlap=768)[1][1024:1024 + len(x)]
    return hp(y, low)


@lru_cache(None)
def hit(name, low=40, edge=0.35):
    """A take from its blow on, brought to a common loudness. A low `edge` keeps the rattle that comes before."""
    x = hp(raw(name), low)
    start = int(np.argmax(np.abs(x) > edge * np.abs(x).max()))
    x = fade(x[max(start - count(0.001), 0):], 0.0008, 0.05)
    return x * db(-14 - burst_level(x))


def tuned(x, pitch):
    """Lower and longer, or higher and shorter: a larger or smaller thing hit the same way."""
    return signal.resample(x, max(16, round(len(x) / pitch)))


# ---- doors ------------------------------------------------------------------------------------------------

def _door(name, seconds, low, gap=0.0):
    def make(r, i):
        x = clean(raw(f"{name}_{i + 1}"), low)
        x = x / np.abs(x).max()
        x = x[max(int(np.argmax(np.abs(x) > 0.05)) - count(0.012), 0):]
        if gap:  # the hand rested between the latch and the catch: take that wait out, and the catch down below the latch
            a, b = count(0.24), count(0.24 + gap)
            n = count(0.03)
            ramp = np.linspace(1, 0, n)
            x = np.concatenate([x[:a], x[a:a + n] * ramp + x[b:b + n] * ramp[::-1], x[b + n:]])
            x[a + n:] *= 0.5
        return fade(x[:count(seconds)], 0.004, seconds * 0.3)
    return make


# Two cars: the second one's catches rattle more and its door falls shut more softly.
for _id, _take, _open in (("real", "car", (0.8, 55, 0.13)), ("b_real", "car_b", (1.0, 55))):
    sound(f"car_door_open_{_id}", "foley", 3, unit=5.0, reach=60)(_door(_take + "_open", *_open))
    sound(f"car_door_close_{_id}", "foley", 4, level=-17, unit=6.0, reach=80)(_door(_take + "_close", 0.75, 38))


# ---- glass ------------------------------------------------------------------------------------------------

def pane(k, pitch):
    """The one recorded pane, put together in four ways: the burst, a second lot falling and the last pieces settling."""
    x = raw("pane_1")
    burst, second, last = (fade(x[count(a):count(b)], *f) for a, b, f in ((0, .545, (.0002, .12)), (.515, 1.07, (.015, .2)), (1.07, 1.81, (.002, .4))))
    out = silence(1.9)
    add(out, burst)
    at, level, settle = ((.51, 1.0, 1.05), (.72, .3, .42), (.33, .55, .76), (.44, .5, .92))[k % 4]
    add(out, second, at, level)
    add(out, last, settle)
    return tuned(out, pitch)


@sound("glass_break_real", "impact", 4, volume=-3)
def _(r, i):
    out = silence(1.7)
    add(out, pane(i, (1.0, 0.92, 1.08, 0.96)[i]), 0, 0.9)
    add(out, tuned(hit(f"glass_{i + 1}", 200), r.uniform(0.9, 1.1)), 0, 0.8)
    add(out, tuned(hit(f"glass_{(i + 2) % 4 + 1}", 600), r.uniform(1.0, 1.25)), r.uniform(0.3, 0.45), 0.25)  # pieces landing
    return fade(hp(out, 90), 0.0002, 0.5)


@sound("glass_hit_real", "impact", 3, volume=-6, level=-18)
def _(r, i):
    x = tuned(hit(f"glass_{(1, 3, 4)[i]}", 200, 0.8), r.uniform(1.0, 1.12))[:count(0.5)]
    return fade(x * np.exp(-times(len(x) / SR)[:len(x)] / 0.16), 0.0002, 0.2)


# ---- bodywork ---------------------------------------------------------------------------------------------

SHEETS = ["metal_sheet_01", "metal_sheet_02", "metal_sheet_03", "metal_sheet_05", "metal_sheet_06"]
PANELS = ["metal_hit_01", "metal_hit_03", "metal_hit_05", "misc_08", "misc_15", "metal_close_01"]
CRUNCHES = ["misc_05", "misc_07", "misc_08", "misc_09", "metal_falling_01"]
THUMPS = ["metal_slam_01", "misc_06", "misc_03", "wood_slam_01", "wood_slam_04"]


def wreck(r, i, seconds, heft, sheet, crumple, glass, size):
    """`size` below 1 makes the parts larger than those that were recorded, which were pans, trays and tools."""
    out = silence(seconds)
    knock = lambda names, k: hit("knock_" + names[k % len(names)])
    pitch = lambda: size * r.uniform(0.9, 1.1)
    # A shut car door is a car's body struck from outside; slowed down it is a heavier one.
    body = hit(f"car_{'b_' if i % 2 else ''}close_{i % 4 + 1}", 30)[:count(0.35)]
    add(out, tuned(fade(body, 0.0005, 0.15), 0.72 * r.uniform(0.94, 1.06)), 0, heft)
    add(out, lp(tuned(knock(THUMPS, i), 0.8 * pitch()), 900), 0.002, heft * 0.8)
    add(out, tuned(knock(SHEETS, i), pitch()), 0.001, sheet)
    add(out, tuned(knock(PANELS, i * 2 + 1), pitch()), r.uniform(0.004, 0.02), sheet * 0.7)
    if crumple:  # the body folds: many smaller blows, thinning out
        add(out, tuned(knock(CRUNCHES, i), 0.8 * pitch()), 0.02, 0.8)
        for at in np.sort(r.exponential(crumple * 0.4, int(4 + 18 * crumple))):
            names = SHEETS if r.random() < 0.5 else PANELS
            part = tuned(knock(names, int(r.integers(99))), pitch() * r.uniform(0.8, 1.5))
            add(out, fade(part, 0.0005, 0.1), 0.02 + at, 0.5 * r.uniform(0.4, 1) * math.exp(-at / crumple))
    if glass:
        add(out, pane(i + 1, r.uniform(0.92, 1.08)), 0.03, glass)
        add(out, tuned(hit(f"glass_{i % 4 + 1}", 300), r.uniform(0.9, 1.1)), r.uniform(0.1, 0.25), glass * 0.8)
    out *= 1 + 1.6 * np.exp(-times(seconds) / 0.03)  # the parts rarely strike together; the blow itself has to
    return drive(hp(out, 32) * 1.1, 1.3)


@sound("impact_light_real", "impact", 5, volume=-9, level=-18, reach=80)
def _(r, i):
    return fade(wreck(r, i, 0.6, 0.4, 0.6, 0, 0, 0.95), 0.0004, 0.25)


@sound("impact_medium_real", "impact", 5, volume=-4)
def _(r, i):
    return fade(wreck(r, i, 1.1, 0.8, 0.8, 0.2, 0.08, 0.8), 0.0004, 0.4)


@sound("impact_heavy_real", "impact", 4, level=-11, reach=220, unit=11.0)
def _(r, i):
    return fade(wreck(r, i, 2.0, 1.1, 0.8, 0.55, 0.28, 0.66), 0.0004, 0.8)


@sound("impact_wall_real", "impact", 4)
def _(r, i):
    out = wreck(r, i, 0.9, 1.1, 0.5, 0.1, 0, 0.75)
    add(out, tuned(hit(("knock_wood_falling_04", "knock_misc_07", "knock_wood_hit_08", "knock_misc_09")[i]), 0.7), 0.02, 0.35)  # grit coming down
    return fade(out, 0.0004, 0.3)


@sound("impact_prop_real", "impact", 5, volume=-7, level=-18, reach=70)
def _(r, i):
    out = silence(0.5)
    main = ("knock_misc_15", "knock_metal_hit_01", "knock_wood_hit_03", "knock_metal_slam_01", "knock_wood_hit_08")[i]
    add(out, tuned(hit(main), r.uniform(0.75, 0.95)), 0, 1)
    add(out, tuned(hit(f"car_close_{i % 4 + 1}", 60)[:count(0.2)], 1.3), 0, 0.35)
    add(out, tuned(hit("knock_" + PANELS[i]), r.uniform(1.0, 1.3)), r.uniform(0.06, 0.12), 0.25)
    return fade(out, 0.0005, 0.2)
