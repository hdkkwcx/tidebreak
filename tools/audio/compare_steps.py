#!/usr/bin/env python3
"""Plays footsteps as the game does, today's and proposed, with a spoken number before each clip.

    python compare_steps.py <output folder>      needs macOS `say` and ffmpeg
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

import build
import dsp
import effects_foot
from catalogue import CATEGORIES

# Paces in m/s from player.gd, and how often a foot lands: today by distance covered, then as the animations do.
WALK, JOG, SPRINT = 1.9, 4.3, 6.9
LANDINGS = {WALK: 2.79, JOG: 1.61, SPRINT: 2.39}
CLIPS = [  # surface, today's bank id, proposed recipe
    ("Road", "tarmac", "road"), ("Pavement", "stone", "paving"), ("Quay", "grass", "paving"), ("Sand", "sand", "sand"),
    ("Grass", "grass", "grass"), ("Wood", "wood", "wood"), ("Metal", "metal", "metal"), ("Water", "water", None),
]


def by_distance(pace):
    return pace / np.interp((pace - 1.5) / 5.4, [0, 1], [0.72, 1.45])


def bank(name):
    return [sf.read(build.OUT / "step" / f"step_{name}_{i + 1}.wav")[0] for i in range(8)]


def fresh(surface, wet, running):
    make = effects_foot.step(surface, wet, running)
    seed = [ord(c) for c in surface] + [int(wet), int(running)]
    return [build.set_level(np.asarray(make(np.random.default_rng(seed + [i]), i), float), "step", False, CATEGORIES["step"]["level"]) for i in range(8)]


def walk(steps, pace, rate, seconds, r):
    """Steps with the game's own volume and pitch for this pace; see AudioDirector.play_step."""
    effort = np.clip(pace / 6.9, 0.3, 1.0)
    out = dsp.silence(seconds + 0.6)
    last = -1
    for k in range(int(seconds * rate)):
        pick = r.choice([i for i in range(len(steps)) if i != last])
        last = pick
        pitch = np.interp(effort, [0, 1], [0.94, 1.08]) * (1 + r.uniform(-0.05, 0.05))
        x = signal.resample(steps[pick], int(len(steps[pick]) / pitch))
        dsp.add(out, x, k / rate, dsp.db(np.interp(effort, [0, 1], [-12, 5])))
    return out


def passage(walking, running, rate, r):
    gap = dsp.silence(0.35)
    return np.concatenate([walk(walking, WALK, rate(WALK), 2.6, r), gap, walk(running, JOG, rate(JOG), 3.0, r), walk(running, SPRINT, rate(SPRINT), 2.0, r)])


def speak(text):
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder) / "say.wav"
        subprocess.run(["say", "-o", file, "--data-format=LEI16@44100", text], check=True)
        x, _ = sf.read(file)
    return x * dsp.db(-23 - dsp.loudness(x))


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    everything, notes, number = [], [], 0
    for title, today, recipe in CLIPS:
        versions = [("today", passage(bank(today), bank(today), by_distance, np.random.default_rng(number)))]
        landing = LANDINGS.__getitem__
        if recipe is None:
            versions.append(("new timing", passage(bank(today), bank(today), landing, np.random.default_rng(number + 50))))
        else:
            keeps = recipe not in effects_foot.HARD
            dry = [bank(today)] * 2 if keeps else [fresh(recipe, False, run) for run in (False, True)]
            versions.append(("same sound, new timing" if keeps else "new, dry", passage(*dry, landing, np.random.default_rng(number + 50))))
            versions.append(("new, wet", passage(fresh(recipe, True, False), fresh(recipe, True, True), landing, np.random.default_rng(number + 90))))
        parts = []
        for name, x in versions:
            number += 1
            parts += [speak(f"{number}. {title}, {name}."), dsp.silence(0.3), x * dsp.db(6), dsp.silence(0.7)]
            notes.append(f"{number:2}  {title}: {name}")
        joined = np.concatenate(parts)
        everything.append(joined)
        save(out / f"{len(everything)}-{title.lower()}.m4a", joined)
    save(out / "all-footsteps.m4a", np.concatenate(everything))
    (out / "list.txt").write_text("\n".join(notes) + "\n")
    print("\n".join(notes))


def save(path, x):
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder) / "x.wav"
        sf.write(file, dsp.limit(x, -1.5), dsp.SR)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", file, "-c:a", "aac", "-b:a", "192k", path], check=True)


if __name__ == "__main__":
    main()
