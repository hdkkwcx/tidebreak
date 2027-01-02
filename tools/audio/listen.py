#!/usr/bin/env python3
"""Builds a page to compare sounds by ear: captures/listen/index.html, old and new side by side.

    PLAYERS=recorded python listen.py music      renders the radio pieces with recorded instruments first (half a minute)
    python listen.py                             renders the pairs listed below
    LISTEN=/some/folder python listen.py         puts the page there instead

To compare new sounds, register them in a module that only this file imports, and list the pairs.
Old sounds come from assets/audio. New ones that the game does not have yet are rendered to captures/listen/sounds.
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import soundfile as sf

import build
import engines
import engines_recorded
import music
import trials  # noqa: F401  (registers the sounds that wait for a choice)
import trials_port  # noqa: F401
from catalogue import SOUNDS
from dsp import SR, db, limit, loudness

AUDIO = Path(__file__).resolve().parents[2] / "assets" / "audio"
OUT = Path(os.environ.get("LISTEN", Path(__file__).resolve().parents[2] / "captures" / "listen"))
SOUNDS_OUT = OUT / "sounds"
# Shots as the game fires them: name, old sound, new sound, seconds between shots, shots.
GUNS = []  # settled on 24 Dec 2026; add the next pairs here
# Group, name, old sound, new sound, seconds from one to the next, the pitch the game plays the old one at, times over. Every variation is heard once.
SINGLE = [  # those of 25, 26 and 28 Dec 2026 are settled, like their engines
    ("Starting", "Box van, start", "engine_diesel_real_start", "engine_van_diesel_start", 2.4, 1.0, 1),
    ("Starting", "Off-roader, start", "engine_four_real_start", "engine_off_road_start", 2.4, 1.0, 1),
    ("Landing", "Light plane, wheels touch the runway", "tyre_squeal", "touchdown_light", 1.6, 1.3, 1),
    ("Landing", "Cargo plane, wheels touch the runway", "tyre_squeal", "touchdown_heavy", 1.6, 0.9, 1),
    ("The port of Tarrowmouth", "A great ship blows her horn", "ferry_horn", "ship_horn", 8.5, 0.62, 1),
    ("The port of Tarrowmouth", "A container is set down", "impact_prop_real", "container_down", 2.6, 0.55, 1),
    ("The port of Tarrowmouth", "The crane locks on to a container", "door_metal", "twistlock", 1.8, 0.6, 1),
    ("The port of Tarrowmouth", "Crane, a box comes down over people", "cable_car_bell", "crane_gong", 3.0, 1.5, 1),
]
# Name, old and new horn, the pitch the game plays the old one at, and when it sounds: from, to in seconds.
HORNS = [
    ("Bus", "horn_truck", "horn_bus", 1.0, [(0.1, 0.5), (0.8, 2.2)]),
    ("Light plane, too slow: the warning", "horn_small", "stall_horn", 1.7, [(0.2, 2.6)]),
]
# Name, then old and new: blades and engine, each as (loop, pitch at full speed, loudness). Pitch 0 is a turbine, whose pitch moves less.
FLIGHTS = [
    ("Light plane: idle, take-off, cruise, glide", (("propellers", 1.35, 0.8), ("engine_four_load_2", 1.15, 1.0)), (("propeller_light", 1.0, 0.8), ("plane_engine", 1.0, 1.0))),
    ("Cargo plane: idle, take-off, cruise, glide", (("propellers", 1.0, 1.0), ("turbine", 0.0, 1.0)), (("propellers", 1.0, 1.0), ("turboprop", 0.0, 1.0))),
]
# Group, name, old loop, new loop, pitch over time for both: for machines that run up, work and stop.
MACHINES = [("The port of Tarrowmouth", "The crane's motor: starts, hoists, stops", "tram_motor", "crane_motor", ([0, 1.2, 6, 7.5, 9], [.45, 1, 1, .5, .45]))]
# Name, old and new character, and whether it has gears to go through.
DRIVES = [("Box van", "diesel", "van_diesel", True), ("Off-roader", "four_real", "off_road", True)]


def salvo(files, gap, shots):
    rng = np.random.default_rng(4)
    out = np.zeros(int((gap * shots + 3.2) * SR))
    last = -1
    for i in range(shots):
        k = rng.choice([n for n in range(len(files)) if n != last])
        last = k
        x, _ = sf.read(AUDIO / files[k])
        at = int(i * gap * SR)
        out[at:at + len(x)] += x[:len(out) - at]
    return out * .7


def in_turn(files, gap, pitch=1.0, times=1):
    """Every variation once, or several times over."""
    takes = [sf.read(file)[0] for file in files] * times
    takes = [np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x) for x in takes]
    out = np.zeros(int(gap * (len(takes) - 1) * SR) + max(int(2.4 * SR), *(len(x) for x in takes)))
    for i, x in enumerate(takes):
        out[int(i * gap * SR):][:len(x)] += x
    return out * .8


def files_of(id):
    """Where a sound lies: with the game, or among those rendered for this page."""
    sound = SOUNDS[id]
    return [(AUDIO if (AUDIO / file).exists() else SOUNDS_OUT) / file for file in build.files_of(sound)]


def prepare(ids):
    """Renders new sounds as build.py would, but beside the page instead of into the game."""
    build.OUT = SOUNDS_OUT
    return [build.render((id, i)) for id in ids for i in range(SOUNDS[id].variations)]


def trip(gears=True):
    """A drive in steps of 1/120 s: how far up the rev range the car is, 0 to 1, and how far the pedal is down."""
    step = 1 / 120
    #         until, revs at the end, pedal. A jump in revs is a change of gear, as Car changes them.
    legs = [(1.6, 0, 0), (3.6, .92, 1), (3.6, .50, 1), (6.0, .92, 1), (6.0, .58, 1), (8.8, .88, 1), (12.0, .22, 0), (12.6, 0, 0), (14.4, 0, 0)]
    if not gears:
        legs = [(1.6, 0, 0), (5.0, .9, 1), (8.0, .92, 1), (11.4, .15, 0), (12.6, 0, 0), (14.4, 0, 0)]
    goal = np.interp(np.arange(0, legs[-1][0], step), [0] + [t + 1e-6 * i for i, (t, _, _) in enumerate(legs)], [0] + [r for _, r, _ in legs])
    pedal = np.array([next(p for t, _, p in legs if now < t) for now in np.arange(len(goal)) * step])
    part, now = np.zeros(len(goal)), 0.0
    for i, aim in enumerate(goal):
        now += (aim - now) * (1 - np.exp(-14 * step))  # as Car lets its revs follow the wheels
        part[i] = now
    return part, pedal, step


def drive(id, gears=True):
    """The trip in one of our engines, mixed the way EngineSound does it: one pitch for all loops, neighbours sharing the sound."""
    spec = {**engines.CHARACTERS, **engines_recorded.CHARACTERS}[id]
    part, pedal, step = trip(gears)
    revs, effort, now_revs, now_effort = [], [], spec["idle"], 0.0
    for p, asked in zip(part, pedal):
        now_revs += (spec["idle"] + p * (spec["redline"] - spec["idle"]) - now_revs) * (1 - np.exp(-step / .03))
        now_effort += (asked - now_effort) * (1 - np.exp(-step / (.05 if asked > now_effort else .09)))
        revs.append(now_revs)
        effort.append(now_effort)
    revs, effort, rpms = np.array(revs), np.array(effort), np.array(spec["rpms"], float)
    level = db(-9 * (1 - (revs / spec["redline"]) ** .7) - 7 * (1 - effort))
    low = np.clip(np.searchsorted(rpms, revs, "right") - 1, 0, len(rpms) - 1)
    high = np.minimum(low + 1, len(rpms) - 1)
    blend = np.where(high > low, np.clip(np.log(revs / rpms[low]) / np.log(np.maximum(rpms[high] / rpms[low], 1.0001)), 0, 1), 0)
    n = int(len(revs) * step * SR)
    fine = lambda v: np.interp(np.arange(n) / SR, np.arange(len(v)) * step, v)
    at = np.cumsum(fine(revs)) / spec["base"]
    out = np.zeros(n)
    for k, layer in enumerate(spec["layers"]):
        share = (np.where(low == k, 1 - blend, 0) + np.where((high == k) & (high > low), blend, 0)) ** .7 * level
        for kind, weight in (("load", effort), ("coast", 1 - effort)):
            x, _ = sf.read(files_of(layer[kind])[0])
            x = x[build.GUARD:-build.GUARD]
            i, f = (at % len(x)).astype(int), at % 1
            a, b, c, d = (x[(i + o) % len(x)] for o in (-1, 0, 1, 2))
            out += (b + .5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))) * fine(share * weight ** .7)
    out *= db(-19 - loudness(out))
    fades = int(.15 * SR)
    out[:fades] *= np.linspace(0, 1, fades)
    out[-fades:] *= np.linspace(1, 0, fades)
    return limit(out, -1.5)


def round_and_round(id, pitch):
    """A loop at a pitch that may change from sample to sample."""
    x, _ = sf.read(files_of(id)[0])
    if files_of(id)[0].suffix == ".wav":
        x = x[build.GUARD:-build.GUARD]
    at = np.cumsum(pitch) % len(x)
    i, f = at.astype(int), at % 1
    return x[i % len(x)] * (1 - f) + x[(i + 1) % len(x)] * f


def volume_of(id):
    from catalogue import CATEGORIES
    return db({**CATEGORIES[SOUNDS[id].category], **SOUNDS[id].options}["volume"])


def blow(id, pitch, when):
    """A horn, pressed and let go."""
    out = np.zeros(int((when[-1][1] + .4) * SR))
    t = np.arange(len(out)) / SR
    open_ = sum(np.clip((t - a) / .012, 0, 1) * np.clip((b - t) / .05, 0, 1) for a, b in when)
    return round_and_round(id, np.full(len(out), pitch)) * open_ * .8


def flight(parts):
    """Engine lever and speed over 17 s, mixed the way RotorSound does it for wings."""
    t = np.arange(int(17 * SR)) / SR
    lever = np.interp(t, [0, 2, 4, 8, 10, 12.5, 14, 17], [0, 0, 1, 1, .7, .7, 0, 0])
    speed = np.interp(t, [0, 3, 8, 12.5, 17], [0, 0, .75, .95, .6])
    turns = .4 + .6 * lever + .06 * speed
    out = np.zeros(len(t))
    for k, (id, pitch, most) in enumerate(parts):
        loud = (.25 + (most - .25) * lever) if k == 0 else (.45 + .55 * lever)
        out += round_and_round(id, turns * pitch if pitch else .45 + .55 * turns) * loud * volume_of(id)
    out *= db(-18 - loudness(out))
    fades = int(.3 * SR)
    out[:fades] *= np.linspace(0, 1, fades)
    out[-fades:] *= np.linspace(1, 0, fades)
    return limit(out, -1.5)


def write(name, x):
    wav = OUT / (name + ".wav")
    sf.write(wav, np.clip(x, -1, 1), SR)
    subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "160000", str(wav), str(OUT / (name + ".m4a"))], check=True)
    wav.unlink()
    return name + ".m4a"


def play(id):
    group, compose = music.PIECES[id]
    song, _ = compose()
    build.write(OUT / "music" / (compose.__name__ + ".ogg"), song.mix(-16.0, -1.5, music.TONE[group]), .5)
    return compose.__name__


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    if sys.argv[1:] == ["music"]:
        assert os.environ.get("PLAYERS") == "recorded"
        with ProcessPoolExecutor(6) as pool:
            print(*pool.map(play, [id for id in music.PIECES if id.startswith(("music_capstan", "music_lamp"))]))
        return
    bank = json.loads((AUDIO / "bank.json").read_text())["sounds"]
    rows = []
    # One process per character: its loops are made together.
    jobs = [[id for id in SOUNDS if id.startswith(f"engine_{name}_")] for _, _, name, _ in DRIVES]
    jobs.append([id for id in [*(id for row in SINGLE for id in row[2:4]), *(id for row in HORNS for id in row[1:3]), *(id for row in MACHINES for id in row[2:4]), *(part[0] for row in FLIGHTS for side in row[1:] for part in side)] if not (AUDIO / build.files_of(SOUNDS[id])[0]).exists() and not any(id in job for job in jobs)])
    with ProcessPoolExecutor(3) as pool:
        for lines in pool.map(prepare, jobs):
            print(*lines, sep="\n", flush=True)
    for title, old, new, gears in DRIVES:
        rows.append(("Engines: idle, full throttle, coast, idle", title, *(write(f"drive_{new}_{id}", drive(id, gears)) for id in (old, new))))
    for title, old, new in FLIGHTS:
        rows.append(("In the air", title, *(write(f"flight_{new[1][0]}_{side}", flight(parts)) for side, parts in (("old", old), ("new", new)))))
    for title, old, new, pitch, when in HORNS:
        rows.append(("Horns", title, *(write(f"{new}_{side}", blow(id, pitch if side == "old" else 1.0, when)) for side, id in (("old", old), ("new", new)))))
    for group, title, old, new, gap, pitch, times in SINGLE:
        rows.append((group, title, *(write(f"{new}_{side}", in_turn(files_of(id), gap, pitch if side == "old" else 1.0, times)) for side, id in (("old", old), ("new", new)))))
    for group, title, old, new, (at, pitch) in MACHINES:
        t = np.arange(int(at[-1] * SR)) / SR
        ease = np.minimum(1, np.minimum(t / .3, (at[-1] - t) / .6))
        rows.append((group, title, *(write(f"{new}_{side}", limit(x * ease * db(-19 - loudness(x)), -1.5)) for side, x in (("old", round_and_round(old, np.interp(t, at, pitch))), ("new", round_and_round(new, np.interp(t, at, pitch)))))))
    for title, old, new, gap, shots in GUNS:
        for where, suffix in (("close by", ""), ("across the harbour", "_far")):
            pair = [write(f"{new}{suffix}_{side}", salvo(bank[id + suffix]["files"], gap, shots)) for side, id in (("old", old), ("new", new))]
            rows.append(("Guns", f"{title}, {where}", *pair))
    for id, (group, compose) in music.PIECES.items():
        new = OUT / "music" / (compose.__name__ + ".ogg")
        if not new.exists():
            continue
        pair = []
        for side, path in (("old", AUDIO / music.path_of(id)), ("new", new)):
            x, _ = sf.read(path)
            x = x[20 * SR:80 * SR]
            x[-SR:] *= np.linspace(1, 0, SR)[:, None]
            pair.append(write(f"{compose.__name__}_{side}", x))
        rows.append((dict(capstan="Radio Capstan", lamp_room="The Lamp Room")[group], music.title_of(compose), *pair))
    (OUT / "index.html").write_text(PAGE.replace("ROWS", json.dumps(rows)))
    print(OUT / "index.html", len(rows), "pairs")


PAGE = """<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Old and new sounds</title><style>
:root{color-scheme:light dark;--bg:#f4f1ea;--ink:#17323a;--soft:#5d7278;--line:#c9d0cd;--on:#0d6f6c;--on-ink:#fff}
@media(prefers-color-scheme:dark){:root{--bg:#0e1c21;--ink:#e8ece9;--soft:#9db0b3;--line:#2c4248;--on:#5fd0c3;--on-ink:#08201f}}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 system-ui,sans-serif}main{max-width:760px;margin:0 auto;padding:40px 20px 80px}
h1{font-size:30px;margin:0 0 8px}h2{font-size:20px;margin:40px 0 4px}p{color:var(--soft);margin:0 0 8px;max-width:60ch}
.row{display:flex;flex-wrap:wrap;gap:10px 16px;align-items:center;padding:14px 0;border-top:1px solid var(--line)}.row b{flex:1 1 260px;font-weight:500}
button,label{font:inherit;min-height:44px;padding:0 16px;border:1px solid var(--line);border-radius:6px;background:none;color:inherit;cursor:pointer}
button.on{background:var(--on);border-color:var(--on);color:var(--on-ink)}label{display:inline-flex;align-items:center;gap:8px;border:0;padding:0 4px}
textarea{width:100%;box-sizing:border-box;min-height:130px;font:15px/1.5 ui-monospace,monospace;background:none;color:inherit;border:1px solid var(--line);border-radius:6px;padding:12px}
</style><main><h1>Old and new sounds</h1><p>Press Old and New to compare; pressing one while the other plays switches at the same moment. Then pick the one to keep.</p>
<div id="list"></div><h2>Your choices</h2><p>Copy this into the chat.</p><textarea id="out" readonly aria-label="Your choices"></textarea></main><script>
const rows=ROWS,list=document.getElementById('list'),out=document.getElementById('out'),keep=JSON.parse(localStorage.kept||'{}');let now=null,group='';
const show=()=>{localStorage.kept=JSON.stringify(keep);out.value=rows.map(r=>r[1]+': '+(keep[r[1]]||'not chosen')).join('\\n')};
const stop=()=>{if(now){now.a.pause();now.b.classList.remove('on');now=null}};
rows.forEach((r,i)=>{if(r[0]!==group){group=r[0];const h=document.createElement('h2');h.textContent=group;list.append(h)}
const d=document.createElement('div');d.className='row';const t=document.createElement('b');t.textContent=r[1];d.append(t);
['Old','New'].forEach((n,k)=>{const b=document.createElement('button');b.textContent='▶ '+n;b.setAttribute('aria-label','Play '+n+': '+r[1]);const a=new Audio(r[2+k]);a.preload='none';
a.onended=stop;b.onclick=()=>{const same=now&&now.b===b,at=now&&now.i===i?now.a.currentTime:0;stop();if(same)return;now={a,b,i};b.classList.add('on');a.currentTime=at;a.play()};d.append(b)});
['old','new'].forEach(v=>{const l=document.createElement('label'),c=document.createElement('input');c.type='radio';c.name='r'+i;c.checked=keep[r[1]]===v;c.onchange=()=>{keep[r[1]]=v;show()};l.append(c,'keep '+v);d.append(l)});list.append(d)});show();
</script></html>"""

if __name__ == "__main__":
    main()
