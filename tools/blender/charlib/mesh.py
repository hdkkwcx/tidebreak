"""Mesh pieces: quads with positions, seams, bone weights and an optional colour, ready to write as glTF."""
import numpy as np


class Piece:
    """`verts` are metres. `corners` indexes verts per quad, `uv` holds a coordinate per quad corner."""

    def __init__(self, verts, corners, uv, weights, colour=None):
        self.verts = np.asarray(verts, float)
        self.corners = np.asarray(corners, int)
        self.uv = np.asarray(uv, float)  # (quads, 4, 2)
        self.weights = np.asarray(weights, float)
        self.colour = None if colour is None else np.asarray(colour, float)
        self.normals = None  # set to override, e.g. for seams shared with another piece

    def copy(self):
        p = Piece(self.verts.copy(), self.corners.copy(), self.uv.copy(), self.weights.copy(),
                  None if self.colour is None else self.colour.copy())
        p.normals = None if self.normals is None else self.normals.copy()
        return p

    def keep_faces(self, mask):
        p = self.copy()
        p.corners, p.uv = p.corners[mask], p.uv[mask]
        used = np.unique(p.corners)
        remap = np.full(len(p.verts), -1)
        remap[used] = np.arange(len(used))
        p.verts, p.weights, p.corners = p.verts[used], p.weights[used], remap[p.corners]
        if p.colour is not None:
            p.colour = p.colour[used]
        if p.normals is not None:
            p.normals = p.normals[used]
        return p

    def triangles(self):
        c = self.corners
        tris = np.concatenate([c[:, [0, 1, 2]], c[:, [0, 2, 3]]])
        ok = (tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 0] != tris[:, 2])
        return tris, ok

    def compute_normals(self, weld=True):
        """Area-weighted smooth normals. Vertices at the same place share one, so UV seams do not show."""
        tris, ok = self.triangles()
        tris = tris[ok]
        v = self.verts
        n = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
        key = np.arange(len(v))
        if weld:
            _, key = np.unique(np.round(v * 20000).astype(int), axis=0, return_inverse=True)
            key = key.reshape(-1)
        total = np.zeros((key.max() + 1, 3))
        for k in range(3):
            np.add.at(total, key[tris[:, k]], n)
        out = total[key]
        return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)

    def edges(self):
        c = self.corners
        e = np.concatenate([c[:, [0, 1]], c[:, [1, 2]], c[:, [2, 3]], c[:, [3, 0]]])
        e = np.sort(e[e[:, 0] != e[:, 1]], 1)
        return np.unique(e, axis=0, return_counts=True)

    def smooth(self, values, rounds=1, amount=0.5):
        """Averages per-vertex values with their neighbours."""
        e, _ = self.edges()
        values = np.asarray(values, float).copy()
        count = np.bincount(e.ravel(), minlength=len(self.verts)).astype(float)
        count = np.maximum(count, 1)
        shape = (-1,) + (1,) * (values.ndim - 1)
        for _ in range(rounds):
            total = np.zeros_like(values)
            np.add.at(total, e[:, 0], values[e[:, 1]])
            np.add.at(total, e[:, 1], values[e[:, 0]])
            values = values * (1 - amount) + total / count.reshape(shape) * amount
        return values

    def shells(self):
        """Connected component label of every vertex."""
        e, _ = self.edges()
        label = np.arange(len(self.verts))
        while True:
            low = np.minimum(label[e[:, 0]], label[e[:, 1]])
            new = label.copy()
            np.minimum.at(new, e[:, 0], low)
            np.minimum.at(new, e[:, 1], low)
            new = new[new]
            if (new == label).all():
                return label
            label = new

    @staticmethod
    def join(pieces):
        start, verts, corners, uvs, weights, colours, normals = 0, [], [], [], [], [], []
        for p in pieces:
            verts.append(p.verts)
            corners.append(p.corners + start)
            uvs.append(p.uv)
            weights.append(p.weights)
            colours.append(np.tile([0.0, 0, 0, 1], (len(p.verts), 1)) if p.colour is None else p.colour)
            normals.append(p.compute_normals() if p.normals is None else p.normals)
            start += len(p.verts)
        out = Piece(np.concatenate(verts), np.concatenate(corners), np.concatenate(uvs), np.concatenate(weights), np.concatenate(colours))
        out.normals = np.concatenate(normals)
        return out

    def arrays(self):
        """Unique (vertex, uv) pairs with triangle indices, as the graphics card wants them."""
        normals = self.compute_normals() if self.normals is None else self.normals
        corner = self.corners.reshape(-1)
        uv = np.round(self.uv.reshape(-1, 2), 6)
        key = np.concatenate([corner[:, None].astype(float), uv], 1)
        unique, inverse = np.unique(key, axis=0, return_inverse=True)
        source = unique[:, 0].astype(int)
        quads = inverse.reshape(-1, 4)
        tris = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
        v = self.verts[source]
        a, b, c = v[tris[:, 0]], v[tris[:, 1]], v[tris[:, 2]]
        tris = tris[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-12]
        weights = self.weights[source]
        top = np.argsort(-weights, 1)[:, :4]
        value = np.take_along_axis(weights, top, 1)
        value = value / np.maximum(value.sum(1, keepdims=True), 1e-9)
        whole = np.floor(value * 255 + 0.5).astype(int)
        whole[:, 0] += 255 - whole.sum(1)
        joints = np.where(whole > 0, top, 0)
        return {"source": source, "position": v.astype(np.float32), "normal": normals[source].astype(np.float32),
                "uv": np.stack([unique[:, 1], 1 - unique[:, 2]], 1).astype(np.float32),
                "joints": joints.astype(np.uint8), "weights": whole.astype(np.uint8),
                "colour": None if self.colour is None else (np.clip(self.colour[source], 0, 1) * 255 + 0.5).astype(np.uint8),
                "index": tris.astype(np.uint32)}


def _short(values):
    """Metres or unit normals as 16-bit fractions of 1, padded to a multiple of four bytes."""
    return np.concatenate([np.round(np.clip(values, -1, 1) * 32767).astype(np.int16), np.zeros((len(values), 1), np.int16)], 1)


def write_mesh(w, name, surfaces, skin, shapes=None):
    """Adds one skinned mesh node. `surfaces` is a list of (Piece, material name).

    `shapes` holds, for each surface, blend shapes as name -> movement of every vertex of its Piece."""
    primitives = []
    for k, (piece, material) in enumerate(surfaces):
        a = piece.arrays()
        uv = a["uv"]
        if uv.min() >= 0 and uv.max() <= 1:
            uv_at = w.add(np.round(uv * 65535).astype(np.uint16), "VEC2", 34962, normalized=True)
        else:  # tiling cloth
            uv_at = w.add(uv, "VEC2", 34962)
        if material in ("skin", "eye"):
            normal_at = w.add(_short(a["normal"]), "VEC3", 34962, normalized=True, stride=8)
        else:
            small = np.concatenate([np.round(a["normal"] * 127).astype(np.int8), np.zeros((len(a["normal"]), 1), np.int8)], 1)
            normal_at = w.add(small, "VEC3", 34962, normalized=True, stride=4)
        attributes = {"POSITION": w.add(a["position"], "VEC3", 34962, bounds=True), "NORMAL": normal_at,
                      "TEXCOORD_0": uv_at, "JOINTS_0": w.add(a["joints"], "VEC4", 34962),
                      "WEIGHTS_0": w.add(a["weights"], "VEC4", 34962, normalized=True)}
        if a["colour"] is not None:
            attributes["COLOR_0"] = w.add(a["colour"], "VEC4", 34962, normalized=True)
        index = a["index"].reshape(-1)
        if len(a["position"]) < 65536:
            index = index.astype(np.uint16)
        primitives.append({"attributes": attributes, "indices": w.add(index, "SCALAR", 34963), "material": w.material(material)})
        if shapes:
            base, targets = piece.compute_normals(weld=False), []
            for moved in shapes[k].values():
                bent = Piece(piece.verts + moved, piece.corners, piece.uv, piece.weights)
                turn = bent.compute_normals(weld=False) - base
                turn[np.abs(turn).max(1) < 0.010] = 0
                step = np.where(np.abs(moved).max(1, keepdims=True) < 0.00005, 0, moved)
                targets.append({"POSITION": w.sparse(step[a["source"]]), "NORMAL": w.sparse(turn[a["source"]])})
            primitives[-1]["targets"] = targets
    mesh = {"name": name, "primitives": primitives}
    if shapes:
        mesh["weights"] = [0.0] * len(shapes[0])
        mesh["extras"] = {"targetNames": list(shapes[0])}
    w.json["meshes"].append(mesh)
    node = w.node(name=name, mesh=len(w.json["meshes"]) - 1, skin=skin)
    w.json["scenes"][0]["nodes"].append(node)
