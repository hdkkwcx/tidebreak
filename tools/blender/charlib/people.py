"""Who the characters are: body recipes, face variation, and the visible skin pieces of each body."""
import numpy as np

from . import mh, rig
from .mesh import Piece

EVEN = {"african": 1 / 3, "asian": 1 / 3, "caucasian": 1 / 3}

# Every body is an adult. gender: 0 female, 1 male. muscle, weight and cup run 0 to 1 with 0.5 as average; tall is metres.
BODIES = {
    "m_slim": dict(gender=1, age=26, muscle=0.48, weight=0.36, tall=1.82),
    "m_average": dict(gender=1, age=36, muscle=0.56, weight=0.52, tall=1.77),
    "m_broad": dict(gender=1, age=32, muscle=0.86, weight=0.62, tall=1.85),
    "m_heavy": dict(gender=1, age=48, muscle=0.50, weight=0.90, tall=1.76),
    "m_old": dict(gender=1, age=70, muscle=0.40, weight=0.46, tall=1.71),
    "f_slim": dict(gender=0, age=26, muscle=0.48, weight=0.40, tall=1.69, cup=0.35),
    "f_average": dict(gender=0, age=37, muscle=0.52, weight=0.53, tall=1.65, cup=0.45),
    "f_sturdy": dict(gender=0, age=42, muscle=0.72, weight=0.66, tall=1.70, cup=0.45),
    "f_heavy": dict(gender=0, age=50, muscle=0.45, weight=0.86, tall=1.63, cup=0.55),
    "f_old": dict(gender=0, age=69, muscle=0.40, weight=0.50, tall=1.58, cup=0.45),
    "ines": dict(gender=0, age=35, muscle=0.74, weight=0.50, tall=1.73, cup=0.35),
}

# Ancestry mixes. Each body gets one head from every row, so no body type is tied to an origin.
HEADS = [
    {"african": 0.92, "asian": 0.0, "caucasian": 0.08},
    {"african": 0.05, "asian": 0.9, "caucasian": 0.05},
    {"african": 0.05, "asian": 0.05, "caucasian": 0.9},
    {"african": 0.4, "asian": 0.35, "caucasian": 0.25},
]

# (stem, negative, positive, largest amount) for random faces.
SLIDERS = [
    ("nose/nose-hump", "decr", "incr", 0.45), ("nose/nose-scale-horiz", "decr", "incr", 0.45),
    ("nose/nose-scale-vert", "decr", "incr", 0.4), ("nose/nose-scale-depth", "decr", "incr", 0.4),
    ("nose/nose-point", "down", "up", 0.45), ("nose/nose-width2", "decr", "incr", 0.4),
    ("nose/nose-volume", "decr", "incr", 0.35), ("mouth/mouth-scale-horiz", "decr", "incr", 0.45),
    ("mouth/mouth-lowerlip-volume", "decr", "incr", 0.4), ("mouth/mouth-upperlip-volume", "decr", "incr", 0.4),
    ("mouth/mouth-angles", "down", "up", 0.3), ("mouth/mouth-trans", "down", "up", 0.25),
    ("chin/chin-width", "decr", "incr", 0.55), ("chin/chin-height", "decr", "incr", 0.4),
    ("chin/chin-prominent", "decr", "incr", 0.45), ("chin/chin-bones", "decr", "incr", 0.5),
    ("cheek/l-cheek-bones", "decr", "incr", 0.55), ("cheek/l-cheek-volume", "decr", "incr", 0.55),
    ("eyes/l-eye-scale", "decr", "incr", 0.3), ("eyes/l-eye-height2", "decr", "incr", 0.35),
    ("eyes/l-eye-trans", "in", "out", 0.25), ("eyes/l-eye-corner2", "down", "up", 0.45),
    ("eyebrows/eyebrows-angle", "down", "up", 0.4), ("eyebrows/eyebrows-trans", "backward", "forward", 0.4),
    ("ears/l-ear-scale", "decr", "incr", 0.35), ("ears/l-ear-wing", "decr", "incr", 0.4),
    ("head/head-fat", "decr", "incr", 0.35), ("head/head-scale-horiz", "decr", "incr", 0.2),
]

INES_FACE = [
    ("nose/nose-hump", "decr", "incr", 0.35), ("nose/nose-scale-vert", "decr", "incr", 0.15), ("nose/nose-width2", "decr", "incr", 0.15),
    ("nose/nose-point", "down", "up", -0.1), ("chin/chin-width", "decr", "incr", 0.3), ("chin/chin-bones", "decr", "incr", 0.35),
    ("chin/chin-prominent", "decr", "incr", 0.2), ("cheek/l-cheek-bones", "decr", "incr", 0.5), ("cheek/l-cheek-volume", "decr", "incr", -0.35),
    ("mouth/mouth-scale-horiz", "decr", "incr", 0.25), ("mouth/mouth-upperlip-volume", "decr", "incr", -0.1),
    ("eyebrows/eyebrows-angle", "down", "up", -0.15), ("eyebrows/eyebrows-trans", "backward", "forward", 0.2),
    ("eyes/l-eye-height2", "decr", "incr", -0.12), ("head/head-fat", "decr", "incr", -0.25),
]
INES_MIX = {"african": 0.22, "asian": 0.12, "caucasian": 0.66}


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Body:
    """One fitted body: raw base-mesh vertices, skeleton, weights and landmarks."""

    def __init__(self, data, source, name):
        self.data, self.name, self.spec = data, name, BODIES[name]
        self.sex = "m" if self.spec["gender"] > 0.5 else "f"
        self.spec = dict(self.spec)
        low, high = 0.0, 1.0
        for _ in range(9):  # find the height setting that gives the wanted stature
            self.spec["height"] = (low + high) / 2
            raw = data.base.verts.copy()
            data.macro(raw, self.spec, EVEN)
            stature = (raw[:mh.BODY_END, 1].max() - data.cube(raw, "joint-ground")[1]) * 0.1
            low, high = (self.spec["height"], high) if stature < self.spec["tall"] else (low, self.spec["height"])
        for part in ("nipple-point", "nipple-size"):
            data.add(raw, f"breast/{part}-decr", 1.0)
        self.raw = raw
        self.ground = data.cube(raw, "joint-ground")[1]
        self.rot, self.pos, self.scale = rig.fit_skeleton(data, source, raw, self.ground)
        self.bones = source.names
        self.index = {b: i for i, b in enumerate(self.bones)}
        self.weights = np.zeros((len(raw), len(self.bones)))
        for i, b in enumerate(data.bone_names):
            self.weights[:, self.index[{"head": "Head"}.get(b, b)]] = data.weights[:, i]
        self.neck = self.pos["neck_01"]
        self.hairline_centre = self.pos["Head"] + [0, 0.075, 0.0]
        crown = self.metres(raw)[:mh.BODY_END, 1].max()
        self.head_centre = np.array([0, crown - 0.105, self.pos["Head"][2] + 0.008])
        self.eye = (data.cube(raw, "joint-l-eye") + data.cube(raw, "joint-r-eye")) / 2 * 0.1 - [0, self.ground * 0.1, 0]
        faces = data.base.groups == "body"
        self.faces, self.face_uvs = data.base.faces[faces], data.base.uvs[data.base.face_uvs[faces]]

    def metres(self, raw):
        return (raw - [0, self.ground, 0]) * 0.1

    def skin(self, raw=None):
        """The whole body as one piece, with final normals."""
        p = Piece(self.metres(self.raw if raw is None else raw)[:mh.BODY_END], self.faces, self.face_uvs, self.weights[:mh.BODY_END])
        p.normals = p.compute_normals(weld=False)
        return p

    def along(self, points, start, end):
        a, b = self.pos[start], self.pos[end]
        return (points - a) @ (b - a) / ((b - a) @ (b - a))

    def scalp(self, points):
        """1 where head hair grows, 0 on the face and neck, soft at the hairline."""
        d = points - self.hairline_centre
        flat = np.hypot(d[:, 0], d[:, 2])
        rise = np.degrees(np.arctan2(d[:, 1], flat))
        facing = np.degrees(np.arctan2(np.abs(d[:, 0]), d[:, 2]))  # 0 front, 180 back
        line = np.interp(facing, [0, 30, 48, 66, 80, 95, 110, 140, 180], [36, 38, 34, 12, 4, 14, -8, -30, -36])
        return smoothstep(-5, 5, rise - line)

    def face(self, mix, sliders, scalp_share=0.35):
        """Raw vertices with a different face. The neck and most of the skull stay as they are, so necks and hair fit."""
        other = self.data.base.verts.copy()
        self.data.macro(other, self.spec, mix)
        for part in ("nipple-point", "nipple-size"):
            self.data.add(other, f"breast/{part}-decr", 1.0)
        for stem, minus, plus, value in sliders:
            self.data.add_signed(other, stem, minus, plus, value)
        # The mix can shift the whole head, so line the two up at the back of the skull first.
        points = self.metres(self.raw)
        back = (self.weights[:, self.index["Head"]] > 0.9) & (points[:, 2] < self.head_centre[2] - 0.03) & (points[:, 1] > self.head_centre[1])
        back[mh.BODY_END:] = False
        shift = (self.raw[back] - other[back]).mean(0)
        delta = other + shift - self.raw
        rise = points[:, 1]
        chin = self.pos["Head"][1] - 0.02
        amount = smoothstep(chin - 0.055, chin + 0.015, rise)
        amount *= 1 - (1 - scalp_share) * self.scalp(points)
        return self.raw + delta * amount[:, None]

    def head(self, raw):
        """Head, neck and the part of the upper chest that open collars show."""
        p = self.skin(raw)
        centre = p.verts[p.corners].mean(1)
        near = np.hypot(centre[:, 0] / 0.155, (centre[:, 2] - self.neck[2]) / 0.2) < 1
        keep = (centre[:, 1] > self.neck[1] - 0.125) & near
        arm = sum(p.weights[:, self.index[f"{b}_{s}"]] for b in ("upperarm", "lowerarm", "hand") for s in "lr")
        return p.keep_faces(keep & (arm[p.corners].mean(1) < 0.3))

    def limbs(self, kind):
        p = self.skin()
        centre = p.verts[p.corners].mean(1)
        keep = np.zeros(len(centre), bool)
        for s, sign in (("l", 1), ("r", -1)):
            side = centre[:, 0] * sign > 0
            if kind == "legs":
                knee, ankle = self.pos[f"calf_{s}"][1], self.pos[f"foot_{s}"][1]
                keep |= side & (centre[:, 1] < knee + 0.09) & (centre[:, 1] > ankle + 0.07) & (np.abs(centre[:, 0]) < 0.45)
                continue
            arm = sum(p.weights[:, i] for b, i in self.index.items() if b.endswith("_" + s) and
                      b.split("_")[0] in ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"))
            is_arm = arm[p.corners].mean(1) > 0.5
            if kind == "hands":
                start = self.along(centre, f"lowerarm_{s}", f"hand_{s}") > 0.74
            else:
                start = self.along(centre, f"upperarm_{s}", f"lowerarm_{s}") > 0.3
            keep |= side & is_arm & start
        if kind == "legs":  # hands hang beside the thighs in some builds
            arm = sum(p.weights[:, i] for b, i in self.index.items() if "arm" in b or "hand" in b or "_0" in b and "spine" not in b and "neck" not in b)
            keep &= arm[p.corners].mean(1) < 0.2
        return p.keep_faces(keep)


def random_sliders(rng, strength=1.0):
    out = []
    for stem, minus, plus, most in SLIDERS:
        value = float(np.clip(rng.normal(0, 0.55), -1.2, 1.2)) * most * strength
        out.append((stem, minus, plus, value))
    return out
