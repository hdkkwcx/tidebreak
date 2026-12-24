#!/usr/bin/env python3
"""Cuts the shots the game uses out of The Free Firearm Sound Library (CC0) into tools/audio/recordings/.

    python -I cut_guns.py "<unpacked library folder>"

Needed only to choose other takes: the cut files are kept in the repository, because the library has to be downloaded by hand.
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

RATE = 44100
OUT = Path(__file__).resolve().parent / "recordings"
# Close microphones give the report itself; those further out give the same gun ringing across the range.
TAKES = {
    "pistol_near": ["Walther PPQ/X_39P", "1911/A_42P"], "pistol_mid": ["Walther PPQ/X_31P"],
    "smg_near": ["Carl Gustav M45/G_31P"], "smg_mid": ["Carl Gustav M45/G_20P"],
    "rifle_near": ["SKS/U_14P"], "rifle_mid": ["SKS/U_19P"],
    "shotgun_near": ["Mossberg/N_30P", "Nova/O_21P"], "shotgun_mid": ["Mossberg/N_26P"],
}
LENGTH = {"near": 0.7, "mid": 2.4}
MOST = 4


def shots(path, seconds):
    """Every shot in a file, from just before its first edge."""
    x, rate = sf.read(path, always_2d=True)
    level = np.abs(x).max(axis=1)
    step = rate // 200
    peaks = np.array([level[i:i + step].max() for i in range(0, len(level), step)])
    last = -10 ** 9
    for i in np.flatnonzero(peaks > 0.3 * peaks.max()):
        if i - last > 200:  # a second apart, or it is an echo
            start = i * step + np.argmax(level[i * step:(i + 1) * step] > 0.1 * peaks.max()) - int(0.002 * rate)
            part = x[max(start, 0):start + int(seconds * rate)]
            if len(part) >= 0.9 * seconds * rate:
                yield signal.resample_poly(part, 147, 320, axis=0) if rate == 96000 else part
        last = i


def main():
    library = Path(sys.argv[1])
    OUT.mkdir(exist_ok=True)
    for name, files in TAKES.items():
        found = [list(shots(library / (file + ".wav"), LENGTH[name.split("_")[1]])) for file in files]
        chosen = [takes[i] for i in range(MOST) for takes in found if i < len(takes)][:MOST]
        for i, x in enumerate(chosen):
            n = int(0.05 * RATE)
            x[-n:] *= np.linspace(1, 0, n)[:, None]
            sf.write(OUT / f"{name}_{i + 1}.flac", x / np.abs(x).max() * 0.98, RATE, subtype="PCM_16")
        print(name, len(chosen))


if __name__ == "__main__":
    main()
