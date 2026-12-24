"""The Lamp Room: small-hours jazz with a lot of air in it. Nobody is in a hurry."""
import numpy as np

from dsp import *
from .band import Song, near, parse_chord, voicing
from .instruments import *


def hall(seed, seconds=3.2):
    return room_ir(np.random.default_rng(seed), seconds, 3600, 1200, .035, 8, .08, 180)


def last_cable_car():
    s = Song("Last Cable Car", 66, 42, swing=.42, grid=.5, seed=66)
    s.room = hall(21, 2.6)
    a = "Ebmaj9 | Dbmaj7#11 | Cm9 | Cm9/Bb | Abmaj9 | Gm7 C7b9 | Fm9 Bb9sus | Eb69"
    b = "Abm6 | Abm6 | Ebmaj7/G | Gbmaj7 | Bmaj7 | Bmaj7 | Fm9 | Bb9sus Bb7b9"
    intro = "Ebmaj9 | Dbmaj7#11 | Ebmaj9 | Bb9sus"
    for bar, symbols in ((0, intro), (4, a), (12, a), (20, b), (28, a), (36, "Ebmaj9 | Dbmaj7#11 | Cm9 | Abmaj9 | Ebmaj9 | Ebmaj9")):
        s.changes(bar, symbols)
    keys = s.track("electric piano", -20, reverb=.35, tremolo=.16, high=6500)
    comp = lambda span: [(0, 2.4, 1), (2.5, 1.3, .6)] if span == 4 else [(0, 1.9, .95)]
    for bar, symbols in ((0, intro), (4, a), (12, a), (20, b), (28, a)):
        s.chords(keys, epiano, bar, symbols, comp, 4, 53, 72, .52, spread=.25, strum=.014)
    s.chords(keys, epiano, 36, "Ebmaj9 | Dbmaj7#11 | Cm9 | Abmaj9 | Ebmaj9", [(0, 3.8, 1)], 4, 53, 72, .45, spread=.25, strum=.03)
    low = s.track("bass", -20, reverb=.08, late=.008)
    two_feel = [(0, "r", 1.9, 1), (2, "5", 1.4, .85), (3.5, "a", .45, .6)]
    walk = [(0, "r", .95, 1), (1, "3", .95, .8), (2, "5", .95, .9), (3, "a", .95, .8)]
    held = [(0, "r", 2.8, 1), (3, "5", .9, .7)]
    s.bass(low, upright, 4, 8, [two_feel, held], 36)
    s.bass(low, upright, 12, 8, [two_feel, walk], 36)
    s.bass(low, upright, 20, 8, [held, two_feel], 36)
    s.bass(low, upright, 28, 8, [walk, two_feel], 36)
    s.bass(low, upright, 36, 5, [[(0, "r", 3.6, .85)]], 36)
    brush = s.track("brushes", -30, reverb=.15, pan=.12)
    for bar in range(4, 40):
        for beat in range(4):
            brush.play(brush_sweep, bar, beat, 60, .95, .75 if beat % 2 else .5, side=.2 if beat % 2 else -.15)
    brush.drum(brush_tap, range(12, 36), "..x...x.", step=.5, velocity=.45)
    cym = s.track("ride", -33, pan=.3, reverb=.2)
    cym.drum(ride, range(12, 36), "x.xox.xo", step=.5, velocity=.45)
    soft = s.track("kick", -31)
    soft.drum(kick_deep, range(12, 36), "x.......", step=.5, velocity=.4)
    lead = s.track("vibraphone", -20, pan=-.12, reverb=.45)
    theme = ("G5:1.5 F5:.5 D5:1 Bb4:1 | C5:3 .:1 | .:.5 Eb5:.5 G5:.5 Bb5:.5 D5:2 | Eb5:1 D5:.5 C5:.5 G4:2 | "
             "C5:1 Eb5:.5 G5:.5 Bb5:2 | Bb5:.5 F5:.5 D5:1 E5:1 Db5:1 | C5:1 Ab4:1 C5:1 F5:1 | G5:3 .:1 |")
    lead.melody(vibes, 4, theme, .65)
    lead.melody(vibes, 12, "G5:1.5 F5:.5 D5:1 Bb4:.5 D5:.5 | F5:1.5 Eb5:.5 C5:2 | .:.5 Eb5:.5 G5:.5 Bb5:.5 D6:2 | C6:1 Bb5:.5 G5:.5 D5:2 | "
                             "C5:.5 Eb5:.5 G5:.5 Bb5:.5 C6:2 | Bb5:.5 F5:.5 D5:1 E5:1 G5:1 | Ab5:1 G5:.5 Eb5:.5 C5:1 F5:1 | Eb5:3 .:1 |", .65)
    horn = s.track("horn", -19.5, pan=.1, reverb=.5)
    horn.melody(muted, 20, "F5:2 Eb5:1 B4:1 | Ab4:3 .:1 | G4:1 Bb4:1 D5:1.5 Eb5:.5 | Db5:3 .:1 | D#5:2 F#5:1 A#5:1 | F#5:3 .:1 | Eb5:1.5 C5:.5 Ab4:1 G4:1 | F4:2 Ab4:1 B4:1 |", .62)
    horn.melody(muted, 28, theme, .6)
    lead.melody(vibes, 28, ".:4 | .:2 F5:1 G5:1 | .:4 | .:2 Bb4:1 D5:1 | .:4 | .:4 | .:3 Ab5:1 | .:1 Bb5:.5 C6:.5 F5:1.5 .:.5 |", .5)
    lead.melody(vibes, 36, "G5:2 D5:2 | F5:3 .:1 | Eb5:2 Bb4:2 | C5:3 .:1 | G5:1 Bb5:1 D6:2 | .:4 |", .5)
    air = s.track("pad", -32, reverb=.5, low=200)
    s.chords(air, pad, 20, b, [(0, 99, 1)], 4, 55, 74, .7, bright=700)
    s.chords(air, pad, 36, "Ebmaj9 | Dbmaj7#11 | Cm9 | Abmaj9 | Ebmaj9 | Ebmaj9", [(0, 99, 1)], 4, 55, 74, .6, bright=600)
    return s, ("vibraphone", "horn")


def rain_on_slate():
    s = Song("Rain on Slate", 94, 82, beats=3, swing=.2, grid=.5, seed=94)
    s.room = hall(23, 2.4)
    a = "Am9 | Am9 | D9 | D9 | Fmaj9 | Fmaj9 | E7#5 | E7b9"
    b = "Cmaj9 | Cmaj9 | Bm7b5 | E7b9 | Am9 | F#m7b5 | Fmaj9 | E7b9"
    end = "Am9 | Am9 | D9 | D9 | Fmaj9 | Fmaj9 | Am9 | Am9"
    form = [(0, a), (8, a), (16, a), (24, b), (32, b), (40, a), (48, a), (56, b), (64, a), (72, end), (80, "Am9 | Am9")]
    for bar, symbols in form:
        s.changes(bar, symbols)
    strings = s.track("guitar", -20, pan=.22, reverb=.35)
    order = [(0, 1), (.5, 2), (1, 3), (1.5, 4), (2, 3), (2.5, 2)]
    previous = None
    for bar in range(0, 80):
        previous = voicing(s.chord_at(bar), previous, 4, 52, 72)
        for k, (beat, n) in enumerate(order):
            if bar % 4 == 3 and k in (3, 5):
                continue
            strings.play(nylon, bar, beat, previous[n - 1], 1.6, (.72 if k == 0 else .5) * (.85 if bar < 8 else 1))
    for k, n in enumerate(voicing("Am9", previous, 4, 52, 72)):
        strings.play(nylon, 80, k * .12, n, 5, .55)
    low = s.track("bass", -21, reverb=.08, late=.006)
    s.bass(low, upright, 8, 72, [[(0, "r", 2.3, 1), (2.5, "5", .45, .55)], [(0, "5", 1.8, .8), (2, "a", .9, .75)]], 34)
    low.play(upright, 80, 0, 33, 5, .8)
    brush = s.track("brushes", -31, pan=-.15, reverb=.15)
    for bar in range(16, 72):
        brush.play(brush_sweep, bar, 0, 60, 1.4, .6, side=-.2), brush.play(brush_sweep, bar, 1.5, 60, 1.4, .5, side=.2)
    brush.drum(brush_tap, range(24, 72), "..o.x.", step=.5, velocity=.5)
    cym = s.track("ride", -34, pan=.35, reverb=.25)
    cym.drum(ride, [*range(24, 40), *range(48, 72)], "x...xo x.x...", step=.5, velocity=.42)
    keys = s.track("electric piano", -25, pan=-.3, reverb=.4, tremolo=.14, high=5500)
    for bar, symbols in form[2:9]:
        s.chords(keys, epiano, bar, symbols, [(.5, 1.3, .8), (2, .9, .5)], 3, 57, 74, .45)
    horn = s.track("horn", -18.5, pan=-.05, reverb=.45)
    first = ("E5:2 C5:1 | B4:2 G4:1 | F#4:1 A4:1 C5:1 | E5:3 | G5:2 E5:1 | C5:1.5 B4:.5 A4:1 | C5:2 B4:.5 C5:.5 | G#4:2 .:1 |")
    second = ("E5:2 C5:1 | B4:1 C5:1 E5:1 | F#5:2 E5:1 | C5:3 | A5:2 G5:1 | E5:1.5 C5:.5 A4:1 | G#4:1 C5:1 E5:1 | D5:2 .:1 |")
    bridge = ("G5:2 E5:1 | D5:1 B4:1 G4:1 | A4:1 D5:1 F5:1 | E5:1.5 D5:.5 G#4:1 | C5:2 E5:1 | A5:1 E5:1 C5:1 | G5:1.5 E5:.5 C5:1 | B4:2 .:1 |")
    horn.melody(flugel, 8, first, .62), horn.melody(flugel, 16, second, .68), horn.melody(flugel, 24, bridge, .72)
    vib = s.track("vibraphone", -21, pan=.15, reverb=.5)
    vib.melody(vibes, 32, ".:1 G5:.5 B5:.5 D6:1 | B5:1 G5:1 E5:1 | F5:.5 A5:.5 D5:1 B4:1 | G#4:.5 B4:.5 D5:1 E5:1 | .:1 C5:.5 E5:.5 G5:1 | A5:1.5 E5:.5 C5:1 | A4:.5 C5:.5 E5:1 G5:1 | E5:1 D5:1 B4:1 |", .6)
    vib.melody(vibes, 40, ".:.5 E5:.5 G5:1 B5:1 | C6:1.5 B5:.5 G5:1 | F#5:1 E5:.5 C5:.5 A4:1 | .:1 C5:1 E5:1 | .:.5 E5:.5 A5:1 C6:1 | B5:1 G5:1 E5:1 | C5:1 E5:1 G#5:1 | B5:2 .:1 |", .6)
    horn.melody(flugel, 48, second, .7), horn.melody(flugel, 56, bridge, .75), horn.melody(flugel, 64, first, .62)
    vib.melody(vibes, 56, ".:3 | .:2 D5:1 | .:3 | .:2 B4:1 | .:3 | .:2 E5:1 | .:3 | .:1 G#5:1 B5:1 |", .45)
    vib.melody(vibes, 72, "E5:3 | .:1 B5:1 G5:1 | F#5:3 | .:1 C6:1 A5:1 | G5:3 | .:1 E5:1 C5:1 | B4:3 | .:3 | E5:.5 G5:.5 B5:2 | .:3 |", .5)
    air = s.track("pad", -32, reverb=.5, low=220)
    for bar, symbols in ((24, b), (32, b), (56, b), (72, end)):
        s.chords(air, glass_pad, bar, symbols, [(0, 99, 1)], 3, 60, 77, .6)
    return s, ("horn", "vibraphone")


def half_past_two():
    s = Song("Half Past Two", 56, 38, swing=.3, grid=.5, seed=230)
    s.room = hall(29, 4.6)
    s.echo = dict(beats=1.5, feedback=.42, tone=2200, spread=.7)
    a = "Dbmaj7#11 | Dbmaj7#11 | Bbm9 | Bbm9 | Gbmaj9 | Gbmaj9 | Ab9sus | Ab9sus"
    b = "Emaj9 | Emaj9 | Bmaj9 | Bmaj9 | Amaj7#11 | Amaj7#11 | Ab9sus | Ab9sus"
    for bar, symbols in ((0, a), (8, a), (16, b), (24, a), (32, "Dbmaj9 | Dbmaj9 | Gbmaj9 | Gbmaj9 | Dbmaj9 | Dbmaj9")):
        s.changes(bar, symbols)
    air = s.track("glass", -22, reverb=.5)
    warm = s.track("pad", -25, reverb=.5, low=120)
    tones = s.track("bass", -23, reverb=.15)
    for bar in range(0, 36, 2):
        name = s.chord_at(bar)
        for track, voice, low_, high_, size, extra in ((air, glass_pad, 61, 82, 4, {}), (warm, pad, 49, 68, 4, dict(bright=520, attack=2.0, release=3.5))):
            notes = voicing_of(track, name, size, low_, high_)
            for m, note in enumerate(notes):
                track.play(voice, bar, 0, note, 7.8, .6, side=(m / 3 - .5) * .8, **extra)
        root = near(parse_chord(name)[0], 36)
        if bar >= 4:
            tones.play(upright, bar, 0, root, 5, .7)
            tones.play(upright, bar, 5.5, root + 7, 2.3, .45)
    keys = s.track("piano", -20, pan=-.1, reverb=.55, echo=.25)
    keys.melody(felt, 0, ".:2 F5:1 G5:1 | C5:4 | .:2 Db5:1 F5:1 | Ab4:4 | .:2 F5:1 Bb5:1 | Ab5:3 .:1 | .:1 Eb5:1 Db5:1 Bb4:1 | Db5:4 |", .5)
    keys.melody(felt, 8, ".:1 F5:1 G5:1 C6:1 | Ab5:4 | .:1 F5:1 Db5:1 C5:1 | F5:4 | .:1 Bb4:1 Db5:1 F5:1 | Ab5:2 Bb5:2 | Gb5:2 Eb5:1 Db5:1 | Bb4:4 |", .55)
    left = s.track("left hand", -27, pan=.1, reverb=.5)
    for bar in range(8, 36, 2):
        notes = voicing_of(left, s.chord_at(bar), 4, 48, 66)
        for k, beat in enumerate((0, .5, 1, 2.5)):
            left.play(felt, bar, beat, notes[k], 3.5, .36)
    horn = s.track("horn", -19.5, pan=.12, reverb=.6, echo=.2)
    horn.melody(muted, 16, "G#4:3 B4:1 | F#5:4 | D#5:3 C#5:1 | A#4:4 | G#4:2 B4:1 C#5:1 | E5:2 D#5:2 | Eb5:2 Db5:1 Bb4:1 | Ab4:3 .:1 |", .55)
    horn.melody(flugel, 24, ".:4 | F5:2 G5:1 Ab5:1 | F5:4 | .:1 Db5:1 C5:1 Ab4:1 | Bb4:4 | .:1 Db5:1 F5:1 Ab5:1 | Gb5:2 F5:1 Db5:1 | Eb5:3 .:1 |", .5)
    keys.melody(felt, 24, ".:4 | .:4 | .:2 C6:1 Ab5:1 | .:4 | .:2 F5:1 Db5:1 | .:4 | .:4 | .:2 Bb4:1 Eb5:1 |", .42)
    keys.melody(felt, 32, ".:1 Ab5:1 F5:1 Eb5:1 | C5:4 | .:1 F5:1 Db5:1 Bb4:1 | Ab4:4 | Db5:1 Ab5:1 Eb6:2 | .:4 |", .45)
    grain = s.track("brushes", -36, reverb=.3)
    for bar in range(8, 34):
        for beat in (0, 2):
            grain.play(brush_sweep, bar, beat, 60, 1.9, .5, side=-.3 if beat else .3)
    chime = s.track("bells", -31, pan=.45, reverb=.8, echo=.5)
    for bar, beat, note in ((3, 2, 84), (7, 1, 87), (11, 2.5, 85), (15, 1, 82), (17, 2, 83), (19, 3, 85), (23, 1, 87), (27, 2, 84), (31, 1.5, 82), (35, 0, 89)):
        chime.play(bell, bar, beat, note, 2, .4)
    return s, ("piano", "horn")


def voicing_of(track, name, size, low, high):
    track.last = voicing(name, getattr(track, "last", None), size, low, high)
    return track.last
