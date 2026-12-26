#!/usr/bin/env python3
"""Measures rendered files and draws them, because levels and spectra show faults that code review does not.

    python check.py [prefix ...]                 table of length, level, peak, crest, brightness, offset, loop join
    python check.py --sheet out.png prefix ...   waveform over spectrogram for each matching file (needs matplotlib)
"""
import json
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

import catalogue
import dsp
import engines  # noqa: F401
import engines_recorded  # noqa: F401

GUARD = 8  # as in build.py
AUDIO = Path(__file__).resolve().parents[2] / "assets" / "audio"


def join_step(x):
    """Size of the jump across the loop join, relative to the 99.9th percentile step inside the file."""
    m = x if x.ndim == 1 else x.mean(axis=1)
    return abs(m[0] - m[-1]) / (np.percentile(np.abs(np.diff(m)), 99.9) + 1e-9)


def measure(path, entry):
    x, rate = sf.read(path)
    assert rate == dsp.SR
    if entry["loop"] and path.suffix == ".wav":
        x = x[GUARD:-GUARD]
    stretch = catalogue.SOUNDS[entry["id"]].options.get("stretch") if entry.get("id") in catalogue.SOUNDS else None
    if stretch:  # engine loops are stored slowed or quickened; measure them as they are heard
        x = signal.resample(x, round(len(x) / stretch))
    mono = x if x.ndim == 1 else x.mean(axis=1)
    spectrum = np.abs(np.fft.rfft(mono)) ** 2
    freqs = np.fft.rfftfreq(len(mono), 1 / rate)
    steady = entry["loop"] or entry["category"] == "music"
    side = 0 if x.ndim == 1 else np.std(x[:, 0] - x[:, 1]) / (np.std(x[:, 0] + x[:, 1]) + 1e-9)
    return dict(seconds=len(x) / rate, level=dsp.loudness(x) if steady else dsp.burst_level(x), peak=dsp.true_peak(x),
                crest=20 * np.log10(np.max(np.abs(x)) / (np.sqrt(np.mean(x ** 2)) + 1e-9)),
                centre=np.exp((np.log(freqs[1:]) * spectrum[1:]).sum() / spectrum[1:].sum()),
                offset=abs(mono.mean()), side=side, join=join_step(x) if entry["loop"] else 0.0)


def sheet(out, paths, columns=4):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    rows = -(-len(paths) // columns)
    figure, axes = plt.subplots(rows * 2, columns, figsize=(columns * 4.6, rows * 3.3), squeeze=False,
                                gridspec_kw=dict(height_ratios=[1, 2.4] * rows))
    for a in axes.flat:
        a.axis("off")
    for k, path in enumerate(paths):
        x, _ = sf.read(path)
        mono = x if x.ndim == 1 else x.mean(axis=1)
        wave, spec = axes[k // columns * 2, k % columns], axes[k // columns * 2 + 1, k % columns]
        wave.axis("on"), spec.axis("on")
        step = max(1, len(mono) // 4000)
        folded = mono[:len(mono) // step * step].reshape(-1, step)
        t = np.arange(len(folded)) * step / dsp.SR
        wave.fill_between(t, folded.min(axis=1), folded.max(axis=1) + 1e-4, lw=.3)
        wave.set_xlim(0, t[-1]), wave.set_ylim(-1, 1), wave.set_xticks([])
        wave.set_title(path.stem, fontsize=9)
        size = 1024 if len(mono) < dsp.SR * 8 else 4096
        spec.specgram(mono + 1e-9 * np.random.randn(len(mono)), NFFT=size, Fs=dsp.SR, noverlap=size // 2, vmin=-130, vmax=-35, cmap="magma")
        spec.set_yscale("log"), spec.set_ylim(40, 18000), spec.tick_params(labelsize=6)
    plt.tight_layout(pad=.4)
    plt.savefig(out, dpi=70)


def main():
    args = sys.argv[1:]
    out = None
    if args[:1] == ["--sheet"]:
        out, args = args[1], args[2:]
    sounds = json.loads((AUDIO / "bank.json").read_text())["sounds"]
    found = [(AUDIO / f, {**e, "id": id}) for id, e in sounds.items() for f in e["files"] if not args or any(id.startswith(a) for a in args)]
    if out:
        return sheet(out, [p for p, _ in found])
    print(f"{'file':34} {'sec':>6} {'level':>6} {'peak':>6} {'crest':>6} {'centre':>6} {'dc':>7} {'side':>5} {'join':>5}")
    for path, entry in found:
        m = measure(path, entry)
        print(f"{path.stem:34} {m['seconds']:6.2f} {m['level']:6.1f} {m['peak']:6.1f} {m['crest']:6.1f} {m['centre']:6.0f}"
              f" {m['offset']:7.4f} {m['side']:5.2f} {m['join']:5.2f}")


if __name__ == "__main__":
    main()
