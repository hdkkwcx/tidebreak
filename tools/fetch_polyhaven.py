#!/usr/bin/env python3
"""Download the CC0 Poly Haven assets named in tools/assets.json.

Usage: python3 tools/fetch_polyhaven.py [--only textures|hdris|models]
Files that already exist with the expected size are skipped.
"""
import argparse
import json
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API = "https://api.polyhaven.com/files/"
HEADERS = {"User-Agent": "asset-fetch/1.0"}
# Poly Haven map name -> local suffix. "arm" packs AO, roughness and metallic.
MAPS = {"Diffuse": "albedo", "nor_gl": "normal", "arm": "arm"}


def get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=120) as r:
        return r.read()


def save(url: str, dest: Path, size: int) -> None:
    if dest.exists() and dest.stat().st_size == size:
        return
    data = get(url)
    if len(data) != size:
        raise IOError(f"{url}: expected {size} bytes, got {len(data)}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)


def inside(base: Path, relative: str) -> Path:
    """Resolve a path supplied by the API, refusing anything outside base."""
    dest = (base / relative).resolve()
    if not dest.is_relative_to(base.resolve()):
        raise ValueError(f"unsafe path {relative!r}")
    return dest


def fetch_texture(name: str, res: str) -> None:
    files = json.loads(get(API + name))
    for source, suffix in MAPS.items():
        if source not in files:
            print(f"  note: {name} has no {source} map")
            continue
        f = files[source][res]["jpg"]
        save(f["url"], ROOT / "assets/textures" / name / f"{name}_{suffix}.jpg", f["size"])


def fetch_hdri(name: str, res: str) -> None:
    f = json.loads(get(API + name))["hdri"][res]["hdr"]
    save(f["url"], ROOT / "assets/hdri" / f"{name}.hdr", f["size"])


def fetch_model(name: str, res: str) -> None:
    f = json.loads(get(API + name))["gltf"][res]["gltf"]
    base = ROOT / "assets/models" / name
    save(f["url"], base / f"{name}.gltf", f["size"])
    for relative, part in f.get("include", {}).items():
        save(part["url"], inside(base, relative), part["size"])


FETCHERS = {"textures": fetch_texture, "hdris": fetch_hdri, "models": fetch_model}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", choices=FETCHERS)
    args = parser.parse_args()
    manifest = json.loads((ROOT / "tools/assets.json").read_text())
    failures = []
    with ThreadPoolExecutor(6) as pool:
        jobs = [
            (kind, name, pool.submit(FETCHERS[kind], name, group["resolution"]))
            for kind, group in manifest.items()
            if args.only in (None, kind)
            for name in group["names"]
        ]
        for kind, name, job in jobs:
            try:
                job.result()
                print(f"ok   {kind}/{name}")
            except Exception as error:  # report every failure, then exit non-zero
                failures.append(name)
                print(f"FAIL {kind}/{name}: {error}")
    print(f"{len(jobs) - len(failures)} of {len(jobs)} assets ready")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
