"""Interface sounds share one material: a small wooden-glass bar tuned to D dorian, with air around it."""
from catalogue import sound
from dsp import *

NOTE = {"D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "A4": 440.0, "B4": 493.88, "C5": 523.25, "D5": 587.33,
        "E5": 659.26, "F5": 698.46, "G5": 783.99, "A5": 880.0, "B5": 987.77, "C6": 1046.5, "D6": 1174.66, "A3": 220.0,
        "D3": 146.83, "A2": 110.0, "Bb3": 233.08, "Eb4": 311.13, "Ab3": 207.65}


def bar(r, name, seconds=0.9, soft=0.0):
    f = NOTE[name]
    x = modes(seconds, [f, f * 2.0, f * 3.98, f * 6.7, f * 9.9], [seconds * .8, seconds * .5, seconds * .28, .07, .04],
              [1, .16, .3 * (1 - soft), .13 * (1 - soft), .06 * (1 - soft)], None, 0.0012 + soft * .008)
    knock = bp(noise(r, 0.02), 700, 3200, 1) * decay(0.02, 0.012)
    return add(x, knock, 0, 0.22 * (1 - soft))


def phrase(r, notes, seconds, wet=0.22, room=1.1):
    out = np.zeros((count(seconds), 2))
    for at, name, gain, side in notes:
        add(out, pan(bar(r, name, min(1.4, seconds - at)), side), at, gain)
    tail = convolve(out, room_ir(r, room, 5000, 1500, .012, 6, .04, 250))[:len(out)]
    return fade(out + tail * wet, 0.0005, min(.3, seconds * .3))


@sound("ui_move", "interface", level=-28)
def _(r, i):
    return phrase(r, [(0, "D5", .6, 0)], 0.16, 0.08)


@sound("ui_confirm", "interface", level=-23)
def _(r, i):
    return phrase(r, [(0, "A4", .7, -.15), (.06, "D5", 1, .15)], 0.5)


@sound("ui_back", "interface", level=-24)
def _(r, i):
    return phrase(r, [(0, "D5", .7, .15), (.06, "G4", .9, -.15)], 0.42)


@sound("ui_error", "interface", level=-22)
def _(r, i):
    return phrase(r, [(0, "Eb4", 1, 0), (0, "D4", 1, 0), (.12, "Eb4", .8, 0), (.12, "D4", .8, 0)], 0.42, 0.1)


@sound("ui_open", "interface", level=-24)
def _(r, i):
    out = phrase(r, [(0, "D4", .6, -.4), (.045, "A4", .7, 0), (.09, "E5", .8, .4)], 0.7)
    return out + pan(fade(svf(noise(r, .7), curve(.7, [(0, 500), (.2, 3500), (.7, 900)]), 1.2, "bp") * np.hanning(count(.7)) ** 2, .02, .1), 0) * .1


@sound("ui_close", "interface", level=-25)
def _(r, i):
    return phrase(r, [(0, "E5", .6, .4), (.045, "A4", .7, 0), (.09, "D4", .8, -.4)], 0.55)


@sound("ui_notify", "interface")
def _(r, i):
    return phrase(r, [(0, "A4", .8, -.2), (.11, "E5", .9, .1), (.22, "B4", .8, .2)], 1.1, 0.35)


@sound("ui_waypoint", "interface", level=-22)
def _(r, i):
    return phrase(r, [(0, "G5", .8, 0), (.09, "D5", .7, 0)], 0.5, 0.2)


@sound("ui_money", "interface", 2)
def _(r, i):
    out = phrase(r, [(0, "D5", .6, -.2), (.05, "G5", .7, 0), (.10, "B5", .8, .2)], 0.8)
    for _ in range(8):  # coins
        f = r.uniform(3400, 6200)
        add(out, pan(modes(.25, [f, f * 1.43, f * 2.2], [.16, .1, .06], [1, .6, .3], r), r.uniform(-.4, .4)), r.uniform(0.02, .3), .12)
    return out


@sound("ui_spend", "interface", level=-23)
def _(r, i):
    return phrase(r, [(0, "B4", .7, 0), (.07, "G4", .8, 0), (.14, "D4", .8, 0)], 0.6)


@sound("ui_phone", "interface", ogg=True, loop=True, level=-21)
def _(r, i):
    """Ringing phone: one bar of five against a held note, then a rest."""
    out = np.zeros((count(2.8), 2))
    for at, name in ((0, "D5"), (.15, "A5"), (.30, "E5"), (.60, "D5"), (.75, "B5"), (.90, "A5"), (1.2, "E5")):
        ring_add(out, pan(bar(r, name, .6), 0.1), at, .8)
    return out + ring_convolve(out, room_ir(r, .7, 5000, 1500, .01, 6, .03, 300)) * .15


def swell(r, seconds, names, bright):
    """Slow chord made of detuned partials that opens and closes."""
    t = times(seconds)
    env = np.sin(np.linspace(0, math.pi, len(t))) ** 1.2
    out = np.zeros((len(t), 2))
    for k, name in enumerate(names):
        for d in (-.004, 0, .0045):
            c = NOTE[name] * (1 + d) * t
            x = sum(np.sin(TAU * h * c + r.random() * 6) / h ** 1.3 * (1 if h * NOTE[name] < bright else .15) for h in range(1, 9))
            out += pan(x, np.clip(d * 160, -.8, .8)) * .12
    return out * env[:, None]


@sound("ui_mission_start", "interface", ogg=True, level=-17)
def _(r, i):
    s = 3.4
    out = swell(r, s, ("D3", "A3", "E4"), 900)
    add(out, phrase(r, [(0, "D4", 1, -.3), (.36, "A4", 1, 0), (.54, "B4", .8, .1), (.72, "E5", 1, .3)], 2.6, .4, 2.0), .1, 1)
    add(out, pan(np.sin(TAU * phase(smooth_curve(1.2, [(0, 90), (.08, 55), (1.2, 46)]))) * decay(1.2, 1.1, .004), 0), .1, .9)
    return fade(out, .02, .8)


@sound("ui_mission_complete", "interface", ogg=True, level=-16)
def _(r, i):
    s = 4.6
    out = add(np.zeros((count(s), 2)), swell(r, 3.6, ("D3", "A3", "F4", "C5"), 1300), .7, 1)
    notes = [(0, "D4", 1, -.3), (.16, "F4", .9, -.1), (.32, "A4", 1, .1), (.64, "G4", .8, 0), (.80, "C5", 1, .2), (1.12, "E5", .9, .3), (1.44, "D5", 1.1, 0), (1.44, "A4", .8, -.2), (1.44, "F4", .8, .2)]
    return fade(add(out, phrase(r, notes, 4.4, .4, 2.2), .05, 1), .002, 1.0)


@sound("ui_mission_failed", "interface", ogg=True, level=-17)
def _(r, i):
    s = 4.0
    out = swell(r, s, ("D3", "Ab3", "Eb4"), 700)
    add(out, phrase(r, [(0, "A4", 1, .2), (.3, "Eb4", 1, 0), (.7, "D4", 1, -.2)], 3.4, .4, 2.4), .1, .9)
    low = np.sin(TAU * phase(smooth_curve(2.5, [(0, 74), (2.5, 38)]))) * decay(2.5, 2.2, .01)
    return fade(add(out, pan(low, 0), .75, 1.1), .02, 1.0)


@sound("ui_heat_up", "interface", ogg=True, level=-18)
def _(r, i):
    s = 1.5
    out = np.zeros((count(s), 2))
    thud = np.sin(TAU * phase(smooth_curve(.6, [(0, 130), (.05, 62), (.6, 44)]))) * decay(.6, .5, .002)
    for at, g in ((0, 1), (.17, .75)):
        add(out, pan(thud, 0), at, g)
    return fade(add(out, phrase(r, [(0, "Bb3", 1, -.2), (0, "E4", .9, .2), (.17, "Eb4", 1, 0), (.17, "A4", .9, 0)], 1.3, .3), 0, .9), .001, .4)


@sound("ui_heat_clear", "interface", ogg=True, level=-19)
def _(r, i):
    out = swell(r, 2.2, ("D3", "A3", "E4"), 700) * .8
    return fade(add(out, phrase(r, [(0, "E5", .8, .2), (.16, "B4", .8, 0), (.32, "A4", .9, -.2)], 2.0, .4, 1.8), .05, .8), .01, .6)


@sound("radio_tune", "interface", 3, level=-24)
def _(r, i):
    """Dial sweep between stations: static, a whistle sliding through zero beat, fragments of band noise."""
    s = 0.7
    sweep = np.abs(curve(s, [(0, r.uniform(1800, 2600)), (r.uniform(.3, .45), 0), (s, r.uniform(1200, 2400))])) + 40
    whistle = np.sin(TAU * phase(sweep)) * .22 * curve(s, [(0, .2), (.35, 1), (s, 0)])
    static = bp(noise(r, s), 500, 5200, 1) * (0.5 + 0.5 * np.abs(lp(noise(r, s), 25)) * 14)
    env = curve(s, [(0, 0), (.02, 1), (.5, .8), (s, 0)])
    return fade((static * .5 + whistle) * env, .005, .06)
