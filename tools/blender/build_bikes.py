"""Builds Tidebreak's motorcycles and the rider's helmet from code, with the same parts, finishes and lamp channels as the cars.

blender -b --python-exit-code 1 -P tools/blender/build_bikes.py -- [id ...]

Bike space is car space: x right, y up from the ground, forward -Z, metres, standing upright.
Output: assets/vehicles/<id>.glb with nodes Body, Glass, LightsRear, Fork (all that turns with the bar; origin on the steering axis),
ForkLow (what goes up and down with the front wheel; origin on its hub), Swing (the rear arm; origin on its pivot), Stand (folded down;
origin on its hinge), WheelF, WheelR, a one-mesh Far version and Hull* collision points. The helmet's origin is the base of the skull.
The numbers that the game needs too (hubs, steering axis, grips, pegs) are repeated in the .tres files.
All names, liveries and shapes are invented for this game.
"""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from build_aircraft import Loft, lines, write_hull
from vehicle_kit import *  # noqa: F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
PAINT_LOOK = Look("ffffff", 0.0, 0.3, slot=PAINT)
TYRE = Look("17181a", 0.0, 0.86)
TRIM = Look("17181a", 0.0, 0.62)
GLOSS = Look("0a0b0c", 0.1, 0.12)
CHROME = Look("d8dadc", 1.0, 0.12)
SATIN = Look("8f9396", 1.0, 0.34)
STEEL = Look("6f7376", 0.9, 0.45)
ALLOY = Look("5b5f63", 0.85, 0.42)
CAST = Look("2e3134", 0.6, 0.5)
GOLD = Look("a8823a", 1.0, 0.3)
BURNT = Look("7a6a58", 1.0, 0.36)
SEAT = Look("1d1b1a", 0.0, 0.8)
TAN = Look("6b4227", 0.0, 0.7)
CREAM = Look("e6dfca", 0.0, 0.32)
PLATE = Look("e9e6d8", 0.0, 0.45)
INK = Look("16302f", 0.0, 0.5)
PANE = Look("0d1512", 0.0, 0.04, slot=GLASS)
CLEAR = Look("dfe8ea", 0.0, 0.03, slot=GLASS)
MIRROR = Look("aeb9c0", 1.0, 0.03)
DIAL = Look("4a5a50", 0.0, 0.2, RUNNING)  # dark, or it outshines the headlamp at night
HEAD_LAMP = Look("fff6e2", 0.0, 0.2, HEAD)
RING_LAMP = Look("ffffff", 0.0, 0.2, RUNNING)
TAIL_LAMP = Look("ff1c12", 0.0, 0.25, TAIL)
BRAKE_LAMP = Look("ff1c12", 0.0, 0.25, BRAKE)
AMBER = Look("ff9a2e", 0.0, 0.25, SIGNAL_R)  # drawn on the right; the mirrored one becomes the left


class Bike:
    def __init__(self, spec, far=False):
        self.s, self.far = spec, far
        self.parts = {}
        rake = math.radians(spec["rake"])
        self.axis = np.array([0.0, math.cos(rake), math.sin(rake)])  # up the steering axis, which leans back
        self.head = np.array(spec["head"], float)

    def part(self, node):
        return self.parts.setdefault(node, Part())

    def few(self, many, less):
        return less if self.far else many

    def loft(self, node, sections, look, step=0.03, turn=12.0, inset=0.0, cut=None):
        """A closed skin through (z, half width, bottom, top, squareness). cut: (low angle, high angle, look) for a band of it."""
        shape = Loft(sections, inset)
        marks = list(cut[:2]) if cut else []
        zs, angles = lines(shape.z0, shape.z1, step * self.few(1, 3), []), lines(-90.0, 90.0, turn * self.few(1, 2.5), marks)
        p, n = shape.grid(zs, angles), shape.normals(zs, angles)
        half = Part()
        for j in range(len(angles) - 1):
            band = cut and cut[0] - 1e-6 <= angles[j] and angles[j + 1] <= cut[1] + 1e-6
            half.grid(p[:, j:j + 2], n[:, j:j + 2], cut[2] if band else look)
        for k, way in ((0, -1.0), (-1, 1.0)):  # ends that are not drawn out to a point
            if shape.wide(zs[k]) > 0.01:
                ring = np.concatenate([p[k], (p[k] * [-1, 1, 1])[::-1]])
                fan(self.part(node), ring, p[k].mean(0) * [0, 1, 1], (0, 0, way), look)
        self.part(node).both(half)
        return shape

    def pair(self, node, draw):
        """What is alike on both sides is drawn once, on the right."""
        half = Part()
        draw(half)
        self.part(node).both(half)

    def pipe(self, node, path, radius, look, sides=10, smoothed=True):
        path = np.asarray(path, float)
        if smoothed and len(path) > 2 and not self.far:
            t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
            at = np.linspace(0, t[-1], len(path) * 5)
            path = np.stack([spline(list(zip(t, path[:, i])))(at) for i in range(3)], 1)
            if not np.isscalar(radius):
                radius = np.interp(at, t, radius)
        tube(self.part(node) if isinstance(node, str) else node, path, radius, look, self.few(sides, 5))

    def along(self, up, side=0.0, ahead=0.0):
        """A point beside the steering axis: metres up it from the head, to the right, and ahead of it."""
        front = np.array([0.0, self.axis[2], -self.axis[1]])
        return self.head + self.axis * up + front * ahead + np.array([side, 0, 0])

    def lens(self, node, centre, radius, facing, look, rim=CHROME, depth=0.02):
        """A round lamp: rim, bulging lens."""
        disc = Part()
        sides = self.few(24, 8)
        revolve(disc, [(radius * 1.02, -0.05), (radius * 1.14, -0.02), (radius * 1.14, 0.004), (radius, 0.007)], rim, "z", sides=sides)
        face = Part()
        revolve(face, [(radius, 0.0), (radius * 0.75, depth * 0.65), (radius * 0.35, depth * 0.95), (0.0005, depth)], look, "z", sides=sides)
        turn = (frame(facing), centre)
        self.part(node).merge(disc, matrix=turn).merge(face, matrix=turn)

    def blinker(self, node, root, tip):
        self.pair(node, lambda p: (tube(p, [root, tip], 0.007, TRIM, 6),
                                   box(p, tip, (0.055, 0.026, 0.030), TRIM, 0.010, self.few(2, 1)),
                                   box(p, np.asarray(tip) + [0.006, 0, 0.0], (0.046, 0.019, 0.036), AMBER, 0.008, self.few(2, 1))))

    def plate(self, node, centre, tilt, words):
        part, rot = self.part(node), euler(x=tilt)
        box(part, centre, (0.20, 0.15, 0.008), PLATE, 0.004, 1, rot)
        if self.far:
            return
        box(part, np.asarray(centre) + rot @ [0, 0, -0.005], (0.215, 0.165, 0.008), TRIM, 0.004, 1, rot)
        for k, line in enumerate(words.split(" ")):
            flat = text_outline(line, 0.052).reshape(-1, 2)
            p = np.stack([flat[:, 0], flat[:, 1] + 0.034 - 0.068 * k, np.full(len(flat), 0.0050)], 1) @ rot.T + centre
            part.add(p.reshape(-1, 3, 3), np.broadcast_to(rot @ [0, 0, 1.0], (len(p) // 3, 3, 3)), INK)

    def guard(self, node, centre, radius, half, a0, a1, look, thick=0.006):
        """A mudguard: a bent sheet with rounded edges, from angle a0 to a1 (degrees, 0 behind, 90 above, 180 ahead)."""
        t = np.radians(np.linspace(a0, a1, self.few(20, 7)))
        across = np.linspace(0.0, 1.0, self.few(6, 3))
        half_part = Part()
        for lift, sign in ((thick, 1.0), (0.0, -1.0)):
            r = radius + lift - 0.55 * half * (1.0 - np.sqrt(1.0 - (across * 0.96) ** 2))
            p = np.stack([np.broadcast_to(across * half, (len(t), len(across))), np.sin(t)[:, None] * r, np.cos(t)[:, None] * r], -1)
            n = np.stack([np.broadcast_to(across * 0.9, (len(t), len(across))), np.sin(t)[:, None] * np.ones(len(across)), np.cos(t)[:, None] * np.ones(len(across))], -1) * sign
            half_part.grid(p + centre, n / np.linalg.norm(n, axis=2, keepdims=True), look)
        self.part(node).both(half_part)

    def wheel(self, radius, width, spokes, look, disc, twin):
        """Tyre with a round tread, cast spokes, brake discs. The axle lies along x."""
        part = Part()
        h, far = width / 2, self.far
        rim = radius - self.s["section"]
        crown = [(rim + (radius - rim) * math.sin(a) ** 0.85, h * math.cos(a)) for a in np.linspace(math.pi - 0.05, 0.05, 6 if far else 15)]
        revolve(part, [(rim - 0.004, -h * 0.72), *crown, (rim - 0.004, h * 0.72)], TYRE, sides=14 if far else 40, crease=0.3)
        well = [(rim + 0.004, h * 0.80), (rim - 0.012, h * 0.74), (rim - 0.030, h * 0.35), (rim - 0.030, -h * 0.35), (rim - 0.012, -h * 0.74), (rim + 0.004, -h * 0.80)]
        revolve(part, well[::-1], look, sides=14 if far else 36, flip=True)
        revolve(part, [(0.0005, -h * 0.75), (0.035, -h * 0.75), (0.040, -h * 0.5), (0.040, h * 0.5), (0.035, h * 0.75), (0.0005, h * 0.75)], look, sides=8 if far else 18)
        for k in range(spokes):
            a = k * math.tau / spokes
            for lean in ((0.0,) if far else (-0.13, 0.13)):
                r = np.linspace(0.034, rim - 0.018, 2 if far else 5)
                b = a + lean * (r / rim) * 1.3
                path = np.stack([np.zeros(len(r)), r * np.cos(b), r * np.sin(b)], 1)
                tube(part, path, np.linspace(0.014, 0.010, len(r)) * (1.5 if far else 1.0), look, 4 if far else 7, caps=False)
        for side in ((-1, 1) if twin else (-1,)):
            x = side * (h * 0.62 + 0.012)
            if far:
                revolve(part, [(disc * 0.55, x), (disc, x)], STEEL, sides=12)
                continue
            for face in (-1, 1):
                revolve(part, [(disc * 0.62, x + face * 0.0025), (disc, x + face * 0.0025)][::face], SATIN, sides=36)
            revolve(part, [(disc, x + 0.0025), (disc, x - 0.0025)], SATIN, sides=36)
            revolve(part, [(disc * 0.62, x - 0.0025), (disc * 0.62, x + 0.0025)], SATIN, sides=36, flip=True)
            for k in range(6):
                a = k * math.tau / 6
                tube(part, [(x * 0.92, 0.036 * math.cos(a), 0.036 * math.sin(a)), (x, disc * 0.66 * math.cos(a + 0.35), disc * 0.66 * math.sin(a + 0.35))], 0.006, CAST, 5)
        return part

    def grips(self, at, sweep, inner):
        """Grip, lever and end weight, each side of the bar. `at` is the middle of the right grip, sweep the way it points outward."""
        at, out = np.asarray(at, float), np.asarray(sweep, float)
        out = out / np.linalg.norm(out)

        def draw(p):
            tube(p, [at - out * inner, at - out * 0.06], 0.011, SATIN if self.s["id"] == "road_bike" else TRIM, self.few(8, 5))
            tube(p, [at - out * 0.062, at + out * 0.062], [0.0165, 0.0165], TRIM, self.few(10, 5))
            if self.far:
                return
            tube(p, [at + out * 0.062, at + out * 0.078], 0.0145, SATIN, 10)
            box(p, at - out * 0.085, (0.034, 0.036, 0.040), TRIM, 0.008, 2)
            root = at - out * 0.085 + [0, 0, -0.030]
            tube(p, [root, at - out * 0.03 + [0, -0.004, -0.062], at + out * 0.055 + [0, -0.006, -0.052]], [0.007, 0.0055, 0.0055], SATIN, 6)
        self.pair("Fork", draw)

    def looking_glass(self, root, tip, size):
        def draw(p):
            tube(p, [root, (np.asarray(root) + tip) / 2 + [0.01, 0.02, 0], tip], 0.0055, TRIM, 6)
            box(p, tip, (*size, 0.022), TRIM, 0.010, self.few(3, 1), euler(y=-8, z=-6))
            if not self.far:
                box(p, np.asarray(tip) + [-0.001, 0, 0.0115], (size[0] * 0.9, size[1] * 0.84, 0.004), MIRROR, 0.002, 2, euler(y=-8, z=-6))
        self.pair("Fork", draw)

    def stand(self, foot):
        hinge, foot = np.array(self.s["stand"]), np.asarray(foot, float)
        part = self.part("Stand")
        tube(part, [hinge, foot + [0.012, 0.014, 0]], [0.011, 0.009], CAST, self.few(8, 4))
        box(part, foot, (0.055, 0.010, 0.045), CAST, 0.004, 1, euler(z=-9))


# ---------------------------------------------------------------- the road bike

def draw_road_bike(b):
    s = b.s
    front, rear = np.array(s["front"]), np.array(s["rear"])
    # Frame: two spars from the steering head round the engine to the arm's pivot, and a light trellis behind.
    b.pair("Body", lambda p: (
        b.pipe(p, [(0.045, 0.80, -0.40), (0.135, 0.735, -0.27), (0.150, 0.62, -0.02), (0.135, 0.44, 0.185)], [0.030, 0.032, 0.030, 0.026], ALLOY, 10),
        b.pipe(p, [(0.045, 0.72, -0.385), (0.125, 0.62, -0.25), (0.140, 0.53, -0.10)], 0.017, ALLOY, 8),
        tube(p, [(0.135, 0.60, 0.06), (0.095, 0.745, 0.34), (0.060, 0.800, 0.62)], 0.012, CAST, b.few(8, 4)),
        tube(p, [(0.130, 0.47, 0.17), (0.095, 0.735, 0.36)], 0.011, CAST, b.few(8, 4)),
        # Pegs with their heel plates.
        box(p, (0.150, 0.42, 0.265), (0.010, 0.13, 0.10), ALLOY, 0.004, 1, euler(x=20)),
        tube(p, [(0.150, 0.365, 0.285), (0.250, 0.365, 0.290)], 0.0095, SATIN, b.few(8, 4)),
        tube(p, [(0.158, 0.372, 0.265), (0.166, 0.350, 0.150)], 0.0055, SATIN, b.few(6, 4))))
    tube(b.part("Body"), [b.along(-0.17), b.along(0.0)], 0.036, ALLOY, b.few(16, 6))
    # Engine: crankcase, four cylinders tilted forward, round covers.
    engine = b.part("Body")
    box(engine, (0, 0.395, 0.015), (0.270, 0.230, 0.360), CAST, 0.045, b.few(3, 1))
    tilt = euler(x=-24)
    for k in range(b.few(6, 1)):
        size = (0.312, 0.012, 0.185) if not b.far else (0.30, 0.17, 0.18)
        box(engine, np.array([0, 0.490, -0.120]) + tilt @ [0, k * 0.021 + (0.05 if b.far else 0), 0], size, CAST, 0.004, 1, tilt)
    if not b.far:
        box(engine, np.array([0, 0.54, -0.142]), (0.290, 0.150, 0.165), CAST, 0.01, 1, tilt)
    box(engine, np.array([0, 0.490, -0.120]) + tilt @ [0, 0.155, 0], (0.335, 0.055, 0.190), ALLOY, 0.018, b.few(3, 1), tilt)
    revolve(engine, [(0.095, 0.120), (0.092, 0.158), (0.070, 0.170), (0.066, 0.166), (0.0005, 0.166)], ALLOY, "x", (0, 0.40, 0.055), b.few(28, 8))
    revolve(engine, [(0.0005, -0.166), (0.052, -0.166), (0.056, -0.170), (0.078, -0.158), (0.082, -0.120)], ALLOY, "x", (0, 0.40, -0.065), b.few(28, 8))
    # Radiator, headers into a collector under the engine, silencer up on the right.
    box(b.part("Body"), (0, 0.555, -0.318), (0.265, 0.250, 0.034), GLOSS, 0.008, 1, euler(x=-10))
    if not b.far:
        for k in range(9):
            box(b.part("Body"), np.array([0, 0.455 + k * 0.0245, -0.352 + k * 0.0043]), (0.235, 0.004, 0.006), STEEL, 0.001, 1)
    for x in (-0.105, -0.035, 0.035, 0.105):
        b.pipe("Body", [(x, 0.600, -0.255), (x, 0.545, -0.330 + abs(x) * 0.15), (x * 0.9, 0.36, -0.315), (x * 0.55, 0.215, -0.20), (0.02 + x * 0.3, 0.195, 0.02)], 0.0165, BURNT, 9)
    b.pipe("Body", [(0.02, 0.195, 0.0), (0.05, 0.200, 0.14), (0.125, 0.255, 0.30), (0.170, 0.330, 0.42)], [0.040, 0.034, 0.024, 0.026], BURNT, 12)
    can = Part()
    revolve(can, [(0.0005, 0.0), (0.030, 0.0), (0.050, 0.05), (0.052, 0.06), (0.052, 0.285), (0.044, 0.325), (0.026, 0.330), (0.024, 0.300), (0.0005, 0.300)], CAST, "z", sides=b.few(24, 8))
    revolve(can, [(0.0535, 0.075), (0.0535, 0.095)], SATIN, "z", sides=b.few(24, 8))
    revolve(can, [(0.0535, 0.255), (0.0535, 0.275)], SATIN, "z", sides=b.few(24, 8))
    b.part("Body").merge(can, matrix=(frame((0.10, 0.36, 1.0)), (0.172, 0.335, 0.425)))
    # Belly pan, tank, seat and tail.
    b.loft("Body", [(-0.335, 0.02, 0.250, 0.300, 2.4), (-0.27, 0.095, 0.205, 0.330, 2.8), (-0.05, 0.125, 0.165, 0.300, 3.0), (0.13, 0.105, 0.170, 0.260, 3.0), (0.21, 0.05, 0.200, 0.240, 2.6)], PAINT_LOOK, cut=(-30.0, -6.0, TRIM))
    b.loft("Body", [(-0.415, 0.030, 0.800, 0.860, 2.3), (-0.375, 0.110, 0.755, 0.925, 2.5), (-0.26, 0.170, 0.700, 0.962, 2.7), (-0.10, 0.165, 0.700, 0.945, 2.6),
                    (0.04, 0.110, 0.715, 0.868, 2.4), (0.13, 0.055, 0.730, 0.800, 2.2)], PAINT_LOOK, 0.024, 9.0)
    b.loft("Body", [(0.02, 0.060, 0.740, 0.792, 2.4), (0.09, 0.105, 0.735, 0.812, 2.6), (0.24, 0.142, 0.735, 0.808, 2.9), (0.37, 0.138, 0.745, 0.822, 2.9), (0.44, 0.110, 0.770, 0.858, 2.6), (0.47, 0.055, 0.790, 0.862, 2.3)], SEAT, 0.024)
    b.loft("Body", [(0.30, 0.070, 0.700, 0.750, 2.5), (0.40, 0.120, 0.725, 0.820, 2.5), (0.50, 0.112, 0.765, 0.892, 2.4), (0.64, 0.082, 0.815, 0.915, 2.3), (0.775, 0.048, 0.862, 0.915, 2.3), (0.80, 0.030, 0.872, 0.906, 2.3)], PAINT_LOOK, 0.024, cut=(-60.0, -18.0, TRIM))
    if not b.far:
        revolve(b.part("Body"), [(0.034, -0.010), (0.034, 0.004), (0.028, 0.008), (0.0005, 0.009)], SATIN, "y", (0, 0.958, -0.235), 20)
        for side in (-1, 1):  # the maker's mark, a bent feather of two strokes
            for k in (0, 1):
                mark = np.array([(-0.075, -0.004), (0.045, 0.026), (0.072, 0.036), (0.040, 0.012)]) * (1.0 - 0.35 * k) + [0.0, -0.026 * k]
                loft = Loft([(-0.415, 0.030, 0.800, 0.860, 2.3), (-0.375, 0.110, 0.755, 0.925, 2.5), (-0.26, 0.170, 0.700, 0.962, 2.7), (-0.10, 0.165, 0.700, 0.945, 2.6), (0.04, 0.110, 0.715, 0.868, 2.4), (0.13, 0.055, 0.730, 0.800, 2.2)])
                on = []
                for dz, dy in mark:
                    a = np.linspace(-20, 60, 60)
                    ring = loft.at(-0.17 - dz, a)
                    p = ring[np.argmin(np.abs(ring[:, 1] - 0.835 - dy))]
                    on.append((p + [0.0025, 0, 0]) * [side, 1, 1])
                on = np.array(on)
                b.part("Body").add([[on[0], on[1], on[3]], [on[1], on[2], on[3]]], np.broadcast_to([side, 0.25, 0], (2, 3, 3)), CREAM)
    # Tail lamp, plate on its bracket.
    box(b.part("LightsRear"), (0, 0.884, 0.797), (0.066, 0.020, 0.020), TAIL_LAMP, 0.006, b.few(2, 1), euler(x=-14))
    box(b.part("LightsRear"), (0, 0.866, 0.785), (0.050, 0.012, 0.020), BRAKE_LAMP, 0.004, b.few(2, 1), euler(x=-14))
    tube(b.part("Body"), [(0, 0.81, 0.62), (0, 0.72, 0.775)], 0.012, TRIM, b.few(8, 4))
    b.plate("Body", (0, 0.675, 0.800), -16.0, "PM 27-S")
    b.blinker("LightsRear", (0.02, 0.765, 0.715), (0.125, 0.770, 0.725))
    # The arm, its spring and the chain.
    pivot = np.array(s["swing"])
    b.pair("Swing", lambda p: (
        b.pipe(p, [pivot + [0.085, 0, 0], pivot + [0.105, 0.035, 0.20], (0.118, rear[1] + 0.012, rear[2] - 0.06), (0.118, rear[1], rear[2] + 0.03)], [0.030, 0.030, 0.024, 0.020], ALLOY, 10),
        revolve(p, [(0.0005, 0.140), (0.017, 0.140), (0.021, 0.132), (0.021, 0.100)], SATIN, "x", (0, rear[1], rear[2]), b.few(12, 6))))
    tube(b.part("Swing"), [pivot - [0.11, 0, 0], pivot + [0.11, 0, 0]], 0.022, ALLOY, b.few(12, 5))
    b.guard("Swing", rear, s["radius"] + 0.016, 0.082, 70.0, 172.0, TRIM)
    chain_from = np.array([-0.098, 0.405, 0.135])
    if not b.far:
        for up, r in ((0.040, 0.0), (-0.040, 0.0)):
            tube(b.part("Swing"), [chain_from + [0, up * 0.85, 0], (-0.098, rear[1] + up * 2.2, rear[2])], 0.0065, STEEL, 6)
        revolve(b.part("WheelR"), [(0.050, -0.101), (0.088, -0.101), (0.094, -0.098), (0.088, -0.095), (0.050, -0.095)], CAST, "x", sides=30)
        tube(b.part("Body"), [(0, 0.445, 0.24), (0, 0.690, 0.17)], 0.018, SATIN, 10)
        coil = np.linspace(0, 1, 60)
        tube(b.part("Body"), np.stack([0.033 * np.cos(coil * 6.5 * math.tau), 0.465 + 0.195 * coil, 0.234 - 0.056 * coil + 0.033 * np.sin(coil * 6.5 * math.tau)], 1), 0.0060, GOLD, 5)
    b.stand((-0.285, 0.046, 0.075))
    # Fork, clamps, bar, instruments, lamp cowl.
    leg = 0.104
    b.pair("Fork", lambda p: (
        tube(p, [b.along(-0.30, leg, 0.030), b.along(0.055, leg, 0.030)], 0.0265, GOLD, b.few(16, 5)),
        box(p, b.along(-0.165, leg * 0.5, 0.022), (leg + 0.07, 0.030, 0.085), CAST, 0.012, b.few(2, 1), euler(x=s["rake"])),
        box(p, b.along(0.022, leg * 0.5, 0.022), (leg + 0.07, 0.024, 0.080), CAST, 0.010, b.few(2, 1), euler(x=s["rake"]))))
    b.grips(s["bar"], (0.94, -0.08, 0.33), 0.255)
    b.looking_glass((0.245, 0.985, -0.375), (0.375, 1.105, -0.385), (0.135, 0.070))
    box(b.part("Fork"), b.along(0.120, 0, 0.055), (0.150, 0.085, 0.022), TRIM, 0.009, b.few(2, 1), euler(x=-52))
    if not b.far:
        box(b.part("Fork"), b.along(0.120, 0, 0.055) + euler(x=-52) @ [0, 0, 0.0115], (0.134, 0.070, 0.002), DIAL, 0.0005, 1, euler(x=-52))
    cowl = [(-0.655, 0.025, 0.780, 0.830, 2.2), (-0.630, 0.080, 0.745, 0.885, 2.5), (-0.57, 0.115, 0.725, 0.940, 2.6), (-0.49, 0.105, 0.750, 0.965, 2.5), (-0.445, 0.080, 0.790, 0.960, 2.4)]
    b.loft("Fork", cowl, PAINT_LOOK, 0.02, 10.0)
    # One broad lamp across the cowl with a thin strip over it: two of them made a face.
    box(b.part("Fork"), (0, 0.836, -0.650), (0.146, 0.052, 0.034), GLOSS, 0.016, b.few(3, 1))
    box(b.part("Fork"), (0, 0.836, -0.657), (0.128, 0.036, 0.034), HEAD_LAMP, 0.014, b.few(3, 1))
    box(b.part("Fork"), (0, 0.872, -0.644), (0.104, 0.007, 0.024), RING_LAMP, 0.003, 1)
    glass = Part()
    u, v = np.linspace(-1, 1, b.few(11, 4)), np.linspace(0, 1, b.few(6, 2))
    uu, vv = np.meshgrid(u, v, indexing="ij")
    w = 0.098 * (1.0 - 0.45 * vv ** 2)
    p = np.stack([uu * w, 0.905 + 0.165 * vv - 0.035 * uu ** 2 * vv, -0.600 + 0.135 * vv + 0.060 * uu ** 2], -1)
    n = np.stack([uu * 0.75, np.full_like(uu, 0.50), np.full_like(uu, -0.75)], -1)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    glass.grid(p, n, PANE)
    glass.grid(p - n * 0.003, -n, PANE)
    b.part("Fork").merge(glass)
    b.blinker("Fork", (0.10, 0.800, -0.520), (0.180, 0.800, -0.525))
    # Lower legs, brakes and mudguard, which follow the wheel.
    def low(p):
        top = b.along(-0.27, leg, 0.030)
        tube(p, [front + [leg, 0, 0], front + [leg, 0, 0] + (top - front - [leg, 0, 0]) * 0.40], [0.027, 0.030], CAST, b.few(14, 5))
        tube(p, [front + [leg, 0, 0] + (top - front - [leg, 0, 0]) * 0.38, top + b.axis * 0.03], 0.0215, CHROME, b.few(14, 5))
        revolve(p, [(0.0005, leg + 0.034), (0.013, leg + 0.034), (0.017, leg + 0.026), (0.017, 0.045)], SATIN, "x", front, b.few(12, 5))
        if not b.far:
            box(p, front + [0.080, 0.075, 0.118], (0.046, 0.105, 0.052), GOLD, 0.014, 2, euler(x=32))
            tube(p, [front + [leg, 0.115, 0.05], front + [leg - 0.022, 0.200, 0.03], front + [0.062, 0.29, 0.02]], 0.008, TRIM, 6)
    b.pair("ForkLow", low)
    b.guard("ForkLow", front, s["radius"] + 0.018, 0.068, 28.0, 142.0, PAINT_LOOK)


ROAD_BIKE = dict(id="road_bike", draw=draw_road_bike, rake=24.5, head=(0, 0.875, -0.440), front=(0, 0.31, -0.730), rear=(0, 0.31, 0.690), radius=0.31, section=0.092,
            bar=(0.335, 0.955, -0.345), swing=(0, 0.425, 0.195), stand=(-0.120, 0.275, 0.030),
            wheels={"WheelF": (0.122, 5, GLOSS, 0.158, True), "WheelR": (0.176, 5, GLOSS, 0.112, False)},
            hulls={"HullBody": [(x, y, z) for x, y0, z0, z1 in ((0.15, 0.26, -0.34, 0.24), (0.15, 0.95, -0.40, 0.12), (0.06, 0.90, -0.50, 0.79)) for x in (-x, x) for y in (y0,) for z in (z0, z1)],
                   "HullFront": [(x, y, z) for x in (-0.055, 0.055) for y, z in ((0.26, -1.03), (0.50, -1.03), (0.66, -0.82), (0.84, -0.66), (0.26, -0.45), (0.84, -0.40))],
                   "HullRear": [(x, y, z) for x in (-0.085, 0.085) for y, z in ((0.26, 0.98), (0.36, 0.995), (0.60, 0.80), (0.26, 0.20), (0.60, 0.20))],
                   "HullBar": [(x, y, z) for x, y0, y1, z0, z1 in ((0.10, 0.88, 1.05, -0.62, -0.40), (0.38, 0.92, 0.98, -0.42, -0.30)) for x in (-x, x) for y in (y0, y1) for z in (z0, z1)],
                   "HullPegs": [(x, y, z) for x in (-0.245, 0.245) for y in (0.35, 0.39) for z in (0.24, 0.32)]})


# ---------------------------------------------------------------- the scooter

def draw_scooter(b):
    s = b.s
    front, rear = np.array(s["front"]), np.array(s["rear"])
    body = b.part("Body")
    # Leg shield: a broad board, bent back at its sides, on a slope along the steering axis.
    slope = euler(x=s["rake"] - 6.0)

    def bend(q, p):
        p[..., 2] += 0.055 * q[..., 0] ** 2
        p[..., 0] *= 1.0 - 0.16 * np.clip(-q[..., 1], 0, 1) ** 2 - 0.10 * np.clip(q[..., 1], 0, 1) ** 2
        return p

    def slab(part, centre, size, look, r, seg, rot, warp):
        """box() has vertices only at its corners, so a wide one that bends is built from strips."""
        n = b.few(10, 4)
        x = np.linspace(-1, 1, n + 1)
        half = np.asarray(size, float) / 2
        y = np.concatenate([[-1 + r / half[1] * (1 - math.cos(a)) for a in np.linspace(0, math.pi / 2, 4)], np.linspace(-0.6, 0.6, b.few(5, 2)), [1 - r / half[1] * (1 - math.cos(a)) for a in np.linspace(math.pi / 2, 0, 4)]])
        xx, yy = np.meshgrid(x, y, indexing="ij")
        corner = np.clip((np.abs(yy) - (1 - r / half[1])) / (r / half[1]), 0, 1)
        shrink = 1.0 - (r / half[0]) * (1.0 - np.sqrt(1.0 - corner ** 2))
        for side in (-1.0, 1.0):
            q = np.stack([xx * shrink, yy, np.full_like(xx, side)], -1)
            p = warp(q, q * half)
            du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
            nn = np.cross(du, dv)
            nn /= np.maximum(np.linalg.norm(nn, axis=2, keepdims=True), 1e-9)
            nn *= np.where(nn[..., 2:3] * side < 0, -1.0, 1.0)
            tmp = Part()
            tmp.grid(p, nn, look)
            part.merge(tmp, matrix=(rot, centre))
        ring = [(i, 0) for i in range(n + 1)] + [(n, j) for j in range(1, len(y))] + [(i, len(y) - 1) for i in range(n - 1, -1, -1)] + [(0, j) for j in range(len(y) - 2, 0, -1)]
        edge = []
        for side in (-1.0, 1.0):
            q = np.array([[xx[i, j] * shrink[i, j], yy[i, j], side] for i, j in ring])
            edge.append(warp(q, q * half))
        rim = np.stack(edge, 1)
        out = rim[:, 0] * [1, 1, 0]
        out = np.repeat((out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9))[:, None], 2, 1)
        tmp = Part()
        tmp.grid(rim, out, TRIM if r > 0.05 else look, wrap_u=True)
        part.merge(tmp, matrix=(rot, centre))
    slab(body, np.array([0, 0.565, -0.325]), (0.430, 0.600, 0.022), PAINT_LOOK, 0.09, 2, slope, bend)
    if not b.far:
        slab(body, np.array([0, 0.565, -0.325]) + slope @ [0, -0.02, 0.0125], (0.350, 0.470, 0.004), CAST, 0.06, 2, slope, lambda q, p: bend(q * [0.82, 1, 1], p) * [1, 1, 1])
        box(body, np.array([0, 0.690, -0.262]), (0.230, 0.105, 0.045), CAST, 0.018, 2, slope)  # glove box
        tube(body, [(0.0, 0.625, -0.255), (0.0, 0.600, -0.225), (0.0, 0.615, -0.205)], 0.005, CHROME, 6)
    # Nose, over the steering column.
    b.loft("Body", [(-0.500, 0.020, 0.610, 0.690, 2.2), (-0.475, 0.070, 0.500, 0.775, 2.4), (-0.42, 0.110, 0.420, 0.850, 2.6), (-0.35, 0.125, 0.330, 0.865, 2.8), (-0.29, 0.110, 0.300, 0.840, 2.8)], PAINT_LOOK, 0.02, 9.0)
    b.pair("Body", lambda p: box(p, (0.045, 0.70, -0.474), (0.060, 0.012, 0.024), CREAM, 0.004, 1, euler(y=-26, z=16)))
    # Step-through floor.
    box(body, (0, 0.262, -0.075), (0.330, 0.070, 0.500), PAINT_LOOK, 0.030, b.few(3, 1))
    box(body, (0, 0.299, -0.075), (0.290, 0.008, 0.440), TRIM, 0.003, 1)
    if not b.far:
        for k in range(7):
            box(body, (-0.12 + k * 0.04, 0.304, -0.075), (0.012, 0.005, 0.420), CAST, 0.002, 1)
    box(body, (0, 0.215, -0.02), (0.200, 0.060, 0.420), CAST, 0.020, 1)
    # Rear body, seat, trim line.
    tail = [(0.115, 0.060, 0.300, 0.690, 2.6), (0.145, 0.120, 0.300, 0.712, 3.0), (0.26, 0.162, 0.335, 0.722, 3.0), (0.45, 0.170, 0.420, 0.728, 2.8), (0.65, 0.135, 0.520, 0.735, 2.6), (0.78, 0.080, 0.600, 0.725, 2.4), (0.815, 0.030, 0.640, 0.700, 2.2)]
    b.loft("Body", tail, PAINT_LOOK, 0.026, 9.0, cut=(18.0, 27.0, CREAM))
    b.loft("Body", [(0.095, 0.045, 0.705, 0.748, 2.3), (0.14, 0.108, 0.700, 0.768, 2.6), (0.30, 0.148, 0.700, 0.776, 2.9), (0.43, 0.145, 0.705, 0.788, 2.9), (0.52, 0.140, 0.710, 0.812, 2.9), (0.66, 0.118, 0.715, 0.812, 2.7), (0.735, 0.050, 0.725, 0.785, 2.3)], TAN, 0.024, 9.0)
    b.pair("Body", lambda p: b.pipe(p, [(0.105, 0.735, 0.60), (0.115, 0.775, 0.72), (0.100, 0.795, 0.86), (0.0, 0.795, 0.885)], 0.008, CHROME, 8))
    if not b.far:
        for z in (0.775, 0.825):
            tube(body, [(-0.108, 0.792, z), (0.108, 0.792, z)], 0.005, CHROME, 6)
        for k in range(4):  # louvres over the engine
            b.pair("Body", lambda p: box(p, (0.158 - k * 0.002, 0.455 + k * 0.022, 0.40), (0.018, 0.007, 0.150), CAST, 0.003, 1, euler(y=-4)))
    lamp = b.part("LightsRear")
    box(lamp, (0, 0.672, 0.812), (0.110, 0.034, 0.022), TAIL_LAMP, 0.010, b.few(3, 1), euler(x=8))
    box(lamp, (0, 0.638, 0.803), (0.080, 0.018, 0.022), BRAKE_LAMP, 0.006, b.few(2, 1), euler(x=8))
    b.blinker("LightsRear", (0.07, 0.640, 0.765), (0.135, 0.640, 0.772))
    b.loft("Body", [(0.60, 0.055, 0.470, 0.590, 2.6), (0.72, 0.060, 0.455, 0.600, 2.6), (0.83, 0.050, 0.400, 0.560, 2.6), (0.850, 0.020, 0.380, 0.440, 2.4)], TRIM)
    b.plate("Body", (0, 0.500, 0.862), -10.0, "PM 8-T")
    # The engine swings with the wheel: gear case on the left, silencer on the right.
    pivot = np.array(s["swing"])
    b.loft("Swing", [(0.20, 0.050, 0.240, 0.330, 2.8), (0.28, 0.095, 0.190, 0.380, 3.0), (0.42, 0.090, 0.190, 0.390, 3.0), (0.47, 0.040, 0.220, 0.350, 2.6)], CAST)
    case = b.part("Swing")
    outline = rounded([(0.26, 0.180, 0.05), (0.26, 0.330, 0.06), (0.62, 0.312, 0.08), (0.68, 0.225, 0.08), (0.62, 0.145, 0.06)], 0.05)
    prism(case, outline, "x", -0.095, -0.150, ALLOY)
    if not b.far:
        prism(case, grow(outline, -0.022), "x", -0.150, -0.160, CAST)
        for at in ((0.34, 0.250), (0.60, 0.228)):
            revolve(case, [(0.0005, -0.172), (0.036, -0.170), (0.044, -0.158)], ALLOY, "x", (0, at[1], at[0]), 20)
    b.pipe("Swing", [(0.05, 0.215, 0.27), (0.11, 0.165, 0.33), (0.130, 0.185, 0.43)], [0.014, 0.014, 0.020], BURNT, 8)
    can = Part()
    revolve(can, [(0.0005, 0.0), (0.030, 0.0), (0.055, 0.04), (0.055, 0.250), (0.040, 0.280), (0.014, 0.284), (0.012, 0.268), (0.0005, 0.268)], SATIN, "z", sides=b.few(22, 8))
    b.part("Swing").merge(can, matrix=(frame((0.04, 0.16, 1.0)), (0.133, 0.192, 0.435)))
    tube(case, [rear - [0.10, 0, 0], rear + [0.10, 0, 0]], 0.013, STEEL, b.few(10, 5))
    tube(case, [rear + [0.085, 0, 0], (0.075, 0.300, 0.42)], 0.012, CAST, b.few(8, 4))
    b.guard("Swing", rear, s["radius"] + 0.020, 0.056, 25.0, 120.0, TRIM)
    b.stand((-0.260, 0.042, 0.055))
    # Fork, cowl round the bar, lamp.
    tube(b.part("Fork"), [b.along(-0.42), b.along(0.02)], 0.026, CAST, b.few(12, 5))
    cowl = [(-0.440, 0.040, 0.925, 0.990, 2.2), (-0.425, 0.085, 0.885, 1.025, 2.3), (-0.37, 0.120, 0.865, 1.050, 2.5), (-0.30, 0.125, 0.880, 1.050, 2.6), (-0.245, 0.095, 0.915, 1.030, 2.6), (-0.225, 0.040, 0.945, 1.005, 2.4)]
    b.loft("Fork", cowl, PAINT_LOOK, 0.02, 10.0)
    b.lens("Fork", np.array([0, 0.958, -0.436]), 0.066, (0, 0.03, -1.0), HEAD_LAMP)
    b.grips(s["bar"], (0.97, -0.02, 0.22), 0.230)
    b.looking_glass((0.225, 1.000, -0.265), (0.300, 1.160, -0.275), (0.105, 0.090))
    dial = Part()
    revolve(dial, [(0.058, -0.02), (0.058, 0.006), (0.050, 0.009)], CHROME, "z", sides=b.few(24, 8))
    revolve(dial, [(0.050, 0.006), (0.0005, 0.006)], DIAL, "z", sides=b.few(24, 8))
    b.part("Fork").merge(dial, matrix=(frame((0, 0.80, 0.60)), (0, 1.035, -0.262)))
    b.blinker("Fork", (0.10, 0.930, -0.375), (0.150, 0.930, -0.385))
    # Lower fork: one short link each side, and the mudguard.

    def low(p):
        crown = b.along(-0.40, 0.045)
        tube(p, [crown, b.along(-0.46, 0.078), front + [0.078, 0.05, 0.035], front + [0.078, 0, 0]], [0.020, 0.020, 0.018, 0.016], CAST, b.few(10, 5))
        revolve(p, [(0.0005, 0.102), (0.012, 0.102), (0.016, 0.094), (0.016, 0.040)], SATIN, "x", front, b.few(12, 5))
        if not b.far:
            tube(p, [front + [0.095, 0.02, 0.025], front + [0.090, 0.215, 0.115]], 0.013, GOLD, 8)
    b.pair("ForkLow", low)
    if not b.far:
        box(b.part("ForkLow"), front + [-0.060, 0.030, 0.092], (0.036, 0.075, 0.042), CAST, 0.010, 2, euler(x=20))
    b.guard("ForkLow", front, s["radius"] + 0.022, 0.074, 18.0, 158.0, PAINT_LOOK, 0.008)


SCOOTER = dict(id="scooter", draw=draw_scooter, rake=26.0, head=(0, 0.872, -0.325), front=(0, 0.225, -0.660), rear=(0, 0.225, 0.600), radius=0.225, section=0.072,
               bar=(0.305, 0.985, -0.235), swing=(0, 0.300, 0.230), stand=(-0.105, 0.235, 0.110),
               wheels={"WheelF": (0.098, 5, SATIN, 0.100, False), "WheelR": (0.104, 5, SATIN, 0.0, False)},
               hulls={"HullBody": [(x, y, z) for x, y0, y1, z0, z1 in ((0.155, 0.24, 0.34, -0.33, 0.20), (0.165, 0.42, 0.78, 0.14, 0.52), (0.07, 0.50, 0.80, 0.14, 0.85)) for x in (-x, x) for y in (y0, y1) for z in (z0, z1)],
                      "HullShield": [(x, y, z) for x, y, z in ((0.20, 0.30, -0.42), (0.20, 0.84, -0.24), (0.08, 0.85, -0.46), (0.08, 0.36, -0.46)) for x in (-x, x)],
                      "HullFront": [(x, y, z) for x in (-0.05, 0.05) for y, z in ((0.23, -0.880), (0.42, -0.880), (0.52, -0.72), (0.23, -0.42), (0.52, -0.42))],
                      "HullRear": [(x, y, z) for x in (-0.11, 0.11) for y, z in ((0.23, 0.82), (0.45, 0.80), (0.23, 0.25), (0.45, 0.25))],
                      "HullBar": [(x, y, z) for x, y0, y1, z0, z1 in ((0.11, 0.88, 1.06, -0.44, -0.23), (0.36, 0.96, 1.01, -0.28, -0.20)) for x in (-x, x) for y in (y0, y1) for z in (z0, z1)]})

DESIGNS = [SCOOTER, ROAD_BIKE]


def build(spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    near, far = Bike(spec), Bike(spec, far=True)
    whole = Part()
    for bike in (near, far):
        spec["draw"](bike)
        for name, (width, spokes, look, disc, twin) in spec["wheels"].items():
            wheel = bike.wheel(spec["radius"], width, spokes, look, max(disc, 0.06), twin)
            if bike is near:
                near.part(name).merge(wheel)
            else:
                whole.merge(wheel, matrix=(np.eye(3), spec["front"] if name == "WheelF" else spec["rear"]))
    for name, part in far.parts.items():
        if not name.startswith("Wheel"):
            whole.merge(part)
    for slot in whole.slot:
        slot[slot == GLASS] = DETAIL
    origins = {"Fork": spec["head"], "ForkLow": spec["front"], "Swing": spec["swing"], "Stand": spec["stand"]}
    report = []
    for name, part in {**near.parts, "Far": whole}.items():
        part.to_object(name, origins.get(name, (0, 0, 0)))
        report.append("%s %d" % (name, part.count()))
    for name, points in spec["hulls"].items():
        write_hull(name, points)
    export(spec["id"])
    print("BUILT %-8s %s" % (spec["id"], ", ".join(report)))


def export(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets/vehicles", name + ".glb"), export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)


# ---------------------------------------------------------------- the helmet

def build_helmet():
    """Full face with a dark visor. Origin at the base of the skull, looking along -Z."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    part = Part()
    centre = np.array([0.0, 0.052, -0.012])
    lon, lat = np.linspace(0, 360, 61), np.concatenate([np.linspace(-58, 88, 37), [90.0]])  # 0 is straight ahead

    def shell(grow_by=0.0):
        lo, la = np.radians(np.meshgrid(lon, lat, indexing="ij"))
        x, y, z = np.sin(lo) * np.cos(la), np.sin(la), -np.cos(lo) * np.cos(la)
        p = np.stack([x * 0.128, y * np.where(y > 0, 0.148, 0.150), z * np.where(z > 0, 0.146, 0.140)], -1)
        jaw = np.clip(-y, 0, 1) ** 1.5 * np.clip(-z, 0, 1)  # the chin bar comes forward, the neck draws in
        p[..., 2] -= 0.050 * jaw
        p[..., 0] *= 1.0 - 0.10 * np.clip(-y, 0, 1) ** 2
        ridge_ = np.clip(1 - np.abs(x) / 0.35, 0, 1) * np.clip(z, 0, 1) * np.clip(y + 0.15, 0, 1)
        p[..., 2] += 0.012 * ridge_
        n = np.stack([x / 0.128, y / 0.148, z / 0.143], -1)
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        return p + n * grow_by + centre, n
    p, n = shell()
    glass, gn = shell(-0.0025)
    inner, _ = shell(-0.016)
    visor = lambda a, e: abs((a + 180) % 360 - 180) < 78 and -20 < e < 27
    band = lambda a, e: abs((a + 180) % 360 - 180) < 84 and -25 < e < 32
    stripe = lambda a, e: 48 < e < 56 or (100 < abs((a + 180) % 360 - 180) < 166 and -12 < e < -4)
    for i in range(len(lon) - 1):
        for j in range(len(lat) - 1):
            a, e = (lon[i] + lon[i + 1]) / 2, (lat[j] + lat[j + 1]) / 2
            cell = np.ix_([i, i + 1], [j, j + 1])
            if visor(a, e):
                part.grid(glass[cell], gn[cell], GLOSS)
            else:
                part.grid(p[cell], n[cell], TRIM if band(a, e) else CREAM if stripe(a, e) else PAINT_LOOK)
            if e < -20:
                part.grid(inner[cell], -n[cell], SEAT)
    rim = p[:-1, 0]
    tube(part, (rim + inner[:-1, 0]) / 2, 0.0085, TRIM, 6, closed=True)
    pivots = Part()
    revolve(pivots, [(0.020, 0.118), (0.020, 0.130), (0.014, 0.133), (0.0005, 0.133)], TRIM, "x", (0, 0.060, -0.024), 16)
    part.both(pivots)
    part.to_object("Helmet")
    export("helmet")
    print("BUILT helmet %d" % part.count())


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for design in DESIGNS:
        if not wanted or design["id"] in wanted:
            build(design)
    if not wanted or "helmet" in wanted:
        build_helmet()
