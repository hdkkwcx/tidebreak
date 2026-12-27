"""Radio stations and score. PIECES maps an id to its composer function; everything here was written for Tidebreak."""
from pathlib import Path

import dsp
from . import capstan, lamp_room, long_wave, records, score, slackwater

STATIONS = [
    dict(id="slackwater", name="Slackwater", about="Deep, slow electronics from the bottom of the harbour.", offset=40.0,
         pieces=[slackwater.ballast, slackwater.sodium_lamps, slackwater.drydock_version]),
    dict(id="capstan", name="Radio Capstan", about="Brass, drums and no sitting down.", offset=170.0,
         pieces=[capstan.twelve_crates, capstan.rope_and_salt, capstan.ferry_at_noon]),
    dict(id="lamp_room", name="The Lamp Room", about="Small-hours jazz for people still awake.", offset=300.0,
         pieces=[lamp_room.last_cable_car, lamp_room.rain_on_slate, lamp_room.half_past_two]),
    dict(id="long_wave", name="Skelmar Long Wave", about="Twelve masts, twelve programmes, and a good deal of weather.", offset=0.0,
         pieces=[row[0] for row in long_wave.SHEET]),
]
SCORE = {"calm": score.calm, "tension": score.tension, "chase": score.chase}
SCORE_LEVEL = {"calm": -20.0, "tension": -21.0, "chase": -18.0}
TONE = {"slackwater": [(45, 1.0, .8)], "capstan": [(3200, 1.0, .8)], "lamp_room": [(300, -1.0, .8)], "long_wave": [(260, 1.0, .8), (3000, 1.5, .8)], "records": [(260, 1.0, .8)]}

RECORDED = ["twelve_crates", "rope_and_salt", "ferry_at_noon", "half_past_two"]  # by the recorded orchestra, chosen by ear

PIECES = {f"music_{s['id']}_{p.__name__}": (s["id"], p) for s in STATIONS for p in s["pieces"]}
PIECES.update({f"music_records_{p.__name__}": ("records", p) for p in records.PIECES})
PIECES.update({f"music_score_{name}": ("score", p) for name, p in SCORE.items()})
OUT = Path(__file__).resolve().parents[3] / "assets" / "audio"


def path_of(id):
    group, compose = PIECES[id]
    return f"music/{group}/{compose.__name__}.ogg"


def render(id):
    from build import write
    group, compose = PIECES[id]
    song, melodic = compose()
    if group == "score":
        x = song.mix(SCORE_LEVEL[compose.__name__], -4.5, glue=False)
    else:
        x = song.mix(-16.0, -1.5, TONE[group])
    if group == "long_wave":
        x = long_wave.on_the_air(x)
        x = dsp.limit(x * dsp.db(-16.0 - dsp.loudness(x)), -1.5)
    if group == "records":
        x = dsp.limit(records.off_the_groove(x), -1.5)
    write(OUT / path_of(id), x, {"score": .55, "long_wave": .22}.get(group, .42))
    clashes = song.clashes(melodic)
    return f"{path_of(id):44} {len(x) / dsp.SR:6.2f} s, {len(clashes)} clashes" + "".join("\n    " + c for c in clashes)


def is_recorded(id):
    return PIECES[id][1].__name__ in RECORDED


def title_of(compose):
    words = compose.__name__.split("_")
    return " ".join(w if w in ("on", "at", "and") else w.capitalize() for w in words)


def about(compose):
    """For the station of the masts: who speaks for a programme, what the list says of it, and how many masts it needs or which."""
    for k, (of, title, by, lines) in enumerate(long_wave.SHEET):
        if of is compose:
            return dict(title=title, by=by, lines=lines, **(dict(mast=k + 1) if k < 12 else dict(needs=12)))
    return {}


def files():
    return [(path_of(id), group == "score") for id, (group, _) in PIECES.items()]


def describe():
    """What the game needs to know, with lengths read from the finished files."""
    import soundfile as sf
    found = []
    for s in STATIONS:
        pieces = []
        for p in s["pieces"]:
            file = path_of(f"music_{s['id']}_{p.__name__}")
            if (OUT / file).exists():
                pieces.append({**dict(title=title_of(p), file=file, seconds=round(sf.info(OUT / file).duration, 3)), **about(p)})
        if pieces:
            found.append(dict(id=s["id"], name=s["name"], about=s["about"], offset=s["offset"], pieces=pieces))
    out = dict(stations=found)
    out["records"] = [dict(id=p.__name__, title=records.TITLES[p.__name__], file=path_of(f"music_records_{p.__name__}"),
                           seconds=round(sf.info(OUT / path_of(f"music_records_{p.__name__}")).duration, 3))
                      for p in records.PIECES if (OUT / path_of(f"music_records_{p.__name__}")).exists()]
    layers = [path_of(f"music_score_{name}") for name in SCORE]
    if all((OUT / f).exists() for f in layers):
        out["score"] = dict(bpm=104, bars=score.BARS, layers=layers)
    return out
