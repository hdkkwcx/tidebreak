"""Gunshots made from recordings (CC0, see docs/CREDITS.md). cut_guns.py cut the takes in recordings/.

A close take gives the crack, one from further out gives the gun its body in the open air, and the streets come from street_ir.
"""
from functools import lru_cache
from pathlib import Path

import soundfile as sf

from catalogue import sound
from dsp import *

HERE = Path(__file__).resolve().parent / "recordings"


@lru_cache(None)
def takes(name):
    """Mono takes. The two microphones hear different things, so each is a take of its own: summed, they would cancel."""
    out = []
    for path in sorted(HERE.glob(name + "_*.flac")):
        x, rate = sf.read(path, always_2d=True)
        assert rate == SR, path
        out += [x[:, c] / np.abs(x[:, c]).max() for c in range(x.shape[1])]
    return out


GUNS = {
    #           dB below 120 Hz, above 3 kHz   push  tail   seconds  street  pitch
    "pistol":  (3.0, 2.0, 5.0, 0.13, 1.1, 0.10, 1.00),
    "smg":     (4.0, 1.0, 4.5, 0.10, 0.9, 0.09, 0.97),
    "rifle":   (4.0, 4.0, 6.0, 0.17, 1.8, 0.13, 1.00),
    "shotgun": (6.0, 1.5, 6.5, 0.19, 1.8, 0.13, 0.94),
}


def _vary(r, x, about):
    """The same take, a little higher or lower, so that a burst never repeats itself."""
    n = round(len(x) / (about * r.uniform(0.975, 1.025)))
    return signal.resample(x, n)


def _quieten(x, after):
    """Takes out what stands out of a tail: cases landing, a bolt being worked."""
    fast, slow = follow(np.abs(x), 0.0005, 0.01), follow(np.abs(x), 0.12, 0.12)
    gain = np.minimum(1.0, 1.2 * slow / (fast + 1e-9))
    gain[:count(after)] = 1.0
    return x * gain


def _tail(r, name, i, about):
    mid = takes(name + "_mid")
    return fade(_quieten(_vary(r, mid[(i * 3 + 1) % len(mid)], about), 0.3)[:count(1.9)], 0.0001, 0.6)


def _near(name):
    low_db, high_db, push, tail, seconds, street, about = GUNS[name]

    def make(r, i):
        near = takes(name + "_near")
        # A real shot is one tall edge. Saturated, that edge turns into the body one hears, and still comes first.
        close = _vary(r, near[i % len(near)], about)
        at = np.arange(len(close)) / SR
        close = np.tanh(close * push * np.exp(-np.maximum(at - 0.05, 0) / 0.035))  # leaves out the echo off the end of the range
        out = silence(seconds)
        add(out, close[:len(out)])
        far = _tail(r, name, i, about)
        add(out, np.tanh(far * 4.0)[:len(out)], 0.004, tail)
        out = shelf(shelf(hp(out, 28), 120, low_db, high=False), 3000, high_db)
        wet = signal.oaconvolve(hp(close[:count(0.12)], 260, 1), street_ir(r, seconds * 0.8, 9, 0.028, 0.4, 4800))[:len(out)]
        out[:len(wet)] += wet * street
        return fade(np.tanh(out * 1.8), 0.0001, seconds * 0.5)
    return make


def _far(name):
    low_db, high_db, push, tail, seconds, street, about = GUNS[name]

    def make(r, i):
        shot = np.tanh(_tail(r, name, i, about * 0.96) * 3.0)
        # Hundreds of metres of air and roofs take the edge off a shot and spread it out.
        smear = np.r_[1.0, r.standard_normal(count(0.03)) * np.exp(-np.arange(count(0.03)) / 300) * 0.16]
        shot = signal.oaconvolve(hp(lp(shot, 1700 if name == "rifle" else 1200, 1), 70, 1), smear)
        shot = shelf(shot, 200, low_db, high=False)
        out = silence(seconds + 1.4)
        add(out, shot[:len(out)])
        wet = signal.oaconvolve(shot[:count(0.3)], street_ir(r, seconds + 1.0, 8, 0.12, 1.15, 1300))[:len(out)]
        out[:len(wet)] += wet * 0.45
        return fade(lp(out, 3400, 1), 0.001, 0.9)
    return make


for _name in ("smg", "rifle", "shotgun"):  # chosen by ear; see effects_gun.py for the others
    # Godot packs short sounds, and steep edges overshoot when unpacked: hence the lower ceiling.
    if _name != "shotgun":
        sound(_name + "_real", "gun", 6, ceiling=-3.0, far=_name + "_real_far", far_from=85)(_near(_name))
    sound(_name + "_real_far", "gun_far", 3)(_far(_name))
