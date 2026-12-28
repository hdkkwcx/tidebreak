"""Builds the small things that crews carry about the streets, with the same parts and finishes as the cars.

blender -b --python-exit-code 1 -P tools/blender/build_street.py

Output: assets/vehicles/street_things.glb with nodes Carton, Bin and BinLid, each standing on y = 0 with its front to -Z. The lid
has its origin at the hinge, which is at the back, on the side of the handle. See StreetThing.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from vehicle_kit import *  # noqa: F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
CARD = Look("a37f52", 0.0, 0.92)
TAPE = Look("cdb98c", 0.0, 0.5)
INK = Look("5b4028", 0.0, 0.9)
PLASTIC = Look("33403c", 0.0, 0.62)
INSIDE = Look("1c2321", 0.0, 0.9)
RUBBER = Look("17181a", 0.0, 0.8)
STEEL = Look("8b9092", 0.8, 0.45)
LID = Look("ffffff", 0.0, 0.5, slot=PAINT)
HINGE = (0.0, 1.005, 0.315)


def carton():
    part = Part()
    box(part, (0, 0.18, 0), (0.46, 0.36, 0.38), CARD, 0.008, 1)
    box(part, (0, 0.3605, 0), (0.06, 0.004, 0.376), TAPE, 0.001, 1)
    for s in (-1, 1):
        box(part, (0, 0.31, s * 0.19), (0.06, 0.10, 0.004), TAPE, 0.001, 1)
        for x in (0.12, 0.17):  # two arrows that say which way is up
            decal(part, np.array([(x - 0.006, 0.05), (x + 0.006, 0.05), (x + 0.006, 0.10), (x - 0.006, 0.10)]), "front" if s < 0 else "rear", (0, 0, s * 0.1915), INK)
            decal(part, np.array([(x - 0.018, 0.10), (x + 0.018, 0.10), (x, 0.125)]), "front" if s < 0 else "rear", (0, 0, s * 0.1915), INK)
    return part


def taper(unit, p):
    """Narrower at the foot than at the rim."""
    k = 0.80 + 0.20 * np.clip((p[..., 1:2] + 0.46) / 0.92, 0, 1)
    return p * np.concatenate([k, np.ones_like(k), k], -1)


def wheel_bin():
    part = Part()
    w, d = 0.56, 0.66
    for x0, x1, z0, z1 in ((-w / 2, w / 2, -d / 2, -d / 2 + 0.02), (-w / 2, w / 2, d / 2 - 0.02, d / 2), (-w / 2, -w / 2 + 0.02, -d / 2, d / 2), (w / 2 - 0.02, w / 2, -d / 2, d / 2)):
        # Four thin walls, so that one sees into it when the lid is up.
        c = np.array([(x0 + x1) / 2, 0.0, (z0 + z1) / 2])
        def lean(unit, p, c=c):
            q = p + c
            k = 0.80 + 0.20 * np.clip((q[..., 1:2] + 0.46) / 0.92, 0, 1)
            return q * np.concatenate([k, np.ones_like(k), k], -1) + [0, 0.53, 0] - c
        box(part, c, (x1 - x0, 0.92, z1 - z0), PLASTIC, 0.008, 1, None, lean)
    box(part, (0, 0.10, 0), (w * 0.79, 0.04, d * 0.79), INSIDE, 0.01, 1)
    for z in (-d / 2 - 0.012, d / 2 + 0.012):
        box(part, (0, 0.975, z), (w + 0.05, 0.05, 0.035), PLASTIC, 0.012, 2)
    for x in (-w / 2 - 0.012, w / 2 + 0.012):
        box(part, (x, 0.975, 0), (0.035, 0.05, d + 0.05), PLASTIC, 0.012, 2)
    for x in (-0.15, 0.0, 0.15):  # ribs down the front
        box(part, (x, 0.50, -d / 2 + 0.030), (0.03, 0.62, 0.02), PLASTIC, 0.006, 1, euler(x=-4.0))
    for s in (-1, 1):
        box(part, (s * 0.20, 0.99, d / 2 + 0.05), (0.03, 0.045, 0.09), PLASTIC, 0.01, 1)
        revolve(part, [(0.001, 0.0), (0.10, 0.0), (0.10, 0.05), (0.001, 0.05)], RUBBER, axis="x", centre=(0.215 if s > 0 else -0.265, 0.10, 0.30), sides=18)
        revolve(part, [(0.001, -0.004), (0.055, -0.004), (0.055, 0.054), (0.001, 0.054)], STEEL, axis="x", centre=(0.215 if s > 0 else -0.265, 0.10, 0.30), sides=12)
    tube(part, [(-0.20, 0.10, 0.30), (0.20, 0.10, 0.30)], 0.012, STEEL, 7)
    tube(part, [(-0.22, 1.0, d / 2 + 0.09), (0.22, 1.0, d / 2 + 0.09)], 0.015, PLASTIC, 9)
    return part


def lid():
    part = Part()
    def dome(unit, p):
        return p + np.stack([np.zeros(p.shape[:-1]), np.where(p[..., 1] > 0, 0.045 * (1 - unit[..., 0] ** 2) * (1 - unit[..., 2] ** 2), 0.0), np.zeros(p.shape[:-1])], -1)
    box(part, (0, 1.018, -0.005), (0.61, 0.035, 0.72), LID, 0.015, 2)
    box(part, (0, 1.045, -0.005), (0.44, 0.03, 0.54), LID, 0.014, 2)
    box(part, (0, 1.020, -0.375), (0.16, 0.022, 0.05), LID, 0.01, 2)
    return part


bpy.ops.wm.read_factory_settings(use_empty=True)
for name, made, origin in (("Carton", carton(), (0, 0, 0)), ("Bin", wheel_bin(), (0, 0, 0)), ("BinLid", lid(), HINGE)):
    made.to_object(name, origin)
    print("BUILT %-8s %5d triangles, %s to %s" % (name, made.count(), np.round(made.points().min(0), 2), np.round(made.points().max(0), 2)))
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets/vehicles/street_things.glb"), export_format="GLB", export_yup=True, export_normals=True,
                          export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
