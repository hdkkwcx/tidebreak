"""Clothing: fitted CC0 garments cleaned up for the game, plus pieces modelled here."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

from .mesh import Piece
from .mh import Garment
from .people import smoothstep

SYSTEM = "makehuman_system_assets/clothes/"


def bvh(piece):
    tris, ok = piece.triangles()
    return BVHTree.FromPolygons([tuple(v) for v in piece.verts], [tuple(int(i) for i in t) for t in tris[ok]])


def nearest(tree, points):
    """Closest surface point and outward normal for each point."""
    where, normal = np.zeros((len(points), 3)), np.zeros((len(points), 3))
    for i, p in enumerate(points):
        loc, n, _, _ = tree.find_nearest(Vector(p))
        where[i], normal[i] = loc, n
    return where, normal


def nearest_weights(body, points):
    """Bone weights taken from the closest body vertices, blended over a few so cloth stays smooth."""
    skin = body.metres(body.raw)[:13380]
    if not hasattr(body, "_tree"):
        body._tree = KDTree(len(skin))
        for i, v in enumerate(skin):
            body._tree.insert(v, i)
        body._tree.balance()
    out = np.zeros((len(points), body.weights.shape[1]))
    for i, p in enumerate(points):
        for _, j, dist in body._tree.find_n(p, 6):
            out[i] += body.weights[j] / (dist + 0.004)
    return out / out.sum(1, keepdims=True)


def clearance(piece, body_tree, least):
    """Pushes cloth out until it is at least `least` metres (scalar or per vertex) from the skin."""
    for _ in range(2):
        where, normal = nearest(body_tree, piece.verts)
        gap = ((piece.verts - where) * normal).sum(1)
        far = np.linalg.norm(piece.verts - where, axis=1) > 0.08
        push = np.where(far, 0, np.maximum(least - gap, 0))
        push = np.maximum(push, piece.smooth(push, 4))
        piece.verts += normal * push[:, None]
    return piece


def tuck(piece, body_tree, most, mask):
    """Pulls cloth in to at most `most` metres from the skin where mask is 1, so another layer can sit over it."""
    where, normal = nearest(body_tree, piece.verts)
    gap = ((piece.verts - where) * normal).sum(1)
    pull = np.maximum(gap - most, 0) * mask
    piece.verts -= normal * pull[:, None]
    return piece


def hem(piece, thickness=0.005, depth=0.03, body_tree=None):
    """Gives open edges a turned-in hem, so cloth has thickness and no see-through backs at cuffs and collars.

    Edges that already turn in (their cloth faces the skin) are left alone; `body_tree` finds them."""
    c = piece.corners
    directed = np.concatenate([c[:, [0, 1]], c[:, [1, 2]], c[:, [2, 3]], c[:, [3, 0]]])
    face = np.tile(np.arange(len(c)), 4)
    slot = np.repeat(np.arange(4), len(c))
    ok = directed[:, 0] != directed[:, 1]
    directed, face, slot = directed[ok], face[ok], slot[ok]
    key = np.sort(directed, 1)
    _, inverse, count = np.unique(key, axis=0, return_inverse=True, return_counts=True)
    open_edge = count[inverse.reshape(-1)] == 1
    edges, face, slot = directed[open_edge], face[open_edge], slot[open_edge]
    normals = piece.compute_normals(weld=False)
    if body_tree is not None and len(edges):
        rim = np.unique(edges)
        _, skin = nearest(body_tree, piece.verts[rim])
        faces_out = np.zeros(len(piece.verts), bool)
        faces_out[rim] = (normals[rim] * skin).sum(1) > 0.1
        good = faces_out[edges].all(1)
        edges, face, slot = edges[good], face[good], slot[good]
    if not len(edges):
        return piece
    rim = np.unique(edges)
    # The direction back into the cloth, away from the opening.
    centre = piece.verts[c].mean(1)
    into, hits = np.zeros((len(piece.verts), 3)), np.zeros(len(piece.verts))
    for k in range(2):
        np.add.at(into, edges[:, k], centre[face] - piece.verts[edges].mean(1))
        np.add.at(hits, edges[:, k], 1)
    into = into[rim] / np.maximum(np.linalg.norm(into[rim], axis=1, keepdims=True), 1e-9)
    n = piece.smooth(normals, 2)[rim]
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    into -= n * (into * n).sum(1, keepdims=True)
    into /= np.maximum(np.linalg.norm(into, axis=1, keepdims=True), 1e-9)
    base = len(piece.verts)
    first = np.full(base, -1)
    first[rim] = np.arange(len(rim))
    ring1 = piece.verts[rim] - n * thickness
    # Follow the cloth itself back from the edge. A straight line would leave it on curved cuffs and narrow straps.
    where, facing = nearest(bvh(piece), ring1 + into * depth)
    facing *= np.sign((facing * n).sum(1, keepdims=True) + 1e-9)
    ring2 = where - facing * thickness * 1.3
    a, b = edges[:, 0], edges[:, 1]
    uva, uvb = piece.uv[face, slot], piece.uv[face, (slot + 1) % 4]
    # A triangle stored as a quad repeats a corner; take the uv of the matching vertex instead.
    for i in range(len(edges)):
        row = c[face[i]]
        uvb[i] = piece.uv[face[i], int(np.where(row == b[i])[0][0])]
    r1a, r1b = base + first[a], base + first[b]
    r2a, r2b = r1a + len(rim), r1b + len(rim)
    faces = np.concatenate([np.stack([b, a, r1a, r1b], 1), np.stack([r1b, r1a, r2a, r2b], 1)])
    uv = np.stack([uvb, uva, uva, uvb], 1)
    out = Piece(np.concatenate([piece.verts, ring1, ring2]), np.concatenate([c, faces]), np.concatenate([piece.uv, uv, uv]),
                np.concatenate([piece.weights, piece.weights[rim], piece.weights[rim]]),
                None if piece.colour is None else np.concatenate([piece.colour, piece.colour[rim], piece.colour[rim]]))
    # Keep the outer cloth's shading as it was; only the new rings get their own normals.
    fresh = np.zeros((len(out.verts), 3))
    fresh[:base] = piece.compute_normals()
    fresh[base:base + len(rim)] = -into * 0.8 - n * 0.6
    fresh[base + len(rim):] = -n
    out.normals = fresh / np.maximum(np.linalg.norm(fresh, axis=1, keepdims=True), 1e-9)
    return out


def even_rim(piece, rounds=10):
    """Straightens the stepped edge left by cutting a piece along its faces."""
    e, count = piece.edges()
    e = e[count == 1]
    degree = np.bincount(e.ravel(), minlength=len(piece.verts))
    rim = degree == 2
    for _ in range(rounds):
        total = np.zeros_like(piece.verts)
        np.add.at(total, e[:, 0], piece.verts[e[:, 1]])
        np.add.at(total, e[:, 1], piece.verts[e[:, 0]])
        piece.verts[rim] = piece.verts[rim] * 0.4 + total[rim] / 2 * 0.6
    return piece


def above_hem(piece, height, room=0.012):
    """Lifts cloth that sags below the lower open edge, which would otherwise fold over it in points."""
    e, count = piece.edges()
    rim = np.unique(e[count == 1])
    rim = rim[piece.verts[rim, 1] < height]
    rest = np.setdiff1d(np.arange(len(piece.verts)), rim)
    gap = np.linalg.norm(piece.verts[rest][:, None, [0, 2]] - piece.verts[rim][None][:, :, [0, 2]], axis=2)
    floor = piece.verts[rim[gap.argmin(1)], 1] + room
    near = piece.verts[rest, 1] < floor
    piece.verts[rest[near], 1] = floor[near]
    return piece


def press_under(piece, cover, body_tree, gap=0.006, skin=0.003):
    """Presses cloth in beneath a finished over-layer, but never into the skin."""
    where, normal = nearest(cover, piece.verts)
    off = piece.verts - where
    height = (off * normal).sum(1)
    beside = np.linalg.norm(off - normal * height[:, None], axis=1)
    push = np.where((beside < 0.012) & (np.abs(height) < 0.04), np.maximum(height + gap, 0), 0)
    push = np.maximum(push, piece.smooth(push, 3))
    at, out = nearest(body_tree, piece.verts)
    room = np.maximum(((piece.verts - at) * out).sum(1) - skin, 0)
    piece.verts -= out * np.minimum(push, room)[:, None]
    piece.normals = None
    return piece


def drop_covered(piece, cover, inside=0.02):
    """Removes the faces that lie under an over-layer, further than `inside` from its edge."""
    e, count = cover.edges()
    rim = cover.verts[np.unique(e[count == 1])]
    where, normal = nearest(bvh(cover), piece.verts)
    height = ((piece.verts - where) * normal).sum(1)
    beside = np.linalg.norm(piece.verts - where - normal * height[:, None], axis=1)
    edge = np.linalg.norm(where[:, None] - rim[None], axis=2).min(1)
    covered = (beside < 0.006) & (np.abs(height) < 0.05) & (edge > inside)
    return piece.keep_faces(~covered[piece.corners].all(1))


class Wardrobe:
    """Loads each source garment once and fits it to any body."""

    def __init__(self, data):
        self.data, self.cache = data, {}

    def source(self, relative):
        if relative not in self.cache:
            self.cache[relative] = Garment(self.data, relative)
        return self.cache[relative]

    def fit(self, body, relative, raw=None):
        g = self.source(relative)
        p = Piece(body.metres(g.fit(body.raw if raw is None else raw)), g.obj.faces, g.obj.uvs[g.obj.face_uvs], g.bone_weights(body.weights))
        total = p.weights.sum(1)
        bad = total < 0.5  # points that hang off helper geometry without weights
        if bad.any():
            p.weights[bad] = nearest_weights(body, p.verts[bad])
        return p


def select(piece, test):
    """Keeps shells for which test(centre, low, high, uv_centre) is true."""
    label = piece.shells()
    keep = np.zeros(len(piece.verts), bool)
    for s in np.unique(label):
        m = label == s
        v = piece.verts[m]
        faces = m[piece.corners[:, 0]]
        if not faces.any():
            continue
        if test(v.mean(0), v.min(0), v.max(0), piece.uv[faces].reshape(-1, 2).mean(0)):
            keep |= m
    return piece.keep_faces(keep[piece.corners[:, 0]])


def paint(piece, b=0.0, c=0.0):
    """Sets region colours: b and c blend towards the second and third garment colour."""
    piece.colour = np.zeros((len(piece.verts), 4))
    piece.colour[:, 0], piece.colour[:, 1], piece.colour[:, 3] = b, c, 1
    return piece


def skirt_weights(piece, body):
    """Lets both thighs share a skirt, so it swings with the stride and never splits down the middle."""
    v, w = piece.verts, np.zeros_like(piece.weights)
    hip, knee = body.pos["thigh_l"][1], body.pos["calf_l"][1]
    down = np.clip((hip + 0.02 - v[:, 1]) / (hip - knee), 0, 2)
    leg = np.clip(down * 1.1, 0, 0.92)
    left = smoothstep(-0.13, 0.13, v[:, 0])
    calf = np.clip(down - 1.0, 0, 1) * 0.35
    ix = body.index
    w[:, ix["pelvis"]] = 1 - leg
    for s, share in (("l", left), ("r", 1 - left)):
        w[:, ix[f"thigh_{s}"]] = leg * share * (1 - calf)
        w[:, ix[f"calf_{s}"]] = leg * share * calf
    piece.weights = w
    return piece


# ---- Pieces modelled here ----------------------------------------------------------------------------------------

def grid(rows, uv_scale=(1.0, 1.0), closed=True):
    """A quad surface from a (rows, columns, 3) array of points. Closed surfaces wrap around the columns."""
    rows = np.asarray(rows, float)
    r, c = rows.shape[:2]
    if closed:
        rows = np.concatenate([rows, rows[:, :1]], 1)
        c += 1
    i = np.arange(r * c).reshape(r, c)
    corners = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    u, v = np.meshgrid(np.linspace(0, uv_scale[0], c), np.linspace(0, uv_scale[1], r))
    uv = np.stack([u, v], -1).reshape(-1, 2)
    return Piece(rows.reshape(-1, 3), corners, uv[corners], np.zeros((r * c, 1)))


def rigid(piece, body, bone):
    piece.weights = np.zeros((len(piece.verts), len(body.bones)))
    piece.weights[:, body.index[bone]] = 1
    return piece


def face_outward(piece, centre):
    """Flips winding if most faces look towards the centre."""
    v = piece.verts
    c = piece.corners
    n = np.cross(v[c[:, 1]] - v[c[:, 0]], v[c[:, 2]] - v[c[:, 0]])
    if ((v[c].mean(1) - centre) * n).sum() < 0:
        piece.corners, piece.uv = c[:, ::-1], piece.uv[:, ::-1]
    return piece


def box(body, bone, centre, axes, size, bevel=0.2, uv=3.0):
    """A soft-edged box (superellipsoid), for pouches, buckles and knots. axes are columns: right, up, out."""
    a = np.linspace(-np.pi / 2, np.pi / 2, 9)
    b = np.linspace(0, 2 * np.pi, 20, endpoint=False)
    power = lambda x: np.sign(x) * np.abs(x) ** bevel
    pts = np.stack([np.outer(power(np.cos(a)), power(np.cos(b))), np.outer(power(np.sin(a)), np.ones_like(b)),
                    np.outer(power(np.cos(a)), power(np.sin(b)))], -1)
    pts = pts * (np.asarray(size) / 2) @ np.asarray(axes).T + centre
    p = grid(pts, (size[0] * uv * 4, size[1] * uv))
    return face_outward(rigid(p, body, bone), np.asarray(centre))


def skull_radius(body, tree, rise, turn, centre):
    hit = tree.ray_cast(Vector(centre + 0.5 * _direction(rise, turn)), Vector(-_direction(rise, turn)))
    return np.linalg.norm(np.array(hit[0]) - centre) if hit[0] else 0.1


def _direction(rise, turn):
    return np.array([np.cos(rise) * np.sin(turn), np.sin(rise), np.cos(rise) * np.cos(turn)])


class Skull:
    """A smooth, ear-free measure of the head, used to size hats."""

    def __init__(self, body, head):
        tree = bvh(head)
        self.body, self.centre = body, body.head_centre
        self.columns = 32
        self.turn = np.linspace(0, 2 * np.pi, self.columns, endpoint=False)
        self.rise = np.radians([-15, 0, 12, 24, 36, 48, 60, 72, 83])
        table = np.array([[skull_radius(body, tree, r, t, self.centre) for t in self.turn] for r in self.rise])
        for i in range(len(table)):  # low harmonics only: drops ears and noise
            f = np.fft.rfft(table[i])
            f[4:] = 0
            table[i] = np.fft.irfft(f, self.columns)
        self.table = table

    def ring(self, height, tilt, room, spread=1.0):
        """Points around the head. height is metres above the centre at the ears, tilt raises the front."""
        out = []
        for j, t in enumerate(self.turn):
            y = height + tilt * np.cos(t)
            lo, hi = np.radians(-15), np.radians(88)
            for _ in range(18):
                mid = (lo + hi) / 2
                r = np.interp(mid, self.rise, self.table[:, j]) + room
                if r * np.sin(mid) < y:
                    lo = mid
                else:
                    hi = mid
            r = np.interp(mid, self.rise, self.table[:, j]) + room
            d = _direction(mid, t) * r
            d[[0, 2]] *= spread
            d[1] = y
            out.append(self.centre + d)
        return np.array(out)

    def dome(self, base, tilt, room, top, rows=9, puff=0.0, flat=1.0):
        """A crown rising from a ring at `base` to `top` metres above the centre."""
        first = self.ring(base, tilt, room)
        apex = self.centre + [0, top, -0.012]
        out = []
        for k in range(rows):
            a = k / (rows - 1) * np.pi / 2
            side, up = np.cos(a) ** flat, np.sin(a)
            level = first.copy()
            level[:, [0, 2]] = apex[[0, 2]] + (first[:, [0, 2]] - apex[[0, 2]]) * (side + puff * np.sin(2 * a))
            level[:, 1] = first[:, 1] + (apex[1] - first[:, 1]) * up
            out.append(level)
        return np.array(out)


HAT_LINE = (0.018, 0.034)  # height at the ears and forward tilt shared by all hats and by hair clipping


def hat_height(body, points):
    """Metres above the plane where hats sit. Hair above it is hidden while a hat is worn."""
    d = points - (body.head_centre)
    return d[:, 1] - (HAT_LINE[0] + HAT_LINE[1] * np.clip(d[:, 2] / 0.095, -1.2, 1.2))


def _hat(body, skull, parts):
    """parts: (piece, second colour, third colour)."""
    done = []
    for p, b, c in parts:
        rigid(p, body, "Head")
        done.append(paint(p, b, c))
    return Piece.join(done)


def _peak(skull, base, tilt, room, length, half, droop, rise=0.0, thick=0.004):
    """A cap peak reaching forward from the front of the base ring."""
    ring = skull.ring(base, tilt, room)
    turn = np.where(skull.turn > np.pi, skull.turn - 2 * np.pi, skull.turn)
    angles = np.linspace(-half, half, 15)
    order = np.argsort(turn)
    edge = np.stack([np.interp(angles, turn[order], ring[order, k]) for k in range(3)], 1)
    rows = []
    for k in np.linspace(0, 1, 6):
        reach = length * np.cos(angles / half * np.pi / 2) ** 0.55 * k
        level = edge.copy()
        level[:, 2] += reach
        level[:, 1] += rise * k - droop * k ** 1.6 - 0.018 * (angles / half) ** 2 * k
        rows.append(level)
    rows = np.array(rows)
    under = rows[::-1] - [0, thick, 0]
    p = grid(np.concatenate([rows, under]), (0.6, 0.4), closed=False)
    c = p.verts[p.corners]
    if np.cross(c[:7, 1] - c[:7, 0], c[:7, 2] - c[:7, 0])[:, 1].mean() < 0:
        p.corners, p.uv = p.corners[:, ::-1], p.uv[:, ::-1]
    return p


def _inside(rows, thickness):
    """Adds an inner wall below a crown's first row, so looking up under a hat shows lining."""
    first = rows[0]
    middle = first.mean(0)
    inner = middle + (first - middle) * (1 - thickness / 0.09)
    up = inner + [0, 0.03, 0]
    return np.concatenate([up[None], inner[None], rows])


def cap(body, skull):
    crown = skull.dome(HAT_LINE[0], HAT_LINE[1], 0.010, 0.123, puff=0.055, flat=0.86)
    crown = face_outward(grid(_inside(crown, 0.004), (1.2, 0.6)), skull.centre)
    button = box(body, "Head", skull.centre + [0, 0.124, -0.012], np.eye(3), (0.014, 0.008, 0.014), 0.9)
    return _hat(body, skull, [(crown, 0, 0), (_peak(skull, HAT_LINE[0] + 0.001, HAT_LINE[1], 0.010, 0.072, 1.0, 0.012), 1, 0), (button, 1, 0)])


def beanie(body, skull):
    rows = skull.dome(HAT_LINE[0] + 0.03, HAT_LINE[1], 0.012, 0.142, puff=0.06, flat=0.8)
    lift = np.sin(np.linspace(0, np.pi, rows.shape[1]))[None, :] * np.linspace(0, 1, len(rows))[:, None] ** 2
    rows[:, :, 2] -= 0.018 * lift
    crown = face_outward(grid(rows, (5, 2.4)), skull.centre)
    cuff = np.array([skull.ring(HAT_LINE[0] + h, HAT_LINE[1], r) for h, r in
                     ((0.03, 0.008), (-0.008, 0.008), (-0.012, 0.012), (-0.008, 0.017), (0.015, 0.019), (0.036, 0.018), (0.042, 0.013))])
    return _hat(body, skull, [(crown, 0, 0), (face_outward(grid(cuff, (5, 0.8)), skull.centre), 0, 0)])


def hard_hat(body, skull):
    base = HAT_LINE[0] + 0.012
    rows = skull.dome(base, HAT_LINE[1], 0.022, 0.150, rows=10, flat=0.72)
    ridge = np.exp(-(np.sin(skull.turn) / 0.16) ** 2)
    for k in range(len(rows)):
        rows[k, :, 1] += 0.007 * ridge * np.sin(k / (len(rows) - 1) * np.pi) ** 0.5
    shell = face_outward(grid(_inside(rows, 0.006), (0.5, 0.3)), skull.centre)
    front = np.clip(np.cos(skull.turn), 0, 1) ** 2
    rim = []
    for out, down in ((0.022, 0.0), (0.034, -0.004), (0.033, -0.009), (0.018, -0.006)):
        r = skull.ring(base + down, HAT_LINE[1], out)
        r[:, 2] += front * (out - 0.02) * 2.2
        rim.append(r)
    return _hat(body, skull, [(shell, 0, 0), (face_outward(grid(np.array(rim), (0.5, 0.1)), skull.centre), 0, 0)])


def constable_cap(body, skull):
    """Port Maren constabulary cap: soft drum crown, contrast band, short peak and a small wave-shaped plate."""
    band = np.array([skull.ring(HAT_LINE[0] + h, HAT_LINE[1], r) for h, r in ((0.028, 0.004), (-0.002, 0.004), (-0.002, 0.012), (0.034, 0.014))])
    ring = skull.ring(HAT_LINE[0] + 0.034, HAT_LINE[1], 0.013)
    middle = ring.mean(0)
    rows = []
    for size, up in ((1.0, 0.0), (1.08, 0.015), (1.14, 0.033), (1.145, 0.045), (1.06, 0.056), (0.72, 0.063), (0.3, 0.066), (0.01, 0.066)):
        level = middle + (ring - middle) * size
        level[:, 1] = ring[:, 1].mean() + (ring[:, 1] - ring[:, 1].mean() + 0.012 * np.cos(skull.turn) * min(up / 0.04, 1)) * min(size, 1) + up
        rows.append(level)
    front = skull.ring(HAT_LINE[0] + 0.018, HAT_LINE[1], 0.016)[0]
    plate = box(body, "Head", front, np.eye(3), (0.034, 0.024, 0.006), 0.6)
    return _hat(body, skull, [(face_outward(grid(np.array(rows), (1.0, 0.5)), skull.centre), 0, 0), (face_outward(grid(band, (1.2, 0.2)), skull.centre), 1, 0),
                              (_peak(skull, HAT_LINE[0] + 0.001, HAT_LINE[1], 0.012, 0.05, 0.95, 0.013), 1, 0), (plate, 0, 1)])


def vest(body, tee, body_tree, out, cut):
    """A sleeveless over-vest grown from a fitted shirt. `cut` opens the neckline."""
    p = tee.copy()
    p.normals = None
    arm = sum(p.weights[:, body.index[f"{b}_{s}"]] for b in ("upperarm", "lowerarm") for s in "lr")
    centre = p.verts[p.corners].mean(1)
    neck = body.neck
    round_neck = np.hypot(centre[:, 0], (centre[:, 2] - neck[2])) < cut
    vee = (centre[:, 2] > neck[2]) & (np.abs(centre[:, 0]) < np.clip((centre[:, 1] - (neck[1] - 0.22)) * 0.36, 0, 1))
    keep = (arm[p.corners].mean(1) < 0.55) & ~(round_neck & (centre[:, 1] > neck[1] - 0.08)) & ~vee
    keep &= centre[:, 1] > p.verts[:, 1].min() + 0.022  # drop the shirt's own turned-in hem, leaving a clean edge to even out
    p = even_rim(p.keep_faces(keep), 14)
    p.verts = p.smooth(p.verts, 6, 0.5)
    e, count = p.edges()
    edge = np.zeros(len(p.verts))
    edge[e[count == 1].ravel()] = 1
    lie = 1 - 0.7 * np.clip(p.smooth(edge, 3) * 1.6, 0, 1)  # edges lie close to the shirt instead of standing up
    lie *= 1 - 0.45 * np.clip((p.verts[:, 1] - (neck[1] - 0.15)) / 0.08, 0, 1)  # and so do the shoulder straps
    p.verts += p.compute_normals() * (out * lie)[:, None]
    clearance(p, body_tree, (out + 0.006) * lie)
    p.verts = p.smooth(p.verts, 2, 0.4)
    even_rim(p, 16)
    p.weights = p.smooth(p.weights, 4)
    return paint(p)


def collar(body, body_tree, head):
    """A buttoned shirt collar built around the neck: a stand, and a leaf folded over it that ends in two points."""
    neck = body.neck
    skins = [body_tree, bvh(head)]
    count = 96
    turn = np.linspace(0, 2 * np.pi, count, endpoint=False)  # 0 is the front
    out = np.stack([np.sin(turn), np.zeros(count), np.cos(turn)], 1)
    back = (1 - np.cos(turn)) / 2
    base = neck[1] - 0.026 + 0.036 * back

    def ring(height):
        reach = np.zeros(count)
        for i in range(count):
            for tree in skins:
                start = np.array([0, height[i], neck[2]]) + out[i] * 0.10
                hit = tree.ray_cast(Vector(start), Vector(-out[i]))
                if hit[0] is not None:
                    reach[i] = max(reach[i], 0.10 - hit[3])
        for _ in range(60):  # bridges hollows, as a stiff band does
            reach = np.maximum(reach, (np.roll(reach, 1) + np.roll(reach, -1)) / 2 * 0.9995)
        for _ in range(6):
            reach = reach * 0.5 + (np.roll(reach, 1) + np.roll(reach, -1)) / 4
        return reach

    tall = 0.034
    top = ring(base + tall) + 0.007
    low = np.minimum(np.maximum(ring(base + tall * 0.5) + 0.007, top), top + 0.010)
    at = lambda reach, height: np.stack([out[:, 0] * reach, height, neck[2] + out[:, 2] * reach], 1)
    stand = grid([at(low + 0.001, base - 0.012), at(low, base + tall * 0.4), at(top, base + tall), at(top - 0.003, base + tall),
                  at(top - 0.003, base + tall * 0.4)], (1, 1))
    # The leaf: columns run from one point round the back to the other.
    columns, rows = 72, 9
    across = np.linspace(0, 1, columns)
    leaf = []
    for r in range(rows):
        down = r / (rows - 1)
        opening = np.radians(3 + 27 * down)
        a = opening + (2 * np.pi - 2 * opening) * across
        away = np.minimum(a, 2 * np.pi - a)
        drop = 0.040 + 0.030 * np.exp(-((away - opening) / 0.45) ** 2)
        wrap = lambda values: np.interp(a, np.append(turn, 2 * np.pi), np.append(values, values[0]))
        fold = np.sin(min(down * 5, 1) * np.pi / 2)
        reach = wrap(top) + 0.0045 * fold + 0.022 * down
        height = wrap(base) + tall + 0.0025 * np.sin(min(down * 5, 1) * np.pi) - drop * down
        leaf.append(np.stack([np.sin(a) * reach, height, neck[2] + np.cos(a) * reach], 1))
    leaf = np.array(leaf)
    # Lift it off the shoulders, up and outwards there and straight out over the chest. Pushing along the skin's normals
    # crumples it in the crook of the neck.
    lift = leaf - [0, 0, neck[2]]
    lift[:, :, 1] = 0
    lift /= np.linalg.norm(lift, axis=2, keepdims=True)
    lift[:, :, 1] = 2.0 * smoothstep(0.75, 0.2, lift[:, :, 2])
    lift /= np.linalg.norm(lift, axis=2, keepdims=True)
    need = np.zeros(leaf.shape[:2])
    for r, c in np.ndindex(need.shape):
        while need[r, c] < 0.05:
            p = leaf[r, c] + lift[r, c] * need[r, c]
            where, normal, _, far = body_tree.find_nearest(Vector(p))
            if far >= 0.0165 and np.dot(p - np.array(where), np.array(normal)) > 0:
                break
            need[r, c] += 0.001
    need[need >= 0.05] = 0  # over the open pit of the neck there is nothing to clear
    need[0] = 0
    need = np.maximum.accumulate(need, 0)
    for _ in range(12):
        near = np.pad(need, ((0, 0), (1, 1)), mode="edge")
        need = np.maximum(need, (near[:, :-2] + near[:, 2:]) / 2 * 0.98)
    for _ in range(6):
        near = np.pad(need, ((0, 0), (1, 1)), mode="edge")
        need = need * 0.5 + (near[:, :-2] + near[:, 2:]) / 4
    leaf = grid(leaf + lift * need[:, :, None], (1, 1), closed=False)
    pieces = []
    for p in (stand, leaf):
        face_outward(p, np.array([0, neck[1] - 0.02, neck[2]]))
        p.weights = nearest_weights(body, p.verts)
        p.weights = p.smooth(p.weights, 8)
        pieces.append(paint(p))
    pieces[1] = hem(pieces[1], 0.0025, 0.012)
    return Piece.join(pieces)


def strap(body, surface, plane_point, plane_normal, half_width, lift, thickness=0.004, count=72, closed=True, span=None):
    """A band wrapped around the clothed torso where a plane cuts it. Weighted like the cloth beneath."""
    n = np.asarray(plane_normal, float)
    n /= np.linalg.norm(n)
    u = np.cross(n, [0, 0, 1.0])
    u /= np.linalg.norm(u)
    v = np.cross(n, u)
    angles = np.linspace(0, 2 * np.pi, count, endpoint=False) if span is None else np.linspace(*span, count)
    path, outward = [], []
    for a in angles:
        d = np.cos(a) * u + np.sin(a) * v
        hit = surface.ray_cast(Vector(plane_point + d * 0.8), Vector(-d))
        reach = np.linalg.norm(np.array(hit[0]) - plane_point) if hit[0] else 0.15
        path.append(reach)
        outward.append(d)
    reach, outward = np.array(path), np.array(outward)
    if closed:  # bridges hollows the way webbing does
        for _ in range(30):
            reach = np.maximum(reach, (np.roll(reach, 1) + np.roll(reach, -1)) / 2 * 0.9995)
    line = plane_point + outward * (reach + lift)[:, None]
    rows = [line + n * half_width, line + n * half_width + outward * thickness, line - n * half_width + outward * thickness, line - n * half_width]
    p = grid(np.array(rows), (12, 0.3), closed=closed)
    face_outward(p, np.asarray(plane_point))
    p.weights = nearest_weights(body, p.verts)
    p.weights = p.smooth(p.weights, 6)
    return p, line, outward


def tube(points, radius, sides=10, uv=(4, 1)):
    """A tube along a path; radius may vary per point. Ends are closed."""
    points = np.asarray(points, float)
    radius = np.broadcast_to(radius, len(points))
    tangent = np.gradient(points, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
    up = np.array([0, 1.0, 0]) if abs(tangent[0, 1]) < 0.9 else np.array([1.0, 0, 0])
    rows = []
    turn = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    for p, t, r in zip(points, tangent, radius):
        side = np.cross(t, up)
        side /= np.linalg.norm(side)
        up = np.cross(side, t)
        rows.append(p + r * (np.outer(np.cos(turn), side) + np.outer(np.sin(turn), up)))
    rows = [np.repeat(points[:1], sides, 0)] + rows + [np.repeat(points[-1:], sides, 0)]
    g = grid(np.array(rows), uv)
    c = g.verts[g.corners]
    mid = np.repeat(points, 1, 0)[len(points) // 2]
    k = len(points) // 2 * sides
    quad = c[k:k + sides]
    normal = np.cross(quad[:, 1] - quad[:, 0], quad[:, 2] - quad[:, 0])
    if ((quad.mean(1) - quad.mean((0, 1))) * normal).sum() < 0:
        g.corners, g.uv = g.corners[:, ::-1], g.uv[:, ::-1]
    return g
