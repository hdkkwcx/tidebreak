"""The score: one 48-bar piece in three layers that share every bar line, so the game can fade between them at any moment.

calm is the harmony and a sparse tune; tension adds a restless pulse over the same changes; chase adds drums, bass and brass.
"""
import numpy as np

from dsp import *
from .band import Song, near, parse_chord, voicing
from .instruments import *

BARS = 48
CHANGES = ("Dm9 | Dm9 | Bbmaj7 | Bbmaj7 | Gm9 | Gm9 | A7#5 | A7#5 | Dm9 | Dm9 | Fmaj7 | C/E | Bbmaj7 | Gm9 | Em7b5 | A7#5 | "
           "Bbmaj7 | C6 | Dm9 | Dm9 | Bbmaj7 | C6 | Fmaj7 | A7#5 | Gm9 | Gm9 | Dm9 | Dm9 | Em7b5 | Em7b5 | A7#5 | A7#5 | "
           "Dm9 | Dm9 | Bbmaj7 | Bbmaj7 | Gm9 | Gm9 | A7#5 | A7#5 | Bbmaj7 | C6 | Am7 | Dm9 | Gm9 | Em7b5 | A7#5 | A7#5")


def paper(title, seed):
    s = Song(title, 104, BARS, swing=0, grid=.25, seed=seed, loop=True)
    s.changes(0, CHANGES)
    return s


def calm():
    s = paper("Port Maren, calm", 1041)
    s.room = room_ir(np.random.default_rng(31), 3.8, 3600, 1200, .03, 8, .08, 180)
    s.echo = dict(beats=1.5, feedback=.4, tone=2000)
    bed = s.track("pad", -23, reverb=.5, low=110)
    glass = s.track("glass", -27, reverb=.6, low=250)
    s.chords(bed, pad, 0, CHANGES, [(0, 99, 1)], 4, 50, 70, .7, bright=650, attack=1.0, release=2.2)
    s.chords(glass, glass_pad, 0, CHANGES, [(0, 99, 1)], 3, 64, 82, .6)
    keys = s.track("piano", -20, pan=-.1, reverb=.5, echo=.25)
    keys.melody(felt, 0, ".:2 D5:1 E5:1 | A4:4 | .:2 D5:1 F5:1 | A5:4 | .:2 Bb4:1 D5:1 | F5:3 .:1 | C#5:4 | .:4 | "
                         ".:2 D5:1 E5:1 | A5:4 | .:2 G5:1 E5:1 | C5:4 | .:1 D5:1 F5:1 A5:1 | G5:3 .:1 | E5:2 D5:2 | C#5:4 |", .5)
    keys.melody(felt, 16, "D5:1.5 F5:.5 A5:2 | G5:3 E5:1 | F5:1.5 E5:.5 D5:2 | A4:4 | D5:1.5 F5:.5 Bb5:2 | A5:2 G5:2 | E5:1.5 C5:.5 A4:2 | C#5:4 | "
                          ".:2 D5:1 F5:1 | A5:4 | .:2 F5:1 E5:1 | D5:4 | .:2 Bb4:1 D5:1 | G5:4 | F5:2 C#5:2 | A4:4 |", .55)
    keys.melody(felt, 32, ".:4 | .:2 E5:1 D5:1 | .:4 | .:2 F5:1 A5:1 | .:4 | .:2 D5:1 Bb4:1 | .:4 | .:2 F5:1 C#5:1 | "
                          "D5:1.5 F5:.5 A5:2 | G5:2 E5:2 | C5:1.5 E5:.5 G5:2 | F5:2 A4:2 | Bb4:2 D5:2 | E5:2 G5:2 | F5:4 | C#5:4 |", .5)
    low = s.track("bass", -25, reverb=.2)
    s.bass(low, upright, 0, BARS, [[(0, "r", 3.6, .8)]], 36)
    return s, ("piano",)


def tension():
    s = paper("Port Maren, tension", 1042)
    s.room = room_ir(np.random.default_rng(33), 2.0, 4000, 1400, .02, 8, .06, 200)
    s.echo = dict(beats=.75, feedback=.45, tone=1800)
    pulse = s.track("pulse", -21, high=2600, reverb=.1, echo=.12)
    for bar in range(BARS):
        bass, root, tones = parse_chord(s.chord_at(bar))
        low = near(bass, 38)
        fifth = low + 7 if (root + 7) % 12 in tones else low + (6 if (root + 6) % 12 in tones else 8)
        for i in range(8):
            note = {3: low + 12, 6: fifth}.get(i, low)
            pulse.play(pulse_bass, bar, i * .5, note, .4, (.85 if i in (0, 3, 6) else .55) * (.85 + .15 * (bar % 8) / 7))
    tick = s.track("ticks", -29, pan=.3, reverb=.25, echo=.2)
    tick.drum(rim, range(BARS), "..-...o...-..o.. ..-...o..-o....o", velocity=.7)
    tick.drum(hat, range(BARS), "o-o-o-o-o-o-o-o-", velocity=.45)
    deep = s.track("drum", -24, reverb=.35)
    deep.drum(big_drum, range(BARS), "x.........o..... ................", note=31)
    deep.drum(tom, range(BARS), "................ ..........o..o.x", note=45, velocity=.7)
    strings = s.track("strings", -25, reverb=.4, low=220)
    for start in range(0, BARS, 8):  # a held note that climbs by steps against the harmony, then lets go
        for k in range(4):
            symbol = s.chord_at(start + k * 2)
            tones = parse_chord(symbol)[2]
            goal = 69 + k * 3
            note = min((goal + d for d in range(-4, 5)), key=lambda n: (n % 12 not in tones, abs(n - goal)))
            for side, detune in ((-.5, 0), (.5, 12)):
                strings.play(pad, start + k * 2, 0, note + detune, 7.6, .45 + k * .12, side=side, bright=1500 + 300 * k, attack=1.6, release=.8)
    keys = s.track("figure", -27, pan=-.35, reverb=.35, echo=.35)
    previous = None
    for bar in range(BARS):
        previous = voicing(s.chord_at(bar), previous, 4, 62, 81)
        if bar % 8 < 6:
            for beat, k in ((.5, 0), (1.25, 2), (2, 1), (2.75, 3)):
                keys.play(marimba, bar, beat, previous[k], .3, .6)
    return s, ("strings",)


def chase():
    s = paper("Port Maren, chase", 1043)
    s.room = room_ir(np.random.default_rng(35), 1.5, 5000, 1800, .015, 10, .05, 200)
    kick_ = s.track("kick", -20, tight=.001)
    kick_.drum(kick_tight, range(BARS), "X..x..x.X..x..o. X..x..x.X.x...oo")
    back = s.track("snare", -22, reverb=.25)
    back.drum(snare, range(BARS), "....X..-.-..X..- ....X..-.-..X.ox")
    hats = s.track("hats", -28, pan=.25)
    hats.drum(hat, range(BARS), "xoxoxoxoxoxoxoxo", velocity=.7)
    toms = s.track("toms", -24, pan=-.2, reverb=.3)
    for bar in range(BARS):
        if bar % 8 == 7:
            for beat, note, v in ((0, 57, .7), (.5, 57, .6), (.75, 57, .6), (1, 52, .8), (1.5, 52, .7), (2, 47, .9), (2.5, 47, .7), (2.75, 47, .8), (3, 43, 1), (3.5, 43, .9)):
                toms.play(tom, bar, beat, note, .3, v)
        elif bar % 2:
            toms.drum(big_drum, [bar], "x.....x...x.....", note=38, velocity=.8)
    iron = s.track("metal", -29, pan=-.45, reverb=.3)
    iron.drum(cowbell, range(BARS), "x..x..x...x.x... ..x..x..x..x..x.", velocity=.7)
    top = s.track("crash", -30, pan=.35, reverb=.35)
    for bar in range(0, BARS, 8):
        top.play(crash, bar, 0, 60, 4, .9)
    low = s.track("bass", -19.5, squash=3, high=3200)
    for bar in range(BARS):
        bass, root, tones = parse_chord(s.chord_at(bar))
        n = near(bass, 38)
        seventh = n + next(((t - bass) % 12 for t in tones if (t - root) % 12 in (9, 10, 11)), 12)
        for beat, note, v in ((0, n, 1), (.5, n, .7), (.75, n, .8), (1.5, n + 12, .9), (2, n, .85), (2.25, n, .6), (2.75, n, .9), (3.25, seventh, .85), (3.5, n + 12, .8)):
            low.play(pulse_bass, bar, beat, note, .3, v)
    hits = s.track("brass", -20, reverb=.3, squash=2)
    ensemble, sides = (trumpet, trumpet, trombone, trombone), (-.15, .4, -.45, .2)
    short = "D5!:.5 .:.25 D5:.25 .:.5 F5:.5 .:.5 E5!:.5 D5:.5 .:.5 | .:4 | F5!:.5 .:.25 F5:.25 .:.5 A5:.5 .:.5 G5!:.5 F5:.5 .:.5 | .:4 | "
    hits.section(ensemble, 0, short + "D5!:.5 .:.25 D5:.25 .:.5 F5:.5 .:.5 A5!:.5 Bb5:.5 .:.5 | .:4 | A5!:1.5 G5:.5 F5:1 C#5:1 | A4:2 .:2 |", .9, sides)
    hits.section(ensemble, 8, short[:short.index("F5!:.5 .:.25 F5")] + "C5!:.5 .:.25 E5:.25 .:.5 A5:.5 .:.5 G5!:.5 E5:.5 .:.5 | G5:2 .:2 | "
                 "F5!:.5 .:.25 F5:.25 .:.5 D5:.5 .:.5 F5!:.5 A5:.5 .:.5 | Bb5:2 .:2 | G5!:1.5 E5:.5 D5:1 Bb4:1 | C#5:2 F5:2 |", .9, sides)
    tune = s.track("horns", -19.5, pan=.05, reverb=.35)
    long_ = "D5:3 F5:1 | E5:3 C5:1 | D5:2 F5:1 A5:1 | A5:4 | Bb5:3 A5:1 | G5:3 E5:1 | F5:2 E5:1 C5:1 | C#5:4 | D5:3 Bb4:1 | D5:2 G5:2 | F5:3 E5:1 | D5:4 | G5:3 Bb5:1 | Bb5:2 G5:2 | F5:2 C#5:2 | A4:3 .:1 |"
    tune.melody(trombone, 16, long_, .85, shift=-12), tune.melody(trumpet, 16, long_, .7)
    hits.section(ensemble, 32, short + "D5!:.5 .:.25 D5:.25 .:.5 F5:.5 .:.5 A5!:.5 Bb5:.5 .:.5 | .:4 | A5!:1.5 G5:.5 F5:1 C#5:1 | A4:2 .:2 |", .95, sides)
    hits.section(ensemble, 40, "D5!:1 F5:1 Bb5:1.5 .:.5 | C5!:1 E5:1 A5:1.5 .:.5 | C5!:1 E5:1 G5:1.5 .:.5 | F5!:1 D5:1 A4:1.5 .:.5 | "
                 "Bb4!:.5 D5:.5 G5:.5 Bb5:.5 A5:1 F5:1 | E5!:.5 G5:.5 Bb5:.5 D6:.5 Bb5:1 G5:1 | A5!:2 F5:2 | C#5:1 E#5:1 A5:1 .:1 |".replace("E#5", "F5"), .95, sides)
    return s, ("brass", "horns")
