"""Builds the small aeroplane and what can be hung on a helicopter, with the kit of build_aircraft.py.

blender -b --python-exit-code 1 -P tools/blender/build_planes.py -- [id ...]

Space, finishes and nodes as there. A single propeller is the node PropL. All names and shapes are invented for this game.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from build_aircraft import *  # noqa: F403
from build_aircraft import BAND, FLANK_LOOK, NOSE_LOOK, TAIL_LOOK, TIP_LOOK
from vehicle_kit import *  # noqa: F403


# ================================================================= Tarnmoor Whinchat: two seats under a high wing

def draw_whinchat(b):
    s = b.s
    sections = [(-2.12, 0.30, 0.98, 1.58, 2.2), (-1.95, 0.42, 0.86, 1.70, 2.5), (-1.45, 0.50, 0.78, 1.78, 2.9), (-0.95, 0.56, 0.74, 1.86, 3.0), (-0.55, 0.58, 0.72, 2.24, 3.0), (-0.2, 0.59, 0.72, 2.34, 3.0),
                (0.75, 0.57, 0.74, 2.32, 3.0), (1.45, 0.47, 0.86, 2.14, 2.7), (2.4, 0.33, 1.04, 1.92, 2.4), (4.0, 0.17, 1.24, 1.74, 2.1), (5.15, 0.06, 1.36, 1.66, 2.0)]
    windows = [(-0.98, -0.48, 24.0, 90.0), (-0.40, 0.48, 8.0, 56.0), (0.58, 1.28, 10.0, 50.0)]
    loft = b.fuselage(sections, windows, [(-2.12, -1.30, -90, 90, NOSE_LOOK), (-1.30, 3.3, -24, -6, FLANK_LOOK), (3.3, 5.15, -90, 90, TAIL_LOOK), (3.05, 3.2, -90, 90, BAND)], step=0.14)
    body, inner = b.part("Body"), b.part("Interior")
    seg = 6 if b.far else 14
    # Intakes on either side of the spinner, a pipe below, and the crease of the cowling.
    for side in (-1, 1):
        box(body, (side * 0.24, 1.42, -2.115), (0.20, 0.13, 0.05), GLOSS, 0.03, 2)
    box(body, (0, 1.06, -2.09), (0.26, 0.10, 0.05), GLOSS, 0.03, 2)
    tube(body, [(0.22, 0.86, -1.55), (0.23, 0.70, -1.30), (0.23, 0.66, -1.05)], 0.035, STEEL, seg)
    # One wing in two pieces a side, tapered outside the strut, with a lighter flap and aileron behind it.
    b.wing(0.0, 2.75, 2.36, (-0.72, 0.62), (-0.72, 0.62), 0.19)
    b.wing(2.75, 5.10, 2.36, (-0.72, 0.62), (-0.52, 0.48), 0.16, rise=0.10)
    b.wing(5.10, 5.28, 2.46, (-0.52, 0.48), (-0.34, 0.40), 0.13, TIP_LOOK if b.far else BAND, 0.03)
    b.wing(0.62, 2.70, 2.34, (0.58, 0.86), (0.58, 0.86), 0.05)
    b.wing(2.76, 4.95, 2.34, (0.58, 0.86), (0.44, 0.68), 0.045, rise=0.10)
    for side in (-1, 1):
        tube(body, [(side * 0.55, 0.92, 0.02), (side * 2.62, 2.28, -0.12)], 0.042, PAINT_LOOK, 5 if b.far else 8)
        tube(body, [(side * 0.55, 0.92, 0.10), (side * 2.40, 2.28, 0.42)], 0.024, PAINT_LOOK, 5 if b.far else 7)
        # Main wheels on a leaf of spring steel, under small spats.
        x, r = side * 1.08, 0.24
        tube(body, [(side * 0.40, 0.80, 0.52), (side * 0.82, 0.50, 0.55), (x - side * 0.10, r, 0.58)], [0.055, 0.045, 0.035], STEEL, 6)
        revolve(body, [(0.0, -0.075), (r * 0.6, -0.075), (r * 0.94, -0.065), (r, -0.03), (r, 0.03), (r * 0.94, 0.065), (r * 0.6, 0.075), (0.0, 0.075)], RUBBER, "x", (x, r, 0.58), 12 if b.far else 24)
        revolve(body, [(0.0, 0.085), (r * 0.5, 0.08), (r * 0.55, 0.07)], STEEL, "x", (x, r, 0.58), 12)
        box(body, (x, 0.40, 0.60), (0.20, 0.20, 0.56), PAINT_LOOK, 0.08, 1 if b.far else 3)
        b.lamp("LightsFront", (side * 5.30, 2.485, -0.10), (0.05, 0.06, 0.12), RED_LAMP if side < 0 else GREEN_LAMP)
    tube(body, [(0, 0.95, -1.70), (0, 0.21, -1.62)], 0.035, STEEL, 7)
    r = 0.20
    revolve(body, [(0.0, -0.06), (r * 0.6, -0.06), (r, -0.025), (r, 0.025), (r * 0.6, 0.06), (0.0, 0.06)], RUBBER, "x", (0, r, -1.62), 12 if b.far else 22)
    for side in (-1, 1):
        tube(body, [(side * 0.08, r, -1.62), (side * 0.08, 0.46, -1.64)], 0.016, STEEL, 6)
    # Tail.
    b.fin(1.60, 2.86, (3.95, 5.05), (4.72, 5.28), 0.0, 0.0, 0.10, TAIL_LOOK)
    b.fin(1.60, 2.80, (5.03, 5.36), (5.25, 5.52), 0.0, 0.0, 0.07, BAND)
    b.wing(0.04, 1.62, 1.55, (4.36, 5.02), (4.60, 5.00), 0.08, TAIL_LOOK)
    b.wing(0.10, 1.58, 1.55, (5.00, 5.30), (4.98, 5.22), 0.05, TAIL_LOOK)
    b.lamp("LightsRear", (0, 1.52, 5.24), (0.05, 0.07, 0.08), STERN_LAMP)
    revolve(b.part("LightsFront"), [(0.085, 0.0), (0.05, -0.025), (0.0, -0.03)], WHITE_LAMP, "z", (0.0, 0.93, -2.03), 10 if b.far else 20)
    if b.far:
        return
    floor = s["floor"]
    box(inner, (0, floor - 0.03, 0.15), (1.02, 0.05, 2.2), FLOOR, 0.01)
    x, y, z = s["seat"]
    b.seat(x, y, z)
    b.seat(-x, y, z)
    box(inner, (0, 1.30, 1.05), (0.95, 0.80, 0.04), LINER, 0.01)
    box(inner, (0, 1.48, -0.98), (0.98, 0.42, 0.10), DARK, 0.04, 3, euler(x=-6))
    box(inner, (0, 1.70, -1.00), (1.02, 0.03, 0.26), RUBBER, 0.012, 2)
    for kx, ky in ((-0.36, 1.56), (-0.20, 1.56), (-0.36, 1.41), (-0.20, 1.41), (0.18, 1.52)):
        revolve(inner, [(0.066, 0.0), (0.066, 0.012), (0.0, 0.012)], SCREEN, "z", (kx, ky, -0.925), 14)
    b.yoke(*s["steering"])
    b.yoke(-s["steering"][0], *s["steering"][1:], node="Interior")
    tube(inner, [(0, 1.32, -0.95), (0, 1.33, -0.80)], [0.010, 0.022], RUBBER, 7)  # the throttle
    for side in (-1, 1):  # door lines and handles
        for z in (-0.44, 0.53):
            tube(body, loft.at(z, np.linspace(-46, 60, 14)) * [side, 1, 1], 0.005, RUBBER, 4)
        h = loft.at(0.36, -2.0) * [side, 1, 1]
        box(body, h + [side * 0.012, 0, 0], (0.03, 0.03, 0.12), DARK, 0.01)
    tube(body, [(0.0, 2.44, 0.10), (0.0, 2.74, 0.30)], 0.008, DARK, 5)
    tube(body, [(-3.4, 2.30, -0.62), (-3.4, 2.18, -0.72), (-3.4, 2.18, -1.02)], 0.010, STEEL, 5)  # what measures the airspeed


WHINCHAT = dict(id="whinchat", floor=0.80, cabin=1.15, seat=(-0.27, 1.10, 0.16), steering=(-0.27, 1.46, -0.42), column=-14.0, draw=draw_whinchat,
                rotors=[("PropL", (0.0, 1.26, -2.22), 2, 0.94, 0.15)],
                hulls={"HullCabin": [(x, y, z) for x in (-0.55, 0.55) for y, z in ((0.76, -1.4), (0.76, 1.3), (2.3, 1.0), (2.3, -0.4), (1.8, -1.4))],
                       "HullNose": [(x, y, z) for x, z in ((-0.48, -1.4), (0.48, -1.4), (-0.2, -2.5), (0.2, -2.5)) for y in ((0.8, 1.76) if z > -2 else (1.1, 1.45))],
                       "HullTail": [(x, y, 1.3) for x in (-0.44, 0.44) for y in (0.9, 2.15)] + [(x, y, 5.1) for x in (-0.06, 0.06) for y in (1.4, 1.64)],
                       "HullWing": [(x, y, z) for x, y0, y1 in ((-5.25, 2.40, 2.54), (5.25, 2.40, 2.54), (-2.7, 2.27, 2.46), (2.7, 2.27, 2.46)) for y in (y0, y1) for z in (-0.62, 0.66)],
                       "HullFin": [(x, y, z) for x in (-0.05, 0.05) for y, z in ((1.6, 4.0), (1.6, 5.3), (2.85, 4.75), (2.85, 5.5))],
                       "HullPlane": [(x, y, z) for x in (-1.6, 1.6) for y in (1.51, 1.59) for z in (4.5, 5.2)]})

PLANES = [WHINCHAT]

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for design in PLANES:
        if not wanted or design["id"] in wanted:
            build(design)
