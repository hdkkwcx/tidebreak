"""Radio Capstan: dance music for a quay: a street brass band with a deep percussion section."""
import numpy as np

from dsp import *
from .band import Song, under
from .instruments import *

HORNS = (trumpet, trumpet, trombone)
SIDES = (-.12, .42, -.45)


def twelve_crates():
    s = Song("Twelve Crates", 124, 80, swing=.12, grid=.25, seed=124)
    s.room = room_ir(np.random.default_rng(11), 1.3, 5200, 2000, .014, 12, .06, 220)
    verse = "Gm | Cm7 | D7 | Gm | Gm | Ebmaj7 | Cm7 D7 | Gm"
    chorus = "Bb | F7 | Gm | D7 | Eb | Bb/F | Cm7 F7 | Bb"
    turn = "Bb | F7 | Gm | D7 | Eb | Bb/F | Cm7 D7 | Gm"
    vamp = "Gm | Gm | Cm7 | D7"
    plan = [(0, vamp), (4, vamp), (8, verse), (16, verse), (24, chorus), (32, turn), (40, "Gm | Gm | Gm | Gm | Gm | Gm | Cm7 | D7"),
            (48, verse), (56, verse), (64, chorus), (72, turn)]
    for bar, symbols in plan:
        s.changes(bar, symbols)
    everyone = [*range(4, 40), *range(48, 79)]
    kick_ = s.track("kick", -22, tight=.002)
    kick_.drum(kick_tight, everyone, "X.....x...X..... X.....x...X...o.")
    deep = s.track("big drum", -22, pan=-.05, reverb=.2)
    deep.drum(big_drum, range(0, 79), "....x.......X... ....x.......X.o.", note=33)
    snare_ = s.track("snare", -25, pan=.12, reverb=.25)
    snare_.drum(snare, everyone, "-..x-.-x-..x-.xo -..x-.-x--.x-xoo", velocity=.75)
    skins = s.track("congas", -24, pan=.38, reverb=.2)
    skins.drum(conga, range(0, 79), "......x.......xx ......x...o...xx", note=54)
    skins.drum(conga_slap, range(0, 79), "....x.......x... ....x..o....x...", note=57)
    skins.drum(conga_mute, range(0, 79), "o.-...-.o.-..-.. o.-...-.o.-.-...", note=59)
    rail = s.track("timbales", -28, pan=-.42, reverb=.25)
    rail.drum(timbale, range(40, 48), "x..x..x.x.x..xx. ..x.xx..x.x.xxxx", note=67)
    rail.drum(timbale, [7, 15, 23, 31, 39, 55, 63, 71, 78], "........x.xxo.xX", note=65)
    iron = s.track("bells", -30, pan=-.3, reverb=.15)
    iron.drum(cowbell, [*range(24, 48), *range(64, 79)], "x.o.x.oox.o.xo.o", velocity=.8)
    iron.drum(clave, [*range(0, 24), *range(48, 64)], "x..x...x..x.x... ..x...x.x..x..x.", velocity=.8)
    rasp = s.track("scraper", -33, pan=.5)
    rasp.drum(scraper, range(2, 79), "x...o.o.x...o.o.", step=.25, velocity=.7)
    top = s.track("crash", -31, pan=.35, reverb=.3)
    for bar in (8, 24, 32, 48, 64, 72):
        top.play(crash, bar, 0, 60, 4, .8)
    low = s.track("tuba", -19.5, reverb=.1, squash=2.5, high=2600)
    walk = [(0, "r", .9, 1), (1.5, "5-", .45, .85), (2.5, "r", .45, .8), (3, "5", .7, .9)]
    push = [(0, "r", .9, 1), (1.5, "3", .45, .85), (2.5, "5", .45, .8), (3.5, "a", .45, .95)]
    s.bass(low, tuba, 4, 36, [walk, push], 38)
    s.bass(low, tuba, 46, 33, [push, walk], 38)
    chop = s.track("guitar", -28, pan=.55, reverb=.15, low=250)
    chops = lambda span: [(b, .18, w) for b, w in ((.5, .8), (1.25, .6), (1.5, 1), (2.5, .8), (3.25, .6), (3.5, 1)) if b < span]
    for bar, symbols in plan[1:6] + plan[7:]:
        s.chords(chop, nylon, bar, symbols, chops, 4, 58, 77, .8, strum=.012)
    keys = s.track("marimba", -27, pan=-.5, reverb=.25)
    for bar in [*range(8, 40), *range(48, 79)]:
        for i, (beat, step) in enumerate(((0, 1), (.75, 2), (1.5, 3), (2.25, 1), (3, 2), (3.5, 4))):
            from_top = 82 if bar % 2 else 79
            keys.play(marimba, bar, beat, under_note(s, bar, beat, from_top, step), .4, .7)

    riff = "G4!:.5 .:.25 G4:.25 Bb4:.5 D5:.5 .:.5 C5:.5 Bb4:.5 A4:.5 | G4:1 .:3 | G4!:.5 .:.25 G4:.25 Bb4:.5 Eb5:.5 .:.5 D5:.5 C5:.5 Bb4:.5 | A4:.5 F#4:.5 D4:1 .:2 |"
    block = s.track("horns", -18, reverb=.25, squash=1.8)
    block.section(HORNS, 4, riff, .8, SIDES)
    tune = s.track("trumpet", -17.5, pan=-.08, reverb=.28)
    first = ("D5:1.5 C5:.25 Bb4:.25 C5:.5 D5:.5 G4:1 | .:.5 Eb5:.5 G5:.5 Eb5:.5 C5:1 Bb4:1 | A4:.75 C5:.75 D5:.5 F#5:1.5 .:.5 | G5:.5 D5:.5 Bb4:1 G4:1 .:1 | "
             "D5:1.5 C5:.25 Bb4:.25 D5:.5 F5:.5 G5:1 | .:.5 G5:.5 Bb5:.5 G5:.5 F5:.5 Eb5:.5 D5:1 | C5:.75 Eb5:.75 G5:.5 F#5:.5 Eb5:.5 D5:.5 C5:.5 | Bb4:.5 A4:.5 G4:2 .:1 |")
    tune.melody(trumpet, 8, first, .8)
    tune.melody(trumpet, 16, first, .85)
    answer = s.track("low brass", -22, pan=.3, reverb=.25)
    answer.melody(trombone, 16, "G3:2 Bb3:1 D4:1 | Eb4:2 C4:2 | F#3:1 A3:1 C4:1 D4:1 | Bb3:3 .:1 | G3:2 Bb3:1 D4:1 | Eb4:2 D4:1 Bb3:1 | C4:2 A3:1 F#3:1 | G3:3 .:1 |", .7)
    hook = ("F5!:.75 D5:.75 Bb4:.5 D5:1 F5:1 | Eb5:.75 C5:.75 A4:.5 F4:1 .:1 | Bb5!:.75 G5:.75 D5:.5 G5:1 Bb5:1 | A5:.5 F#5:.5 D5:1 C5:.5 D5:.5 .:1 | "
            "G5!:.75 Eb5:.75 Bb4:.5 Eb5:1 G5:1 | F5:.75 D5:.75 Bb4:.5 F4:1 .:1 | Eb5:.5 G5:.5 F5:.5 Eb5:.5 C5:.5 A4:.5 C5:.5 Eb5:.5 | D5:.5 C5:.5 Bb4:2 .:1 |")
    last = hook[:hook.index("Eb5:.5 G5:.5 F5:.5")] + "Eb5:.5 G5:.5 F5:.5 Eb5:.5 D5:.5 F#5:.5 A5:.5 C6:.5 | Bb5:.5 A5:.5 G5:2 .:1 |"
    for bar, text in ((24, hook), (32, last), (64, hook), (72, last)):
        block.section(HORNS, bar, text, .9, SIDES)
    baritone_ = s.track("baritone", -23, pan=-.3, reverb=.2)
    pump = "G2!:.5 .:.5 G2:.25 .:.25 Bb2:.5 .:.5 D3:.5 C3:.5 Bb2:.5 | "
    baritone_.melody(baritone, 40, pump * 6 + "C3!:.5 .:.5 C3:.25 .:.25 Eb3:.5 .:.5 G3:.5 F3:.5 Eb3:.5 | D3!:.5 .:.5 D3:.5 F#3:.5 A3:.5 C4:.5 A3:.5 F#3:.5 |", .85)
    solo = s.track("trombone", -18, pan=.1, reverb=.28)
    solo.melody(trombone, 48, ".:.5 D4:.5 G4:1 Bb4:.5 A4:.5 G4:1 | Eb4:.5 G4:.5 C5:1.5 Bb4:.5 G4:1 | F#4:1 A4:.5 C5:.5 D5:1.5 .:.5 | .:.5 Bb4:.5 G4:.5 D4:.5 G4:2 | "
                             ".:.5 D5:.5 D5:.5 C5:.5 Bb4:.5 A4:.5 G4:1 | Bb4:1.5 G4:.5 Eb4:1 D4:1 | Eb4:.5 G4:.5 Bb4:.5 C5:.5 A4:.5 F#4:.5 D4:1 | G4:3 .:1 |", .85)
    tune.melody(trumpet, 56, first, .8)
    solo.melody(trombone, 56, "G4:2.5 .:1.5 | C4:1 Eb4:1 G4:2 | D4:3 .:1 | .:.5 D4:.5 G4:.5 Bb4:.5 D5:2 | G4:2.5 .:1.5 | G4:1 Bb4:1 D5:2 | C5:2 A4:2 | G4:3 .:1 |", .6)
    finish = s.track("ending", -20, reverb=.3)
    s.harmony[79] = ["Gm"]
    finish.section(HORNS, 79, "G5!:.5 .:3.5 |", 1.0, SIDES)
    finish.play(tuba, 79, 0, 31, .5, 1.0), finish.play(big_drum, 79, 0, 33, 1, 1.0), finish.play(crash, 79, 0, 60, 4, .9)
    return s, ("horns", "trumpet", "low brass", "trombone", "baritone")


def under_note(s, bar, beat, top, step):
    return under(top, s.chord_at(bar, beat), step)


def rope_and_salt():
    """A long-striding shuffle, half procession and half dance."""
    s = Song("Rope and Salt", 98, 62, swing=.5, grid=.5, seed=98)
    s.room = room_ir(np.random.default_rng(13), 1.9, 4200, 1500, .02, 12, .08, 200)
    a = "C | Bb F | C | Gm7 | C | Bb F | Ab Bb | C"
    b = "F | F | C/E | C | Dm7 | F | G9sus | G9sus"
    c = "Am7 | Em7 | F | C | Am7 | Em7 | Ab | Bb"
    plan = [(0, "C | C | C | C"), (4, a), (12, a), (20, b), (28, a), (36, c), (44, b), (52, a), (60, "C | C")]
    for bar, symbols in plan:
        s.changes(bar, symbols)
    steady = range(2, 60)
    deep = s.track("kick", -20, reverb=.15)
    deep.drum(big_drum, range(0, 60), "X...x..o X...x.oo", note=31, step=.5)
    snare_ = s.track("snare", -25, pan=.1, reverb=.35)
    snare_.drum(snare, steady, "o-X-o-Xo o-X-ooXo", step=.5, velocity=.7)
    hands = s.track("claps", -27, pan=-.25, reverb=.4)
    hands.drum(clap, [*range(12, 36), *range(44, 60)], "..x...x.", step=.5, velocity=.8)
    small = s.track("tambourine", -31, pan=.45, reverb=.2)
    small.drum(tambourine, [*range(4, 36), *range(44, 60)], "x-xox-xo", step=.5, velocity=.7)
    hats = s.track("ride", -32, pan=-.4)
    hats.drum(ride, [*range(20, 28), *range(36, 52)], "x.xox.xo", step=.5, velocity=.6)
    skins = s.track("toms", -27, pan=-.3, reverb=.35)
    for bar in (3, 11, 19, 27, 35, 43, 51):
        for beat, note, v in ((2, 57, .7), (2.5, 57, .5), (3, 52, .8), (3.5, 47, .95)):
            skins.play(tom, bar, beat, note, .4, v)
    low = s.track("tuba", -19, squash=2.4, high=2400, reverb=.12)
    stride = [(0, "r", 1.3, 1), (1.5, "r", .4, .7), (2, "5-", 1.3, .9), (3.5, "a", .4, .8)]
    second = [(0, "r", 1.3, 1), (1.5, "3", .4, .7), (2, "5", 1.0, .9), (3, "3", .4, .7), (3.5, "a", .4, .8)]
    s.bass(low, tuba, 2, 58, [stride, second], 36)
    keys = s.track("guitar", -26, pan=.4, reverb=.2, low=200)
    for bar, symbols in plan[1:8]:
        s.chords(keys, nylon, bar, symbols, lambda span: [(k + .5, .35, 1) for k in range(int(span))], 4, 55, 74, .75, strum=.014)
    glow = s.track("pad", -30, reverb=.4, low=200)
    s.chords(glow, organ, 36, c, [(0, 99, 1)], 4, 53, 72, .6)
    choir = s.track("horns", -18.5, reverb=.35, squash=1.8)
    parts = (trumpet, flugel, trombone, trombone)
    where = (-.1, .35, -.4, .2)
    march = ("C5!:1.5 D5:.5 E5:1 G5:1 | F5:1 D5:1 C5:1 A4:1 | G4:1.5 A4:.5 C5:1 E5:1 | D5:3 .:1 | "
             "C5!:1.5 D5:.5 E5:1 G5:1 | F5:1 D5:1 A5:1 F5:1 | Eb5:1 C5:1 D5:1 F5:1 | E5:3 .:1 |")
    lead = s.track("trumpet", -18, pan=-.05, reverb=.35)
    lead.melody(flugel, 4, march, .8)
    choir.section(parts, 12, march, .8, where)
    lift = ("A4:1 C5:.5 F5:1.5 E5:.5 C5:.5 | A4:3 .:1 | G4:1 C5:.5 E5:1.5 D5:.5 C5:.5 | G4:3 .:1 | "
            "F5:1 E5:.5 D5:1.5 A4:1 | C5:1.5 A4:.5 F4:1 A4:1 | D5:1 F5:1 G5:1.5 F5:.5 | D5:2 .:2 |")
    lead.melody(trumpet, 20, lift, .8)
    choir.section(parts, 28, march, .85, where)
    low_song = s.track("trombone", -18.5, pan=.12, reverb=.4)
    low_song.melody(trombone, 36, "E4:2 C4:1 A3:1 | G4:2 B3:1 D4:1 | C4:1.5 A3:.5 F4:1 E4:1 | G3:3 .:1 | E4:2 C4:1 A3:1 | G4:2 B4:1 G4:1 | C5:2 Ab4:1 Eb4:1 | F4:2 D4:1 .:1 |", .8)
    small_answer = s.track("answer", -23, pan=-.35, reverb=.4)
    small_answer.melody(muted, 36, ".:2.5 A4:.5 C5:1 | .:2.5 G4:.5 B4:1 | .:2.5 A4:.5 C5:1 | .:2 E5:.5 D5:.5 C5:1 | .:2.5 A4:.5 E5:1 | .:2.5 B4:.5 G5:1 | .:2 Eb5:1 C5:1 | .:2 F5:1 D5:1 |", .7)
    lead.melody(trumpet, 44, lift, .85)
    low_song.melody(trombone, 44, "F3:2 A3:2 | C4:3 .:1 | E3:2 G3:2 | C4:3 .:1 | D4:2 F4:2 | A3:3 .:1 | G3:2 C4:2 | F4:2 .:2 |", .6)
    choir.section(parts, 52, march, .95, where)
    choir.section(parts, 60, "E5!:1 G5:1 C6:2 | .:4 |", .95, where)
    lead.play(tuba, 60, 0, 36, 3.5, .8), deep.play(big_drum, 60, 0, 31, 1, 1.0), hats.play(crash, 60, 0, 60, 4, .9)
    return s, ("horns", "trumpet", "trombone", "answer")


def ferry_at_noon():
    s = Song("Ferry at Noon", 134, 86, swing=.08, grid=.25, seed=134)
    s.room = room_ir(np.random.default_rng(17), 1.2, 6000, 2200, .012, 12, .05, 240)
    a = "F | F | Bb | C7 | F | Dm7 | Gm7 C7 | F"
    b = "Bb | C | Am7 | Dm7 | Bb | C | F | F7"
    up = lambda text: " ".join(_raise(t) for t in text.split())
    ga, gb = up(a), up(b)
    plan = [(0, "F | F | Bb | C7"), (4, "F | F | Bb | C7"), (8, a), (16, a), (24, b), (32, a), (40, "Dm7 | Dm7 | Gm7 | Gm7 | Dm7 | Dm7 | Bb | C7"),
            (48, b), (56, "F | F | Bb | D7"), (60, ga), (68, gb), (76, ga), (84, "G | G")]
    for bar, symbols in plan:
        s.changes(bar, symbols)
    band_ = [*range(8, 40), *range(48, 84)]
    kick_ = s.track("kick", -21.5, tight=.002)
    kick_.drum(kick_tight, [*range(4, 40), *range(48, 84)], "X...x...X...x... X...x...X...x.o.")
    deep = s.track("big drum", -24, reverb=.2)
    deep.drum(big_drum, [*range(4, 84)], "......x.....X...", note=35)
    snare_ = s.track("snare", -26, pan=.1, reverb=.25)
    snare_.drum(snare, band_, "...x..x....x..x. ...x..x....x.xoo", velocity=.75)
    snare_.drum(rim, range(40, 48), "...x..x....x..x.", velocity=.75)
    small = s.track("shaker", -31, pan=-.4)
    small.drum(shaker, range(2, 84), "x-o-x-o-x-o-x-o-")
    skins = s.track("congas", -25, pan=.4, reverb=.2)
    skins.drum(conga, range(4, 84), "..x...xx..x...x.", note=57)
    skins.drum(conga_slap, range(4, 84), "x.......x....x..", note=60, velocity=.7)
    iron = s.track("bells", -31, pan=-.25)
    iron.drum(cowbell, [*range(24, 32), *range(48, 56), *range(68, 84)], "x..x..x.x..x..x.", velocity=.75)
    fills = s.track("timbales", -28, pan=-.45, reverb=.3)
    fills.drum(timbale, [7, 15, 23, 31, 39, 47, 55, 59, 67, 75, 83], "....x.x.xx.xo.xX", note=69)
    top = s.track("crash", -31, pan=.3, reverb=.3)
    for bar in (8, 24, 32, 48, 60, 68, 76):
        top.play(crash, bar, 0, 60, 4, .8)
    low = s.track("tuba", -19.5, squash=2.4, high=2600, reverb=.1)
    hop = [(0, "r", .7, 1), (1.5, "5-", .4, .85), (2, "r", .4, .9), (3, "3", .4, .8), (3.5, "5", .4, .85)]
    leap = [(0, "r", .7, 1), (1.5, "8", .4, .8), (2, "5", .4, .9), (3, "3", .4, .8), (3.5, "a", .4, .9)]
    s.bass(low, tuba, 4, 80, [hop, leap], 38)
    wood = s.track("marimba", -23.5, pan=-.3, reverb=.25)
    figure = ((0, 1), (.5, 3), (.75, 2), (1.5, 1), (2, 3), (2.5, 2), (3.25, 1), (3.5, 2))
    for bar in [*range(0, 24), *range(32, 48), *range(56, 68), *range(76, 84)]:
        for k, (beat, step) in enumerate(figure):
            wood.play(marimba, bar, beat, under_note(s, bar, beat, 86 if bar < 60 else 88, step), .4, .75 if k % 3 == 0 else .55)
    chop = s.track("guitar", -26, pan=.5, reverb=.15, low=250)
    for bar, symbols in plan[2:12]:
        s.chords(chop, nylon, bar, symbols, lambda span: [(b_, .16, w) for b_, w in ((.5, 1), (1.5, .9), (1.75, .5), (2.5, 1), (3.5, .9), (3.75, .5)) if b_ < span], 4, 58, 77, .8, strum=.01)
    tune = s.track("trumpet", -18, pan=-.08, reverb=.28)
    one = ("C5:.5 .:.25 C5:.25 D5:.5 F5:1 A5:.5 G5:.5 F5:.5 | .:.5 C5:.5 D5:.5 F5:.5 D5:1 C5:1 | D5:.5 .:.25 D5:.25 F5:.5 Bb5:1 A5:.5 F5:.5 D5:.5 | C5:1.5 E5:.5 G5:1.5 .:.5 | "
           "C5:.5 .:.25 C5:.25 D5:.5 F5:1 A5:.5 G5:.5 F5:.5 | .:.5 A5:.5 C6:.5 A5:.5 F5:1 D5:1 | Bb4:.5 D5:.5 G5:.5 F5:.5 E5:.5 D5:.5 C5:.5 E5:.5 | F5:2.5 .:1.5 |")
    tune.melody(trumpet, 8, one, .8)
    block = s.track("horns", -18, reverb=.26, squash=1.8)
    block.section(HORNS, 16, one, .8, SIDES)
    two = ("D5!:.75 F5:.75 Bb5:.5 A5:1 F5:1 | E5:.75 G5:.75 C6:.5 G5:1.5 .:.5 | C6!:.75 A5:.75 E5:.5 G5:1 E5:1 | F5:.5 D5:.5 A4:1 D5:1 .:1 | "
           "D5!:.75 F5:.75 Bb5:.5 A5:1 F5:1 | E5:.75 G5:.75 C6:.5 G5:1.5 .:.5 | A5:.5 G5:.5 F5:.5 C5:.5 A4:1 C5:1 | F5:1 Eb5:1 C5:1 .:1 |")
    block.section(HORNS, 24, two, .88, SIDES)
    answer = s.track("trombone", -20, pan=.2, reverb=.28)
    answer.melody(trombone, 24, "Bb3:1 D4:1 F4:1 .:1 | C4:1 E4:1 G4:1 .:1 | A3:1 C4:1 E4:1 .:1 | D4:1 F4:1 A4:1 .:1 | Bb3:1 D4:1 F4:1 .:1 | C4:1 E4:1 G4:1 .:1 | F4:2 C4:1 A3:1 | Eb4:2 C4:1 .:1 |", .65)
    tune.melody(trumpet, 32, one, .85)
    low_song = "D4:1.5 F4:.5 A4:1.5 .:.5 | .:.5 C5:.5 A4:.5 F4:.5 D4:2 | G4:1.5 Bb4:.5 D5:1.5 .:.5 | .:.5 C5:.5 Bb4:.5 G4:.5 F4:2 | "
    answer.melody(trombone, 40, low_song + "D4:1.5 F4:.5 A4:1.5 .:.5 | .:.5 A4:.5 C5:.5 D5:.5 F4:2 | Bb3:1 D4:1 F4:1 Bb4:1 | G4:1.5 E4:.5 C4:1 .:1 |", .8)
    block.section(HORNS, 48, two, .9, SIDES)
    tune.melody(trumpet, 60, one, .85, shift=2)
    block.section(HORNS, 68, two, .95, SIDES, shift=2)
    block.section(HORNS, 76, one, .95, SIDES, shift=2)
    block.section(HORNS, 84, "B5!:.5 .:.5 D6!:.5 .:2.5 | .:4 |", 1.0, SIDES)
    low.play(tuba, 84, 0, 43, .4, 1), low.play(tuba, 84, 1, 31, .5, 1), top.play(crash, 84, 1, 60, 4, .9), deep.play(big_drum, 84, 1, 35, 1, 1)
    return s, ("horns", "trumpet", "trombone")


def _raise(token):
    """Moves a chord symbol up a whole step."""
    steps = {"F": "G", "Bb": "C", "C": "D", "D": "E", "G": "A", "A": "B"}
    if token == "|":
        return token
    root = token[:2] if token[1:2] == "b" else token[:1]
    return steps[root] + token[len(root):]
