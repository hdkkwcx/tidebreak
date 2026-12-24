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

HAIR = {"m": ["parted", "buzzed", "long"], "f": ["long", "buns", "knot", "parted", "buzzed"]}
FILES = {"parted": ("Hair_SimpleParted", "m"), "buzzed": ("Hair_Buzzed", "m"), "beard": ("Hair_Beard", "m"),
         "buzzed_f": ("Hair_BuzzedFemale", "f"), "long": ("Hair_Long", "f"), "buns": ("Hair_Buns", "f")}
BODY = {"m": "Superhero_Male_FullBody", "f": "Superhero_Female_FullBody"}
SKINS = {"light": ((0.60, 0.355, 0.255), 0.72), "dark": ((0.150, 0.066, 0.040), 0.85)}  # average colour in linear light, contrast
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
            im.save(out / f"skin_{sex}_n.webp", im.load(folder / f"{stem}_Normal.png")[:, :, :3], 100)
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
            im.save(out / f"hair_strands{k}.webp", np.stack([shade, shade, shade, np.ones_like(shade)], 2), 100)
            im.save(out / f"hair_strands{k}_n.webp", im.load(folder / f"T_Hair_{k}_Normal.png", 1024)[:, :, :3], 100)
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

    def reshape(self, points, sliders):
        """Moves points with a face variation. Everything on the face goes through the same field, so eyes and brows follow."""
        d = points - self.eye
        x, y, z = np.abs(d[:, 0]), d[:, 1], d[:, 2]
        side = np.sign(d[:, 0])
        front = people.smoothstep(-0.085, -0.01, z)
        on_face = people.smoothstep(-0.135, -0.105, y) * people.smoothstep(0.075, 0.03, y)
        out = points.copy()
        spot = lambda cx, cy, rx, ry: np.exp(-((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2) * front
        out[:, 0] += side * 0.0075 * sliders["jaw"] * np.exp(-((y + 0.075) / 0.028) ** 2) * people.smoothstep(0.012, 0.045, x) * on_face
        out[:, 0] += side * 0.0055 * sliders["cheek"] * np.exp(-((y + 0.030) / 0.024) ** 2) * people.smoothstep(0.02, 0.055, x) * on_face
        out[:, 1] -= 0.0085 * sliders["length"] * people.smoothstep(-0.015, -0.105, y) * front * people.smoothstep(-0.15, -0.115, y)
        out[:, 2] += 0.0055 * sliders["chin"] * spot(0, -0.100, 0.024, 0.017)
        nose = spot(0, -0.032, 0.013, 0.020)
        out[:, 2] += 0.0060 * sliders["nose"] * nose
        out[:, 0] += side * 0.0032 * sliders["nostrils"] * spot(0.013, -0.040, 0.009, 0.013)
        out[:, 1] -= 0.0045 * sliders["tip"] * spot(0, -0.042, 0.013, 0.012)
        out[:, 2] += 0.0036 * sliders["brow"] * spot(0.024, 0.014, 0.024, 0.010)
        out[:, 2] += 0.0030 * sliders["lips"] * spot(0, -0.066, 0.022, 0.010)
        out[:, 0] *= 1 + 0.035 * sliders["width"] * on_face * front
        return out

    def variants(self, rng):
        """Face variations: the pack has one face per sex, so each body gets four of its own."""
        names = ("jaw", "cheek", "length", "chin", "nose", "nostrils", "tip", "brow", "lips", "width")
        if self.name == "ines":  # a long, strong-jawed face with a prominent nose
            return [dict(jaw=0.55, cheek=0.7, length=0.5, chin=0.4, nose=0.8, nostrils=0.1, tip=0.35, brow=0.7, lips=-0.5, width=-0.3)]
        return [dict(zip(names, np.clip(rng.normal(0, 0.75, len(names)), -1.4, 1.4))) for _ in range(4)]

    def styled_hair(self, style):
        """(piece, texture kit) for a hairstyle, resting on this body's scalp."""
        parts = {"buzzed": "buzzed_f" if self.sex == "f" else "buzzed", "knot": "buns"}
        piece, kit, sex = self.pack.hair[parts.get(style, style)]
        if style == "knot":  # only the swept-back cap, without buns, fringe or side locks
            shell = piece.shells()
            piece = piece.keep_faces(shell[piece.corners[:, 0]] == np.bincount(shell).argmax())
        p = self.on_head(piece, sex)
        if sex != self.sex:
            g.clearance(p, g.bvh(self.head(None)), 0.002)
        return p, kit
