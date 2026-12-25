#!/usr/bin/env python3
"""Cuts the passages used for cars, doors, glass and crashes out of the downloaded recordings into tools/audio/recordings/.

    python -I cut_cars.py sources "<unpacked performance-cars pack>" "<unpacked 100-CC0-wood-metal-SFX>"

Needed only to choose other takes: the cut files are kept in the repository, because the sources have to be downloaded by hand.
"""
import sys
from math import gcd
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

RATE = 44100
OUT = Path(__file__).resolve().parent / "recordings"
# take: (part of the file name, from, to) in seconds. Engine takes start and end while the engine runs; the loops are made later.
BIG_SOUND_BANK = {
    "engine_four_revs": ("0675", 4.6, 45.8), "engine_four_start": ("0675", 0.05, 2.4), "engine_four_stop": ("0675", 45.9, 47.2),
    "engine_quiet_idle": ("0966", 14.0, 24.0), "engine_quiet_start": ("0966", 2.5, 6.0), "engine_quiet_stop": ("0966", 47.5, 49.3),
    "engine_diesel_idle": ("0967", 10.0, 22.0), "engine_diesel_start": ("0967", 0.12, 3.2),
    "engine_truck_idle": ("1145", 14.0, 26.0), "engine_truck_start": ("1145", 0.05, 3.2),
    "car_open_1": ("0971", 1.93, 3.1), "car_open_2": ("0971", 5.99, 7.1), "car_open_3": ("0971", 10.25, 11.35),
    "car_close_1": ("0971", 0.22, 1.1), "car_close_2": ("0971", 4.35, 5.2), "car_close_3": ("0971", 8.38, 9.25), "car_close_4": ("0971", 12.62, 13.5),
    "car_b_open_1": ("1276", 0.24, 1.6), "car_b_open_2": ("1276", 4.5, 5.75), "car_b_open_3": ("1276", 12.0, 13.1),
    "car_b_close_1": ("1276", 2.9, 3.85), "car_b_close_2": ("1276", 6.8, 7.75), "car_b_close_3": ("1276", 10.5, 11.5), "car_b_close_4": ("1276", 14.2, 14.92),
    "pane_1": ("0148", 0.0, 1.81),
    "glass_1": ("0771", 0.15, 0.75), "glass_2": ("0771", 1.93, 2.6), "glass_3": ("0771", 3.84, 4.45), "glass_4": ("0771", 6.2, 6.75),
}
SPORTS = {
    "engine_sport_idle": ("019", 11.2, 14.6), "engine_sport_fall": ("018", 1.0, 6.6), "engine_sport_pull": ("011", 0.0, 4.9),
    "engine_sport_climb": ("010", 0.3, 4.35), "engine_sport_high": ("031", 1.12, 2.56),
}
KNOCKS = ["metal_close_01", "metal_falling_01", "metal_hit_01", "metal_hit_03", "metal_hit_05", "metal_sheet_01", "metal_sheet_02",
          "metal_sheet_03", "metal_sheet_05", "metal_sheet_06", "metal_slam_01", "misc_03", "misc_05", "misc_06", "misc_07", "misc_08",
          "misc_09", "misc_15", "wood_slam_01", "wood_slam_04", "wood_hit_03", "wood_hit_08", "wood_falling_04"]


def save(name, path, start=0.0, end=None):
    x, rate = sf.read(path, always_2d=True)
    x = x[int(start * rate):None if end is None else int(end * rate)]
    x = x[:, np.argmax(np.std(x, axis=0))]  # one microphone: two summed would cancel here and there
    step = gcd(rate, RATE)
    x = signal.resample_poly(x, RATE // step, rate // step)
    n = int(0.003 * RATE)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    sf.write(OUT / f"{name}.flac", x / np.abs(x).max() * 0.98, RATE, subtype="PCM_16")


def find(folder, pattern):
    found = [p for p in sorted(Path(folder).rglob(pattern)) if not p.name.startswith("._")]
    assert len(found) == 1, (pattern, found)
    return found[0]


def main():
    bank, sports, knocks = sys.argv[1:4]
    OUT.mkdir(exist_ok=True)
    for name, (id, start, end) in BIG_SOUND_BANK.items():
        save(name, find(bank, f"*(ID {id})*.wav"), start, end)
    for name, (id, start, end) in SPORTS.items():
        save(name, find(sports, f"{id}-performance-cars-mutedio.wav"), start, end)
    for name in KNOCKS:
        save("knock_" + name, find(knocks, name + ".ogg"))
    made = [p for p in OUT.glob("*.flac") if p.stem.startswith(("engine_", "car_", "pane_", "glass_", "knock_"))]
    print(len(made), "takes,", round(sum(p.stat().st_size for p in made) / 1e6, 1), "MB")


if __name__ == "__main__":
    main()
