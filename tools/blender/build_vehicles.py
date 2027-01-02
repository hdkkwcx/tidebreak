"""Builds every Tidebreak vehicle from code.

blender -b --python-exit-code 1 -P tools/blender/build_vehicles.py -- [id ...]

The cars are drawn in vehicle_designs.py, vehicle_designs_2.py, vehicle_designs_3.py to vehicle_designs_8.py; the tram has its own script, build_tram.py.
All makers, models, badges, faces and liveries here are invented for this game.
Output: assets/vehicles/<id>.glb with nodes Body, Glass, Interior, Wheel, LightsFront, LightsRear, the loose
panels Hood, Trunk, DoorL, DoorR, BumperF, BumperR, a one-mesh Far version, and Hull* collision points. A design may add
nodes of its own, such as rear doors that open; `origins` in its spec says where they turn.
"""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from vehicle_kit import *  # noqa: F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
PAINT_LOOK = Look("ffffff", 0.0, 0.3, slot=PAINT)
TRIM = Look("17181a", 0.0, 0.62)
GLOSS = Look("0a0b0c", 0.1, 0.12)
CHROME = Look("d8dadc", 1.0, 0.12)
SATIN = Look("8f9396", 1.0, 0.34)
DARK_CHROME = Look("3a3d40", 1.0, 0.25)
STEEL = Look("6f7376", 0.9, 0.45)
UNDER = Look("131415", 0.0, 0.9)
LENS = Look("dfe8ea", 0.0, 0.03, slot=GLASS)
RED_LENS = Look("8c0a0c", 0.0, 0.05, slot=GLASS)
PLATE = Look("e9e6d8", 0.0, 0.45)
INK = Look("16302f", 0.0, 0.5)


PAIRS = {"DoorL": "DoorR", "GateL": "GateR"}  # drawn once on the right; the left one is its mirror image


def lamp(channel, colour="ffffff"):
    return Look(colour, 0.0, 0.25, channel)


class Vehicle:
    """One vehicle under construction. `far` builds the one-mesh distance version from the same drawing."""

    def __init__(self, spec, far=False):
        self.s, self.far = spec, far
        self.shell = Shell(spec["rings"], spec.get("reference", 3), spec.get("crown_front", 0.03),
                           spec.get("crown_rear", 0.02), spec.get("deck", 6), spec.get("sculpt", ()),
                           spec.get("bulge", 0.018))
        self.shell.deck_end = spec.get("belt", 7) - 0.2
        self.b = Body(self.shell, PAINT_LOOK, 0.5 if far else spec.get("mesh", 0.135), 70 if far else 17, far)
        self.b.belt = spec.get("belt", 7)
        self.b.liner = Look(spec.get("liner", "8d8a84"), 0, 0.9)
        self.half = {}   # mirrored
        self.whole = {}  # as drawn
        self.signs = {}  # lettering by panel; "DoorL_Skelmar" is a second DoorL with other words, to choose from in the game
        self.shell_belt = self._edge(self.b.belt)
        self.shell_cant = self._edge(self.b.belt + 1)

    def h(self, node):
        return self.half.setdefault(node, Part())

    def w(self, node):
        return self.whole.setdefault(node, Part())

    def _edge(self, ring):
        sh = self.shell
        us = np.linspace(sh.breaks[1] * 1.02, sh.breaks[4] * 0.995, 200) * sh.scale[0]
        p = sh.sample(np.stack([us, np.full(200, sh.v_at(ring))], 1), False)
        return p[np.argsort(p[:, 2])]

    def y(self, z, t):
        """Height at z, a fraction t of the way from the waistline to the roof rail."""
        lo = np.interp(z, self.shell_belt[:, 2], self.shell_belt[:, 1])
        hi = np.interp(z, self.shell_cant[:, 2], self.shell_cant[:, 1])
        return lo + (hi - lo) * t

    def u_of(self, u, ring):
        """Scaled u from a body-break position (0 nose, 1 front corner, 2 to 3 side, 4 rear corner, 5 tail) or ("z", metres)."""
        sh = self.shell
        if isinstance(u, tuple):
            us = np.linspace(sh.breaks[1], sh.breaks[4], 300) * sh.scale[0]
            z = sh.sample(np.stack([us, np.full(300, sh.v_at(ring))], 1), False)[:, 2]
            return float(np.interp(u[1], z, us))
        return float(np.interp(u, range(6), sh.breaks) * sh.scale[0])

    def zy(self, u, ring):
        """Side-view point of a place on the glasshouse."""
        p = self.shell.sample(np.array([[self.u_of(u, ring), self.shell.v_at(ring)]]), False)[0]
        return p[2], p[1]

    def glass(self, points, step=0.06):
        """Window outline from (u, ring height, radius); u as in u_of."""
        return rounded([(self.u_of(p[0], p[1]), self.shell.v_at(p[1]), *p[2:]) for p in points], step)

    def screen(self, u, v0, v1, r=0.05, rear=False):
        """Windscreen or rear window: across the centreline out to pillar position u."""
        lu = self.shell.scale[0]
        mid = lu + 0.25 if rear else -0.25
        lo, hi = self.shell.v_at(v0), self.shell.v_at(v1)
        return rounded([(mid, lo), (self.u_of(u, v0), lo, r), (self.u_of(u, v1), hi, r), (mid, hi)], 0.06)

    def wrap(self, points, rear=False, step=0.07):
        """Polygon from (metres round from the centreline, ring height, radius). For bonnets and boots."""
        return rounded(self.shell.unroll(points, rear), step)

    def rail(self, node, ring, u0, u1, width, look, height=0.007, lift=0.0):
        """A ribbon at constant ring height between two body-break positions (0 nose to 5 tail)."""
        if self.far:
            return
        sh = self.shell
        u = np.interp(np.linspace(u0, u1, 30), range(6), sh.breaks) * sh.scale[0]
        self.b.strip(self.h(node), np.stack([u, np.full(30, sh.v_at(ring))], 1), "uv", width, look, height, lift, step=0.12)

    def crisp(self, line, view="side"):
        """Mesh lines that keep a sculpted ridge sharp."""
        offsets = (-0.11, -0.055, -0.018, 0.0, 0.014, 0.038)
        self.b.crease([[(a, c + d) if view == "side" else (a + d, c) for a, c in line] for d in offsets], view)

    # ------------------------------------------------------------ shared pieces

    def floor_at(self, z):
        sh = self.shell
        p = sh.sample(np.stack([np.linspace(0, sh.scale[0], 80), np.zeros(80)], 1), False)
        order = np.argsort(p[:, 2])
        return float(np.interp(z, p[order, 2], p[order, 1]))

    def arches(self):
        s = self.s
        for z in () if s.get("single_front") else (s["front"],) if "frame" in s else (s["front"], s["rear"]):  # a lorry's rear wheels stand clear of its cab
            ra, power = s["arch"], s.get("arch_power", 2.0)
            t = np.linspace(0, math.pi, 25)
            e = 2 / power
            c, n = np.cos(t), np.sin(t)
            top = np.stack([z + ra * np.sign(c) * np.abs(c) ** e, s["radius"] + 0.012 + ra * n ** e], 1)
            poly = np.concatenate([[[z + ra * 1.0, 0.0]], [[z + ra, 0.17]], top, [[z - ra, 0.17]], [[z - ra, 0.0]]])
            self.b.hole(resample(poly, 0.07), "side")
            if s.get("arch_trim") and not self.far:
                line = np.concatenate([[[z + ra, self.floor_at(z + ra) + 0.02]], top, [[z - ra, self.floor_at(z - ra) + 0.02]]])
                centre = np.array([z, s["radius"]])
                line = centre + (line - centre) * (1 + s["arch_trim"] * 0.5 / ra)
                self.b.strip(self.h("Body"), line, "side", s["arch_trim"], TRIM, 0.016)
            if self.far:
                continue
            # Liner: the arch curve swept in to an inner wall.
            inner = s["track"] / 2 - s["tyre"] / 2 - 0.075
            y0 = self.floor_at(z)
            ring = np.concatenate([[[z + ra, y0]], top, [[z - ra, y0]]])
            ring = np.array([z, y0]) + (ring - [z, y0]) * 1.03
            outer = self.shell.sample(self.shell.locate(ring, "side"), False)[:, 0] - 0.012
            q = np.zeros((len(ring), 2, 3))
            q[:, 0], q[:, 1] = np.stack([outer, ring[:, 1], ring[:, 0]], 1), \
                np.stack([np.full(len(ring), inner), ring[:, 1], ring[:, 0]], 1)
            m = np.stack([np.zeros(len(ring)), s["radius"] - ring[:, 1], z - ring[:, 0]], 1)
            m = np.repeat((m / np.linalg.norm(m, axis=1, keepdims=True))[:, None], 2, 1)
            body = self.h("Body")
            body.grid(q, m, UNDER)
            fan(body, q[:, 1], (inner, s["radius"], z), (1, 0, 0), UNDER)
            # Hub carrier and lower arm fill the space behind the wheel.
            tube(body, [(inner - 0.12, s["radius"], z), (s["track"] / 2 - 0.05, s["radius"], z)], 0.055, STEEL, 8)
            tube(body, [(inner - 0.1, s["radius"] - 0.09, z + 0.1), (s["track"] / 2 - 0.07, s["radius"] - 0.07, z)], 0.024, UNDER, 6)
            tube(body, [(inner - 0.02, s["radius"] + 0.02, z - 0.02), (inner + 0.06, s["radius"] + ra * 0.9, z - 0.02)], 0.045, UNDER, 8)

    def underside(self):
        s, sh = self.s, self.shell
        if "frame" in s:
            return self.ladder()
        uv = np.stack([np.linspace(0, sh.scale[0], 46), np.zeros(46)], 1)
        rim = sh.sample(uv, False)
        inner = s["track"] / 2 - s["tyre"] / 2 - 0.075
        ra = s["arch"] * 1.03
        part = self.h("Body")
        zs = sorted({rim[0, 2], rim[-1, 2], *(z + d for z in (s["front"], s["rear"]) for d in (-ra, ra)),
                     *np.linspace(rim[0, 2], rim[-1, 2], 14)})
        order = np.argsort(rim[:, 2])
        tris, y0 = [], []

        def edge(z):
            x = np.interp(z, rim[order, 2], rim[order, 0])
            if any(abs(z - c) < ra - 1e-6 for c in (s["front"], s["rear"])):
                x = min(x, inner)
            return x
        for a, c in zip(zs[:-1], zs[1:]):
            m = (a + c) / 2
            narrow = any(abs(m - q) < ra for q in (s["front"], s["rear"]))
            xa, xc = (min(np.interp(z, rim[order, 2], rim[order, 0]), inner if narrow else 9) for z in (a, c))
            ya, yc = np.interp([a, c], rim[order, 2], rim[order, 1])
            p, q, r, t = (0, ya, a), (xa, ya, a), (xc, yc, c), (0, yc, c)
            tris += [(p, q, r), (p, r, t)]
        part.add(tris, np.broadcast_to([0, -1.0, 0], (len(tris), 3, 3)), UNDER)
        if self.far:
            return
        low = float(np.interp(0, rim[order, 2], rim[order, 1]))
        whole = self.w("Body")
        box(whole, (0, low, 0.1), (0.24, 0.07, s["rear"] - s["front"] - 0.3), UNDER, 0.03)
        for x in (-0.55, 0.55):
            box(whole, (x, low - 0.005, 0), (0.09, 0.05, s["rear"] - s["front"] - 2 * ra), UNDER, 0.015)
        box(whole, (0, low + 0.02, s["front"]), (inner * 1.9, 0.09, 0.3), UNDER, 0.03)
        box(whole, (0, low + 0.03, s["rear"]), (inner * 1.9, 0.1, 0.26), UNDER, 0.03)
        tail = s["length"] / 2
        tube(whole, [(0.1, low - 0.03, s["front"] + 0.4), (0.12, low - 0.03, s["rear"] - 0.6), (0.28, low + 0.02, s["rear"] - 0.2),
                     (0.34, low + 0.04, tail - 0.5)], 0.028, STEEL, 7)
        box(whole, (0.1, low - 0.02, 0.35), (0.2, 0.1, 0.5), STEEL, 0.045)
        box(whole, (s.get("silencer", 0.3), low + 0.03, tail - 0.45), (0.46, 0.13, 0.24), STEEL, 0.05)

    def ladder(self):
        """A lorry's frame: two long rails with cross-members, axles, springs and a prop shaft. frame: z of its ends and rail top."""
        s, whole = self.s, self.w("Body")
        z0, z1, y = s["frame"]
        gap = s.get("frame_half", 0.40)
        for x in (-gap, gap):
            box(whole, (x, y - 0.09, (z0 + z1) / 2), (0.075, 0.18, z1 - z0), UNDER, 0.012)
        if self.far:
            return
        for z in np.linspace(z0 + 0.1, z1 - 0.1, 7):
            box(whole, (0, y - 0.09, z), (gap * 2, 0.10, 0.07), UNDER, 0.01)
        half = s["track"] / 2 - s["tyre"] / 2
        single = s.get("single_front")  # one wheel in the middle, which the design hangs up itself
        for z in (s["rear"],) if single else (s["front"], s["rear"]):
            tube(whole, [(-half, s["radius"], z), (half, s["radius"], z)], 0.05, UNDER, 8)
            for x in (-gap - 0.09, gap + 0.09):  # leaf springs
                for k in range(3):
                    reach = 0.52 - k * 0.13
                    line = [(x, s["radius"] + 0.07 + k * 0.022 + 0.10 * (t / 0.52) ** 2, z + t) for t in np.linspace(-reach, reach, 7)]
                    tube(whole, line, 0.016, STEEL, 5)
        revolve(whole, [(0.001, -0.13), (0.12, -0.10), (0.17, 0.0), (0.12, 0.10), (0.001, 0.13)], UNDER, "z", (0, s["radius"], s["rear"]), 14)
        if single:
            return
        box(whole, (0, y - 0.16, s["front"] + 0.15), (0.5, 0.42, 1.0), UNDER, 0.06)
        tube(whole, [(0, y - 0.18, s["front"] + 0.6), (0, s["radius"], s["rear"] - 0.1)], 0.035, STEEL, 8)

    def mudguard(self, node, z, y, x0, x1, r, a0, a1, look, thick=0.012):
        """A bent sheet over a wheel, from angle a0 to a1 (degrees, 0 behind, 90 above, 180 ahead)."""
        t = np.radians(np.linspace(a0, a1, 6 if self.far else 14))
        out = np.stack([np.zeros(len(t)), np.sin(t), np.cos(t)], 1)
        part = self.h(node)
        for rr, sign in ((r + thick, 1), (r, -1)):
            p = np.stack([out * rr + [x, y, z] for x in (x0, x1)], 1)
            part.grid(p, np.repeat((out * sign)[:, None], 2, 1), look)
        for x, sign in ((x0, -1.0), (x1, 1.0)):
            p = np.stack([out * rr + [x, y, z] for rr in (r, r + thick)], 1)
            part.grid(p, np.broadcast_to([sign, 0, 0], p.shape), look)

    def letters(self, node, words, centre, size, facing, look, stretch=1.0):
        """Flat lettering on a flat side. facing: left, right or rear."""
        if self.far:
            return
        flat = text_outline(words, size).reshape(-1, 2) * [stretch, 1]
        x, y = flat[:, 0], flat[:, 1]
        nil = np.zeros(len(x))
        p, n = {"left": (np.stack([nil, y, x], 1), (-1.0, 0, 0)), "right": (np.stack([nil, y, -x], 1), (1.0, 0, 0)),
                "rear": (np.stack([x, y, nil], 1), (0, 0, 1.0))}[facing]
        self.w(node).add((p + np.asarray(centre)).reshape(-1, 3, 3), np.broadcast_to(n, (len(p) // 3, 3, 3)), look)

    def handles(self, spots, chrome=False, size=0.19):
        if self.far:
            return
        for node, z, y in spots:
            pos, nor = self.b.at((z, y), "side")
            rot = np.stack([nor, np.cross([0, 0, 1.0], nor), [0, 0, 1.0]], 1)
            part = self.h(node)
            box(part, pos + nor * 0.001, (0.012, 0.05, size * 0.9), GLOSS, 0.005, 1, rot)
            box(part, pos + nor * 0.024 + [0, 0.004, 0], (0.016, 0.026, size), CHROME if chrome else PAINT_LOOK, 0.007, 2, rot)
            for d in (-0.42, 0.42):
                box(part, pos + nor * 0.012 + [0, 0.004, d * size], (0.026, 0.022, 0.03), CHROME if chrome else PAINT_LOOK, 0.006, 1, rot)

    def mirror(self, z, y=None, size=(0.2, 0.13, 0.13), look=PAINT_LOOK, out=0.09, node="DoorL"):
        y = self.y(z, 0.1) if y is None else y
        pos, nor = self.b.at((z, y), "side")
        part = self.h(node)
        c = pos + [out + size[0] * 0.35, 0.045, -0.01]

        def warp(q, p):
            p[..., 2] += np.where(p[..., 2] < 0, -0.25 * p[..., 2] * q[..., 0], 0)
            p[..., 1] *= 1 - 0.12 * q[..., 0]
            p[..., 2] += 0.035 * q[..., 0]
            return p
        box(part, c, size, look, min(size) * 0.42, 1 if self.far else 3, warp=warp)
        if self.far:
            return
        box(part, (pos + c) / 2 - [0, 0.045, 0.0], (out + 0.12, 0.035, 0.07), TRIM, 0.015, 2, euler(z=14))
        box(part, c + [0.0, 0, size[2] / 2 + 0.002], (size[0] * 0.86, size[1] * 0.8, 0.012), Look("aeb9c0", 1.0, 0.03), 0.005, 1, euler(y=-6))
        box(part, c + [size[0] * 0.42, 0.0, -size[2] * 0.3], (0.03, 0.014, 0.05), lamp(SIGNAL_R, "ff9a2e"), 0.006, 1)

    def plate(self, node, y, words, view="rear", width=0.5, height=0.115, z=None):
        """Registration plate standing just off the body on the centreline, or upright at z."""
        pos, nor = self.b.at((0.0, y), view) if z is None else (np.array([0, y, z]), np.array([0, 0, -1.0 if view == "front" else 1.0]))
        part = self.w(node)
        sign = -1 if view == "front" else 1
        tilt = math.degrees(math.asin(np.clip(nor[1], -1, 1)))
        rot = euler(x=-tilt * sign) if sign > 0 else euler(x=tilt)
        d = np.array([0, nor[1], nor[2]])
        c = pos * [0, 1, 1] + d * 0.012
        box(part, c, (width, height, 0.014), PLATE, 0.006, 1, rot)
        if self.far:
            return
        box(part, c - d * 0.006, (width + 0.03, height + 0.03, 0.014), TRIM, 0.006, 1, rot)
        flat = text_outline(words, height * 0.60).reshape(-1, 2)
        flat[:, 0] *= min(1.0, width * 0.90 / np.ptp(flat[:, 0]))
        p = np.stack([flat[:, 0] * sign, flat[:, 1], np.full(len(flat), sign * 0.0085)], 1) @ rot.T + c
        part.add(p.reshape(-1, 3, 3), np.broadcast_to(d, (len(p) // 3, 3, 3)), INK)

    def badge(self, node, point, view, shape="fin", size=0.05, look=CHROME, reverse=False):
        """Invented maker marks: plain geometric shapes."""
        if self.far:
            return
        marks = {
            "fin": [[(-1, -.5), (.2, -.5), (1, .6), (.45, .6), (-.1, 0), (-.7, 0)]],
            "bars": [[(-1, -.6), (-.6, -.6), (-.6, .6), (-1, .6)], [(-.35, -.6), (.05, -.6), (.05, .2), (-.35, .2)],
                     [(.3, -.6), (.7, -.6), (.7, -.15), (.3, -.15)]],
            "kite": [[(-1.1, .1), (0, -.75), (0, -.25)], [(1.1, .1), (0, -.25), (0, -.75)], [(-.3, .1), (0, .7), (.3, .1), (0, -.1)]],
            "gate": [[(-1, -.5), (-.65, -.5), (-.65, .15), (.65, .15), (.65, -.5), (1, -.5), (1, .5), (-1, .5)]],
        }[shape]
        tris = []
        for poly in marks:
            poly = np.array(poly, float) * size
            if area(poly) < 0:
                poly = poly[::-1]
            pts = [Vector(p) for p in poly]
            out = delaunay_2d_cdt(pts, [], [list(range(len(pts)))], 1, 1e-6, False)
            tris += [[out[0][i][:] for i in t] for t in out[2]]
        flat = np.array(tris).reshape(-1, 2)
        if reverse:
            flat[:, 0] *= -1
        pos, nor = self.shell.sample(self.shell.locate(flat + np.asarray(point), view))
        part = self.w(node)
        part.add((pos + nor * 0.007).reshape(-1, 3, 3), nor.reshape(-1, 3, 3), look)
        ring = pos + nor * 0.007
        for k in range(0, len(ring), 3):  # give the mark some thickness
            for a, c in ((k, k + 1), (k + 1, k + 2), (k + 2, k)):
                pa, pb = ring[a], ring[c]
                n = np.cross(pb - pa, nor[a])
                if np.linalg.norm(n) < 1e-9:
                    continue
                n /= np.linalg.norm(n)
                if n @ (pa - ring[k:k + 3].mean(0)) < 0:
                    n = -n
                part.add([[pa, pb, pb - nor[a] * 0.007], [pa, pb - nor[a] * 0.007, pa - nor[a] * 0.007]],
                         np.broadcast_to(n, (2, 3, 3)), look)

    def bars(self, node, poly, view, heights, depth=0.018, width=0.012, look=GLOSS, vertical=False):
        """Grille bars across a polygon, clipped to it."""
        if self.far:
            return
        axis = 1 if vertical else 0
        for h in heights:
            pts = []
            for i in range(len(poly)):
                a, c = poly[i], poly[(i + 1) % len(poly)]
                va, vc = a[1 - axis], c[1 - axis]
                if (va > h) != (vc > h):
                    pts.append(a[axis] + (c[axis] - a[axis]) * (h - va) / (vc - va))
            if len(pts) < 2:
                continue
            lo, hi = min(pts), max(pts)
            if not vertical:
                lo = max(lo, 0.0)
            if hi - lo < 0.02:
                continue
            line = [(h, lo), (h, hi)] if vertical else [(lo, h), (hi, h)]
            self.b.strip(self.h(node), line, view, width, look, 0.012, -depth, step=0.08)

    def projector(self, node, point, view, r=0.04, inset=0.035, look=None, bezel=DARK_CHROME, facing=None):
        """A round lamp unit with bezel, bowl and lens, set back into its pocket."""
        pos, nor = self.b.at(point, view)
        sign = -1.0 if view == "front" else 1.0
        d = np.array(facing if facing is not None else (nor[0] * 0.35, 0, sign), float)
        d /= np.linalg.norm(d)
        c = pos - np.array([0, 0, sign]) * inset
        look = look or Look("e6edf5", 0.85, 0.10, HEAD)
        part = Part()
        sides = 10 if self.far else 20
        revolve(part, [(r * 1.16, -0.045), (r * 1.16, 0.004), (r * 1.02, 0.008), (r * 0.94, -0.008)], bezel, "z", sides=sides)
        revolve(part, [(r * 0.94, -0.008), (r * 0.86, -0.012), (r * 0.80, -0.004)], GLOSS, "z", sides=sides)
        revolve(part, [(r * 0.80, -0.004), (r * 0.62, 0.006), (r * 0.34, 0.012), (0.001, 0.014)], look, "z", sides=sides)
        self.h(node).merge(part, matrix=(frame(d), c))

    def wipers(self, z=None):
        if self.far:
            return
        sh = self.shell
        v0, v1 = sh.v_at(self.b.belt) + 0.02, sh.v_at(self.b.belt + 1)
        for u0, u1 in ((0.5, 0.08), (-0.02, -0.17)):
            pts = np.array([(u0, v0 + 0.03), (u1, v0 + (v1 - v0) * 0.16)])
            line = np.linspace(pts[0], pts[1], 8)
            pos, nor = sh.sample(line)
            tube(self.w("Body"), pos + nor * 0.012, 0.007, TRIM, 5)
            tube(self.w("Body"), [pos[0] - nor[0] * 0.02, pos[4] + nor[4] * 0.03], 0.008, TRIM, 5)

    # ------------------------------------------------------------ interior

    def seat(self, part, x, z, y, look, accent, width=0.5, lean=16, height=0.6):
        def taper(q, p):
            p[..., 0] *= 1 - 0.1 * np.maximum(q[..., 1], 0)
            return p
        box(part, (x, y - 0.07, z), (width, 0.15, 0.5), look, 0.05, 2, euler(x=6))
        box(part, (x, y - 0.01, z - 0.02), (width * 0.6, 0.06, 0.44), accent, 0.025, 2, euler(x=6))
        back = euler(x=lean)
        c = np.array([x, y - 0.03, z + 0.24])
        up, fore = back @ [0, 1, 0], back @ [0, 0, -1.0]
        box(part, c + up * height / 2, (width, height, 0.13), look, 0.055, 2, back, taper)
        box(part, c + up * height * 0.48 + fore * 0.04, (width * 0.58, height * 0.8, 0.08), accent, 0.03, 2, back, taper)
        box(part, c + up * (height + 0.12), (width * 0.52, 0.16, 0.085), look, 0.038, 2, back)
        for d in (-0.06, 0.06):
            tube(part, [c + up * (height - 0.02) + [d, 0, 0], c + up * (height + 0.08) + [d, 0, 0]], 0.007, STEEL, 5, caps=False)

    def door_cards(self, i):
        """Inner skins from the waistline to the floor; the length beside the front seats belongs to the door."""
        s, belt, trim = self.s, self.shell_belt, Look(i.get("card", "2a2c30"), 0, 0.8)
        accent = Look(i.get("accent", "43464c"), 0, 0.8)
        z0, z1 = s["door_span"]
        spans = [("Interior", i["firewall"], z0), ("DoorL", z0 + 0.012, z1 - 0.012), ("Interior", z1, i["back"] + 0.1)]
        for node, a, c in spans:
            zs = np.linspace(a, c, max(3, int((c - a) / 0.15) + 1))
            x = np.interp(zs, belt[:, 2], belt[:, 0])
            y = np.interp(zs, belt[:, 2], belt[:, 1])
            low = i.get("floor", 0.27)
            over = np.abs(zs - s["rear"]) < s["arch"] * 1.12
            floor = np.where(over, np.minimum(s["radius"] + s["arch"] * 1.06 + 0.02, y - 0.30), low)
            rows = [(0.024, 0.02), (0.045, 0.018), (0.062, 0.0), (0.068, -0.07), (0.060, -0.17), (0.075, -0.19), (0.078, -0.26), (0.06, -0.30), (0.055, None)]
            p = np.stack([np.stack([x - d, np.maximum(y + h, floor) if h is not None else floor, zs], 1) for d, h in rows], 1)
            du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
            n = np.cross(du, dv)
            n *= -np.sign(n[..., :1] + 1e-12)
            n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
            self.h(node).grid(p[:, :5], n[:, :5], trim).grid(p[:, 4:8], n[:, 4:8], accent).grid(p[:, 7:], n[:, 7:], trim)
            if node == "DoorL":
                box(self.h(node), (x.mean() - 0.10, y.mean() - 0.22, (a + c) / 2 + 0.08), (0.05, 0.035, 0.32), trim, 0.012)
                box(self.h(node), (x.mean() - 0.075, y.mean() - 0.10, a + 0.32), (0.012, 0.022, 0.11), SATIN, 0.005)

    def interior(self):
        s = self.s
        if self.far:
            return
        i = s["interior"]
        self.door_cards(i)
        part = self.w("Interior")
        main, accent, dash = Look(i.get("seat", "2b2d31"), 0, 0.85), Look(i.get("accent", "43464c"), 0, 0.8), Look(i.get("dash", "202225"), 0, 0.7)
        z0, z1, floor = i["firewall"], i["back"], i.get("floor", 0.27)
        half = i["half"]
        hip = i.get("hip", 0.47)
        box(part, (0, floor, (z0 + z1) / 2), (half * 2, 0.03, z1 - z0), Look("1b1c1e", 0, 0.95), 0.01)
        box(part, (0, floor + 0.3, z0), (half * 2, 0.62, 0.03), Look("17181a", 0, 0.95), 0.01)
        box(part, (0, floor + 0.12, 0.05 + z0 * 0.2 + z1 * 0.1), (0.2, 0.24, (z1 - z0) * 0.55), dash, 0.04, 2)
        # Dash, binnacle, screen and column.
        top = i["dash_y"]
        dz = i["dash_z"]
        box(part, (0, top - 0.13, dz - 0.1), (half * 2 - 0.02, 0.26, 0.42), dash, 0.07, 3)
        box(part, (0, top - 0.12, dz + 0.115), (half * 1.7, 0.05, 0.02), Look(i.get("accent", "43464c"), 0.3, 0.4), 0.008)
        for x in (-half + 0.12, half - 0.12, -0.09, 0.09):
            box(part, (x, top - 0.065, dz + 0.105), (0.13, 0.06, 0.03), GLOSS, 0.012)
        dx = -s.get("seat_x", 0.38)
        box(part, (dx, top + 0.015, dz + 0.02), (0.34, 0.1, 0.2), dash, 0.045, 2, euler(x=-10))
        box(part, (dx, top + 0.01, dz + 0.118), (0.28, 0.075, 0.012), Look("0b1a1f", 0, 0.2, RUNNING), 0.005, 1, euler(x=-10))
        box(part, (0, top - 0.02, dz + 0.12), (0.22, 0.13, 0.018), Look("0c1518", 0, 0.12, RUNNING), 0.007, 1, euler(x=-8))
        wheel_c = np.array([dx, top - 0.03, i["wheel_z"]])
        tilt = euler(x=i.get("column", -24))
        ring = [wheel_c + tilt @ [0.18 * math.cos(a), 0.18 * math.sin(a), 0] for a in np.linspace(0, 2 * math.pi, 22, endpoint=False)]
        turning = self.w("Steering")  # its own node, so the game can turn it
        self.s["steering_at"] = [float(c) for c in wheel_c]
        tube(turning, ring, 0.015, Look("141516", 0, 0.6), 7, closed=True)
        box(turning, wheel_c, (0.13, 0.09, 0.05), Look("1a1b1d", 0, 0.6), 0.02, 2, tilt)
        for a in (0, 180, 270):
            a = math.radians(a)
            box(turning, wheel_c + tilt @ [0.11 * math.cos(a), 0.11 * math.sin(a), 0], (0.13 if abs(math.cos(a)) > 0.5 else 0.035, 0.03 if abs(math.cos(a)) > 0.5 else 0.13, 0.014), SATIN, 0.006, 1, tilt)
        tube(part, [wheel_c, [dx, top - 0.10, dz + 0.02]], 0.035, dash, 8)
        for k, z in enumerate(i["rows"]):
            h = hip + 0.02 * (k > 0)
            if k == 0 or i.get("separate"):
                for x in (dx, -dx):
                    self.seat(part, x, z, h, main, accent, i.get("seat_w", 0.5), i.get("lean", 16), i.get("seat_h", 0.58))
            else:
                w = half * 1.86
                if z + 0.32 > s["rear"] - s["arch"]:
                    w = min(w, s["track"] - s["tyre"] - 0.2)
                box(part, (0, h - 0.07, z), (w, 0.16, 0.48), main, 0.05, 2)
                tall = 0.44 if i.get("low_back") else 0.62
                box(part, (0, h - 0.07 + tall / 2, z + 0.3), (w, tall, 0.14), main, 0.05, 2, euler(x=20))
                for x in (-w * 0.28, w * 0.28):
                    box(part, (x, h + 0.0, z), (w * 0.38, 0.05, 0.44), accent, 0.02, 1)
                    box(part, (x, h - 0.05 + tall / 2, z + 0.23), (w * 0.38, tall * 0.8, 0.06), accent, 0.025, 1, euler(x=20))
                    if not i.get("low_back"):
                        box(part, (x, h + 0.62, z + 0.43), (0.25, 0.14, 0.09), main, 0.035, 2, euler(x=20))
        if i.get("shelf"):
            y, a, c = i["shelf"]
            box(part, (0, y, (a + c) / 2), (half * 1.9, 0.03, c - a), dash, 0.01)
        if i.get("bulkhead"):
            z, y0, y1 = i["bulkhead"]
            box(part, (0, (y0 + y1) / 2, z), (half * 1.95, y1 - y0, 0.04), Look("4a4d50", 0, 0.8), 0.015)
        if s.get("open"):  # no glasshouse to hang it from
            return
        sh = self.shell  # mirror on the windscreen
        p, _ = sh.sample(np.array([[0.0, sh.v_at(self.b.belt + 0.86)]]))
        box(part, p[0] + [0, -0.03, 0.09], (0.23, 0.065, 0.03), GLOSS, 0.014, 2)
        tube(part, [p[0], p[0] + [0, -0.02, 0.08]], 0.008, TRIM, 5)

    # ------------------------------------------------------------ wheel

    def wheel(self, far=False):
        s = self.s
        r, w = s["radius"], s["tyre"]
        style, rim = s["wheel"], s["rim"]
        part = Part()
        tyre = Look("17181a", 0, 0.86)
        h = w / 2
        if far:
            revolve(part, [(rim, -h), (r, -h * 0.9), (r, h * 0.9), (rim, h)], tyre, sides=14, crease=0.2)
            revolve(part, [(rim, h * 0.7), (rim * 0.2, h * 0.45), (0.001, h * 0.45)], Look(s.get("rim_look", SATIN).colour, 0.5, 0.45), sides=14)
            return part
        sh = r - rim
        groove = 0.009
        tread = [(rim - 0.004, -h * 0.86), (rim + 0.006, -h * 0.95), (rim + sh * 0.35, -h * 1.0), (rim + sh * 0.62, -h * 1.0), (r - sh * 0.16, -h * 0.94), (r - 0.006, -h * 0.80)]
        for x in (-0.5, -0.02, 0.46):
            tread += [(r, x * w * 0.8 - 0.006), (r - groove, x * w * 0.8 - 0.003), (r - groove, x * w * 0.8 + 0.005), (r, x * w * 0.8 + 0.008)]
        tread = [p for p in tread if abs(p[1]) <= h] + [(r - 0.006, h * 0.80), (r - sh * 0.16, h * 0.94), (rim + sh * 0.62, h * 1.0), (rim + sh * 0.6, h * 1.02), (rim + sh * 0.5, h * 1.02), (rim + sh * 0.48, h * 1.0), (rim + sh * 0.35, h * 1.0), (rim + 0.006, h * 0.95), (rim - 0.004, h * 0.86)]
        revolve(part, tread, tyre, sides=s.get("tyre_sides", 30))
        look = s.get("rim_look", SATIN)
        face = h * 0.78
        lip = [(rim - 0.004, h * 0.86), (rim + 0.004, h * 0.93), (rim - 0.008, h * 0.92), (rim - 0.018, h * 0.70), (rim - 0.032, h * 0.3), (rim - 0.034, -h * 0.8), (rim, -h * 0.9)]
        revolve(part, lip, look, sides=32)
        inner = rim - 0.02
        disc = min(inner - 0.02, rim * 0.80)
        revolve(part, [(0.05, h * 0.12), (disc * 0.5, h * 0.12), (disc * 0.5, h * 0.02), (disc, h * 0.02), (disc, -h * 0.1), (0.05, -h * 0.1)], Look("55585b", 1.0, 0.35), sides=28)
        revolve(part, [(inner, -h * 0.55), (0.04, -h * 0.5)], Look("0d0e0f", 0, 0.9), sides=20, flip=True)

        def spoke(angle, r0, r1, w0, w1, x0, x1, thick, look, skew=0.0, bow=0.0):
            n = 4
            t = np.linspace(0, 1, n)
            rr = r0 + (r1 - r0) * t
            a = angle + skew * t
            ww = w0 + (w1 - w0) * t
            xx = x0 + (x1 - x0) * t + bow * np.sin(t * math.pi)
            up = np.stack([np.zeros(n), np.cos(a), np.sin(a)], 1)
            tan = np.stack([np.zeros(n), -np.sin(a), np.cos(a)], 1)
            ax = np.array([1.0, 0, 0])
            c = up * rr[:, None] + ax * xx[:, None]
            prof = [(-1, -thick, -1, 0), (-1, -0.006, -1, 0.15), (-0.72, 0, -0.35, 1), (0.72, 0, 0.35, 1), (1, -0.006, 1, 0.15), (1, -thick, 1, 0)]
            p = np.stack([c + tan * (ww * q[0] / 2)[:, None] + ax * q[1] for q in prof], 1)
            m = np.stack([np.broadcast_to(tan * q[2] + ax * q[3], c.shape) for q in prof], 1)
            part.grid(p, m / np.linalg.norm(m, axis=2, keepdims=True), look)

        def hub(radius, x, look, dome=0.012):
            revolve(part, [(radius, x - 0.05), (radius, x - 0.004), (radius * 0.9, x + 0.002), (radius * 0.45, x + 0.002), (radius * 0.42, x + dome * 0.6), (radius * 0.3, x + dome), (0.001, x + dome)], look, sides=20)
            for k in range(5):
                a = k * math.tau / 5 + 0.3
                revolve(part, [(0.011, -0.01), (0.011, 0.007), (0.001, 0.009)], STEEL, centre=(x, radius * 0.68 * math.cos(a), radius * 0.68 * math.sin(a)), sides=6)
        tau = math.tau
        if style == "ten":
            for k in range(10):
                spoke(k * tau / 10, 0.05, inner + 0.01, 0.045, 0.028, face * 0.62, face, 0.035, look)
            hub(0.072, face * 0.66, look)
        elif style == "twin":
            for k in range(5):
                for d in (-1, 1):
                    spoke(k * tau / 5 + d * 0.05, 0.05, inner + 0.01, 0.034, 0.03, face * 0.55, face, 0.04, look, skew=d * 0.12)
            hub(0.075, face * 0.6, look)
        elif style == "blade":
            for k in range(7):
                spoke(k * tau / 7, 0.045, inner + 0.01, 0.05, 0.075, face * 0.35, face * 1.02, 0.05, look, skew=0.34, bow=-0.012)
            hub(0.06, face * 0.45, GLOSS)
        elif style == "five":
            for k in range(5):
                spoke(k * tau / 5, 0.05, inner + 0.01, 0.10, 0.075, face * 0.5, face * 0.92, 0.05, look, bow=0.006)
            hub(0.085, face * 0.55, look)
        elif style == "steel":
            steps = 24
            revolve(part, [(inner + 0.012, face * 0.55), (inner * 0.86, face * 0.62), (inner * 0.80, face * 0.35)], look, sides=steps)
            revolve(part, [(inner * 0.58, face * 0.35), (inner * 0.5, face * 0.74), (0.085, face * 0.78), (0.08, face * 0.5)], look, sides=steps)
            for k in range(10):
                spoke(k * tau / 10, inner * 0.55, inner * 0.84, 0.075, 0.085, face * 0.36, face * 0.36, 0.012, look)
            hub(0.075, face * 0.6, look, 0.03)
        elif style == "cap":
            revolve(part, [(inner + 0.012, face * 0.62), (inner * 0.9, face * 0.8), (inner * 0.78, face * 0.82), (inner * 0.74, face * 0.64), (inner * 0.62, face * 0.7), (inner * 0.5, face * 0.98), (inner * 0.3, face * 1.08), (0.001, face * 1.12)], look, sides=36, crease=0.8)
            for k in range(16):
                spoke(k * tau / 16, inner * 0.62, inner * 0.76, 0.014, 0.018, face * 0.74, face * 0.76, 0.02, GLOSS)
        elif style == "wire":
            for k in range(12):
                spoke(k * tau / 12, 0.05, inner + 0.01, 0.018, 0.018, face * 0.95, face * 0.5, 0.018, look, skew=0.1 if k % 2 else -0.1)
            revolve(part, [(0.075, face * 0.7), (0.07, face * 0.95), (0.05, face * 1.05), (0.02, face * 1.12), (0.001, face * 1.12)], look, sides=20)
        return part

    # ------------------------------------------------------------ output

    def finish(self):
        built = self.b.build()
        out = {}
        for name, part in built.items():
            self.h(name).merge(part)
        for name, part in self.half.items():
            if name in PAIRS:
                out.setdefault(PAIRS[name], Part()).merge(part)
                out.setdefault(name, Part()).merge(part, mirror=True)
            else:
                out.setdefault(name, Part()).both(part)
        for name, part in self.whole.items():
            out.setdefault(name, Part()).merge(part)
        plain = {name: Part().merge(out[name.split("_")[0]]) for name in self.signs}
        for name, words in self.signs.items():
            out[name] = plain[name].merge(words)
        return out


def far_mesh(spec):
    v = Vehicle(spec, far=True)
    v.arches()
    v.underside()
    spec["draw"](v)
    all_parts = Part()
    for part in v.finish().values():
        all_parts.merge(part)
    wheel = v.wheel(far=True)
    for z in (spec["front"], spec["rear"]):
        if z == spec["front"] and spec.get("single_front"):
            all_parts.merge(wheel, matrix=(np.eye(3), (0, spec["radius"], z)))
            continue
        for side in (1, -1):
            all_parts.merge(wheel, mirror=side < 0, matrix=(np.eye(3), (spec["track"] / 2, spec["radius"], z)))
    for slot in all_parts.slot:
        slot[slot == GLASS] = DETAIL
    return all_parts


def hulls(spec, out):
    """Convex point sets that follow the real body: the lower body in two halves and the cabin."""
    result = {}
    v = spec["_vehicle"]
    sh = v.shell
    belt = sh.v_at(v.b.belt)
    us = np.linspace(0, 1, 26) * sh.scale[0]
    low = np.concatenate([sh.sample(np.stack([us, np.full(26, sh.v_at(r))], 1), False) for r in (0.4, 2, 4, 5.5, 6)])
    low[:, 1] = np.maximum(low[:, 1], spec.get("hull_floor", 0.27))
    top = np.concatenate([sh.sample(np.stack([us, np.full(26, q)], 1), False) for q in (belt, sh.v_at(v.b.belt + 1), sh.v_at(v.b.belt + 2.2))])
    ridge = low[:, 1].max()
    for name, pts in (("HullLower", low), ("HullCabin", top)):
        both = np.concatenate([pts, pts * [-1, 1, 1]])
        result[name] = both
    for name, shape in spec.get("hulls", {}).items():  # what stands apart from the shell, such as a load bed: a box, or points
        if isinstance(shape, np.ndarray):
            result[name] = shape
            continue
        centre, size = shape
        corners = np.array([(x, y, z) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)])
        result[name] = np.asarray(centre) + corners * size
    return result


def build(spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "make" in spec:  # one without a shell
        parts, origins, solids = spec["make"](spec)
    else:
        v = Vehicle(spec)
        spec["_vehicle"] = v
        v.arches()
        v.underside()
        spec["draw"](v)
        v.interior()
        parts = v.finish()
        parts["Wheel"] = v.wheel()
        parts["Far"] = far_mesh(spec)
        origins = {"Steering": spec["steering_at"], "Hood": spec["hinge_hood"], "Trunk": spec["hinge_trunk"], "DoorL": (-spec["hinge_door"][0], *spec["hinge_door"][1:]),
                   "DoorR": spec["hinge_door"], **spec.get("origins", {}), "BumperF": (0, 0.45, -spec["length"] / 2 + 0.15), "BumperR": (0, 0.45, spec["length"] / 2 - 0.15)}
        solids = hulls(spec, parts)
    total = 0
    report = []
    for name, part in parts.items():
        if part.count() == 0:
            continue
        part.to_object(name, origins.get(name.split("_")[0], (0, 0, 0)))
        n = part.count()
        report.append("%s %d" % (name, n))
        total += n * (4 if name == "Wheel" else 0 if name == "Far" or "_" in name else 1)
    for name, points in solids.items():
        mesh = bpy.data.meshes.new(name)
        pts = [(p[0], -p[2], p[1]) for p in points]
        mesh.from_pydata(pts, [], [])
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(mesh)
        made = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({g for g in made["geom_interior"] + made["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(7), verts=bm.verts, edges=bm.edges)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, mesh))
    path = os.path.join(ROOT, "assets/vehicles", spec["id"] + ".glb")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
    lo, hi = parts["Body"].points().min(0), parts["Body"].points().max(0)
    print("BUILT %-8s %6d triangles, far %d, size %s | %s" % (spec["id"], total, parts["Far"].count(), np.round(hi - lo, 2), ", ".join(report)))


if __name__ == "__main__":
    from vehicle_designs import DESIGNS
    from vehicle_designs_2 import MORE_DESIGNS
    from vehicle_designs_3 import SERVICE_DESIGNS
    from vehicle_designs_4 import SPECIAL_DESIGNS
    from vehicle_designs_5 import FIELD_DESIGNS
    from vehicle_designs_6 import WORK_DESIGNS
    from vehicle_designs_7 import BUS_DESIGNS
    from vehicle_designs_8 import LONG_DESIGNS
    from vehicle_designs_9 import PORT_DESIGNS
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for design in DESIGNS + MORE_DESIGNS + SERVICE_DESIGNS + SPECIAL_DESIGNS + FIELD_DESIGNS + WORK_DESIGNS + BUS_DESIGNS + LONG_DESIGNS + PORT_DESIGNS:
        if not wanted or design["id"] in wanted:
            build(design)
