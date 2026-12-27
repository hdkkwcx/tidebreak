"""Four records that never were on the radio: pressed on the island, sold at Cinder Street Vinyl or found."""
import numpy as np

import dsp
from dsp import *
from .band import Song
from .instruments import *

TITLES = {"cinder_street_at_four": "Cinder Street at Four", "marits_waltz": "Marit's Waltz", "eleven_minutes_late": "Eleven Minutes Late",
          "the_test_pressing": "The Test Pressing"}


def _room(seed, seconds=2.0):
    return room_ir(np.random.default_rng(seed), seconds, 3800, 1300, .03, 8, .08, 180)


def cinder_street_at_four():
    """A trio after closing time: piano, bass, brushes, and a horn that has stayed behind."""
    s = Song("Cinder Street at Four", 88, 28, swing=.40, grid=.5, seed=216)
    s.room = _room(216, 2.4)
    a = "Fm9 | Dbmaj7 | Bbm9 | C7b9 | Fm9 | Dbmaj7 | Gm7b5 C7b9 | Fm9"
    b = "Bbm9 | Eb9sus | Abmaj9 | Dbmaj7 | Gm7b5 | C7b9 | Fm9 | Fm9"
    for bar, symbols in ((0, "Fm9 | Dbmaj7"), (2, a), (10, b), (18, a), (26, "Dbmaj7 | Fm9")):
        s.changes(bar, symbols)
    keys = s.track("piano", -20, reverb=.3, high=7000)
    for bar, symbols in ((2, a), (10, b), (18, a)):
        s.chords(keys, felt, bar, symbols, lambda span: [(0, 1.8, 1), (2.5, .9, .6)] if span == 4 else [(0, 1.7, .9)], 4, 53, 72, .55, strum=.012)
    s.chords(keys, felt, 0, "Fm9 | Dbmaj7", [(0, 3.8, 1)], 4, 53, 72, .5, strum=.03)
    s.chords(keys, felt, 26, "Dbmaj7 | Fm9", [(0, 3.8, 1)], 4, 53, 72, .45, strum=.05)
    low = s.track("bass", -19.5, reverb=.08, late=.008)
    walk = [(0, "r", .95, 1), (1, "3", .95, .8), (2, "5", .95, .9), (3, "a", .95, .8)]
    two = [(0, "r", 1.9, 1), (2, "5", 1.8, .85)]
    s.bass(low, upright, 2, 8, [two, two], 36)
    s.bass(low, upright, 10, 16, [walk, walk], 36)
    s.bass(low, upright, 26, 2, [[(0, "r", 3.7, .8)]], 36)
    brush = s.track("brushes", -29, pan=.15, reverb=.15)
    for bar in range(2, 26):
        for beat in range(4):
            brush.play(brush_sweep, bar, beat, 60, .95, .7 if beat % 2 else .5, side=.2 if beat % 2 else -.15)
    brush.drum(brush_tap, range(10, 26), "..x...x.", step=.5, velocity=.5)
    horn = s.track("horn", -18.5, pan=-.1, reverb=.45)
    theme = ("C5:1.5 Ab4:.5 G4:1 F4:1 | Ab4:3 .:1 | .:.5 Db5:.5 C5:.5 Bb4:.5 F4:2 | E4:1.5 G4:.5 Bb4:1.5 .:.5 | "
             "C5:1.5 Eb5:.5 C5:1 Ab4:1 | F4:2.5 Ab4:.5 C5:1 | Bb4:1 G4:1 E4:1 Db4:1 | C4:3 .:1 |")
    horn.melody(muted, 2, theme, .62)
    horn.melody(muted, 18, theme, .66)
    keys.melody(felt, 10, "Db5:1 F5:1 Ab5:1.5 F5:.5 | Eb5:2 Db5:1 Bb4:1 | C5:1 Eb5:1 G5:1.5 Eb5:.5 | F5:3 .:1 | "
                          "Bb5:1 Ab5:.5 F5:.5 Db5:2 | E5:1 G5:1 Bb5:1.5 G5:.5 | Ab5:1.5 G5:.5 C5:2 | .:4 |", .66)
    return s, ("horn",)


def marits_waltz():
    """For one guitar and a vibraphone, in three. It was written in a lighthouse, by somebody with time."""
    s = Song("Marit's Waltz", 104, 40, beats=3, seed=31)
    s.room = _room(31, 2.8)
    a = "Gmaj7 | Em9 | Cmaj7 | D9sus | Gmaj7 | Bm7 | Cmaj7 | D9sus"
    b = "Em9 | Bm7 | Cmaj7 | Gmaj7 | Am9 | Bm7 | Cmaj7 | D9sus"
    parts = ((0, a), (8, a), (16, b), (24, a), (32, "Cmaj7 | Bm7 | Am9 | D9sus | Gmaj7 | Em9 | Gmaj7 | Gmaj7"))
    for bar, symbols in parts:
        s.changes(bar, symbols)
    strings = s.track("guitar", -19, pan=-.15, reverb=.3)
    for bar, symbols in parts:
        s.chords(strings, nylon, bar, symbols, [(1, .9, .7), (2, .9, .6)], 3, 55, 72, .6, strum=.012)
    low = s.track("low strings", -21, pan=-.1, reverb=.2)
    s.bass(low, nylon, 0, 38, [[(0, "r", 2.6, 1)], [(0, "5", 2.6, .85)]], 43)
    s.bass(low, nylon, 38, 2, [[(0, "r", 2.9, .7)]], 43)
    lead = s.track("vibraphone", -19, pan=.15, reverb=.5)
    theme = ("B4:1 D5:1 F#5:1 | G5:2 F#5:1 | E5:1 G5:1 B5:1 | A5:2 .:1 | B5:1 A5:1 F#5:1 | D5:2 F#5:1 | E5:1 D5:1 B4:1 | A4:2 .:1 |")
    lead.melody(vibes, 8, theme, .62)
    lead.melody(vibes, 16, "G5:2 F#5:1 | D5:2 .:1 | E5:1 G5:1 B5:1 | D5:2 .:1 | C5:1 E5:1 G5:1 | F#5:2 D5:1 | E5:1 G5:1 B5:1 | A5:2 .:1 |", .66)
    lead.melody(vibes, 24, theme, .66)
    lead.melody(vibes, 32, "B5:2 G5:1 | F#5:2 D5:1 | E5:1 C5:1 A4:1 | G4:2 A4:1 | B4:2 D5:1 | G5:2 .:1 | B5:3 | .:3 |", .55)
    air = s.track("air", -33, reverb=.6, low=220)
    s.chords(air, glass_pad, 16, b, [(0, 99, 1)], 3, 60, 76, .5)
    return s, ("vibraphone",)


def eleven_minutes_late():
    """Marimba, tuba and a good many small drums. For the noon ferry, which has never been on time."""
    s = Song("Eleven Minutes Late", 116, 36, swing=.08, grid=.25, seed=11)
    s.room = _room(11, 1.4)
    a = "C6 | C6 | F6 | G7 | C6 | Am7 | Dm7 G7 | C6"
    b = "F6 | F6 | C6 | C6 | D9 | D9 | G7 | G7"
    parts = ((0, "C6 | C6 | C6 | C6"), (4, a), (12, a), (20, b), (28, a))
    for bar, symbols in parts:
        s.changes(bar, symbols)
    low = s.track("tuba", -20, reverb=.12)
    s.bass(low, tuba, 4, 32, [[(0, "r", .9, 1), (2, "5", .9, .9), (3.5, "a", .4, .6)]], 36)
    strum_ = s.track("guitar", -24, pan=-.3, reverb=.15)
    for bar, symbols in parts:
        s.chords(strum_, nylon, bar, symbols, [(.5, .3, .8), (1.5, .3, 1), (2.5, .3, .8), (3.5, .3, 1)], 3, 60, 76, .65, strum=.008)
    skins = s.track("conga", -25, pan=.3, reverb=.15)
    skins.drum(conga, range(0, 35), "x..x..x...x.x...", note=57)
    skins.drum(conga_slap, range(2, 35), "....x.......x..x", note=60, velocity=.7)
    small = s.track("small things", -30, pan=-.2)
    small.drum(shaker, range(2, 35), "x-o-x-o-x-o-x-o-")
    small.drum(clave, range(4, 35), "x..x..x...x.x...", velocity=.6)
    lead = s.track("marimba", -18, pan=.05, reverb=.25)
    theme = ("E5:.5 G5:.5 A5:.5 G5:1 E5:.5 C5:1 | E5:.5 G5:.5 A5:.5 C6:1 A5:.5 G5:1 | A5:.5 F5:.5 D5:.5 F5:1 A5:.5 C6:1 | B5:.5 G5:.5 F5:.5 D5:1 .:1.5 | "
             "E5:.5 G5:.5 A5:.5 G5:1 E5:.5 C5:1 | A4:.5 C5:.5 E5:.5 G5:1 E5:.5 C5:1 | D5:.5 F5:.5 A5:1 B4:.5 D5:.5 F5:1 | E5:.5 C5:1 C5:.5 .:2 |")
    for bar in (4, 12, 28):
        lead.melody(marimba, bar, theme, .75 if bar != 12 else .62)
    lead.melody(marimba, 20, "C6:1.5 A5:.5 F5:1 A5:1 | C6:.5 D6:.5 C6:.5 A5:.5 F5:2 | G5:1.5 E5:.5 C5:1 E5:1 | G5:.5 A5:.5 G5:.5 E5:.5 C5:2 | "
                             "F#5:1.5 A5:.5 C6:1 A5:1 | F#5:.5 E5:.5 D5:3 | G5:.5 B5:.5 D6:1 B5:1 G5:1 | F5:.5 D5:.5 B4:1 G4:2 |", .72)
    answer = s.track("trumpet", -21, pan=-.15, reverb=.3)
    answer.melody(muted, 12, ".:4 | .:2 C5:.5 E5:.5 G5:1 | .:4 | .:2 D5:.5 F5:.5 G5:1 | .:4 | .:2 C5:.5 E5:.5 A5:1 | .:4 | E5:.5 C5:.5 .:3 |", .6)
    return s, ("marimba",)


def the_test_pressing():
    """A piano, alone, trying something out. It stops in the middle of a bar, where somebody must have come in."""
    s = Song("The Test Pressing", 63, 19, seed=1919, tail=3.0)
    s.room = _room(19, 1.8)
    a = "Dmaj9 | Bm9 | Gmaj7 | A9sus"
    parts = ((0, a), (4, a), (8, "F#m7 | Bm9 | Em9 | A9sus"), (12, a), (16, "Gmaj7 | F#m7 | Em9"))
    for bar, symbols in parts:
        s.changes(bar, symbols)
    left = s.track("left hand", -21, pan=-.1, reverb=.35)
    for bar, symbols in parts:
        s.chords(left, felt, bar, symbols, [(0, 1.9, 1), (2, 1.8, .7)], 3, 48, 66, .45, strum=.05)
    right = s.track("right hand", -19, pan=.1, reverb=.4)
    right.melody(felt, 2, ".:2 B4:1 D5:1 | E5:3 .:1 |", .5)
    right.melody(felt, 4, "F#5:2 E5:1 C#5:1 | D5:3 .:1 | B4:1 D5:1 F#5:1.5 E5:.5 | E5:3 .:1 | A5:2 F#5:1 E5:1 | D5:2 C#5:1 B4:1 | G4:1 B4:1 D5:1 F#5:1 | E5:3 .:1 | "
                          "F#5:2 E5:1 C#5:1 | D5:2 F#5:1 A5:1 | B5:2 A5:1 F#5:1 | E5:3 .:1 | D5:1 F#5:1 B5:2 | A5:2 F#5:1 E5:1 | G5:1 F#5:.5 .:2.5 |", .56)
    return s, ("right hand",)


def off_the_groove(x):
    """What a needle adds: a little less at both ends, a breath of noise, and ticks that come round with the record."""
    r = np.random.default_rng(len(x))
    n = len(x)
    seconds = n / dsp.SR
    x = np.stack([lp(hp(c, 45, 1), 11000, 1) for c in x.T], axis=1) if x.ndim == 2 else lp(hp(x, 45, 1), 11000, 1)
    dust = lp(hp(r.standard_normal(n), 300, 1), 6000, 1) * 0.0016
    for _ in range(int(seconds * 5)):
        at = int(r.uniform(0, n - 400))
        dust[at:at + 60] += r.uniform(-1, 1) * 0.03 * np.exp(-np.arange(60) / r.uniform(3, 12))
    turn = 60 / 33.3
    for k in range(int(seconds / turn) - 1):  # one scratch, once a turn, for a third of the side
        if k * 3 < seconds / turn:
            at = int((k * turn + 0.4) * dsp.SR)
            dust[at:at + 90] += 0.035 * np.exp(-np.arange(90) / 9.0)
    return x + (dust[:, None] if x.ndim == 2 else dust)


PIECES = [cinder_street_at_four, marits_waltz, eleven_minutes_late, the_test_pressing]
