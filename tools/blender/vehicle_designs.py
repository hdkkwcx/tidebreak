"""The eight vehicles: proportions as ring tables, then the drawing of each face, tail and side.

Ring order: floor edge, lip, low, mid, upper, shoulder, deck edge, waist (cowl, belt, base of rear glass), roof rail,
roof edge, roof, ridge. Vehicles without a separate bonnet still use the same twelve rings.
"""
from build_vehicles import *  # noqa: F403

DARK = Look("0d0e0f", 0, 0.9)
WHITE_LAMP = lamp(RUNNING, "f2f6ff")
AMBER = lamp(SIGNAL_R, "ff9a2e")
RED = lamp(TAIL, "ff1c14")
STOP = lamp(BRAKE, "ff2a1c")
BACKUP = lamp(REVERSE, "f4f4f0")


def pocket(v, node, poly, view, depth, floor, cover=LENS):
    """A lamp housing with a flush lens."""
    v.b.recess(poly, view, depth, floor, GLOSS, (0.0, 0.0, 1.0 if view == "front" else -1.0), cover)


def line(v, node, pts, view, width, look, lift=-0.02, height=0.008):
    """A light guide or trim ribbon."""
    if not v.far or look.lamp != OFF:
        v.b.strip(v.h(node), pts, view, width, look, height, lift, step=0.07)


def dress(v, plate, plate_front, plate_rear, plate_node, handles, mirror_z, chrome=False, mirror_look=PAINT_LOOK, mirror_size=(0.2, 0.13, 0.13), wipers=True):
    v.plate("BumperF", plate_front, plate, "front")
    v.plate(plate_node, plate_rear, plate, "rear")
    v.handles(handles, chrome)
    v.mirror(mirror_z, size=mirror_size, look=mirror_look)
    if wipers:
        v.wipers()


def exhaust(v, x, y, r=0.035, both=True, look=CHROME, out=0.02):
    if v.far:
        return
    pos, _ = v.b.at((x, y + 0.03), "rear")
    part = v.h("Body") if both else v.w("Body")
    c = (x, y, pos[2] + out - 0.12)
    revolve(part, [(r * 0.86, -0.02), (r * 0.86, 0.12), (r, 0.12), (r, -0.02)], look, "z", c, 16)
    revolve(part, [(r * 0.86, 0.02), (0.001, 0.02)], DARK, "z", c, 12)


def four_doors(v, a_pillar, side, c_pillar, split, front, sill, rear_foot, low=7.07, high=7.94, radii=(0.03, 0.10, 0.10, 0.05), screens=(7.08, 7.95, 7.10, 7.94), pillar=0.035, lean=0.03):
    """Glasshouse and doors for a saloon-like cabin. side: body-break positions of the first and last side glass
    edges. split: z of the pillar between the doors. rear_foot: where the rear door clears the arch, low and high z."""
    b = v.b
    b.window(v.screen(a_pillar, screens[0], screens[1], 0.06), "uv", frit=0.03)
    b.window(v.screen(c_pillar, screens[2], screens[3], 0.07, rear=True), "uv", frit=0.03)
    u0, u1 = side
    lo, hi = split, split - lean  # the pillar leans back at the foot
    windows = [v.glass([(u0, low, radii[0]), (("z", lo - pillar), low, 0.015), (("z", hi - pillar), high, 0.015), (u0, high, radii[1])]),
               v.glass([(("z", lo + pillar), low, 0.015), (u1, low, radii[3]), (u1, high, radii[2]), (("z", hi + pillar), high, 0.015)])]
    top = high + 0.10
    d0, d1 = u0 - 0.07, u1 + 0.07
    rear_low, rear_high = v.zy(d1, 6.97), v.zy(d1, top)
    b.panel("DoorL", rounded([(front, sill + 0.02, 0.07), (split - 0.005, sill, 0.05), (split - 0.005, v.y(split, 0.0)), (hi - 0.005, v.y(hi, 1.03), 0.02),
                              (*v.zy(d0, top), 0.10), (*v.zy(d0, 6.98), 0.05), (front - 0.03, 0.70, 0.10)], 0.08))
    b.panel("Body", rounded([(split + 0.007, sill, 0.05), (rear_foot[0], sill + 0.02, 0.12), (rear_foot[1], 0.64, 0.16), (*rear_low, 0.06),
                             (*rear_high, 0.12), (hi + 0.007, v.y(hi, 1.03), 0.02), (split + 0.007, v.y(split, 0.0))], 0.08))
    b.window(windows[0], "uv", node="DoorL")
    b.window(windows[1], "uv")
    b.tint(v.glass([(("z", lo - pillar - 0.004), low, 0), (("z", lo + pillar + 0.004), low, 0), (("z", hi + pillar + 0.004), high, 0), (("z", hi - pillar - 0.004), high, 0)]), "uv", GLOSS)


# ================================================================= Brannoch Alder, family saloon

SHOULDER = [(-2.2, 0.735), (-1.2, 0.80), (0, 0.835), (1.2, 0.868), (2.3, 0.885)]


def draw_alder(v):
    b = v.b
    four_doors(v, a_pillar=1.74, side=(2.03, 3.12), c_pillar=3.36, split=0.33, front=-0.74, sill=0.31, rear_foot=(0.94, 1.05))
    v.crisp(SHOULDER)
    v.crisp([(0.50, -2.05), (0.68, -1.15)], "top")
    b.panel("Hood", v.wrap([(-0.3, 5.35), (0.66, 5.35, 0.06), (0.80, 5.9, 0.10), (0.80, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 4.15), (0.50, 4.15, 0.06), (0.52, 4.9, 0.05), (0.70, 5.3, 0.08), (0.72, 6.93, 0.05), (-0.3, 6.93)], rear=True), "uv", under=True)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.42, 0.05), (1.42, 0.55, 0.05), (1.10, 0.600, 0.05), (0.66, 0.590, 0.05), (0.60, 0.70, 0.04), (-0.3, 0.72)], 0.07), "front", under=True)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.42, 0.05), (1.42, 0.60, 0.04), (0.95, 0.63, 0.06), (-0.3, 0.63)], 0.07), "rear", under=True)
    # Face: a shallow shield split by one bright bar; lamps drawn back into the wings.
    grille = rounded([(-0.25, 0.47), (0.36, 0.47, 0.08), (0.53, 0.675, 0.05), (-0.25, 0.695)], 0.06)
    b.recess(grille, "front", 0.055, BLACK, GLOSS)
    v.bars("BumperF", grille, "front", [0.505, 0.54, 0.64, 0.668], 0.02, 0.011, GLOSS)
    line(v, "BumperF", [(0, 0.592), (0.50, 0.600)], "front", 0.022, CHROME, -0.008, 0.014)
    v.badge("BumperF", (0, 0.592), "front", "gate", 0.045, reverse=True)
    lower = rounded([(-0.25, 0.255), (0.66, 0.255, 0.04), (0.60, 0.36, 0.04), (-0.25, 0.375)], 0.07)
    b.recess(lower, "front", 0.05, BLACK, TRIM)
    v.bars("BumperF", lower, "front", [0.295, 0.332], 0.02, 0.012, TRIM)
    vent = rounded([(0.80, 0.27, 0.03), (0.95, 0.29, 0.02), (1.00, 0.46, 0.02), (0.90, 0.45, 0.03)], 0.06)
    b.recess(vent, "front", 0.04, BLACK, GLOSS)
    head = rounded([(0.62, 0.635, 0.03), (0.80, 0.615, 0.04), (1.12, 0.640, 0.05), (1.34, 0.755, 0.03), (1.00, 0.735, 0.05), (0.62, 0.712, 0.02)], 0.05)
    pocket(v, "Body", head, "front", 0.09, GLOSS)
    for x in (0.71, 0.815):
        v.projector("LightsFront", (x, 0.675), "front", 0.030, 0.035)
    line(v, "LightsFront", [(0.64, 0.646), (0.80, 0.629), (1.09, 0.652), (1.23, 0.713)], "front", 0.013, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(0.91, 0.708), (1.15, 0.722)], "front", 0.013, AMBER, -0.014)
    # Tail: two red guides that meet at the outer edge, joined by a bright strip across the boot.
    tail = rounded([(0.54, 0.800, 0.03), (0.86, 0.760, 0.05), (1.22, 0.790, 0.04), (1.34, 0.900, 0.04), (0.90, 0.895, 0.04), (0.55, 0.880, 0.03)], 0.05)
    pocket(v, "Body", tail, "rear", 0.05, Look("2a0506", 0, 0.3), RED_LENS)
    line(v, "LightsRear", [(0.57, 0.865), (0.90, 0.880), (1.27, 0.885), (1.18, 0.810), (0.88, 0.778), (0.57, 0.815)], "rear", 0.014, RED, -0.016)
    line(v, "LightsRear", [(0.84, 0.832), (1.14, 0.846)], "rear", 0.034, STOP, -0.022)
    line(v, "LightsRear", [(0.72, 0.836), (0.82, 0.832)], "rear", 0.030, AMBER, -0.022)
    line(v, "LightsRear", [(0.60, 0.842), (0.70, 0.837)], "rear", 0.030, BACKUP, -0.022)
    line(v, "Trunk", [(0, 0.842), (0.49, 0.842)], "rear", 0.022, CHROME, 0.0, 0.012)
    b.tint(rounded([(-0.25, 0.10), (0.62, 0.10, 0.03), (0.74, 0.38, 0.05), (-0.25, 0.395)], 0.07), "rear", TRIM)
    v.badge("Trunk", (0, 0.905), "rear", "gate", 0.045)
    dress(v, "PMC 208", 0.44, 0.735, "Trunk", [("DoorL", 0.17, 0.80), ("Body", 1.04, 0.822)], -0.62)
    v.rail("Body", 6.93, 1.98, 3.3, 0.018, CHROME, 0.008)
    exhaust(v, 0.60, 0.27)


ALDER = dict(
    id="saloon", name="Brannoch Alder", length=4.72, radius=0.335, rim=0.245, tyre=0.225, track=1.60, arch=0.388, wheel="ten",
    front=-1.42, rear=1.42, door_span=(-0.74, 0.345),
    hinge_hood=(0, 0.98, -1.0), hinge_trunk=(0, 1.02, 1.82), hinge_door=(0.90, 0.6, -0.76),
    sculpt=[flare(-1.42, 0.335, 0.388, 0.022), flare(1.42, 0.335, 0.388, 0.026), ridge(SHOULDER, 0.020, 0.04, 0.15, -2.1, 2.3),
            scoop(-1.0, 1.0, 0.34, 0.74, 0.022), bonnet_ridge([(-2.05, 0.50), (-1.15, 0.68)], 0.010, z0=-2.25, z1=-0.95)],
    rings=[
        Ring(-2.22, 2.20, 0.80, [(-2.2, 0.20), (-1.6, 0.18), (1.5, 0.185), (2.2, 0.25)], 0.55, 2.5, 0.5, 2.7),
        Ring(-2.32, 2.30, 0.875, [(-2.3, 0.225), (-1.6, 0.21), (1.5, 0.215), (2.3, 0.28)], 0.58, 2.5, 0.5, 2.9, r=0.03),
        Ring(-2.355, 2.35, 0.900, [(-2.3, 0.36), (0, 0.34), (2.3, 0.42)], 0.60, 2.5, 0.5, 3.0),
        Ring(-2.36, 2.365, 0.915, [(-2.3, 0.54), (0, 0.52), (2.3, 0.60)], 0.62, 2.5, 0.52, 3.0),
        Ring(-2.345, 2.36, 0.912, [(-2.3, 0.69), (-1.2, 0.73), (0, 0.76), (2.3, 0.80)], 0.64, 2.5, 0.54, 3.0, taper=[(-2.3, 0.985), (-1.2, 1.0), (0, 0.985), (1.3, 1.0), (2.3, 0.97)]),
        Ring(-2.30, 2.345, 0.895, [(-2.25, 0.765), (-1.2, 0.875), (0, 0.91), (1.2, 0.95), (2.3, 0.965)], 0.66, 2.5, 0.56, 2.9, cf=0.015, r=0.04, taper=[(-2.3, 0.97), (-1.2, 0.99), (0, 0.975), (1.3, 0.99), (2.3, 0.95)]),
        Ring(-2.16, 2.30, 0.835, [(-2.1, 0.825), (-1.2, 0.925), (0, 0.95), (1.2, 0.985), (2.3, 1.02)], 0.66, 2.5, 0.52, 2.9, cf=0.012, cr=0.01, r=0.045, taper=[(-2.3, 0.95), (-1.2, 1.0), (0, 1.0), (1.3, 1.0), (2.3, 0.94)]),
        Ring(-1.08, 1.84, 0.785, [(-1.0, 0.985), (-0.5, 0.970), (0.5, 0.980), (1.3, 1.010), (1.8, 1.035)], 0.50, 2.4, 0.55, 2.6, cf=0.030, cr=0.02, r=0.03),
        Ring(-0.28, 1.12, 0.625, [(-0.3, 1.350), (0.3, 1.392), (0.9, 1.365), (1.2, 1.335)], 0.30, 2.5, 0.38, 2.6, cf=0.03, cr=0.03, r=0.055),
        Ring(-0.15, 1.00, 0.520, [(-0.2, 1.402), (0.3, 1.430), (0.8, 1.415), (1.1, 1.392)], 0.28, 2.5, 0.32, 2.6, cf=0.02, cr=0.02),
        Ring(-0.08, 0.92, 0.270, [(-0.2, 1.425), (0.3, 1.450), (0.8, 1.436), (1.1, 1.415)], 0.25, 2.3, 0.28, 2.4, cf=0.005, cr=0.005),
        Ring(-0.02, 0.88, 0.002, [(-0.2, 1.431), (0.3, 1.456), (0.8, 1.442), (1.1, 1.421)], 0.20, 2.0, 0.25, 2.0),
    ],
    interior=dict(firewall=-0.85, back=1.32, half=0.75, dash_y=0.965, dash_z=-0.62, rows=[0.10, 0.92], shelf=(1.0, 1.30, 1.74)),
    draw=draw_alder)

DESIGNS = [ALDER]
