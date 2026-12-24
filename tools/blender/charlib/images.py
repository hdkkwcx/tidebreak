"""Image reading, writing and filtering with numpy. Arrays are (rows from the top, columns, channels), 0 to 1."""
from pathlib import Path

import bpy
import numpy as np


def load(path, size=None):
    image = bpy.data.images.load(str(path))
    image.colorspace_settings.name = "Non-Color"
    w, h = image.size
    flat = np.empty(w * h * image.channels, np.float32)
    image.pixels.foreach_get(flat)
    out = flat.reshape(h, w, image.channels)[::-1].astype(np.float32)
    bpy.data.images.remove(image)
    if out.shape[2] == 1:
        out = np.repeat(out, 3, 2)
    if out.shape[2] == 3:
        out = np.concatenate([out, np.ones_like(out[:, :, :1])], 2)
    if size:
        out = resize(out, size)
    return out


def resize(a, size):
    """Box filter for whole-number reductions, bilinear otherwise."""
    h, w = a.shape[:2]
    if h % size == 0 and w % size == 0:
        fy, fx = h // size, w // size
        return a.reshape(size, fy, size, fx, -1).mean((1, 3))
    y = np.clip((np.arange(size) + 0.5) * h / size - 0.5, 0, h - 1)
    x = np.clip((np.arange(size) + 0.5) * w / size - 0.5, 0, w - 1)
    y0, x0 = y.astype(int), x.astype(int)
    y1, x1 = np.minimum(y0 + 1, h - 1), np.minimum(x0 + 1, w - 1)
    ty, tx = (y - y0)[:, None, None], (x - x0)[None, :, None]
    return (a[y0][:, x0] * (1 - ty) + a[y1][:, x0] * ty) * (1 - tx) + (a[y0][:, x1] * (1 - ty) + a[y1][:, x1] * ty) * tx


def save(path, a, quality=90):
    path = Path(path)
    a = np.clip(np.asarray(a, np.float32), 0, 1)
    if a.ndim == 2:
        a = np.repeat(a[:, :, None], 3, 2)
    h, w, c = a.shape
    alpha = c == 4
    if not alpha:
        a = np.concatenate([a, np.ones((h, w, 1), np.float32)], 2)
    image = bpy.data.images.new("out", w, h, alpha=alpha)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(a[::-1].reshape(-1).astype(np.float32))
    image.filepath_raw = str(path)
    image.file_format = {".jpg": "JPEG", ".webp": "WEBP"}.get(path.suffix, "PNG")
    image.save(quality=quality)
    bpy.data.images.remove(image)


def blur(a, sigma):
    """Gaussian blur that wraps at the edges."""
    if sigma <= 0:
        return a
    h, w = a.shape[:2]
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.rfftfreq(w)[None]
    kernel = np.exp(-2 * (np.pi * sigma) ** 2 * (fy * fy + fx * fx))
    if a.ndim == 3:
        kernel = kernel[:, :, None]
    return np.fft.irfft2(np.fft.rfft2(a, axes=(0, 1)) * kernel, s=(h, w), axes=(0, 1)).astype(np.float32)


def fill_out(a, inside, rounds=5):
    """Spreads colour from inside a mask over the rest, so mipmaps do not bleed the background in."""
    weight = inside.astype(np.float32)
    done = weight > 0.5
    out = a * done[:, :, None]
    for k in range(rounds):
        sigma = 1.5 * 3 ** k
        w = blur(done.astype(np.float32), sigma)
        c = blur(out, sigma)
        new = (w > 0.02) & ~done
        out[new] = c[new] / w[new][:, None]
        done |= new
    out[~done] = a[inside > 0.5].mean(0)
    return out


def luminance(a):
    return a[:, :, 0] * 0.299 + a[:, :, 1] * 0.587 + a[:, :, 2] * 0.114


def noise(size, cells, seed):
    """Tiling smooth noise with about `cells` features across, zero mean and unit deviation."""
    rng = np.random.default_rng(seed)
    n = blur(rng.normal(size=(size, size)).astype(np.float32), size / cells / 3)
    return (n - n.mean()) / n.std()


def height_to_normal(height, strength):
    """OpenGL-style normal map from a height field."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(dx)], 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def rasterize(piece, size, values):
    """Paints per-vertex values into the piece's UV space. Returns (map, coverage)."""
    values = np.asarray(values, float).reshape(len(piece.verts), -1)
    out = np.zeros((size, size, values.shape[1]), np.float32)
    hit = np.zeros((size, size), bool)
    corners = np.concatenate([piece.corners[:, [0, 1, 2]], piece.corners[:, [0, 2, 3]]])
    uv = np.concatenate([piece.uv[:, [0, 1, 2]], piece.uv[:, [0, 2, 3]]])
    p = np.stack([uv[:, :, 0] * size - 0.5, (1 - uv[:, :, 1]) * size - 0.5], 2)
    for t, v in zip(p, values[corners]):
        x0, y0 = np.maximum(np.floor(t.min(0)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int), size - 1)
        if x1 < x0 or y1 < y0:
            continue
        area = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
        if abs(area) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        a = ((t[1, 0] - gx) * (t[2, 1] - gy) - (t[2, 0] - gx) * (t[1, 1] - gy)) / area
        b = ((t[2, 0] - gx) * (t[0, 1] - gy) - (t[0, 0] - gx) * (t[2, 1] - gy)) / area
        c = 1 - a - b
        ok = (a >= -0.02) & (b >= -0.02) & (c >= -0.02)
        out[gy[ok], gx[ok]] = a[ok][:, None] * v[0] + b[ok][:, None] * v[1] + c[ok][:, None] * v[2]
        hit[gy[ok], gx[ok]] = True
    return out, hit
