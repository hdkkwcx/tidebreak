"""Stereo beds. Everything is written on a circular time axis, so each file loops without a seam."""
from catalogue import sound
from dsp import *
from effects_foot import bubbles
from effects_object import clack, plate
import effects_object

LENGTH = 48.0


def wide(r, seconds, response, slow=(0.5, 1.0), rate=(1, 8), width=1.0):
    """Two partly independent channels of shaped noise that breathe separately."""
    n = count(seconds)
    mid = ring_shape(n, response, r)
    side = ring_shape(n, response, r) * width * 0.7
    x = np.stack([mid + side, mid - side], axis=1)
    for c in (0, 1):
        x[:, c] *= ring_lfo(n, r, *slow, *rate)
    return x


def place(r, bed, mono, at, position, gain, ir=None):
    """Sets one event in the scene with its own direction and distance."""
    x = pan(mono, position)
    if ir is not None:
        x = convolve(x * 0.5, ir) + np.pad(x * 0.5, ((0, len(ir) - 1), (0, 0)))
    ring_add(bed, x, at, gain)


def passing(r, seconds, distance):
    """A vehicle going by: noise and a low engine note that swell, move across and drop in pitch."""
    t = times(seconds) - seconds / 2
    speed = r.uniform(9, 16)
    away = np.sqrt(distance ** 2 + (speed * t) ** 2)
    level = distance / away
    shift = 1 - speed * (speed * t / away) / 343
    road = svf(noise(r, seconds), 260 + 1700 * level ** 1.4, 0.5) * level ** 1.5
    f = r.uniform(48, 82)
    c = phase(f * shift)
    hum = sum(np.sin(TAU * k * c + k) / k for k in range(1, 9)) * level ** 1.3
    x = (road + 0.16 * hum) * np.sin(np.linspace(0, math.pi, len(t))) ** 0.5
    side = np.clip(speed * t / (distance * 2.2), -0.95, 0.95) * r.choice([-1, 1])
    return pan(x, side)


@sound("amb_streets", "ambience", loop=True, ogg=True)
def _(r, i):
    s = LENGTH
    bed = 0.5 * wide(r, s, band(40, 260, 2, -3), (0.6, 1.0), (2, 14))
    bed += 0.07 * wide(r, s, band(400, 1800, 2, -4), (0.5, 1.0), (3, 18))
    space = room_ir(r, 1.6, 2600, 800, 0.03, 10, 0.12)
    for k in range(17):
        x = passing(r, r.uniform(4.5, 8), r.uniform(9, 34))
        ring_add(bed, x, k * s / 17 + r.uniform(0, 2), r.uniform(0.6, 1.7))
    for _ in range(4):  # horns several blocks away
        f = r.choice([392, 440, 466, 349])
        horn = effects_object._horn(r, 0.5, (f, f * 1.25), 1200, 0) * np.hanning(count(0.5)) ** 0.2
        place(r, bed, lp(horn[:count(r.uniform(0.15, 0.4))], 1100, 1), r.uniform(0, s), r.uniform(-.9, .9), 0.12, space)
    for _ in range(26):  # shutters, bins, doors, crates
        hit = r.choice([0, 1, 2])
        x = (lp(clack(r, r.uniform(400, 1300), 0.2, 0.08, 0.6), 2200) if hit else
             modes(0.4, [r.uniform(70, 140), r.uniform(180, 300)], [0.16, 0.1], [1, .5], r, 0.002))
        place(r, bed, x, r.uniform(0, s), r.uniform(-1, 1), r.uniform(0.12, 0.45), space)
    ring_add(bed, crowd(r, s), 0, 0.4)
    return bed


def crowd(r, seconds):
    """Wordless murmur: many voices as pulses through drifting vowel resonances, too far away to make out."""
    bed = np.zeros((count(seconds), 2))
    for _ in range(int(seconds * 5)):
        length = r.uniform(0.5, 1.6)
        base = r.choice([r.uniform(95, 145), r.uniform(170, 240)])
        pitch = base * (1 + 0.12 * lp(noise(r, length), 3) * 18)
        c = phase(np.clip(pitch, 70, 340))
        x = np.sin(TAU * c) + sum(np.sin(TAU * h * c + h) / h for h in range(2, 14))
        syllables = np.clip(np.sin(math.pi * phase(curve(length, [(0, r.uniform(3, 6)), (length, r.uniform(3, 6))]))), -1, 1) ** 2
        first = smooth_curve(length, [(0, r.uniform(320, 750)), (length / 2, r.uniform(320, 750)), (length, r.uniform(320, 750))])
        x = svf(x, first, 4, "bp") + 0.6 * svf(x, first * 2.2, 5, "bp")
        ring_add(bed, pan(lp(x, 1500) * syllables * np.hanning(len(x)) ** 0.4, r.uniform(-1, 1)), r.uniform(0, seconds), r.uniform(.2, 1) ** 2)
    return bed


@sound("amb_harbour", "ambience", loop=True, ogg=True)
def _(r, i):
    s = LENGTH
    n = count(s)
    bed = 0.3 * wide(r, s, band(45, 220, 2, -3), (0.7, 1.0), (1, 9))
    t = np.arange(n) / SR
    for f, g, side in ((58.0, .22, -.4), (87.5, .13, -.4), (116.0, .1, -.3), (43.5, .18, .5), (130.5, .06, .5)):
        ring_add(bed, pan(np.sin(TAU * round(f * s) / s * t + r.random() * 6) * ring_lfo(n, r, .6, 1, 2, 9), side), 0, g)  # moored engines
    for _ in range(int(s * 1.5)):  # small waves under the quay
        length = r.uniform(0.6, 1.7)
        env = np.hanning(count(length)) ** 1.6
        x = svf(noise(r, length), 260 + 900 * env, 0.9, "bp") * env
        x += 0.9 * bubbles(r, length, 22, 180, 900, env + 1e-6)
        ring_add(bed, pan(x, r.uniform(-1, 1)), r.uniform(0, s), r.uniform(0.4, 1.4))
    space = room_ir(r, 2.2, 3000, 900, 0.05, 8, 0.2)
    for mast in range(3):  # halyards tapping on masts, each with its own note and habit
        f, side, at = r.uniform(900, 1700), r.uniform(-.9, .9), r.uniform(0, 4)
        while at < s - 1:
            for _ in range(r.integers(2, 7)):
                ring = modes(0.5, [f, f * 2.76, f * 5.4], [.3, .16, .08], [1, .5, .25], r)
                place(r, bed, ring, at, side, r.uniform(0.08, 0.2), None)
                at += r.uniform(0.16, 0.5)
            at += r.uniform(3, 9)
    for _ in range(9):  # timber fenders and mooring ropes taking load
        x = effects_object.creak(r, r.uniform(0.5, 1.3), 180, 620)
        place(r, bed, x, r.uniform(0, s), r.uniform(-.8, .8), r.uniform(0.15, 0.4), space)
    for _ in range(4):
        x = plate(r, 1.6, r.uniform(60, 95), 26, 1.4, 1, 0.9)
        place(r, bed, lp(x, 1100, 1), r.uniform(0, s), r.uniform(-.8, .8), 0.5, space)  # containers, far across
    return bed


@sound("amb_industry", "ambience", loop=True, ogg=True)
def _(r, i):
    s = LENGTH
    n = count(s)
    t = np.arange(n) / SR
    bed = 0.4 * wide(r, s, band(35, 220, 2, -3), (0.8, 1.0), (2, 10))
    bed += 0.07 * wide(r, s, band(1200, 5000, 2, -3), (0.2, 1.0), (4, 22))  # steam everywhere
    for f, g, side in ((50, .5, 0), (100, .42, .2), (150, .14, -.2), (200, .2, .3), (300, .08, -.4), (71.5, .3, -.6), (143, .16, -.6), (214.5, .06, -.6)):
        ring_add(bed, pan(np.sin(TAU * round(f * s) / s * t + r.random() * 6) * ring_lfo(n, r, .7, 1, 2, 8), side), 0, g * .5)
    fan = ring_shape(n, band(180, 900, 1, -3), r) * (0.75 + 0.25 * np.cos(TAU * round(6.2 * s) / s * t))
    ring_add(bed, pan(fan, 0.55), 0, 0.12)
    space = room_ir(r, 2.8, 2600, 700, 0.04, 12, 0.18)
    beat = s / 32
    for k in range(32):  # a pump that never quite varies
        x = modes(0.5, [62, 118, 240], [.3, .18, .1], [1, .6, .3], r, 0.004) + 0.15 * lp(clack(r, 500, 0.5, 0.1), 1500)
        place(r, bed, x, k * beat + r.normal() * 0.006, -0.5, 0.55, space)
        place(r, bed, lp(noise(r, 0.35), 900, 1) * np.hanning(count(0.35)), k * beat + 0.6, -0.45, 0.3, space)
    for _ in range(9):
        x = plate(r, 1.8, r.uniform(90, 260), 24, 1.2, 1, .8)
        place(r, bed, lp(x, 2400, 1), r.uniform(0, s), r.uniform(-1, 1), r.uniform(0.2, 0.55), space)
    for _ in range(4):
        length = r.uniform(1.5, 3.5)
        env = curve(length, [(0, 0), (.2, 1), (length * .6, .6), (length, 0)])
        place(r, bed, bp(noise(r, length), 1500, 6500, 1) * env, r.uniform(0, s), r.uniform(-1, 1), 0.3, space)
    return bed


@sound("amb_coast", "ambience", loop=True, ogg=True)
def _(r, i):
    s = LENGTH
    n = count(s)
    bed = 0.22 * wide(r, s, band(35, 240, 2, -2), (0.55, 1.0), (2, 12))  # open water
    bed += 0.05 * wide(r, s, band(400, 2600, 2, -4), (0.5, 1.0), (2, 12))
    at = 0.0
    while at < s - 3:
        length, size, side = r.uniform(7.5, 10.5), r.uniform(0.55, 1.0), r.uniform(-.5, .5)
        rise = length * r.uniform(0.3, 0.38)
        env = curve(length, [(0, 0), (rise * .7, .28), (rise, 1), (rise + .9, .62), (length * .75, .25), (length, 0)]) ** 1.5
        cutoff = curve(length, [(0, 260), (rise * .8, 650), (rise + .1, 5200), (rise + 1.5, 3600), (length, 1800)])
        left, right = (svf(noise(r, length), cutoff * q, 0.6) for q in (1.0, 0.93))
        x = np.stack([left, right], 1) * env[:, None] * size
        thud = lp(noise(r, 0.9), 130) * decay(0.9, 0.7, 0.05)
        ring_add(x, pan(thud, side), rise - .05, 1.6 * size)
        ring_add(bed, x, at, 0.9)
        pull = curve(length * .5, [(0, 0), (1.0, 1), (length * .5, 0)])  # backwash dragging black sand and pebbles
        ring_add(bed, pan(grains(r, length * .5, 900, 900, 5000, (0.0004, 0.002), pull + 1e-6, 2.5), side * -.6), at + rise + .8, 0.24 * size)
        ring_add(bed, pan(hp(noise(r, length * .5), 3200, 1) * pull ** 1.5, side), at + rise + .6, 0.045 * size)
        at += r.uniform(5.2, 8.2)
    return bed


@sound("amb_wind", "ambience", loop=True, ogg=True)
def _(r, i):
    s = LENGTH
    n = count(s)
    gust = ring_lfo(n, r, 0.0, 1.0, 2, 13) ** 1.3
    bed = np.zeros((n, 2))
    raw = [ring_shape(n, band(50, 5000, 1, -4), r) for _ in range(2)]
    for c in (0, 1):
        # The filter is run twice round the loop so that its state at the end matches its state at the start.
        twice = lambda y: np.r_[y, y]
        shift = np.roll(gust, int(SR * 0.21 * c))
        bed[:, c] = svf(twice(raw[c]), twice(170 + 750 * shift), 0.9)[n:] * (0.25 + shift)
        bed[:, c] += svf(twice(raw[c]), twice(330 + 420 * shift), 7, "bp")[n:] * shift ** 2 * 0.35  # wires and eaves
        bed[:, c] += svf(twice(raw[1 - c]), twice(720 + 700 * shift), 11, "bp")[n:] * shift ** 3 * 0.14
    return bed


def _rain(heavy):
    def make(r, i):
        s = 36.0
        n = count(s)
        bed = (0.75 if heavy else 0.34) * wide(r, s, band(500, 9500, 1, -1.5), (0.85, 1.0), (3, 20))
        bed += (0.6 if heavy else 0.2) * wide(r, s, band(90, 500, 1, -2), (0.8, 1.0), (3, 20))
        for c in (0, 1):
            drops = grains(r, s, 1500 if heavy else 700, 1200, 9500, (0.0002, 0.0011), None, 5)
            ring_add(bed[:, c], drops, 0, 1.6 if heavy else 1.5)
        for c in (0, 1):  # puddles and gutters
            ring_add(bed[:, c], bubbles(r, s, 45 if heavy else 16, 700, 3200), 0, 0.35)
        drip_at = r.uniform(0, 1)  # one drip on something tin
        while drip_at < s - .3:
            ring_add(bed, pan(modes(.2, [1240, 2110, 3370], [.05, .04, .03], [1, .6, .4], r), 0.6), drip_at, 0.12)
            drip_at += r.choice([0.62, 0.62, 1.24]) * r.uniform(.97, 1.03)
        return bed
    return make


sound("amb_rain", "ambience", loop=True, ogg=True)(_rain(False))
sound("amb_rain_heavy", "ambience", loop=True, ogg=True)(_rain(True))


@sound("amb_night", "ambience", loop=True, ogg=True)
def _(r, i):
    """Warm evening insects over a very quiet town."""
    s = 40.0
    n = count(s)
    t = np.arange(n) / SR
    bed = 0.3 * wide(r, s, band(60, 260, 2, -4), (0.6, 1.0), (1, 6))
    for k in range(6):
        f, rate, side = r.uniform(3700, 4900), r.uniform(1.4, 2.3), r.uniform(-1, 1)
        bursts = round(rate * s)
        cycle = (t * bursts / s + r.random()) % 1
        pulse = (np.sin(TAU * (cycle * 7)) > 0) * (cycle < 0.43)
        pulse = ring_filter(pulse.astype(float), lambda q: 1 / (1 + (q / 180) ** 2))
        chirp = np.sin(TAU * round(f * s) / s * t) * pulse * ring_lfo(n, r, 0, 1, 1, 5)
        ring_add(bed, pan(chirp, side), 0, 0.22)
    return bed


@sound("thunder", "spot", 4, level=-12, volume=0, reach=3000, unit=900.0)
def _(r, i):
    near = i % 2 == 0
    s = 7.0
    out = silence(s)
    if near:
        for _ in range(6):
            add(out, hp(noise(r, .12), 500, 1) * decay(.12, .06, .0003), r.uniform(0, .14), r.uniform(.4, 1))
    for _ in range(24):
        length = r.uniform(.8, 2.8)
        at = r.exponential(1.3) + (0.05 if near else .4)
        env = curve(length, [(0, 0), (length * .15, 1), (length, 0)]) ** 1.6
        add(out, svf(noise(r, length), r.uniform(70, 420 if near else 200) * (0.4 + env), .7) * env, at, 2.6 * math.exp(-at / 2.6))
    return fade(drive(out, 1.2), 0.002, 1.6)
