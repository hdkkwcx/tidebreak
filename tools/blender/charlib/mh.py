"""Reads MakeHuman's CC0 data: base mesh, morph targets, weights and fitted garments.

Only the published file formats are used; no MakeHuman or MPFB program code is included.
Units on load are decimetres, Y up, facing +Z. `Human.verts` is in metres with the soles at y = 0.
"""
import gzip
import json
import re
from pathlib import Path

import numpy as np

BODY_END = 13380  # base mesh vertices at or above this index are fitting helpers


class Obj:
    """An OBJ mesh, with quads kept as quads (triangles repeat their last corner)."""

    def __init__(self, path):
        verts, uvs, faces, face_uvs, groups, materials = [], [], [], [], [], []
        group = material = ""
        for line in open(path, encoding="utf-8", errors="replace"):
            parts = line.split()
            if not parts:
                continue
            key = parts[0]
            if key == "v":
                verts.append([float(x) for x in parts[1:4]])
            elif key == "vt":
                uvs.append([float(x) for x in parts[1:3]])
            elif key == "g":
                group = parts[1] if len(parts) > 1 else ""
            elif key == "usemtl":
                material = parts[1] if len(parts) > 1 else ""
            elif key == "f":
                corners = [c.split("/") for c in parts[1:]]
                v = [int(c[0]) - 1 for c in corners]
                t = [int(c[1]) - 1 if len(c) > 1 and c[1] else 0 for c in corners]
                for k in range(1, len(v) - 1, 2):  # fans of quads
                    m = min(k + 2, len(v) - 1)
                    faces.append([v[0], v[k], v[k + 1], v[m]])
                    face_uvs.append([t[0], t[k], t[k + 1], t[m]])
                    groups.append(group)
                    materials.append(material)
        self.verts = np.array(verts, float)
        self.uvs = np.array(uvs if uvs else [[0, 0]], float)
        self.faces = np.array(faces, int)
        self.face_uvs = np.array(face_uvs, int)
        self.groups = np.array(groups)


class Data:
    def __init__(self, root):
        self.root = Path(root)
        self.mpfb = next(self.root.glob("mpfb2/*/src/mpfb/data"))
        self.packs = self.root / "packs"
        self.base = Obj(self.mpfb / "3dobjs/base.obj")
        self._targets = {}
        rigs = self.mpfb / "rigs/standard"
        rig = json.loads((rigs / "rig.game_engine.json").read_text())
        self.rig = rig.get("bones", rig)
        raw = json.loads((rigs / "weights.game_engine.json").read_text())["weights"]
        self.bone_names = [b for b in raw if b != "Root"]
        self.weights = np.zeros((len(self.base.verts), len(self.bone_names)))
        for i, bone in enumerate(self.bone_names):
            for vertex, weight in raw[bone]:
                self.weights[int(vertex), i] = weight
        self.groups = {}
        table = json.loads((self.mpfb / "mesh_metadata/basemesh_vertex_groups.json").read_text())
        for name, ranges in table.items():
            self.groups[name] = np.concatenate([np.arange(a, b + 1) for a, b in ranges])

    def target(self, name):
        """Offsets for one morph target, as (indices, deltas)."""
        if name not in self._targets:
            path = self.mpfb / "targets" / (name + ".target.gz")
            index, delta = [], []
            with gzip.open(path, "rt") as handle:
                for line in handle:
                    parts = line.split()
                    if len(parts) == 4 and not parts[0].startswith("#"):
                        index.append(int(parts[0]))
                        delta.append([float(x) for x in parts[1:]])
            self._targets[name] = (np.array(index, int), np.array(delta, float).reshape(-1, 3))
        return self._targets[name]

    def add(self, verts, name, weight, mask=None):
        if abs(weight) < 1e-4:
            return
        index, delta = self.target(name)
        scale = weight if mask is None else weight * mask[index][:, None]
        verts[index] += delta * scale

    def add_signed(self, verts, stem, minus, plus, value, mask=None):
        """A two-way slider such as nose-hump-decr / nose-hump-incr. `l-` stems also drive the right side."""
        name = stem + "-" + (plus if value > 0 else minus)
        self.add(verts, name, abs(value), mask)
        folder, _, leaf = name.partition("/")
        if leaf.startswith("l-"):
            self.add(verts, folder + "/r-" + leaf[2:], abs(value), mask)

    def macro(self, verts, spec, race, mask=None):
        """Applies the blended age, build, height and bust targets for an adult."""
        gender = spec["gender"]  # 0 female, 1 male
        genders = [("female", 1 - gender), ("male", gender)]
        old = np.clip((spec["age"] - 25.0) / 65.0, 0, 1)
        ages = [("young", 1 - old), ("old", old)]
        muscles = _axis(spec["muscle"], "minmuscle", "averagemuscle", "maxmuscle")
        weights = _axis(spec["weight"], "minweight", "averageweight", "maxweight")
        height = spec["height"] * 2 - 1
        heights = [("maxheight" if height > 0 else "minheight", abs(height))]
        cup = _axis(spec.get("cup", 0.5), "mincup", "averagecup", "maxcup")
        firm = _axis(spec.get("firm", 0.5), "minfirmness", "averagefirmness", "maxfirmness")
        for g, gw in genders:
            for a, aw in ages:
                for r, rw in race.items():
                    self.add(verts, f"macrodetails/{r}-{g}-{a}", gw * aw * rw, mask)
                for m, mw in muscles:
                    for w, ww in weights:
                        base = gw * aw * mw * ww
                        if base < 1e-4:
                            continue
                        self.add(verts, f"macrodetails/universal-{g}-{a}-{m}-{w}", base, mask)
                        for h, hw in heights:
                            self.add(verts, f"macrodetails/height/{g}-{a}-{m}-{w}-{h}", base * hw, mask)
                        ideal = spec.get("ideal", 0.0)
                        if ideal:
                            self.add(verts, f"macrodetails/proportions/{g}-{a}-{m}-{w}-idealproportions", base * ideal, mask)
                        if g == "female":
                            for c, cw in cup:
                                for f, fw in firm:
                                    name = f"breast/female-{a}-{m}-{w}-{c}-{f}"
                                    if (self.mpfb / "targets" / (name + ".target.gz")).exists():
                                        self.add(verts, name, base * cw * fw, mask)

    def cube(self, verts, joint):
        return verts[self.groups[joint]].mean(0)

    def rig_point(self, verts, point):
        kind = point["strategy"]
        if kind == "CUBE":
            found = self.cube(verts, point["cube_name"])
        elif kind == "VERTEX":
            found = verts[point["vertex_index"]]
        else:
            found = verts[point["vertex_indices"]].mean(0)
        return found


def _axis(value, low, mid, high):
    if value < 0.5:
        return [(low, 1 - value * 2), (mid, value * 2)]
    return [(mid, 2 - value * 2), (high, value * 2 - 1)]


class Garment:
    """An item fitted to the base mesh by an .mhclo file. Refuses files that do not state CC0."""

    def __init__(self, data, relative):
        path = data.packs / relative
        text = path.read_text(encoding="utf-8", errors="replace")
        header = text[:3000]
        if not re.search(r"CC-?0", header) or re.search(r"AGPL|CC.?BY", header):
            raise SystemExit(f"{relative} does not carry a CC0 statement")
        self.path = path
        refs, weights, offsets = [], [], []
        self.scale = {}
        reading = None
        for line in text.splitlines():
            parts = line.split()
            if not parts:
                if reading == "verts" and refs:
                    reading = None
                continue
            if parts[0] in ("material", "vertexboneweights_file") or parts[0].startswith("#"):
                continue
            if parts[0] == "obj_file":
                obj_name = " ".join(parts[1:])
            elif parts[0] in ("x_scale", "y_scale", "z_scale"):
                self.scale["xyz".index(parts[0][0])] = (int(parts[1]), int(parts[2]), float(parts[3]))
            elif parts[0] == "verts":
                reading = "verts"
            elif parts[0] == "delete_verts":
                reading = "delete"
            elif reading == "verts" and re.match(r"^-?\d", parts[0]):
                if len(parts) == 1:
                    refs.append([int(parts[0])] * 3)
                    weights.append([1, 0, 0])
                    offsets.append([0, 0, 0])
                else:
                    refs.append([int(x) for x in parts[:3]])
                    weights.append([float(x) for x in parts[3:6]])
                    offsets.append([float(x) for x in parts[6:9]])
        self.obj = Obj(path.parent / obj_name)
        self.refs = np.array(refs, int)
        self.ref_weights = np.array(weights, float)
        self.offsets = np.array(offsets, float)
        if len(self.refs) != len(self.obj.verts):
            raise SystemExit(f"{relative}: {len(self.refs)} fitted points for {len(self.obj.verts)} vertices")

    def fit(self, verts):
        """Positions on a body, given that body's raw base-mesh vertices."""
        out = (verts[self.refs] * self.ref_weights[:, :, None]).sum(1)
        scale = np.ones(3)
        for axis, (a, b, size) in self.scale.items():
            scale[axis] = abs(verts[a, axis] - verts[b, axis]) / size
        return out + self.offsets * scale

    def bone_weights(self, table):
        blend = np.abs(self.ref_weights)
        blend = blend / blend.sum(1, keepdims=True)
        return (table[self.refs] * blend[:, :, None]).sum(1)
