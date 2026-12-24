"""Builds Skelmar's city tram from code. It is a model only: nothing drives it but the game's own line.

blender -b --python-exit-code 1 -P tools/blender/build_tram.py

Output: assets/vehicles/tram.glb. Origin at rail level in the middle, forward -Z, doors on the right (+X).
Nodes: Body, Glass, Interior, LightsFront, LightsRear, Pantograph, the door leaves DoorFrontFore, DoorFrontAft,
DoorRearFore and DoorRearAft (drawn shut), a one-mesh Far version, and Hull* boxes that leave the doorways open.
Material slots and lamp channels are the cars'. The maker, livery and lettering are invented for this game.
"""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from build_vehicles import *  # noqa: F403

HALF, CAB, JOINT = 7.0, 5.86, 0.36      # half length, where the nose begins, half the bellows
FLOOR, SILL, HEAD_ROW, CANT = 0.35, 1.10, 2.40, 2.72
DOORS = [(-3.80, -2.40), (2.40, 3.80)]
DOOR_TOP = 2.34
BOGIES, WHEEL_R = (-4.95, 4.95), 0.30
WALL = 0.07
CREAM = Look("d8d2c0", 0.0, 0.32)
ROOF = Look("8d918f", 0.1, 0.6)
LINING = Look("c4beb0", 0.0, 0.7)
CEILING = Look("d6d3ca", 0.0, 0.7)
GROUND = Look("3b3e41", 0.0, 0.85)
RIB = Look("26282a", 0.0, 0.85)
POLE = Look("d39a1e", 0.1, 0.35)
SEAT = Look("234a4a", 0.0, 0.9)
SEAT_TRIM = Look("a8552d", 0.0, 0.85)
SHELL = Look("5b6062", 0.0, 0.5)
EDGE = Look("e0b52c", 0.0, 0.6)
ROOM_LIGHT = Look("fff1d8", 0.0, 0.4, RUNNING)

# Half the cross-section, from the skirt to the ridge: y, half width, depth of the nose ahead of the cab line.
PROFILE = [(0.20, 1.130, 0.86), (0.34, 1.170, 0.98), (0.52, 1.190, 1.06), (0.78, 1.200, 1.12), (0.94, 1.200, 1.14), (SILL, 1.200, 1.13),
           (1.50, 1.198, 1.07), (1.95, 1.190, 0.95), (HEAD_ROW, 1.170, 0.78), (2.56, 1.150, 0.71), (CANT, 1.105, 0.62), (2.84, 1.010, 0.50),
           (2.94, 0.850, 0.36), (3.01, 0.600, 0.22), (3.05, 0.300, 0.10), (3.06, 0.001, 0.02)]
Y, W, D = (np.array(c) for c in zip(*PROFILE))


def rows(coarse):
    """Heights to build at, always including the edges that finishes change on."""
    if coarse:
        return np.array([0.20, 0.34, 0.94, SILL, 1.75, HEAD_ROW, CANT, 2.84, 2.94, 3.06])
    out = []
    for a, b in zip(Y[:-1], Y[1:]):
        out += np.linspace(a, b, 3 if b <= CANT else 4)[:-1].tolist()
    return np.array(out + [Y[-1]])


WIDTH, NOSE = pchip(Y, W), pchip(Y, D)


def nose_point(t, y, end):
    """The rounded end: t runs from the side (0) to the middle (1). end is -1 in front, 1 behind."""
    t, y = np.broadcast_arrays(np.asarray(t, float), np.asarray(y, float))
    n = 2.7
    a = t * math.pi / 2
    x = WIDTH(y) * np.cos(a) ** (2 / n)
    z = CAB + NOSE(y) * np.sin(a) ** (2 / n)
    return np.stack([x, y, z * end], -1)


def nose_at(t, y, end):
    """Position and outward normal on the end."""
    e = 1e-3
    p = nose_point(t, y, end)
    du = nose_point(min(t + e, 1.0), y, end) - nose_point(max(t - e, 0.0), y, end)
    dv = nose_point(t, y + e, end) - nose_point(t, y - e, end)
    n = np.cross(du, dv)
    n /= max(np.linalg.norm(n), 1e-9)
    return p, n if n @ [p[0], 0, end] > 0 else -n


def t_at(x, y):
    """Where on the end the half width reaches x."""
    return math.acos(np.clip(x / WIDTH(y), 0, 1) ** (2.7 / 2)) / (math.pi / 2)


def paint_of(y):
    return TRIM if y < 0.34 else PAINT_LOOK if y < 0.94 else CREAM if y < SILL else GLOSS if y < CANT else ROOF if y > 2.84 else CREAM


def surface(part, p, looks, outward):
    """Quads with smooth normals. looks[i][j] is a Look, or None for a hole. outward(p) says which way is out."""
    du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
    n = np.cross(du, dv)
    n *= np.where(np.sum(n * outward(p), 2, keepdims=True) < 0, -1, 1)
    length = np.linalg.norm(n, axis=2, keepdims=True)
    n = np.where(length > 1e-9, n / np.maximum(length, 1e-9), [0, 1.0, 0])
    for i in range(p.shape[0] - 1):
        for j in range(p.shape[1] - 1):
            if looks[i][j] is not None:
                target, look = looks[i][j]
                target.grid(p[i:i + 2, j:j + 2], n[i:i + 2, j:j + 2], look)


class Tram:
    def __init__(self, far=False):
        self.far = far
        self.parts = {}

    def at(self, name):
        return self.parts.setdefault("Body" if self.far else name, Part())

    # ------------------------------------------------------------ outside

    def windows(self, side):
        """Spans of side glass; a doorway takes the place of a window on the right."""
        spans = [(-5.70, -5.02), (-4.94, -3.88), (-3.80, -2.40), (-2.32, -1.42), (-1.34, -0.44)]
        spans += [(-b, -a) for a, b in reversed(spans)]
        return [s for s in spans if side < 0 or s not in DOORS]

    def sides(self):
        ys = rows(self.far)
        body, glass = self.at("Body"), self.at("Glass")
        dark = Look("0a0f10", 0.2, 0.08)
        clear = Look("101a18", 0, 0.04, slot=DETAIL if self.far else GLASS)
        for side in (-1, 1):
            spans = self.windows(side)
            for z0, z1 in ((-CAB, -JOINT), (JOINT, CAB)):
                cuts = {z0, z1, *(z for s in spans for z in s if z0 <= z <= z1), *(z for s in DOORS for z in s if z0 <= z <= z1 and side > 0)}
                if not self.far:
                    cuts |= set(np.linspace(z0, z1, 7))
                zs = np.array(sorted(cuts))
                heights = np.array(sorted({*ys, *((FLOOR, DOOR_TOP) if side > 0 else ())}))
                p = np.stack(np.broadcast_arrays(side * WIDTH(heights)[None], heights[None], zs[:, None]), -1)
                looks = []
                for a, b in zip(zs[:-1], zs[1:]):
                    m = (a + b) / 2
                    column = []
                    for lo, hi in zip(heights[:-1], heights[1:]):
                        y = (lo + hi) / 2
                        door = side > 0 and any(d0 < m < d1 for d0, d1 in DOORS)
                        if door and FLOOR < y < DOOR_TOP:
                            column.append(None)
                        elif SILL < y < HEAD_ROW and any(s0 < m < s1 for s0, s1 in spans):
                            column.append((glass, dark if self.far else clear))
                        else:
                            column.append((body, paint_of(y)))
                    looks.append(column)
                surface(body, p, looks, lambda q, s=side: np.array([s, 0.3, 0]) * np.ones_like(q))

    def ends(self):
        ys = rows(self.far)
        body, glass = self.at("Body"), self.at("Glass")
        ts = np.linspace(0, 1, 7 if self.far else 25)
        for end in (-1, 1):
            for side in (-1, 1):
                p = nose_point(ts[:, None], ys[None], end) * [side, 1, 1]
                looks = []
                for a, b in zip(ts[:-1], ts[1:]):
                    m = (a + b) / 2
                    column = []
                    for lo, hi in zip(ys[:-1], ys[1:]):
                        y = (lo + hi) / 2
                        pillar = 0.20 < m < 0.29
                        if SILL < y < HEAD_ROW and not pillar:
                            column.append((glass, Look("0a0f10", 0.2, 0.08) if self.far else Look("101a18", 0, 0.04, slot=GLASS)))
                        else:
                            column.append((body, paint_of(y)))
                    looks.append(column)
                surface(body, p, looks, lambda q, e=end, s=side: np.array([s * 1.0, 0.4, e * 1.0]) * np.ones_like(q))

    def ribbon(self, node, end, side, t0, t1, y0, y1, width, look, lift=0.004):
        """A flat strip that follows the nose."""
        ts = np.linspace(t0, t1, 5 if self.far else 14)
        ys = np.linspace(y0, y1, len(ts))
        q, m = np.zeros((len(ts), 2, 3)), np.zeros((len(ts), 2, 3))
        for i, (t, y) in enumerate(zip(ts, ys)):
            for j, d in enumerate((-width / 2, width / 2)):
                p, n = nose_at(t, y + d, end)
                q[i, j], m[i, j] = (p + n * lift) * [side, 1, 1], n * [side, 1, 1]
        self.at(node).grid(q, m, look)

    def lamps(self):
        for end in (-1, 1):
            node = "LightsFront" if end < 0 else "LightsRear"
            for side in (-1, 1):
                turn = SIGNAL_R if side > 0 else SIGNAL_L
                # A dark blade from the corner towards the middle holds every lamp.
                self.ribbon("Body", end, side, 0.24, 0.80, 0.700, 0.700, 0.185, GLOSS, 0.003)
                self.ribbon(node, end, side, 0.26, 0.80, 0.768, 0.768, 0.020, lamp(RUNNING if end < 0 else TAIL, "f2f6ff" if end < 0 else "ff1c14"), 0.008)
                self.ribbon(node, end, side, 0.26, 0.37, 0.690, 0.690, 0.085, lamp(turn, "ff9a2e"), 0.008)
                spots = [(0.45, HEAD, "f3f1e6"), (0.56, HEAD, "f3f1e6")] if end < 0 else [(0.45, BRAKE, "ff2a1c"), (0.56, TAIL, "ff1c14")]
                for t, channel, colour in spots:
                    p, n = nose_at(t, 0.690, end)
                    unit = Part()
                    sides = 8 if self.far else 20
                    revolve(unit, [(0.001, 0.020), (0.030, 0.018), (0.046, 0.008)][::-1], Look(colour, 0.5, 0.12, channel), "z", sides=sides)
                    revolve(unit, [(0.058, -0.01), (0.058, 0.010), (0.046, 0.012)], CHROME, "z", sides=sides)
                    self.at(node).merge(unit, matrix=(frame(n * [side, 1, 1]), p * [side, 1, 1]))
            # Route board over the windscreen; the game writes on it.
            board = self.at("Body")
            p, n = nose_at(1.0, 2.56, end)
            for side in (-1, 1):
                self.ribbon("Body", end, side, t_at(0.72, 2.56), 1.0, 2.56, 2.56, 0.235, Look("050606", 0.0, 0.35), 0.006)
                self.ribbon("Body", end, side, t_at(0.72, 2.56), 1.0, 2.69, 2.69, 0.014, SATIN, 0.010)
                self.ribbon("Body", end, side, t_at(0.72, 2.56), 1.0, 2.435, 2.435, 0.014, SATIN, 0.010)
            if self.far:
                continue
            # Wiper, coupler flap, fleet number and a climbing-line mark: one bar that steps upward.
            wipe = [nose_at(t, y, end) for t, y in ((0.97, SILL + 0.02), (0.93, 1.45), (0.88, 1.85))]
            tube(board, [q + m * 0.022 for q, m in wipe], 0.011, TRIM, 6)
            q, m = nose_at(1.0, 0.42, end)
            box(board, q * [0, 1, 1] + m * 0.01, (0.62, 0.20, 0.05), TRIM, 0.02, 2)
            for k, (x, y) in enumerate(((-0.16, 0.99), (-0.05, 1.02), (0.06, 1.05))):
                q, m = nose_at(t_at(abs(x), y), y, end)
                box(board, q * [np.sign(x), 1, 1] + m * 0.004, (0.095, 0.018, 0.010), PAINT_LOOK, 0.003)
            flat = text_outline("207", 0.10).reshape(-1, 2)
            q, m = nose_at(1.0, 0.83, end)
            pts = np.stack([flat[:, 0] * end, flat[:, 1] + 0.83, np.zeros(len(flat))], 1)
            pts[:, 2] = [nose_point(t_at(abs(a), b), b, end)[2] + end * 0.005 for a, b in pts[:, :2]]
            board.add(pts.reshape(-1, 3, 3), np.broadcast_to(m, (len(pts) // 3, 3, 3)), CREAM)

    def bellows(self):
        """Folded rubber between the two halves, seen from both sides."""
        out = self.at("Body")
        count = 3 if self.far else 15
        ys = np.concatenate([[0.26], rows(True)[1:]])
        loop = np.array([(WIDTH(y), y) for y in ys])
        loop = np.concatenate([loop, loop[::-1][1:] * [-1, 1]])
        zs = np.linspace(-JOINT - 0.02, JOINT + 0.02, count)
        for inside_ in (False, True) if not self.far else (False,):
            p = np.zeros((count, len(loop), 3))
            for k, z in enumerate(zs):
                shrink = (0.985 if k % 2 == 0 else 0.925) - (0.055 if inside_ else 0)
                p[k, :, 0] = loop[:, 0] * shrink
                p[k, :, 1] = 1.6 + (loop[:, 1] - 1.6) * shrink
                p[k, :, 2] = z
            centre = np.array([0, 1.6, 0])
            for k in range(count - 1):
                q = p[k:k + 2]
                n = np.cross(q[1:, 1:] - q[:1, :-1], q[:1, 1:] - q[1:, :-1])[0]
                away = (q[:, :-1] + q[:, 1:]).mean(0) / 2 - centre
                n *= np.where(np.sum(n * away, 1, keepdims=True) < 0, -1, 1) * (-1 if inside_ else 1)
                n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
                for j in range(len(loop) - 1):
                    (self.at("Interior") if inside_ else out).grid(q[:, j:j + 2], np.broadcast_to(n[j], (2, 2, 3)), RIB)
        for z in (-JOINT, JOINT):  # end frames
            for x in (-1.165, 1.165):
                box(out, (x, 1.45, z + math.copysign(0.02, z)), (0.075, 2.4, 0.06), TRIM, 0.01)

    def underneath(self):
        out = self.at("Body")
        box(out, (0, 0.27, 0), (2.22, 0.10, CAB * 2), UNDER, 0.01)
        for z in BOGIES:
            for dz in (-0.80, 0.80):
                for x in (-0.7175, 0.7175):
                    tyre = [(0.001, -0.065), (WHEEL_R, -0.065), (WHEEL_R, 0.065), (0.001, 0.065)]
                    revolve(out, tyre, STEEL, "x", (x, WHEEL_R, z + dz), 10 if self.far else 26)
                if not self.far:
                    tube(out, [(-0.7, WHEEL_R, z + dz), (0.7, WHEEL_R, z + dz)], 0.05, UNDER, 8)
            for x in (-0.90, 0.90):
                box(out, (x, 0.24, z), (0.09, 0.14, 2.2), UNDER, 0.02)
            if not self.far:
                box(out, (0, 0.17, z), (1.0, 0.12, 0.35), UNDER, 0.02)
                for x in (-0.7175, 0.7175):  # track brakes
                    box(out, (x, 0.11, z), (0.09, 0.07, 0.75), STEEL, 0.01)

    def roof(self):
        out = self.at("Body")
        for z, long, look in ((-4.55, 1.7, ROOF), (4.55, 1.7, ROOF), (1.75, 1.9, Look("a7a9a5", 0.1, 0.6)), (-1.15, 0.9, Look("a7a9a5", 0.1, 0.6))):
            box(out, (0, 3.14, z), (1.42, 0.30, long), look, 0.07, 1 if self.far else 3)
            if not self.far:
                for k in range(7):
                    for x in (-0.713, 0.713):
                        box(out, (x, 3.17, z + (k - 3) * 0.10), (0.008, 0.13, 0.055), DARK_VENT, 0.003)
        if not self.far:
            for z in (4.2, 4.9, -4.9, -4.2):
                revolve(out, [(0.24, 0.0), (0.24, 0.012), (0.20, 0.012), (0.19, 0.002), (0.001, 0.002)], DARK_VENT, "y", (0, 3.285, z), 24)
            for x in (-0.86, 0.86):  # cable runs
                tube(out, [(x, 2.985, -5.6), (x, 2.985, -0.45)], 0.022, TRIM, 6)
                tube(out, [(x, 2.985, 0.45), (x, 2.985, 5.6)], 0.022, TRIM, 6)

    def pantograph(self):
        """Single-arm collector. Its strips touch a wire 4.80 m above the rails."""
        out = self.at("Pantograph")
        red = Look("8e3428", 0.0, 0.5)
        z = PAN_Z
        for x in (-0.42, 0.42):
            tube(out, [(x, 3.16, z - 0.50), (x, 3.16, z + 0.62)], 0.025, red, 7)
            if not self.far:
                for dz in (-0.42, 0.54):
                    revolve(out, [(0.030, 0.0), (0.055, 0.015), (0.030, 0.035), (0.055, 0.055), (0.030, 0.075), (0.030, 0.10)], Look("6b2f22", 0, 0.3), "y", (x, 3.055, z + dz), 12)
        for dz in (-0.42, 0.54):
            tube(out, [(-0.42, 3.17, z + dz), (0.42, 3.17, z + dz)], 0.022, red, 7)
        knee, head = np.array([0, 3.92, z + 1.02]), np.array([0, 4.72, z - 0.05])
        tube(out, [(0, 3.20, z - 0.38), knee], [0.045, 0.035], red, 8)
        for x in (-0.05, 0.05):
            tube(out, [knee + [x, 0, 0], head + [x * 5.0, 0, 0]], [0.028, 0.018], red, 7)
        tube(out, [(0.09, 3.22, z - 0.20), knee + [0.09, -0.10, 0.03]], 0.012, STEEL, 5)
        tube(out, [(-0.07, 0, 0) + knee, (0.07, 0, 0) + knee], 0.045, red, 8)
        tube(out, [head + [-0.28, 0, 0], head + [0.28, 0, 0]], 0.018, red, 7)
        for dz in (-0.17, 0.17):
            c = head + [0, 0.055, dz]
            box(out, c, (1.02, 0.045, 0.045), Look("2a2b2c", 0.4, 0.5), 0.008)
            for x in (-1, 1):  # horns bend down so the wire cannot slip under
                tube(out, [c + [x * 0.50, 0, 0], c + [x * 0.68, -0.03, 0], c + [x * 0.80, -0.16, 0]], 0.014, red, 6)
        for x in (-0.28, 0.28):
            tube(out, [head + [x, 0.03, -0.18], head + [x, 0.03, 0.18]], 0.014, red, 6)

    # ------------------------------------------------------------ doors

    def doors(self):
        names = [("DoorFrontFore", "DoorFrontAft"), ("DoorRearFore", "DoorRearAft")]
        clear = Look("0a0f10", 0.2, 0.08) if self.far else Look("101a18", 0, 0.04, slot=GLASS)
        for (z0, z1), pair in zip(DOORS, names):
            mid = (z0 + z1) / 2
            if not self.far:  # the doorway itself: jambs, head, threshold
                for z in (z0, z1):
                    box(self.at("Body"), (1.145, (FLOOR + DOOR_TOP) / 2, z + (0.012 if z == z1 else -0.012)), (0.10, DOOR_TOP - FLOOR, 0.03), TRIM, 0.005)
                box(self.at("Body"), (1.12, DOOR_TOP + 0.015, mid), (0.12, 0.03, z1 - z0), TRIM, 0.005)
                box(self.at("Body"), (1.13, FLOOR - 0.012, mid), (0.15, 0.03, z1 - z0), EDGE, 0.005)
            for k, name in enumerate(pair):
                a, b = (z0 + 0.012, mid - 0.004) if k == 0 else (mid + 0.004, z1 - 0.012)
                c, long = (a + b) / 2, b - a
                part = self.at(name)
                x = 1.180
                y0, y1 = FLOOR + 0.02, DOOR_TOP - 0.015
                g0, g1 = 0.62, 2.20
                box(part, (x, (y0 + g0) / 2, c), (0.036, g0 - y0, long), PAINT_LOOK, 0.006)
                box(part, (x, (g1 + y1) / 2, c), (0.036, y1 - g1, long), GLOSS, 0.006)
                for z, s in ((a, 1), (b, -1)):
                    box(part, (x, (g0 + g1) / 2, z + s * 0.030), (0.036, g1 - g0, 0.060), GLOSS, 0.005)
                pane = np.array([[(x + 0.006, y, z) for y in (g0, g1)] for z in (a + 0.055, b - 0.055)])
                part.grid(pane, np.broadcast_to([1.0, 0, 0], pane.shape), clear)
                if not self.far:
                    edge = b if k == 0 else a
                    box(part, (x, (y0 + y1) / 2, edge + (0.002 if k == 0 else -0.002)), (0.030, y1 - y0, 0.010), RUBBER, 0.003)
                    tube(part, [(x - 0.055, 0.95, edge + (-0.045 if k == 0 else 0.045)), (x - 0.055, 1.55, edge + (-0.045 if k == 0 else 0.045))], 0.012, POLE, 6)
                    for y in (0.98, 1.52):
                        tube(part, [(x - 0.055, y, edge + (-0.045 if k == 0 else 0.045)), (x, y, edge + (-0.045 if k == 0 else 0.045))], 0.009, POLE, 5)

    # ------------------------------------------------------------ inside

    def lining(self):
        """Floor, inner walls, ceiling and lights."""
        part = self.at("Interior")
        inner = 1.2 - WALL
        for z0, z1 in ((-CAB, -JOINT + 0.06), (JOINT - 0.06, CAB)):
            box(part, (0, FLOOR - 0.015, (z0 + z1) / 2), (inner * 2, 0.03, z1 - z0), GROUND, 0.004)
        for end in (-1, 1):  # narrower under and over the driver, inside the rounded end
            box(part, (0, FLOOR - 0.015, (CAB + 0.30) * end), (1.60, 0.03, 0.66), GROUND, 0.004)
            box(part, (0, CANT + 0.01, (CAB + 0.17) * end), (1.55, 0.03, 0.40), CEILING, 0.008)
        revolve(part, [(0.80, 0.001), (0.80, 0.008), (0.001, 0.008)], Look("4a4d50", 0.4, 0.5), "y", (0, FLOOR, 0), 36)
        for z in (-0.62, 0.62):
            box(part, (0, FLOOR + 0.004, z), (inner * 2 - 0.1, 0.008, 0.05), EDGE, 0.002)
        for side in (-1, 1):
            spans = self.windows(side)
            x = side * inner
            for z0, z1 in ((-CAB, -JOINT - 0.02), (JOINT + 0.02, CAB)):
                walls = [(z0, z1)]
                if side > 0:
                    d0, d1 = next(d for d in DOORS if z0 < d[0] < z1)
                    walls = [(z0, d0 - 0.02), (d1 + 0.02, z1)]
                for a, b in walls:
                    m, long = (a + b) / 2, b - a
                    box(part, (x, (FLOOR + SILL) / 2, m), (0.03, SILL - FLOOR, long), LINING, 0.006)
                    box(part, (side * (inner + 0.025), SILL - 0.008, m), (0.085, 0.022, long), SHELL, 0.006)
                    edges = sorted({a, b, *(e for s in spans for e in s if a < e < b)})
                    for e0, e1 in zip(edges[:-1], edges[1:]):
                        if not any(s0 < (e0 + e1) / 2 < s1 for s0, s1 in spans):
                            box(part, (side * (inner + 0.004), (SILL + HEAD_ROW) / 2, (e0 + e1) / 2), (0.05, HEAD_ROW - SILL, max(e1 - e0, 0.03) + 0.004), LINING, 0.006)
                box(part, (side * (inner - 0.09), (HEAD_ROW + CANT) / 2 - 0.02, (z0 + z1) / 2), (0.10, CANT - HEAD_ROW - 0.02, z1 - z0), CEILING, 0.03, 2)
        for z0, z1 in ((-CAB, -JOINT - 0.02), (JOINT + 0.02, CAB)):
            m, long = (z0 + z1) / 2, z1 - z0
            box(part, (0, CANT + 0.01, m), (inner * 2 - 0.02, 0.03, long), CEILING, 0.008)
            for x in (-0.52, 0.52):
                box(part, (x, CANT - 0.012, m), (0.13, 0.024, long - 0.9), ROOM_LIGHT, 0.008)
                box(part, (x, CANT - 0.004, m), (0.19, 0.016, long - 0.8), SHELL, 0.006)

    def chair(self, x, z, turn, width=0.44):
        """A moulded seat. turn 1 faces forward, -1 back."""
        part = self.at("Interior")
        f = -turn  # z direction it faces
        y = FLOOR + 0.44
        box(part, (x, y, z), (width, 0.045, 0.42), SHELL, 0.018, 2)
        box(part, (x, y + 0.03, z), (width - 0.06, 0.04, 0.37), SEAT, 0.016, 2)
        lean = euler(x=10 * turn)
        c = np.array([x, y + 0.30, z - f * 0.235])
        box(part, c, (width, 0.62, 0.035), SHELL, 0.016, 2, lean)
        box(part, c + [0, 0.0, f * 0.022], (width - 0.06, 0.54, 0.035), SEAT, 0.015, 2, lean)
        box(part, c + [0, 0.235, f * 0.026], (width - 0.10, 0.055, 0.034), SEAT_TRIM, 0.012, 1, lean)
        tube(part, [(x - width * 0.38, y + 0.62, z - f * 0.30), (x - width * 0.30, y + 0.67, z - f * 0.305), (x + width * 0.30, y + 0.67, z - f * 0.305), (x + width * 0.38, y + 0.62, z - f * 0.30)], 0.013, POLE, 6)
        tube(part, [(x, FLOOR, z), (x, y, z)], 0.030, SHELL, 8)

    def pole(self, x, z, top=CANT):
        tube(self.at("Interior"), [(x, FLOOR, z), (x, top, z)], 0.016, POLE, 8, caps=False)

    def furnish(self):
        part = self.at("Interior")
        for end in (-1, 1):
            # Pairs on the left, singles on the right, face to face across the joint.
            for z, turn in ((0.86, -1), (1.66, -1)):
                for x in (-0.86, -0.41):
                    self.chair(x, z * end, turn * end)
                self.chair(0.86, z * end, turn * end)
            # Long benches over the wheels.
            z0, z1 = 3.92 * end, 5.38 * end
            m = (z0 + z1) / 2
            for side in (-1, 1):
                box(part, (side * 0.83, FLOOR + 0.16, m), (0.60, 0.34, abs(z1 - z0)), SHELL, 0.02)
                for k in range(3):
                    z = m + (k - 1) * 0.47
                    box(part, (side * 0.83, FLOOR + 0.365, z), (0.52, 0.07, 0.44), SEAT, 0.025, 2)
                    box(part, (side * 1.085, FLOOR + 0.62, z), (0.06, 0.46, 0.44), SEAT, 0.025, 2)
                    box(part, (side * 1.052, FLOOR + 0.80, z), (0.02, 0.055, 0.38), SEAT_TRIM, 0.008)
                self.pole(side * 0.56, z0 + 0.02 * end)
            # Glass-edged screens and poles by the doorway, a leaning rail across from it.
            for z in (2.34 * end, 3.86 * end):
                box(part, (0.98, FLOOR + 0.45, z), (0.28, 0.86, 0.025), SHELL, 0.012)
                self.pole(0.82, z)
            self.pole(0.0, 3.10 * end)
            tube(part, [(-1.10, 1.02, 2.50 * end), (-1.03, 1.02, 2.56 * end), (-1.03, 1.02, 3.64 * end), (-1.10, 1.02, 3.70 * end)], 0.018, POLE, 7)
            box(part, (-1.09, 0.86, 3.10 * end), (0.05, 0.16, 1.0), SEAT, 0.02, 2)
            # Grab rails with straps.
            for x in (-0.36, 0.36):
                a, b = 0.62 * end, 5.30 * end
                tube(part, [(x, 2.16, a), (x, 2.16, b)], 0.014, POLE, 7)
                for z in np.linspace(a, b, 4):
                    tube(part, [(x, 2.16, z), (x, CANT, z)], 0.011, POLE, 6, caps=False)
                for z in np.linspace(a + 0.4 * end, b - 0.4 * end, 7):
                    box(part, (x, 2.06, z), (0.008, 0.18, 0.028), RIB, 0.003)
                    loop = [(x, 1.94 + 0.045 * math.cos(q), z + 0.045 * math.sin(q)) for q in np.linspace(0, math.tau, 9)[:-1]]
                    tube(part, loop, 0.007, SHELL, 5, closed=True)
            box(part, (0.62, 1.42, 2.28 * end), (0.11, 0.26, 0.09), SEAT_TRIM, 0.02, 2)  # ticket reader
            box(part, (0.62, 1.46, 2.28 * end + 0.047 * end), (0.07, 0.09, 0.006), Look("0c1518", 0, 0.12, RUNNING), 0.002)
            tube(part, [(0.62, FLOOR, 2.28 * end), (0.62, CANT, 2.28 * end)], 0.016, POLE, 8, caps=False)
            self.cab(end)

    def cab(self, end):
        part = self.at("Interior")
        z = 5.46 * end
        wall = Look("7b7f7e", 0.0, 0.7)
        for x, w in ((-0.80, 0.66), (0.80, 0.66)):
            box(part, (x, (FLOOR + SILL) / 2 + 0.05, z), (w, SILL - FLOOR + 0.1, 0.04), wall, 0.008)
            box(part, (x * 0.96, (HEAD_ROW + CANT) / 2 - 0.05, z), (w - 0.06, CANT - HEAD_ROW + 0.1, 0.04), wall, 0.008)
            box(part, (np.sign(x) * 1.10, 1.8, z), (0.07, 1.3, 0.04), wall, 0.008)
        # The driver's door stands in the middle, with a dark pane.
        for x in (-0.44, 0.44):
            box(part, (x, (FLOOR + CANT) / 2, z), (0.06, CANT - FLOOR, 0.045), wall, 0.008)
        box(part, (0, FLOOR + 0.45, z), (0.82, 0.90, 0.03), wall, 0.01)
        box(part, (0, CANT - 0.18, z), (0.82, 0.34, 0.03), wall, 0.01)
        box(part, (0.33, 1.32, z - 0.03 * end), (0.03, 0.12, 0.03), SATIN, 0.008)
        dash = Look("24282a", 0, 0.75)
        box(part, (0, 0.86, 6.44 * end), (1.75, 0.36, 0.56), dash, 0.08, 3)
        box(part, (0, 1.06, 6.36 * end), (0.95, 0.05, 0.42), Look("33383a", 0, 0.6), 0.02, 2, euler(x=12 * end))
        for x in (-0.30, 0.0, 0.30):
            box(part, (x, 1.105, 6.42 * end), (0.22, 0.012, 0.14), Look("0c1a1d", 0, 0.15, RUNNING), 0.004, 1, euler(x=12 * end))
        tube(part, [(-0.42, 1.07, 6.24 * end), (-0.42, 1.18, 6.22 * end)], 0.014, STEEL, 6)
        box(part, (-0.42, 1.20, 6.22 * end), (0.05, 0.05, 0.05), Look("a8231c", 0, 0.4), 0.022, 2)
        turn = -end
        seat = euler(x=8 * turn)
        box(part, (0, FLOOR + 0.52, 5.84 * end), (0.50, 0.12, 0.46), SEAT, 0.045, 2)
        box(part, (0, FLOOR + 0.88, 5.62 * end), (0.48, 0.66, 0.11), SEAT, 0.045, 2, seat)
        tube(part, [(0, FLOOR, 5.84 * end), (0, FLOOR + 0.5, 5.84 * end)], 0.05, dash, 8)
        for side in (-1, 1):  # corner posts stay solid from inside too
            q, n = nose_at(0.245, 1.75, end)
            low, high = nose_at(0.245, SILL, end)[0], nose_at(0.245, HEAD_ROW, end)[0]
            tube(part, [(low - n * 0.03) * [side, 1, 1], (q - n * 0.03) * [side, 1, 1], (high - n * 0.03) * [side, 1, 1]], 0.045, dash, 6)
        # The end wall below the windscreen and the ceiling over it.
        ts = np.linspace(0, 1, 9)
        for y0, y1, look in ((0.36, SILL, dash), (HEAD_ROW, CANT, CEILING)):
            for side in (-1, 1):
                p = np.zeros((len(ts), 2, 3))
                m = np.zeros((len(ts), 2, 3))
                for i, t in enumerate(ts):
                    for j, y in enumerate((y0, y1)):
                        q, n = nose_at(t, y, end)
                        p[i, j], m[i, j] = (q - n * 0.04) * [side, 1, 1], -n * [side, 1, 1]
                part.grid(p, m, look)

    def lettering(self):
        body = self.at("Body")
        for side in (-1, 1):
            for z in (-1.38, 1.38):
                flat = text_outline("SKELMAR TRAMWAYS", 0.105).reshape(-1, 2) * [1.12, 1]
                p = np.stack([np.full(len(flat), side * 1.2045), flat[:, 1] + 0.75, -side * flat[:, 0] + z], 1)
                body.add(p.reshape(-1, 3, 3), np.broadcast_to([side, 0, 0], (len(p) // 3, 3, 3)), CREAM)
        for z in (-3.10, 3.10):  # lines on the left where the doors are on the right
            for k in range(3):
                box(body, (-1.2, 0.62 + k * 0.055, z + k * 0.16), (0.010, 0.018, 1.3 - k * 0.30), CREAM, 0.003)

    def build(self):
        self.sides()
        self.ends()
        self.lamps()
        self.bellows()
        self.underneath()
        self.roof()
        self.pantograph()
        self.doors()
        if not self.far:
            self.lining()
            self.furnish()
            self.lettering()
        return self.parts


DARK_VENT = Look("1c1e1f", 0.0, 0.8)
PAN_Z = -2.25


def hull_boxes():
    """Solid boxes to walk about in: floor, roof, the two cabs, the left wall, and the right wall between the doorways."""
    yield "HullFloor", (-1.17, 1.17), (0.16, FLOOR), (-CAB, CAB)
    yield "HullRoof", (-1.17, 1.17), (CANT, 3.29), (-CAB, CAB)
    yield "HullLeft", (-1.20, -1.12), (FLOOR, CANT), (-5.44, 5.44)
    yield "HullRightFore", (1.12, 1.20), (FLOOR, CANT), (-5.44, DOORS[0][0])
    yield "HullRightMiddle", (1.12, 1.20), (FLOOR, CANT), (DOORS[0][1], DOORS[1][0])
    yield "HullRightAft", (1.12, 1.20), (FLOOR, CANT), (DOORS[1][1], 5.44)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts = Tram().build()
    far = Part()
    for part in Tram(far=True).build().values():
        far.merge(part)
    parts["Far"] = far
    origins = {"Pantograph": (0, 3.06, PAN_Z)}
    for (z0, z1), side in zip(DOORS, ("Front", "Rear")):
        origins["Door%sFore" % side], origins["Door%sAft" % side] = (1.18, FLOOR, z0), (1.18, FLOOR, z1)
    report = []
    for name, part in parts.items():
        part.to_object(name, origins.get(name, (0, 0, 0)))
        report.append("%s %d" % (name, part.count()))

    def hull(name, points):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(p[0], -p[2], p[1]) for p in points], [], [])
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(mesh)
        made = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({g for g in made["geom_interior"] + made["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
        bm.to_mesh(mesh)
        bm.free()
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, mesh))
    for name, xs, ys, zs in hull_boxes():
        hull(name, [(x, y, z) for x in xs for y in ys for z in zs])
    for name, end in (("HullCabFront", -1), ("HullCabRear", 1)):
        pts = [nose_point(t, y, end) * [side, 1, 1] for t in np.linspace(0, 1, 6) for y in (0.20, 0.94, HEAD_ROW, CANT, 2.94) for side in (-1, 1)]
        hull(name, pts + [(x, y, 5.44 * end) for x in (-1.2, 1.2) for y in (0.20, CANT)])
    path = os.path.join(ROOT, "assets/vehicles/tram.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
    pts = np.concatenate([parts[n].points() for n in ("Body", "DoorFrontFore")])
    print("BUILT tram %d triangles, size %s | %s" % (sum(p.count() for n, p in parts.items() if n != "Far"), np.round(np.ptp(pts, axis=0), 2), ", ".join(report)))


if __name__ == "__main__":
    main()
