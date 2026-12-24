"""Texture kits. Garment textures are reduced to neutral shading so any colour can be applied in the game.

Cloth maps hold: red = shading (0.5 neutral), green = pattern mask (third colour), blue = ambient occlusion.
This also removes every logo and brand mark found on the source textures.
"""
import numpy as np

from . import images as im
from .images import blur, noise, rasterize


def cloth(size, seed=1, grain=0.03, cells=180):
    n = noise(size, cells, seed) * grain + noise(size, 14, seed + 9) * grain * 0.8
    return 1 + n


def garment(out, name, folder, parts, diffuse, normal=None, ao=None, size=1024, normal_strength=1.0, gloss=None):
    """parts: list of (piece in source UVs, mode). mode: 'photo' keeps the fabric's own light and dark,
    'plain' drops it (logos, prints), 'stripe' turns light bands into the pattern mask, 'print' does so softly."""
    colour = im.load(folder / diffuse, size)
    lum = im.luminance(colour)
    shade, pattern = np.ones((size, size), np.float32), np.zeros((size, size), np.float32)
    inside = np.zeros((size, size), bool)
    base = cloth(size, seed=len(name) * 7)
    for piece, mode in parts:
        _, hit = rasterize(piece, size, np.ones(len(piece.verts)))
        inside |= hit
        middle = np.median(lum[hit])
        if mode == "photo":
            shade[hit] = np.clip(lum[hit] / max(middle, 0.02), 0.25, 1.9)
        elif mode == "leather":
            shade[hit] = np.clip((lum[hit] / max(middle, 0.02)) ** 0.8, 0.25, 1.9)
        else:
            shade[hit] = base[hit]
        if mode in ("stripe", "print"):
            low, high = np.percentile(lum[hit], [35, 88])
            t = np.clip((lum - low) / (high - low), 0, 1)
            pattern[hit] = t[hit]
    occlusion = np.ones_like(shade)
    if ao:
        occlusion = np.clip(im.luminance(im.load(folder / ao, size)), 0, 1) ** 0.45
        occlusion = np.clip(occlusion, 0.45, 1)
    packed = im.fill_out(np.stack([shade * 0.5, pattern, occlusion], 2), inside)
    im.save(out / f"{name}.webp", packed, 100)
    if normal:
        n = im.load(folder / normal, size)[:, :, :3] * 2 - 1
        n[:, :, :2] *= normal_strength
    else:
        n = im.height_to_normal(blur(lum, 0.7), 2.0 * normal_strength) * 2 - 1
    n[~inside] = [0, 0, 1]
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    im.save(out / f"{name}_n.webp", n * 0.5 + 0.5, 100)
    return packed, n, inside


def generic(out):
    """Tiling cloth, ribbed knit and hard plastic for the pieces modelled here."""
    size = 512
    y, x = np.mgrid[0:size, 0:size] / size * 2 * np.pi
    weave = np.sin(x * 96) * np.sin(y * 96)
    im.save(out / "weave.webp", np.stack([cloth(size, 3, 0.05, 90) * 0.5 * (1 + weave * 0.05), np.zeros_like(x), np.ones_like(x)], 2), 100)
    im.save(out / "weave_n.webp", im.height_to_normal(weave * 0.05 + noise(size, 9, 5) * 0.35, 1.0), 100)
    rib = np.abs(np.sin(x * 12)) ** 0.6
    im.save(out / "rib.webp", np.stack([(0.62 + 0.42 * rib) * 0.5 * cloth(size, 4, 0.05), np.zeros_like(x), 0.75 + 0.25 * rib], 2), 100)
    im.save(out / "rib_n.webp", im.height_to_normal(rib * 1.5 + np.sin(y * 60) * 0.1, 1.0), 100)
    scuff = np.clip(noise(size, 60, 8) - 1.6, 0, 1)
    im.save(out / "hard.webp", np.stack([(1 + noise(size, 7, 2) * 0.04 - scuff * 0.2) * 0.5, np.zeros_like(x), np.ones_like(x)], 2), 100)
    im.save(out / "hard_n.webp", im.height_to_normal(noise(size, 25, 2) * 0.04, 1.0), 100)


def hair(out, name, folder, diffuse, size=1024):
    a = im.load(folder / diffuse, size)
    lum, alpha = im.luminance(a), a[:, :, 3]
    solid = alpha > 0.5
    # Even out painted dye jobs and stray highlights, keep the strands.
    wide = blur(np.where(solid, lum, 0), size / 40) / np.maximum(blur(solid.astype(np.float32), size / 40), 0.02)
    shade = np.clip(lum / np.maximum(wide, 0.02), 0.2, 2.2)
    filled = im.fill_out(np.repeat((shade * 0.5)[:, :, None], 3, 2), solid)
    im.save(out / f"hair_{name}.webp", np.concatenate([filled, alpha[:, :, None]], 2), 100)


def painted(out, name, piece, painter, base=None, size=1024):
    """A map painted by position: painter(x, y, z, maps) edits shade, pattern and height arrays in place.

    Coordinates are metres on the body the piece was fitted to."""
    where, inside = rasterize(piece, size, piece.verts)
    if base is None:
        maps = {"shade": cloth(size, 11), "pattern": np.zeros((size, size), np.float32), "ao": np.ones((size, size), np.float32),
                "normal": np.dstack([np.zeros((size, size, 2), np.float32), np.ones((size, size), np.float32)])}
    else:
        packed, normal, _ = base
        maps = {"shade": packed[:, :, 0] * 2, "pattern": packed[:, :, 1].copy(), "ao": packed[:, :, 2].copy(), "normal": normal.copy()}
    maps["height"] = np.zeros((size, size), np.float32)
    painter(where[:, :, 0], where[:, :, 1], where[:, :, 2], maps, inside)
    n = im.height_to_normal(maps["height"], 1.0) * 2 - 1
    n[~inside] = [0, 0, 1]
    n[:, :, :2] += maps["normal"][:, :, :2]
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    packed = im.fill_out(np.stack([maps["shade"] * 0.5, maps["pattern"], maps["ao"]], 2), inside)
    if not inside[-24:, :24].any():  # a plain corner for pouches and other added parts
        packed[-24:, :24] = [0.5, 0, 1]
        n[-24:, :24] = [0, 0, 1]
    im.save(out / f"{name}.webp", packed, 100)
    im.save(out / f"{name}_n.webp", n * 0.5 + 0.5, 100)


def skins(out, packs, body_piece, private):
    """Skin colour maps. `private` weights per vertex blur away body detail that clothes always cover."""
    folder = packs / "makehuman_system_assets/skins"
    size = 2048
    cover, inside = rasterize(body_piece, size, private)
    cover = np.clip(blur(cover[:, :, 0] * inside, 6), 0, 1)[:, :, None]
    names = {"african": "darkskinned", "asian": "lightskinned", "caucasian": "lightskinned"}
    for sex, word in (("f", "female"), ("m", "male")):
        for age in ("young", "middleage", "old"):
            for origin in names:
                source = next((folder / f"{age}_{origin}_{word}").glob("*_diffuse*.png"))
                a = im.load(source, size)[:, :, :3]
                soft = im.fill_out(a, inside)
                smooth = blur(soft, 70)
                a = soft * (1 - cover) + smooth * cover
                a[:, int(size * 0.965):][int(size * 0.72):] = a[int(size * 0.7), int(size * 0.6)]  # source watermark
                im.save(out / f"skin_{sex}_{origin}_{age}.jpg", a, 92)


def skin_detail(out, head_piece, scalp, brows, beard):
    """Shared skin relief, and overlays: red = brow, green = beard, blue = scalp hair shadow."""
    size = 1024
    pores = noise(size, 330, 21) * 0.5 + noise(size, 150, 22) * 0.35
    im.save(out / "skin_n.webp", im.height_to_normal(pores, 0.10), 100)
    scalp_map, inside = rasterize(head_piece, size, scalp)
    beard_map, _ = rasterize(head_piece, size, beard)
    hairs = np.clip(noise(size, 420, 31) * 0.55 + 0.55, 0, 1)
    grow = np.clip(noise(size, 60, 32) * 0.10, -0.2, 0.2)
    scalp_map = np.clip(blur(scalp_map[:, :, 0], 2) + grow * (scalp_map[:, :, 0] > 0.01), 0, 1)
    beard_map = np.clip(blur(beard_map[:, :, 0], 5) * 1.05, 0, 1)
    for i, brow in enumerate(brows):
        layer = np.stack([brow, beard_map * (0.45 + 0.55 * hairs), scalp_map * (0.72 + 0.28 * hairs)], 2)
        im.save(out / f"face_{i}.webp", layer, 100)


def face_detail(out, sex, body):
    """Overlays for the pack's skin, painted by position on the head.

    face_: green = beard shadow, blue = scalp. age_: red and green = relief of wrinkles, blue = how dark they are,
    alpha = freckles and sun spots."""
    size = 2048
    head = body.head(None)
    where, inside = rasterize(head, size, head.verts - body.eye)
    x, y, z = np.abs(where[:, :, 0]), where[:, :, 1], where[:, :, 2]
    step = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
    mouth, chin = (-0.061, -0.085) if sex == "m" else (-0.057, -0.079)
    front = step(-0.075, -0.02, z) * inside

    small = 1024
    halve = lambda a: a.reshape(small, 2, small, 2).mean((1, 3))
    line = mouth + 0.012 + np.clip(x - 0.020, 0, 1) * 0.55  # moustache at the lip, rising to the sideburns
    beard = step(line + 0.012, line - 0.004, y) * step(chin - 0.052, chin - 0.030, y) * step(-0.10, -0.075, z)
    beard *= 1 - np.exp(-((y - mouth) / 0.0075) ** 2 - (x / 0.026) ** 2)
    scalp, _ = rasterize(head, small, body.scalp(head.verts - [0, 0.020, 0]))
    hairs = np.clip(noise(small, 420, 31) * 0.55 + 0.55, 0, 1)
    face = np.stack([np.zeros((small, small)), halve(beard * inside) * (0.45 + 0.55 * hairs), blur(scalp[:, :, 0], 9)], 2)
    im.save(out / f"face_{sex}.webp", face, 92)

    wave = lambda k: 0.0016 * np.sin(x * 130 + k) + 0.0010 * np.sin(where[:, :, 0] * 210 + k * 2.3)
    groove = lambda distance, width, along: np.exp(-(distance / width) ** 2) * along
    lines = np.zeros((size, size), np.float32)
    for k, (at, deep) in enumerate(((0.036, 0.8), (0.046, 1.0), (0.056, 0.8), (0.065, 0.5))):  # brow lines
        lines = np.maximum(lines, deep * groove(y - at - wave(k), 0.0011, step(0.052, 0.028, x) * front))
    lines = np.maximum(lines, 0.9 * groove(x - 0.0068 - y * 0.05, 0.0009, step(0.004, 0.010, y) * step(0.030, 0.020, y) * front))  # frown
    for tilt in (0.35, 0.02, -0.32, -0.62):  # crow's feet
        run = x - 0.054
        lines = np.maximum(lines, 0.8 * groove(y - 0.001 - run * tilt, 0.0008, step(0.0, 0.003, run) * step(0.017, 0.008, run) * step(-0.07, -0.05, z)))
    bag = np.hypot((x - 0.034) / 1.35, y + 0.001)
    lines = np.maximum(lines, 0.8 * groove(bag - 0.0135, 0.0012, step(-0.002, -0.007, y) * step(0.054, 0.046, x) * front))
    lines = np.maximum(lines, 0.35 * groove(bag - 0.0175, 0.0012, step(-0.004, -0.010, y) * step(0.052, 0.040, x) * front))
    fold = np.interp(y, [mouth - 0.006, mouth + 0.004, -0.044, -0.034], [0.034, 0.031, 0.024, 0.017])  # nose to mouth
    lines = np.maximum(lines, 1.1 * groove(x - fold, 0.0014, step(mouth - 0.012, mouth - 0.002, y) * step(-0.030, -0.038, y) * front))
    lines = np.maximum(lines, 0.7 * groove(x - 0.0265 + (y - mouth) * 0.10, 0.0012, step(mouth - 0.002, mouth - 0.006, y) * step(chin + 0.002, chin + 0.010, y) * front))
    for k, at in enumerate((-0.128, -0.143, -0.158)):  # neck
        lines = np.maximum(lines, 0.6 * groove(y - at - wave(k) * 1.5, 0.0013, step(-0.10, -0.06, z) * inside))
    for k in range(5):  # upper lip
        lines = np.maximum(lines, 0.35 * groove(x - 0.003 - k * 0.0042, 0.0006, step(mouth + 0.004, mouth + 0.006, y) * step(mouth + 0.014, mouth + 0.009, y) * front))
    lines = blur(lines, 0.8)
    crepe = noise(size, 240, 61) * 0.10 * step(-0.09, -0.05, z) * inside
    relief = im.height_to_normal(-lines * 1.3 + crepe, 1.0)
    dark = np.clip(blur(lines, 2.0) * 0.8 + 0.25 * np.clip(noise(size, 26, 62) - 0.9, 0, 1) * inside, 0, 1)
    dots = np.clip(noise(size, 210, 63) - 1.35, 0, 1) * 1.6 * (step(0.075, 0.030, x) * step(-0.055, -0.020, y) * step(0.055, 0.020, y) * front * 0.85 + 0.15 * inside)
    spots = np.clip(dots + 0.5 * np.clip(noise(size, 46, 64) - 1.9, 0, 1) * inside, 0, 1)
    im.save(out / f"age_{sex}.webp", np.stack([relief[:, :, 0], relief[:, :, 1], dark, spots], 2), 92)
