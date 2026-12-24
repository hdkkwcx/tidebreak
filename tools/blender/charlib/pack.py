"""Rebuilds Quaternius' Universal Base Characters on this project's ordinary-build skeletons.

The pack ships one very muscular body per sex, bound in a rest pose that differs from the animation library's by up to 14
degrees. Its head, hands and skin are kept as modelled; limbs and neck are moved onto each body recipe's joints and drawn in
to that recipe's outline. Garments fitted to the recipe then fit the pack's people too.
"""
import json
from pathlib import Path

import numpy as np

from . import garments as g
from . import images as im
from . import people
from .gltf import _KINDS, _TYPES
from .mesh import Piece
from .rig import quat_matrix

HAIR = {"m": ["parted", "buzzed", "swept", "knot", "long"], "f": ["long", "bob", "buns", "knot", "swept", "parted", "buzzed"]}
PARTS = {"knot": ["swept", "coil"], "buns": ["swept", "side_buns"]}  # styles put together from shared meshes
FILES = {"parted": ("Hair_SimpleParted", "m"), "buzzed": ("Hair_Buzzed", "m"), "beard": ("Hair_Beard", "m"),
         "buzzed_f": ("Hair_BuzzedFemale", "f"), "long": ("Hair_Long", "f"), "buns": ("Hair_Buns", "f")}
BODY = {"m": "Superhero_Male_FullBody", "f": "Superhero_Female_FullBody"}
SKINS = {"light": ((0.60, 0.355, 0.255), 0.72), "dark": ((0.150, 0.066, 0.040), 0.85)}  # average colour in linear light, contrast
# Face sliders and how far they range in passers-by: (middle, spread, limit).
SLIDERS = {"jaw": (0, 0.75, 1.3), "cheekbones": (0, 0.7, 1.2), "cheeks": (0, 0.7, 1.3), "length": (0, 0.7, 1.2), "chin": (0, 0.7, 1.2),
           "chin_width": (0, 0.7, 1.2), "nose": (0, 0.7, 1.2), "bridge": (0, 0.6, 1.1), "nostrils": (0.1, 0.7, 1.3), "nose_tip": (0, 0.7, 1.2),
           "ridge": (0, 0.6, 1.1), "lips": (0.1, 0.8, 1.3), "mouth": (-0.1, 0.6, 1.0), "width": (0, 0.7, 1.2), "spacing": (0, 0.7, 1.2),
           "lids": (0.55, 0.4, 0.8), "tilt": (0, 0.7, 1.2), "brow_height": (0.3, 0.6, 1.1), "brow_angle": (0.0, 0.5, 1.0), "corners": (0.95, 0.55, 1.7),
           "brow_thickness": (-0.1, 0.6, 1.0), "crook": (0, 0.6, 1.2), "age": None}
FINGERS = ("thumb", "index", "middle", "ring", "pinky")


class Model:
    """Reads a .gltf with its .bin. Only geometry is read; image links are ignored, as three of them are broken."""

    def __init__(self, path):
        path = Path(path)
        self.json = json.loads(path.read_text())
        self.bins = [(path.parent / Path(b["uri"]).name).read_bytes() for b in self.json["buffers"]]
        self.rot, self.pos, self.parent = {}, {}, {}

        def walk(i, parent, r, p):
            node = self.json["nodes"][i]
            name = node.get("name", str(i))
            r2, p2 = r @ quat_matrix(node.get("rotation", [0, 0, 0, 1])), p + r @ np.array(node.get("translation", [0, 0, 0]), float)
            self.rot[name], self.pos[name], self.parent[name] = r2, p2, parent
            for child in node.get("children", []):
                walk(child, name, r2, p2)

        for i in self.json["scenes"][0]["nodes"]:
            walk(i, None, np.eye(3), np.zeros(3))

    def accessor(self, index):
        a = self.json["accessors"][index]
        view = self.json["bufferViews"][a["bufferView"]]
        kind, width = np.dtype(_KINDS[a["componentType"]]), _TYPES[a["type"]]
        start, stride = view.get("byteOffset", 0) + a.get("byteOffset", 0), view.get("byteStride", kind.itemsize * width)
        raw = np.frombuffer(self.bins[view["buffer"]], np.uint8)
        rows = np.lib.stride_tricks.as_strided(raw[start:], (a["count"], kind.itemsize * width), (stride, 1))
        out = np.ascontiguousarray(rows).view(kind).reshape(a["count"], width)
        if a.get("normalized"):
            out = out / np.iinfo(kind).max
        return out

    def piece(self, material, bones):
        """The mesh with this material as triangles stored in quads, seams welded."""
        for mesh in self.json["meshes"]:
            for part in mesh["primitives"]:
                if material not in self.json["materials"][part["material"]]["name"]:
                    continue
                at = part["attributes"]
                verts, uv = self.accessor(at["POSITION"]).astype(float), self.accessor(at["TEXCOORD_0"]).astype(float)
                tris = self.accessor(part["indices"]).reshape(-1, 3).astype(int)
                table = np.zeros((len(verts), len(bones)))
                names = [self.json["nodes"][j]["name"] for j in self.json["skins"][0]["joints"]]
                joints, weights = self.accessor(at["JOINTS_0"]).astype(int), self.accessor(at["WEIGHTS_0"]).astype(float)
                for k in range(4):
                    for j, name in enumerate(names):
                        use = joints[:, k] == j
                        owner = name if name in bones else self.parent[name]
                        table[use, bones.index(owner)] += weights[use, k]
                _, first, back = np.unique(np.round(verts * 20000).astype(int), axis=0, return_index=True, return_inverse=True)
                back = back.reshape(-1)
                corners = np.concatenate([tris, tris[:, 2:]], 1)
                around = np.stack([uv[corners][:, :, 0], 1 - uv[corners][:, :, 1]], -1)
                return Piece(verts[first], back[corners], around, table[first] / table[first].sum(1, keepdims=True))
        raise SystemExit(f"no {material} mesh")


def calm(piece, eye):
    """Thins the brows and lifts their inner ends. As shipped, everyone scowls. Lashes in the same mesh stay as they are."""
    shell = piece.shells()
    for i in np.unique(shell):
        part = shell == i
        v = piece.verts[part]
        if v[:, 1].mean() < eye[1] + 0.012:
            continue
        x = np.abs(v[:, 0])
        line = np.polyval(np.polyfit(x, v[:, 1], 2), x)
        v[:, 1] = line + (v[:, 1] - line) * 0.72 + 0.0030 * people.smoothstep(0.036, 0.008, x) - 0.0005 * people.smoothstep(0.036, 0.055, x)
        piece.verts[part] = v
    return piece


class Pack:
    def __init__(self, folder, bones):
        self.folder = Path(folder)
        base = self.folder / "Base Characters" / "Godot - UE"
        hair = self.folder / "Hairstyles" / "Rigged to Head Bone" / "glTF (Godot -Unreal)"
        self.body, self.skin, self.eyes, self.brows = {}, {}, {}, {}
        for sex, name in BODY.items():
            model = self.body[sex] = Model(base / f"{name}.gltf")
            self.skin[sex], self.eyes[sex] = model.piece("Superhero", bones), model.piece("Eyes", bones)
            self.brows[sex] = calm(model.piece("Hair", bones), self.eyes[sex].verts.mean(0))
        self.hair = {}
        for style, (name, sex) in FILES.items():
            model = Model(hair / f"{name}.gltf")
            kit = "hair_strands1" if "Hair_1" in model.json["materials"][0]["name"] else "hair_strands2"
            self.hair[style] = (model.piece("Hair", bones), kit, sex)

    def textures(self, out):
        """Skin, eyes and hair in the form the shaders expect."""
        out.mkdir(parents=True, exist_ok=True)
        folder = self.folder / "Base Characters" / "Textures"
        # The pack's "light" and "dark" skins differ only in the underwear, which never shows. Its single tan skin is graded
        # here into a pale and a deep version; each person's tint then covers the range between.
        for sex, stem in (("m", "T_Superhero_Male"), ("f", "T_Superhero_Female")):
            im.save(out / f"skin_{sex}_n.webp", im.load(folder / f"{stem}_Normal.png", 2048)[:, :, :3], 88)
            a = im.load(folder / (f"{stem}_Dark.png" if sex == "m" else f"{stem}_Dark_BaseColor.png"))[:, :, :3]
            linear = np.where(a < 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
            skin = self.skin[sex]
            uv = skin.uv[skin.verts[skin.corners].mean(1)[:, 1] > self.body[sex].pos["Head"][1]].mean(1)
            seen = linear[(np.clip(1 - uv[:, 1], 0, 0.999) * a.shape[0]).astype(int), (np.clip(uv[:, 0], 0, 0.999) * a.shape[1]).astype(int)].mean(0)
            for tone, (goal, contrast) in SKINS.items():
                graded = np.clip(np.array(goal) * (np.maximum(linear, 1e-4) / seen) ** contrast, 0, 1)
                im.save(out / f"skin_{sex}_{tone}.jpg", np.where(graded < 0.0031308, graded * 12.92, 1.055 * graded ** (1 / 2.4) - 0.055), 93)
        for k in (1, 2):
            a = im.load(folder / f"T_Hair_{k}_BaseColor.png", 1024)
            light = im.luminance(a)
            shade = np.clip(light / np.median(light), 0.3, 1.6) * 0.5
            im.save(out / f"hair_strands{k}.webp", np.stack([shade, shade, shade, np.ones_like(shade)], 2), 92)
            im.save(out / f"hair_strands{k}_n.webp", im.load(folder / f"T_Hair_{k}_Normal.png", 1024)[:, :, :3], 88)
        eye = im.load(folder / "T_Eye_Brown.png")[:, :, :3]
        light = im.luminance(eye)
        size = eye.shape[0]
        y, x = np.mgrid[0:size, 0:size] / size - 0.5
        iris = people.smoothstep(0.112, 0.098, np.hypot(x, y)) * people.smoothstep(0.62, 0.45, light)
        for name, colour in (("brown", None), ("brownlight", (0.62, 0.40, 0.20)), ("green", (0.38, 0.50, 0.28)), ("grey", (0.48, 0.52, 0.55)), ("blue", (0.28, 0.44, 0.62))):
            a = eye if colour is None else eye * (1 - iris[:, :, None]) + np.clip(light[:, :, None] * 2.6, 0, 1) * np.array(colour) * iris[:, :, None]
            im.save(out / f"eye_{name}.webp", a, 100)


class PackBody(people.Body):
    """A body recipe worn by the pack's model instead of the generated one."""

    def __init__(self, data, source, name, pack):
        super().__init__(data, source, name)
        self.pack, self.source = pack, source
        outline = people.Body.skin(self)
        self.model = pack.body[self.sex]
        # Heads are matched by their eyes and crown, because the two models put the head joint at different heights.
        self.head_scale, self.their_eye, self.our_eye = {}, {}, self.eye * [0, 1, 1]
        for sex in "mf":
            self.their_eye[sex] = pack.eyes[sex].verts.mean(0) * [0, 1, 1] - [0, 0, 0.010]
            above = pack.skin[sex].verts[:, 1].max() - self.their_eye[sex][1]
            self.head_scale[sex] = float(np.clip((outline.verts[:, 1].max() - self.our_eye[1]) / above, 0.95, 1.05))
        p = pack.skin[self.sex].copy()
        p.verts = self.carry(p)
        self.settle(p, outline)
        self.shape = p
        crown = p.verts[:, 1].max()
        above = p.verts[p.verts[:, 1] > crown - 0.09]
        self.head_centre = np.array([0, crown - 0.105, (above[:, 2].min() + above[:, 2].max()) / 2])
        self.hairline_centre = self.head_centre + [0, -0.02, 0]
        self.eye = self.on_head(pack.eyes[self.sex], self.sex).verts.mean(0) * [0, 1, 1]
        self.brow_piece = self.on_head(pack.brows[self.sex], self.sex)

    def carry(self, piece):
        """Skins the pack's T-pose vertices onto this body's joints and segment lengths."""
        theirs, out = self.model, np.zeros_like(piece.verts)
        length = lambda pos, a, b: np.linalg.norm(pos[b] - pos[a])
        after = {f"{a}_{s}": f"{b}_{s}" for s in "lr" for a, b in (("upperarm", "lowerarm"), ("lowerarm", "hand"), ("thigh", "calf"), ("calf", "foot"))}
        after.update({"neck_01": "Head", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01"})
        after.update({f"{f}_{a}_{s}": f"{f}_{b}_{s}" for f in FINGERS for s in "lr" for a, b in (("01", "02"), ("02", "03"))})
        hand = {s: np.clip(length(self.pos, f"hand_{s}", f"middle_01_{s}") / length(theirs.pos, f"hand_{s}", f"middle_01_{s}"), 0.85, 1.1) for s in "lr"}
        for i, bone in enumerate(self.bones):
            w = piece.weights[:, i]
            if not w.any():
                continue
            side, stem = bone[-1], bone.split("_")[0]
            limb = stem in ("upperarm", "lowerarm", "hand", "thigh", "calf") + FINGERS
            # Limbs line up with the pack's own bone directions, the trunk with the library's, whose posture the clips assume.
            turn = self.rot[bone] @ (theirs.rot[bone] if limb else self.source.rot[bone]).T
            if bone == "Head":
                out += (self.our_eye + (piece.verts - self.their_eye[self.sex]) * self.head_scale[self.sex] @ turn.T) * w[:, None]
                continue
            v = piece.verts - theirs.pos[bone]
            wide = hand[side] if stem == "hand" or stem in FINGERS else 1.0
            along, stretch = np.zeros(3), wide
            if bone in after:
                along = theirs.pos[after[bone]] - theirs.pos[bone]
                along = along / np.linalg.norm(along)
                stretch = length(self.pos, bone, after[bone]) / length(theirs.pos, bone, after[bone])
            v = v * wide + np.outer(v @ along, along) * (stretch - wide)
            out += (self.pos[bone] + v @ turn.T) * w[:, None]
        return out

    def settle(self, p, outline):
        """Draws limbs, trunk and neck in to the recipe's outline, which takes the exaggerated muscle away."""
        keep = np.zeros(len(p.verts))
        for bone, i in self.index.items():
            if bone == "Head" or bone.startswith(("hand", "ball", "foot") + FINGERS):
                keep += p.weights[:, i]
        loose = np.clip(p.smooth(keep, 5), 0, 1)
        pull = np.where(keep > 0.97, 0, 1 - loose)
        where, normal = g.nearest(g.bvh(outline), p.verts)
        move = (where - normal * 0.001 - p.verts) * pull[:, None]
        p.verts += p.smooth(move, 2)
        # Sleeves and bare forearms must bend alike, so settled skin also takes the recipe's bone weights.
        use = pull > 0.02
        p.weights[use] = p.weights[use] * (1 - pull[use, None]) + g.nearest_weights(self, p.verts[use]) * pull[use, None]

    def on_head(self, piece, sex):
        """Eyes, brows and hair, moved from the pack's head joint to this body's."""
        p = piece.copy()
        turn = self.rot["Head"] @ self.source.rot["Head"].T
        p.verts = self.our_eye + (p.verts - self.their_eye[sex]) * self.head_scale[sex] @ turn.T
        return g.rigid(p, self, "Head")

    def skin(self, raw=None):
        p = self.shape.copy()
        if raw is not None:
            p.verts = raw
        p.normals = p.compute_normals(weld=False)
        return p

    def shapes(self, points, part="skin"):
        """How far every face slider moves each point when set to 1, in metres.

        Everything on the face goes through the same field, so lids, lashes, brows and beard follow. Eyeballs keep their
        shape and only move with the eye spacing."""
        d = points - self.eye
        x, y, z = np.abs(d[:, 0]), d[:, 1], d[:, 2]
        side, none, step = np.sign(d[:, 0]), np.zeros(len(d)), people.smoothstep
        apart = 0.0335  # half the distance between the eyes
        mouth, chin = (-0.061, -0.085) if self.sex == "m" else (-0.057, -0.079)
        front = step(-0.085, -0.01, z)
        on_face = step(-0.135, -0.105, y) * step(0.075, 0.03, y)
        spot = lambda cx, cy, rx, ry: np.exp(-((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2) * front
        level = lambda cy, ry: np.exp(-((y - cy) / ry) ** 2) * on_face
        out = {}

        def move(name, across=none, up=none, forward=none, lean=none):
            out[name] = np.stack([side * across + lean, up, forward], 1)

        ball = part == "eyes"
        socket = np.ones(len(d)) if ball else step(0.036, 0.020, np.hypot(x - apart, y * 1.1)) * front
        move("spacing", across=0.0030 * socket)
        if ball:
            for name in SLIDERS:
                out.setdefault(name, np.zeros((len(d), 3)))
            return out
        move("jaw", across=0.0080 * level(chin + 0.018, 0.026) * step(0.010, 0.045, x))
        move("cheekbones", across=0.0055 * level(-0.028, 0.022) * step(0.02, 0.055, x), forward=0.0020 * spot(0.044, -0.022, 0.018, 0.014))
        move("cheeks", across=0.0050 * spot(0.046, -0.050, 0.020, 0.020), forward=0.0042 * spot(0.038, -0.048, 0.018, 0.018))
        move("length", up=-0.0090 * step(-0.015, chin - 0.012, y) * front * step(-0.15, -0.115, y))
        move("chin", forward=0.0060 * spot(0, chin, 0.022, 0.014))
        move("chin_width", across=0.0048 * spot(0.020, chin, 0.013, 0.014))
        move("nose", forward=0.0068 * spot(0, -0.033, 0.012, 0.019))
        move("bridge", forward=0.0040 * spot(0, -0.013, 0.0075, 0.011))
        move("nostrils", across=0.0036 * spot(0.013, -0.040, 0.009, 0.011))
        move("nose_tip", up=-0.0048 * spot(0, -0.040, 0.013, 0.011))
        move("ridge", forward=0.0040 * spot(0.024, 0.014, 0.026, 0.010))
        move("lips", up=(y - mouth) * 0.42 * spot(0, mouth, 0.024, 0.009), forward=0.0026 * spot(0, mouth, 0.022, 0.009))
        move("mouth", across=0.0034 * spot(0.021, mouth, 0.014, 0.012))
        move("corners", up=0.0028 * spot(0.025, mouth, 0.009, 0.009))
        move("width", across=0.040 * x * on_face * front)
        # The upper lid slides up over the eyeball, the lower one drops a little.
        lid = np.exp(-((x - apart) / 0.016) ** 2) * front
        upper, lower = lid * step(-0.001, 0.003, y) * step(0.019, 0.008, y), lid * step(-0.001, -0.004, y) * step(-0.016, -0.008, y)
        move("lids", up=0.0030 * upper - 0.0009 * lower, forward=-0.0009 * upper)
        move("tilt", up=0.0026 * np.clip((x - apart) / 0.016, -1, 1) * socket)
        band = step(0.004, 0.015, y) * step(0.048, 0.030, y) * step(0.085, 0.060, x) * front
        move("brow_height", up=0.0036 * band)
        move("brow_angle", up=0.0034 * np.clip((0.034 - x) / 0.024, -1, 1) * band)
        thick = none
        if part == "brows":
            thick = none.copy()
            shell = Piece.shells(self.brow_piece)
            for i in np.unique(shell):
                own = shell == i
                if y[own].mean() > 0.012:
                    thick[own] = (y[own] - np.polyval(np.polyfit(x[own], y[own], 2), x[own])) * 0.55
        move("brow_thickness", up=thick)
        # Age lets go of the cheeks and jowls, hollows the temples and lids, thins the lips and lengthens nose and ears.
        jowl = spot(0.040, chin + 0.012, 0.016, 0.015)
        move("age", across=0.0034 * jowl - 0.0036 * spot(0.050, -0.040, 0.016, 0.016) - 0.0026 * spot(0.062, 0.022, 0.018, 0.018),
             up=-0.0050 * jowl - 0.0022 * spot(0.030, -0.040, 0.018, 0.018) - 0.0014 * upper - 0.0020 * band * step(0.02, 0.055, x)
             - 0.0026 * spot(0, -0.040, 0.013, 0.011) - (y - mouth) * 0.26 * spot(0, mouth, 0.024, 0.009),
             forward=-0.0022 * spot(0.044, -0.046, 0.016, 0.016) + 0.0018 * spot(0.031, -0.014, 0.012, 0.006) - 0.0016 * spot(0.026, mouth, 0.008, 0.012))
        # Nobody is quite symmetrical.
        move("crook", lean=0.0024 * step(-0.012, chin, y) * front * on_face + 0.0014 * spot(0, -0.030, 0.012, 0.016), up=0.0013 * band * side)
        return out

    def styled_hair(self, style):
        """(piece, texture kit) for a hairstyle, resting on this body's scalp."""
        parts = {"buzzed": "buzzed_f" if self.sex == "f" else "buzzed", "swept": "buns", "coil": "buns", "side_buns": "buns", "bob": "long"}
        piece, kit, sex = self.pack.hair[parts.get(style, style)]
        if style in ("swept", "coil", "side_buns"):  # the swept-back cap, and the buns, fringe and side locks on it
            shell = piece.shells()
            cap = shell[piece.corners[:, 0]] == np.bincount(shell).argmax()
            piece = piece.keep_faces(cap if style != "side_buns" else ~cap)
        p = self.on_head(piece, sex)
        if style == "bob":  # the long cut taken up to the jaw
            ear = self.eye[1] - 0.005
            p.verts[:, 1] += np.clip(ear - p.verts[:, 1], 0, None) * 0.42
        if sex != self.sex:
            g.clearance(p, g.bvh(self.head(None)), 0.002)
        return p, kit
