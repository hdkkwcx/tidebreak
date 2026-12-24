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


def read_clips(source, paths):
    """Every clip as {name: {(bone, path): (times, values, interpolation)}}, plus the largest limb stretch left out."""
    clips, dropped = {}, 0.0
    for path in paths:
        g = Reader(path)
        nodes = g.json["nodes"]
        for clip in g.json["animations"]:
            if clip["name"] in clips:
                continue
            tracks = clips[clip["name"]] = {}
            for channel in clip["channels"]:
                name = nodes[channel["target"]["node"]].get("name", "")
                name = RENAME.get(name, name)
                kind = channel["target"]["path"]
                if name not in source.parent or kind == "scale":
                    continue
                sampler = clip["samplers"][channel["sampler"]]
                t, v = g.accessor(sampler["input"]), g.accessor(sampler["output"])
                if kind == "translation" and name not in ("root", "pelvis"):
                    dropped = max(dropped, float(np.abs(v - v[0]).max()))
                    continue
                tracks[(name, kind)] = (t, v, sampler.get("interpolation", "LINEAR"))
    return clips, dropped


def write_clips(w, source, paths):
    """Merges clip files onto one set of bone names, keeping rotations plus root and pelvis movement."""
    w.json["animations"] = []
    target = {n["name"]: i for i, n in enumerate(w.json["nodes"]) if "name" in n}
    clips, dropped = read_clips(source, paths)
    add_everyday_clips(source, clips)
    for name, tracks in clips.items():
        out = {"name": name, "samplers": [], "channels": []}
        times = {}
        for (bone, kind), (t, v, interpolation) in tracks.items():
            if len(v) > 2 and np.abs(v - v[0]).max() < 1e-5:
                t, v = t[[0, -1]], v[[0, -1]]
            key = t.tobytes()
            if key not in times:
                times[key] = w.add(t.astype(np.float32), "SCALAR", bounds=True)
            wide = "VEC4" if kind == "rotation" else "VEC3"
            out["samplers"].append({"input": times[key], "output": w.add(v.astype(np.float32), wide), "interpolation": interpolation})
            out["channels"].append({"sampler": len(out["samplers"]) - 1, "target": {"node": target[bone], "path": kind}})
        w.json["animations"].append(out)
    return list(clips), dropped


def pose_at(source, tracks, times):
    """World rotations and positions of every bone at the given times."""
    rot, pos = {}, {}
    for bone in source.names:
        parent = source.parent[bone]
        r = source.rot[bone] if parent is None else source.rot[parent].T @ source.rot[bone]
        p = source.pos[bone] if parent is None else source.rot[parent].T @ (source.pos[bone] - source.pos[parent])
        r, p = np.repeat(r[None], len(times), 0), np.repeat(p[None], len(times), 0)
        if (bone, "rotation") in tracks:
            t, q = tracks[(bone, "rotation")][:2]
            q = q.astype(float)
            q[1:] *= np.cumprod(np.where((q[1:] * q[:-1]).sum(1) < 0, -1, 1))[:, None]
            q = np.stack([np.interp(times, t, q[:, k]) for k in range(4)], 1)
            r = quat_matrix(q / np.linalg.norm(q, axis=1, keepdims=True))
        if (bone, "translation") in tracks:
            t, v = tracks[(bone, "translation")][:2]
            p = np.stack([np.interp(times, t, v[:, k]) for k in range(3)], 1)
        rot[bone] = r if parent is None else rot[parent] @ r
        pos[bone] = p if parent is None else pos[parent] + np.einsum("nij,nj->ni", rot[parent], p)
    return rot, pos


FINGERS = ("thumb", "index", "middle", "ring", "pinky")


def open_hands(clips, tracks, amount):
    """Loosens clenched fists towards the flat hand of the T-pose clip."""
    flat = next(v for k, v in clips.items() if k.startswith("A_TPose"))
    for (bone, kind), (t, q, how) in list(tracks.items()):
        if kind == "rotation" and bone.startswith(FINGERS) and (bone, kind) in flat:
            to = flat[(bone, kind)][1][0].astype(float)
            to = to * np.where((q @ to) < 0, -1, 1)[:, None]
            mixed = q * (1 - amount) + to * amount
            tracks[(bone, kind)] = (t, mixed / np.linalg.norm(mixed, axis=1, keepdims=True), how)


def close_stance(source, tracks, width=0.58, stride=0.32):
    """Brings the feet of a standing clip under the hips, solving both legs again."""
    end = max(t[-1] for t, _, _ in tracks.values())
    times = np.linspace(0, end, max(2, int(end * 30) + 1))
    rot, pos = pose_at(source, tracks, times)
    ankles = {s: pos[f"foot_{s}"].copy() for s in "lr"}
    middle = (ankles["l"] + ankles["r"]).mean(0) / 2
    for s in "lr":
        ankles[s][:, 0] = middle[0] + (ankles[s][:, 0] - middle[0]) * width
        ankles[s][:, 2] = middle[2] + (ankles[s][:, 2] - middle[2]) * stride
    # The hips move over the feet and rise until the longer leg is almost straight.
    shift = np.array([0.0, 0.0, (middle[2] + 0.015 - pos["pelvis"][:, 2].mean())])
    length = {s: (np.linalg.norm(pos[f"calf_{s}"] - pos[f"thigh_{s}"], axis=1)[0], np.linalg.norm(pos[f"foot_{s}"] - pos[f"calf_{s}"], axis=1)[0]) for s in "lr"}
    for step in np.linspace(0.08, -0.08, 161):
        shift[1] = step
        if all((np.linalg.norm(pos[f"thigh_{s}"] + shift - ankles[s], axis=1) < 0.992 * sum(length[s])).all() for s in "lr"):
            break
    new = {}
    for s in "lr":
        thigh, calf, foot = f"thigh_{s}", f"calf_{s}", f"foot_{s}"
        upper, lower = length[s]
        turned = {bone: [] for bone in (thigh, calf, foot)}
        for k in range(len(times)):
            hip, goal = pos[thigh][k] + shift, ankles[s][k]
            reach = np.linalg.norm(goal - hip)
            along = (goal - hip) / reach
            pole = np.array([0.10 if s == "l" else -0.10, 0, 1.0])
            pole = unit(pole - along * (pole @ along))
            angle = np.arccos(np.clip((upper ** 2 + reach ** 2 - lower ** 2) / (2 * upper * reach), -1, 1))
            knee = hip + (along * np.cos(angle) + pole * np.sin(angle)) * upper
            r1 = swing(pos[calf][k] - pos[thigh][k], knee - hip) @ rot[thigh][k]
            r2 = swing(pos[foot][k] - pos[calf][k], goal - knee) @ rot[calf][k]
            turned[thigh].append(rot["pelvis"][k].T @ r1)
            turned[calf].append(r1.T @ r2)
            turned[foot].append(r2.T @ rot[foot][k])
        for bone, frames in turned.items():
            q = np.array([matrix_quat(m) for m in frames])
            q[1:] *= np.cumprod(np.where((q[1:] * q[:-1]).sum(1) < 0, -1, 1))[:, None]
            new[(bone, "rotation")] = (times, q, "LINEAR")
    hips = np.einsum("nji,nj->ni", rot["root"], pos["pelvis"] + shift - pos["root"])
    new[("pelvis", "translation")] = (times, hips, "LINEAR")
    tracks.update(new)


# Degrees to raise the gaze by. The library is posed for a fighter who watches the floor; these bring the eyes level, or in
# a run and a crouch a little below. Clips that start from another are raised by the same amount, so nothing jumps.
GAZE = {"Idle": 12.7, "Stand": 12.7, "Idle_Talking": 12.7, "Idle_TalkingPhone": 12, "Idle_FoldArms": 10.5, "Idle_Torch": 12.7, "Idle_Lantern": 12.7,
        "Idle_No": 12.7, "Yes": 12.7, "Interact": 12.7, "PickUp_Table": 8, "Consume": 10, "Idle_Rail": 20, "Idle_Rail_Call": 20, "Walk": 14.5,
        "Walk_Formal": 13, "Walk_Carry": -22, "Jog_Fwd": 17, "Sprint": 18, "Crouch_Idle": 34, "Crouch_Fwd": 33, "Pistol_Idle": 18.3, "Pistol_Aim_Neutral": 18.3,
        "Pistol_Shoot": 18.3, "Pistol_Reload": 14, "Punch_Jab": 16, "Punch_Cross": 18, "Punch_Enter": 16, "Push": 12, "Sitting_Idle": 10,
        "Sitting_Talking": 12, "Jump": 20, "Jump_Land": 14, "Jump_Start": 14, "Hit_Chest": 12.7, "Hit_Head": 12.7, "Dance": 10}


# Degrees to straighten the upper back by in everyday clips, which the library hunches like a boxer's.
UPRIGHT = {"Idle": 7, "Stand": 9, "Idle_Talking": 7, "Idle_TalkingPhone": 7, "Idle_FoldArms": 7, "Walk": 8, "Walk_Formal": 7, "Interact": 7,
           "Idle_No": 7, "Yes": 7}


def raise_gaze(source, tracks, degrees, back=0):
    """Tips neck and head back about the axis through the ears, keeping every other movement of the clip.

    `back` straightens the spine as well. The head ends up at the same angle either way."""
    end = max(float(t[-1]) for t, _, _ in tracks.values())
    times = np.linspace(0, end, max(2, int(round(end * 30)) + 1))
    rot, _ = pose_at(source, tracks, times)
    ears = np.einsum("nij,j->ni", np.einsum("nij,kj->nik", rot["Head"], source.rot["Head"]), np.array([1.0, 0, 0]))
    turned = {}
    chain = ("spine_02", "spine_03", "neck_01", "Head") if back else ("neck_01", "Head")
    for bone, angle in (("spine_02", back * 0.5), ("spine_03", back), ("neck_01", max(degrees * 0.45, back)), ("Head", degrees)):
        half = -np.radians(angle) / 2
        lift = quat_matrix(np.concatenate([ears * np.sin(half), np.full((len(times), 1), np.cos(half))], 1))
        turned[bone] = lift @ rot[bone]
    for bone in chain:
        above = source.parent[bone]
        q = np.array([matrix_quat(m) for m in np.einsum("nji,njk->nik", turned[above] if above in chain else rot[above], turned[bone])])
        q[1:] *= np.cumprod(np.where((q[1:] * q[:-1]).sum(1) < 0, -1, 1))[:, None]
        tracks[(bone, "rotation")] = (times, q, "LINEAR")


def add_everyday_clips(source, clips):
    """The library stands and walks like a fighter. Townspeople need closer feet and open hands."""
    for name in list(clips):
        short = name.replace("_Loop", "")
        if short == "Idle":
            clips[name.replace("Idle", "Stand")] = stand = dict(clips[name])
            open_hands(clips, stand, 0.62)
            close_stance(source, stand)
        elif short in ("Idle_Talking", "Idle_TalkingPhone", "Idle_FoldArms"):
            close_stance(source, clips[name])
        elif short in ("Walk", "Walk_Formal"):
            open_hands(clips, clips[name], 0.55)
    for name, tracks in clips.items():
        degrees = GAZE.get(name.replace("_Loop", ""))
        if degrees:
            raise_gaze(source, tracks, degrees, UPRIGHT.get(name.replace("_Loop", ""), 0))


def gait_speeds(source, path):
    """Ground speed in m/s that each travelling clip is animated for, from how fast the planted foot slides back."""
    speeds = {}
    for name, tracks in read_clips(source, [path])[0].items():
        name = name.replace("_Loop", "")
        if not name.startswith(("Walk", "Jog", "Sprint", "Crouch_Fwd", "Zombie_Walk")):
            continue
        times = np.linspace(0, max(float(t[-1]) for t, _, _ in tracks.values()), 121)
        _, pos = pose_at(source, tracks, times)
        slides = []
        for side in "lr":
            foot = pos[f"ball_{side}"]
            low = foot[:, 1] < foot[:, 1].min() + 0.012
            back = -np.gradient(foot[:, 2], times)
            slides.append(back[low & (back > 0)])
        speeds[name] = round(float(np.median(np.concatenate(slides))), 3)
    return speeds
