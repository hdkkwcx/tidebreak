"""Builds every character asset in assets/characters from CC0 sources.

    blender -b -P tools/blender/build_characters.py            # everything
    blender -b -P tools/blender/build_characters.py -- --only=ines,m_slim --skip-textures
    blender -b -P tools/blender/build_characters.py -- --pack="<unpacked Universal Base Characters folder>"

Sources (all CC0, see docs/CREDITS.md) are downloaded once to build/makehuman. Bodies, faces, outfits, hats, straps and
all colouring are put together here; see tools/blender/charlib.
"""
import json
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402

from charlib import garments as g  # noqa: E402
from charlib import images as im  # noqa: E402
from charlib import kits, mh, pack, people, rig  # noqa: E402
from charlib.garments import SYSTEM, clearance, hem, paint, select, tuck  # noqa: E402
from charlib.gltf import Reader, Writer  # noqa: E402
from charlib.mesh import Piece, write_mesh  # noqa: E402

# What the game needs to know about this body set. CharacterModel holds no names of its own, so another set only needs
# another folder with a manifest like this one.
SET = {
    "clips": "res://assets/characters/clips.glb",
    "textures": ["res://assets/characters/textures/"],
    "lead": "ines",
    # Garments that leave forearms or shins bare, and the skin pieces that then show. The first entry is the fallback.
    "skin_pieces": [{"mesh": "hands", "unless": ["tee", "dungarees", "ines_jacket"]}, {"mesh": "arms", "with": ["tee", "dungarees", "ines_jacket"]},
                    {"mesh": "legs", "with": ["skirt", "skirt_long"]}],
    "gloss": {"hard": 0.85, "boots": 0.45, "shoes01": 0.5, "shoes02": 0.3},
    "always_patterned": ["hivis", "duty", "ines_jacket"],
    "far_trim": {"hivis": 0.3},  # share of the third colour to blend in once stripes are too small to see
    # Skin maps by sex, origin and age. Tones up to `to` use the map, tinted between the two colours.
    "skins": [{"to": 0.55, "map": "skin_{sex}_{origin}_{age}.jpg", "from_tint": [1.02, 1.0, 1.0], "to_tint": [0.66, 0.56, 0.49]},
              {"to": 1.0, "map": "skin_{sex}_african_{age}.jpg", "from_tint": [1.40, 1.60, 1.68], "to_tint": [0.88, 0.97, 1.02]}],
    "scalp": [0.35, 1.0],  # how strongly hair colour shades the scalp: shaved, and under hair
    "ages": [[34, "young"], [60, "middleage"], [200, "old"]],
    "faces": "face_{brow}.webp", "pores": "skin_n.webp", "pore_scale": 3.0, "pore_depth": 0.6, "eyes": "eye_{eyes}.webp", "lashes": "lash.webp",
}

# The same for people built from the Universal Base Characters pack. Garments and their textures are shared.
PACK_SET = {
    "textures": ["res://assets/characters/ubc/textures/", "res://assets/characters/textures/"],
    "skins": [{"to": 0.55, "map": "skin_{sex}_light.jpg", "from_tint": [1.02, 1.0, 1.0], "to_tint": [0.74, 0.64, 0.57]},
              {"to": 1.0, "map": "skin_{sex}_dark.jpg", "from_tint": [1.12, 1.10, 1.08], "to_tint": [0.72, 0.68, 0.66]}],
    "faces": "face_{sex}.webp", "age_map": "age_{sex}.webp", "pores": "skin_{sex}_n.webp", "pore_scale": 1.0, "pore_depth": 1.0,
    "scalp": [0.30, 0.0],
    "sliders": {name: spread for name, spread in pack.SLIDERS.items() if spread},
    "hair_parts": pack.PARTS, "hat_hair": ["parted", "buzzed", "swept", "knot"], "rare_hair": {"m": ["long", "knot"]},
}

CACHE = ROOT / "build/makehuman"
OUT = ROOT / "assets/characters"
TEXTURES = OUT / "textures"
PACK_OUT = OUT / "ubc"
PACKS = ["makehuman_system_assets", "shirts01", "suits01", "skirts01", "shoes01"]
MPFB = "https://codeload.github.com/makehumancommunity/mpfb2/zip/refs/heads/master"
HAIR = "makehuman_system_assets/hair/"

HAIR_STYLES = {
    "m": ["short01", "short02", "short04", "afro01", "ponytail01"],
    "f": ["bob01", "bob02", "ponytail01", "braid01", "long01", "short03", "short04", "afro01", "knot"],
}
# First-time import settings: video memory compression with mipmaps.
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map={normal}
mipmaps/generate=true
mipmaps/limit=-1
detect_3d/compress_to=0
"""
FAR_TRIANGLES = {"head": 420, "hair": 260, "arms": 200, "hands": 130, "legs": 60, "shoes": 120, "hat": 90, "default": 330}


def fetch():
    """Downloads the CC0 sources once."""
    (CACHE / "packs").mkdir(parents=True, exist_ok=True)
    (ROOT / "build/.gdignore").touch()
    jobs = [(MPFB, CACHE / "mpfb2", "/src/mpfb/data/")]
    for pack in PACKS:
        jobs.append((f"https://files.makehumancommunity.org/asset_packs/{pack}/{pack}_cc0.zip", CACHE / "packs" / pack, ""))
    for url, folder, wanted in jobs:
        if folder.exists():
            continue
        print("Downloading", url)
        archive = CACHE / (folder.name + ".zip")
        urllib.request.urlretrieve(url, archive)
        with zipfile.ZipFile(archive) as z:
            z.extractall(folder, [n for n in z.namelist() if wanted in n and ".." not in n])
        archive.unlink()


def import_settings(folder):
    for path in list(folder.glob("*.webp")) + list(folder.glob("*.jpg")):
        settings = path.with_name(path.name + ".import")
        if not settings.exists():
            settings.write_text(IMPORT.format(normal=1 if path.stem.endswith("_n") else 2))


def labels(piece, wanted):
    label = piece.shells()
    return piece.keep_faces(np.isin(label[piece.corners[:, 0]], wanted))


def uv_part(piece, test):
    middle = piece.uv.mean(1)
    return piece.keep_faces(test(middle[:, 0], 1 - middle[:, 1]))


class Builder:
    def __init__(self, pack_folder=None):
        self.data = mh.Data(CACHE)
        self.source = rig.SourceRig(OUT / "ual2.glb")
        self.wardrobe = g.Wardrobe(self.data)
        self.out = PACK_OUT if pack_folder else OUT
        self.pack = pack.Pack(pack_folder, self.source.names) if pack_folder else None
        self.shapes = None  # blend shapes of the head being written

    def body(self, name):
        return pack.PackBody(self.data, self.source, name, self.pack) if self.pack else people.Body(self.data, self.source, name)

    def heads(self, body, rng):
        """Yields (head, all surfaces of the head mesh, origin label)."""
        if self.pack:
            # One head per body; the face sliders are blend shapes, so every person can have their own.
            head, eyes, brows = body.head(None), body.on_head(self.pack.eyes[body.sex], body.sex), body.brow_piece.copy()
            brows.colour = np.tile([0.0, 0, 0, 1], (len(brows.verts), 1))
            self.shapes = [body.shapes(p.verts, part) for p, part in ((head, "skin"), (eyes, "eyes"), (brows, "brows"))]
            self.shapes = [{name: shape[name] for name in pack.SLIDERS} for shape in self.shapes]
            yield head, [(head, "skin"), (eyes, "eye"), (brows, "hair_strands1" if body.sex == "m" else "hair_strands2")], "any"
            return
        eye_file = "makehuman_system_assets/eyes/low-poly/low-poly.mhclo"
        lash_file = "makehuman_system_assets/eyelashes/eyelashes01/eyelashes01.mhclo"
        for mix in [people.INES_MIX] if body.name == "ines" else people.HEADS:
            raw = body.face(mix, people.INES_FACE if body.name == "ines" else people.random_sliders(rng))
            head = body.head(raw)
            eyes, lashes = self.wardrobe.fit(body, eye_file, raw), self.wardrobe.fit(body, lash_file, raw)
            for p in (eyes, lashes):
                g.rigid(p, body, "Head")
            yield head, [(head, "skin"), (eyes, "eye"), (lashes, "lash")], max(mix, key=mix.get) if max(mix.values()) > 0.5 else "mixed"

    # ---- outfit pieces -------------------------------------------------------------------------------------------

    def pieces(self, body):
        """All outfit pieces for a body: name -> (piece, texture kit)."""
        fit = lambda name, folder=SYSTEM: self.wardrobe.fit(body, f"{folder}{name}/{name}.mhclo")
        skin = body.skin()
        tree = g.bvh(skin)
        waist = body.pos["pelvis"][1] + 0.02
        woman = body.sex == "f"
        out = {}

        def top(piece, least=0.010, hem_at=True):
            low = people.smoothstep(waist + 0.10, waist - 0.02, piece.verts[:, 1])
            clearance(piece, tree, least + 0.011 * low)
            return hem(piece, body_tree=tree) if hem_at else piece

        def bottom(piece):
            clearance(piece, tree, 0.006)
            high = people.smoothstep(waist - 0.07, waist - 0.01, piece.verts[:, 1])
            tuck(piece, tree, 0.005, high)
            return hem(piece, 0.004, body_tree=tree)

        field = fit("male_casualsuit05")
        coat = top(paint(labels(field, [236])), 0.018)
        inner = top(paint(labels(field, [0, 1545]), b=1), 0.009)
        out["jacket"] = (Piece.join([coat, inner]), "field")
        out["jeans"] = (bottom(paint(labels(field, [1918]))), "field")
        if woman:
            casual = fit("female_casualsuit01")
            out["jeans"] = (bottom(paint(labels(casual, [1311]))), "casual_f")
            tee = labels(casual, [0])
            out["tee"] = (top(paint(tee.copy())), "casual_f")
            elegant = fit("female_elegantsuit01")
            out["shirt"] = (top(paint(labels(elegant, [395]))), "elegant_f")
            pencil = labels(elegant, [0])
            hip = body.pos["thigh_l"][1]
            pencil.verts[:, 1] -= np.clip(hip - pencil.verts[:, 1], 0, None) * 0.16
            pencil = clearance(g.skirt_weights(paint(pencil), body), tree, 0.008)
            tuck(pencil, tree, 0.005, people.smoothstep(waist - 0.07, waist - 0.01, pencil.verts[:, 1]))
            out["skirt"] = (hem(pencil, 0.004), "elegant_f")
            full = simplify(self.wardrobe.fit(body, "skirts01/clothes/toigo_long_full_skirt/toigo_long_full_skirt.mhclo"), 0.55)
            full.verts[:, 1] += np.clip(hip - full.verts[:, 1], 0, None) * 0.22  # mid-calf, so shoes show
            tuck(full, tree, 0.005, people.smoothstep(waist - 0.07, waist - 0.01, full.verts[:, 1]))
            out["skirt_long"] = (hem(g.skirt_weights(paint(full), body), 0.004), "skirt_long")
        else:
            tee = labels(fit("male_casualsuit04"), [0])
            out["tee"] = (top(paint(tee.copy())), "tee")
            out["shirt"] = (top(paint(labels(fit("male_casualsuit03"), [0]))), "stripe")
        out["sweater"] = (top(paint(self.wardrobe.fit(body, "shirts01/clothes/toigo_fisherman_sweater/toigo_fisherman_sweater.mhclo")), 0.013), "sweater")

        denim = fit("male_casualsuit01")  # finer than anything else here, and its folds are in the normal map as well
        out["workshirt"] = (top(paint(simplify(uv_part(denim, lambda u, t: ((u < 0.355) | (u > 0.715)) & ~((u < 0.31) & (t < 0.27))), 0.55))), "denim")
        work = simplify(uv_part(denim, lambda u, t: (u > 0.355) & (u < 0.715)), 0.55)
        out["worktrousers"] = (bottom(paint(work.copy())), "denim")

        overall = fit("male_worksuit01")
        bib = clearance(paint(simplify(labels(overall, [1119, 3616, 3665, 3714]), 0.6)), tree, 0.014)
        under = clearance(paint(labels(overall, [0]), b=1), tree, 0.007)
        out["dungarees"] = (Piece.join([hem(bib, body_tree=tree), hem(under, body_tree=tree)]), "overall")

        suit_file = "toigo_female_suit_2" if woman else "toigo_male_suit_3"
        suit = self.wardrobe.fit(body, f"suits01/clothes/{suit_file}/{suit_file}.mhclo")
        split = suit.shells()
        big = [s for s in np.unique(split) if (split == s).sum() > 60]
        jacket_id = max(big, key=lambda s: (split == s).sum())
        trouser_id = next(s for s in big if s != jacket_id and (split == s).sum() > 1500)
        size = {s: (split == s).sum() for s in big}
        shirt_ids = [s for s in big if size[s] in (766, 96)]
        tie_id = [s for s in big if size[s] == 675]
        coat = top(paint(simplify(labels(suit, [jacket_id]), 0.5)), 0.016, hem_at=False)
        buttons = paint(simplify(labels(suit, [s for s in big if size[s] == 65]), 0.35))
        shirt = clearance(paint(labels(suit, shirt_ids), b=1), tree, 0.007)
        tie = paint(labels(suit, tie_id), c=1)
        out["suit"] = (Piece.join([coat, buttons, shirt, tie] if not woman else [coat, buttons, shirt]), "suit")
        out["trousers"] = (bottom(paint(simplify(labels(suit, [trouser_id]), 0.6))), "suit")

        shirt, shirt_kit = self.uniform(body, tree, out["shirt"])

        # Shoes. Socks belong to the shoe model and take the second colour.
        for name, item in (("shoes", "shoes01"), ("trainers", "shoes02")):
            shoe = fit(item)
            sizes = shoe.shells()
            sock = [s for s in np.unique(sizes) if (sizes == s).sum() == 144]
            tuck(shoe, tree, 0.0015, np.isin(sizes, sock).astype(float))  # slim trousers go over socks
            out[name] = (paint(shoe, b=np.isin(sizes, sock).astype(float)), item)
        boot = simplify(self.wardrobe.fit(body, "shoes01/clothes/toigo_ankle_boots_male/toigo_ankle_boots_male.mhclo"), 0.6)
        out["boots"] = (paint(boot.copy()), "boots")
        out["boots_tall"] = (self.tall_boots(body, boot), "boots")
        out["worktrousers_tucked"] = (self.tucked(body, bottom(paint(work.copy()))), "denim")

        # Over-layers modelled here.
        # Always grown from the men's shirt, whose UV layout the vest maps are painted for.
        shell = clearance(labels(fit("male_casualsuit04"), [0]), tree, 0.012)
        tops = [g.bvh(out[name][0]) for name in ("workshirt", "sweater", "shirt", "tee")] + [g.bvh(Piece.join(shirt))]
        clear = lambda p, gap: [clearance(p, t, gap - 0.009 * people.smoothstep(body.neck[1] - 0.15, body.neck[1] - 0.07, p.verts[:, 1])) for t in tops] and p
        out["hivis"] = (hem(g.above_hem(g.even_rim(clear(g.vest(body, shell, tree, 0.024, 0.100), 0.021), 12), waist + 0.17), 0.006, 0.02), "hivis")
        duty = clearance(g.vest(body, shell, tree, 0.026, 0.088), tops[-1], 0.010)
        g.above_hem(g.even_rim(duty, 12), waist + 0.17)
        for part in shirt[:3]:  # all but the collar
            g.press_under(part, g.bvh(duty), tree)
        shirt[:3] = [g.drop_covered(part, duty, 0.03) for part in shirt[:3]]  # the uniform is never worn without the vest
        out["uniform"] = [(shirt[0], shirt_kit), (Piece.join(shirt[1:]), "suit")]
        out["duty"] = (Piece.join([hem(duty, 0.008, 0.02)] + self.duty_kit(body, duty)), "duty")
        belt = self.belt(body, g.bvh(out["trousers"][0]))
        out["dutybelt"] = (belt, "weave")
        return out

    def uniform(self, body, tree, shirt):
        """The constable's shirt: an ordinary one whose open collar is replaced by a buttoned collar and tie."""
        neck = body.neck
        plain, kit = shirt
        centre = plain.verts[plain.corners].mean(1)
        away = np.hypot(centre[:, 0], centre[:, 2] - neck[2])
        collar = (away < 0.105) & (centre[:, 1] > neck[1] - 0.045)
        opening = (centre[:, 2] > neck[2]) & (np.abs(centre[:, 0]) < np.clip((centre[:, 1] - (neck[1] - 0.30)) * 0.30, 0, 0.075))
        plain = g.even_rim(plain.keep_faces(~(collar | opening)), 4)
        suit = self.wardrobe.fit(body, "suits01/clothes/toigo_male_suit_3/toigo_male_suit_3.mhclo")
        split = suit.shells()
        size = {s: (split == s).sum() for s in np.unique(split)}
        front = labels(suit, [s for s in size if size[s] in (766, 96)])  # only for the place of plain cloth on the texture
        tie = paint(labels(suit, [s for s in size if size[s] == 675]), b=1)
        tie.verts[:, 1] += neck[1] + 0.004 - tie.verts[:, 1].max()  # the knot sits against the collar band
        clearance(tie, tree, 0.017)
        collar = g.collar(body, tree, body.head(None))
        # Cloth over the upper chest and shoulders fills what the open collar left bare.
        under = body.skin()
        centre = under.verts[under.corners].mean(1)
        arm = sum(under.weights[:, body.index[f"{b}_{s}"]] for b in ("upperarm", "lowerarm", "hand") for s in "lr")
        rise = 0.018 - 0.030 * people.smoothstep(neck[2] - 0.03, neck[2] + 0.05, centre[:, 2])  # its edge stays inside the collar
        under = under.keep_faces((centre[:, 1] > neck[1] - 0.32) & (centre[:, 1] < neck[1] + rise) & (np.abs(centre[:, 0]) < 0.15) & (arm[under.corners].mean(1) < 0.4))
        under.verts += under.normals * 0.0065
        under.normals = None
        under.uv[:] = collar.uv[:] = front.uv[len(front.uv) // 2, 0]
        return [plain, paint(under), tie, collar], kit

    def tall_boots(self, body, boot):
        p = paint(boot.copy())
        for s, sign in (("l", 1), ("r", -1)):
            side = p.verts[:, 0] * sign > 0
            ankle, knee = body.pos[f"foot_{s}"], body.pos[f"calf_{s}"]
            top = p.verts[side, 1].max()
            start = ankle[1] + 0.02
            up = np.clip((p.verts[:, 1] - start) / (top - start), 0, 1) * side
            axis = ankle + (knee - ankle) * ((p.verts[:, 1] - ankle[1]) / (knee[1] - ankle[1]))[:, None]
            p.verts[:, 1] += up * 0.085
            moved = ankle + (knee - ankle) * ((p.verts[:, 1] - ankle[1]) / (knee[1] - ankle[1]))[:, None]
            out = p.verts - axis
            out[:, 1] = 0
            shift = moved - axis
            shift[:, 1] = 0
            p.verts += (shift + out * 0.22 * up[:, None]) * side[:, None]
        high = p.verts[:, 1] > body.pos["foot_l"][1] + 0.03
        p.weights[high] = g.nearest_weights(body, p.verts[high])
        return hem(p, 0.006, 0.02)

    def tucked(self, body, p):
        """Work trousers bunched into the tops of tall boots."""
        rest = p.verts.copy()
        for s, sign in (("l", 1), ("r", -1)):
            side = rest[:, 0] * sign > 0
            ankle, knee = body.pos[f"foot_{s}"], body.pos[f"calf_{s}"]
            rim = ankle[1] + 0.155
            t = ((rest[:, 1] - ankle[1]) / (knee[1] - ankle[1]))[:, None]
            axis = ankle + (knee - ankle) * t
            out = rest - axis
            out[:, 1] = 0
            radius = np.linalg.norm(out, axis=1)
            y = rest[:, 1]
            squeeze = np.where(y < rim + 0.12, rim - 0.035 + (y - (ankle[1] - 0.03)) / (rim + 0.15 - ankle[1]) * 0.155, y)
            squeeze = np.where(y < rim + 0.12, np.minimum(squeeze, y + 0.2), y)
            turn = np.arctan2(out[:, 0], out[:, 2])
            puff = 0.016 * np.exp(-((squeeze - rim - 0.035) / 0.03) ** 2) * (1 + 0.45 * np.sin(turn * 5 + squeeze * 60))
            inside = people.smoothstep(rim + 0.012, rim - 0.01, squeeze)
            want = (radius + puff) * (1 - inside) + np.minimum(radius, 0.044) * inside
            centre = ankle + (knee - ankle) * ((squeeze - ankle[1]) / (knee[1] - ankle[1]))[:, None]
            new = centre + out / np.maximum(radius, 1e-6)[:, None] * want[:, None]
            new[:, 1] = squeeze
            use = side & (y < rim + 0.12)
            p.verts[use] = new[use]
        low = p.verts[:, 1] < body.pos["foot_l"][1] + 0.4
        p.weights[low] = g.nearest_weights(body, p.verts[low])
        p.normals = None
        return p

    def duty_kit(self, body, vest):
        """Radio and pouches on the constable's vest."""
        tree = g.bvh(vest)
        chest = body.pos["spine_03"]
        extra = []
        for x, y, size, colour in ((0.085, 0.10, (0.075, 0.10, 0.03), 0), (-0.085, 0.115, (0.045, 0.085, 0.028), 1), (-0.085, 0.02, (0.085, 0.07, 0.03), 0), (0.085, -0.01, (0.085, 0.075, 0.032), 0)):
            hit = tree.ray_cast(Vector((x, chest[1] + y, 1.0)), Vector((0, 0, -1)))
            if hit[0] is None:
                continue
            n = np.array(hit[1]) if hit[1][2] > 0 else -np.array(hit[1])
            right = np.cross([0, 1.0, 0], n)
            right /= np.linalg.norm(right)
            axes = np.stack([right, np.cross(n, right), n], 1)
            pouch = g.box(body, "spine_03", np.array(hit[0]) + n * size[2] * 0.35, axes, size, 0.28)
            pouch.weights = np.repeat(g.nearest_weights(body, np.array(hit[0])[None]), len(pouch.verts), 0)
            pouch.uv = pouch.uv * 0 + 0.002
            extra.append(paint(pouch, b=colour))
        return extra

    def belt(self, body, tree):
        y = body.pos["pelvis"][1] + 0.035
        band, line, out = g.strap(body, tree, np.array([0, y, body.pos["pelvis"][2] + 0.03]), [0, 1, 0.06], 0.021, 0.021, 0.005, 48)
        parts = [paint(band)]
        for k, size in ((14, (0.07, 0.085, 0.04)), (20, (0.05, 0.12, 0.045)), (34, (0.075, 0.08, 0.04)), (40, (0.05, 0.07, 0.035)), (28, (0.06, 0.05, 0.03))):
            n = out[k]
            right = np.cross([0, 1.0, 0], n)
            right /= np.linalg.norm(right)
            pouch = g.box(body, "pelvis", line[k] + n * (size[2] * 0.4) - [0, size[1] * 0.25, 0], np.stack([right, [0, 1.0, 0], n], 1), size, 0.3)
            pouch.weights = np.repeat(band.weights[[k]], len(pouch.verts), 0)
            parts.append(paint(pouch))
        front = int(np.argmax(out[:, 2]))
        parts.append(paint(g.box(body, "pelvis", line[front] + out[front] * 0.006, np.eye(3), (0.05, 0.036, 0.008), 0.25), c=1))
        return Piece.join(parts)

    # ---- Ines ----------------------------------------------------------------------------------------------------

    def ines(self, body, out):
        """Her own jacket with pushed-up sleeves, tool roll and strap."""
        fit = self.wardrobe.fit(body, f"{SYSTEM}male_casualsuit05/male_casualsuit05.mhclo")
        skin_tree = g.bvh(body.skin())
        coat, inner = labels(fit, [236]), labels(fit, [0, 1545])
        # Cut off the cuffs with their inner fold, which would hang loose once the sleeves are pushed up.
        middle = coat.verts[coat.corners].mean(1)
        cuff = sum((body.along(middle, f"lowerarm_{s}", f"hand_{s}") > 0.86) & (middle[:, 0] * (1 if s == "l" else -1) > 0.2) for s in "lr") > 0
        coat = coat.keep_faces(~cuff)
        clearance(coat, skin_tree, 0.018)
        clearance(inner, skin_tree, 0.008)
        coat.verts = self.push_sleeves(body, coat)
        arm = np.zeros(len(coat.verts), bool)
        for s in "lr":
            arm |= (coat.weights[:, body.index[f"lowerarm_{s}"]] + coat.weights[:, body.index[f"hand_{s}"]]) > 0.05
        coat.weights[arm] = g.nearest_weights(body, coat.verts[arm])
        coat.weights = np.where(arm[:, None], coat.smooth(coat.weights, 3), coat.weights)
        # The inner shirt keeps its body but loses its sleeves, which would show past the jacket's.
        keep = np.ones(len(inner.corners), bool)
        for s in "lr":
            fore = inner.weights[:, body.index[f"lowerarm_{s}"]] + inner.weights[:, body.index[f"hand_{s}"]]
            keep &= fore[inner.corners].mean(1) < 0.4
        inner = inner.keep_faces(keep)
        self.ines_coat = coat.copy()
        jacket = Piece.join([hem(paint(coat), 0.007, 0.035, skin_tree), hem(paint(inner, b=1), body_tree=skin_tree)])
        out["ines_jacket"] = (jacket, "ines_jacket")
        shell = g.bvh(jacket)
        # A canvas tool roll slung across the back on a single strap.
        middle = body.pos["spine_02"] + [0, 0.07, 0.02]
        band, line, outward = g.strap(body, shell, middle, [0.62, 0.78, 0.0], 0.021, 0.004, 0.004, 80)
        parts = [paint(band, c=0)]
        # Strap buckle at the front of the chest.
        front = int(np.argmax(outward[:, 2] + outward[:, 1] * 0.55))
        n = outward[front]
        along = np.gradient(line, axis=0)[front]
        along /= np.linalg.norm(along)
        axes = np.stack([along, np.cross(n, along), n], 1)
        buckle = g.box(body, "spine_03", line[front] + n * 0.006, axes, (0.034, 0.052, 0.010), 0.3)
        buckle.weights = np.repeat(band.weights[[front]], len(buckle.verts), 0)
        parts.append(paint(buckle, c=1))
        # The roll sits along the strap, low on the back.
        back = np.argsort(line[:, 2] + np.abs(line[:, 1] - (body.pos["spine_01"][1] + 0.10)) * 0.6)[:1][0]
        n = np.array([0, 0.05, -1.0])
        n /= np.linalg.norm(n)
        d = line[(back + 3) % len(line)] - line[(back - 3) % len(line)]
        d -= n * (d @ n)
        d /= np.linalg.norm(d)
        if d[0] < 0:
            d = -d
        radius = 0.047
        centre = line[back] + n * (radius * 0.72)
        t = np.linspace(-1, 1, 25)
        r = radius * (1 - 0.10 * np.exp(-((np.abs(t) - 0.55) / 0.07) ** 2)) * np.clip((1.02 - np.abs(t)) / 0.05, 0.72, 1)
        roll = g.tube(centre + np.outer(t, d) * 0.185, r, 18, (1.0, 1.4))
        parts.append(paint(roll, b=1))
        for at in (-0.55, 0.55):  # leather ties
            ring = g.tube(centre + np.outer(np.linspace(-0.011, 0.011, 5), d) + d * at * 0.185, radius * 0.965, 18, (0.2, 1))
            parts.append(paint(ring))
        for k, (long, thick) in enumerate(((0.052, 0.0075), (0.040, 0.0095), (0.060, 0.006))):  # tool handles in the open end
            side = np.cross(d, n) * (k - 1) * 0.019 + n * (0.012 if k == 1 else -0.006)
            handle = g.tube(centre + d * 0.17 + side + np.outer(np.linspace(0, 0.02 + long, 6), d), [thick * 0.8, thick * 0.8, thick, thick * 1.15, thick * 1.1, thick * 0.7], 10)
            parts.append(paint(handle, c=1 if k != 1 else 0, b=0))
        hold = g.nearest_weights(body, centre[None] - n * radius)
        for p in parts[2:]:
            p.weights = np.repeat(hold, len(p.verts), 0)
        out["toolroll"] = (Piece.join(parts), "weave")

    def push_sleeves(self, body, p):
        v = p.verts.copy()
        for s in "lr":
            elbow, wrist = body.pos[f"lowerarm_{s}"], body.pos[f"hand_{s}"]
            fore = p.weights[:, body.index[f"lowerarm_{s}"]] + sum(p.weights[:, i] for b, i in body.index.items() if b.endswith("_" + s) and b.startswith("hand"))
            length = np.linalg.norm(wrist - elbow)
            axis = (wrist - elbow) / length
            t = (v - elbow) @ axis / length
            use = (fore > 0.3) & (t > -0.05)
            centre = elbow + np.outer(t * length, axis)
            out = v - centre
            radius = np.linalg.norm(out, axis=1)
            shoved = np.where(t > 0, 0.40 * (1 - np.exp(-t * 2.2)) / (1 - np.exp(-2.2)), t)
            turn = np.arctan2(out @ np.cross(axis, [0, 1.0, 0]), out[:, 1])
            ripple = 0.0065 * np.sin(shoved * 82 + turn * 1.0) * np.clip(shoved / 0.08, 0, 1) * np.clip((0.41 - shoved) / 0.05, 0.25, 1)
            grown = np.clip(radius, 0.052, 0.064) + 0.004 + ripple
            new = elbow + np.outer(shoved * length, axis) + out / np.maximum(radius, 1e-6)[:, None] * grown[:, None]
            blend = (use * people.smoothstep(-0.05, 0.12, t))[:, None]
            v = v * (1 - blend) + new * blend
        return v

    # ---- hair and hats -------------------------------------------------------------------------------------------

    def hair(self, body, style):
        base = "ponytail01" if style == "knot" else style
        kit = "hair_" + base
        if self.pack:
            p, kit = body.styled_hair(style)
        else:
            p = self.wardrobe.fit(body, f"{HAIR}{base}/{base}.mhclo")
        p.weights[:] = 0
        p.weights[:, body.index["Head"]] = 1
        if style == "coil":
            p = self.knot(body, p)
        elif style == "knot":
            p = self.knot(body, p)
        elif style in ("long01", "braid01", "ponytail01"):  # lengths below the nape follow the neck and shoulders
            drop = np.clip((body.neck[1] + 0.075 - p.verts[:, 1]) / 0.12, 0, 1)
            if style == "ponytail01":
                drop *= 0.35
            chest = p.weights * 0
            chest[:, body.index["spine_03"]] = 1
            p.weights = p.weights * (1 - drop[:, None]) + chest * drop[:, None]
            p.verts[:, 2] -= 0.02 * drop  # room for collars and vests
        p.colour = np.zeros((len(p.verts), 4))
        p.colour[:, 2] = np.clip(g.hat_height(body, p.verts) / 0.08 + 0.5, 0, 1)
        p.colour[:, 3] = 1
        return p, kit

    def knot(self, body, p):
        """Hair pulled back into a rough low knot, built on the swept-back cap of the ponytail."""
        centre = p.verts[p.corners].mean(1)
        head = body.head_centre
        middle = np.abs(centre[:, 0]) < 0.05
        behind = centre[:, 2] < head[2] - 0.085
        # Where the tail leaves the skull.
        whole = body.skin()
        skull = g.bvh(whole.keep_faces(whole.verts[whole.corners].mean(1)[:, 1] > body.neck[1]))
        where, normal = g.nearest(skull, centre)
        gap = ((centre - where) * normal).sum(1)
        tail = middle & behind & (gap > 0.026)
        below = centre[:, 1] < head[1] - 0.10
        tail |= below & (centre[:, 2] < body.neck[2] - 0.05)
        tie = centre[tail & (gap < 0.045)]
        tie = tie.mean(0) if len(tie) else head + [0, 0, -0.11]
        if self.pack:  # the pack's cap has no tail to cut
            tail[:] = False
            tie = head + [0, 0.005, -0.12]
        p = p.keep_faces(~tail)
        hit = skull.find_nearest(Vector(tie))
        n = np.array(hit[1])
        spot = np.array(hit[0]) + n * 0.024
        side = np.cross([0, 1.0, 0], n)
        side /= np.linalg.norm(side)
        up = np.cross(n, side)
        coils = []
        for k, (ring, thick, tilt, lift, phase) in enumerate(((0.025, 0.0185, 0.25, 0.0, 0.3), (0.017, 0.0165, -0.35, 0.017, 2.1), (0.006, 0.0145, 0.6, 0.028, 4.0))):
            a = np.linspace(0, 2 * np.pi * 1.08, 30) + phase
            path = spot + np.outer(np.cos(a) * ring, side) + np.outer(np.sin(a) * ring * 0.92, up) + np.outer(lift + np.sin(a) * tilt * 0.01 + np.linspace(-0.004, 0.006, 30), n)
            r = thick * (1 + 0.10 * np.sin(a * 3 + k)) * np.clip(np.minimum(np.linspace(0, 1, 30), np.linspace(1, 0, 30)) * 9 + 0.35, 0.35, 1)
            coils.append(g.tube(path, r, 10, (1, 1)))
        for c in coils:  # strands run along each coil: use the texture's long tail strip
            c.uv = np.stack([0.20 + c.uv[:, :, 1] * 0.055, 0.12 + c.uv[:, :, 0] * 0.25], -1)
            c.weights = np.zeros((len(c.verts), p.weights.shape[1]))
            c.weights[:, body.index["Head"]] = 1
        return Piece.join(coils if self.pack else [p] + coils)

    # ---- one body ------------------------------------------------------------------------------------------------

    def build(self, name, seed):
        body = self.body(name)
        w = Writer()
        skin, _ = rig.write_skeleton(w, self.source, body.rot, body.pos)
        rng = np.random.default_rng(seed)
        info = {"sex": body.sex, "age": body.spec["age"], "hip": round(body.pos["pelvis"][1] / self.source.pos["pelvis"][1], 4),
                "eye": round(float(body.eye[1]), 4), "heads": [], "pieces": {}, "hair": [], "lift": {}}
        far = {}
        for i, (head, surfaces, origin) in enumerate(self.heads(body, rng)):
            write_mesh(w, f"head_{i}", surfaces, skin, self.shapes)
            info["heads"].append(origin)
            if i == 0:
                far["head"] = head
                skull = g.Skull(body, head)
        for kind in ("arms", "hands", "legs"):
            p = body.limbs(kind)
            write_mesh(w, kind, [(p, "skin")], skin)
            far[kind] = p
        outfits = self.pieces(body)
        if name == "ines":
            keep = ("tee", "worktrousers_tucked", "boots_tall", "jeans", "sweater", "trainers", "workshirt", "shirt", "dungarees", "hivis")
            outfits = {k: v for k, v in outfits.items() if k in keep}
            self.ines(body, outfits)
        else:  # hers alone
            del outfits["boots_tall"], outfits["worktrousers_tucked"]
        for hat, make, kit in (("cap", g.cap, "weave"), ("beanie", g.beanie, "rib"), ("hardhat", g.hard_hat, "hard"), ("constable_cap", g.constable_cap, "weave")):
            outfits["hat_" + hat] = (make(body, skull), kit)
        for piece_name, made in outfits.items():
            parts = made if isinstance(made, list) else [made]
            write_mesh(w, piece_name, parts, skin)
            info["pieces"][piece_name] = parts[0][1]
            p = Piece.join([part for part, _ in parts])
            far[piece_name] = p
            if piece_name in ("shoes", "trainers", "boots", "boots_tall"):
                info["lift"][piece_name] = round(max(0.0, -float(p.verts[:, 1].min())), 4)
        info["hair"] = ["knot"] if name == "ines" else (pack.HAIR if self.pack else HAIR_STYLES)[body.sex]
        shared = pack.PARTS if self.pack else {}
        for style in dict.fromkeys(part for style in info["hair"] for part in shared.get(style, [style])):
            p, kit = self.hair(body, style)
            write_mesh(w, "hair_" + style, [(p, kit)], skin)
            far["hair_" + style] = p
        if self.pack and body.sex == "m":
            p, kit = self.hair(body, "beard")
            p.colour[:, 2] = 0
            moves = body.shapes(p.verts)
            write_mesh(w, "beard", [(p, kit)], skin, [{name: moves[name] for name in pack.SLIDERS}])
            info["beard"] = "beard"
        for piece_name, p in far.items():
            kind = piece_name.split("_")[0]
            write_mesh(w, "far_" + piece_name, [(simplify(p, FAR_TRIANGLES.get(kind, FAR_TRIANGLES["default"]), True), "far")], skin)
        w.save(self.out / f"body_{name}.glb")
        print(f"{name}: {len(outfits)} outfit pieces, height {body.metres(body.raw)[:13380, 1].max():.2f} m, {(self.out / f'body_{name}.glb').stat().st_size / 1e6:.1f} MB")
        return info

    # ---- shared files --------------------------------------------------------------------------------------------

    def clips(self):
        w = Writer()
        rig.write_skeleton(w, self.source, self.source.rot, self.source.pos)
        names, dropped = rig.write_clips(w, self.source, [OUT / "ual1.glb", OUT / "ual2.glb"])
        w.save(OUT / "clips.glb")
        print(f"{len(names)} clips, largest dropped limb stretch {dropped * 1000:.3f} mm")

    def textures(self):
        TEXTURES.mkdir(exist_ok=True)
        packs = self.data.packs
        load = lambda name, folder=SYSTEM: (self.wardrobe.source(f"{folder}{name}/{name}.mhclo"), packs / f"{folder}{name}")

        def raw_piece(item):
            o = item.obj
            return Piece(o.verts, o.faces, o.uvs[o.face_uvs], np.ones((len(o.verts), 1)))

        kits.generic(TEXTURES)
        s, f = load("male_casualsuit05")
        p = raw_piece(s)
        field = kits.garment(TEXTURES, "field", f, [(labels(p, [236]), "photo"), (labels(p, [0, 1545]), "stripe"), (labels(p, [1918]), "photo")],
                             "male_casualsuit05_diffuse.png", "male_casualsuit05_normal.png", "male_casualsuit05_ao.png", normal_strength=1.4)
        s, f = load("male_casualsuit03")
        p = raw_piece(s)
        kits.garment(TEXTURES, "stripe", f, [(labels(p, [0]), "stripe"), (labels(p, [1613]), "photo")], "male_casualsuit03_diffuse.png", "male_casualsuit03_normal.png", "male_casualsuit03_ao.png", normal_strength=1.4)
        s, f = load("male_casualsuit04")
        kits.garment(TEXTURES, "tee", f, [(raw_piece(s), "plain")], "male_casualsuit04_diffuse.png", "male_casualsuit04_normal.png", "male_casualsuit04_ao.png", normal_strength=1.4)
        s, f = load("male_casualsuit01")
        kits.garment(TEXTURES, "denim", f, [(raw_piece(s), "photo")], "male_casualsuit01_diffuse.png", "male_casualsuit01_normal.png", "male_casualsuit01_ao.png", normal_strength=1.2)
        s, f = load("male_worksuit01")
        p = raw_piece(s)
        kits.garment(TEXTURES, "overall", f, [(labels(p, [1119, 3616, 3665, 3714]), "photo"), (labels(p, [0]), "plain")], "male_worksuit01_diffuse.png", "male_worksuit01_normal.png", "male_worksuit01_ao.png", normal_strength=1.3)
        s, f = load("female_casualsuit01")
        p = raw_piece(s)
        kits.garment(TEXTURES, "casual_f", f, [(labels(p, [0]), "plain"), (labels(p, [1311]), "photo")], "female_casualsuit01_diffuse.png", "female_casualsuit01_normal.png", "female_casualsuit01_ao.png", normal_strength=1.4)
        s, f = load("female_elegantsuit01")
        p = raw_piece(s)
        kits.garment(TEXTURES, "elegant_f", f, [(labels(p, [0]), "photo"), (labels(p, [395]), "stripe")], "female_elegantsuit01_diffuse.png", "female_elegantsuit01_normal.png", "female_elegantsuit01_ao.png", normal_strength=1.4)
        s, f = load("toigo_fisherman_sweater", "shirts01/clothes/")
        kits.garment(TEXTURES, "sweater", f, [(raw_piece(s), "photo")], "shirt-knit.png", "shirt-knit-NORM.png")
        s, f = load("toigo_male_suit_3", "suits01/clothes/")
        p = raw_piece(s)
        kits.garment(TEXTURES, "suit", f, [(labels(p, [k]), "plain") for k in np.unique(p.shells())], "NewSuit3.png", "NewSuit3-norm.png")
        s, f = load("toigo_long_full_skirt", "skirts01/clothes/")
        kits.garment(TEXTURES, "skirt_long", f, [(raw_piece(s), "print")], "skirtFullLong.png", normal_strength=0.4)
        for shoe in ("shoes01", "shoes02"):
            s, f = load(shoe)
            p = raw_piece(s)
            sizes = p.shells()
            for_sock = [k for k in np.unique(sizes) if (sizes == k).sum() == 144]
            kits.garment(TEXTURES, shoe, f, [(labels(p, [k for k in np.unique(sizes) if k not in for_sock]), "leather"), (labels(p, for_sock), "plain")], f"{shoe}_diffuse.png", size=512)
        s, f = load("toigo_ankle_boots_male", "shoes01/clothes/")
        kits.garment(TEXTURES, "boots", f, [(raw_piece(s), "leather")], "BootsAnkleM.png", "BootsAnkle-norm.png", size=512)
        for style in sorted(set(HAIR_STYLES["m"] + HAIR_STYLES["f"]) - {"knot"}):
            folder = packs / HAIR / style
            kits.hair(TEXTURES, style, folder, next(folder.glob("*_diffuse.png")).name)
        eyes = packs / "makehuman_system_assets/eyes/materials"
        for colour in ("brown", "brownlight", "green", "grey", "blue"):
            im.save(TEXTURES / f"eye_{colour}.webp", im.load(eyes / f"{colour}_eye.png", 512)[:, :, :3], 100)
        lash = im.load(packs / "makehuman_system_assets/eyelashes/eyelashes01/eyelashes01.png", 256)
        im.save(TEXTURES / "lash.webp", np.concatenate([lash[:, :, :3] * 0 + 0.03, lash[:, :, 3:]], 2), 100)
        self.position_textures(field)
        self.skin_textures()
        import_settings(TEXTURES)

    def pack_textures(self):
        folder = PACK_OUT / "textures"
        self.pack.textures(folder)
        for sex, name in (("m", "m_average"), ("f", "f_average")):
            kits.face_detail(folder, sex, self.body(name))
        import_settings(folder)

    def position_textures(self, field):
        body = people.Body(self.data, self.source, "m_average")
        tree = g.bvh(body.skin())
        tee = clearance(labels(self.wardrobe.fit(body, f"{SYSTEM}male_casualsuit04/male_casualsuit04.mhclo"), [0]), tree, 0.012)
        hivis = g.vest(body, tee, tree, 0.024, 0.100)
        low, chest = body.pos["pelvis"][1], body.pos["spine_03"][1]

        def band(value, centre, half, soft=0.002):
            return people.smoothstep(half + soft, half - soft, np.abs(value - centre))

        def paint_hivis(x, y, z, m, inside):
            strip = np.maximum(band(y, low + 0.115, 0.026), band(y, chest + 0.045, 0.026))
            strip = np.maximum(strip, band(np.abs(x), 0.115, 0.024) * (y > chest + 0.045))
            m["pattern"][:] = strip
            m["height"][:] = strip * 0.5 + im.noise(1024, 16, 40) * 0.9
            m["shade"] *= 1 - 0.10 * np.clip(im.noise(1024, 9, 41), 0, 2)
            zip_line = band(x, 0, 0.004) * (z > 0)
            m["shade"] *= 1 - zip_line * 0.6

        def paint_duty(x, y, z, m, inside):
            stripe = band(y, chest + 0.045, 0.021) * ((z < -0.02) | (np.abs(x) > 0.15))
            m["pattern"][:] = stripe
            quilting = np.maximum(band(y % 0.075, 0.0375, 0.0016, 0.001), 0)
            m["height"][:] = -quilting * 1.4 + im.noise(1024, 20, 43) * 0.5
            m["shade"] *= 1 - quilting * 0.25

        kits.painted(TEXTURES, "hivis", hivis, paint_hivis)
        kits.painted(TEXTURES, "duty", hivis, paint_duty)

        ines = people.Body(self.data, self.source, "ines")
        self.ines(ines, {})
        coat = self.ines_coat
        neck = ines.neck[1]
        base = tuple(np.repeat(np.repeat(a, 2, 0), 2, 1) if a.ndim >= 2 else a for a in field)
        size = 2048

        def paint_ines(x, y, z, m, inside):
            back = z < ines.neck[2] - 0.005
            yoke = band(y, neck - 0.135 + 0.0 * x, 0.017, 0.0015) * back * (np.abs(x) < 0.24)
            m["pattern"][:] = np.where(inside, yoke, m["pattern"])
            stitch = np.maximum(band(y, neck - 0.112, 0.0009, 0.0006), band(y, neck - 0.158, 0.0009, 0.0006)) * back
            blotch = im.blur(im.noise(size, 9, 50), 3)
            fade = np.clip(0.5 + 0.5 * im.noise(size, 5, 51), 0, 1.4)
            shoulders = people.smoothstep(neck - 0.16, neck - 0.02, y) * inside
            hemline = people.smoothstep(0.10, 0.0, y - (ines.pos["pelvis"][1] - 0.05)) * inside
            grime = np.clip(blotch - 0.6, 0, 1) * 0.30 + np.clip(im.noise(size, 38, 52) - 1.5, 0, 1) * 0.35
            m["shade"] *= 1 + 0.16 * shoulders * fade - 0.20 * hemline - grime * inside - stitch * 0.5
            salt = np.clip(im.noise(size, 120, 53) * 0.5 + blotch * 0.5 - 0.5, 0, 1) * 0.12
            m["shade"] += salt * inside
            m["height"][:] = im.noise(size, 420, 54) * 0.12 - stitch * 0.8

        kits.painted(TEXTURES, "ines_jacket", coat, paint_ines, base, size)

    def brow(self, where, inside, eye, thick, arch, rise):
        """Paints a pair of brows onto the face by position: half thickness, height of the arch and height above the eye, in metres."""
        size = where.shape[0]
        x, y = np.abs(where[:, :, 0]), where[:, :, 1] - eye[1]
        t = (x - (eye[0] - 0.019)) / 0.044  # 0 at the nose, 1 at the temple
        line = rise - 0.002 + arch * np.sin(np.clip(t, 0, 1) * np.pi * 0.62) * 1.25 - 0.004 * np.clip(t - 0.6, 0, 1)
        half = thick * np.interp(t, [0, 0.12, 0.5, 1.0], [0.75, 1.0, 0.85, 0.25])
        body = people.smoothstep(1.15, 0.55, np.abs(y - line) / half) * people.smoothstep(-0.05, 0.06, t) * people.smoothstep(1.06, 0.9, t)
        hairs = np.clip(1.0 + 0.25 * im.noise(size, 340, 71), 0.7, 1.2)
        return np.clip(body * hairs, 0, 1) * inside * (where[:, :, 2] > eye[2] - 0.045)

    def skin_textures(self):
        body = people.Body(self.data, self.source, "f_average")
        skin = body.skin()
        v = skin.verts
        torso = people.smoothstep(body.neck[1] - 0.10, body.neck[1] - 0.16, v[:, 1]) * people.smoothstep(body.pos["calf_l"][1] + 0.12, body.pos["calf_l"][1] + 0.2, v[:, 1])
        arm = sum(body.weights[:len(v), i] for b, i in body.index.items() if "arm" in b or "hand" in b or b[-4:-2] in ("01", "02", "03") and "spine" not in b and "neck" not in b)
        torso *= np.clip(1 - arm * 3, 0, 1)
        kits.skins(TEXTURES, self.data.packs, skin, torso)
        man = people.Body(self.data, self.source, "m_average")
        head = man.head(man.raw)
        where, inside = im.rasterize(head, 1024, head.verts)
        eye = man.data.cube(man.raw, "joint-l-eye") * 0.1 - [0, man.ground * 0.1, 0]
        brows = [self.brow(where, inside, eye, *shape) for shape in ((0.0046, 0.0050, 0.021), (0.0056, 0.0040, 0.0205), (0.0072, 0.0028, 0.0195), (0.0064, 0.0055, 0.020))]
        d = head.verts - man.hairline_centre
        mouth = man.data.cube(man.raw, "joint-mouth") * 0.1 - [0, man.ground * 0.1, 0]
        rise = head.verts[:, 1] - mouth[1]
        front = people.smoothstep(0.0, 0.05, head.verts[:, 2] - man.hairline_centre[2] + 0.055)
        jaw = people.smoothstep(0.035 + np.abs(d[:, 0]) * 0.62, 0.018 + np.abs(d[:, 0]) * 0.55, rise) * people.smoothstep(-0.088, -0.062, rise) * front
        lips = np.exp(-(rise / 0.0125) ** 2 - (d[:, 0] / 0.030) ** 2) * (d[:, 2] > 0.05)
        beard = np.clip(jaw * (1 - lips * 1.3), 0, 1)
        kits.skin_detail(TEXTURES, head, man.scalp(head.verts), brows, beard)


def simplify(piece, target, weld=False):
    """Collapses a piece to a share (below 1) or number of triangles. Weights and colours come from the nearest original points."""
    tris, ok = piece.triangles()
    uv = np.concatenate([piece.uv[:, [0, 1, 2]], piece.uv[:, [0, 2, 3]]])
    tris, uv = tris[ok], uv[ok]
    ratio = target if target < 1 else target / len(tris)
    if ratio >= 1:
        return piece
    verts = piece.verts
    if weld:
        _, first, back = np.unique(np.round(verts * 5000).astype(int), axis=0, return_index=True, return_inverse=True)
        verts, tris = verts[first], back.reshape(-1)[tris]
        good = (tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 0] != tris[:, 2])
        tris, uv = tris[good], uv[good]
    mesh = bpy.data.meshes.new("s")
    mesh.from_pydata([tuple(v) for v in verts], [], [tuple(int(i) for i in t) for t in tris])
    layer = mesh.uv_layers.new(name="uv")
    if len(mesh.loops) == uv.size // 2:
        layer.data.foreach_set("uv", uv.reshape(-1).astype(np.float32))
    thing = bpy.data.objects.new("s", mesh)
    bpy.context.scene.collection.objects.link(thing)
    mod = thing.modifiers.new("d", "DECIMATE")
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    done = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    v = np.empty(len(done.vertices) * 3, np.float32)
    done.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3).astype(float)
    corner = np.empty(len(done.loops), np.int32)
    done.loops.foreach_get("vertex_index", corner)
    t = corner.reshape(-1, 3)
    flat = np.empty(len(done.loops) * 2, np.float32)
    done.uv_layers[0].data.foreach_get("uv", flat)
    t_uv = flat.reshape(-1, 3, 2)
    bpy.data.objects.remove(thing)
    bpy.data.meshes.remove(mesh)
    tree = KDTree(len(piece.verts))
    for i, p in enumerate(piece.verts):
        tree.insert(p, i)
    tree.balance()
    near = np.array([tree.find(p)[1] for p in v])
    return Piece(v, t[:, [0, 1, 2, 2]], t_uv[:, [0, 1, 2, 2]], piece.weights[near], None if piece.colour is None else piece.colour[near])


def main():
    options = dict(a.lstrip("-").partition("=")[::2] for a in sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else {}
    fetch()
    b = Builder(options.get("pack"))
    b.out.mkdir(exist_ok=True)
    only = options["only"].split(",") if options.get("only") else []
    look = SET
    if only == ["textures"] or not only and "skip-textures" not in options:
        if b.pack:
            b.pack_textures()
        else:
            b.textures()
    if only == ["textures"]:
        return
    manifest_path = b.out / "manifest.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {"bodies": {}}
    if b.pack:
        look = {**SET, **PACK_SET}
    if not only:
        b.clips()
    manifest = {**manifest, **look}
    manifest["gaits"] = {**rig.gait_speeds(b.source, OUT / "ual1.glb"), **rig.gait_speeds(b.source, OUT / "ual2.glb")}
    for name in only or list(people.BODIES):
        manifest["bodies"][name] = b.build(name, 100 + list(people.BODIES).index(name))
    # Average colour of each skin map in linear light, for the flat colours of the distant version.
    manifest["skin_means"] = {}
    for file in sorted((b.out / "textures").glob("skin_*.jpg")):
        seen = im.load(file, 256)[:, :, :3]
        linear = np.where(seen <= 0.04045, seen / 12.92, ((seen + 0.055) / 1.055) ** 2.4)
        manifest["skin_means"][file.name] = [round(float(v), 4) for v in linear.reshape(-1, 3).mean(0)]
    manifest_path.write_text(json.dumps(manifest, indent=1) + "\n")


main()
