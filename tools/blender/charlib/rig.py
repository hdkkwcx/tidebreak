"""The shared skeleton and clip set.

Every body uses the Unreal-style bone names and bone axes of the CC0 animation library, with joints placed inside the
MakeHuman body. Clips store absolute bone rotations, so they play on any body without a separate retarget: only the
bind pose has to express each body's natural stance in those axes.
"""
import numpy as np

from .gltf import Reader

RENAME = {"DEF-hips": "pelvis", "DEF-spine.001": "spine_01", "DEF-spine.002": "spine_02", "DEF-spine.003": "spine_03",
          "DEF-neck": "neck_01", "DEF-head": "Head"}
for _side, _s in (("L", "l"), ("R", "r")):
    for _old, _new in (("shoulder", "clavicle"), ("upper_arm", "upperarm"), ("forearm", "lowerarm"), ("hand", "hand"),
                       ("thigh", "thigh"), ("shin", "calf"), ("foot", "foot"), ("toe", "ball")):
        RENAME[f"DEF-{_old}.{_side}"] = f"{_new}_{_s}"
    for _finger in ("index", "middle", "ring", "pinky", "thumb"):
        for _n in ("01", "02", "03"):
            _stem = "thumb" if _finger == "thumb" else "f_" + _finger
            RENAME[f"DEF-{_stem}.{_n}.{_side}"] = f"{_finger}_{_n}_{_s}"


def quat_matrix(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
                     np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
                     np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


def matrix_quat(m):
    """Shepperd's method for one 3x3 matrix, returned as x, y, z, w."""
    t = np.trace(m)
    picks = [m[0, 0], m[1, 1], m[2, 2], t]
    k = int(np.argmax(picks))
    if k == 3:
        q = np.array([m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], 1 + t])
    else:
        i, j, n = k, (k + 1) % 3, (k + 2) % 3
        q = np.zeros(4)
        q[i] = 1 + m[i, i] - m[j, j] - m[n, n]
        q[j] = m[j, i] + m[i, j]
        q[n] = m[n, i] + m[i, n]
        q[3] = m[n, j] - m[j, n]
    return q / np.linalg.norm(q)


def unit(v):
    return v / np.linalg.norm(v)


def swing(a, b):
    """The smallest rotation taking direction a to direction b."""
    a, b = unit(a), unit(b)
    c = np.cross(a, b)
    d = float(a @ b)
    k = np.array([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]])
    return np.eye(3) + k + k @ k / (1 + d)


def frame(forward, side):
    f = unit(forward)
    n = unit(np.cross(f, side))
    return np.stack([f, np.cross(n, f), n], 1)


class SourceRig:
    """Rest pose of the animation library's skeleton."""

    def __init__(self, path):
        g = Reader(path)
        nodes = g.json["nodes"]
        self.names, self.parent, self.rot, self.pos = [], {}, {}, {}

        def walk(i, parent, r, p):
            node = nodes[i]
            name = node.get("name", "")
            name = RENAME.get(name, name)
            r2 = r @ quat_matrix(node.get("rotation", [0, 0, 0, 1]))
            p2 = p + r @ np.array(node.get("translation", [0, 0, 0]), float)
            keep = name == "root" or parent is not None and "leaf" not in name
            if keep:
                self.names.append(name)
                self.parent[name] = parent
                self.rot[name], self.pos[name] = r2, p2
            for child in node.get("children", []):
                walk(child, name if keep else parent, r2, p2)

        for i in g.json["scenes"][0]["nodes"]:
            walk(i, None, np.eye(3), np.zeros(3))


def fit_skeleton(data, source, raw, ground):
    """Bind rotation and joint position (metres) of every bone for one body."""
    point = {}
    for bone in source.names:
        key = {"Head": "head"}.get(bone, bone)
        if key in data.rig:
            point[bone] = (data.rig_point(raw, data.rig[key]["head"]) - [0, ground, 0]) * 0.1
    s, sp = source.rot, source.pos
    hips = (point["thigh_l"] + point["thigh_r"]) / 2
    source_hips = (sp["thigh_l"] + sp["thigh_r"]) / 2
    scale = hips[1] / source_hips[1]
    pos = dict(point)
    pos["root"] = np.zeros(3)
    pos["pelvis"] = hips + (sp["pelvis"] - source_hips) * scale
    pos["pelvis"][0] = 0.0
    turn = {b: np.eye(3) for b in source.names}
    for side in "lr":
        for bone, tip in ((f"upperarm_{side}", f"lowerarm_{side}"), (f"lowerarm_{side}", f"hand_{side}"),
                          (f"thigh_{side}", f"calf_{side}"), (f"calf_{side}", f"foot_{side}")):
            turn[bone] = swing(sp[tip] - sp[bone], pos[tip] - pos[bone])
        hand, index, middle, pinky = (f"{n}_{side}" for n in ("hand", "index_01", "middle_01", "pinky_01"))
        theirs = frame(sp[middle] - sp[hand], sp[index] - sp[pinky])
        ours = frame(pos[middle] - pos[hand], pos[index] - pos[pinky])
        turn[hand] = ours @ theirs.T
        for finger in ("index", "middle", "ring", "pinky", "thumb"):
            turn[f"{finger}_01_{side}"] = turn[hand]
            for a, b in (("01", "02"), ("02", "03")):
                one, two = f"{finger}_{a}_{side}", f"{finger}_{b}_{side}"
                base = turn[hand] if a == "01" else turn[f"{finger}_01_{side}"]
                turn[one] = swing(base @ (sp[two] - sp[one]), pos[two] - pos[one]) @ base
            turn[f"{finger}_03_{side}"] = turn[f"{finger}_02_{side}"]
        toe, ankle = pos[f"ball_{side}"] - pos[f"foot_{side}"], sp[f"ball_{side}"] - sp[f"foot_{side}"]
        flat = np.array([1.0, 0, 1.0])
        turn[f"foot_{side}"] = turn[f"ball_{side}"] = swing(ankle * flat, toe * flat)
    rot = {b: turn[b] @ s[b] for b in source.names}
    return rot, pos, scale


def write_skeleton(w, source, rot, pos):
    """Adds the bone nodes and skin. Returns (skin index, bone order)."""
    index = {}
    for bone in source.names:
        parent = source.parent[bone]
        if parent is None:
            local_r, local_p = rot[bone], pos[bone]
        else:
            local_r = rot[parent].T @ rot[bone]
            local_p = rot[parent].T @ (pos[bone] - pos[parent])
        index[bone] = w.node(name=bone, translation=[float(x) for x in local_p],
                             rotation=[float(x) for x in matrix_quat(local_r)])
        if parent is None:
            w.json["scenes"][0]["nodes"].append(index[bone])
        else:
            w.json["nodes"][index[parent]].setdefault("children", []).append(index[bone])
    inverse = np.zeros((len(source.names), 4, 4), np.float32)
    for i, bone in enumerate(source.names):
        m = np.eye(4)
        m[:3, :3] = rot[bone].T
        m[:3, 3] = -rot[bone].T @ pos[bone]
        inverse[i] = m.T  # glTF is column-major
    matrices = w.add(inverse.reshape(-1, 16), "MAT4")
    w.json["skins"].append({"joints": [index[b] for b in source.names], "inverseBindMatrices": matrices, "skeleton": index["root"]})
    return len(w.json["skins"]) - 1, source.names


def write_clips(w, source, paths):
    """Merges clip files onto one set of bone names, keeping rotations plus root and pelvis movement."""
    w.json["animations"] = []
    target = {n["name"]: i for i, n in enumerate(w.json["nodes"]) if "name" in n}
    seen, dropped = set(), 0.0
    for path in paths:
        g = Reader(path)
        nodes = g.json["nodes"]
        for clip in g.json["animations"]:
            if clip["name"] in seen:
                continue
            seen.add(clip["name"])
            out = {"name": clip["name"], "samplers": [], "channels": []}
            times = {}
            for channel in clip["channels"]:
                name = nodes[channel["target"]["node"]].get("name", "")
                name = RENAME.get(name, name)
                kind = channel["target"]["path"]
                if name not in target or kind == "scale":
                    continue
                sampler = clip["samplers"][channel["sampler"]]
                t, v = g.accessor(sampler["input"]), g.accessor(sampler["output"])
                if kind == "translation" and name not in ("root", "pelvis"):
                    dropped = max(dropped, float(np.abs(v - v[0]).max()))
                    continue
                if len(v) > 2 and np.abs(v - v[0]).max() < 1e-5:
                    t, v = t[[0, -1]], v[[0, -1]]
                key = t.tobytes()
                if key not in times:
                    times[key] = w.add(t.astype(np.float32), "SCALAR", bounds=True)
                wide = "VEC4" if kind == "rotation" else "VEC3"
                out["samplers"].append({"input": times[key], "output": w.add(v.astype(np.float32), wide),
                                        "interpolation": sampler.get("interpolation", "LINEAR")})
                out["channels"].append({"sampler": len(out["samplers"]) - 1, "target": {"node": target[name], "path": kind}})
            w.json["animations"].append(out)
    return seen, dropped


def gait_speeds(source, path):
    """Ground speed in m/s that each travelling clip is animated for, from how fast the planted foot slides back."""
    g = Reader(path)
    nodes = g.json["nodes"]
    speeds = {}
    for clip in g.json["animations"]:
        name = clip["name"].replace("_Loop", "")
        if not name.startswith(("Walk", "Jog", "Sprint", "Crouch_Fwd", "Zombie_Walk")):
            continue
        tracks, end = {}, 0.0
        for channel in clip["channels"]:
            sampler = clip["samplers"][channel["sampler"]]
            t = g.accessor(sampler["input"])
            end = max(end, float(t[-1]))
            bone = nodes[channel["target"]["node"]].get("name", "")
            tracks[(RENAME.get(bone, bone), channel["target"]["path"])] = (t, g.accessor(sampler["output"]))
        times = np.linspace(0, end, 121)
        rot, pos = {}, {}
        for bone in source.names:
            parent = source.parent[bone]
            rest_r = source.rot[bone] if parent is None else source.rot[parent].T @ source.rot[bone]
            rest_p = source.pos[bone] if parent is None else source.rot[parent].T @ (source.pos[bone] - source.pos[parent])
            r = np.repeat(rest_r[None], len(times), 0)
            p = np.repeat(rest_p[None], len(times), 0)
            if (bone, "rotation") in tracks:
                t, q = tracks[(bone, "rotation")]
                q = q.astype(float)
                flips = np.cumprod(np.where((q[1:] * q[:-1]).sum(1) < 0, -1, 1))
                q[1:] *= flips[:, None]
                q = np.stack([np.interp(times, t, q[:, k]) for k in range(4)], 1)
                r = quat_matrix(q / np.linalg.norm(q, axis=1, keepdims=True))
            if (bone, "translation") in tracks:
                t, v = tracks[(bone, "translation")]
                p = np.stack([np.interp(times, t, v[:, k]) for k in range(3)], 1)
            if parent is None:
                rot[bone], pos[bone] = r, p
            else:
                rot[bone] = rot[parent] @ r
                pos[bone] = pos[parent] + np.einsum("nij,nj->ni", rot[parent], p)
        slides = []
        for side in "lr":
            foot = pos[f"ball_{side}"]
            low = foot[:, 1] < foot[:, 1].min() + 0.012
            back = -np.gradient(foot[:, 2], times)
            slides.append(back[low & (back > 0)])
        speeds[name] = round(float(np.median(np.concatenate(slides))), 3)
    return speeds
