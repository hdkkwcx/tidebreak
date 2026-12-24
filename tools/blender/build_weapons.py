"""Builds Tidebreak's hand tools and guns from code. Every design, name and marking is invented for this game.

blender -b --python-exit-code 1 -P tools/blender/build_weapons.py -- [id ...]

Weapon space: origin where the right hand grips, barrel along -Z, +Y up, x right, metres.
Output: assets/weapons/<id>.glb with nodes Body, Slide (whatever moves with a shot), Magazine, and empty nodes:
Muzzle, Eject (where cases leave), Hold (the left palm), Load (where a magazine or shell goes in).
Finish is in the vertices, as for vehicles, but the lamp channel says what the surface is made of (see src/combat/weapon.gdshader).
"""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt
from vehicle_kit import Look, Part, area, box, ellipse, fan, grow, revolve, rounded, text_outline, tube

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
PLAIN, METAL, WOODEN, MOULDED = 0, 1, 2, 3

STEEL = Look("4a4e54", 0.9, 0.38, METAL)
STEEL_EDGE = Look("7d8187", 1.0, 0.30, METAL)
BLACK = Look("2c2f33", 0.75, 0.46, METAL)
BLACK_EDGE = Look("54575c", 0.95, 0.34, METAL)
BRIGHT = Look("b4b8bb", 1.0, 0.22, METAL)
CHROME = Look("a6abaf", 1.0, 0.28, METAL)
CHROME_EDGE = Look("dfe2e4", 1.0, 0.18, METAL)
POLYMER = Look("23272a", 0.0, 0.62, MOULDED)
POLYMER_EDGE = Look("34393c", 0.0, 0.52, PLAIN)
OLIVE = Look("3d4438", 0.0, 0.60, MOULDED)
OLIVE_EDGE = Look("555d4d", 0.0, 0.5, PLAIN)
WALNUT = Look("432a1a", 0.0, 0.42, WOODEN)
WALNUT_EDGE = Look("5e3d27", 0.0, 0.36, WOODEN)
RUBBER = Look("17181a", 0.0, 0.85, PLAIN)
HOLE = Look("050506", 0.0, 0.9, PLAIN)
BRASS = Look("c59a4a", 1.0, 0.26, METAL)
RED = Look("9c2219", 0.0, 0.42, PLAIN)
RED_EDGE = Look("b8402f", 0.0, 0.36, PLAIN)
SHELL = Look("c9571c", 0.0, 0.45, PLAIN)
MARKING = Look("a9ada9", 0.0, 0.6, PLAIN)
LENS = Look("16344a", 0.3, 0.05, PLAIN)


def plate(part, outline, width, look, edge=None, bevel=0.0025, x=0.0, step=0.02, holes=()):
    """An outline of (z, y[, corner radius]) points given a thickness, with bevelled edges that may be worn brighter."""
    edge = edge or look
    rings = [rounded(outline, step)] + [rounded(h, step) for h in holes]
    faces = []
    for k, ring in enumerate(rings):
        if area(ring) < 0:
            ring = ring[::-1]
        outer = 1.0 if k == 0 else -1.0
        small = grow(ring, -bevel * outer)
        faces.append(small)
        after = np.roll(ring, -1, 0) - ring
        after /= np.maximum(np.linalg.norm(after, axis=1, keepdims=True), 1e-9)
        flat = np.stack([after[:, 1], -after[:, 0]], 1) * outer  # outward, for each edge
        before = np.roll(flat, 1, 0)
        soft = np.sum(before * flat, 1) > 0.8
        joint = before + flat
        joint /= np.maximum(np.linalg.norm(joint, axis=1, keepdims=True), 1e-9)
        start = np.where(soft[:, None], joint, flat)
        end = np.where(np.roll(soft, -1)[:, None], np.roll(joint, -1, 0), flat)
        nxt, small_nxt = np.roll(ring, -1, 0), np.roll(small, -1, 0)
        half = width / 2
        at = lambda p, h: np.stack([np.full(len(p), h), p[:, 1], p[:, 0]], -1)
        way = lambda n, h: np.stack([np.full(len(n), h), n[:, 1], n[:, 0]], -1) / math.hypot(1.0, h)
        quads = [(at(ring, half - bevel), at(nxt, half - bevel), at(nxt, bevel - half), at(ring, bevel - half), way(start, 0.0), way(end, 0.0), look)]
        for s in (1.0, -1.0):
            quads.append((at(ring, s * (half - bevel)), at(nxt, s * (half - bevel)), at(small_nxt, s * half), at(small, s * half), way(start, s), way(end, s), edge))
        for a, b, c, d, n0, n1, finish in quads:
            tris = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)]) + [x, 0, 0]
            part.add(tris, np.concatenate([np.stack([n0, n1, n1], 1), np.stack([n0, n1, n0], 1)]), finish)
    points = np.concatenate(faces)
    edges, start = [], 0
    for ring in faces:
        n = len(ring)
        edges += [(start + i, start + (i + 1) % n) for i in range(n)]
        start += n
    made = delaunay_2d_cdt([Vector(p) for p in points], edges, [], 0, 1e-7)
    verts, tris = np.array([tuple(v) for v in made[0]]), np.array(made[2])
    middle = verts[tris].mean(1)
    from vehicle_kit import inside
    keep = inside(faces[0], middle)
    for ring in faces[1:]:
        keep &= ~inside(ring, middle)
    tris = verts[tris[keep]]
    for s in (1.0, -1.0):
        p = np.stack([np.full(tris.shape[:2], x + s * width / 2), tris[..., 1], tris[..., 0]], -1)
        part.add(p, np.broadcast_to([s, 0.0, 0.0], p.shape), look)


def barrel(part, z0, z1, y, radius, look, edge=None, x=0.0, sides=20, bore=0.0, lip=0.0015):
    """A round part along Z from z0 back to z1 forward, chamfered, and bored out at the front if asked."""
    a, b = min(z0, z1), max(z0, z1)  # profiles run toward +Z, or their normals point inward
    for profile, finish in (([(bore, a), (radius - lip, a)], edge or look), ([(radius - lip, a), (radius, a + lip)], edge or look),
                            ([(radius, a + lip), (radius, b - lip)], look), ([(radius, b - lip), (radius - lip, b)], edge or look), ([(radius - lip, b), (0, b)], look)):
        revolve(part, profile, finish, "z", (x, y, 0), sides)
    if bore > 0:
        disc(part, (x, y, a - 0.0004), bore, (0, 0, -1), HOLE)


def disc(part, centre, radius, normal, look, sides=16):
    t = np.linspace(0, 2 * math.pi, sides, endpoint=False)
    n = np.asarray(normal, float)
    a = np.cross(n, [0, 1, 0] if abs(n[1]) < 0.9 else [1, 0, 0])
    a /= np.linalg.norm(a)
    b = np.cross(n, a)
    ring = np.asarray(centre) + radius * (np.cos(t)[:, None] * a + np.sin(t)[:, None] * b)
    fan(part, ring, np.asarray(centre, float), n, look)


def pin(part, z, y, width, radius=0.0026, look=BLACK_EDGE):
    """A cross pin showing on both sides."""
    revolve(part, [(0, -width / 2), (radius, -width / 2), (radius, width / 2), (0, width / 2)], look, "x", (0, y, z), 12)


def words(part, text, z, y, x, size, look=MARKING):
    """Lettering on the side at x, reading from the butt to the muzzle on the left and the other way on the right."""
    flat = text_outline(text, size)
    s = 1.0 if x > 0 else -1.0
    p = np.stack([np.full(flat.shape[:2], x), y + flat[..., 1], z - s * flat[..., 0]], -1)
    part.add(p, np.broadcast_to([s, 0, 0], p.shape), look)


def guard(part, z0, z1, top, low, look, wide=0.0036):
    """Trigger guard."""
    path = np.array([(0, top, z0), (0, low + 0.006, z0 - 0.002), (0, low, z0 - 0.009), (0, low, z1 + 0.012), (0, low + 0.008, z1 + 0.002), (0, top, z1)])
    fine = []
    for i in range(1, len(path) - 1):  # corners rounded off
        for f in (0.0, 0.33, 0.67, 1.0):
            a, b = path[i] + (path[i - 1] - path[i]) * 0.45, path[i] + (path[i + 1] - path[i]) * 0.45
            fine.append((1 - f) ** 2 * a + 2 * f * (1 - f) * path[i] + f * f * b)
    tube(part, np.array([path[0]] + fine + [path[-1]]), wide, look, 8)


def trigger(part, z, y, look=BRIGHT):
    plate(part, [(z + 0.004, y), (z + 0.002, y - 0.010, 0.006), (z - 0.004, y - 0.022, 0.002), (z - 0.007, y - 0.021, 0.002), (z - 0.004, y - 0.010, 0.008), (z - 0.005, y)], 0.006, look, bevel=0.001, step=0.01)


def grooves(part, z0, z1, count, y0, y1, x, look, lean=0.006, thick=0.0016, both=True):
    """Slanted finger grooves, as thin dark strips on the sides."""
    for z in np.linspace(z0, z1, count):
        quad = np.array([(z, y0), (z + thick, y0), (z + thick - lean, y1), (z - lean, y1)])
        for s in (1.0, -1.0) if both else (1.0,):
            p = np.stack([np.full(4, s * x), quad[:, 1], quad[:, 0]], -1)
            part.add([[p[0], p[1], p[2]], [p[0], p[2], p[3]]], np.broadcast_to([s, 0.0, 0.0], (2, 3, 3)), look)


def grip(part, look, edge, low=-0.078, wide=0.030, top=0.030, lean=0.022):
    """A raked pistol grip with a palm swell."""
    plate(part, [(0.026, top), (0.024, 0.012, 0.012), (0.026 + lean, low, 0.008), (-0.018 + lean, low - 0.004, 0.008), (-0.016, 0.004, 0.01), (-0.018, top)], wide, look, edge, 0.006)
    plate(part, [(0.020, 0.0, 0.006), (0.019 + lean, low + 0.012, 0.005), (-0.012 + lean, low + 0.009, 0.005), (-0.010, 0.0, 0.006)], wide + 0.004, look, edge, 0.003)


# ---- designs ---------------------------------------------------------------------------------------------------------

def pistol():
    """Tern 9: a squat duty pistol with a two-step slide and an olive frame."""
    body, slide, mag = Part(), Part(), Part()
    plate(body, [(0.034, 0.041), (0.047, 0.035, 0.004), (0.030, 0.020, 0.012), (0.047, -0.056, 0.008), (0.004, -0.064, 0.006), (-0.013, 0.006, 0.012),
                 (-0.020, 0.018, 0.004), (-0.132, 0.021, 0.004), (-0.134, 0.041)], 0.027, OLIVE, OLIVE_EDGE, 0.004)
    plate(body, [(0.025, 0.008, 0.006), (0.038, -0.050, 0.004), (0.010, -0.054, 0.004), (-0.005, 0.004, 0.008)], 0.0315, POLYMER, POLYMER_EDGE, 0.0025)
    for i in range(5):  # lines across the grip
        y = -0.004 - i * 0.0088
        for s in (1, -1):
            box(body, (s * 0.0157, y, 0.0135 + i * 0.0022), (0.0022, 0.0022, 0.024), POLYMER_EDGE, 0.0008, rot=None)
    box(body, (0, 0.044, -0.050), (0.019, 0.012, 0.164), BLACK, 0.001)  # rails, so no light shows under the slide
    guard(body, -0.014, -0.064, 0.021, -0.006, OLIVE)
    trigger(body, -0.034, 0.021)
    for z in (-0.092, -0.104, -0.116):  # accessory rail
        box(body, (0, 0.0205, z), (0.020, 0.005, 0.006), OLIVE_EDGE, 0.001)
    pin(body, -0.030, 0.030, 0.0285)
    pin(body, 0.012, 0.030, 0.0285)
    box(body, (-0.0148, 0.036, -0.048), (0.004, 0.006, 0.020), BLACK, 0.0015)  # take-down lever
    box(body, (-0.0148, 0.036, 0.012), (0.004, 0.005, 0.022), BLACK, 0.0015)
    barrel(body, 0.0, -0.153, 0.053, 0.0078, BRIGHT, STEEL_EDGE, bore=0.0046)
    plate(slide, [(0.036, 0.0415), (0.037, 0.069, 0.005), (-0.086, 0.069, 0.003), (-0.094, 0.0645, 0.003), (-0.141, 0.0645, 0.006), (-0.149, 0.052, 0.006), (-0.149, 0.0415)],
          0.0262, STEEL, STEEL_EDGE, 0.0032)
    grooves(slide, 0.002, 0.028, 7, 0.046, 0.066, 0.01325, HOLE)
    grooves(slide, -0.134, -0.112, 4, 0.046, 0.061, 0.01325, HOLE)
    box(slide, (0.0085, 0.0625, -0.045), (0.0106, 0.0145, 0.036), HOLE, 0.001)
    box(slide, (0.0080, 0.0615, -0.045), (0.0125, 0.0120, 0.033), BRIGHT, 0.002)
    for s in (1, -1):
        box(slide, (s * 0.0065, 0.0722, 0.026), (0.0065, 0.0068, 0.009), BLACK, 0.001)
    box(slide, (0, 0.0672, -0.134), (0.0045, 0.0085, 0.008), BLACK, 0.001)
    disc(slide, (0, 0.0690, -0.1299), 0.0018, (0, 0, 1), BRASS, 10)
    words(slide, "TERN 9", -0.048, 0.055, -0.01325, 0.0075)
    disc(slide, (0, 0.055, 0.0372), 0.004, (0, 0, 1), BLACK, 12)
    plate(mag, [(0.022, 0.030), (0.040, -0.062), (0.012, -0.067), (-0.006, 0.028)], 0.020, BLACK, BLACK_EDGE, 0.002)
    plate(mag, [(0.050, -0.055, 0.002), (0.052, -0.066, 0.003), (0.001, -0.075, 0.004), (0.000, -0.063, 0.002)], 0.030, POLYMER, POLYMER_EDGE, 0.003)
    return {"Body": body, "Slide": slide, "Magazine": mag}, {"Muzzle": (0, 0.053, -0.156), "Eject": (0.016, 0.066, -0.045), "Hold": (-0.022, -0.012, 0.0), "Load": (0, -0.075, 0.03)}


def shotgun():
    """Breakwater 12: a pump gun from a harbour chandler, walnut and dark steel, with spare shells along its side."""
    body, pump = Part(), Part()
    plate(body, [(-0.012, 0.050), (0.030, 0.050, 0.02), (0.085, 0.036, 0.05), (0.330, 0.030, 0.006), (0.334, -0.092, 0.01), (0.150, -0.030, 0.06), (0.078, -0.012, 0.03),
                 (0.052, -0.078, 0.012), (0.014, -0.082, 0.014), (-0.014, 0.010, 0.012)], 0.036, WALNUT, WALNUT_EDGE, 0.010)
    plate(body, [(0.330, 0.031, 0.006), (0.346, 0.029, 0.006), (0.350, -0.092, 0.008), (0.334, -0.094, 0.006)], 0.037, RUBBER, bevel=0.006)
    plate(body, [(0.018, 0.026, 0.01), (0.014, 0.072, 0.012), (-0.170, 0.084, 0.006), (-0.196, 0.078, 0.006), (-0.196, 0.022, 0.006), (-0.070, 0.018, 0.006), (-0.016, 0.012, 0.006)],
          0.038, STEEL, STEEL_EDGE, 0.005)
    plate(body, [(-0.080, 0.050, 0.004), (-0.080, 0.071, 0.004), (-0.150, 0.071, 0.004), (-0.150, 0.050, 0.004)], 0.0012, HOLE, bevel=0.0003, x=0.0190)
    barrel(body, -0.084, -0.146, 0.0605, 0.0088, BRIGHT, x=0.0118, sides=14)
    guard(body, -0.012, -0.072, 0.018, -0.012, STEEL)
    trigger(body, -0.036, 0.018)
    pin(body, -0.030, 0.034, 0.0395)
    pin(body, -0.145, 0.034, 0.0395)
    barrel(body, -0.190, -0.672, 0.066, 0.0122, BLACK, BLACK_EDGE, bore=0.0092)
    barrel(body, -0.190, -0.565, 0.036, 0.0128, BLACK, BLACK_EDGE)
    barrel(body, -0.565, -0.588, 0.036, 0.0142, STEEL, STEEL_EDGE)  # tube cap
    grooves(body, -0.585, -0.570, 4, 0.030, 0.042, 0.0143, HOLE, 0.0)
    plate(body, [(-0.535, 0.020, 0.01), (-0.535, 0.082, 0.01), (-0.553, 0.082, 0.01), (-0.553, 0.020, 0.01)], 0.030, STEEL, STEEL_EDGE, 0.004)
    box(body, (0, 0.0795, -0.43), (0.007, 0.004, 0.47), BLACK, 0.001)  # rib
    for z in np.linspace(-0.23, -0.62, 9):
        box(body, (0, 0.0765, z), (0.005, 0.006, 0.012), BLACK, 0.001)
    revolve(body, [(0, 0.080), (0.0026, 0.082), (0.0034, 0.0850), (0.0024, 0.0880), (0, 0.0890)], BRASS, "y", (0, 0, -0.660), 12)
    # Spare shells in a rubber holder on the left.
    box(body, (-0.0215, 0.046, -0.100), (0.007, 0.024, 0.126), RUBBER, 0.003)
    for i in range(5):
        z = -0.052 - i * 0.024
        revolve(body, [(0, 0.019), (0.0092, 0.019), (0.0092, 0.030)], BRASS, "y", (-0.0335, 0, z), 14)
        revolve(body, [(0.0092, 0.030), (0.0086, 0.030), (0.0086, 0.078), (0.0070, 0.081), (0, 0.0805)], SHELL, "y", (-0.0335, 0, z), 14)
    words(body, "BREAKWATER 12", -0.115, 0.032, 0.0191, 0.0085)
    # The pump: a ribbed walnut grip on the magazine tube, with its action bars.
    profile = [(0.0135, -0.262), (0.0215, -0.266)]
    for z in np.linspace(-0.276, -0.396, 9):
        profile += [(0.0232, z), (0.0232, z - 0.007), (0.0205, z - 0.009), (0.0205, z - 0.0125)]
    profile += [(0.0215, -0.418), (0.0135, -0.422)]
    revolve(pump, [(r, z) for r, z in reversed(profile)], WALNUT, "z", (0, 0.036, 0), 18)
    for s in (1, -1):
        box(pump, (s * 0.0135, 0.040, -0.225), (0.003, 0.009, 0.090), STEEL, 0.001)
    # The shell between the fingers while loading, lying along the gun with its middle at the origin.
    shell = Part()
    revolve(shell, [(0, -0.030), (0.0070, -0.030), (0.0086, -0.027), (0.0086, 0.018)], SHELL, "z", (0, 0, 0), 16)
    revolve(shell, [(0.0092, 0.018), (0.0092, 0.029), (0, 0.029)], BRASS, "z", (0, 0, 0), 16)
    return {"Body": body, "Slide": pump, "Magazine": shell}, {"Muzzle": (0, 0.066, -0.675), "Eject": (0.020, 0.061, -0.115), "Hold": (0, 0.012, -0.340), "Load": (0, 0.012, -0.125)}


def smg():
    """Rill Compact: a tube gun of pressed steel with a slotted jacket, a curved magazine and a wire stock."""
    body, bolt, mag = Part(), Part(), Part()
    grip(body, POLYMER, POLYMER_EDGE, -0.076, 0.028, 0.026)
    plate(body, [(0.052, 0.024, 0.006), (0.052, 0.044), (-0.140, 0.044), (-0.140, 0.024, 0.008), (-0.106, 0.018, 0.006), (-0.104, -0.018, 0.004), (-0.066, -0.018, 0.004), (-0.062, 0.018, 0.004), (0.0, 0.018, 0.004)],
          0.032, STEEL, STEEL_EDGE, 0.004)
    barrel(body, 0.070, -0.165, 0.056, 0.0215, STEEL, STEEL_EDGE, sides=24, lip=0.003)
    barrel(body, 0.078, 0.066, 0.056, 0.0185, BLACK, BLACK_EDGE, sides=24)
    barrel(body, -0.160, -0.262, 0.056, 0.0185, BLACK, BLACK_EDGE, sides=24, bore=0.012, lip=0.003)
    for ring, z in enumerate((-0.180, -0.202, -0.224, -0.246)):  # slots in the jacket
        for k in range(8):
            a = (k + 0.5 * (ring % 2)) * math.pi / 4
            n = np.array([math.cos(a), math.sin(a), 0.0])
            side = np.array([-n[1], n[0], 0.0])
            t = np.linspace(0, 2 * math.pi, 12, endpoint=False)
            loop = np.array([0, 0.056, z]) + n * 0.01875 + np.cos(t)[:, None] * side * 0.0042 + np.sin(t)[:, None] * np.array([0, 0, 0.0076])
            fan(body, loop, np.array([0, 0.056, z]) + n * 0.0190, n, HOLE)
    barrel(body, -0.255, -0.300, 0.056, 0.0085, BLACK, BLACK_EDGE, bore=0.0048)
    guard(body, -0.012, -0.063, 0.019, -0.010, STEEL)
    trigger(body, -0.034, 0.019)
    box(body, (0.0182, 0.060, -0.055), (0.008, 0.018, 0.058), HOLE, 0.002)
    box(body, (0.0183, 0.060, -0.055), (0.0095, 0.015, 0.054), BRIGHT, 0.003)
    box(body, (-0.0215, 0.064, -0.045), (0.0018, 0.005, 0.130), HOLE, 0.0005)  # slot for the handle
    pin(body, 0.040, 0.034, 0.0335)
    pin(body, -0.120, 0.034, 0.0335)
    # Sights: a hooded post and a peep.
    revolve(body, [(0.0085, -0.255), (0.0105, -0.255), (0.0105, -0.243), (0.0085, -0.243)], BLACK, "z", (0, 0.090, 0), 18)
    revolve(body, [(0.0085, -0.255), (0.0085, -0.243)], BLACK, "z", (0, 0.090, 0), 18, flip=True)
    box(body, (0, 0.077, -0.249), (0.006, 0.010, 0.012), BLACK, 0.001)
    box(body, (0, 0.088, -0.249), (0.0016, 0.012, 0.003), BRASS, 0.0005)
    for s in (1, -1):
        plate(body, [(0.050, 0.074), (0.046, 0.097, 0.004), (0.032, 0.097, 0.004), (0.024, 0.074)], 0.003, BLACK, BLACK_EDGE, 0.0008, x=s * 0.0095)
    # Wire stock.
    for s in (1, -1):
        tube(body, [(s * 0.019, 0.040, 0.030), (s * 0.019, 0.040, 0.150), (s * 0.019, 0.036, 0.262), (s * 0.016, 0.020, 0.274), (s * 0.014, -0.040, 0.276)], 0.0036, STEEL, 8)
    box(body, (0, -0.012, 0.278), (0.036, 0.086, 0.010), RUBBER, 0.004)
    tube(body, [(-0.019, 0.040, 0.150), (0.019, 0.040, 0.150)], 0.0032, STEEL, 8)
    words(body, "RILL COMPACT", -0.045, 0.033, -0.0161, 0.0075)
    revolve(bolt, [(0, -0.040), (0.0048, -0.040), (0.0048, -0.028), (0.0036, -0.026), (0.0036, -0.018), (0, -0.018)], BRIGHT, "x", (0, 0.064, -0.098), 12)
    curve = [(-0.069 - 0.10 * t * t * 0.35, 0.012 - 0.176 * t) for t in np.linspace(0, 1, 9)]
    back = [(z - 0.031, y - 0.006 * i / 8) for i, (z, y) in enumerate(curve)]
    plate(mag, curve + back[::-1], 0.021, BLACK, BLACK_EDGE, 0.003)
    for i in (3, 4, 5, 6):
        for s in (1, -1):
            box(mag, (s * 0.0106, curve[i][1] - 0.004, curve[i][0] - 0.0155), (0.0016, 0.003, 0.024), BLACK_EDGE, 0.0006)
    z, y = curve[-1]
    box(mag, (0, y - 0.004, z - 0.0165), (0.026, 0.009, 0.040), POLYMER, 0.003, rot=np.array([[1, 0, 0], [0, 0.985, -0.17], [0, 0.17, 0.985]]))
    return {"Body": body, "Slide": bolt, "Magazine": mag}, {"Muzzle": (0, 0.056, -0.303), "Eject": (0.024, 0.062, -0.055), "Hold": (-0.004, 0.036, -0.205), "Load": (0, -0.02, -0.086)}


def rifle():
    """Harrow Mk II: a long gun with a sloping receiver, walnut furniture and a low sighting tube."""
    body, bolt, mag = Part(), Part(), Part()
    grip(body, WALNUT, WALNUT_EDGE, -0.080, 0.030, 0.026)
    plate(body, [(0.050, 0.020, 0.008), (0.044, 0.078, 0.02), (-0.060, 0.090, 0.03), (-0.224, 0.090, 0.004), (-0.224, 0.034, 0.004), (-0.166, 0.018, 0.006), (-0.160, -0.004, 0.004), (-0.094, -0.004, 0.004), (-0.088, 0.018, 0.004), (0.0, 0.018, 0.004)],
          0.036, STEEL, STEEL_EDGE, 0.005)
    plate(body, [(0.042, 0.066, 0.004), (0.090, 0.058, 0.03), (0.292, 0.054, 0.006), (0.296, -0.072, 0.008), (0.262, -0.068, 0.01), (0.190, -0.020, 0.05), (0.046, 0.022, 0.006)],
          0.034, WALNUT, WALNUT_EDGE, 0.009, holes=[[(0.110, 0.036, 0.008), (0.250, 0.028, 0.012), (0.250, -0.028, 0.012), (0.190, 0.004, 0.02)]])
    plate(body, [(0.290, 0.056, 0.005), (0.306, 0.054, 0.006), (0.309, -0.074, 0.008), (0.292, -0.074, 0.005)], 0.036, RUBBER, bevel=0.005)
    plate(body, [(-0.222, 0.034, 0.006), (-0.222, 0.082, 0.006), (-0.436, 0.078, 0.008), (-0.440, 0.042, 0.008), (-0.330, 0.030, 0.03)], 0.042, WALNUT, WALNUT_EDGE, 0.011)
    for z in np.linspace(-0.262, -0.400, 5):  # vents
        for s in (1, -1):
            box(body, (s * 0.0205, 0.063, z), (0.0016, 0.007, 0.022), HOLE, 0.0006)
    barrel(body, -0.430, -0.600, 0.062, 0.0092, BLACK, BLACK_EDGE)
    barrel(body, -0.430, -0.512, 0.082, 0.0066, BLACK, BLACK_EDGE)  # gas tube
    plate(body, [(-0.498, 0.052, 0.006), (-0.500, 0.090, 0.004), (-0.506, 0.118, 0.003), (-0.514, 0.118, 0.003), (-0.524, 0.090, 0.006), (-0.524, 0.052, 0.006)], 0.018, STEEL, STEEL_EDGE, 0.003)
    barrel(body, -0.594, -0.642, 0.062, 0.0132, STEEL, STEEL_EDGE, bore=0.0062, lip=0.0025)
    for z in (-0.608, -0.620, -0.632):
        for s in (1, -1):
            box(body, (s * 0.0118, 0.066, z), (0.0035, 0.009, 0.0045), HOLE, 0.0006)
    guard(body, -0.012, -0.090, 0.019, -0.010, STEEL)
    trigger(body, -0.040, 0.019)
    box(body, (0.0176, 0.066, -0.110), (0.0020, 0.022, 0.082), HOLE, 0.0006)
    box(body, (0.0172, 0.066, -0.110), (0.0040, 0.017, 0.076), BRIGHT, 0.0015)
    pin(body, 0.030, 0.034, 0.0375)
    pin(body, -0.074, 0.034, 0.0375)
    pin(body, -0.205, 0.046, 0.0375, 0.004)
    box(body, (-0.0190, 0.040, 0.004), (0.004, 0.006, 0.026), BLACK_EDGE, 0.0015)  # selector
    # Sighting tube on two rings.
    revolve(body, [(0.0125, -0.176), (0.0150, -0.176), (0.0165, -0.172), (0.0165, -0.148), (0.0128, -0.140), (0.0128, -0.052), (0.0150, -0.044), (0.0150, -0.022), (0.0135, -0.018), (0.0115, -0.018)], BLACK, "z", (0, 0.118, 0), 24)
    disc(body, (0, 0.118, -0.1745), 0.0128, (0, 0, -1), LENS, 24)
    disc(body, (0, 0.118, -0.0190), 0.0118, (0, 0, 1), LENS, 24)
    for z in (-0.070, -0.128):
        box(body, (0, 0.098, z), (0.018, 0.022, 0.014), BLACK, 0.003)
        revolve(body, [(0.0128, z - 0.006), (0.0155, z - 0.006), (0.0155, z + 0.006), (0.0128, z + 0.006)], STEEL, "z", (0, 0.118, 0), 24)
    revolve(body, [(0, 0.018), (0.0062, 0.018), (0.0062, 0.010), (0, 0.010)][::-1], BLACK_EDGE, "x", (0, 0.118, -0.100), 14)
    words(body, "HARROW MK 2", -0.110, 0.034, -0.0181, 0.0085)
    revolve(bolt, [(0, 0.017), (0.0040, 0.017), (0.0040, 0.030), (0.0062, 0.033), (0.0062, 0.043), (0, 0.045)], BRIGHT, "x", (0, 0.068, -0.140), 12)
    box(bolt, (0.0186, 0.068, -0.140), (0.003, 0.012, 0.018), BRIGHT, 0.001)
    front = [(-0.160 - 0.030 * t * t, 0.010 - 0.150 * t) for t in np.linspace(0, 1, 7)]
    rear = [(-0.098 - 0.030 * t * t, 0.010 - 0.142 * t) for t in np.linspace(0, 1, 7)]
    plate(mag, rear + front[::-1], 0.024, BLACK, BLACK_EDGE, 0.003)
    for i in range(1, 6):
        for s in (1, -1):
            z, y = (front[i][0] + rear[i][0]) / 2, (front[i][1] + rear[i][1]) / 2
            box(mag, (s * 0.0122, y, z), (0.0016, 0.0035, 0.046), BLACK_EDGE, 0.0006)
    z, y = (front[-1][0] + rear[-1][0]) / 2, (front[-1][1] + rear[-1][1]) / 2
    box(mag, (0, y - 0.003, z), (0.029, 0.010, 0.070), POLYMER, 0.003, rot=np.array([[1, 0, 0], [0, 0.993, -0.115], [0, 0.115, 0.993]]))
    return {"Body": body, "Slide": bolt, "Magazine": mag}, {"Muzzle": (0, 0.062, -0.646), "Eject": (0.021, 0.067, -0.110), "Hold": (0, 0.030, -0.330), "Load": (0, 0.0, -0.13)}


def wrench():
    """A deck wrench: drop-forged, one jaw on a worm, the handle dipped in red."""
    body = Part()
    plate(body, [(0.088, -0.015, 0.012), (0.088, 0.015, 0.012), (-0.060, 0.0125, 0.02), (-0.240, 0.0150, 0.04), (-0.268, 0.030, 0.02), (-0.318, 0.050, 0.016), (-0.372, 0.056, 0.006), (-0.376, 0.036, 0.004),
                 (-0.326, 0.018, 0.008), (-0.318, -0.030, 0.006), (-0.290, -0.046, 0.012), (-0.262, -0.034, 0.02), (-0.236, -0.015, 0.03), (-0.060, -0.0125, 0.02)], 0.017, CHROME, CHROME_EDGE, 0.0035,
          holes=[ellipse(0.070, 0.0, 0.0065).tolist(), [(-0.274, -0.031, 0.002), (-0.274, -0.014, 0.002), (-0.299, -0.014, 0.002), (-0.299, -0.031, 0.002)]])
    plate(body, [(-0.090, -0.0078, 0.005), (-0.090, 0.0078, 0.005), (-0.226, 0.0085, 0.006), (-0.226, -0.0085, 0.006)], 0.0135, STEEL, CHROME_EDGE, 0.001)
    plate(body, [(0.054, -0.0170, 0.010), (0.054, 0.0170, 0.010), (-0.072, 0.0150, 0.008), (-0.072, -0.0150, 0.008)], 0.0225, RED, RED_EDGE, 0.006)
    for z in np.linspace(0.036, -0.052, 8):
        for s in (1, -1):
            box(body, (s * 0.0112, 0, z), (0.0024, 0.022, 0.0035), RED_EDGE, 0.001)
    plate(body, [(-0.302, -0.040, 0.004), (-0.306, -0.008, 0.004), (-0.330, -0.006, 0.004), (-0.366, 0.002, 0.004), (-0.370, -0.016, 0.006), (-0.336, -0.040, 0.012)], 0.0155, CHROME, CHROME_EDGE, 0.003)
    profile = [(0, -0.297)]
    for z in np.linspace(-0.295, -0.281, 5):
        profile += [(0.0078, z), (0.0060, z + 0.0017)]
    revolve(body, profile + [(0, -0.277)], BRIGHT, "z", (0, -0.022, 0), 16, flip=False)
    words(body, "SKERROW", -0.158, 0.0, 0.0087, 0.0085)
    words(body, "FORGED", -0.158, 0.0, -0.0087, 0.0085)
    return {"Body": body}, {"Muzzle": (0, 0.0, -0.36), "Hold": (0, 0, 0.05)}


DESIGNS = {"wrench": wrench, "pistol": pistol, "shotgun": shotgun, "smg": smg, "rifle": rifle}


def build(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts, marks = DESIGNS[name]()
    report = []
    for node, part in parts.items():
        part.to_object(node)
        report.append("%s %d" % (node, part.count()))
    for node, at in marks.items():
        empty = bpy.data.objects.new(node, None)
        empty.location = (at[0], -at[2], at[1])
        bpy.context.scene.collection.objects.link(empty)
    folder = os.path.join(ROOT, "assets/weapons")
    os.makedirs(folder, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, name + ".glb"), export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
    print("BUILT %-8s %s" % (name, ", ".join(report)))


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for design in DESIGNS:
        if not wanted or design in wanted:
            build(design)
