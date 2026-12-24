#!/usr/bin/env python3
"""Fetches the recorded instruments the radio stations use: VSCO 2 Community Edition, CC0 1.0.

About 450 MB, into tools/audio/orchestra, which Git ignores. Only needed to render the music again.
"""
import subprocess
from pathlib import Path

SOURCE = "https://github.com/sgossner/VSCO-2-CE.git"
COMMIT = "440300901dfe9275fd84e0b7763af1f8443ae62e"
WANTED = ["Brass/Trumpet/sus", "Brass/Trumpet/stac", "Brass/Trumpet/harmonM-sus", "Brass/F Horn/sus", "Brass/Tenor Trombone/sus",
          "Brass/Tenor Trombone/stac", "Brass/Tuba/sus", "Brass/Tuba/stac", "Keys/Upright Nr1", "Strings/Solo Contrabass/Pizz", "Percussion"]
OUT = Path(__file__).resolve().parent / "audio" / "orchestra"


def git(*args):
    subprocess.run(["git", "-C", str(OUT), *args], check=True)


def main():
    if not (OUT / ".git").exists():
        OUT.mkdir(parents=True, exist_ok=True)
        git("init", "-q")
        git("remote", "add", "origin", SOURCE)
    git("sparse-checkout", "set", *WANTED)
    git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", COMMIT)
    git("checkout", "-q", "--force", COMMIT)
    print(sum(1 for _ in OUT.rglob("*.wav")), "recordings in", OUT)


if __name__ == "__main__":
    main()
