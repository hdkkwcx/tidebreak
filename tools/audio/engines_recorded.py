"""Engines made from recordings (CC0, see docs/CREDITS.md): the same banks of loops as engines.py, prepared but not used by the game.

Where a recording turned at the wanted speed, whole cycles of it are spliced into a loop. Above that its single firings are fired
again, faster: their tone is that of the recording, the time between them is ours, and the synthesised engine says how the tone
changes with speed and load. Cars recorded at the exhaust get the works of another recording, taken under the bonnet, on top.

build.py does not import this module, so nothing here reaches assets/audio or bank.json; listen.py renders it to captures/listen.
To adopt a character chosen by ear: drop the others from SPECS, import this module in build.py, and let it take over an entry
there before write_bank: engines.CHARACTERS["four"] = engines_recorded.CHARACTERS["four_real"]. Every car with that engine then plays
it, without a change to the game's code. The start keeps its old id: change the one id in EngineSound._mix to the recorded start.
"truck_real" would be a second diesel: give it an entry of its own, name it in GameAudio.ENGINES, and let EngineSound._shift_sounds know it.
"""
from functools import lru_cache

import engines
import soundfile as sf
from catalogue import sound
from dsp import *
from engine_takes import FINE, HERE, evened, grid, mean_cycle, restrike, spans, splice, steadied, strikes, take, turn_to

LOOP = 2.1
LEVEL = -18.0
COASTING, PULLING = 0.12, 1.0  # as in engines.py

# take: file, firings per cycle, lowest and highest firing note and, where other cars are in it, a rough curve of that note.
FOUR = ("engine_four_revs", 4, 33, 100)
WORKS = ("engine_quiet_idle", 4, 26, 33)
DIESEL = ("engine_diesel_idle", 4, 30, 36)
TRUCK = ("engine_truck_idle", 4, 26, 31)
IDLE = ("engine_sport_idle", 6, 45, 95)
FALL = ("engine_sport_fall", 6, 50, 115)
PULL = ("engine_sport_pull", 6, 55, 160, ((0, 70), (.5, 87), (1, 108), (1.55, 137), (1.65, 137), (2.1, 128), (2.75, 112), (3.3, 95), (4, 82), (4.9, 62)))
CLIMB = ("engine_sport_climb", 6, 52, 200, ((0, 62), (.5, 78), (1, 98), (1.5, 112), (2, 130), (2.4, 152), (2.8, 178), (3.1, 180), (4, 157)))
HIGH = ("engine_sport_high", 6, 170, 330)


def recorded(*use, **more):
    """Spliced from stretches (take, how the revs move, factor by which they may differ from the wanted speed).

    throttle: given where the take was not driven the way the loop should sound, and its tone has to be moved.
    """
    return dict(use=use, **more)


def fired(source, at, throttle, near=1.14, state="any", steady=0.0, under=None):
    """Made from the single firings of a take while it turned at `at` with this much throttle.

    under: level of the synthesised engine beneath it, in dB, where the recording has too few clear notes to carry the sound.
    """
    return dict(use=[(source, state, near)], fire=at, throttle=throttle, steady=steady, under=under)


# like: the synthesised engine whose change of tone is borrowed. toward: how far the tone itself moves to that engine's, 0 to 1.
# lowest: multiples of the firing note below this are not this engine but rumble, wind or another car.
SPECS = {
    "four_real": dict(
        name="Small four, open silencer", rpms=[1000, 1500, 2150, 3300, 4700, 6300], base=2400, idle=950, redline=6800, cylinders=4,
        like="four", toward=.35, lowest=.2, works=(WORKS, 880, -13.0),
        load=[recorded((FOUR, "level", 1.12)), recorded((FOUR, "up", 1.2)), recorded((FOUR, "any", 1.12)), *[fired(FOUR, 2150, .8, steady=.6, under=-2)] * 3],
        coast=[recorded((FOUR, "level", 1.12)), recorded((FOUR, "down", 1.14)), recorded((FOUR, "down", 1.2)), *[fired(FOUR, 1900, .12, 1.25, "down", .75, -4)] * 3]),
    "diesel_real": dict(
        name="Diesel", rpms=[950, 1300, 1800, 2450, 3200, 4100], base=1600, idle=850, redline=4400, cylinders=4,
        like="diesel", toward=.25, lowest=.2, works=None,
        load=[fired(DIESEL, 992, .4, steady=.35)] * 6, coast=[recorded((DIESEL, "any", 1.1)), *[fired(DIESEL, 992, .4, steady=.35)] * 5]),
    "truck_real": dict(
        name="Truck", rpms=[800, 1100, 1550, 2150, 2900, 3800], base=1600, idle=720, redline=4200, cylinders=4,
        like="diesel", toward=.25, lowest=.2, works=None,
        load=[fired(TRUCK, 852, .4, steady=.35)] * 6, coast=[recorded((TRUCK, "any", 1.1)), *[fired(TRUCK, 852, .4, steady=.35)] * 5]),
    # These recordings show every third multiple of half a turn, as a six with two banks does, so they are counted as sixes.
    "sport_real": dict(
        name="Sports", rpms=[1180, 1750, 2600, 3900, 5600, 7600], base=3000, idle=1100, redline=8000, cylinders=6,
        like="six", toward=.25, lowest=.42, works=None,
        load=[recorded((IDLE, "any", 1.1)), recorded((PULL, "up", 1.3), (CLIMB, "up", 1.3)), recorded((PULL, "up", 1.22), (CLIMB, "up", 1.22)),
              recorded((HIGH, "any", 1.15), (CLIMB, "any", 1.12)), recorded((HIGH, "any", 1.13)), fired(HIGH, 6000, .9, 1.06, steady=.5)],
        coast=[recorded((IDLE, "any", 1.1)), recorded((FALL, "any", 1.12), (PULL, "down", 1.12)), recorded((PULL, "down", 1.22)),
               recorded((CLIMB, "down", 1.25)), recorded((HIGH, "any", 1.13), throttle=.9), fired(HIGH, 6000, .9, 1.06, steady=.5)]),
}
CHARACTERS = {id: dict(name=s["name"], idle=s["idle"], redline=s["redline"], base=s["base"], rpms=s["rpms"],
                       layers=[dict(load=f"engine_{id}_load_{k}", coast=f"engine_{id}_coast_{k}") for k in range(len(s["rpms"]))])
              for id, s in SPECS.items()}


# ---- tone -------------------------------------------------------------------------------------------------

BANDS = np.geomspace(20, 20000, 121)


def tone(x, seconds, note):
    """Level of a loop that lasts `seconds`, in dB over BANDS. Every band is wide enough to hold one multiple of the firing note."""
    power = np.r_[0, np.cumsum(np.abs(np.fft.rfft(x)) ** 2)]
    wide = np.maximum(note * 1.05, BANDS * 0.26) / 2
    at = lambda f: np.interp(np.clip(f, 0, None) * seconds, np.arange(len(power)), power)
    return 10 * np.log10((at(BANDS + wide) - at(BANDS - wide)) / (np.minimum(BANDS + wide, 2 * wide) * power[-1]) + 1e-12)


@lru_cache(None)
def synthetic(like, rpm, throttle):
    """Tone of the synthesised engine at any speed."""
    spec = engines.SPECS[like]
    whole = round(LOOP * rpm / 120)
    n = round(whole * 120 / rpm * SR)
    x = engines.combustion(np.random.default_rng(1), spec, np.arange(n) * whole / n, throttle, True)
    return tone(x, n / SR, rpm / 120 * len(spec["offsets"]))


def _shape(x, spec, rpm, plan, throttle, seconds):
    """Brings a loop to the tone it should have at this speed and load, and takes out what is not the engine."""
    note = rpm / 120 * spec["cylinders"]
    own = tone(x, seconds, note)
    change = np.zeros(len(BANDS))
    if "throttle" in plan:
        change = synthetic(spec["like"], rpm, throttle) - synthetic(spec["like"], plan.get("fire", rpm), plan["throttle"])
    change += spec["toward"] * (synthetic(spec["like"], rpm, throttle) - own - change)
    change = np.convolve(np.pad(np.clip(change, -24, 15), 4, "edge"), np.hanning(9) / np.hanning(9).sum(), "valid")
    stored_note = note * seconds / len(x) * SR  # ring_filter reads the loop as if it were heard at its stored speed
    lowest = 0.8 if "fire" in plan and plan["fire"] < rpm * 0.8 else spec["lowest"]
    return ring_filter(x, lambda f: db(np.interp(np.log(f / stored_note * note), np.log(BANDS), change))
                       / np.sqrt(1 + (lowest * stored_note / f) ** 8) / np.sqrt(1 + (26 / (f / stored_note * note)) ** 4))


# ---- loops ------------------------------------------------------------------------------------------------

def _raw(r, spec, rpm, plan, whole):
    per_cycle = round(120 / spec["base"] * SR)
    if "fire" in plan:
        found = [f for key, state, near in plan["use"] for f in strikes(take(*key), spans(take(*key), plan["fire"], near, state, 1))]
        if plan["steady"]:
            found = steadied(found, plan["steady"])
        return restrike(r, found, spec["cylinders"], rpm, whole, per_cycle)
    fine = per_cycle * FINE
    pieces = [grid(take(*key), a, b, fine) for key, state, near in plan["use"] for a, b in spans(take(*key), rpm, near, state, 1.5)]
    long = [p for p in pieces if len(p) > (whole + 1) * fine]
    x = signal.resample(splice(r, long or pieces, whole, fine, whole if long else 8), whole * per_cycle)
    return x if long else evened(x, per_cycle, [f * spec["base"] / rpm for f in (350, 1200, 3500)])


@lru_cache(None)
def bank(id):
    """All loops of a character, one after the other, so that each can be turned to stand in step with the one before."""
    spec, out, model = SPECS[id], {}, None
    per_cycle = round(120 / spec["base"] * SR)
    for k, rpm in enumerate(spec["rpms"]):
        whole = max(1, round(LOOP * rpm / 120))
        seconds = whole * 120 / rpm
        for kind, throttle in (("load", PULLING), ("coast", COASTING)):
            r = np.random.default_rng([k, kind == "load"])
            x = _shape(_raw(r, spec, rpm, spec[kind][k], whole), spec, rpm, spec[kind][k], throttle, seconds)
            x /= np.std(x)
            if spec[kind][k].get("under") is not None:
                like = engines.SPECS[spec["like"]]
                n = round(seconds * SR)
                y = signal.resample(engines.combustion(r, like, np.arange(n) * whole / n, throttle, True), len(x))
                x += turn_to(y / np.std(y), mean_cycle(x, per_cycle), per_cycle) * db(spec[kind][k]["under"])
                x /= np.std(x)
            if spec["works"]:
                source, at, level = spec["works"]
                plan = fired(source, at, COASTING, 1.1) if rpm > at * 1.2 else recorded((source, "any", 1.15))
                y = _raw(r, spec, rpm, plan, whole)
                y = ring_filter(y, lambda f: 1 / np.sqrt(1 + (450 / (f * rpm / spec["base"])) ** 4) / np.sqrt(1 + (f * rpm / spec["base"] / 5200) ** 2))
                x += y / np.std(y) * db(level + 4 * (throttle - 1) + 3 * rpm / spec["redline"])
            if model is not None:
                x = turn_to(x, model, per_cycle)
            if kind == "load":
                model = mean_cycle(x, per_cycle)
            out[kind, k] = x
    return out


def loop(id, k, kind):
    def make(r, i):
        spec, rpm = SPECS[id], SPECS[id]["rpms"][k]
        x = bank(id)[kind, k]
        stored = len(x)
        x = signal.resample(x, round(stored * spec["base"] / rpm))
        n = len(x)
        for _ in range(3):
            x = limit(np.r_[x, x, x] * db(LEVEL - loudness(x)), -2.0)[n:2 * n]
        return signal.resample(x, stored)
    return make


for _id, _spec in SPECS.items():
    for _k, _rpm in enumerate(_spec["rpms"]):
        for _kind in ("load", "coast"):
            sound(f"engine_{_id}_{_kind}_{_k}", "engine", loop=True, stretch=_rpm / _spec["base"])(loop(_id, _k, _kind))


# ---- starting and stopping ----------------------------------------------------------------------------------

def _moment(name, seconds, release, low=35):
    """A start or a stop as it was recorded, from its first edge on."""
    x, rate = sf.read(HERE / (name + ".flac"))
    assert rate == SR, name
    x = hp(x, low)
    first = int(np.argmax(np.abs(x) > 0.05 * np.abs(x).max()))
    return fade(x[max(first - count(0.01), 0):][:count(seconds)], 0.005, release)


# The game lets the loops in 0.75 s after the start begins; by then these engines run or are about to. The sports recordings have no start.
for _id, _take in (("four_real", "engine_four_start"), ("quiet_real", "engine_quiet_start"), ("diesel_real", "engine_diesel_start"), ("truck_real", "engine_truck_start")):
    sound(f"engine_{_id}_start", "foley", level=-18, unit=6.0, reach=70, pitch=0.01)(lambda r, i, take=_take: _moment(take, 1.9, 0.7))


@sound("engine_stop_real", "foley", 2, level=-22, reach=50)
def _(r, i):
    return _moment(("engine_four_stop", "engine_quiet_stop")[i], (1.0, 1.3)[i], (0.35, 0.6)[i])
