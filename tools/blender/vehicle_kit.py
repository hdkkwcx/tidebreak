"""Geometry kernel for Tidebreak's vehicles.

Car space is Godot's: x right, y up, forward -Z, metres. A body is one smooth surface S(u, v) for the
half x >= 0: u runs round the car from the nose centreline to the tail centreline, v from the sill up to
the roof ridge. It is a cubic B-spline over "rings", plan outlines given at rising heights. Everything
cut into it (arches, panels, glass, lamps, stripes) is a closed curve drawn in a side, front, rear or top
view, mapped onto (u, v) and built into the triangulation, so edges are exact and normals stay true.
"""
import math

import bpy
import numpy as np
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

PAINT, DETAIL, GLASS = 0, 1, 2
MATERIALS = ["Paint", "Detail", "Glass"]
# Lamp channels, read by src/vehicles/vehicle.gdshader.
OFF, HEAD, RUNNING, TAIL, BRAKE, REVERSE, SIGNAL_L, SIGNAL_R, BEACON_A, BEACON_B, SIGN = range(11)


def smooth(edge0, edge1, x):
    t = np.clip((np.asarray(x, float) - edge0) / (edge1 - edge0), 0, 1)
    return t * t * (3 - 2 * t)


def spline(keys):
    """Natural cubic through (x, y) keys, straight beyond the ends. A number gives a constant."""
    if np.isscalar(keys):
        return lambda x: np.full_like(np.asarray(x, float), keys)
    k = np.array(sorted(keys), float)
    xs, ys = k[:, 0], k[:, 1]
    n = len(xs)
    if n == 1:
        return lambda x: np.full_like(np.asarray(x, float), ys[0])
    h = np.diff(xs)
    a = np.eye(n)
    b = np.zeros(n)
    for i in range(1, n - 1):
        a[i, i - 1], a[i, i], a[i, i + 1] = h[i - 1], 2 * (h[i - 1] + h[i]), h[i]
        b[i] = 6 * ((ys[i + 1] - ys[i]) / h[i] - (ys[i] - ys[i - 1]) / h[i - 1])
    m = np.linalg.solve(a, b)

    def f(x):
        x = np.asarray(x, float)
        i = np.clip(np.searchsorted(xs, x) - 1, 0, n - 2)
        d0, d1, hh = x - xs[i], xs[i + 1] - x, h[i]
        y = (m[i] * d1 ** 3 + m[i + 1] * d0 ** 3) / (6 * hh) + (ys[i] / hh - m[i] * hh / 6) * d1 \
            + (ys[i + 1] / hh - m[i + 1] * hh / 6) * d0
        s0 = (ys[1] - ys[0]) / h[0] - h[0] * (2 * m[0] + m[1]) / 6
        s1 = (ys[-1] - ys[-2]) / h[-1] + h[-1] * (2 * m[-1] + m[-2]) / 6
        y = np.where(x < xs[0], ys[0] + s0 * (x - xs[0]), y)
        return np.where(x > xs[-1], ys[-1] + s1 * (x - xs[-1]), y)
    return f


def pchip(xs, ys):
    """Monotone cubic."""
    xs, ys = np.asarray(xs, float), np.asarray(ys, float)
    h, d = np.diff(xs), np.diff(ys) / np.diff(xs)
    m = np.zeros(len(xs))
    for i in range(1, len(xs) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    m[0], m[-1] = d[0], d[-1]

    def f(x):
        x = np.asarray(x, float)
        i = np.clip(np.searchsorted(xs, x) - 1, 0, len(xs) - 2)
        t = (x - xs[i]) / h[i]
        return (2 * t ** 3 - 3 * t ** 2 + 1) * ys[i] + (t ** 3 - 2 * t ** 2 + t) * h[i] * m[i] \
            + (3 * t ** 2 - 2 * t ** 3) * ys[i + 1] + (t ** 3 - t ** 2) * h[i] * m[i + 1]
    return f


# ---------------------------------------------------------------- 2D polygons

def rounded(points, step=0.04):
    """Closed polygon from (x, y[, corner radius]) points, corners filleted, edges subdivided."""
    pts = [(np.array(p[:2], float), p[2] if len(p) > 2 else 0.0) for p in points]
    n = len(pts)
    path = []
    for i in range(n):
        p, r = pts[i]
        a, b = pts[i - 1][0] - p, pts[(i + 1) % n][0] - p
        la, lb = np.linalg.norm(a), np.linalg.norm(b)
        a, b = a / la, b / lb
        angle = math.acos(np.clip(a @ b, -1, 1))
        if r <= 0 or angle > math.pi - 0.02:
            path.append(p)
            continue
        t = min(r / math.tan(angle / 2), la * 0.48, lb * 0.48)
        r = t * math.tan(angle / 2)
        centre = p + (a + b) / np.linalg.norm(a + b) * (r / math.sin(angle / 2))
        s, e = p + a * t - centre, p + b * t - centre
        sweep = math.pi - angle
        count = max(2, int(math.ceil(sweep / 0.30)))
        for j in range(count + 1):
            f = j / count
            q = (s * math.sin((1 - f) * sweep) + e * math.sin(f * sweep)) / math.sin(sweep)
            path.append(centre + q)
    return resample(np.array(path), step)


def resample(path, step, closed=True):
    out = []
    n = len(path)
    for i in range(n if closed else n - 1):
        a, b = path[i], path[(i + 1) % n]
        length = np.linalg.norm(b - a)
        if length < 1e-6:
            continue
        for j in range(max(1, int(math.ceil(length / step)))):
            out.append(a + (b - a) * j / max(1, int(math.ceil(length / step))))
    if not closed:
        out.append(path[-1])
    return np.array(out)


def area(poly):
    x, y = poly[:, 0], poly[:, 1]
    return 0.5 * np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)


def grow(poly, amount):
    """Offsets a closed polygon outward by amount (inward when negative)."""
    sign = 1.0 if area(poly) > 0 else -1.0
    before, after = poly - np.roll(poly, 1, 0), np.roll(poly, -1, 0) - poly
    before /= np.maximum(np.linalg.norm(before, axis=1, keepdims=True), 1e-9)
    after /= np.maximum(np.linalg.norm(after, axis=1, keepdims=True), 1e-9)
    normal = np.stack([before[:, 1] + after[:, 1], -(before[:, 0] + after[:, 0])], 1)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
    cos = np.maximum(np.sum(normal * np.stack([after[:, 1], -after[:, 0]], 1), 1), 0.45)
    return poly + normal * (sign * amount / cos)[:, None]


def inside(poly, pts):
    x, y = pts[:, 0], pts[:, 1]
    result = np.zeros(len(pts), bool)
    ax, ay = poly[:, 0], poly[:, 1]
    bx, by = np.roll(ax, -1), np.roll(ay, -1)
    for i in range(len(poly)):
        crosses = (ay[i] > y) != (by[i] > y)
        if by[i] != ay[i]:
            result ^= crosses & (x < (bx[i] - ax[i]) * (y - ay[i]) / (by[i] - ay[i]) + ax[i])
    return result


def ellipse(cx, cy, rx, ry=None, count=28, power=2.0):
    t = np.linspace(0, 2 * math.pi, count, endpoint=False)
    c, s = np.cos(t), np.sin(t)
    e = 2 / power
    return np.stack([cx + rx * np.sign(c) * np.abs(c) ** e, cy + (ry or rx) * np.sign(s) * np.abs(s) ** e], 1)


# ---------------------------------------------------------------- mesh collection

def rgb(value):
    if isinstance(value, str):
        value = value.lstrip("#")
        return tuple(int(value[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple(value)


class Look:
    """Surface finish carried in vertex data: sRGB colour, metallic, roughness, lamp channel, material slot."""

    def __init__(self, colour="808080", metal=0.0, rough=0.5, lamp=OFF, slot=DETAIL):
        self.colour, self.metal, self.rough, self.lamp, self.slot = rgb(colour), metal, rough, lamp, slot


class Part:
    """Triangle soup with per-corner normals, welded when written to Blender."""

    def __init__(self):
        self.pos, self.nor, self.att, self.slot = [], [], [], []

    def add(self, pos, nor, look):
        """pos, nor: (T, 3, 3) arrays, anticlockwise from outside."""
        pos, nor = np.asarray(pos, float).reshape(-1, 3, 3), np.asarray(nor, float).reshape(-1, 3, 3)
        if len(pos) == 0:
            return self
        # Normals decide which way a triangle faces, so callers need not track winding.
        back = np.sum(np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]) * nor.sum(1), 1) < 0
        pos, nor = np.where(back[:, None, None], pos[:, ::-1], pos), np.where(back[:, None, None], nor[:, ::-1], nor)
        self.pos.append(pos)
        self.nor.append(nor)
        self.att.append(np.tile([*look.colour, look.metal, look.rough, look.lamp], (len(pos), 3, 1)))
        self.slot.append(np.full(len(pos), look.slot))
        return self

    def grid(self, pos, nor, look, wrap_u=False, wrap_v=False, flip=False):
        """Quads over (nu, nv, 3) arrays."""
        if wrap_u:
            pos, nor = np.concatenate([pos, pos[:1]], 0), np.concatenate([nor, nor[:1]], 0)
        if wrap_v:
            pos, nor = np.concatenate([pos, pos[:, :1]], 1), np.concatenate([nor, nor[:, :1]], 1)

        def tris(a):
            p, q, r, s = a[:-1, :-1], a[1:, :-1], a[1:, 1:], a[:-1, 1:]
            one = np.stack([p, q, r], 2).reshape(-1, 3, 3)
            two = np.stack([p, r, s], 2).reshape(-1, 3, 3)
            return np.concatenate([one, two])
        t, n = tris(pos), tris(nor)
        if flip:
            t, n = t[:, ::-1], n[:, ::-1]
        keep = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) > 1e-10
        return self.add(t[keep], n[keep], look)

    def merge(self, other, mirror=False, matrix=None):
        for p, n, a, s in zip(other.pos, other.nor, other.att, other.slot):
            p, n, a = p.copy(), n.copy(), a.copy()
            if matrix is not None:
                rot, move = matrix
                p, n = p @ np.asarray(rot).T + np.asarray(move), n @ np.asarray(rot).T
            if mirror:
                p[..., 0] *= -1
                n[..., 0] *= -1
                p, n, a = p[:, ::-1], n[:, ::-1], a[:, ::-1]
                left, right = a[..., 5] == SIGNAL_L, a[..., 5] == SIGNAL_R
                a[..., 5][left], a[..., 5][right] = SIGNAL_R, SIGNAL_L
                a_, b_ = a[..., 5] == BEACON_A, a[..., 5] == BEACON_B
                a[..., 5][a_], a[..., 5][b_] = BEACON_B, BEACON_A
            self.pos.append(p)
            self.nor.append(n)
            self.att.append(a)
            self.slot.append(s.copy())
        return self

    def both(self, other):
        return self.merge(other).merge(other, mirror=True)

    def count(self):
        return sum(len(p) for p in self.pos)

    def points(self):
        return np.concatenate(self.pos).reshape(-1, 3)

    def to_object(self, name, origin=(0, 0, 0)):
        origin = np.array(origin, float)
        pos = np.concatenate(self.pos) - origin
        nor = np.concatenate(self.nor)
        att = np.concatenate(self.att)
        slot = np.concatenate(self.slot)
        # Godot space to Blender space.
        pos = np.stack([pos[..., 0], -pos[..., 2], pos[..., 1]], -1).reshape(-1, 3)
        nor = np.stack([nor[..., 0], -nor[..., 2], nor[..., 1]], -1).reshape(-1, 3)
        nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
        att = att.reshape(-1, 6)
        key = np.concatenate([np.round(pos * 20000), np.round(nor * 120), np.round(att * 255),
                              np.repeat(slot, 3)[:, None]], 1).astype(np.int64)
        _, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
        index = index.reshape(-1, 3)
        good = (index[:, 0] != index[:, 1]) & (index[:, 1] != index[:, 2]) & (index[:, 0] != index[:, 2])
        index, slot = index[good], slot[good]
        _, once = np.unique(np.sort(index, axis=1), axis=0, return_index=True)
        index, slot = index[np.sort(once)], slot[np.sort(once)]
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(pos[first].tolist(), [], index.tolist())
        used = sorted(set(slot.tolist()))
        for s in used:
            mesh.materials.append(material(MATERIALS[s]))
        mesh.polygons.foreach_set("material_index", np.array([used.index(s) for s in slot], np.int32))
        mesh.polygons.foreach_set("use_smooth", np.ones(len(index), bool))
        loops = first[index.reshape(-1)]
        uv = mesh.uv_layers.new(name="UVMap")
        uv.data.foreach_set("uv", np.stack([att[loops, 3], 1 - att[loops, 4]], 1).astype(np.float32).ravel())
        uv2 = mesh.uv_layers.new(name="Lamp")
        uv2.data.foreach_set("uv", np.stack([att[loops, 5] / 16, np.ones(len(loops))], 1).astype(np.float32).ravel())
        colour = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        colour.data.foreach_set("color", np.concatenate([att[loops, :3], np.ones((len(loops), 1))], 1)
                                .astype(np.float32).ravel())
        mesh.validate()
        mesh.normals_split_custom_set(nor[loops].tolist())
        obj = bpy.data.objects.new(name, mesh)
        obj.location = (origin[0], -origin[2], origin[1])
        bpy.context.scene.collection.objects.link(obj)
        return obj


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    return mat


# ---------------------------------------------------------------- solids

def frame(direction, up=(0, 1, 0)):
    """Rotation whose columns are side, up, direction."""
    d = np.asarray(direction, float)
    d = d / np.linalg.norm(d)
    side = np.cross(np.asarray(up, float), d)
    if np.linalg.norm(side) < 1e-4:
        side = np.cross([1.0, 0, 0], d)
    side /= np.linalg.norm(side)
    return np.stack([side, np.cross(d, side), d], 1)


def euler(x=0.0, y=0.0, z=0.0):
    x, y, z = (math.radians(a) for a in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return ry @ rx @ rz


def box(part, centre, size, look, r=0.01, seg=1, rot=None, warp=None):
    """Rounded box. warp(points in -1..1 box coordinates, points) may bend it before placing."""
    half = np.asarray(size, float) / 2
    r = min(r, half.min() * 0.999)
    quarter = np.linspace(0, math.pi / 2, seg + 1)
    lon = np.concatenate([quarter + k * math.pi / 2 for k in range(4)])
    lat = np.concatenate([quarter - math.pi / 2, quarter])
    lo, la = np.meshgrid(lon, lat, indexing="ij")
    n = np.stack([np.cos(la) * np.cos(lo), np.sin(la), np.cos(la) * np.sin(lo)], -1)
    mid_lon = np.repeat(np.arange(4), seg + 1) * math.pi / 2 + math.pi / 4
    sx, sz = np.sign(np.cos(mid_lon))[:, None], np.sign(np.sin(mid_lon))[:, None]
    sy = np.repeat([-1.0, 1.0], seg + 1)[None, :]
    corner = np.stack(np.broadcast_arrays(sx, sy, sz), -1) * (half - r)
    p = corner + n * r
    p = np.concatenate([p, p[:1]], 0)
    n = np.concatenate([n, n[:1]], 0)
    # Close the poles, which are flat rectangles.
    caps_p, caps_n = [], []
    for j, s in ((0, -1.0), (-1, 1.0)):
        c = np.array([[k, s, m] for k, m in ((1, 1), (-1, 1), (-1, -1), (1, -1))]) * (half - r) + [0, s * r, 0]
        order = [(0, 1, 2), (0, 2, 3)] if s < 0 else [(0, 2, 1), (0, 3, 2)]
        caps_p += [[c[i] for i in o] for o in order]
        caps_n += [[[0, s, 0]] * 3] * 2
    tmp = Part()
    tmp.grid(p, n, look, flip=True)
    tmp.add(caps_p, caps_n, look)
    for i in range(len(tmp.pos)):
        q = tmp.pos[i]
        if warp:
            before = q.copy()
            q = warp(q / half, q.copy())
            if not np.allclose(before, q):
                tmp.nor[i] = renormal(q, tmp.nor[i], before)
        tmp.pos[i] = q
    part.merge(tmp, matrix=(np.eye(3) if rot is None else rot, centre))
    return part


def renormal(tris, normals, before):
    """Tilts normals by the change in face normal that a warp caused."""
    def face(t):
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    out = normals + (face(tris) - face(before))[:, None]
    return out / np.maximum(np.linalg.norm(out, axis=2, keepdims=True), 1e-9)


def tube(part, path, radius, look, sides=8, closed=False, caps=True):
    path = np.asarray(path, float)
    n = len(path)
    radius = np.broadcast_to(np.asarray(radius, float), (n,))
    rings, normals = [], []
    for i in range(n):
        a = path[i - 1] if i > 0 or closed else path[i]
        b = path[(i + 1) % n] if i < n - 1 or closed else path[i]
        f = frame(b - a)
        t = np.linspace(0, 2 * math.pi, sides, endpoint=False)
        nn = np.cos(t)[:, None] * f[:, 0] + np.sin(t)[:, None] * f[:, 1]
        rings.append(path[i] + nn * radius[i])
        normals.append(nn)
    rings, normals = np.array(rings), np.array(normals)
    part.grid(rings, normals, look, wrap_u=closed, wrap_v=True, flip=True)
    if caps and not closed:
        for i, s in ((0, -1), (-1, 1)):
            d = frame(path[1] - path[0] if i == 0 else path[-1] - path[-2])[:, 2] * s
            fan(part, rings[i], path[i], d, look)
    return part


def fan(part, ring, centre, normal, look):
    ring = np.asarray(ring)
    nxt = np.roll(ring, -1, 0)
    tris = np.stack([np.broadcast_to(centre, ring.shape), ring, nxt], 1)
    face = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]).sum(0)
    if face @ np.asarray(normal) < 0:
        tris = tris[:, ::-1]
    return part.add(tris, np.broadcast_to(normal, tris.shape), look)


def revolve(part, profile, look, axis="x", centre=(0, 0, 0), sides=32, flip=False, crease=0.6):
    """Spins (radius, along) points round an axis. Sharp corners get split normals."""
    pr = np.asarray(profile, float)
    t = np.linspace(0, 2 * math.pi, sides, endpoint=False)
    seg = np.diff(pr, axis=0)
    seg = seg / np.maximum(np.linalg.norm(seg, axis=1, keepdims=True), 1e-9)
    normal = np.stack([seg[:, 1], -seg[:, 0]], 1)  # radial, along
    for i in range(len(seg)):
        n0 = n1 = normal[i]
        if i > 0 and normal[i - 1] @ normal[i] > crease:
            n0 = normal[i - 1] + normal[i]
        if i < len(seg) - 1 and normal[i + 1] @ normal[i] > crease:
            n1 = normal[i + 1] + normal[i]
        p = np.zeros((sides, 2, 3))
        n = np.zeros((sides, 2, 3))
        for j, (q, m) in enumerate(((pr[i], n0), (pr[i + 1], n1))):
            m = m / np.linalg.norm(m)
            p[:, j] = place(axis, q[1], q[0] * np.cos(t), q[0] * np.sin(t))
            n[:, j] = place(axis, np.full(sides, m[1]), m[0] * np.cos(t), m[0] * np.sin(t))
        part.grid(p + np.asarray(centre), n * (-1 if flip else 1), look, wrap_u=True, flip=flip)
    return part


def place(axis, along, a, b):
    along = np.broadcast_to(along, np.shape(a))
    if axis == "x":
        return np.stack([along, a, b], -1)
    if axis == "y":
        return np.stack([b, along, a], -1)
    return np.stack([a, b, along], -1)


def prism(part, outline, axis, a, b, look, holes=(), skin=None):
    """A flat plate cut to an outline, with openings, between a and b along an axis. Outlines are (z, y) for x, (x, y) for z
    and (x, z) for y. skin: a Look for the face at b, where it differs from the rest."""
    curves = [np.asarray(c, float) for c in (outline, *holes)]
    verts, edges = [], []
    for c in curves:
        start = len(verts)
        verts += [Vector(p) for p in c]
        edges += [(start + i, start + (i + 1) % len(c)) for i in range(len(c))]
    out = delaunay_2d_cdt(verts, edges, [], 0, 1e-6, False)
    flat = np.array([v[:] for v in out[0]])
    tri = np.array(out[2])
    mid = flat[tri].mean(1)
    keep = inside(curves[0], mid)
    for c in curves[1:]:
        keep &= ~inside(c, mid)
    tri = tri[keep]

    def lift(p, along):
        p = np.asarray(p, float)
        along = np.full(p.shape[:-1], float(along))
        return np.stack({"x": [along, p[..., 1], p[..., 0]], "z": [p[..., 0], p[..., 1], along], "y": [p[..., 0], along, p[..., 1]]}[axis], -1)
    unit = {"x": (1.0, 0, 0), "y": (0, 1.0, 0), "z": (0, 0, 1.0)}[axis]
    for at, sign in ((a, -1.0 if b > a else 1.0), (b, 1.0 if b > a else -1.0)):
        p = lift(flat[tri], at)
        part.add(p, np.broadcast_to(np.array(unit) * sign, p.shape), skin if skin and at == b else look)
    for k, c in enumerate(curves):
        nxt = np.roll(c, -1, 0)
        d = nxt - c
        n = np.stack([d[:, 1], -d[:, 0]], 1) * (1.0 if area(c) > 0 else -1.0) * (1.0 if k == 0 else -1.0)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        q = np.stack([lift(c, a), lift(nxt, a), lift(nxt, b), lift(c, b)], 1)
        normal = np.repeat(lift(n, 0.0)[:, None], 3, 1)
        part.add(q[:, [0, 1, 2]], normal, look)
        part.add(q[:, [0, 2, 3]], normal, look)
    return part


def decal(part, tris, facing, at, look):
    """Flat artwork, (T, 3, 2) or a closed polygon in metres, on a flat side at a point. facing: left, right, front or rear."""
    tris = np.asarray(tris, float)
    if tris.ndim == 2:
        out = delaunay_2d_cdt([Vector(p) for p in tris], [], [list(range(len(tris)))], 1, 1e-6, False)
        tris = np.array([[out[0][i][:] for i in t] for t in out[2]])
    x, y = tris[..., 0], tris[..., 1]
    nil = np.zeros_like(x)
    p, n = {"left": ([nil, y, x], (-1.0, 0, 0)), "right": ([nil, y, -x], (1.0, 0, 0)), "rear": ([x, y, nil], (0, 0, 1.0)), "front": ([-x, y, nil], (0, 0, -1.0))}[facing]
    p = np.stack(p, -1) + np.asarray(at, float)
    return part.add(p, np.broadcast_to(n, p.shape), look)


# Stroke lettering drawn for this game: polylines on a 0..1 cell, corners cut at 45 degrees.
GLYPHS = {
    "A": ["0,0 0,.75 .25,1 .75,1 1,.75 1,0", "0,.42 1,.42"], "B": ["0,0 0,1 .75,1 1,.8 1,.65 .8,.52 0,.52", ".8,.52 1,.38 1,.2 .75,0 0,0"],
    "C": ["1,1 .25,1 0,.75 0,.25 .25,0 1,0"], "D": ["0,0 0,1 .7,1 1,.7 1,.3 .7,0 0,0"], "E": ["1,1 0,1 0,0 1,0", "0,.52 .8,.52"],
    "F": ["1,1 0,1 0,0", "0,.5 .8,.5"], "G": ["1,1 .25,1 0,.75 0,.25 .25,0 1,0 1,.48 .6,.48"], "H": ["0,0 0,1", "1,0 1,1", "0,.5 1,.5"],
    "I": [".5,0 .5,1"], "J": ["1,1 1,.25 .75,0 .25,0 0,.25"], "K": ["0,0 0,1", "1,1 .1,.5 1,0"], "L": ["0,1 0,0 1,0"],
    "M": ["0,0 0,1 .5,.5 1,1 1,0"], "N": ["0,0 0,1 1,0 1,1"], "O": [".25,0 0,.25 0,.75 .25,1 .75,1 1,.75 1,.25 .75,0 .25,0"],
    "P": ["0,0 0,1 .75,1 1,.8 1,.62 .75,.44 0,.44"], "Q": [".25,0 0,.25 0,.75 .25,1 .75,1 1,.75 1,.25 .75,0 .25,0", ".6,.3 1,0"],
    "R": ["0,0 0,1 .75,1 1,.8 1,.65 .75,.48 0,.48", ".5,.48 1,0"], "S": ["1,1 .2,1 0,.8 0,.65 .2,.52 .8,.52 1,.38 1,.2 .8,0 0,0"],
    "T": ["0,1 1,1", ".5,1 .5,0"], "U": ["0,1 0,.25 .25,0 .75,0 1,.25 1,1"], "V": ["0,1 0,.5 .5,0 1,.5 1,1"], "W": ["0,1 0,0 .5,.45 1,0 1,1"],
    "X": ["0,0 1,1", "0,1 1,0"], "Y": ["0,1 .5,.5 1,1", ".5,.5 .5,0"], "Z": ["0,1 1,1 0,0 1,0"],
    "0": [".25,0 0,.25 0,.75 .25,1 .75,1 1,.75 1,.25 .75,0 .25,0"], "1": [".15,.78 .5,1 .5,0"], "2": ["0,.8 .2,1 .8,1 1,.8 1,.6 0,0 1,0"],
    "3": ["0,1 .8,1 1,.82 1,.65 .8,.52 .3,.52", ".8,.52 1,.38 1,.2 .8,0 0,0"], "4": [".75,0 .75,1 0,.3 1,.3"], "5": ["1,1 0,1 0,.56 .75,.56 1,.38 1,.2 .8,0 0,0"],
    "6": ["1,1 .25,1 0,.75 0,.25 .25,0 .75,0 1,.2 1,.36 .75,.54 0,.54"], "7": ["0,1 1,1 .4,0"], "8": [".2,.52 0,.66 0,.84 .2,1 .8,1 1,.84 1,.66 .8,.52 .2,.52 0,.36 0,.16 .2,0 .8,0 1,.16 1,.36 .8,.52"],
    "9": ["0,0 .75,0 1,.25 1,.75 .75,1 .25,1 0,.8 0,.64 .25,.46 1,.46"], "-": [".15,.48 .85,.48"], ".": [".45,.02 .6,.02"],
}


def text_outline(text, size, width=0.62, weight=0.17, gap=0.34):
    """Flat glyph triangles (T, 3, 2), centred on the origin, capitals size metres high."""
    tris, x = [], 0.0
    half = weight / 2
    for char in text:
        if char == " ":
            x += width * 0.75
            continue
        w = 0.0 if char == "I" else 0.35 if char in "1." else width
        for stroke in GLYPHS[char]:
            pts = np.array([[float(q) for q in p.split(",")] for p in stroke.split()])
            pts = (pts - [0.5 if char == "I" else 0, 0]) * [w or 1, 1 - weight] + [x, half]
            n = len(pts)
            left, right = [], []
            for i in range(n):
                a = pts[i] - pts[i - 1] if i else pts[1] - pts[0]
                b = pts[i + 1] - pts[i] if i < n - 1 else a
                a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
                m = np.array([-(a + b)[1], (a + b)[0]])
                m /= max(np.linalg.norm(m), 1e-6)
                k = half / max(abs(m @ [-a[1], a[0]]), 0.5)
                end = -a * half if i == 0 else a * half if i == n - 1 else 0
                left.append(pts[i] + m * k + end)
                right.append(pts[i] - m * k + end)
            for i in range(n - 1):
                tris += [[left[i], right[i], right[i + 1]], [left[i], right[i + 1], left[i + 1]]]
        x += w + gap
    out = np.array(tris)
    out[..., 0] -= (x - gap) / 2
    out[..., 1] -= 0.5
    return out * size


# ---------------------------------------------------------------- body surface

class Ring:
    def __init__(self, zf, zr, w, y, af=0.6, nf=2.6, ar=0.5, nr=2.8, cf=0.0, cr=0.0, r=None, taper=None):
        self.zf, self.zr, self.w, self.keys, self.y = zf, zr, w, y, spline(y)
        self.af, self.nf, self.ar, self.nr = af, nf, ar, nr
        self.cf, self.cr, self.r = cf, cr, r
        self.taper = spline(taper if taper is not None else 1.0)

    def outline(self):
        """Dense plan curve and the arc length at its five breaks."""
        w = self.w

        def quarter(z0, a, n, sign):
            corner = 2 ** (-1 / n)
            q = np.linspace(0, corner, 160)
            x = np.concatenate([q, (1 - np.linspace(corner, 0, 160)[1:] ** n) ** (1 / n)])
            z = np.concatenate([(1 - q ** n) ** (1 / n), np.linspace(corner, 0, 160)[1:]])
            return w * x, z0 + sign * a * z
        fx, fz = quarter(self.zf + self.af, self.af, self.nf, -1)
        rx, rz = quarter(self.zr - self.ar, self.ar, self.nr, 1)
        if fz[-1] >= rz[-1]:
            raise ValueError("ring corners overlap: %.2f %.2f" % (fz[-1], rz[-1]))
        side = np.linspace(fz[-1], rz[-1], 240)[1:-1]
        x = np.concatenate([fx, np.full(len(side), w), rx[::-1]])
        z = np.concatenate([fz, side, rz[::-1]])
        rel = 1 - (x / w) ** 2
        front = np.arange(len(x)) < 400
        y = self.y(z) + rel * np.where(front, self.cf, self.cr)
        x = x * self.taper(z)
        p = np.stack([x, y, z], 1)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        return p, s, s[[0, 159, 318, 318 + 239, 318 + 239 + 159, len(s) - 1]]


class Shell:
    """The evaluated surface plus the views used to draw on it."""
    NU, PER_ROW, PAD = 760, 16, 90

    def __init__(self, rings, reference, crown_front=0.03, crown_rear=0.02, deck=None, sculpt=(), bulge=0.018):
        """rings: list from floor to ridge. deck: index of the ring before the bonnet and boot span."""
        _, _, ref = rings[reference].outline()
        self.breaks = ref / ref[-1]
        u = np.linspace(0, 1, self.NU + 1)
        rows, self.row_of = [], []
        curves = []
        for ring in rings:
            p, s, b = ring.outline()
            at = pchip(self.breaks, b)(u)
            curves.append(np.stack([np.interp(at, s, p[:, i]) for i in range(3)], 1))
        for k, ring in enumerate(rings):
            prev, nxt = curves[k - 1] if k else None, curves[k + 1] if k + 1 < len(curves) else None
            here = curves[k]
            if ring.r is not None and prev is not None:
                rows.append(self._towards(here, prev, ring.r))
            self.row_of.append(len(rows))
            rows.append(here)
            if ring.r is not None and nxt is not None:
                rows.append(self._towards(here, nxt, ring.r))
            if k == deck:
                span = np.linalg.norm(nxt - here, axis=1)
                crown = np.where(u < 0.5, crown_front, crown_rear) * span
                for f in (0.33, 0.67):
                    rows.append(here * (1 - f) + nxt * f + np.stack([0 * u, crown, 0 * u], 1))
            if deck is not None and k == deck + 1:  # glass bows outward
                mid = (here + nxt) / 2
                out = np.gradient(mid[:, [0, 2]], axis=0)
                out = np.stack([-out[:, 1], out[:, 0]], 1) / np.linalg.norm(out, axis=1, keepdims=True)
                out *= np.sign(np.sum(out * (here - nxt)[:, [0, 2]], 1))[:, None]
                rows.append(mid + np.stack([out[:, 0] * bulge, 0 * u, out[:, 1] * bulge], 1))
        c = np.array(rows)
        self.rows = len(c)
        mirrored = c[-2] * [-1, 1, 1]
        c = np.concatenate([2 * c[:1] - c[1:2], c, mirrored[None]])
        t = np.linspace(0, self.rows - 1, (self.rows - 1) * self.PER_ROW + 1)
        i = np.minimum(t.astype(int), self.rows - 2)
        f = (t - i)[:, None, None]
        c0, c1, c2, c3 = c[i], c[i + 1], c[i + 2], c[np.minimum(i + 3, len(c) - 1)]
        p = ((1 - f) ** 3 * c0 + (3 * f ** 3 - 6 * f ** 2 + 4) * c1 + (-3 * f ** 3 + 3 * f ** 2 + 3 * f + 1) * c2 + f ** 3 * c3) / 6
        p = p.transpose(1, 0, 2)  # (u, v, 3)
        p[0, :, 0] = p[-1, :, 0] = 0
        p[:, -1, 0] = 0
        for fn in sculpt:
            p = fn(p)
        self.nv = p.shape[1] - 1
        k = self.PAD
        flip = np.array([-1, 1, 1])
        p = np.concatenate([p[k:0:-1] * flip, p, p[-2:-k - 2:-1] * flip], 0)
        below = p[:, :1] + np.arange(-k, 0)[None, :, None] * np.array([0, 0.008, 0])
        p = np.concatenate([below, p], 1)
        self.p = p
        self.n = self._normals(p)
        lu = np.linalg.norm(np.diff(p[k:-k, k:], axis=0), axis=2).sum(0).max()
        lv = np.linalg.norm(np.diff(p[k:-k, k:], axis=1), axis=2).sum(1).mean()
        self.scale = np.array([lu, lv])
        ref_row = p[:, k + int(self.row_of[reference] * self.PER_ROW)]
        arc = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ref_row, axis=0), axis=1))])
        self.arc = arc - arc[k]
        self.arc_end = self.arc[k + self.NU]

    @staticmethod
    def _towards(a, b, r):
        d = b - a
        length = np.linalg.norm(d, axis=1, keepdims=True)
        return a + d * np.minimum(r / np.maximum(length, 1e-6), 0.4)

    def _normals(self, p):
        a, b, c, d = p[:-1, :-1], p[1:, :-1], p[1:, 1:], p[:-1, 1:]
        face = np.cross(c - a, d - b)
        n = np.zeros_like(p)
        n[:-1, :-1] += face
        n[1:, :-1] += face
        n[1:, 1:] += face
        n[:-1, 1:] += face
        # Mirror across the ridge.
        n[:, -1, 0] = 0
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-12)
        for _ in range(3):  # take the grid's grain out of sharp ridges
            n[:, 1:-1] = (n[:, :-2] + 2 * n[:, 1:-1] + n[:, 2:]) / 4
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-12)
        side = n[self.PAD + self.NU // 2, self.PAD + self.nv // 4]
        return n if side[0] > 0 else -n

    def sample(self, uv, normals=True):
        """Position and normal at scaled (u, v)."""
        g = np.asarray(uv) / self.scale * [self.NU, self.nv] + self.PAD
        g = np.clip(g, 0, np.array(self.p.shape[:2]) - 1.001)
        i = g.astype(int)
        f = g - i
        a = ((1 - f[:, 0]) * (1 - f[:, 1]))[:, None], (f[:, 0] * (1 - f[:, 1]))[:, None], \
            ((1 - f[:, 0]) * f[:, 1])[:, None], (f[:, 0] * f[:, 1])[:, None]

        def mix(t):
            return a[0] * t[i[:, 0], i[:, 1]] + a[1] * t[i[:, 0] + 1, i[:, 1]] \
                + a[2] * t[i[:, 0], i[:, 1] + 1] + a[3] * t[i[:, 0] + 1, i[:, 1] + 1]
        pos = mix(self.p)
        if not normals:
            return pos
        n = mix(self.n)
        return pos, n / np.linalg.norm(n, axis=1, keepdims=True)

    def v_at(self, ring):
        """Scaled v of a ring index, fractions interpolate."""
        k = int(ring)
        row = self.row_of[k]
        if ring > k:
            row += (self.row_of[k + 1] - row) * (ring - k)
        return row / (self.rows - 1) * self.scale[1]

    def unroll(self, points, rear=False):
        """Scaled (u, v) from (metres round from the centreline, ring height[, radius])."""
        out = []
        for p in points:
            s = self.arc_end - p[0] if rear else p[0]
            i = np.interp(s, self.arc, np.arange(len(self.arc))) - self.PAD
            out.append((i / self.NU * self.scale[0], self.v_at(p[1]), *p[2:]))
        return out

    def view(self, name):
        """2D coordinates of every grid point in a view and which points may be used."""
        p, n = self.p, self.n
        u = np.arange(p.shape[0])[:, None] - self.PAD
        v = np.arange(p.shape[1])[None, :] - self.PAD
        deck = int(self.v_at(self.deck_end) / self.scale[1] * self.nv) if hasattr(self, "deck_end") else self.nv
        if name == "side":
            return p[..., [2, 1]], (np.abs(n[..., 0]) > 0.12) & (p[..., 0] > 0.15) & (v < self.nv - 20) | \
                (v < 0) & (u > self.NU * 0.1) & (u < self.NU * 0.9)
        if name == "front":
            return np.stack([np.broadcast_to(self.arc[:, None], p.shape[:2]), p[..., 1]], -1), \
                np.broadcast_to((u < self.NU * 0.45) & (v < deck), p.shape[:2])
        if name == "rear":
            return np.stack([np.broadcast_to(self.arc_end - self.arc[:, None], p.shape[:2]), p[..., 1]], -1), \
                np.broadcast_to((u > self.NU * 0.55) & (v < deck), p.shape[:2])
        if name == "top":
            return p[..., [0, 2]], (n[..., 1] > 0.05) & (v > 0)
        raise KeyError(name)

    def locate(self, points, view, z_range=None):
        """Scaled (u, v) of 2D points drawn in a view."""
        points = np.asarray(points, float)
        if view == "uv":
            return points
        c, mask = self.view(view)
        if z_range:
            mask = mask & (self.p[..., 2] > z_range[0]) & (self.p[..., 2] < z_range[1])
        idx = np.argwhere(mask)
        flat = c[mask]
        out = np.zeros((len(points), 2))
        for k, q in enumerate(points):
            best = idx[np.argmin(np.sum((flat - q) ** 2, 1))].astype(float)
            g = best.copy()
            for _ in range(5):
                i = np.clip(g.astype(int), 1, np.array(c.shape[:2]) - 3)
                f = g - i
                a, b, d, e = c[i[0], i[1]], c[i[0] + 1, i[1]], c[i[0], i[1] + 1], c[i[0] + 1, i[1] + 1]
                here = a * (1 - f[0]) * (1 - f[1]) + b * f[0] * (1 - f[1]) + d * (1 - f[0]) * f[1] + e * f[0] * f[1]
                j = np.stack([(b - a) * (1 - f[1]) + (e - d) * f[1], (d - a) * (1 - f[0]) + (e - b) * f[0]], 1)
                if abs(np.linalg.det(j)) < 1e-10:
                    break
                step = np.linalg.solve(j, q - here)
                g = g + np.clip(step, -2, 2)
                if np.abs(g - best).max() > 6:
                    g = best
                    break
            out[k] = (g - self.PAD) / [self.NU, self.nv] * self.scale
        return out

    def grid_lines(self, size, bend):
        """Sample positions dense where the surface is long or curved."""
        k = self.PAD
        p, n = self.p[k:-k, k:], self.n[k:-k, k:]
        lines = []
        for axis in (0, 1):
            length = np.linalg.norm(np.diff(p, axis=axis), axis=2) / size
            turn = np.arccos(np.clip(np.sum(np.take(n, range(1, n.shape[axis]), axis) * np.take(n, range(n.shape[axis] - 1), axis), 2), -1, 1))
            density = np.percentile(np.hypot(length, np.degrees(turn) / bend), 88, axis=1 - axis)
            total = np.concatenate([[0], np.cumsum(density)])
            count = max(4, int(round(total[-1])))
            at = np.interp(np.linspace(0, total[-1], count + 1), total, np.arange(len(total)))
            lines.append(at / (len(total) - 1) * self.scale[axis])
        return lines


# ---------------------------------------------------------------- sculpting, applied to the raw surface

def flank(p, low=0.60, high=0.78):
    """1 on the car's flanks, 0 on the bonnet, roof and centre."""
    return smooth(low, high, p[..., 0] / p[..., 0].max())


def flare(z, y, arch, amount, band=0.15):
    """Swells the body round a wheel arch."""
    def f(p):
        d = np.hypot(p[..., 2] - z, p[..., 1] - y)
        p[..., 0] += amount * (1 - smooth(arch * 0.9, arch + band, d)) * flank(p)
        return p
    return f


def ridge(line, amount, up=0.05, down=0.12, z0=-9, z1=9, fade=0.35):
    """A sharp character line along the flank: line is (z, y) keys."""
    at = spline(line)

    def f(p):
        d = p[..., 1] - at(p[..., 2])
        t = 1 - (np.sqrt(d * d + 0.012 ** 2) - 0.012) / np.where(d > 0, up, down)
        ends = smooth(z0, z0 + fade, p[..., 2]) * (1 - smooth(z1 - fade, z1, p[..., 2]))
        p[..., 0] += amount * np.clip(t, 0, 1) ** 2 * ends * flank(p)
        return p
    return f


def scoop(z0, z1, y0, y1, amount, fade=0.25):
    """A shallow hollow in the flank."""
    def f(p):
        y, z = p[..., 1], p[..., 2]
        t = np.clip((y - y0) / (y1 - y0), 0, 1)
        p[..., 0] -= amount * np.sin(t * math.pi) ** 1.5 * smooth(z0, z0 + fade, z) * (1 - smooth(z1 - fade, z1, z)) * flank(p)
        return p
    return f


def bonnet_ridge(line, amount, inner=0.10, outer=0.05, z0=-9.0, z1=0.0, fade=0.3):
    """A raised line along the bonnet or boot: line is (z, x) keys."""
    at = spline(line)

    def f(p):
        d = p[..., 0] - at(p[..., 2])
        t = 1 - (np.sqrt(d * d + 0.012 ** 2) - 0.012) / np.where(d > 0, outer, inner)
        ends = smooth(z0, z0 + fade, p[..., 2]) * (1 - smooth(z1 - fade, z1, p[..., 2]))
        top = smooth(0.5, 0.62, p[..., 1])
        p[..., 1] += amount * np.clip(t, 0, 1) ** 2 * ends * top
        return p
    return f


# ---------------------------------------------------------------- cutting and trimming

BLACK = Look("0c0d0e", 0.0, 0.75)
RUBBER = Look("121314", 0.0, 0.6)


def simplify(poly, tolerance):
    """Douglas-Peucker on a closed polygon."""
    def run(a):
        if len(a) < 3:
            return a
        d = a[-1] - a[0]
        length = np.linalg.norm(d)
        off = np.linalg.norm(a - a[0], axis=1) if length < 1e-9 else \
            np.abs(d[0] * (a[:, 1] - a[0, 1]) - d[1] * (a[:, 0] - a[0, 0])) / length
        i = int(np.argmax(off))
        if off[i] < tolerance:
            return a[[0, -1]]
        return np.concatenate([run(a[:i + 1])[:-1], run(a[i:])])
    far = int(np.argmax(np.linalg.norm(poly - poly[0], axis=1)))
    return np.concatenate([run(poly[:far + 1])[:-1], run(np.concatenate([poly[far:], poly[:1]]))[:-1]])


class Body:
    """Collects cuts on a shell and builds the triangulated panels for the half x >= 0."""

    def __init__(self, shell, paint, size=0.10, bend=13.0, simple=False):
        self.shell, self.paint_look, self.size, self.bend, self.simple = shell, paint, size, bend, simple
        self.cuts, self.curves, self.bands = [], [], []
        self.belt = 7
        self.liner = Look("34363a", 0, 0.9)

    def _map(self, poly, view, z_range=None):
        if self.simple and view != "uv":
            poly = simplify(poly, 0.03)
        uv = self.shell.locate(poly, view, z_range)
        self.curves.append(uv)
        return uv

    def hole(self, poly, view="side", floor=None):
        if self.simple:
            return self.tint(poly, view, BLACK)
        self.cuts.append(dict(kind="hole", poly=self._map(poly, view)))

    def panel(self, node, poly, view="side", gap=0.007, under=False, z_range=None, depth=0.022):
        if self.simple:
            return
        self.cuts.append(dict(kind="panel", node=node, outer=self._map(grow(poly, gap / 2), view, z_range),
                              poly=self._map(grow(poly, -gap / 2), view, z_range), under=under, depth=depth))

    def window(self, poly, view="side", node="Glass", frit=0.022, tint="0d1512", depth=0.007, clear=True):
        if self.simple:
            return self.tint(poly, view, Look("0a0f10", 0.2, 0.08))
        self.cuts.append(dict(kind="window", node=node, poly=self._map(poly, view), depth=depth,
                              inner=self._map(grow(poly, -frit), view) if frit else None,
                              look=Look(tint, 0, 0.04, slot=GLASS) if clear else Look("050606", 0.1, 0.1)))

    def recess(self, poly, view, depth, floor=BLACK, wall=BLACK, direction=None, cover=None, z_range=None):
        """A pocket. cover: a Look for a lens flush with the body, put in the Glass node."""
        if self.simple:
            return self.tint(poly, view, cover_far(floor) if cover else floor, z_range)
        self.cuts.append(dict(kind="recess", poly=self._map(poly, view, z_range), depth=depth, floor=floor, wall=wall,
                              direction=direction, cover=cover))

    def tint(self, poly, view, look, z_range=None):
        self.cuts.append(dict(kind="tint", poly=self._map(poly, view, z_range), look=look))

    def crease(self, lines, view="side", step=0.13):
        """Open polylines the mesh must follow, for sculpted ridges. Nothing else lands between first and last."""
        if self.simple:
            return
        mapped = [self.shell.locate(resample(np.asarray(line, float), step, closed=False), view) for line in lines]
        self.curves += [(uv,) for uv in mapped]
        if len(mapped) > 1:
            self.bands.append(np.concatenate([mapped[0], mapped[-1][::-1]]))

    def build(self):
        shell = self.shell
        lu, lv = shell.scale
        us, vs = shell.grid_lines(self.size, self.bend)
        gu, gv = np.meshgrid(us, vs, indexing="ij")
        base = np.stack([gu.ravel(), gv.ravel()], 1)
        edge = (base[:, 0] < 1e-6) | (base[:, 0] > lu - 1e-6) | (base[:, 1] < 1e-6) | (base[:, 1] > lv - 1e-6)
        verts, edges = [], []
        if not self.simple:  # rows that keep the tight sill lip even
            for ring in (0.5, 1.0, 1.35):
                u = np.linspace(-0.01, lu + 0.01, 60)
                self.curves.append((np.stack([u, np.full(60, shell.v_at(ring))], 1),))
        for curve in self.curves:
            closed = not isinstance(curve, tuple)
            c = curve if closed else curve[0]
            start = len(verts)
            verts += c.tolist()
            m = len(c)
            edges += [(start + i, start + (i + 1) % m) for i in range(m if closed else m - 1)]
        if verts:
            cv = np.array(verts)
            metric = self._metric(base)
            keep = np.ones(len(base), bool)
            for i in range(len(base)):
                d = np.hypot((cv[:, 0] - base[i, 0]) * metric[i, 0], (cv[:, 1] - base[i, 1]) * metric[i, 1])
                keep[i] = d.min() > self.size * (0.1 if edge[i] else 0.3)
            for band in self.bands:
                keep &= ~inside(band, base)
            corner = edge & ((base[:, 0] < 1e-6) | (base[:, 0] > lu - 1e-6)) & ((base[:, 1] < 1e-6) | (base[:, 1] > lv - 1e-6))
            base, edge = base[keep | corner], edge[keep | corner]
        start = len(verts)
        verts += base.tolist()
        # Domain border.
        idx = np.arange(len(base)) + start
        for axis, value in ((0, 0.0), (0, lu), (1, 0.0), (1, lv)):
            on = np.abs(base[:, axis] - value) < 1e-6
            order = idx[on][np.argsort(base[on, 1 - axis])]
            edges += list(zip(order[:-1].tolist(), order[1:].tolist()))
        out = delaunay_2d_cdt([Vector(v) for v in verts], edges, [], 0, 1e-5, False)
        uv = np.array([v[:] for v in out[0]])
        tri = np.array(out[2])
        mid = uv[tri].mean(1)
        ok = (mid[:, 0] > 0) & (mid[:, 0] < lu) & (mid[:, 1] > 0) & (mid[:, 1] < lv)
        tri, mid = tri[ok], mid[ok]
        a, b, c = uv[tri[:, 0]], uv[tri[:, 1]], uv[tri[:, 2]]
        cross = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
        tri, mid = tri[np.abs(cross) > 1e-9], mid[np.abs(cross) > 1e-9]
        uv = np.clip(uv, 0, [lu, lv])
        pos, nor = shell.sample(uv)
        # Wind every triangle to face out.
        p = pos[tri]
        face = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        flip = np.sum(face * nor[tri].sum(1), 1) < 0
        tri[flip] = tri[flip][:, ::-1]
        return self._emit(tri, mid, pos, nor)

    def _metric(self, uv):
        """Local metres per unit of u and v."""
        e = 0.01
        at = self.shell.sample(uv, False)
        du = np.linalg.norm(self.shell.sample(uv + [e, 0], False) - at, axis=1) / e
        dv = np.linalg.norm(self.shell.sample(uv + [0, e], False) - at, axis=1) / e
        return np.stack([np.maximum(du, 0.15), np.maximum(dv, 0.15)], 1)

    @staticmethod
    def _inward(normal, toward):
        """Way in from the surface: along the given direction where the surface faces it, else along the normal."""
        if toward is None:
            return -normal
        facing = np.clip(-(normal @ np.asarray(toward)), 0, 1)[..., None]
        return np.asarray(toward) * facing - normal * (1 - facing) * 0.5

    def _emit(self, tri, mid, pos, nor):
        count = len(tri)
        node = np.full(count, "Body", object)
        depth = np.zeros(count)
        look = np.full(count, self.paint_look, object)
        wall = np.full(count, None, object)
        toward = np.full(count, None, object)
        dead = np.zeros(count, bool)
        window = np.zeros(count, bool)
        parts = {}

        def part(name):
            return parts.setdefault(name, Part())
        unders = []
        for cut in self.cuts:
            hit = inside(cut["poly"], mid)
            kind = cut["kind"]
            if kind == "hole":
                dead |= hit
            elif kind == "panel":
                gap = inside(cut["outer"], mid) & ~hit
                depth[gap], look[gap], node[gap] = cut["depth"], BLACK, "Body"
                node[hit] = cut["node"]
                if cut["under"]:
                    unders.append(hit)
            elif kind == "tint":
                paintable = hit & (depth < 0.005) & ~window
                look[paintable] = cut["look"]
            elif kind == "recess":
                depth[hit], look[hit], wall[hit] = cut["depth"], cut["floor"], cut["wall"]
                for i in np.nonzero(hit)[0]:
                    toward[i] = cut["direction"]
                if cut["cover"]:
                    t = tri[hit]
                    part("Glass").add(pos[t] - nor[t] * 0.002, nor[t], cut["cover"])
            elif kind == "window":
                own = hit & ~dead
                depth[own], wall[own], window[own] = cut["depth"], RUBBER, True
                look[own] = Look("060707", 0.1, 0.12)
                clear = own if cut["inner"] is None else own & inside(cut["inner"], mid)
                look[clear] = cut["look"]
                if cut["node"] == "Glass":
                    node[own & (node == "Body")] = "Body"
                    for i in np.nonzero(clear)[0]:
                        node[i] = "Glass"
        # Shallow layer.
        offset = np.zeros((count, 3, 3))
        for i in range(count):
            if depth[i]:
                offset[i] = self._inward(nor[tri[i]], toward[i]) * depth[i]
        top = pos[tri] + offset
        groups = {}
        for i in range(count):
            if not dead[i]:
                groups.setdefault((node[i], id(look[i])), []).append(i)
        looks = {id(x): x for x in look}
        for (name, key), members in groups.items():
            n = nor[tri[members]]
            if looks[key] is not None and any(toward[i] is not None for i in members):
                q = top[members]
                f = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
                f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-9)
                n = np.repeat(f[:, None], 3, 1)
            part(name).add(top[members], n, looks[key])
        for hit in unders:
            t = tri[hit & ~dead & (depth < 0.005)]
            part("Body").add(pos[t] - nor[t] * 0.034, nor[t], Look("08090a", 0, 0.9))
        # Walls where the depth or the part changes.
        owner = {}
        for i in range(count):
            for k in range(3):
                a, b = int(tri[i, k]), int(tri[i, (k + 1) % 3])
                owner.setdefault((min(a, b), max(a, b)), []).append((i, a, b, k))
        for pair in owner.values():
            if len(pair) != 2:
                continue
            (i, a, b, k), (j, c, d, m) = pair
            if dead[i] and dead[j]:
                continue
            if dead[i] or (not dead[j] and depth[i] > depth[j] + 1e-6):
                (i, a, b, k), (j, c, d, m) = (j, c, d, m), (i, a, b, k)
            if not dead[j] and depth[j] <= depth[i] + 1e-6:
                continue
            if window[i] and window[j]:
                continue
            pa, pb = top[i, k], top[i, (k + 1) % 3]
            if dead[j]:
                qa, qb = pa - nor[a] * 0.028, pb - nor[b] * 0.028
            elif window[j]:
                qa, qb = pos[a] - nor[a] * 0.028, pos[b] - nor[b] * 0.028
            elif toward[j] is not None:
                qa, qb = pos[a] + self._inward(nor[a], toward[j]) * depth[j], pos[b] + self._inward(nor[b], toward[j]) * depth[j]
            else:
                qa, qb = pos[a] - nor[a] * depth[j], pos[b] - nor[b] * depth[j]
            flat = np.cross(qa - pa, pb - pa)
            length = np.linalg.norm(flat)
            if length < 1e-10:
                continue
            flat /= length
            na, nb = flat + nor[a] * 0.9, flat + nor[b] * 0.9
            na, nb = na / np.linalg.norm(na), nb / np.linalg.norm(nb)
            w = wall[j] if wall[j] is not None else look[i]
            holder = node[i] if node[i] != "Glass" else "Body"
            part(holder).add([[pa, qa, qb], [pa, qb, pb]], [[na, flat, flat], [na, flat, nb]], w)
        if not self.simple:
            self._line_inside(part, tri, mid, pos, nor, node, dead, window)
        return parts

    def _line_inside(self, part, tri, mid, pos, nor, node, dead, window):
        """Headlining and pillars: the same triangles set inward and facing in."""
        belt = self.shell.v_at(self.belt)
        upper = (mid[:, 1] > belt) & ~dead & ~window
        for mask, inset, look in ((upper, 0.028, self.liner),):
            for name in set(node[mask]):
                t = tri[mask & (node == name)][:, ::-1]
                target = name if name.startswith("Door") else "Interior"
                part(target).add(pos[t] - nor[t] * inset, -nor[t], look)

    # -------------------------------------------------------- things laid on the surface

    def strip(self, part, line, view, width, look, height=0.006, lift=0.0, closed=False, step=0.05, taper=0.0, z_range=None):
        """A raised ribbon along a line drawn in a view."""
        line = np.asarray(line, float)
        line = resample(line, step, closed)
        if self.simple:
            line = simplify(line, 0.01) if closed else line
        pos, nor = self.shell.sample(self.shell.locate(line, view, z_range))
        nxt, prv = np.roll(pos, -1, 0), np.roll(pos, 1, 0)
        if not closed:
            nxt[-1], prv[0] = pos[-1], pos[0]
        along = nxt - prv
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9)
        side = np.cross(nor, along)
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        n = len(pos)
        w = np.full(n, width / 2)
        if taper and not closed:
            t = np.linspace(0, 1, n)
            w = w * np.clip(np.minimum(t, 1 - t) / taper, 0.12, 1)
        shape = [(-1, -0.6, -1.0, 0.1), (-0.72, 0.85, -0.7, 0.7), (0, 1, 0, 1), (0.72, 0.85, 0.7, 0.7), (1, -0.6, 1.0, 0.1)]
        p = np.stack([pos + side * (w * s)[:, None] + nor * (lift + height * h) for s, h, _, _ in shape], 1)
        m = np.stack([side * a + nor * b for _, _, a, b in shape], 1)
        part.grid(p, m / np.linalg.norm(m, axis=2, keepdims=True), look, wrap_u=closed)
        if not closed:
            for i, s in ((0, -1), (-1, 1)):
                part.add([[p[i, 0], p[i, 1], p[i, 2]], [p[i, 0], p[i, 2], p[i, 4]], [p[i, 2], p[i, 3], p[i, 4]]],
                         np.broadcast_to(along[i] * s, (3, 3, 3)), look)
        return part

    def text(self, part, words, centre, size, view, look, reverse=False, lift=0.003, stretch=1.0, shear=0.0):
        """Lettering on the surface. reverse mirrors x, needed where the view's axis runs right to left."""
        if self.simple:
            return part
        flat = text_outline(words, size)
        pts = flat.reshape(-1, 2) * [stretch, 1]
        pts[:, 0] += pts[:, 1] * shear
        if reverse:
            pts[:, 0] *= -1
        uv = self.shell.locate(pts + np.asarray(centre), view)
        pos, nor = self.shell.sample(uv)
        p, n = (pos + nor * lift).reshape(-1, 3, 3), nor.reshape(-1, 3, 3)
        face = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        bad = np.sum(face * n[:, 0], 1) < 0
        p[bad], n[bad] = p[bad][:, ::-1], n[bad][:, ::-1]
        return part.add(p, n, look)

    def at(self, point, view, z_range=None):
        pos, nor = self.shell.sample(self.shell.locate(np.array([point], float), view, z_range))
        return pos[0], nor[0]


def cover_far(floor):
    return Look("b9c2c8", 0.3, 0.15) if floor.lamp == OFF else floor
