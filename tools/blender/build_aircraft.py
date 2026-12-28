"""Builds Tidebreak's aircraft from code, with the same parts, finishes and lamp channels as the cars.

blender -b --python-exit-code 1 -P tools/blender/build_aircraft.py -- [id ...]

Aircraft space is car space: x right, y up from the ground it stands on, forward -Z, metres.
Output: assets/vehicles/<id>.glb with nodes Body, Glass, Interior, Steering, RotorMain and RotorTail or PropL and PropR (origins on their axes), perhaps Gear,
LightsFront, LightsRear, perhaps Ramp, a one-mesh Far version without rotors, and Hull* collision points.
A fuselage is lofted through sections along z. Windows are whole cells of that loft, so their edges are lines of the grid.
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
PAINT_LOOK = Look("ffffff", 0.0, 0.45, slot=PAINT)
# Lamp channels beyond the lamps mark what a livery gives its second colour (see Livery and vehicle.gdshader). The rings have it always,
# the rest only in some schemes and is plain paint otherwise.
RING, FLANK, NOSE, TAILS, TIPS = range(11, 16)
BAND = Look("d9d6c8", 0.0, 0.45, RING)
FLANK_LOOK, NOSE_LOOK, TAIL_LOOK, TIP_LOOK = (Look("ffffff", 0.0, 0.45, zone, PAINT) for zone in (FLANK, NOSE, TAILS, TIPS))
RUBBER = Look("1b1c1e", 0.0, 0.78)
STEEL = Look("9da2a5", 1.0, 0.32)
DARK = Look("24272a", 0.0, 0.55)
GLOSS = Look("0a0b0c", 0.1, 0.12)
LINER = Look("4b4f4c", 0.0, 0.8)
FLOOR = Look("33363a", 0.0, 0.9)
SEAT = Look("3a4034", 0.0, 0.85)
WEB = Look("8c4a22", 0.0, 0.85)
BLADE = Look("2b2e31", 0.0, 0.6)
TIP = Look("d8b13a", 0.0, 0.5)
LETTER = Look("d3d3c8", 0.0, 0.55)
GLASS_LOOK = Look("0d1512", 0.0, 0.04, slot=GLASS)
SCREEN = Look("143038", 0.0, 0.2, RUNNING)
RED_LAMP = Look("ff2a1c", 0.0, 0.25, RUNNING)
GREEN_LAMP = Look("1cff6a", 0.0, 0.25, RUNNING)
WHITE_LAMP = Look("fff4dc", 0.0, 0.25, HEAD)
STERN_LAMP = Look("fff4dc", 0.0, 0.25, TAIL)


class Loft:
    """A closed skin through sections (z, half width, bottom, top, squareness). Angles run from -90 below over 0 at the side to 90 on top."""

    def __init__(self, sections, inset=0.0):
        k = np.array(sections, float)
        self.wide, self.low, self.high, self.power = (pchip(k[:, 0], k[:, i]) for i in (1, 2, 3, 4))
        self.z0, self.z1, self.inset = k[0, 0], k[-1, 0], inset

    def at(self, z, degrees):
        z, a = np.broadcast_arrays(np.asarray(z, float), np.radians(np.asarray(degrees, float)))
        w = np.maximum(self.wide(z) - self.inset, 0.005)
        lo, hi = self.low(z) + self.inset, self.high(z) - self.inset
        half = np.maximum((hi - lo) / 2, 0.005)
        e = 2.0 / self.power(z)
        c, s = np.cos(a), np.sin(a)
        return np.stack([w * np.abs(c) ** e, (lo + hi) / 2 + half * np.sign(s) * np.abs(s) ** e, z], -1)

    def grid(self, zs, angles):
        return self.at(np.asarray(zs)[:, None], np.asarray(angles)[None, :])

    def normals(self, zs, angles, e=0.004):
        z, a = np.asarray(zs)[:, None], np.asarray(angles)[None, :]
        inner = np.clip(a, -89.0, 89.0)
        n = np.cross(self.at(z, inner + 0.6) - self.at(z, inner - 0.6), self.at(z + e, inner) - self.at(z - e, inner))
        flip = np.sum(n * np.stack(np.broadcast_arrays(np.cos(np.radians(inner)), np.sin(np.radians(inner)), 0 * z), -1), -1) < 0
        n[flip] *= -1
        n[:, np.abs(np.asarray(angles)) > 89.5, 0] = 0.0
        return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


def lines(low, high, step, marks):
    """Grid lines from low to high that include every mark."""
    marks = sorted({low, high, *[m for m in marks if low < m < high]})
    out = [low]
    for a, b in zip(marks, marks[1:]):
        n = max(1, int(math.ceil((b - a) / step)))
        out += [a + (b - a) * i / n for i in range(1, n + 1)]
    return np.array(out)


def flat(part, p, normal, look):
    part.grid(np.asarray(p, float), np.broadcast_to(np.asarray(normal, float), np.shape(p)), look)


class Craft:
    def __init__(self, spec, far=False):
        self.s, self.far = spec, far
        self.parts = {}

    def part(self, node):
        return self.parts.setdefault(node, Part())

    def fuselage(self, sections, windows=(), stripes=(), step=0.16, turn=9.0, frames=True):
        """windows and stripes: (z0, z1, low angle, high angle[, look]). Both sides are alike."""
        loft = Loft(sections)
        cuts = [*windows, *stripes]
        zs = lines(loft.z0, loft.z1, step * (3 if self.far else 1), [z for c in cuts for z in c[:2]])
        angles = lines(-90.0, 90.0, turn * (2.5 if self.far else 1), [a for c in cuts for a in c[2:4]])
        p, n = loft.grid(zs, angles), loft.normals(zs, angles)
        inner = Loft(sections, 0.035)
        q = inner.grid(zs, angles)
        skin, glass, lining = Part(), Part(), Part()
        hit = lambda c, i, j: c[0] - 1e-6 <= zs[i] and zs[i + 1] <= c[1] + 1e-6 and c[2] - 1e-6 <= angles[j] and angles[j + 1] <= c[3] + 1e-6
        for i in range(len(zs) - 1):
            for j in range(len(angles) - 1):
                cell = np.ix_([i, i + 1], [j, j + 1])
                a, m = p[cell], n[cell]
                look = PAINT_LOOK
                for c in stripes:
                    if hit(c, i, j):
                        look = c[4]
                if any(hit(c, i, j) for c in windows):
                    self._cell(glass, a, m, GLASS_LOOK)
                    if not self.far:
                        self._cell(glass, a - m * 0.012, -m, GLASS_LOOK)
                    continue
                self._cell(skin, a, m, look)
                if not self.far and zs[i] < self.s["cabin"]:
                    self._cell(lining, q[cell], -m, LINER)
        self.part("Body").both(skin)
        self.part("Glass").both(glass)
        self.part("Interior").both(lining)
        if frames and not self.far:  # rubber round every pane
            for z0, z1, a0, a1 in windows:
                along, over = np.linspace(z0, z1, 14), np.linspace(a0, a1, 14)
                ring = [*[(z, a0) for z in along], *[(z1, a) for a in over[1:]], *[(z, a1) for z in along[::-1][1:]], *[(z0, a) for a in over[::-1][1:-1]]]
                pts = np.array([loft.at(z, a) for z, a in ring])
                if a1 > 89.0:  # open on top, where the other half goes on
                    keep = [k for k, (z, a) in enumerate(ring) if not (a >= 89.9 and z0 < z < z1)]
                    k = next(k for k, i in enumerate(keep) if i != k) if keep != list(range(len(keep))) else 0
                    pts = pts[keep[k:] + keep[:k]]
                    tube_half = Part()
                    tube(tube_half, pts, 0.017, RUBBER, 5)
                    self.part("Body").both(tube_half)
                else:
                    tube_half = Part()
                    tube(tube_half, pts, 0.014, RUBBER, 5, closed=True)
                    self.part("Body").both(tube_half)
        return loft

    @staticmethod
    def _cell(part, p, n, look):
        tris = np.array([[p[0, 0], p[1, 0], p[1, 1]], [p[0, 0], p[1, 1], p[0, 1]]])
        nor = np.array([[n[0, 0], n[1, 0], n[1, 1]], [n[0, 0], n[1, 1], n[0, 1]]])
        face = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        good = np.linalg.norm(face, axis=1) > 1e-9
        for k in range(2):
            if good[k]:
                if face[k] @ nor[k].sum(0) < 0:
                    tris[k], nor[k] = tris[k][::-1].copy(), nor[k][::-1].copy()
                part.add(tris[k][None], nor[k][None], look)

    def fin(self, root, tip, z_root, z_tip, x_root, x_tip, thick, look=PAINT_LOOK):
        """A tapered blade between two heights: z_* are (front, rear), x_* the middle at either end."""
        part = Part()
        ring = lambda y, zs, x: np.array([[x - thick / 2, y, zs[0] + 0.12 * (zs[1] - zs[0])], [x, y, zs[0]], [x + thick / 2, y, zs[0] + 0.12 * (zs[1] - zs[0])], [x + thick / 2, y, zs[0] + 0.6 * (zs[1] - zs[0])],
                                             [x, y, zs[1]], [x - thick / 2, y, zs[0] + 0.6 * (zs[1] - zs[0])]])
        self._plate(part, ring(root, z_root, x_root), ring(tip, z_tip, x_tip), look)
        self.part("Body").merge(part)

    def wing(self, inner, outer, y, z_inner, z_outer, thick, look=PAINT_LOOK, rise=0.0):
        """The same lying flat, on both sides, from one distance out to another."""
        part = Part()
        ring = lambda x, zs, up: np.array([[x, y + up - thick / 2, zs[0] + 0.12 * (zs[1] - zs[0])], [x, y + up, zs[0]], [x, y + up + thick / 2, zs[0] + 0.12 * (zs[1] - zs[0])],
                                           [x, y + up + thick / 2, zs[0] + 0.6 * (zs[1] - zs[0])], [x, y + up, zs[1]], [x, y + up - thick / 2, zs[0] + 0.6 * (zs[1] - zs[0])]])
        self._plate(part, ring(inner, z_inner, 0.0), ring(outer, z_outer, rise), look)
        self.part("Body").both(part)

    @staticmethod
    def _plate(part, a, b, look):
        middle = (a.mean(0) + b.mean(0)) / 2
        n = len(a)
        for i in range(n):
            j = (i + 1) % n
            quad = np.array([a[i], a[j], b[j], b[i]])
            face = np.cross(quad[1] - quad[0], quad[2] - quad[0])
            face /= max(np.linalg.norm(face), 1e-9)
            if face @ (quad.mean(0) - middle) < 0:
                quad, face = quad[::-1], -face
            for t in ((0, 1, 2), (0, 2, 3)):
                part.add(quad[list(t)][None], np.broadcast_to(face, (1, 3, 3)), look)
        for ring, other in ((a, b), (b, a)):
            fan(part, ring, ring.mean(0), ring.mean(0) - other.mean(0), look)

    def rotor(self, node, centre, blades, radius, chord, axis="y", root=0.32, droop=0.0, twist=9.0):
        """Blades round a hub. The node turns about its origin, so everything is drawn about `centre`."""
        part = self.part(node)
        c = np.asarray(centre, float)
        lie = {"x": euler(z=90), "y": np.eye(3), "z": euler(x=90)}[axis]
        big = axis == "y"
        revolve(part, [(0.0, 0.16 if big else 0.07), (0.10 if big else 0.05, 0.13 if big else 0.06), (0.17 if big else 0.07, 0.02), (0.17 if big else 0.07, -0.05), (0.07 if big else 0.03, -0.10)], DARK, axis, c, 18)
        for k in range(blades):
            m = lie @ euler(y=360.0 * k / blades)
            span = np.linspace(root, radius, 7 if big else 4)
            rows = []
            for r in span:
                part_of = (r - root) / (radius - root)
                w = chord * (0.72 if part_of < 0.02 else 1.0 if part_of < 0.93 else 0.7)
                pitch = math.radians(twist * (1.0 - part_of) + 3.0)
                y = -droop * part_of ** 2
                t = chord * 0.10
                prof = [(-0.30, 0.0), (-0.18, 0.5), (0.10, 0.45), (0.70, 0.0), (0.10, -0.35), (-0.18, -0.4)]
                rows.append([[r, y + (h * t) * math.cos(pitch) - x * w * math.sin(pitch), x * w * math.cos(pitch) + h * t * math.sin(pitch)] for x, h in prof])
            rows = np.array(rows)
            for i in range(len(span) - 1):
                mid = rows[i:i + 2].reshape(-1, 3).mean(0)
                for j in range(6):
                    quad = np.array([rows[i, j], rows[i, (j + 1) % 6], rows[i + 1, (j + 1) % 6], rows[i + 1, j]])
                    face = np.cross(quad[1] - quad[0], quad[2] - quad[0])
                    face /= max(np.linalg.norm(face), 1e-9)
                    if face @ (quad.mean(0) - mid) < 0:
                        quad, face = quad[::-1], -face
                    quad, normal = quad @ m.T + c, m @ face
                    look = TIP if i == len(span) - 2 else BLADE
                    for t in ((0, 1, 2), (0, 2, 3)):
                        part.add(quad[list(t)][None], np.broadcast_to(normal, (1, 3, 3)), look)
            tube(part, [c + m @ np.array([0.05, 0, 0]), c + m @ np.array([root + 0.10, 0, 0])], 0.05 if big else 0.022, STEEL, 7)
            if big:  # pitch links down to the swash plate
                tube(part, [c + m @ np.array([0.27, -0.02, 0.09]), c + m @ np.array([0.17, -0.22, 0.09])], 0.012, STEEL, 5)
        if big:
            revolve(part, [(0.09, -0.20), (0.20, -0.21), (0.20, -0.25), (0.09, -0.26)], STEEL, "y", c, 20)

    def seat(self, x, y, z, look=SEAT):
        """y is the hip joint of whoever sits there."""
        part = self.part("Interior")
        box(part, (x, y - 0.13, z - 0.10), (0.48, 0.12, 0.50), look, 0.04, 3)
        box(part, (x, y + 0.26, z + 0.19), (0.47, 0.70, 0.12), look, 0.05, 3, euler(x=10))
        box(part, (x, y + 0.66, z + 0.27), (0.26, 0.17, 0.09), look, 0.035, 3, euler(x=10))
        for side in (-0.11, 0.11):
            box(part, (x + side, y + 0.28, z + 0.118), (0.045, 0.56, 0.012), WEB, 0.004, 1, euler(x=10))
        box(part, (x, (y - 0.19 + self.s["floor"]) / 2, z), (0.36, y - 0.19 - self.s["floor"], 0.36), DARK, 0.02)

    def yoke(self, x, y, z, node="Steering"):
        part = self.part(node)
        tilt = euler(x=self.s["column"])
        c = np.array([x, y, z])
        on = lambda a, b: c + tilt @ np.array([a, b, 0.0])
        tube(part, [on(-0.175, 0.09), on(-0.18, 0.0), on(-0.11, -0.07), on(0.11, -0.07), on(0.18, 0.0), on(0.175, 0.09)], 0.016, RUBBER, 8)
        box(part, on(0, -0.07), (0.12, 0.07, 0.05), DARK, 0.015, 2, tilt)
        tube(part, [on(0, -0.07), c + np.array([0, -0.22, -0.20])], 0.02, DARK, 7)

    def lamp(self, node, centre, size, look):
        box(self.part(node), centre, size, look, min(size) * 0.3, 2)

    def words(self, text, size, at):
        tris = text_outline(text, size)
        for facing, side in (("left", -1), ("right", 1)):
            decal(self.part("Body"), tris, facing, np.array(at) * [side, 1, 1], LETTER)


# ================================================================= Tarnmoor Dipper: a light patrol helicopter

def draw_dipper(b):
    s = b.s
    sections = [(-2.62, 0.03, 0.96, 1.02, 2.0), (-2.45, 0.34, 0.76, 1.22, 2.1), (-2.05, 0.62, 0.62, 1.60, 2.2), (-1.45, 0.79, 0.54, 2.02, 2.4), (-0.6, 0.86, 0.50, 2.24, 2.7),
                (0.55, 0.84, 0.50, 2.28, 2.7), (1.25, 0.62, 0.74, 2.20, 2.4), (1.85, 0.36, 1.14, 2.04, 2.1), (2.6, 0.21, 1.44, 1.90, 2.0), (5.55, 0.11, 1.62, 1.86, 2.0)]
    windows = [(-2.18, -1.18, 8.0, 90.0), (-1.05, -0.10, 4.0, 58.0), (0.05, 0.86, 6.0, 54.0), (-2.30, -1.80, -58.0, -14.0)]
    loft = b.fuselage(sections, windows, [(-2.62, -1.80, -90, 90, NOSE_LOOK), (-1.80, 1.7, -24, -8, FLANK_LOOK), (1.95, 5.55, -90, 90, TAIL_LOOK),
                                          (1.7, 1.95, -90, 90, BAND), (4.9, 5.2, -90, 90, BAND)])
    body, inner = b.part("Body"), b.part("Interior")
    # The engine sits behind the mast under a cowling of its own, with an intake at the front and a pipe at the back.
    cowl = [(-0.55, 0.10, 2.20, 2.30, 2.4), (-0.35, 0.30, 2.14, 2.50, 2.6), (0.2, 0.40, 2.10, 2.66, 2.8), (1.1, 0.38, 2.04, 2.62, 2.8), (1.7, 0.26, 1.96, 2.40, 2.4), (2.05, 0.14, 1.96, 2.22, 2.0)]
    b.fuselage(cowl, frames=False)
    seg = 6 if b.far else 14
    tube(body, [(0, 2.5, 0.12), (0, 2.96, 0.12)], [0.11, 0.07], DARK, seg)
    for side in (-1, 1):
        tube(body, [(side * 0.24, 2.36, 1.25), (side * 0.33, 2.44, 1.75), (side * 0.38, 2.46, 2.02)], [0.09, 0.10, 0.105], STEEL, seg, caps=False)
        tube(body, [(side * 0.36, 2.455, 1.95), (side * 0.36, 2.455, 1.80)], 0.085, GLOSS, seg)
        box(body, (side * 0.31, 2.40, -0.20), (0.06, 0.17, 0.30), GLOSS, 0.02)
    # Skids on two bent bows.
    for side in (-1, 1):
        x = side * 1.02
        tube(body, [(x, 0.22, -1.95), (x, 0.09, -1.72), (x, 0.045, -1.45), (x, 0.045, 1.35)], 0.045, DARK, 5 if b.far else 9)
        for z in (-0.95, 0.75):
            tube(body, [(x, 0.07, z), (side * 0.86, 0.34, z), (side * 0.42, 0.58, z)], 0.04, DARK, 5 if b.far else 8)
        box(body, (side * 1.0, 0.40, -0.45), (0.16, 0.03, 0.62), DARK, 0.01)
        for z in (-0.72, -0.18):
            tube(body, [(side * 1.0, 0.40, z), (side * 0.80, 0.56, z)], 0.014, DARK, 5)
    # Tail: a swept fin with the rotor on its left, a small keel below and a tailplane with end plates.
    b.fin(1.72, 2.85, (4.95, 5.70), (5.62, 6.05), 0.0, 0.0, 0.10, TAIL_LOOK)
    b.fin(1.70, 1.02, (5.15, 5.70), (5.55, 5.88), 0.0, 0.0, 0.08, TAIL_LOOK)
    b.wing(0.08, 0.98, 1.80, (4.10, 4.62), (4.20, 4.60), 0.06, TAIL_LOOK)
    for side in (-1, 1):
        b.fin(1.55, 2.14, (4.12, 4.66), (4.24, 4.68), side * 0.99, side * 0.99, 0.035, BAND)
    tube(body, [(0, 2.42, 5.62), (-0.26, 2.42, 5.62)], 0.05, DARK, seg)
    # Lamps, and a searchlight under the nose that the game can turn on.
    b.lamp("LightsFront", (-0.99, 1.86, 4.18), (0.05, 0.07, 0.10), RED_LAMP)
    b.lamp("LightsFront", (0.99, 1.86, 4.18), (0.05, 0.07, 0.10), GREEN_LAMP)
    b.lamp("LightsRear", (0, 2.87, 5.95), (0.06, 0.07, 0.12), STERN_LAMP)
    c = np.array([0.0, 0.50, -1.72])
    revolve(body, [(0.0, 0.15), (0.09, 0.13), (0.13, 0.03), (0.135, -0.08)], DARK, "z", c, 10 if b.far else 20)
    revolve(b.part("LightsFront"), [(0.12, -0.065), (0.07, -0.085), (0.0, -0.09)], WHITE_LAMP, "z", c, 10 if b.far else 20)
    b.words("G 14", 0.17, (0.262, 1.66, 2.62))
    if b.far:
        return
    floor = s["floor"]
    box(inner, (0, floor - 0.03, -0.55), (1.44, 0.05, 2.9), FLOOR, 0.01)
    x, y, z = s["seat"]
    b.seat(x, y, z)
    b.seat(-x, y, z)
    box(inner, (0, 1.0, 0.72), (1.40, 0.14, 0.50), SEAT, 0.05, 3)
    box(inner, (0, 1.38, 0.98), (1.36, 0.70, 0.12), SEAT, 0.05, 3, euler(x=9))
    # Instrument panel on a stem, with four screens and a coaming.
    box(inner, (0, 1.24, -1.72), (1.02, 0.30, 0.16), DARK, 0.05, 3, euler(x=-14))
    box(inner, (0, 1.40, -1.74), (1.10, 0.035, 0.30), RUBBER, 0.015, 2)
    box(inner, (0, 0.90, -1.75), (0.24, 0.52, 0.24), DARK, 0.03)
    for k in (-0.38, -0.13, 0.13, 0.38):
        box(inner, (k, 1.245, -1.632), (0.20, 0.17, 0.012), SCREEN, 0.004, 1, euler(x=-14))
    box(inner, (0, 0.88, -0.85), (0.22, 0.26, 0.80), DARK, 0.03, 2)
    for side in (-1, 1):  # the levers beside the seats
        tube(inner, [(x * side + 0.29 * 1, 0.86, -0.55), (x * side + 0.29, 1.03, -0.88)], [0.014, 0.02], RUBBER, 7)
    b.yoke(*s["steering"])
    b.yoke(-s["steering"][0], *s["steering"][1:], node="Interior")
    for side in (-1, 1):  # door lines and handles
        for z in (-1.12, -0.02, 0.95):
            line = loft.at(z, np.linspace(-38, 62, 14)) * [side, 1, 1]
            tube(body, line, 0.006, RUBBER, 4)
        h = loft.at(-0.22, -8.0) * [side, 1, 1]
        box(body, h + [side * 0.012, 0, 0], (0.03, 0.035, 0.15), DARK, 0.01)
    tube(body, [(0.0, 0.62, 1.0), (0.0, 0.42, 1.15)], 0.010, DARK, 5)  # aerials
    tube(body, [(0.0, 1.88, 3.0), (0.0, 2.20, 3.25)], 0.010, DARK, 5)


DIPPER = dict(id="dipper", floor=0.74, cabin=1.3, seat=(-0.40, 1.03, -0.80), steering=(-0.40, 1.42, -1.27), column=-24.0, draw=draw_dipper,
              main=((0.0, 3.02, 0.12), 4, 4.9, 0.27, 0.10), tail=((-0.27, 2.42, 5.62), 2, 0.72, 0.13),
              hulls={"HullCabin": [(x, y, z) for x in (-0.84, 0.84) for y, z in ((0.52, -1.5), (0.52, 1.0), (2.25, 0.9), (2.2, -0.9))] + [(x, y, -2.5) for x in (-0.3, 0.3) for y in (0.8, 1.2)],
                     "HullCowl": [(x, y, z) for x in (-0.36, 0.36) for y in (2.1, 2.62) for z in (-0.3, 1.8)],
                     "HullTail": [(x, y, z) for x in (-0.16, 0.16) for y, z in ((1.25, 1.5), (2.05, 1.5), (1.60, 5.5), (1.88, 5.5))],
                     "HullFin": [(x, y, z) for x in (-0.05, 0.05) for y, z in ((1.05, 5.4), (1.05, 5.85), (2.85, 5.6), (2.85, 6.05))]})


# ================================================================= Tarnmoor Bustard: a heavy transport with a ramp

def draw_bustard(b):
    s = b.s
    sections = [(-6.35, 0.05, 1.42, 1.52, 2.0), (-6.1, 0.55, 1.08, 1.92, 2.2), (-5.5, 0.98, 0.82, 2.55, 2.5), (-4.6, 1.26, 0.66, 3.18, 3.0), (-3.4, 1.36, 0.60, 3.42, 3.8),
                (2.7, 1.36, 0.60, 3.42, 3.8), (4.2, 1.18, 1.35, 3.40, 3.4), (5.6, 0.74, 2.30, 3.36, 2.8), (6.8, 0.42, 2.78, 3.32, 2.3), (10.2, 0.26, 2.98, 3.30, 2.0)]
    windows = [(-5.75, -4.72, 14.0, 90.0), (-4.55, -3.72, 12.0, 40.0), (-5.95, -5.35, -52.0, -12.0)] + [(z, z + 0.5, 12.0, 30.0) for z in (-2.3, -0.9, 0.5, 1.9)]
    loft = b.fuselage(sections, windows, [(-6.35, -5.35, -90, 90, NOSE_LOOK), (-5.35, 6.3, 0, 7, FLANK_LOOK), (6.6, 10.2, -90, 90, TAIL_LOOK),
                                          (6.3, 6.6, -90, 90, BAND), (9.3, 9.6, -90, 90, BAND)], step=0.26)
    body, inner = b.part("Body"), b.part("Interior")
    seg = 6 if b.far else 16
    hump = [(-2.9, 0.20, 3.30, 3.42, 2.4), (-2.3, 0.72, 3.26, 3.80, 2.8), (-0.8, 0.88, 3.20, 4.12, 3.0), (1.4, 0.82, 3.20, 4.08, 3.0), (3.2, 0.52, 3.16, 3.72, 2.6), (4.3, 0.14, 3.24, 3.42, 2.2)]
    b.fuselage(hump, frames=False, step=0.26)
    tube(body, [(0, 3.95, -0.1), (0, 4.62, -0.1)], [0.24, 0.13], DARK, seg)
    for side in (-1, 1):  # two engines, each with a filter box in front and a pipe turned outward
        tube(body, [(side * 0.86, 3.70, -2.0), (side * 0.90, 3.72, -1.2), (side * 0.90, 3.72, 0.7), (side * 0.98, 3.74, 1.25)], [0.27, 0.33, 0.33, 0.25], PAINT_LOOK, seg)
        tube(body, [(side * 0.86, 3.70, -2.02), (side * 0.86, 3.70, -2.32)], [0.30, 0.24], DARK, seg)
        tube(body, [(side * 0.98, 3.74, 1.2), (side * 1.14, 3.78, 1.62)], [0.22, 0.24], STEEL, seg, caps=False)
        tube(body, [(side * 1.10, 3.77, 1.52), (side * 1.02, 3.75, 1.30)], 0.20, GLOSS, seg)
        # Sponsons carry fuel and the main wheels.
        box(body, (side * 1.62, 1.00, 1.15), (0.72, 0.78, 3.3), PAINT_LOOK, 0.24, 1 if b.far else 4)
        for z, x, r in ((-3.75, 0.52, 0.34), (1.35, 1.72, 0.44)):
            revolve(body, [(0.0, -0.13), (r * 0.62, -0.13), (r * 0.94, -0.12), (r, -0.06), (r, 0.06), (r * 0.94, 0.12), (r * 0.62, 0.13), (0.0, 0.13)], RUBBER, "x", (side * x, r, z), 12 if b.far else 24)
            revolve(body, [(0.0, 0.145), (r * 0.5, 0.14), (r * 0.55, 0.12)], STEEL, "x", (side * x, r, z), 12)
            tube(body, [(side * (x - 0.17 if x > 1 else 0.30), r, z), (side * (x - 0.17 if x > 1 else 0.30), 0.95, z - 0.05)], 0.055, STEEL, 7)
        b.lamp("LightsFront", (side * 2.0, 1.12, -0.2), (0.05, 0.10, 0.16), RED_LAMP if side < 0 else GREEN_LAMP)
        c = np.array([side * 0.55, 0.92, -5.62])
        revolve(body, [(0.0, 0.16), (0.11, 0.13), (0.14, 0.02), (0.145, -0.07)], DARK, "z", c, 10 if b.far else 18)
        revolve(b.part("LightsFront"), [(0.13, -0.055), (0.08, -0.08), (0.0, -0.085)], WHITE_LAMP, "z", c, 10 if b.far else 18)
    b.fin(3.10, 5.15, (9.05, 10.5), (10.35, 11.15), 0.0, 0.0, 0.20, TAIL_LOOK)
    b.wing(0.10, 1.95, 4.55, (9.95, 10.72), (10.25, 10.80), 0.12, TAIL_LOOK, 0.10)
    tube(body, [(0, 4.72, 10.62), (0.42, 4.72, 10.62)], 0.09, DARK, seg)
    b.lamp("LightsRear", (0, 5.20, 10.98), (0.09, 0.09, 0.18), STERN_LAMP)
    b.words("TRANSPORT 03", 0.30, (1.374, 1.62, -1.5))
    # The ramp closes the rise of the tail. It hangs on its front edge and has a node of its own.
    ramp = b.part("Body" if b.far else "Ramp")
    foot, top = np.array([0, 0.66, 2.75]), np.array([0, 2.18, 5.35])
    along = top - foot
    normal = np.cross(along, [1, 0, 0])
    normal = normal / np.linalg.norm(normal)
    normal = -normal if normal[1] > 0 else normal
    for z_off, n in ((0.0, normal), (0.07, -normal)):
        quad = np.array([[foot + [-1.05, 0, 0], foot + [1.05, 0, 0]], [top + [-0.62, 0, 0], top + [0.62, 0, 0]]]) - n * 0 - normal * z_off + normal * 0.05
        flat(ramp, quad, n, PAINT_LOOK if z_off == 0.0 else FLOOR)
    if b.far:
        return
    floor = s["floor"]
    box(inner, (0, floor - 0.04, -0.9), (2.42, 0.07, 7.4), FLOOR, 0.01)
    box(inner, (0, 2.0, -3.32), (0.06, 2.5, 0.05), DARK, 0.01)
    for side in (-1, 1):
        box(inner, (side * 0.80, 2.02, -3.32), (0.80, 2.10, 0.05), LINER, 0.01)
        # A bench of webbing along each wall.
        box(inner, (side * 1.02, 1.22, -0.3), (0.42, 0.05, 5.2), WEB, 0.015, 2)
        box(inner, (side * 1.24, 1.66, -0.3), (0.04, 0.72, 5.2), WEB, 0.01)
        for z in np.linspace(-2.8, 2.2, 6):
            tube(inner, [(side * 0.83, floor, z), (side * 0.83, 1.22, z)], 0.018, STEEL, 6)
        for z in (-3.0, -1.55, -0.15, 1.25, 2.65):
            tube(inner, loft.at(z, np.linspace(-52, 85, 12)) * [side, 1, 1] - np.array([side * 0.07, 0.04, 0]), 0.035, LINER, 5)
        line = [loft.at(z, -40) * [side, 1, 1] for z in (-3.05, -2.0)]
        tube(body, [line[0], loft.at(-3.05, 48) * [side, 1, 1], loft.at(-2.42, 48) * [side, 1, 1]], 0.008, RUBBER, 4)
    x, y, z = s["seat"]
    b.seat(x, y, z)
    b.seat(-x, y, z)
    box(inner, (0, 1.66, -5.22), (1.50, 0.40, 0.18), DARK, 0.05, 3, euler(x=-16))
    box(inner, (0, 1.88, -5.24), (1.60, 0.04, 0.36), RUBBER, 0.015, 2)
    box(inner, (0, 1.22, -4.75), (0.34, 0.42, 1.10), DARK, 0.03, 2)
    for k in (-0.58, -0.30, 0.0, 0.30, 0.58):
        box(inner, (k, 1.665, -5.122), (0.23, 0.22, 0.012), SCREEN, 0.004, 1, euler(x=-16))
    b.yoke(*s["steering"])
    b.yoke(-s["steering"][0], *s["steering"][1:], node="Interior")
    tube(body, [(0.0, 3.40, -3.1), (0.0, 3.78, -3.35)], 0.016, DARK, 5)


BUSTARD = dict(id="bustard", floor=0.96, cabin=4.2, seat=(-0.56, 1.42, -4.05), steering=(-0.56, 1.81, -4.52), column=-24.0, draw=draw_bustard, ramp=(0.0, 0.66, 2.75),
               main=((0.0, 4.72, -0.1), 5, 8.3, 0.46, 0.22), tail=((0.44, 4.72, 10.62), 4, 1.45, 0.22),
               hulls={"HullCabin": [(x, y, z) for x in (-1.32, 1.32) for y in (0.64, 3.38) for z in (-4.4, 2.7)],
                      "HullNose": [(x, y, z) for x, z in ((-1.2, -4.4), (1.2, -4.4), (-0.5, -6.1), (0.5, -6.1)) for y in ((0.7, 3.1) if z > -5 else (1.1, 1.9))],
                      "HullRear": [(x, y, z) for x in (-1.1, 1.1) for y, z in ((0.7, 2.7), (3.35, 2.7), (2.4, 5.6), (3.3, 5.6))],
                      "HullHump": [(x, y, z) for x in (-1.15, 1.15) for y in (3.3, 4.05) for z in (-2.2, 1.6)],
                      "HullTail": [(x, y, z) for x in (-0.36, 0.36) for y, z in ((2.35, 5.6), (3.35, 5.6), (2.98, 10.2), (3.3, 10.2))],
                      "HullFin": [(x, y, z) for x in (-0.1, 0.1) for y, z in ((3.1, 9.2), (3.1, 10.4), (5.1, 10.4), (5.1, 11.1))],
                      "HullSponsons": [(x, y, z) for x in (-1.95, 1.95) for y in (0.66, 1.36) for z in (-0.4, 2.7)]})

# ================================================================= Tarnmoor Goosander: a cargo plane for short fields

PROPS = [("PropL", -4.6), ("PropR", 4.6)]


def draw_goosander(b):
    s = b.s
    sections = [(-10.4, 0.06, 2.00, 2.12, 2.0), (-10.0, 0.62, 1.60, 2.62, 2.2), (-9.0, 1.18, 1.22, 3.35, 2.4), (-7.6, 1.55, 0.98, 4.02, 2.7), (-5.8, 1.70, 0.90, 4.28, 3.0),
                (3.6, 1.70, 0.90, 4.28, 3.0), (5.6, 1.52, 1.55, 4.30, 2.8), (8.0, 0.98, 2.75, 4.30, 2.4), (10.6, 0.36, 3.72, 4.28, 2.1), (11.4, 0.10, 4.00, 4.22, 2.0)]
    windows = [(-9.35, -8.15, 22.0, 90.0), (-8.0, -7.3, 16.0, 46.0)] + [(z, z + 0.45, 14.0, 34.0) for z in (-5.2, -3.4, 1.0, 2.8)]
    loft = b.fuselage(sections, windows, [(3.75, 7.0, -90, -46, GLOSS), (7.0, 7.4, -90, 90, BAND), (9.6, 9.9, -90, 90, BAND)], step=0.32)  # dark behind the ramp: the hold
    body, inner = b.part("Body"), b.part("Interior")
    seg = 7 if b.far else 18
    # The wing lies on top, with its hump and the two engines under it.
    b.fuselage([(-3.2, 0.10, 4.10, 4.24, 2.2), (-2.4, 0.90, 4.05, 4.62, 2.6), (0.2, 1.10, 4.05, 4.70, 2.8), (2.0, 0.60, 4.10, 4.42, 2.4), (2.9, 0.08, 4.16, 4.26, 2.0)], frames=False, step=0.32)
    b.wing(0.0, 5.4, 4.50, (-1.95, 1.35), (-1.90, 1.25), 0.46)
    b.wing(5.4, 13.6, 4.50, (-1.90, 1.25), (-1.05, 0.65), 0.34, rise=0.18)
    b.wing(1.2, 12.9, 4.44, (1.22, 1.72), (0.62, 0.98), 0.09, rise=0.17)  # flaps and ailerons
    for side in (-1, 1):
        x = side * 4.6
        tube(body, [(x, 4.02, -3.95), (x, 4.02, -3.5), (x, 4.08, -1.6), (x, 4.18, 0.8), (x, 4.30, 2.0)], [0.36, 0.52, 0.60, 0.48, 0.16], PAINT_LOOK, seg)
        tube(body, [(x, 3.62, -3.72), (x, 3.62, -2.6)], [0.22, 0.30], GLOSS, seg)  # intake
        tube(body, [(x + side * 0.46, 4.16, 0.2), (x + side * 0.56, 4.14, 0.95)], [0.17, 0.19], STEEL, seg)
        tube(body, [(x + side * 0.555, 4.14, 0.90), (x + side * 0.565, 4.14, 0.99)], 0.15, GLOSS, seg)
        b.lamp("LightsFront", (side * 13.62, 4.70, -0.45), (0.10, 0.08, 0.26), RED_LAMP if side < 0 else GREEN_LAMP)
        c = np.array([side * 1.35, 1.36, -7.70])
        revolve(body, [(0.0, 0.18), (0.13, 0.14), (0.16, 0.02), (0.165, -0.07)], DARK, "z", c, 10 if b.far else 18)
        revolve(b.part("LightsFront"), [(0.15, -0.055), (0.09, -0.09), (0.0, -0.095)], WHITE_LAMP, "z", c, 10 if b.far else 18)
        # Blisters on the flanks take the main wheels, two behind each other.
        box(body, (side * 1.86, 1.36, 0.75), (0.86, 1.05, 4.4), PAINT_LOOK, 0.34, 1 if b.far else 4)
        gear = b.part("Gear")
        for z in (0.1, 1.45):
            r = 0.52
            revolve(gear, [(0.0, -0.17), (r * 0.62, -0.17), (r * 0.94, -0.15), (r, -0.08), (r, 0.08), (r * 0.94, 0.15), (r * 0.62, 0.17), (0.0, 0.17)], RUBBER, "x", (side * 1.92, r, z), 12 if b.far else 26)
            revolve(gear, [(0.0, 0.185), (r * 0.5, 0.18), (r * 0.55, 0.15)], STEEL, "x", (side * 1.92, r, z), 14)
            tube(gear, [(side * 1.70, r, z), (side * 1.70, 1.2, z - 0.1)], 0.08, STEEL, 8)
        r = 0.36
        revolve(gear, [(0.0, -0.10), (r * 0.62, -0.10), (r, -0.05), (r, 0.05), (r * 0.62, 0.10), (0.0, 0.10)], RUBBER, "x", (side * 0.20, r, -7.75), 12 if b.far else 22)
    tube(b.part("Gear"), [(0, 0.36, -7.75), (0, 1.35, -7.60)], 0.085, STEEL, 9)
    tube(b.part("Gear"), [(-0.24, 0.36, -7.75), (0.24, 0.36, -7.75)], 0.05, STEEL, 8)
    # Tail: one tall fin with a fillet before it, the plane set on top.
    b.fin(4.10, 8.55, (8.2, 11.35), (10.55, 12.15), 0.0, 0.0, 0.32)
    b.fin(4.15, 5.30, (5.9, 9.4), (8.75, 9.4), 0.0, 0.0, 0.16)
    b.wing(0.0, 4.7, 8.50, (10.45, 12.35), (11.20, 12.45), 0.20, rise=0.04)
    b.lamp("LightsRear", (0, 8.66, 12.32), (0.12, 0.12, 0.22), STERN_LAMP)
    b.words("TRANSPORT 11", 0.46, (1.715, 2.42, -1.9))
    ramp = b.part("Body" if b.far else "Ramp")
    foot, top = np.array([0, 0.98, 3.65]), np.array([0, 2.62, 7.75])
    along = top - foot
    normal = np.cross(along, [1, 0, 0])
    normal = normal / np.linalg.norm(normal)
    normal = -normal if normal[1] > 0 else normal
    for z_off, n in ((0.0, normal), (0.08, -normal)):
        quad = np.array([[foot + [-1.30, 0, 0], foot + [1.30, 0, 0]], [top + [-0.86, 0, 0], top + [0.86, 0, 0]]]) - normal * z_off + normal * 0.06
        flat(ramp, quad, n, PAINT_LOOK if z_off == 0.0 else FLOOR)
    if b.far:
        return
    box(inner, (0, s["floor"] - 0.04, -2.0), (3.0, 0.07, 11.2), FLOOR, 0.01)
    for side in (-1, 1):
        for z in np.linspace(-6.6, 3.2, 8):
            tube(inner, loft.at(z, np.linspace(-52, 85, 12)) * [side, 1, 1] - np.array([side * 0.07, 0.04, 0]), 0.04, LINER, 5)
        line = [loft.at(z, a) * [side, 1, 1] for z, a in ((-6.9, -46), (-6.9, 30), (-6.05, 30), (-6.05, -46), (-6.9, -46))]
        tube(body, line, 0.010, RUBBER, 4)
    x, y, z = s["seat"]
    b.seat(x, y, z)
    b.seat(-x, y, z)
    box(inner, (0, 2.66, -9.0), (1.90, 0.42, 0.20), DARK, 0.05, 3, euler(x=-16))
    b.yoke(*s["steering"])
    tube(body, [(0.0, 4.30, -6.2), (0.0, 4.72, -6.0)], 0.018, DARK, 5)


GOOSANDER = dict(id="goosander", floor=1.36, cabin=7.4, seat=(-0.62, 2.18, -8.05), steering=(-0.62, 2.58, -8.55), column=-24.0, draw=draw_goosander, ramp=(0.0, 0.98, 3.65),
                 rotors=[(name, (x, 4.02, -4.08), 5, 1.95, 0.30) for name, x in PROPS],
                 hulls={"HullCabin": [(x, y, z) for x in (-1.66, 1.66) for y in (0.96, 4.24) for z in (-7.4, 3.6)],
                        "HullNose": [(x, y, -7.4) for x in (-1.5, 1.5) for y in (1.0, 4.0)] + [(x, y, -10.1) for x in (-0.4, 0.4) for y in (1.7, 2.5)],
                        "HullTail": [(x, y, 3.6) for x in (-1.5, 1.5) for y in (1.0, 4.25)] + [(x, y, 11.0) for x in (-0.25, 0.25) for y in (3.8, 4.25)],
                        "HullWing": [(x, y, z) for x, y0, y1, za, zb in ((-13.6, 4.5, 4.85, -1.0, 0.9), (13.6, 4.5, 4.85, -1.0, 0.9), (-5.0, 4.2, 4.75, -1.9, 1.7), (5.0, 4.2, 4.75, -1.9, 1.7)) for y in (y0, y1) for z in (za, zb)],
                        "HullEngineL": [(x, y, z) for x in (-5.15, -4.05) for y in (3.4, 4.5) for z in (-3.9, 1.2)],
                        "HullEngineR": [(x, y, z) for x in (4.05, 5.15) for y in (3.4, 4.5) for z in (-3.9, 1.2)],
                        "HullFin": [(x, y, z) for x in (-0.16, 0.16) for y, z in ((4.1, 8.4), (4.1, 11.3), (8.5, 10.5), (8.5, 12.2))],
                        "HullGear": [(x, y, z) for x in (-2.28, 2.28) for y in (0.05, 1.8) for z in (-0.6, 2.2)]})

DESIGNS = [DIPPER, BUSTARD, GOOSANDER]


def write_hull(name, points):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(p[0], -p[2], p[1]) for p in points], [], [])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    made = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({g for g in made["geom_interior"] + made["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, mesh))


def build(spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    craft = Craft(spec)
    spec["draw"](craft)
    turning = {}
    if "main" in spec:
        (at, blades, radius, chord, droop), tail = spec["main"], spec["tail"]
        craft.rotor("RotorMain", at, blades, radius, chord, droop=droop)
        craft.rotor("RotorTail", *tail, axis="x", root=0.12, twist=4.0)
        turning = {"RotorMain": at, "RotorTail": tail[0]}
    for name, at, blades, radius, chord in spec.get("rotors", []):  # propellers
        craft.rotor(name, at, blades, radius, chord, axis="z", root=0.18, twist=34.0)
        revolve(craft.part(name), [(0.0, -0.46), (0.12, -0.40), (0.24, -0.20), (0.30, 0.04), (0.30, 0.10)], DARK, "z", at, 18)
        turning[name] = at
    far = Craft(spec, far=True)
    spec["draw"](far)
    whole = Part()
    for part in far.parts.values():
        whole.merge(part)
    for slot in whole.slot:
        slot[slot == GLASS] = DETAIL
    parts = {**craft.parts, "Far": whole}
    origins = {"Steering": spec["steering"], **turning, "Ramp": spec.get("ramp", (0, 0, 0))}
    report = []
    for name, part in parts.items():
        if part.count():
            part.to_object(name, origins.get(name, (0, 0, 0)))
            report.append("%s %d" % (name, part.count()))
    for name, points in spec["hulls"].items():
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
