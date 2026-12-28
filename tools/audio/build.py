#!/usr/bin/env python3
"""Renders Tidebreak's audio. Needs numpy, scipy, numba and soundfile.

    python build.py                  every sound, then every piece of music
    python build.py step_ horn       only ids that start with one of these
"""
import json
import multiprocessing
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import soundfile as sf

import dsp
from catalogue import CATEGORIES, SOUNDS

import ambience, effects_air, effects_car, effects_foot, effects_gun, effects_object, effects_places, effects_recorded, effects_tram, effects_work, engines, engines_recorded, interface  # noqa: F401,E401  (register sounds)
import music

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"
QUALITY = 0.42
GUARD = 8  # frames copied from the far side of a WAV loop to each end, because Godot interpolates across the loop points


def write(path, x, quality=QUALITY):
    path.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if x.ndim == 1 else x.shape[1]
    if path.suffix == ".wav":
        dither = np.random.default_rng(1).triangular(-1, 0, 1, x.shape) / 32768
        dither[np.abs(x) < 1e-9] = 0
        sf.write(path, np.clip(x + dither, -1, 1), dsp.SR, subtype="PCM_16")
        return
    with sf.SoundFile(path, "w", dsp.SR, channels, format="OGG", subtype="VORBIS", compression_level=1 - quality) as f:
        for start in range(0, len(x), 8192):
            f.write(x[start:start + 8192])


def set_level(x, category, loop, target, ceiling=-1.5):
    """Same loudness within a category; peaks that stick out are limited rather than clipped."""
    measure = dsp.loudness if loop or category == "music" else dsp.burst_level
    for _ in range(4):
        x = x * dsp.db(target - measure(x))
        if loop:  # the limiter must see the join as continuous
            n = min(len(x), dsp.SR)
            x = dsp.limit(np.concatenate([x[-n:], x, x[:n]]), ceiling)[n:-n]
        else:
            x = dsp.limit(x, ceiling)
    return x


def files_of(sound):
    end = ".ogg" if sound.ogg else ".wav"
    if sound.variations == 1:
        return [f"{sound.category}/{sound.id}{end}"]
    return [f"{sound.category}/{sound.id}_{i + 1}{end}" for i in range(sound.variations)]


def render(job):
    id, index = job
    sound = SOUNDS[id]
    x = sound.render(index)
    assert np.all(np.isfinite(x)), id
    target = sound.options.get("level", CATEGORIES[sound.category]["level"])
    if "stretch" not in sound.options:  # engine loops are levelled at their real speed before they are stretched
        x = set_level(x, sound.category, sound.loop, target, sound.options.get("ceiling", -1.5))
    # Coding noise does not match across a loop's join; the finer setting keeps that step far below the sound.
    write(OUT / files_of(sound)[index], wrap_guard(x) if sound.loop and not sound.ogg else x, 0.6 if sound.loop else QUALITY)
    return f"{files_of(sound)[index]:44} {len(x) / dsp.SR:6.2f} s"


def wrap_guard(x):
    return np.concatenate([x[-GUARD:], x, x[:GUARD]])


def write_import(path, loop):
    """Godot takes loop settings from the .import file; keep whatever else it already holds, such as the uid."""
    file = path.with_name(path.name + ".import")
    wav = path.suffix == ".wav"
    if wav:
        end = sf.info(path).frames - GUARD if loop else -1  # the end is exclusive; Godot's own guess drops the last frame
        wanted = {"edit/loop_mode": 2 if loop else 1, "edit/loop_begin": GUARD if loop else 0, "edit/loop_end": end, "compress/mode": 0 if loop else 2}
    else:
        wanted = {"loop": str(loop).lower()}
    text = file.read_text() if file.exists() else f'[remap]\n\nimporter="{"wav" if wav else "oggvorbisstr"}"\n\n[params]\n\n'
    lines = [line for line in text.splitlines() if line.split("=")[0] not in wanted]
    new = "\n".join(lines + [f"{key}={value}" for key, value in wanted.items()]) + "\n"
    if sorted(new.split()) != sorted(text.split()):
        file.write_text(new)


def write_bank():
    bank = {}
    for id, sound in sorted(SOUNDS.items()):
        entry = {**CATEGORIES[sound.category], **sound.options}
        entry.update(category=sound.category, loop=sound.loop, files=files_of(sound))
        bank[id] = entry
    document = {"sounds": bank, "engines": {**engines.CHARACTERS, **engines_recorded.CHARACTERS}, **music.describe()}
    for entry in bank.values():
        entry.pop("stretch", None)
        entry.pop("ceiling", None)
        for file in entry["files"]:
            write_import(OUT / file, entry["loop"])
    for file, loop in music.files():
        write_import(OUT / file, loop)
    (OUT / "bank.json").write_text(json.dumps(document, indent="\t") + "\n")


def main():
    wanted = sys.argv[1:]
    match = lambda id: not wanted or any(id.startswith(w) for w in wanted)
    jobs = [(id, i) for id, s in SOUNDS.items() if match(id) for i in range(s.variations)]
    workers = int(os.environ.get("JOBS", "4"))
    with ProcessPoolExecutor(workers) as pool:
        for line in pool.map(render, jobs):
            print(line, flush=True)
        for line in pool.map(music.render, [p for p in music.PIECES if match(p) and not music.is_recorded(p)]):
            print(line, flush=True)
    recorded = [p for p in music.PIECES if match(p) and music.is_recorded(p)]
    if recorded:  # needs tools/fetch_orchestra.py; the players are chosen as a fresh process loads them
        os.environ["PLAYERS"] = "recorded"
        with ProcessPoolExecutor(workers, multiprocessing.get_context("spawn")) as pool:
            for line in pool.map(music.render, recorded):
                print(line, flush=True)
    write_bank()


if __name__ == "__main__":
    main()
