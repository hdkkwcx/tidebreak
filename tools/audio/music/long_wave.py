"""Skelmar Long Wave: the island's own station, silent for years, one programme to a mast. Eight pieces of music, four made of
sounds, and a closing piece for when all twelve masts work. It comes over a tired transmitter, so nothing is bright or wide."""
import math

import numpy as np

from dsp import *
from .band import Song, near, parse_chord, spring_ir, voicing
from .instruments import *

CALL = ((0, "D5"), (.5, "A5"), (1, "F#5"), (2, "E5"), (2.5, "A4"))  # beats and notes of the station's call sign


def on_the_air(x, seed=1):
    """What a long-wave transmitter and a mast in the wind do to a programme: no top, little width, a breath of hiss, slow fading."""
    r = np.random.default_rng(seed)
    n = len(x)
    mid, side = x.mean(axis=1), (x[:, 0] - x[:, 1]) / 2 * .55
    x = np.stack([mid + side, mid - side], 1)
    x = lp(hp(x, 75, 1), 6200, 3)
    x = np.tanh(x * 1.5) / 1.5
    t = np.arange(n) / SR
    fading = 1 + .05 * np.sin(TAU * t / 11.3 + 1) + .035 * np.sin(TAU * t / 4.7)
    hiss = bp(noise(r, n / SR), 300, 5200, 1)[:n]
    crackle = lp(grains(r, n / SR, 1.6, 700, 3000, (.0003, .0012), None, 4), 4500, 1)[:n]
    ends = np.minimum(np.minimum(t / .4, 1), np.clip((n / SR - t) / .5, 0, 1))
    return x * fading[:, None] + (hiss * .0032 + crackle * .05)[:, None] * ends[:, None]


def musical_box(r, note, seconds, v):
    """A comb of steel teeth on a small wooden case."""
    f = hz(note)
    x = modes(2.6, [f, f * 2.002, f * 5.9, f * 11.2], [1.9 * (600 / f) ** .4, .7, .18, .05], [1, .16, .2 * v, .06], None, .0008)
    x += bp(noise(r, 2.6), 900, 3200, 1) * decay(2.6, .01) * .16  # the pin letting go
    return x * v * .6


def squeeze(r, note, seconds, v):
    """A small accordion: two reeds, one a little sharp."""
    a = reed(r, note, seconds, v)
    b = reed(r, note + .09, seconds, v)
    n = min(len(a), len(b))
    return lp(a[:n] + .7 * b[:n], 3000, 1) * .6


def call_sign(song, bar, instrument=musical_box, level=-23, shift=0, name="call", velocity=.7):
    track = song.tracks.get(name) or song.track(name, level, reverb=.35)
    for beat, note in CALL:
        track.play(instrument, bar, beat, 12 * (int(note[-1]) + 1) + {"D": 2, "A": 9, "F#": 6, "E": 4}[note[:-1]] + shift, 1.5, velocity)


# ---- music ------------------------------------------------------------------------------------------------

def first_tram_out():
    """A waltz for whoever drives the first tram: accordion, guitar, a walking bass and the bell at the stop."""
    s = Song("First Tram Out", 160, 72, beats=3, seed=501, tail=4)
    a = "G6 | Bm7 | Em7 | Em7 | Am7 | D7 | Bm7 | E7b9 | Am7 | Cm6 | G/D | E7 | A7 | D7 | G6 | G6"
    b = "C6 | C6 | G/B | G/B | Am7 | D7 | G6 | G7 | C6 | C#dim7 | G/D | E7 | Am7 | D7 | G6 | D7"
    form = [(0, "G6 | D7 | G6 | D7"), (4, a), (20, b), (36, a), (52, a), (68, "C6 | Cm6 | G6 | G6")]
    for bar, symbols in form:
        s.changes(bar, symbols)
    box = s.track("guitar", -23, pan=.25, reverb=.2)
    for bar, symbols in form[:-1]:
        s.chords(box, nylon, bar, symbols, [(1, .5, .8), (2, .45, .62)], 3, 55, 71, .7, strum=.012)
    s.chords(box, nylon, 68, "C6 | Cm6 | G6", [(0, 2.8, .8)], 4, 55, 72, .6, strum=.05)
    low = s.track("bass", -21, reverb=.08)
    s.bass(low, upright, 0, 68, [[(0, "r", 1.7, 1)], [(0, "5", 1.7, .85)]], 38)
    s.bass(low, upright, 68, 3, [[(0, "r", 2.8, .9)]], 38)
    tune = ("B4:1 D5:1 G5:1 | F#5:2 D5:1 | E5:1 G5:1 B5:1 | B5:3 | C6:1 B5:1 A5:1 | F#5:2 C5:1 | D5:1 F#5:1 A5:1 | G#5:3 | "
            "A5:1.5 G5:.5 E5:1 | Eb5:2 G5:1 | D5:1 B4:1 D5:1 | E5:2 G#5:1 | A5:1 G5:1 E5:1 | F#5:1 E5:1 C5:1 | B4:3 | .:3 |")
    middle = ("E5:1 G5:1 A5:1 | G5:3 | D5:1 G5:1 B5:1 | B5:2 A5:1 | C6:2 A5:1 | F#5:1 A5:1 C6:1 | B5:3 | F5:2 D5:1 | "
              "E5:1 C5:1 E5:1 | G5:1 E5:1 Bb5:1 | B5:2 D5:1 | E5:1 G#5:1 B5:1 | C6:1 A5:1 E5:1 | F#5:2 A5:1 | G5:3 | .:3 |")
    lead = s.track("accordion", -18, pan=-.12, reverb=.25)
    lead.melody(squeeze, 4, tune, .7), lead.melody(squeeze, 36, tune, .75)
    lead.melody(squeeze, 52, tune, .72, shift=0)
    second = s.track("vibraphone", -21, pan=.15, reverb=.35)
    second.melody(vibes, 20, middle, .7)
    second.melody(vibes, 52, ".:3 | .:2 A5:1 | .:3 | G5:1 E5:1 B4:1 | .:3 | .:1 A5:1 F#5:1 | .:3 | .:1 B4:1 D5:1 | "
                             ".:3 | .:1 C5:1 G5:1 | .:3 | .:1 B4:1 E5:1 | .:3 | .:1 A5:1 D5:1 | G5:1 B5:1 D6:1 | .:3 |", .5)
    lead.melody(squeeze, 68, "E5:2 G5:1 | Eb5:3 | D5:3 | .:3 |", .6)
    rail = s.track("brushes", -30, pan=-.2, reverb=.1)  # wheels over the joints
    rail.drum(brush_tap, range(4, 68), "x.o.o. x...o.", step=.5, velocity=.5)
    ding = s.track("tram bell", -29, pan=.4, reverb=.4)
    for bar in (0, 2, 19, 35, 51, 70):
        ding.play(bell, bar, 0, 91, 1, .7), ding.play(bell, bar, .5, 91, 1, .55)
    return s, ("accordion", "vibraphone")


def back_door_open():
    """A canal bar after closing: trumpet, a wheezing reed, tuba and whoever is still able to clap."""
    s = Song("Back Door Open", 132, 46, swing=.25, seed=503, tail=4)
    a1 = "Dm | Dm | Gm | Dm | A7 | A7 | Dm | A7"
    a2 = "Dm | D7 | Gm | Gm | Dm | A7 | Dm | Dm"
    b = "F | C7 | F | C7 | Gm | Dm | E7 | A7"
    form = [(0, "Dm | Dm | A7 | Dm"), (4, a1), (12, a2), (20, b), (28, a1), (36, a2), (44, "A7 | Dm")]
    for bar, symbols in form:
        s.changes(bar, symbols)
    low = s.track("tuba", -20, reverb=.12)
    s.bass(low, tuba, 0, 44, [[(0, "r", .8, 1), (2, "5-", .8, .9)], [(0, "r", .8, 1), (2, "5", .7, .85), (3, "a", .7, .7)]], 38)
    off = s.track("banjo", -23, pan=.3, reverb=.12)
    for bar, symbols in form:
        s.chords(off, nylon, bar, symbols, [(1, .4, 1), (3, .4, .9), (3.5, .3, .5)], 3, 57, 73, .8, strum=.01)
    one = ("D5:.5 F5:.5 A5!:1 G#5:.5 A5:.5 F5:1 | D5:1 F5:.5 E5:.5 D5:2 | G5:.5 Bb5:.5 D6!:1 C6:.5 Bb5:.5 G5:1 | A5:1 F5:1 D5:2 | "
           "E5:.5 G5:.5 C#6!:1 Bb5:.5 A5:.5 G5:1 | E5:1 C#5:1 A4:2 | D5:.5 E5:.5 F5:.5 G5:.5 A5:1 F5:1 | E5:1 C#5:1 A4:2 |")
    two = ("D5:.5 F5:.5 A5!:1 G#5:.5 A5:.5 F5:1 | A5:1 F#5:1 C6:2 | Bb5:.5 A5:.5 G5:1 D5:1 G5:1 | Bb5:2 G5:2 | "
           "A5:1 F5:.5 D5:.5 A5:2 | G5:.5 F5:.5 E5:1 C#5:1 E5:1 | D5:2 A4:1 D5:1 | D5!:1 .:3 |")
    bridge = ("C5:1 F5:1 A5:1.5 G5:.5 | G5:1 E5:1 Bb4:2 | A5:1 C6:1 A5:1 F5:1 | G5:3 .:1 | "
              "Bb5:1 G5:1 D5:1 G5:1 | A5:1 F5:1 D5:2 | E5:1 G#5:1 B5:1 D6:1 | C#6:2 A5:2 |")
    wheeze = s.track("reed", -19, pan=-.2, reverb=.2)
    wheeze.melody(squeeze, 4, one, .75), wheeze.melody(squeeze, 12, two, .75)
    horn = s.track("trumpet", -18.5, pan=.1, reverb=.28)
    horn.melody(muted, 20, bridge, .75)
    horn.melody(trumpet, 28, one, .72), horn.melody(trumpet, 36, two, .78)
    wheeze.melody(squeeze, 28, ".:4 | .:2 A5:.5 G5:.5 F5:1 | .:4 | .:2 F5:.5 E5:.5 D5:1 | .:4 | .:2 G5:.5 F5:.5 E5:1 | .:4 | .:2 E5:.5 G5:.5 E5:1 |", .55)
    under_ = s.track("trombone", -22, pan=.25, reverb=.25)
    under_.melody(trombone, 36, "D4:2 F4:2 | F#4:2 A4:2 | G4:3 D4:1 | Bb3:2 D4:2 | A3:2 D4:2 | C#4:2 E4:2 | F4:1 E4:1 D4:2 | D4:1 .:3 |", .6)
    wheeze.melody(squeeze, 44, "E5:.5 C#5:.5 E5:.5 G5:.5 E5:1 C#5:1 | D5!:1 .:3 |", .8), horn.melody(trumpet, 44, ".:4 | D5!:1 .:3 |", .8)
    kit = s.track("snare", -27, pan=-.05, reverb=.15)
    kit.drum(brush_tap, range(2, 44), "..x...x. ..x..ox.", step=.5, velocity=.8)
    boom = s.track("drum", -25, reverb=.1)
    boom.drum(big_drum, range(4, 44), "x...x...", step=.5, velocity=.6)
    hands = s.track("hands", -28, pan=.15, reverb=.35)
    hands.drum(clap, [*range(20, 28), *range(36, 44)], "..x...x.", step=.5, velocity=.6)
    glass = s.track("glasses", -34, pan=.5, reverb=.3)
    for bar, beat in ((3, 3.5), (11, 2.7), (19, 3), (27, 3.3), (35, 3), (45, 1.2), (45, 1.45)):
        glass.play(bell, bar, beat, 101 + bar % 5, .5, .7)
    return s, ("reed", "trumpet", "trombone")


def view_from_the_roof():
    """Forty floors up: slow machines, glass and a tune that has all the room it wants."""
    s = Song("View from the Roof", 92, 34, seed=504, tail=6)
    s.room = room_ir(np.random.default_rng(41), 3.4, 4200, 1400, .03, 8, .08, 180)
    s.echo = dict(beats=.75, feedback=.45, tone=2400, spread=.8)
    a = "Cmaj7#11 | Cmaj7#11 | Em9 | Em9 | Fmaj9 | Fmaj9 | G69 | G69"
    b = "Am9 | Am9 | Em9 | Em9 | Fmaj9 | Fmaj9 | Dm9 | G9sus"
    form = [(0, "Cmaj7#11 | Cmaj7#11"), (2, a), (10, b), (18, a), (26, a)]
    for bar, symbols in form:
        s.changes(bar, symbols)
    air = s.track("glass", -24, reverb=.5)
    for bar, symbols in form:
        s.chords(air, glass_pad, bar, symbols, [(0, 99, 1)], 4, 60, 80, .6, spread=.6)
    arp = s.track("arpeggio", -24, pan=.1, reverb=.3, echo=.35)
    previous = None
    for bar in range(2, 34):
        previous = voicing(s.chord_at(bar), previous, 4, 59, 77)
        for k, n in enumerate((0, 2, 1, 3, 2, 1, 3, 0) if bar % 2 else (0, 1, 2, 3, 1, 2, 3, 2)):
            arp.play(marimba, bar, k * .5, previous[n], .5, .5 + .16 * (k % 4 == 0), side=-.35 if k % 2 else .35)
    low = s.track("bass", -20, reverb=.05)
    s.bass(low, sub, 6, 28, [[(0, "r", 2.6, 1), (3, "5-", .8, .6)], [(0, "r", 1.8, .9), (2.5, "r", 1.2, .7)]], 34)
    beat = s.track("kick", -25)
    beat.drum(kick_deep, range(10, 33), "x.....x. x...x...", step=.5, velocity=.6)
    tick = s.track("hat", -33, pan=.2, reverb=.2, echo=.2)
    tick.drum(hat, range(10, 33), "..x...x-", step=.5, velocity=.45)
    snap = s.track("rim", -31, pan=-.2, reverb=.45)
    snap.drum(rim, range(18, 33), "....x...", step=.5, velocity=.6)
    lead = s.track("electric piano", -19.5, pan=-.08, reverb=.35, echo=.22, tremolo=.1)
    theme = ("G5:1.5 F#5:.5 E5:2 | .:1 B4:1 D5:1 E5:1 | G5:3 F#5:1 | D5:2 B4:2 | C5:1 E5:1 G5:1 A5:1 | A5:2 G5:2 | B5:2 A5:1 E5:1 | D5:3 .:1 |")
    lead.melody(epiano, 2, theme, .55)
    lead.melody(epiano, 10, "E5:1 G5:1 B5:2 | A5:1 G5:1 E5:2 | F#5:1.5 G5:.5 B4:2 | .:1 D5:1 E5:1 G5:1 | A5:1.5 G5:.5 E5:1 C5:1 | G5:3 .:1 | F5:1 E5:1 C5:1 A4:1 | D5:2 A4:2 |", .58)
    lead.melody(epiano, 18, theme, .62)
    high = s.track("vibraphone", -23, pan=.2, reverb=.5, echo=.3)
    high.melody(vibes, 18, ".:4 | .:2 G5:1 B5:1 | .:4 | .:2 G5:1 F#5:1 | .:4 | .:2 E5:1 C6:1 | .:4 | .:1 D6:1 B5:1 A5:1 |", .5)
    high.melody(vibes, 26, "G5:4 | F#5:2 E5:2 | B5:4 | G5:2 F#5:2 | A5:4 | G5:2 E5:2 | D5:4 | B4:4 |", .5)
    return s, ("electric piano", "vibraphone")


def washing_day():
    """Southside with its windows open: guitars that answer each other, congas, and a small brass section on the drying green."""
    s = Song("Washing Day", 116, 42, seed=506, tail=4)
    a = "F6 | Bb6 | C7 | F6"
    b = "Dm7 | Gm7 | C7 | F6"
    form = [(0, a), (4, a), (8, a), (12, b), (16, b), (20, a), (24, a), (28, b), (32, a), (36, a), (40, "F6 | F6")]
    for bar, symbols in form:
        s.changes(bar, symbols)
    left = s.track("guitar", -21, pan=-.4, reverb=.18)
    right = s.track("second guitar", -23, pan=.4, reverb=.18)
    figure = [(0, 0), (.5, 2), (1, 1), (1.75, 3), (2.25, 2), (3, 1), (3.5, 2)]
    answer = [(.75, 3), (1.25, 2), (2, 3), (2.75, 1), (3.25, 2), (3.75, 0)]
    pa = pb = None
    for bar in range(40):
        pa, pb = voicing(s.chord_at(bar), pa, 4, 57, 74), voicing(s.chord_at(bar), pb, 4, 64, 81)
        for beat, n in figure:
            left.play(nylon, bar, beat, pa[n], .45, .8 if beat in (0, 1.75) else .6)
        if bar >= 4:
            for beat, n in answer:
                right.play(nylon, bar, beat, pb[n], .35, .6)
    for k, n in enumerate(pa):
        left.play(nylon, 40, k * .06, n, 3, .7)
    low = s.track("bass", -19.5, reverb=.04)
    s.bass(low, pulse_bass, 4, 36, [[(0, "r", .8, 1), (1.5, "5", .4, .8), (2, "8", .8, .85), (3.5, "a", .4, .7)], [(0, "r", 1.3, 1), (1.5, "3", .4, .7), (2.5, "5", .9, .85)]], 38)
    low.play(pulse_bass, 40, 0, 41, 2.5, .9)
    skins = s.track("congas", -25, pan=.15, reverb=.15)
    skins.drum(conga, range(2, 40), "x..o..x.o..x..o.", velocity=.6)
    skins.drum(conga_slap, range(4, 40), "....x.......x.-.", velocity=.5)
    dust = s.track("shaker", -31, pan=-.25)
    dust.drum(shaker, range(4, 40), "x-o-x-o-x-o-x-o-", velocity=.5)
    stick = s.track("clave", -32, pan=.45, reverb=.3)
    stick.drum(clave, range(8, 40), "x..x..x...x.x...", velocity=.45)
    foot_ = s.track("kick", -26)
    foot_.drum(kick, range(8, 40), "x...x...x...x...", velocity=.6)
    keys = s.track("organ", -28, pan=.1, reverb=.25)
    for bar, symbols in form[2:-1]:
        s.chords(keys, organ, bar, symbols, [(.5, .3, 1), (2.5, .3, .9)], 3, 60, 76, .6)
    brass_ = s.track("brass", -19, reverb=.22)
    first = "A4:.5 C5:.5 F5:1 .:.5 E5:.5 C5:1 | D5:1.5 Bb4:.5 D5:1 F5:1 | E5:.5 G5:.5 Bb5:1 G5:.5 E5:.5 C5:1 | A5:1 F5:1 C5:1 .:1 |"
    second = "C5:.5 F5:.5 A5:1 .:.5 G5:.5 F5:1 | D5:1 F5:.5 G5:.5 F5:1 D5:1 | E5:1 D5:.5 C5:.5 Bb4:1 G4:1 | A4:1 C5:1 F5!:1 .:1 |"
    turn = "F5:1.5 E5:.5 D5:1 A4:1 | D5:1.5 C5:.5 Bb4:1 G4:1 | E5:1 G5:1 Bb5:1 G5:1 | A5:2 F5:1 .:1 |"
    for bar, text in ((8, first), (20, first), (24, second), (32, first), (36, second)):
        brass_.section([trumpet, trombone], bar, text, .68, sides=(-.1, .2))
    voice = s.track("reed", -20, pan=-.1, reverb=.3)
    voice.melody(squeeze, 12, turn, .65), voice.melody(squeeze, 16, turn, .65), voice.melody(squeeze, 28, turn, .7)
    return s, ("brass", "reed")


def for_the_under_tens():
    """Small wooden animals crossing a table. Marimba, a soft piano and a drum the size of a cup."""
    s = Song("For the Under-Tens", 112, 34, seed=507, tail=4)
    a = "C | F | G7 | C | Am7 | Dm7 | G7 | C"
    b = "F | C | G7 | C | F | Fm6 | C G7 | C"
    form = [(0, "C | C"), (2, a), (10, a), (18, b), (26, a)]
    for bar, symbols in form:
        s.changes(bar, symbols)
    left = s.track("piano", -23, pan=.15, reverb=.25)
    for bar, symbols in form:
        s.chords(left, felt, bar, symbols, [(1, .4, .7), (3, .4, .6)] if bar != 18 else [(0, .9, .6), (1, .9, .5), (2, .9, .55), (3, .9, .5)], 3, 57, 71, .55)
    low = s.track("bass", -23, reverb=.1)
    s.bass(low, upright, 0, 33, [[(0, "r", .6, 1), (2, "5", .6, .8)]], 41)
    low.play(upright, 33, 0, 36, .8, .9), low.play(upright, 33, 2, 48, 1, .7)
    wood = s.track("marimba", -18, pan=-.15, reverb=.22)
    tune = ("G4:.5 E5:.5 C5:.5 E5:.5 G5:1 E5:1 | A5:.5 F5:.5 C5:.5 F5:.5 A5:1 F5:1 | G5:.5 F5:.5 D5:.5 B4:.5 G4:1 B4:1 | C5:1 E5:1 C5:1 .:1 | "
            "A5:.5 G5:.5 E5:1 C5:.5 A4:.5 C5:1 | D5:.5 F5:.5 A5:1 C6:1 A5:1 | G5:.5 B5:.5 G5:.5 F5:.5 D5:1 B4:1 | C5:2 .:2 |")
    wood.melody(marimba, 2, tune, .75), wood.melody(marimba, 10, tune, .75, shift=0), wood.melody(marimba, 26, tune, .8)
    tiny = s.track("musical box", -23, pan=.25, reverb=.35)
    tiny.melody(musical_box, 10, ".:2 C6:1 G5:1 | .:4 | .:2 D6:1 B5:1 | .:2 G5:1 C6:1 | .:4 | .:2 F6:1 D6:1 | .:4 | .:2 E6:.5 G6:.5 C6:1 |", .55)
    tiny.melody(musical_box, 18, "A5:1 C6:1 F6:2 | E6:1 C6:1 G5:2 | B5:1 D6:1 F6:1 D6:1 | E6:3 .:1 | C6:1 A5:1 F5:1 A5:1 | Ab5:2 C6:2 | G5:1 E6:1 D6:1 B5:1 | C6:3 .:1 |", .65)
    tiny.melody(musical_box, 26, "C6:4 | A5:4 | B5:4 | G5:4 | E6:4 | D6:4 | B5:4 | C6:2 .:2 |", .4)
    cup = s.track("cup", -29, pan=.35, reverb=.2)
    cup.drum(clave, [*range(2, 18), *range(26, 33)], "..x...xx", step=.5, velocity=.4)
    feet_ = s.track("feet", -28, reverb=.1)
    feet_.drum(conga_mute, range(4, 33), "x...o...", step=.5, velocity=.5)
    return s, ("marimba", "musical box")


def farm_hour():
    """A jig for people who have been up since four, on reed and guitar, with a boot on a barn floor."""
    s = Song("Farm Hour", 348, 72, beats=6, seed=508, tail=4)
    a = "D | D | C | G | D | D | A7 | D"
    b = "G | D | Em | A7 | G | D | A7 | D"
    form = [(0, "D | D | G | A7"), (4, a), (12, a), (20, b), (28, b), (36, a), (44, a), (52, b), (60, b), (68, "G | A7 | D | D")]
    for bar, symbols in form:
        s.changes(bar, symbols)
    box = s.track("guitar", -21.5, pan=.28, reverb=.15)
    for bar, symbols in form:
        s.chords(box, nylon, bar, symbols, [(0, 1.8, 1), (2, .8, .5), (3, 1.8, .85), (5, .8, .5)], 4, 50, 69, .72, strum=.05)
    low = s.track("bass", -21, reverb=.05)
    s.bass(low, upright, 4, 66, [[(0, "r", 2.6, 1), (3, "5-", 2.4, .8)]], 38)
    one = ("D5:1 F#5:1 A5:1 D6:2 A5:1 | B5:1 A5:1 F#5:1 D5:3 | E5:1 G5:1 C6:1 B5:1 A5:1 G5:1 | B5:2 G5:1 D5:3 | "
           "F#5:1 G5:1 A5:1 B5:1 A5:1 F#5:1 | D5:2 F#5:1 A5:3 | G5:1 E5:1 C#5:1 A4:1 C#5:1 E5:1 | D5:3 .:3 |")
    two = ("B5:1 D6:1 B5:1 G5:2 B5:1 | A5:1 F#5:1 D5:1 F#5:3 | G5:1 B5:1 G5:1 E5:2 G5:1 | C#6:1 A5:1 E5:1 G5:3 | "
           "D6:2 B5:1 G5:1 A5:1 B5:1 | A5:2 F#5:1 D5:3 | E5:1 G5:1 E5:1 C#5:1 B4:1 A4:1 | D5:3 .:3 |")
    pipe = s.track("accordion", -18, pan=-.15, reverb=.2)
    for bar, text in ((4, one), (12, one), (20, two), (28, two), (44, one), (52, two), (60, two)):
        pipe.melody(squeeze, bar, text, .72 if bar < 40 else .8)
    solo = s.track("plucked", -20, pan=.1, reverb=.25)
    solo.melody(nylon, 36, one, .85, shift=0)
    horn = s.track("horn", -22, pan=.2, reverb=.35)
    horn.melody(baritone, 52, "G4:3 B4:3 | A4:6 | G4:3 E4:3 | E4:3 C#4:3 | D4:3 G4:3 | F#4:6 | E4:3 G4:3 | F#4:6 |", .55)
    horn.melody(baritone, 60, "G4:3 B4:3 | A4:6 | G4:3 E4:3 | E4:3 C#4:3 | D4:3 G4:3 | F#4:6 | E4:3 G4:3 | F#4:6 |", .55)
    boot = s.track("boot", -26, reverb=.18)
    boot.drum(tom, range(12, 70), "x..o..", step=1, velocity=.55, note=43)
    ring = s.track("tambourine", -33, pan=-.3, reverb=.15)
    ring.drum(tambourine, [*range(20, 36), *range(44, 70)], "..o..x", step=1, velocity=.5)
    pipe.melody(squeeze, 68, "B5:3 G5:3 | E5:3 C#5:3 | D5:6 | .:6 |", .7)
    return s, ("accordion", "plucked", "horn")


def slack_water():
    """The marsh at the top of the tide, when nothing moves: a drone, a reed far out, and bells on the channel posts."""
    s = Song("Slack Water at Eel Stage", 50, 20, seed=510, tail=7)
    s.room = room_ir(np.random.default_rng(43), 5.0, 3000, 1000, .04, 6, .1, 160)
    s.changes(0, "Dm9 | Dm9 | Dm9 | Dm9 | Bbmaj7#11 | Bbmaj7#11 | Gm9 | Gm9 | Dm9 | Dm9 | Fmaj9 | Fmaj9 | Bbmaj7#11 | Bbmaj7#11 | Gm9 | Gm9 | Dm9 | Dm9 | Dm9 | Dm9")
    drone = s.track("drone", -20, reverb=.35, low=60)
    for bar in range(0, 20, 4):
        drone.play(pad, bar, 0, 38, 17, .7, bright=360, attack=4.0, release=5.0)
        drone.play(pad, bar, 0, 45, 17, .5, bright=420, attack=4.0, release=5.0)
    air = s.track("glass", -26, reverb=.5)
    for bar in range(2, 20, 2):
        for m, note in enumerate(voicing_of(air, s.chord_at(bar), 4, 57, 76)):
            air.play(glass_pad, bar, 0, note, 7.6, .55, side=(m / 3 - .5))
    far = s.track("reed", -21, pan=-.2, reverb=.8)
    far.melody(reed, 4, ".:2 D5:2 | F5:3 E5:1 | D5:2 A4:2 | Bb4:4 | A4:1 D5:1 F5:2 | E5:4 | G5:3 A5:1 | C5:2 A4:2 | D5:2 F5:2 | A5:4 | G5:2 F5:1 D5:1 | Bb4:4 | A4:4 | .:2 E5:2 | D5:4 | .:4 |", .5)
    posts = s.track("bells", -23, pan=.3, reverb=.6)
    r = np.random.default_rng(5)
    for k, (bar, beat) in enumerate(((0, 2), (1, 3.1), (3, .6), (4, 3.4), (6, 1.2), (7, 2.9), (9, .3), (10, 3), (12, 1.5), (13, 3.2), (15, .8), (16, 2.6), (17, 3.7), (18, 2.2), (19, 1.8))):
        note = (62, 69, 65, 74, 57)[k % 5]
        posts.play(bell, bar, beat, note, 3, .7, side=(-.4, .5, .1, -.1, .35)[k % 5])
        posts.play(bell, bar, beat + r.uniform(.5, .9), note, 3, .3, side=(-.4, .5, .1, -.1, .35)[k % 5])  # the clapper falls back
    water = s.track("water", -33, reverb=.1)
    n = water.buffer.shape[0]
    t = np.arange(n) / SR
    lap = bp(noise(r, n / SR + .1), 250, 1400, 1)[:n] * (.25 + np.maximum(np.sin(TAU * t / 5.3), 0) ** 3 + .6 * np.maximum(np.sin(TAU * t / 7.9 + 2), 0) ** 4)
    water.buffer += np.stack([lap, np.roll(lap, count(.21))], 1)
    return s, ("reed",)


def nobody_on_the_pass():
    """Night on the mountain road. Felt piano, a muted horn, and the wind trying the door of the hut."""
    s = Song("Nobody on the Pass", 60, 22, seed=512, tail=7)
    s.room = room_ir(np.random.default_rng(47), 4.4, 3200, 1100, .035, 8, .08, 170)
    a = "Bm9 | Gmaj9 | Dmaj9 | A9sus | Bm9 | Em9 | Gmaj7#11 | F#7b9"
    for bar, symbols in ((0, "Bm9 | Bm9"), (2, a), (10, a), (18, "Bm9 | Gmaj9 | Bm9 | Bm9")):
        s.changes(bar, symbols)
    left = s.track("left hand", -24, pan=.12, reverb=.4)
    for bar in range(0, 21):
        notes = voicing_of(left, s.chord_at(bar), 4, 50, 67)
        for k, beat in enumerate((0, 1, 1.5, 2.5)):
            left.play(felt, bar, beat, notes[k], 2.6, .42 if k else .5)
        low = near(parse_chord(s.chord_at(bar))[0], 38)
        left.play(felt, bar, 0, low, 3.8, .5)
    keys = s.track("piano", -19, pan=-.08, reverb=.45)
    keys.melody(felt, 2, "D5:1 F#5:1 C#5:2 | B4:3 A4:1 | F#5:1 A5:1 E5:2 | D5:3 B4:1 | D5:1 F#5:1 A5:1 C#6:1 | B5:2 G5:2 | F#5:1 D5:1 C#5:2 | A#4:3 .:1 |", .58)
    horn = s.track("horn", -19.5, pan=.1, reverb=.6)
    horn.melody(muted, 10, "F#5:3 E5:1 | D5:2 B4:2 | A4:2 C#5:1 E5:1 | D5:4 | F#5:2 A5:2 | G5:3 F#5:1 | D5:2 C#5:1 B4:1 | A#4:3 .:1 |", .5)
    keys.melody(felt, 10, ".:4 | .:2 F#5:1 A5:1 | .:4 | .:2 G5:1 E5:1 | .:4 | .:2 B5:1 D6:1 | .:4 | .:2 E5:1 C#5:1 |", .42)
    keys.melody(felt, 18, "D5:2 C#5:2 | B4:4 | F#5:4 | .:4 |", .45)
    air = s.track("glass", -28, reverb=.5)
    for bar in range(10, 22, 2):
        for m, note in enumerate(voicing_of(air, s.chord_at(bar), 3, 62, 79)):
            air.play(glass_pad, bar, 0, note, 7.5 if s.chord_at(bar) == s.chord_at(min(bar + 1, 21)) else 3.8, .5, side=m - 1.0)
    wind = s.track("wind", -34, reverb=.1)
    n = wind.buffer.shape[0]
    r = np.random.default_rng(9)
    t = np.arange(n) / SR
    gust = .4 + .6 * np.maximum(np.sin(TAU * t / 13.0 - 1) * np.sin(TAU * t / 5.1), 0)
    x = svf(noise(r, n / SR + .1)[:n], 380 + 340 * gust, 2.2, "bp") * gust
    wind.buffer += np.stack([x, np.roll(x, count(.33))], 1)
    return s, ("piano", "horn")


def voicing_of(track, name, size, low, high):
    track.last = voicing(name, getattr(track, "last", None), size, low, high)
    return track.last


def all_twelve():
    """The closing piece. It begins as the call sign alone; every four bars one more mast joins in, until all twelve are there."""
    s = Song("All Twelve", 88, 54, seed=512, tail=7)
    s.room = room_ir(np.random.default_rng(53), 3.0, 4200, 1400, .03, 8, .07, 170)
    loop = "D69 | Bm9 | Gmaj9 | A9sus"
    lift = "Em9 | F#m7 | Gmaj9 | A9sus"
    for bar in range(0, 48, 4):
        s.changes(bar, lift if bar in (24, 40) else loop)
    s.changes(48, "Gmaj9 | A9sus | Gmaj9 | A9sus | D69 | D69")
    box = s.track("musical box", -22, reverb=.35)
    for bar in [*range(0, 8, 2), *range(8, 24, 4), 28, 32, 36, 44]:  # 1: the call, D A F# E A
        call_sign(s, bar, musical_box, name="musical box", velocity=.6)
    keys = s.track("piano", -23, pan=.15, reverb=.3)  # 2
    strings = s.track("guitar", -24, pan=-.3, reverb=.2)  # 3
    low = s.track("bass", -20.5, reverb=.06)  # 4
    wood = s.track("marimba", -25, pan=.35, reverb=.25)  # 5
    skins = s.track("congas", -27, pan=.2, reverb=.15)  # 6
    lead = s.track("accordion", -19, pan=-.12, reverb=.28)  # 7
    metal = s.track("vibraphone", -24, pan=.25, reverb=.4)  # 8
    air = s.track("glass", -28, reverb=.45)  # 9
    brass_ = s.track("brass", -19.5, pan=.05, reverb=.3)  # 10
    boom = s.track("drums", -24, reverb=.12)  # 11
    tower = s.track("bells", -25, pan=-.35, reverb=.6)  # 12
    at = lambda bar: loop if bar not in (24, 40) else lift
    for bar in range(4, 48, 4):
        s.chords(keys, felt, bar, at(bar), [(0, 1.8, .9), (2.5, 1.2, .6)], 4, 54, 72, .55)
    previous = None
    for bar in range(8, 52):
        previous = voicing(s.chord_at(bar), previous, 4, 55, 74)
        for k, n in enumerate((0, 2, 1, 3, 2, 3, 1, 2)):
            strings.play(nylon, bar, k * .5, previous[n], .9, .62 if k % 4 == 0 else .45)
        if bar >= 16:
            for beat, n in ((.75, 3), (1.5, 2), (2.25, 3), (3, 1), (3.75, 2)):
                wood.play(marimba, bar, beat, previous[n] + 12, .4, .45)
    s.bass(low, upright, 12, 40, [[(0, "r", 1.8, 1), (2.5, "5", 1.2, .75)], [(0, "r", 1.4, 1), (2, "5", .9, .8), (3, "a", .9, .7)]], 38)
    skins.drum(conga, range(20, 52), "x..o..x.o..x..o.", velocity=.55)
    theme = "F#5:1.5 E5:.5 D5:1 A4:1 | D5:2 C#5:1 B4:1 | B4:1 D5:1 F#5:1.5 A5:.5 | E5:3 .:1 |"
    rise = "G5:1.5 F#5:.5 E5:1 B4:1 | A5:2 F#5:1 C#5:1 | B5:1.5 A5:.5 F#5:1 D5:1 | E5:3 A5:1 |"
    lead.melody(squeeze, 20, theme, .62)
    lead.melody(squeeze, 24, rise, .66), lead.melody(squeeze, 28, theme, .68)
    metal.melody(vibes, 28, ".:2 A5:1 F#5:1 | .:2 F#5:1 D5:1 | .:2 D6:1 B5:1 | .:1 G5:1 B5:1 D6:1 |", .5)
    metal.melody(vibes, 32, "A5:2 F#5:2 | F#5:2 D5:2 | D6:2 B5:2 | B5:2 D6:2 |", .5)
    for bar in range(32, 48, 4):
        s.chords(air, glass_pad, bar, at(bar), [(0, 99, 1)], 4, 60, 78, .55, spread=.5)
    brass_.section([flugel, trombone], 36, theme, .66, sides=(-.05, .2))
    lead.melody(squeeze, 36, ".:4 | .:2 F#5:1 A5:1 | .:4 | .:1 G5:1 E5:1 D5:1 |", .5)
    brass_.section([trumpet, trombone], 40, rise, .72, sides=(-.05, .2)), lead.melody(squeeze, 40, rise, .6)
    boom.drum(kick, range(40, 52), "x.....x.x.......", velocity=.6)
    boom.drum(snare, range(40, 52), "....x.......x...", velocity=.45)
    boom.drum(shaker, range(40, 52), "x-o-x-o-x-o-x-o-", velocity=.35)
    for bar in range(44, 48):  # the hill rings the call as well, slowly
        tower.play(bell, bar, 0, (62, 69, 66, 64)[bar - 44], 4, .8), tower.play(bell, bar, 2, (69, 66, 71, 69)[bar - 44], 4, .6)
    brass_.section([trumpet, trombone], 44, theme, .78, sides=(-.05, .2)), lead.melody(squeeze, 44, theme, .7)
    closing = "B5:2 A5:1 F#5:1 | E5:3 A4:1 | D5:2 B4:1 F#5:1 | E5:4 | D5:4 | .:4 |"
    s.chords(keys, felt, 48, "Gmaj9 | A9sus | Gmaj9 | A9sus | D69", [(0, 3.8, .9)], 4, 54, 72, .6)
    brass_.section([flugel, trombone], 48, closing, .66, sides=(-.05, .2)), lead.melody(squeeze, 48, closing, .6)
    low.play(upright, 52, 0, 38, 6, .8)
    call_sign(s, 52, musical_box, name="musical box", velocity=.55)
    tower.play(bell, 53, 0, 62, 4, .6)
    return s, ("accordion", "vibraphone")


# ---- sounds -----------------------------------------------------------------------------------------------

class Tape:
    """A programme that was recorded rather than played. Stands where a Song stands."""

    def __init__(self, x):
        self.x = x

    def mix(self, target, ceiling, tone=()):
        x = hp(self.x, 45)
        for f, gain, q in tone:
            x = peak(x, f, gain, q)
        for _ in range(3):
            x = limit(x * db(target - loudness(x)), ceiling)
        return fade(x, .3, 1.2)

    def clashes(self, names):
        return []


MORSE = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", (
    ".- -... -.-. -.. . ..-. --. .... .. .--- -.- .-.. -- -. --- .--. --.- .-. ... - ..- ...- .-- -..- -.-- --.. "
    "----- .---- ..--- ...-- ....- ..... -.... --... ---.. ----.").split()))


def morse(text, dot=.085):
    """[(start, length)] of the pips that spell a text, and how long it takes."""
    out, at = [], 0.0
    for letter in text:
        if letter == " ":
            at += dot * 4
            continue
        for sign in MORSE[letter]:
            length = dot if sign == "." else dot * 3
            out.append((at, length))
            at += length + dot
        at += dot * 2
    return out, at


def pip(f, seconds, level=1.0):
    t = times(seconds)
    return level * np.sin(TAU * f * t) * np.minimum(np.minimum(t / .006, 1), np.clip((seconds - t) / .006, 0, 1))


def bed(r, seconds, low, high, slow=(6.0, 15.0), depth=.6, q=0.8):
    """Wind or water: noise that swells and turns."""
    n = count(seconds)
    t = np.arange(n) / SR
    swell = 1 - depth * (.5 + .25 * np.sin(TAU * t / slow[0] + r.random() * 6) + .25 * np.sin(TAU * t / slow[1] + r.random() * 6))
    a = svf(noise(r, seconds)[:n], low + (high - low) * swell, q, "bp") * swell
    b = svf(noise(r, seconds)[:n], low + (high - low) * np.roll(swell, count(.7)), q, "bp") * swell
    return np.stack([a, .4 * a + .6 * b], 1)


REPORT = "STORM POINT NW 8 RISING STAY IN HARBOUR"


def shipping_and_tides():
    """Six pips, the harbour horn, and a report for ships in Morse code: it spells REPORT, then the first two words once more."""
    r = np.random.default_rng(602)
    signs, long = morse(REPORT)
    again, more = morse("STAY IN")
    total = 17 + long + 5 + more + 10
    out = bed(r, total, 220, 900) * .16 + bed(r, total, 90, 260, (9.0, 21.0)) * .3
    room = room_ir(np.random.default_rng(3), 2.6, 2600, 900, .05, 6, .1, 90)
    dry = np.zeros((count(total), 2))
    for k in range(6):
        add(out, pan(pip(1000, .1 if k < 5 else .5, .34), 0), 1.0 + k)
    for at in (8.6, 11.8, 17 + long + 1.2, total - 7.5):  # the horn on the mole: two reeds that do not quite agree
        t = times(2.3)
        env = np.minimum(t / .18, 1) * np.clip((2.3 - t) / .4, 0, 1)
        horn = lp(np.tanh((saw(np.full(len(t), 116.5), r, width=.3) + saw(np.full(len(t), 117.4), r)) * .9), 620, 2) * env
        add(dry, pan(horn, -.35), at, .30)
    for at in np.cumsum(r.uniform(4.5, 8.5, 12)):
        if at < total - 5:
            add(dry, pan(modes(4, [523, 1130, 1710, 2480], [3.2, 1.6, .9, .4], [1, .5, .35, .15], None, .002), .5), at, .16)
    for start, spelled in ((17, signs), (17 + long + 5, again)):
        for at, length in spelled:
            add(out, pan(pip(620, length, .30), .08), start + at)
    return Tape(out + dry + convolve(dry, room)[:len(out)] * .35), ()


def rain_and_bells():
    """Five bells of Court Hill rung through a plain hunt on five, heard from under an umbrella."""
    r = np.random.default_rng(605)
    order, rows = [0, 1, 2, 3, 4], []
    for k in range(11):
        rows.append(order[:])
        for i in range(k % 2, 4, 2):
            order[i], order[i + 1] = order[i + 1], order[i]
    gap, start = .54, 9.0
    total = start + 12 * (5 * gap + .45) + 27
    n = count(total)
    wash = np.stack([bp(noise(r, total)[:n], 700, 6500, 1), bp(noise(r, total)[:n], 700, 6500, 1)], 1) * .10
    wash += bp(noise(r, total)[:n], 120, 500, 1)[:, None] * .10
    for c in (0, 1):
        wash[:, c] += grains(r, total, 420, 1200, 5600, (.0002, .0012), None, 5)[:n] * .9
    canvas = grains(r, total, 26, 300, 900, (.002, .006), None, 3)[:n]  # drops on the umbrella
    wash += canvas[:, None] * .8
    dry = np.zeros((n, 2))
    tuning = [hz(note) for note in (74, 72, 70, 69, 65)]

    def strike(k, at, level):
        f = tuning[k]
        partials = [.5, 1, 1.19, 1.5, 2.0, 2.52, 3.01, 4.1]  # hum, prime, tierce, quint, nominal and above, as a real bell has them
        x = modes(7, [f * p for p in partials], [6.5, 3.6, 2.8, 1.9, 1.8, 1.0, .7, .4], [.5, .7, .55, .25, .9, .3, .25, .12], r, .0015)
        add(dry, pan(x, -.45 + k * .2), at, level)

    at = start
    for k, row in enumerate(rows + [[0, 1, 2, 3, 4]]):
        for place, which in enumerate(row):
            strike(which, at + r.normal(0, .012), .30)
            at += gap
        at += .45 if k % 2 else 0
    for k in range(4):  # then only the big one, slower
        strike(4, at + 2.5 + k * 3.4, .34 * (.86 ** k))
    far = room_ir(np.random.default_rng(7), 3.6, 2400, 900, .06, 9, .14, 110)
    drip = np.zeros((n, 2))
    beat = 1.0
    while beat < total - 1:
        add(drip, pan(modes(.25, [980, 1720, 2600], [.06, .04, .03], [1, .5, .3], r), .6), beat, .14)
        beat += float(r.choice([.72, .72, 1.44, .36]))
    return Tape(wash + drip + lp(dry, 3600, 1) * .7 + convolve(dry, far)[:n] * .5), ()


HIGH, LOW = (4, 16), (10, 22)  # hours of high and low water in Saltmarsh, as src/ui/tide.gd has them


def the_reading_of_the_table():
    """The tide table on a musical box. The call twice; then for each tide of the day a chord, high or low, and the hour counted
    out in single notes, in groups of six so that one can write it down. The call closes it."""
    r = np.random.default_rng(609)
    out_events, at = [], .8
    number = lambda name: 12 * (int(name[-1]) + 1) + {"D": 2, "A": 9, "F#": 6, "E": 4}[name[:-1]]

    def call(at):
        for beat, name in CALL:
            out_events.append((at + beat * .62, number(name) + 12, .8))
        return at + 3.6

    at = call(call(at))
    for hour in sorted(HIGH + LOW):
        up = hour in HIGH
        chord = (74, 78, 81, 86) if up else (69, 66, 62, 57)  # it climbs for high water and falls for low
        for k, note in enumerate(chord):
            out_events.append((at + k * .16, note, .75))
        at += 1.7
        for k in range(hour):
            out_events.append((at, 81 if up else 69, .62 if k % 6 else .8))
            at += .48 if k % 6 != 5 else 1.0
        at += 1.3
    at = call(at + .3)
    total = at + 3.5
    n = count(total)
    x = np.zeros((n, 2))
    for when, note, v in out_events:
        add(x, pan(musical_box(r, note, 1, v), .05 * ((note % 5) - 2)), when)
    room = room_ir(np.random.default_rng(11), .7, 2600, 1100, .01, 8, .03, 200)
    t = np.arange(n) / SR
    spring = np.zeros((n, 2))
    for k in np.arange(0, total - .1, .21):  # the fly wheel of the box
        add(spring, pan(bp(noise(r, .02), 1500, 4200, 1) * decay(.02, .012), .1), k, .05)
    static = bp(noise(r, total)[:n], 500, 3000, 1) * (.02 + .03 * np.maximum(np.sin(TAU * t / 17 + 1), 0) ** 4)
    whistle = .012 * np.sin(TAU * np.cumsum(1900 + 260 * np.sin(TAU * t / 23)) / SR) * (.5 + .5 * np.sin(TAU * t / 9))
    return Tape(x + convolve(x, room)[:n] * .3 + spring + (static + whistle)[:, None]), ()


def turbine_hall():
    """Under the dam: two machines that hum almost the same note, the water behind the wall, and the sluice when it is let go."""
    r = np.random.default_rng(611)
    total = 84.0
    n = count(total)
    t = np.arange(n) / SR
    come = np.clip(t / 10, 0, 1) * np.clip((total - t) / 8, 0, 1)
    second = np.clip((t - 16) / 12, 0, 1) * np.clip((total - 6 - t) / 9, 0, 1)
    x = np.zeros((n, 2))
    for k, (f, level) in enumerate(((50, .5), (75, .30), (100, .45), (125, .20), (150, .16), (200, .22), (250, .09), (300, .10), (400, .05))):
        wave = 1 + .25 * np.sin(TAU * t / (7 + k * 1.7) + k)
        x += pan(level * np.sin(TAU * f * t + k) * wave * come, -.3)
        x += pan(level * .9 * np.sin(TAU * (f * 1.0045) * t + k * 2) * wave * second, .35)
    whine = .035 * np.sin(TAU * np.cumsum(612 + 6 * np.sin(TAU * t / 19) - 220 * np.exp(-t / 5)) / SR) * come
    x += pan(whine, .1)
    x += bed(r, total, 260, 620, (11.0, 29.0), .5) * .30 * come[:, None]
    sluice = np.clip((t - 44) / 3.5, 0, 1) * np.clip((66 - t) / 5, 0, 1)
    x += np.stack([bp(noise(r, total)[:n], 160, 2600, 1), bp(noise(r, total)[:n], 160, 2600, 1)], 1) * .30 * sluice[:, None]
    hall = room_ir(np.random.default_rng(13), 4.8, 2400, 900, .05, 10, .12, 110)
    dry = np.zeros((n, 2))
    drop = 2.0
    while drop < total - 5:  # drops in a tiled hall, each with the little rise of a bubble
        s = times(.12)
        f0 = r.uniform(620, 1250)
        add(dry, pan(np.sin(TAU * phase(f0 * (1 + 1.6 * s))) * np.exp(-s / .022), r.uniform(-.7, .7)), drop, r.uniform(.15, .5))
        drop += r.exponential(1.5) + .25
    for at, f, level in ((14.6, 82, 1.0), (15.1, 140, .5), (43.0, 74, 1.2), (43.7, 118, .6), (66.5, 80, 1.0), (67.4, 131, .45)):  # breakers and the gate
        add(dry, pan(plate(r, 2.5, f, 26, 1.3, 1.0, .8) * .5 + lp(noise(r, 2.5), 300) * decay(2.5, .25), -.15), at, .55 * level)
    for k in range(9):  # somebody walks along the gallery and stops
        add(dry, pan(plate(r, .5, 230, 18, .16) * .5 + lp(noise(r, .5), 900) * decay(.5, .05), -.6 + k * .11), 27.5 + k * .62 + r.normal(0, .02), .22)
    return Tape(x * .5 + dry * .5 + convolve(dry, hall)[:n] * .45), ()


# ---- the programme sheet ----------------------------------------------------------------------------------

#: In the order of the masts. The last one needs all twelve.
SHEET = [
    (first_tram_out, "First Tram Out", "Perrin Holt, line 1, retired", ["For the crew that sweeps the rails before anyone wants them.",
                                                                       "Three beats to a bar, and a bell where the stop would be."]),
    (shipping_and_tides, "Shipping and Tides", "The watch at Storm Point", ["Six pips, one horn, then the report. It is in Morse code.",
                                                                          "The same report as on the day the mast fell silent. Take a pencil."]),
    (back_door_open, "Back Door Open", "Oda Brisk, from the Tallow Yard", ["Recorded in a canal bar after closing time, with whoever was left.",
                                                                       "The glasses are not part of the arrangement."]),
    (view_from_the_roof, "View from the Roof", "Engineer on duty, Meridian House", ["The city from where nobody can telephone.",
                                                                                 "Best heard on the High Line, with the windows down."]),
    (rain_and_bells, "Rain and Bells", "Sent live from Beacon Field", ["Five bells, a plain hunt, and an umbrella that belongs to the station.",
                                                                    "Nobody speaks. That was the only rule."]),
    (washing_day, "Washing Day", "Wenna Sorrel, Laundry Court", ["Two guitars on two balconies, who have never agreed on who began.",
                                                               "The brass is from the third floor."]),
    (for_the_under_tens, "For the Under-Tens", "Uncle Corm, Hollin Green", ["A quarter of an hour that lasts a minute, as all of them do.",
                                                                           "Marimba, musical box, and a cup."]),
    (farm_hour, "Farm Hour", "Hal Sedge, Long Acre", ["Milk prices were read here once. The jig was only meant to fill the gap.",
                                                         "The boot is his own."]),
    (the_reading_of_the_table, "The Reading of the Table", "No name was ever given", ["Four chords that climb mean high water, four that fall mean low.",
                                                                                    "Then count: one note for each hour. It is still correct."]),
    (slack_water, "Slack Water at Eel Stage", "Tove Lark, Saltmarsh", ["The top of the tide, when nothing moves for as long as this lasts.",
                                                                     "The bells are the channel posts. They play when they like."]),
    (turbine_hall, "Turbine Hall", "Night shift, the Glassback dam", ["Two machines that hum almost the same note.",
                                                                    "At half time somebody opens the sluice."]),
    (nobody_on_the_pass, "Nobody on the Pass", "Isa Moss, mountain road", ["Felt piano, a horn with its hat on, and the wind at the door.",
                                                                          "For whoever is driving at this hour, and why."]),
    (all_twelve, "All Twelve", "Everybody", ["It starts with the call sign alone. Every four bars another mast joins in.",
                                           "Written for the day the last one came back."]),
]
