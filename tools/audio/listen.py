#!/usr/bin/env python3
"""Builds a page to compare sounds by ear: captures/listen/index.html, old and new side by side.

    PLAYERS=recorded python listen.py music      renders the radio pieces with recorded instruments first (half a minute)
    python listen.py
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
import music
from dsp import SR

AUDIO = Path(__file__).resolve().parents[2] / "assets" / "audio"
OUT = Path(__file__).resolve().parents[2] / "captures" / "listen"
# Shots as the game fires them: name, old sound, new sound, seconds between shots, shots.
GUNS = [("Tern 9, the pistol", "pistol_shot", "pistol_real", .28, 5), ("Rill Compact, the submachine gun", "pistol_shot", "smg_real", .08, 12),
        ("Harrow Mk II, the rifle", "rifle_shot", "rifle_real", .115, 8), ("Breakwater 12, the shotgun", "shotgun_shot", "shotgun_real", .85, 3)]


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
