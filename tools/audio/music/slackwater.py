"""Slackwater: slow electronics that borrow the mixing desk as an instrument. Deep bass, long echoes, few notes."""
import numpy as np

from dsp import *
from .band import Song, spring_ir
from .instruments import *

OFFBEATS = [(.5, .3, .8), (1.5, .3, 1), (2.5, .3, .8), (3.5, .3, 1)]


def ballast():
    s = Song("Ballast", 76, 50, swing=.16, grid=.25, seed=761)
    s.room = room_ir(np.random.default_rng(3), 2.4, 3500, 1100, .03, 9, .07, 200)
    s.echo = dict(beats=.75, feedback=.58, tone=1700)
    s.changes(0, "Dm9 | Dm9 | Gm9 | Am7 | Dm9 | Dm9 | Gm9 | Am7 | Dm9 | Dm9 | Gm9 | Am7")
    s.changes(12, "Bbmaj7 | C6 | Dm9 | Dm9 | Bbmaj7 | C6 | Am7 | Am7")
    s.changes(20, "Dm9 | Dm9 | Gm9 | Am7")
    s.changes(24, "Bbmaj9 | Bbmaj9 | Gm9 | Gm9 | Em7b5 | Em7b5 | A7b9 | A7b9")
    s.changes(32, "Dm9 | Gm9 | Em7b5 | A7b9 | Dm9 | Gm9 | Bbmaj7 A7b9 | Dm9")
    s.changes(40, "Dm9 | Dm9 | Gm9 | Am7 | Dm9 | Dm9 | Gm9 | Am7 | Dm9 | Dm9")

    kick = s.track("kick", -21, tight=.001)
    full = [*range(4, 12), *range(12, 24), *range(32, 46)]
    kick.drum(kick_deep, [b for b in full if b < 32], "o.......X.....o. ........X..o....")
    kick.drum(kick_deep, range(32, 40), "x...x...x...x... x...x...x...x.o.")
    kick.drum(kick_deep, range(40, 46), "o.......X.....o. ........X..o....")
    snare_ = s.track("rim", -25, pan=.1, reverb=.35)
    snare_.drum(rim, full, "........X....... ........X.....-.")
    snare_.drum(snare, range(32, 40), "........x....... ........x.....o-", velocity=.7)
    throw = s.track("throws", -29, pan=-.2, reverb=.6, echo=1.0)
    for bar, beat in ((3, 3.5), (11, 2), (15, 3.5), (19, 2), (23, 3), (31, 3), (35, 2), (39, 3.5), (45, 2), (47, 2)):
        throw.play(rim, bar, beat, 60, .25, 1.0)
    hats = s.track("hats", -29, pan=.25, late=.004)
    hats.drum(hat, range(2, 24), "x-o-x-o-x-o-x-oo", velocity=.7)
    hats.drum(hat, range(32, 48), "x-o-x-oox-o-x-o-", velocity=.75)
    hats.drum(hat_open, full, "......x......... ..............x.", velocity=.6)
    shake = s.track("shaker", -33, pan=-.35)
    shake.drum(shaker, [*range(8, 24), *range(26, 48)], "o-x-o-x-o-x-o-x-")
    skin = s.track("conga", -30, pan=-.4, reverb=.3, echo=.25)
    skin.drum(conga, [*range(12, 24), *range(32, 46)], "...x......x..... ......o...x..x..", note=57)
    skin.drum(conga_mute, [*range(12, 24), *range(32, 46)], ".-....-.....-.-. ..-.-.......-..-", note=62)

    low = s.track("bass", -20, high=1400, squash=2.5, late=.006)
    riff = ("D2:.75 .:.25 A1:.5 C2:.5 D2:1 .:.5 F2:.5 | .:.5 D2:1 .:.5 C2:.5 A1:1 C2:.5 | G1:1 .:.5 Bb1:.5 D2:1 .:.5 F2:.5 | "
            "E2:.75 .:.25 C2:.5 A1:1 .:.5 G1:.5 A1:.5 |")
    for bar in (4, 8, 20, 40):
        low.melody(sub, bar, riff, .85)
    low.melody(sub, 12, "Bb1:1.5 F2:.5 .:.5 D2:.5 Bb1:1 | C2:1.5 G2:.5 .:.5 E2:.5 C2:1 | D2:1 .:.5 A1:.5 C2:.5 D2:1.5 | .:1 D2:.5 F2:.5 D2:1 C2:1 | "
                        "Bb1:1.5 F2:.5 .:.5 D2:.5 Bb1:1 | C2:1.5 G2:.5 .:.5 E2:.5 C2:1 | A1:1.5 E2:.5 .:.5 G2:.5 E2:1 | A1:1 .:1 C2:.5 B1:.5 A1:1 |", .85)
    low.melody(sub, 32, "D2:1 .:.5 F2:.5 A2:.5 F2:.5 D2:1 | G1:1 .:.5 Bb1:.5 D2:1 Bb1:1 | E2:1 .:.5 G2:.5 Bb2:.5 G2:.5 E2:1 | A1:1 .:.5 C#2:.5 E2:1 G2:1 | "
                        "D2:1 .:.5 F2:.5 A2:.5 F2:.5 D2:1 | G1:1 .:.5 Bb1:.5 D2:1 F2:1 | Bb1:1.5 .:.5 A1:1.5 C#2:.5 | D2:2 .:2 |", .85)
    low.melody(sub, 44, "D2:.75 .:.25 A1:.5 C2:.5 D2:2 | .:4 | G1:1 .:.5 Bb1:.5 D2:2 | A1:3 .:1 | D2:4 | .:4 |", .8)

    keys = s.track("skank", -25, pan=.3, reverb=.3, echo=.35, low=260, high=4200)
    for bar, symbols in ((8, "Dm9 | Dm9 | Gm9 | Am7"), (12, "Bbmaj7 | C6 | Dm9 | Dm9 | Bbmaj7 | C6 | Am7 | Am7"), (20, "Dm9 | Dm9 | Gm9 | Am7"),
                         (32, "Dm9 | Gm9 | Em7b5 | A7b9 | Dm9 | Gm9 | Bbmaj7 A7b9 | Dm9"), (40, "Dm9 | Dm9 | Gm9 | Am7")):
        s.chords(keys, organ, bar, symbols, OFFBEATS, 3, 60, 77, .7)
    wash = s.track("stabs", -26, pan=-.25, reverb=.6, echo=.9, low=200)
    for bar, symbol in ((0, "Dm9"), (2, "Gm9"), (3, "Am7"), (4, "Dm9"), (8, "Dm9"), (10, "Gm9"), (16, "Bbmaj7"), (20, "Dm9"), (24, "Bbmaj9"), (26, "Gm9"),
                        (28, "Em7b5"), (30, "A7b9"), (36, "Dm9"), (40, "Dm9"), (42, "Gm9"), (44, "Dm9"), (46, "Gm9"), (47, "Am7"), (48, "Dm9")):
        s.chords(wash, stab, bar, symbol, [(0, .4, 1), (1.75, .2, .5)], 4, 55, 74, .8, spread=.5)
    air = s.track("pad", -29, reverb=.6, low=180)
    s.chords(air, pad, 0, "Dm9 | Dm9 | Gm9 | Am7", [(0, 99, 1)], 4, 53, 72, .6, bright=600)
    s.chords(air, pad, 12, "Bbmaj7 | C6 | Dm9 | Dm9 | Bbmaj7 | C6 | Am7 | Am7", [(0, 99, 1)], 4, 53, 72, .6, bright=750)
    s.chords(air, pad, 24, "Bbmaj9 | Bbmaj9 | Gm9 | Gm9 | Em7b5 | Em7b5 | A7b9 | A7b9", [(0, 99, 1)], 4, 53, 74, .8, bright=1100)
    s.chords(air, pad, 40, "Dm9 | Dm9 | Gm9 | Am7 | Dm9 | Dm9 | Gm9 | Am7 | Dm9 | Dm9", [(0, 99, 1)], 4, 53, 72, .5, bright=600)

    lead = s.track("reed", -20, pan=-.08, reverb=.35, echo=.4)
    lead.melody(reed, 12, ".:.5 D5:.5 F5:1 D5:.5 C5:.5 A4:1 | G4:1.5 A4:.5 C5:1 .:1 | .:.5 E5:.5 F5:.75 E5:.25 D5:1 A4:1 | D5:2.5 .:1.5 | "
                          ".:.5 D5:.5 F5:1 G5:.5 F5:.5 D5:1 | E5:1.5 D5:.5 C5:1 G4:1 | A4:1 C5:.5 D5:.5 E5:1.5 .:.5 | C5:.5 B4:.5 A4:2 .:1 |", .8)
    lead.melody(reed, 24, "F5:3 .:1 | .:2 D5:1 C5:1 | D5:3 .:1 | .:2 Bb4:.5 A4:.5 G4:1 | Bb4:3 .:1 | .:2 G4:1 Bb4:1 | A4:4 | C#5:2 E5:1 .:1 |", .7)
    lead.melody(reed, 32, "A5!:1 F5:.5 E5:.5 D5:1.5 .:.5 | .:.5 D5:.5 F5:.5 D5:.5 Bb4:1 A4:1 | G4:1 Bb4:.5 D5:.5 E5:1.5 .:.5 | .:.5 G5:.5 E5:.5 C#5:.5 A4:2 | "
                          "A5!:1 F5:.5 E5:.5 D5:1.5 .:.5 | .:.5 F5:.5 A5:.5 F5:.5 D5:1 Bb4:1 | D5:1 F5:1 E5:1 C#5:1 | D5:3 .:1 |", .85)
    drops = s.track("bells", -30, pan=.4, reverb=.7, echo=.8)
    drops.melody(bell, 4, ".:4 | .:3 A5:.5 E5:.5 | .:4 | .:3 C6:1 | .:4 | .:3 D6:.5 A5:.5 | .:4 | .:3 E5:1 |", .6)
    drops.melody(bell, 40, ".:4 | .:3 A5:.5 E5:.5 | .:4 | .:3 C6:1 | .:4 | .:3 D6:.5 A5:.5 | .:4 | .:3 E5:1 | A5:1 .:3 | .:4 |", .6)
    s.fade_out = 6
    return s, ("reed", "bells")


def sodium_lamps():
    s = Song("Sodium Lamps", 121, 80, swing=.10, grid=.25, seed=1210)
    s.room = room_ir(np.random.default_rng(5), 3.0, 3800, 1300, .025, 8, .06, 220)
    s.echo = dict(beats=.75, feedback=.62, tone=2100, spread=.8)
    cycle = "Cm9 | Cm9 | Cm9 | Cm9 | Abmaj7 | Abmaj7 | Fm9 | Gm7"
    for bar in (0, 8, 16, 24, 32):
        s.changes(bar, cycle)
    s.changes(40, "Ebmaj7 | Ebmaj7 | Fm9 | Fm9 | Abmaj7 | Abmaj7 | Gm7 | Gm7 | Ebmaj7 | Ebmaj7 | Fm9 | Fm9 | Dbmaj7 | Dbmaj7 | Gm7 | G7b9")
    for bar in (56, 64, 72):
        s.changes(bar, cycle)
    kick_ = s.track("kick", -19, tight=.001)
    kick_.drum(kick_tight, [*range(4, 40), *range(56, 76)], "X...X...X...X...")
    kick_.drum(kick_tight, range(48, 55), "X...............")
    hats = s.track("hats", -29, pan=.18)
    hats.drum(hat_open, [*range(8, 40), *range(56, 76)], "..x...x...x...x.", velocity=.8)
    hats.drum(hat, [*range(0, 40), *range(52, 80)], "o-.xo-.-o-.xo-x-", velocity=.55)
    claps = s.track("clap", -27, pan=-.1, reverb=.4, echo=.12)
    claps.drum(clap, [*range(16, 40), *range(56, 76)], "....x.......x... ....x.......x..-")
    wood = s.track("percussion", -29, pan=-.45, reverb=.3, echo=.35)
    wood.drum(clave, [*range(12, 40), *range(60, 78)], "...x..x.......x. ...x..x...x.....", velocity=.8)
    wood.drum(conga_mute, [*range(24, 40), *range(56, 76)], "-.o..-.o-.o..-oo", note=64)
    low = s.track("bass", -20, squash=2.5, duck=.45, high=1500)
    one = [(0.75, "r", .5, 1), (1.5, "r", .25, .7), (2.75, "5", .5, .9), (3.5, "7", .4, .9)]
    two = [(0.75, "r", .5, 1), (1.5, "8", .25, .7), (2.25, "7", .5, .9), (3.25, "5", .5, .8)]
    s.bass(low, sub, 8, 32, [one, two], 34)
    s.bass(low, sub, 48, 8, [[(0, "r", 3.5, .8)]], 34)
    s.bass(low, sub, 56, 20, [one, two], 34)
    chop = s.track("stabs", -22, reverb=.45, echo=.6, duck=.35, low=170)
    for bar in [*range(0, 40), *range(56, 80)]:
        stage = bar if bar < 40 else 95 - bar  # the filter opens through the first half and closes through the last
        s.chords(chop, stab, bar, s.harmony[bar][0], [(.75, .3, 1), (2.5, .2, .55)] if bar % 2 == 0 else [(.75, .3, .9), (3.25, .25, .7)], 4, 55, 74, .75,
                 spread=.45, bright=500 + 65 * min(stage, 40), body=.10 + .003 * min(stage, 40))
    air = s.track("pad", -27, reverb=.5, duck=.5, low=200)
    s.chords(air, pad, 16, cycle + "|" + cycle + "|" + cycle, [(0, 99, 1)], 4, 55, 74, .6, bright=800)
    s.chords(air, pad, 40, " | ".join(" ".join(s.harmony[b]) for b in range(40, 56)), [(0, 99, 1)], 4, 55, 75, .9, bright=1300)
    s.chords(air, pad, 56, cycle + "|" + cycle, [(0, 99, 1)], 4, 55, 74, .6, bright=800)
    glass = s.track("glass", -24, pan=.12, reverb=.6, echo=.45)
    glass.melody(vibes, 24, ".:1 G5:1 Eb5:1.5 .:.5 | .:4 | .:1 G5:.5 Bb5:.5 D5:1.5 .:.5 | .:4 | .:1 C5:1 G5:1.5 .:.5 | .:2.5 Eb5:.5 C5:1 | Ab4:1.5 C5:.5 Eb5:2 | D5:3 .:1 |", .7)
    glass.melody(vibes, 32, ".:1 G5:1 Eb5:1.5 .:.5 | .:4 | .:1 G5:.5 Bb5:.5 D6:1.5 .:.5 | .:4 | .:1 C6:1 G5:1.5 .:.5 | .:2.5 Eb5:.5 C5:1 | G5:1.5 F5:.5 Eb5:2 | D5:3 .:1 |", .7)
    glass.melody(vibes, 40, "G5:3 F5:1 | D5:4 | Eb5:3 C5:1 | Ab4:4 | C5:2 Eb5:2 | G5:3 Eb5:1 | F5:2 D5:2 | Bb4:4 | "
                           "G5:3 Bb5:1 | D6:4 | C6:3 Ab5:1 | G5:4 | F5:2 Ab5:2 | C6:3 Ab5:1 | Bb5:2 F5:2 | D5:2 B4:2 |", .75)
    glass.melody(vibes, 64, ".:1 G5:1 Eb5:1.5 .:.5 | .:4 | .:1 G5:.5 Bb5:.5 D5:1.5 .:.5 | .:4 | .:1 C5:1 G5:1.5 .:.5 | .:4 | Ab4:1.5 C5:.5 Eb5:2 | D5:3 .:1 |", .65)
    hush = s.track("swell", -33, reverb=.4, low=500)
    for bar in (15, 39, 55, 71):
        hush.play(lambda r, n, sec, v: fade(hp(noise(r, sec), 1500, 1) * np.linspace(0, 1, count(sec)) ** 3 * v, .01, .02), bar, 0, 60, 4, .8)
    top = s.track("crash", -34, pan=.3, reverb=.5)
    for bar in (16, 24, 40, 56, 64):
        top.play(crash, bar, 0, 60, 4, .8)
    s.fade_out = 5
    return s, ("glass",)


def drydock_version():
    s = Song("Drydock Version", 84, 56, swing=.3, grid=.25, seed=846)
    s.room = spring_ir(np.random.default_rng(9), 2.4)
    s.echo = dict(beats=1.0, feedback=.6, tone=1500, spread=.7)
    a = "Em9 | Em9 | Fmaj7#11 | Em9"
    b = "Am9 | Bm7 | Cmaj7 | D6 | Am9 | Bm7 | Cmaj7 | B7#5"
    s.changes(0, a), s.changes(4, a), s.changes(8, a), s.changes(12, b), s.changes(20, a), s.changes(24, a), s.changes(28, b), s.changes(36, "Cmaj9 | Cmaj9 | Am9 | Am9")
    s.changes(40, a), s.changes(44, a), s.changes(48, a), s.changes(52, "Em9 | Em9 | Em9 | Em9")
    kick_ = s.track("kick", -21, tight=.001)
    main = [*range(4, 36), *range(40, 52)]
    kick_.drum(kick_deep, main, "X...x...X...x... X...x...X...x..o")
    back = s.track("snare", -25, pan=.08, reverb=.4)
    back.drum(rim, main, "....x.......x... ....x..-....x...")
    back.drum(snare, [b_ for b_ in main if b_ % 4 == 3], "............x-oo", velocity=.6)
    hats = s.track("hats", -28.5, pan=.3)
    hats.drum(hat, [*range(2, 36), *range(40, 54)], "..x-..x-..x-..xo", velocity=.8)
    hats.drum(tambourine, [*range(12, 20), *range(28, 36), *range(44, 52)], "....x.......x...", velocity=.5)
    drums = s.track("toms", -28, pan=-.3, reverb=.5, echo=.5)
    for bar in (7, 11, 19, 27, 35, 43, 47):
        for beat, note, v in ((2.5, 55, .7), (2.75, 55, .5), (3, 50, .8), (3.5, 45, .9)):
            drums.play(tom, bar, beat, note, .3, v)
    low = s.track("bass", -20, squash=2.5, high=1300, late=.005)
    hook = ("E2:.5 .:.25 E2:.25 G2:.5 B1:.5 .:.5 D2:.5 E2:1 | .:.5 E2:.5 B2:.5 A2:.5 G2:.5 E2:1 D2:.5 | F2:.5 .:.25 F2:.25 A2:.5 C2:.5 .:.5 E2:.5 F2:1 | "
            "E2:1 .:.5 B1:.5 D2:1 E2:1 |")
    for bar in (4, 8, 20, 24, 40, 44):
        low.melody(sub, bar, hook, .85)
    turn = ("A1:1 .:.5 C2:.5 E2:.5 A1:.5 .:1 | B1:1 .:.5 D2:.5 F#2:.5 B1:.5 .:1 | C2:1 .:.5 E2:.5 G2:.5 C2:.5 .:1 | D2:1 .:.5 F#2:.5 A2:1 D2:1 | "
            "A1:1 .:.5 C2:.5 E2:.5 A1:.5 .:1 | B1:1 .:.5 D2:.5 F#2:.5 B1:.5 .:1 | C2:1 .:.5 E2:.5 G2:.5 C2:.5 .:1 | B1:1.5 D#2:.5 G2:1 A2:1 |")
    low.melody(sub, 12, turn, .85), low.melody(sub, 28, turn, .85)
    low.melody(sub, 36, "C2:4 | .:4 | A1:4 | .:2 B1:2 |", .7)
    low.melody(sub, 48, hook.replace("E2:.5 .:.25 E2:.25", "E2:1", 1), .8)
    low.melody(sub, 52, "E2:3 .:1 | .:4 | E2:4 | .:4 |", .75)
    bubble = s.track("organ", -24.5, pan=-.3, reverb=.25, echo=.2, low=220, high=3600)
    pattern = [(.5, .2, .9), (.75, .15, .45), (1.5, .2, 1), (2.5, .2, .9), (2.75, .15, .45), (3.5, .2, 1)]
    for bar, symbols in ((4, a), (8, a), (12, b), (20, a), (24, a), (28, b), (40, a), (44, a), (48, a)):
        s.chords(bubble, organ, bar, symbols, pattern, 3, 57, 74, .7)
    wire = s.track("guitar", -27, pan=.42, reverb=.5, echo=.55, low=300)
    for bar in (0, 1, 2, 3, 8, 10, 22, 26, 36, 38, 42, 46, 50, 52, 54):
        s.chords(wire, nylon, bar, s.harmony[bar][0], [(1, .4, 1), (1.5, .2, .6)], 4, 59, 79, .8, strum=.03)
    air = s.track("pad", -28, reverb=.4, low=180)
    s.chords(air, pad, 0, a, [(0, 99, 1)], 4, 52, 72, .7, bright=650)
    s.chords(air, pad, 12, b, [(0, 99, 1)], 4, 52, 72, .6, bright=700)
    s.chords(air, pad, 28, b + "| Cmaj9 | Cmaj9 | Am9 | Am9", [(0, 99, 1)], 4, 52, 72, .8, bright=950)
    s.chords(air, pad, 48, "Em9 | Em9 | Fmaj7#11 | Em9 | Em9 | Em9 | Em9 | Em9", [(0, 99, 1)], 4, 52, 72, .6, bright=600)
    lead = s.track("horn", -20.5, pan=.05, reverb=.45, echo=.35)
    theme = ("E5:1.5 C5:.5 A4:1 .:1 | D5:1.5 B4:.5 F#4:1 .:1 | G4:.5 B4:.5 E5:1 G5:1.5 .:.5 | F#5:1 E5:.5 D5:.5 A4:1.5 .:.5 | "
             "E5:1.5 C5:.5 A4:1 .:1 | D5:1.5 F#5:.5 A5:1 .:1 | G5:1 E5:.5 D5:.5 B4:1.5 .:.5 | A4:.5 G4:.5 D#5:3 |")
    lead.melody(flugel, 12, theme, .75), lead.melody(flugel, 28, theme, .85)
    under_ = s.track("low horn", -26, pan=-.2, reverb=.45, echo=.2)
    under_.melody(trombone, 28, "C4:4 | D4:3 .:1 | E4:4 | F#4:3 .:1 | C4:4 | D4:3 .:1 | G4:4 | G4:2 A4:2 |", .5)
    lead.melody(flugel, 20, ".:4 | .:2 B4:.5 D5:.5 E5:1 | C5:2 B4:1 A4:1 | B4:3 .:1 | .:4 | .:2 G5:.5 F#5:.5 D5:1 | E5:2 C5:1 B4:1 | E4:3 .:1 |", .65)
    lead.melody(flugel, 36, "D5:3 B4:1 | G4:4 | C5:3 B4:1 | E5:4 |", .65)
    lead.melody(flugel, 44, ".:4 | .:2 B4:.5 D5:.5 E5:1 | C5:2 B4:1 A4:1 | B4:3 .:1 |", .6)
    s.fade_out = 6
    return s, ("horn", "low horn")
