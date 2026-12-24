"""Builds Tidebreak's boats from code, with the same parts, finishes and lamp channels as the cars.

blender -b --python-exit-code 1 -P tools/blender/build_boats.py -- [id ...]

Boat space is car space: x right, y up from the bottom of the keel, forward -Z, metres. The boat floats at y = draft.
Output: assets/vehicles/<id>.glb with nodes Body, Glass, Interior, Steering, Outboard, LightsFront, LightsRear, a one-mesh Far
version, a Lid that keeps the sea out of the cockpit (see shaders/hull_lid.gdshader), and Hull* collision points.
All names, liveries and shapes are invented for this game.
"""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import bpy
import numpy as np
from vehicle_kit import *  # noqa: F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
PAINT_LOOK = Look("ffffff", 0.0, 0.3, slot=PAINT)
RUBBER = Look("1b1c1e", 0.0, 0.75)
STEEL = Look("b9bdc0", 1.0, 0.24)
DECK = Look("9f9b8e", 0.0, 0.82)
SOLE = Look("77756d", 0.0, 0.9)
LINER = Look("b3afa2", 0.0, 0.55)
BOTTOM = Look("4a1f1a", 0.0, 0.8)
STRIPE = Look("cbc7ba", 0.0, 0.4)
DARK = Look("24272a", 0.0, 0.5)
GLOSS = Look("0a0b0c", 0.1, 0.12)
SEAT = Look("7a5a3c", 0.0, 0.75)
SEAT_DARK = Look("2b2d31", 0.0, 0.8)
ROPE = Look("c8b48a", 0.0, 0.95)
ORANGE = Look("d9541e", 0.0, 0.55)
WOOD = Look("8a5a34", 0.0, 0.5)
LENS = Look("dfe8ea", 0.0, 0.03, slot=GLASS)
NAVY = Look("14264a", 0.0, 0.32)
LIME = Look("b7d334", 0.0, 0.35)
WHITE = Look("d3d6d8", 0.0, 0.4)
RED_LAMP = Look("ff2a1c", 0.0, 0.25, RUNNING)
GREEN_LAMP = Look("1cff6a", 0.0, 0.25, RUNNING)
WHITE_LAMP = Look("fff4dc", 0.0, 0.25, HEAD)
STERN_LAMP = Look("fff4dc", 0.0, 0.25, TAIL)


class Hull:
    """Half a planing hull lofted through keel, chine and sheer lines. t runs from the transom, 0, to the stem, 1."""

    def __init__(self, s, fine=True):
        self.s = s
        self.nt, self.nb, self.ns = (44, 6, 9) if fine else (14, 2, 3)
        half = s["length"] / 2
        self.keel_y = pchip([0, 0.55, 0.78, 0.92, 1.0], [0.0, 0.0, 0.07 * s["high"], 0.30 * s["high"], 0.62 * s["high"]])
        self.keel_z = pchip([0, 1], [half, -half + s["rake"]])
        self.chine_x = pchip([0, 0.3, 0.6, 0.82, 1.0], [s["chine"] * 0.94, s["chine"], s["chine"] * 0.93, s["chine"] * 0.55, 0.0])
        self.chine_y = pchip([0, 0.5, 0.8, 1.0], [0.24 * s["high"], 0.26 * s["high"], 0.44 * s["high"], 0.80 * s["high"]])
        self.chine_z = pchip([0, 1], [half, -half + s["rake"] * 0.62])
        self.sheer_x = pchip([0, 0.3, 0.62, 0.86, 0.96, 1.0], [s["beam"] * 0.92, s["beam"], s["beam"] * 0.97, s["beam"] * 0.60, s["beam"] * 0.25, 0.0])
        self.sheer_y = pchip([0, 0.4, 1.0], [s["high"], s["high"] * 1.02, s["high"] + s["spring"]])
        self.sheer_z = pchip([0, 1], [half, -half])

    def ts(self, a=0.0, b=1.0):
        u = np.linspace(0, 1, max(3, int(self.nt * (b - a)) + 1))
        return a + (b - a) * (1 - (1 - u) ** 1.35) if b == 1.0 else a + (b - a) * u

    def keel(self, t):
        return np.stack([np.zeros_like(t), self.keel_y(t), self.keel_z(t)], -1)

    def chine(self, t):
        return np.stack([self.chine_x(t), self.chine_y(t), self.chine_z(t)], -1)

    def sheer(self, t, inset=0.0, lift=0.0):
        return np.stack([np.maximum(self.sheer_x(t) - inset, 0.0), self.sheer_y(t) + lift, self.sheer_z(t)], -1)

    def side(self, t, v):
        """Topsides at v = 0 chine to 1 sheer, hollowed toward the bow so the flare throws spray outward."""
        t, v = np.broadcast_arrays(np.asarray(t, float), np.asarray(v, float))
        p = self.chine(t) * (1 - v)[..., None] + self.sheer(t) * v[..., None]
        hollow = np.sin(math.pi * v) * (0.02 - 0.16 * smooth(0.45, 0.85, t) * smooth(1.0, 0.9, t)) * self.s["beam"]
        p[..., 0] = np.maximum(p[..., 0] + hollow, 0.0)
        return p

    def t_at(self, z):
        return 0.5 - z / self.s["length"]


def surface(part, p, look, out):
    """A grid with normals from its own shape; out(points) says roughly which way is outside."""
    du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
    n = np.cross(du, dv)
    # The last station closes to a point, where one direction has no length.
    weak = np.linalg.norm(n, axis=2) < 1e-9
    n[weak] = out(p)[weak]
    flip = np.sum(n * out(p), 2) < 0
    n[flip] *= -1
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    part.grid(p, n, look)


def flat(part, p, normal, look):
    part.grid(p, np.broadcast_to(np.asarray(normal, float), p.shape), look)


def side_normal(hull, t, v, e=0.01):
    p = hull.side(t, v)
    n = np.cross(hull.side(t + e, v) - p, hull.side(t, v + e) - p)
    n *= np.sign(n[..., :1])
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


def lettering(part, hull, words, z, v, size, look, reverse=False):
    """Words along the right-hand side, following its curve."""
    flat_ = text_outline(words, size)
    t = hull.t_at(z + (flat_[..., 0] if reverse else -flat_[..., 0]))
    high = hull.side(t, 1.0)[..., 1] - hull.side(t, 0.0)[..., 1]
    vv = v + flat_[..., 1] / high
    p, n = hull.side(t, vv), side_normal(hull, t, vv)
    part.add(p + n * 0.02, n, look)


def patch(part, hull, z0, z1, v0, v1, lean, look):
    """A slanted blade of colour on the side."""
    u, w = np.linspace(0, 1, 25)[:, None], np.linspace(0, 1, 13)[None, :]
    v = np.broadcast_to(v0 + (v1 - v0) * w, (25, 13))
    t = hull.t_at(z0 + (z1 - z0) * u + lean * w)
    n = side_normal(hull, t, v)
    part.grid(hull.side(t, v) + n * 0.009, n, look)


class Boat:
    def __init__(self, spec, far=False):
        self.s, self.far = spec, far
        self.hull = Hull(spec, not far)
        self.parts = {}

    def part(self, node):
        return self.parts.setdefault(node, Part())

    def shell(self):
        s, h = self.s, self.hull
        half = Part()
        t = h.ts()
        v = np.linspace(0, 1, h.nb + 1)
        low = h.keel(t)[:, None] * (1 - v)[None, :, None] + h.chine(t)[:, None] * v[None, :, None]
        surface(half, low, BOTTOM, lambda p: np.stack([p[..., 0] * 0.2, -np.ones(p.shape[:2]), -np.zeros(p.shape[:2])], -1))
        side = lambda a, b, n: np.stack([h.side(t, x) for x in np.linspace(a, b, n + 1)], 1)
        out = lambda p: np.stack([np.ones(p.shape[:2]), np.zeros(p.shape[:2]), -0.5 * smooth(0, -s["length"] / 2, p[..., 2])], -1)
        surface(half, side(0.0, 0.16, 1), DARK, out)
        surface(half, side(0.16, 0.24, 1), STRIPE, out)
        surface(half, side(0.24, 1.0, h.ns), PAINT_LOOK, out)
        # Spray rails run under the chine and along the bottom.
        if not self.far:
            for a in (0.42, 0.98):
                rail = h.keel(t) * (1 - a) + h.chine(t) * a
                tube(half, rail[: int(len(t) * 0.86)] + [0, -0.012, 0], 0.028, BOTTOM, 5)
        # Transom
        section = np.concatenate([h.keel(np.zeros(1)), h.chine(np.zeros(1)), np.stack([h.side(0.0, x) for x in np.linspace(0, 1, 6)[1:]])])
        middle = section * [0, 1, 1]
        flat(half, np.stack([middle, section], 1), (0, 0, 1), PAINT_LOOK)
        self.part("Body").both(half)
        self.deck()

    def deck(self):
        """Side decks, foredeck and the cockpit: walls, sole and bulkhead."""
        s, h = self.s, self.hull
        half = Part()
        fore, aft, wide = s["fore"], s["aft"], s["side_deck"]
        a, b = h.t_at(aft), h.t_at(fore)
        t = h.ts(0.0, 1.0)
        t = np.unique(np.concatenate([t, [a, b]]))
        rim = h.sheer(t)
        up = (0, 1, 0)
        on = lambda q: np.stack([np.zeros(q.shape[:2]), np.ones(q.shape[:2]), np.zeros(q.shape[:2])], -1)
        well = (t >= a - 1e-9) & (t <= b + 1e-9)
        inner = h.sheer(t[well], wide, 0.015)
        flat(half, np.stack([rim[well], inner], 1), up, DECK)
        # Coaming, then the wall down to the sole.
        top = inner + [0, s["coaming"], 0]
        surface(half, np.stack([inner, top], 1), PAINT_LOOK, lambda p: np.stack([np.ones(p.shape[:2]), np.zeros(p.shape[:2]), np.zeros(p.shape[:2])], -1))
        inside = top - [0.035, 0, 0]
        flat(half, np.stack([top, inside], 1), up, WOOD if s.get("trim") else STRIPE)
        foot = inside * [1, 0, 1] + [-0.05, s["sole"], 0]
        surface(half, np.stack([inside, foot], 1), LINER, lambda p: -np.stack([np.ones(p.shape[:2]), np.zeros(p.shape[:2]), np.zeros(p.shape[:2])], -1))
        flat(half, np.stack([foot, foot * [0, 1, 1]], 1), up, SOLE)
        self.rim = [np.array(x) for x in (top, inside, foot)]
        for i, way in ((-1, 1.0), (0, -1.0)):  # bulkheads at both ends of the well, seen from inside
            y = np.linspace(0, 1, 2)[:, None]
            edge = foot[i] * (1 - y) + top[i] * y
            flat(half, np.stack([edge, edge * [0, 1, 1]], 1), (0, 0, way), LINER)
        # Foredeck and stern deck with a little camber.
        for mask in (t >= b - 1e-9, t <= a + 1e-9):
            r = rim[mask]
            x = np.linspace(0, 1, 5)[None, :, None]
            p = r[:, None] * (1 - x) + (r * [0, 1, 1])[:, None] * x
            p[..., 1] += 0.05 * np.sin(x[..., 0] * math.pi / 2) * (r[:, None, 0] / s["beam"])
            surface(half, p, DECK, on)
        for i in (0, -1):  # the step up from deck to coaming, across the boat
            c = np.stack([inner[i], top[i]])
            flat(half, np.stack([c, c * [0, 1, 1]], 1), (0, 0, 1.0 if i == 0 else -1.0), PAINT_LOOK)
        tube(half, h.sheer(h.ts(0, 1.0), -0.015, -0.03), 0.034, RUBBER, 5 if self.far else 8)
        if not self.far:
            for z in s["cleats"]:
                c = h.sheer(np.array([h.t_at(z)]), wide * 0.5, 0.035)[0]
                tube(half, [c + [0, 0, -0.09], c + [0, 0.012, -0.03], c + [0, 0.012, 0.03], c + [0, 0, 0.09]], [0.009, 0.013, 0.013, 0.009], STEEL, 7)
                tube(half, [c - [0, 0.04, 0], c + [0, 0.012, 0]], 0.012, STEEL, 6)
        self.part("Body").both(half)

    def lid(self):
        """Closes the cockpit at the coaming. Never seen: it only hides the sea inside the hull."""
        top = self.rim[0]
        part = Part()
        flat(part, np.stack([top * [-1, 1, 1], top], 1), (0, 1, 0), DARK)
        return part

    def rail(self, z0, z1, high, node="Body"):
        """Bent steel bow rail on stanchions."""
        h, part = self.hull, Part()
        t = np.linspace(h.t_at(z0), 0.985, 16)
        lift = high * smooth(0.0, 0.18, (t - t[0]) / (t[-1] - t[0]))
        line = h.sheer(t, 0.07, 0.0) + np.stack([0 * t, lift, 0 * t], 1)
        tube(part, line, 0.014, STEEL, 5 if self.far else 7)
        for i in (4, 8, 12):
            tube(part, [line[i], line[i] * [1, 0, 1] + [0, h.sheer_y(t[i]), 0]], 0.011, STEEL, 5)
        self.part(node).both(part)
        tip = line[-1]
        tube(self.part(node), [tip * [-1, 1, 1], tip + [0, 0, -0.02], tip], 0.014, STEEL, 6)

    def outboard(self, x, scale, cowl, band):
        """An engine on the transom, drawn about its steering pivot."""
        part = self.part("Outboard")
        s = self.s
        z, y = s["length"] / 2 + 0.17 * scale, self.hull.sheer_y(0.0) + 0.02

        def cap(q, p):
            p[..., 0] *= 1 - 0.18 * np.maximum(q[..., 1], 0) ** 2 - 0.08 * np.maximum(q[..., 2], 0)
            p[..., 1] += 0.05 * scale * q[..., 2] * np.maximum(q[..., 1], 0)
            return p
        seg = 1 if self.far else 4
        box(part, (x, y + 0.36 * scale, z + 0.08 * scale), (0.38 * scale, 0.52 * scale, 0.62 * scale), cowl, 0.11 * scale, seg, None, cap)
        box(part, (x, y + 0.13 * scale, z + 0.08 * scale), (0.40 * scale, 0.05 * scale, 0.64 * scale), band, 0.02, 1)
        box(part, (x, y - 0.18 * scale, z + 0.07 * scale), (0.16 * scale, 0.62 * scale, 0.26 * scale), DARK, 0.05, 1 if self.far else 2)
        low = -0.30 * scale
        box(part, (x, (y - 0.4 * scale + low) / 2, z + 0.07 * scale), (0.07 * scale, y - 0.4 * scale - low, 0.22 * scale), DARK, 0.03, 1)
        box(part, (x, 0.06, z + 0.12 * scale), (0.28 * scale, 0.02, 0.42 * scale), DARK, 0.008, 1)
        if self.far:
            return
        revolve(part, [(0.0, -0.24), (0.045, -0.19), (0.06, -0.05), (0.055, 0.15), (0.03, 0.22), (0.0, 0.23)], DARK, "z", (x, low + 0.06, z + 0.10 * scale), 14)
        for k in range(3):
            turn = euler(z=k * 120)
            box(part, np.array([x, low + 0.06, z + 0.27 * scale]) + turn @ [0, 0.10, 0], (0.09, 0.16, 0.012), STEEL, 0.005, 1, turn @ euler(y=28))
        box(part, (x, y - 0.02, s["length"] / 2 + 0.03), (0.26 * scale, 0.26, 0.10), DARK, 0.02, 1)

    def helm(self, x, z, y, screen=0.30, wide=0.72, look=LINER):
        """A console with wheel, throttle, compass and a wrap-round screen. (x, y, z) is the centre of the wheel."""
        part = self.part("Interior")
        sole = self.s["sole"]
        top = y + 0.06
        face = z - 0.13

        def rake(q, p):
            p[..., 2] += 0.09 * q[..., 1] * (q[..., 2] < 0)
            return p
        box(part, (x, (sole + top) / 2, face - 0.24), (wide, top - sole, 0.48), look, 0.05, 1 if self.far else 3, None, rake)
        if self.far:
            return
        box(part, (x, top - 0.05, face + 0.012), (wide * 0.88, 0.17, 0.02), DARK, 0.008)
        for d in (-0.24, -0.13, 0.24):
            revolve(part, [(0.042, 0.0), (0.042, 0.012), (0.034, 0.014), (0.0, 0.010)], GLOSS, "z", (x + d * wide / 0.72, top - 0.045, face + 0.02), 16)
        box(part, (x + 0.09, top - 0.045, face + 0.024), (0.15, 0.10, 0.012), Look("0b1a1f", 0, 0.2, RUNNING), 0.004)
        revolve(part, [(0.07, 0.0), (0.075, 0.03), (0.06, 0.07), (0.0, 0.10)], GLOSS, "y", (x, top, face - 0.12), 16)
        tilt = euler(x=self.s["column"])
        c = np.array([x, y, z])
        turning = self.part("Steering")
        ring = [c + tilt @ [0.18 * math.cos(a), 0.18 * math.sin(a), 0] for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)]
        tube(turning, ring, 0.014, STEEL if not self.s.get("trim") else WOOD, 7, closed=True)
        revolve(turning, [(0.0, -0.02), (0.045, -0.015), (0.04, 0.02), (0.0, 0.03)], STEEL, "z", c, 14)
        for k in range(5):
            a = math.radians(90 + 72 * k)
            tube(turning, [c, c + tilt @ [0.175 * math.cos(a), 0.175 * math.sin(a), 0]], 0.007, STEEL, 5, caps=False)
        tube(part, [c, [x, y - 0.03, face]], 0.026, DARK, 8)
        # Throttle on the right-hand side of the console
        t = np.array([x + wide * 0.40, top + 0.01, face - 0.06])
        box(part, t, (0.09, 0.05, 0.16), DARK, 0.015, 2)
        tube(part, [t, t + [0, 0.16, -0.05]], 0.010, STEEL, 6)
        box(part, t + [0, 0.17, -0.055], (0.05, 0.045, 0.045), RUBBER, 0.018, 2)
        # Screen: three raked panes in a steel frame
        glass, rim = self.part("Glass"), self.part("Body")
        w, d = wide * 0.52, 0.30
        foot = np.array([[-w, top, face - 0.02], [-w * 0.86, top, face - d], [w * 0.86, top, face - d], [w, top, face - 0.02]]) + [x, 0, 0]
        head = foot + [[0, screen * 0.72, 0.03], [0.02, screen, 0.13], [-0.02, screen, 0.13], [0, screen * 0.72, 0.03]]
        for i in range(3):
            p = np.array([[foot[i], head[i]], [foot[i + 1], head[i + 1]]])
            n = np.cross(p[1, 0] - p[0, 0], p[0, 1] - p[0, 0])
            n = n / np.linalg.norm(n)
            n = -n if n[2] > 0 or (i != 1 and n[0] * (i - 1) < 0) else n
            flat(glass, p, n, LENS)
            flat(glass, p - n * 0.006, -n, LENS)
        tube(rim, head, 0.011, STEEL, 6)
        for a_, b_ in zip(foot, head):
            tube(rim, [a_, b_], 0.009, STEEL, 6, caps=False)

    def bench(self, x, z, y, wide, look=SEAT, back=0.42):
        """A padded helm seat on a locker. y is the top of the cushion."""
        part = self.part("Interior")
        sole = self.s["sole"]
        seg = 1 if self.far else 3
        box(part, (x, (sole + y - 0.1) / 2, z), (wide * 0.92, y - 0.1 - sole, 0.44), LINER, 0.03, 1)
        box(part, (x, y - 0.055, z), (wide, 0.11, 0.50), look, 0.04, seg)
        if back:
            box(part, (x, y + back * 0.55, z + 0.27), (wide, back, 0.10), look, 0.04, seg, euler(x=12))

    def lights(self):
        s, h = self.s, self.hull
        for side, look in ((-1, RED_LAMP), (1, GREEN_LAMP)):
            c = h.sheer(np.array([h.t_at(s["nav"])]), 0.10, 0.075)[0] * [side, 1, 1]
            box(self.part("LightsFront"), c, (0.05, 0.06, 0.11), look, 0.012)
            box(self.part("Body"), c - [side * 0.03, 0, 0], (0.02, 0.09, 0.15), DARK, 0.005)

    def finish(self):
        return self.parts


def dip(centre, radius, look, part, thick, axis="z", sides=24):
    """A ring, for lifebuoys and coiled rope."""
    a = np.linspace(0, 2 * math.pi, sides, endpoint=False)
    zero = 0 * a
    ring = {"z": [np.cos(a), np.sin(a), zero], "y": [np.cos(a), zero, np.sin(a)], "x": [zero, np.cos(a), np.sin(a)]}[axis]
    tube(part, np.stack(ring, 1) * radius + centre, thick, look, 8, closed=True)


# ================================================================= Skerrow Tern: an open workboat

def draw_tern(b):
    b.shell()
    s = b.s
    sole = s["sole"]
    b.helm(0.0, *s["wheel"])
    b.bench(0.0, s["seat_z"], s["hip"] - 0.05, 0.86)
    b.outboard(0.0, 1.0, PAINT_LOOK, STRIPE)
    b.rail(-1.0, None, 0.34)
    b.lights()
    inner, body = b.part("Interior"), b.part("Body")
    # A thwart locker across the bow end of the well, with a hatch in it.
    box(inner, (0, sole + 0.19, s["fore"] + 0.27), (1.30, 0.38, 0.50), LINER, 0.03, 2)
    box(inner, (0, sole + 0.395, s["fore"] + 0.27), (1.10, 0.03, 0.42), WOOD, 0.01, 1)
    if b.far:
        return
    for k, r in enumerate((0.20, 0.165, 0.13)):
        dip((0.0, b.hull.sheer_y(0.86) + 0.075 + 0.012 * k, -2.15), r, ROPE, body, 0.016, "y")
    dip((0.0, sole + 0.42, s["wheel"][0] - 0.13 - 0.50), 0.21, ORANGE, inner, 0.05)
    box(inner, (-0.55, sole + 0.15, 1.95), (0.34, 0.30, 0.22), ORANGE, 0.04, 2)  # fuel can
    tube(inner, [(-0.62, sole + 0.30, 1.95), (-0.62, sole + 0.35, 1.95), (-0.48, sole + 0.35, 1.95), (-0.48, sole + 0.30, 1.95)], 0.012, ORANGE, 6)
    for z in np.arange(s["fore"] + 0.75, s["aft"] - 0.15, 0.22):  # duckboards
        for x in (-0.62, 0.62):
            box(inner, (x, sole + 0.012, z), (0.36, 0.022, 0.13), WOOD, 0.004)
    for x in (-0.36, 0.36):
        tube(body, [(x, b.hull.sheer_y(0.0) + 0.02, 2.95), (x, b.hull.sheer_y(0.0) + 0.02, 2.80)], 0.02, STEEL, 6)
    pole = np.array([0.55, b.hull.sheer_y(0.02), 2.86])
    tube(body, [pole, pole + [0, 0.85, 0]], 0.012, STEEL, 6)
    box(b.part("LightsRear"), pole + [0, 0.88, 0], (0.05, 0.07, 0.05), STERN_LAMP, 0.015)
    lamp = np.array([0, b.hull.sheer_y(1.0) + 0.10, -s["length"] / 2 + 0.42])
    revolve(body, [(0.0, 0.10), (0.05, 0.08), (0.075, 0.0), (0.078, -0.04)], DARK, "z", lamp, 16)
    revolve(b.part("LightsFront"), [(0.07, -0.035), (0.04, -0.045), (0.0, -0.05)], WHITE_LAMP, "z", lamp, 16)
    for z in (-0.9, 0.9):  # fenders
        for side in (-1, 1):
            c = b.hull.sheer(np.array([b.hull.t_at(z)]), -0.09, -0.20)[0] * [side, 1, 1]
            tube(body, [c + [0, 0.20, 0], c + [0, 0.15, 0], c + [0, -0.15, 0], c + [0, -0.20, 0]], [0.02, 0.075, 0.075, 0.02], STRIPE, 12)
            tube(body, [c + [0, 0.19, 0], c + [-side * 0.12, 0.26, 0]], 0.007, ROPE, 5)


TERN = dict(id="tern", name="Skerrow Tern", length=6.2, beam=1.08, chine=0.84, high=1.02, spring=0.34, rake=1.0, draft=0.42, fore=-1.35, aft=2.55,
            side_deck=0.17, coaming=0.05, sole=0.60, cleats=(-2.0, 0.2, 2.3), nav=-1.9, wheel=(0.02, 1.42), column=-28, seat_z=0.66, hip=1.10, draw=draw_tern)


# ================================================================= Skerrow Warden: the constabulary's launch

def draw_warden(b):
    b.shell()
    s = b.s
    sole = s["sole"]
    b.helm(0.0, *s["wheel"], screen=0.16, wide=1.30, look=DARK)
    for x in (0.0,):
        b.bench(x, s["seat_z"], s["hip"] - 0.05, 0.62, SEAT_DARK, 0.62)
    for x in (-0.36, 0.36):
        b.outboard(x, 1.12, NAVY, LIME)
    b.rail(-1.6, None, 0.42)
    b.lights()
    body, inner, glass = b.part("Body"), b.part("Interior"), b.part("Glass")
    # Wheelhouse: raked corner posts, a hardtop, and glass in front and at the sides.
    roof, z0, z1, w = 2.92, -1.42, 0.98, 1.02
    base = b.hull.sheer_y(b.hull.t_at(-0.5)) + 0.07

    def crown(q, p):
        p[..., 1] += 0.05 * (1 - q[..., 0] ** 2) * (q[..., 1] > 0)
        return p
    box(body, (0, roof + 0.05, (z0 + z1) / 2 + 0.16), (w * 2 + 0.16, 0.11, z1 - z0 + 0.36), WHITE, 0.05, 1 if b.far else 3, None, crown)
    posts = [(w, z0 - 0.38, z0 + 0.08), (w, -0.30, -0.22), (w, z1, z1 - 0.04)]
    for x, za, zb in posts:
        for side in (-1, 1):
            tube(body, [(side * x, base - 0.05, za), (side * (x - 0.05), roof, zb)], 0.034, WHITE, 5 if b.far else 8)
    tube(body, [(-w, base + 0.0, z0 - 0.38), (w, base + 0.0, z0 - 0.38)], 0.03, WHITE, 6)
    pane = lambda a, c, d, e, n: (flat(glass, np.array([[a, c], [d, e]], float), n, LENS), flat(glass, np.array([[a, c], [d, e]], float) - np.array(n) * 0.008, [-k for k in n], LENS))
    zf, zt = z0 - 0.38, z0 + 0.08
    tilt = np.array([0, 0.46, -(roof - base)]) / math.hypot(0.46, roof - base)
    for xa, xb in ((-w, -0.02), (0.02, w)):
        pane((xa, base, zf), (xa * 0.95, roof, zt), (xb, base, zf), (xb * 0.95, roof, zt), tilt.tolist())
    for side in (-1, 1):
        pane((side * w, base, zf), (side * (w - 0.05), roof, zt), (side * w, base, -0.30), (side * (w - 0.05), roof, -0.22), (side, 0.03, 0))
    tube(body, [(0, base, zf), (0, roof, zt)], 0.024, WHITE, 6)
    # Livery to match the patrol cars: navy and lime blades, sweeping back.
    half = Part()
    for za, zb, look in ((-2.5, 0.75, NAVY), (0.87, 1.17, LIME), (1.29, 1.95, NAVY)):
        patch(half, b.hull, za, zb, 0.24, 0.93, 0.5, look)
    body.both(half)
    # Beacons on the roof, blue on both sides.
    for side, first, second in ((1, BEACON_A, BEACON_B), (-1, BEACON_B, BEACON_A)):
        box(body, (side * 0.34, roof + 0.15, -0.5), (0.62, 0.05, 0.24), DARK, 0.02, 1)
        for k, channel in enumerate((second, first, first)):
            box(body, (side * (0.16 + 0.19 * k), roof + 0.20, -0.5), (0.17, 0.08, 0.22), Look("2f6dff" if k else "f4f7ff", 0, 0.2, channel), 0.02, 1)
    if b.far:
        return
    words = Part()
    lettering(words, b.hull, "CONSTABULARY", -0.85, 0.62, 0.17, WHITE)
    body.merge(words)
    words = Part()
    lettering(words, b.hull, "CONSTABULARY", -0.85, 0.62, 0.17, WHITE, reverse=True)
    body.merge(words, mirror=True)
    mast = np.array([0, roof + 0.08, 0.75])
    tube(body, [mast, mast + [0, 0.75, 0.12]], 0.018, WHITE, 7)
    tube(body, [mast + [0.6, 0, 0], mast + [0.62, 1.5, 0.25]], [0.010, 0.003], DARK, 5)
    box(b.part("LightsRear"), mast + [0, 0.80, 0.13], (0.06, 0.09, 0.06), STERN_LAMP, 0.02)
    revolve(body, [(0.0, 0.10), (0.26, 0.09), (0.28, 0.03), (0.26, -0.03), (0.0, -0.05)], WHITE, "y", mast + [0, 0.42, 0.02], 22)  # radar
    for x in (-0.55, 0.55):  # searchlights
        c = np.array([x, roof + 0.21, z0 + 0.25])
        revolve(body, [(0.0, 0.13), (0.07, 0.11), (0.10, 0.0), (0.105, -0.06)], DARK, "z", c, 18)
        revolve(b.part("LightsFront"), [(0.095, -0.05), (0.05, -0.065), (0.0, -0.07)], WHITE_LAMP, "z", c, 18)
        tube(body, [c - [0, 0.10, 0], c], 0.018, DARK, 6)
    for x in (-0.72, 0.72):  # lockers along the stern
        box(inner, (x, sole + 0.21, 2.55), (0.42, 0.42, 1.3), LINER, 0.03, 2)
        box(inner, (x, sole + 0.44, 2.55), (0.44, 0.06, 1.32), SEAT_DARK, 0.025, 2)
    dip((0.0, sole + 0.55, b.s["fore"] + 0.06), 0.24, ORANGE, inner, 0.055)
    for z in (0.2, 2.2):
        for side in (-1, 1):
            c = b.hull.sheer(np.array([b.hull.t_at(z)]), -0.10, -0.24)[0] * [side, 1, 1]
            tube(body, [c + [0, 0.26, 0], c + [0, 0.20, 0], c + [0, -0.20, 0], c + [0, -0.26, 0]], [0.02, 0.09, 0.09, 0.02], NAVY, 12)


WARDEN = dict(id="warden", name="Skerrow Warden", length=8.6, beam=1.34, chine=1.05, high=1.28, spring=0.42, rake=1.3, draft=0.55, fore=-1.75, aft=3.55,
              side_deck=0.20, coaming=0.06, sole=0.78, cleats=(-2.9, 0.4, 3.3), nav=-2.6, wheel=(-0.42, 1.62), column=-28, seat_z=0.24, hip=1.30, draw=draw_warden)

DESIGNS = [TERN, WARDEN]


def hulls(boat):
    """Convex pieces she can stand among: the bottom up to the sole, the bow, both sides, the stern and the console."""
    s, h = boat.s, boat.hull
    t = np.linspace(0, 1, 14)
    sides = np.concatenate([h.keel(t), h.chine(t), h.side(t, 0.5)])
    low = np.concatenate([sides[sides[:, 1] <= s["sole"]], h.side(t, 0.3)])
    low[:, 1] = np.minimum(low[:, 1], s["sole"])
    fore = h.t_at(s["fore"])
    bow_t = np.linspace(fore, 1, 7)
    bow = np.concatenate([h.sheer(bow_t), h.side(bow_t, 0.2), h.keel(bow_t)])
    aft = h.t_at(s["aft"])
    wall_t = np.linspace(aft, fore, 6)
    wall = np.concatenate([h.sheer(wall_t), h.side(wall_t, 0.3), h.sheer(wall_t, s["side_deck"] + 0.04, s["coaming"]), h.sheer(wall_t, s["side_deck"] + 0.06) * [1, 0, 1] + [0, s["sole"], 0]])
    stern = np.concatenate([h.sheer(np.array([0.0, aft])), h.side(np.array([0.0, aft]), 0.0)])
    z, y = s["wheel"]
    wide = 0.36 if s["id"] == "tern" else 0.65
    console = np.array([[x, q, z - d] for x in (-wide, wide) for q in (s["sole"], y + 0.06) for d in (0.13, 0.60)])
    both = lambda p: np.concatenate([p, p * [-1, 1, 1]])
    return {"HullLow": both(low), "HullBow": both(bow), "HullRight": wall, "HullLeft": wall * [-1, 1, 1], "HullStern": both(stern), "HullConsole": console}


def write_hull(name, points):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(p[0], -p[2], p[1]) for p in points], [], [])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    made = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({g for g in made["geom_interior"] + made["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(7), verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, mesh))


def build(spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    boat = Boat(spec)
    spec["draw"](boat)
    parts = dict(boat.finish())
    parts["Lid"] = boat.lid()
    far = Boat(spec, far=True)
    spec["draw"](far)
    whole = Part()
    for part in far.finish().values():
        whole.merge(part)
    for slot in whole.slot:
        slot[slot == GLASS] = DETAIL
    parts["Far"] = whole
    z, y = spec["wheel"]
    origins = {"Steering": (0, y, z), "Outboard": (0, 0, spec["length"] / 2 + 0.05)}
    report = []
    for name, part in parts.items():
        if part.count():
            part.to_object(name, origins.get(name, (0, 0, 0)))
            report.append("%s %d" % (name, part.count()))
    for name, points in hulls(boat).items():
        write_hull(name, points)
    path = os.path.join(ROOT, "assets/vehicles", spec["id"] + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
    print("BUILT %-8s %s" % (spec["id"], ", ".join(report)))


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for design in DESIGNS:
        if not wanted or design["id"] in wanted:
            build(design)
