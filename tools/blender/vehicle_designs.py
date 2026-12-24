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


def two_doors(v, a_pillar, side, c_pillar, split, front, sill, low=7.07, high=7.94, radii=(0.03, 0.10, 0.10, 0.05), screens=(7.08, 7.95, 7.10, 7.94),
              pillar=0.035, lean=0.03, quarter=True, gate=False, heel=None):
    """One long door a side, with or without a fixed quarter window behind it."""
    b = v.b
    b.window(v.screen(a_pillar, screens[0], screens[1], 0.06), "uv", frit=0.03)
    if c_pillar:
        b.window(v.screen(c_pillar, screens[2], screens[3], 0.07, rear=True), "uv", frit=0.03, node="Trunk" if gate else "Glass")
    u0, u1 = side
    lo, hi = split, split - lean
    top = high + 0.10
    d0 = u0 - 0.07
    heel = heel if heel is not None else split - 0.05
    b.panel("DoorL", rounded([(front, sill + 0.02, 0.07), (heel, sill, 0.10), (split + 0.02, 0.62, 0.12), (split, v.y(split, 0.0), 0.02), (hi, v.y(hi, 1.03), 0.03),
                              (*v.zy(d0, top), 0.10), (*v.zy(d0, 6.98), 0.05), (front - 0.03, 0.66, 0.10)], 0.08))
    b.window(v.glass([(u0, low, radii[0]), (("z", lo - pillar), low, 0.03), (("z", hi - pillar), high, 0.03), (u0, high, radii[1])]), "uv", node="DoorL")
    if quarter:
        b.window(v.glass([(("z", lo + pillar), low, 0.03), (u1, low, radii[3]), (u1, high, radii[2]), (("z", hi + pillar), high, 0.03)]), "uv")


def cabin(waist, rail, height=0.066, roof_front=0.13, roof_rear=0.12):
    """The five glasshouse rings from the waist and roof-rail rings: a roof that crowns `height` above the rail."""
    zf, zr, w, y = rail.zf, rail.zr, rail.w, rail.keys

    def up(d):
        return [(k[0], k[1] + d) for k in y]
    return [waist, rail,
            Ring(zf + roof_front, zr - roof_rear, w * 0.835, up(height * 0.58), rail.af * 0.93, rail.nf, rail.ar * 0.85, rail.nr, cf=0.02, cr=0.02),
            Ring(zf + roof_front * 1.55, zr - roof_rear * 1.6, w * 0.43, up(height * 0.91), rail.af * 0.85, 2.3, rail.ar * 0.75, 2.4, cf=0.005, cr=0.005),
            Ring(zf + roof_front * 2.0, zr - roof_rear * 2.0, 0.002, up(height), rail.af * 0.7, 2.0, rail.ar * 0.65, 2.0)]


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



# ================================================================= Quillan Tansy, compact hatch

TANSY_LINE = [(-1.8, 0.70), (-1.0, 0.735), (0, 0.76), (1.0, 0.80), (1.9, 0.86)]


def draw_tansy(v):
    b = v.b
    two_doors(v, 1.76, (2.03, 3.16), 3.62, 0.42, -0.70, 0.31, gate=True, lean=0.05, radii=(0.03, 0.09, 0.09, 0.07))
    b.tint(v.glass([(-0.02, 7.97, 0), (5.02, 7.97, 0), (5.02, 11.0, 0), (-0.02, 11.0, 0)]), "uv", GLOSS)  # dark floating roof
    v.crisp(TANSY_LINE)
    b.panel("Hood", v.wrap([(-0.3, 5.2), (0.66, 5.2, 0.08), (0.80, 5.9, 0.10), (0.80, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 3.0), (0.60, 3.0, 0.08), (0.655, 5.2, 0.05), (0.72, 6.6, 0.05), (0.80, 7.97, 0.08), (-0.3, 7.97)], rear=True), "uv", under=False)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.32, 0.05), (1.32, 0.52, 0.05), (1.04, 0.545, 0.05), (0.62, 0.535, 0.05), (-0.3, 0.535)], 0.07), "front", under=True)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.32, 0.05), (1.32, 0.545, 0.05), (0.90, 0.575, 0.06), (0.64, 0.50, 0.05), (-0.3, 0.50)], 0.07), "rear", under=True)
    # Face: a dark visor across the nose with a round lamp hung at each end, smile-shaped intake beneath.
    visor = rounded([(-0.25, 0.575), (0.50, 0.575, 0.04), (0.56, 0.555, 0.03), (0.92, 0.555, 0.09), (0.94, 0.725, 0.09), (0.60, 0.725, 0.04), (0.50, 0.675, 0.04), (-0.25, 0.675)], 0.05)
    pocket(v, "Body", visor, "front", 0.06, GLOSS)
    v.projector("LightsFront", (0.735, 0.640), "front", 0.068, 0.028)
    if not v.far:
        ring = ellipse(0.735, 0.640, 0.088, 0.078, 22)
        b.strip(v.h("LightsFront"), ring, "front", 0.012, WHITE_LAMP, 0.006, -0.010, closed=True)
    line(v, "LightsFront", [(0.0, 0.625), (0.46, 0.625)], "front", 0.010, WHITE_LAMP, -0.012)
    line(v, "LightsFront", [(0.52, 0.605), (0.52, 0.655)], "front", 0.024, AMBER, -0.012)
    v.badge("Hood", (0, 0.755), "front", "bars", 0.034, reverse=True)
    smile = rounded([(-0.25, 0.27), (0.52, 0.27, 0.06), (0.70, 0.43, 0.04), (0.56, 0.42, 0.06), (-0.25, 0.385)], 0.06)
    b.recess(smile, "front", 0.05, BLACK, TRIM)
    v.bars("BumperF", smile, "front", [0.30, 0.335, 0.37], 0.018, 0.014, TRIM)
    if not v.far:
        for x in (0.60, 0.68, 0.76):
            b.strip(v.h("BumperF"), [(x + 0.10, 0.30), (x + 0.13, 0.36)], "front", 0.03, GLOSS, 0.004, 0.0)
    # Tail: upright lamps beside the gate, each a ladder of three blocks.
    tail = rounded([(0.70, 0.62, 0.04), (0.92, 0.62, 0.05), (0.96, 0.90, 0.05), (0.725, 0.90, 0.04)], 0.05)
    pocket(v, "Body", tail, "rear", 0.045, Look("2a0506", 0, 0.3), RED_LENS)
    line(v, "LightsRear", [(0.735, 0.865), (0.915, 0.865)], "rear", 0.042, RED, -0.016)
    line(v, "LightsRear", [(0.732, 0.800), (0.910, 0.800)], "rear", 0.042, STOP, -0.016)
    line(v, "LightsRear", [(0.730, 0.735), (0.905, 0.735)], "rear", 0.042, AMBER, -0.016)
    line(v, "LightsRear", [(0.728, 0.670), (0.900, 0.670)], "rear", 0.036, BACKUP, -0.016)
    v.badge("Trunk", (0, 0.82), "rear", "bars", 0.036)
    b.tint(rounded([(-0.25, 0.10), (0.70, 0.10, 0.04), (0.76, 0.36, 0.06), (-0.25, 0.37)], 0.07), "rear", TRIM)
    dress(v, "TNS 471", 0.475, 0.66, "Trunk", [("DoorL", 0.26, 0.735)], -0.60, mirror_look=GLOSS, mirror_size=(0.17, 0.125, 0.12))
    if not v.far:
        box(v.w("Trunk"), (0, v.shell.sample(v.shell.unroll([(0.0, 7.97)], True))[0][0][1] + 0.022, 1.60), (1.0, 0.03, 0.20), GLOSS, 0.013, 2, euler(x=6))
        line(v, "Trunk", [(-0.2, 0.0), (0.0, 0.0)], "rear", 0.001, GLOSS)
        exhaust(v, 0.42, 0.27, 0.03, both=False)


TANSY = dict(
    id="hatch", name="Quillan Tansy", length=3.88, radius=0.305, rim=0.215, tyre=0.195, track=1.475, arch=0.352, wheel="blade",
    front=-1.21, rear=1.25, door_span=(-0.70, 0.40), hinge_hood=(0, 0.97, -1.05), hinge_trunk=(0, 1.42, 1.50), hinge_door=(0.83, 0.6, -0.72),
    sculpt=[flare(-1.21, 0.305, 0.352, 0.024), flare(1.25, 0.305, 0.352, 0.030), ridge(TANSY_LINE, 0.016, 0.05, 0.14, -1.7, 1.8), scoop(-0.85, 0.9, 0.32, 0.68, 0.020)],
    crown_front=0.05,
    rings=[
        Ring(-1.80, 1.80, 0.74, [(-1.8, 0.21), (-1.2, 0.18), (1.3, 0.185), (1.8, 0.25)], 0.55, 2.4, 0.45, 2.7),
        Ring(-1.90, 1.90, 0.815, [(-1.9, 0.235), (-1.2, 0.21), (1.3, 0.215), (1.9, 0.28)], 0.58, 2.4, 0.45, 2.8, r=0.03),
        Ring(-1.935, 1.935, 0.835, [(-1.9, 0.36), (0, 0.33), (1.9, 0.42)], 0.60, 2.4, 0.46, 2.8),
        Ring(-1.945, 1.94, 0.848, [(-1.9, 0.52), (0, 0.50), (1.9, 0.58)], 0.62, 2.4, 0.48, 2.8),
        Ring(-1.925, 1.92, 0.845, [(-1.9, 0.66), (-1.0, 0.70), (0, 0.73), (1.9, 0.76)], 0.64, 2.4, 0.50, 2.8),
        Ring(-1.875, 1.885, 0.828, [(-1.8, 0.745), (-1.0, 0.85), (0, 0.885), (1.0, 0.92), (1.9, 0.93)], 0.66, 2.4, 0.50, 2.7, cf=0.012, r=0.05),
        Ring(-1.74, 1.850, 0.770, [(-1.7, 0.810), (-1.0, 0.905), (0, 0.93), (1.0, 0.97), (1.9, 0.985)], 0.62, 2.4, 0.46, 2.7, cf=0.012, r=0.05),
        *cabin(Ring(-1.10, 1.815, 0.730, [(-1.0, 0.965), (-0.5, 0.955), (0.5, 0.970), (1.2, 1.010), (1.8, 1.045)], 0.48, 2.4, 0.42, 2.8, cf=0.03, r=0.03),
               Ring(-0.38, 1.560, 0.600, [(-0.4, 1.395), (0.2, 1.440), (1.0, 1.420), (1.6, 1.370)], 0.30, 2.5, 0.34, 2.8, cf=0.03, cr=0.015, r=0.05), 0.066, 0.13, 0.10),
    ],
    interior=dict(firewall=-0.90, back=1.55, half=0.70, dash_y=0.945, dash_z=-0.66, rows=[0.02, 0.80], hip=0.49, seat_w=0.46, seat="3a4a52", accent="c98b3a", shelf=(0.97, 1.18, 1.72)),
    seat_x=0.35, draw=draw_tansy)


# ================================================================= Velmora Nightjar, old coupe

def draw_nightjar(v):
    b = v.b
    two_doors(v, 1.70, (2.05, 3.10), 3.42, 0.50, -0.62, 0.30, lean=0.10, radii=(0.02, 0.07, 0.16, 0.05), low=7.06, high=7.93)
    b.panel("Hood", v.wrap([(-0.3, 5.45), (0.60, 5.45, 0.08), (0.70, 6.0, 0.10), (0.72, 6.92, 0.05), (-0.3, 6.92)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 4.75), (0.56, 4.75, 0.08), (0.62, 5.4, 0.06), (0.66, 6.90, 0.05), (-0.3, 6.90)], rear=True), "uv", under=True)
    v.crisp([(-2.1, 0.74), (-1.2, 0.765), (0, 0.765), (0.9, 0.80), (1.4, 0.845), (2.2, 0.82)])
    # Face: one wide dark mouth holding round lamps, split by a slim fin and fine upright bars.
    mouth = rounded([(-0.25, 0.485), (0.72, 0.485, 0.09), (0.80, 0.665, 0.09), (-0.25, 0.675)], 0.06)
    b.recess(mouth, "front", 0.075, BLACK, CHROME)
    v.bars("Body", mouth, "front", [0.035 + 0.032 * k for k in range(14)], 0.035, 0.007, SATIN, vertical=True)
    line(v, "Body", [(0, 0.578), (0.47, 0.578)], "front", 0.014, CHROME, -0.02, 0.01)
    for poly in (mouth,):
        if not v.far:
            edge = poly[poly[:, 0] > -0.05]
            edge = edge[np.argsort(-np.arctan2(edge[:, 1] - 0.58, edge[:, 0]))]
            b.strip(v.h("Body"), edge, "front", 0.018, CHROME, 0.012, 0.0, step=0.07)
    for x, r in ((0.655, 0.072),):
        v.projector("LightsFront", (x, 0.580), "front", r, 0.030, bezel=CHROME)
        v.projector("LightsFront", (0.500, 0.580), "front", 0.050, 0.032, bezel=CHROME)
    amber = rounded([(0.62, 0.375, 0.02), (0.80, 0.375, 0.02), (0.80, 0.425, 0.02), (0.62, 0.425, 0.02)], 0.05)
    b.recess(amber, "front", 0.02, Look("ff9a2e", 0, 0.3, SIGNAL_R), CHROME, cover=Look("b8651a", 0, 0.1, slot=GLASS))
    v.badge("Hood", (0, 0.79), "front", "fin", 0.05, reverse=True)
    # Tail: long tapering lamps with a chrome spine, above a full bumper.
    tail = rounded([(0.44, 0.690, 0.02), (0.92, 0.640, 0.05), (0.98, 0.760, 0.05), (0.44, 0.745, 0.02)], 0.05)
    b.recess(tail, "rear", 0.035, Look("3a0708", 0, 0.3), CHROME, (0, 0, -1.0), RED_LENS)
    line(v, "LightsRear", [(0.47, 0.733), (0.92, 0.738)], "rear", 0.022, RED, -0.014)
    line(v, "LightsRear", [(0.47, 0.702), (0.70, 0.682)], "rear", 0.026, STOP, -0.016)
    line(v, "LightsRear", [(0.74, 0.679), (0.91, 0.664)], "rear", 0.026, AMBER, -0.016)
    back = rounded([(0.30, 0.695, 0.012), (0.40, 0.690, 0.012), (0.40, 0.735, 0.012), (0.30, 0.735, 0.012)], 0.05)
    b.recess(back, "rear", 0.02, BACKUP, CHROME, cover=LENS)
    v.badge("Trunk", (0, 0.80), "rear", "fin", 0.05)
    dress(v, "VNJ 66", 0.40, 0.58, "Body", [("DoorL", 0.30, 0.755)], -0.52, chrome=True, mirror_look=CHROME, mirror_size=(0.13, 0.10, 0.07))
    # Chrome: bumper blades with overriders, waist and sill mouldings, screen surrounds.
    for view, y, reach, node in (("front", 0.435, 1.02, "BumperF"), ("rear", 0.475, 1.05, "BumperR")):
        b.strip(v.h(node), [(0, y), (reach, y)], view, 0.095, CHROME, 0.034, 0.012, step=0.10)
        if not v.far:
            pos, nor = b.at((0.36, y), view)
            box(v.h(node), pos + nor * 0.055, (0.055, 0.15, 0.06), CHROME, 0.025, 2)
    if not v.far:
        v.rail("Body", 6.90, 1.95, 3.45, 0.016, CHROME, 0.008)
        b.strip(v.h("Body"), [(-0.98, 0.262), (0.80, 0.262)], "side", 0.034, CHROME, 0.010, 0.0, step=0.2)
        for u, rear, r0, r1 in ((1.70, False, 7.06, 7.965), (3.42, True, 7.08, 7.955)):
            poly = v.screen(u, r0, r1, 0.06, rear)
            lu = v.shell.scale[0]
            keep = poly[(poly[:, 0] > 0) & (poly[:, 0] < lu)]
            keep = np.roll(keep, -int(np.argmax(np.linalg.norm(np.diff(np.vstack([keep, keep[:1]]), axis=0), axis=1))) - 1, 0)
            b.strip(v.h("Body"), keep, "uv", 0.018, CHROME, 0.008, 0.0, step=0.12)
        exhaust(v, 0.52, 0.25, 0.028)


NIGHTJAR = dict(
    id="coupe", name="Velmora Nightjar", length=4.58, radius=0.325, rim=0.200, tyre=0.195, track=1.47, arch=0.365, wheel="wire", rim_look=CHROME,
    front=-1.42, rear=1.24, door_span=(-0.63, 0.49), hinge_hood=(0, 0.90, -0.92), hinge_trunk=(0, 0.93, 1.62), hinge_door=(0.84, 0.6, -0.65),
    sculpt=[flare(-1.42, 0.325, 0.365, 0.020, 0.10), flare(1.24, 0.325, 0.365, 0.034, 0.14),
            ridge([(-2.1, 0.74), (-1.2, 0.765), (0, 0.765), (0.9, 0.80), (1.4, 0.845), (2.2, 0.82)], 0.020, 0.05, 0.10, -2.25, 2.3, 0.5)],
    crown_front=0.035,
    rings=[
        Ring(-2.12, 2.12, 0.72, [(-2.1, 0.24), (-1.6, 0.205), (1.4, 0.205), (2.1, 0.28)], 0.45, 2.8, 0.45, 3.0),
        Ring(-2.20, 2.20, 0.790, [(-2.2, 0.27), (-1.6, 0.235), (1.4, 0.235), (2.2, 0.32)], 0.42, 2.9, 0.42, 3.2, r=0.03),
        Ring(-2.23, 2.235, 0.820, [(-2.2, 0.38), (0, 0.35), (2.2, 0.44)], 0.40, 3.0, 0.40, 3.4),
        Ring(-2.255, 2.260, 0.848, [(-2.2, 0.52), (0, 0.52), (2.2, 0.56)], 0.38, 3.1, 0.38, 3.4),
        Ring(-2.275, 2.280, 0.850, [(-2.2, 0.655), (-1.2, 0.68), (0, 0.67), (1.3, 0.73), (2.2, 0.70)], 0.38, 3.1, 0.38, 3.4),
        Ring(-2.255, 2.270, 0.830, [(-2.2, 0.745), (-1.2, 0.815), (0, 0.80), (1.3, 0.870), (2.2, 0.825)], 0.42, 3.0, 0.40, 3.2, cf=0.015, r=0.035),
        Ring(-2.13, 2.180, 0.770, [(-2.1, 0.795), (-1.2, 0.860), (0, 0.845), (1.3, 0.915), (2.2, 0.865)], 0.44, 2.9, 0.42, 3.0, cf=0.012, r=0.045),
        *cabin(Ring(-0.98, 1.70, 0.715, [(-1.0, 0.900), (-0.5, 0.885), (0.5, 0.880), (1.2, 0.925), (1.7, 0.945)], 0.42, 2.4, 0.50, 2.5, cf=0.03, cr=0.02, r=0.03),
               Ring(-0.38, 0.72, 0.555, [(-0.4, 1.215), (0.1, 1.255), (0.6, 1.235), (0.9, 1.205)], 0.28, 2.5, 0.36, 2.5, cf=0.025, cr=0.025, r=0.05), 0.066, 0.12, 0.11),
    ],
    interior=dict(firewall=-0.82, back=1.02, half=0.68, dash_y=0.87, dash_z=-0.52, rows=[0.20, 0.82], hip=0.40, seat_h=0.46, seat_w=0.48, seat="5a2e1c", accent="6d3a24", dash="1c1a18", card="4a2618", shelf=(0.88, 1.05, 1.62)),
    seat_x=0.35, silencer=0.0, draw=draw_nightjar)


# ================================================================= Astrel Petrel, fast sports car

PETREL_LINE = [(-1.9, 0.60), (-1.0, 0.66), (0, 0.64), (0.8, 0.70), (1.4, 0.80), (2.1, 0.83)]


def draw_petrel(v):
    b = v.b
    two_doors(v, 1.74, (2.03, 3.0), None, 0.46, -0.72, 0.25, quarter=False, lean=0.16, radii=(0.03, 0.06, 0.06, 0.05), heel=0.30)
    v.crisp(PETREL_LINE)
    b.panel("Hood", v.wrap([(-0.3, 5.7), (0.52, 5.7, 0.08), (0.74, 6.2, 0.12), (0.76, 6.92, 0.05), (-0.3, 6.92)]), "uv", under=True)
    # Engine cover: louvred dark glass running down from the roof.
    b.panel("Trunk", v.wrap([(-0.3, 6.0), (0.62, 6.0, 0.08), (0.74, 6.9, 0.05), (0.80, 7.97, 0.08), (-0.3, 7.97)], rear=True), "uv", under=False)
    b.window(v.screen(3.56, 7.08, 7.90, 0.06, rear=True), "uv", node="Trunk", frit=0.03)
    if not v.far:
        for k in range(5):
            t = 7.18 + k * 0.145
            v.rail("Trunk", t, 3.62, 5.0, 0.055, GLOSS, 0.012, 0.004)
    # Flank intake behind the door
    intake = rounded([(0.60, 0.40, 0.03), (0.86, 0.50, 0.05), (0.92, 0.73, 0.04), (0.66, 0.655, 0.04)], 0.06)
    b.recess(intake, "side", 0.09, BLACK, GLOSS)
    if not v.far:
        for z in (0.68, 0.77):
            b.strip(v.h("Body"), [(z, 0.42), (z + 0.055, 0.70)], "side", 0.010, GLOSS, 0.02, -0.04)
        b.strip(v.h("Body"), [(-0.80, 0.235), (0.0, 0.225), (0.82, 0.235)], "side", 0.05, GLOSS, 0.045, -0.01, step=0.2)
    # Face: no grille. A blade-thin lamp slit over a hollow cheek each side, low mouth between.
    slit = rounded([(0.50, 0.560, 0.012), (0.78, 0.590, 0.03), (1.14, 0.690, 0.02), (1.05, 0.705, 0.03), (0.74, 0.640, 0.03), (0.50, 0.590, 0.012)], 0.05)
    pocket(v, "Body", slit, "front", 0.07, GLOSS)
    for x, y in ((0.66, 0.600), (0.745, 0.618), (0.83, 0.640)):
        v.projector("LightsFront", (x, y), "front", 0.020, 0.028)
    line(v, "LightsFront", [(0.53, 0.568), (0.78, 0.600), (1.08, 0.690)], "front", 0.010, WHITE_LAMP, -0.010)
    line(v, "LightsFront", [(0.90, 0.672), (1.04, 0.698)], "front", 0.010, AMBER, -0.010)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.46, 0.05), (1.12, 0.50, 0.06), (0.52, 0.505, 0.06), (0.40, 0.555, 0.06), (-0.3, 0.560)], 0.07), "front", under=True)
    cheek = rounded([(0.58, 0.215, 0.04), (0.98, 0.235, 0.04), (0.92, 0.420, 0.05), (0.66, 0.400, 0.04)], 0.06)
    b.recess(cheek, "front", 0.09, BLACK, GLOSS)
    mouth = rounded([(-0.25, 0.225), (0.48, 0.225, 0.04), (0.40, 0.335, 0.05), (-0.25, 0.350)], 0.06)
    b.recess(mouth, "front", 0.07, BLACK, GLOSS)
    v.bars("BumperF", mouth, "front", [0.262, 0.300], 0.03, 0.012, GLOSS)
    if not v.far:
        b.strip(v.h("BumperF"), [(0.60, 0.330), (0.93, 0.350)], "front", 0.014, PAINT_LOOK, 0.03, -0.045)
        b.strip(v.h("BumperF"), [(0, 0.150), (0.7, 0.150), (1.15, 0.165)], "front", 0.05, GLOSS, 0.055, 0.0, step=0.10)
    v.badge("BumperF", (0, 0.50), "front", "kite", 0.032, reverse=True)
    # Tail: a dark full-width band with an open lamp loop at each end, deep finned diffuser.
    band = rounded([(-0.25, 0.655), (0.92, 0.655, 0.05), (1.10, 0.700, 0.04), (1.06, 0.800, 0.05), (-0.25, 0.800)], 0.06)
    b.recess(band, "rear", 0.045, BLACK, GLOSS, (0, 0, -1.0))
    if not v.far:
        b.strip(v.h("LightsRear"), rounded([(0.52, 0.690, 0.03), (0.92, 0.690, 0.04), (1.00, 0.735, 0.03), (0.98, 0.772, 0.03), (0.52, 0.772, 0.03)], 0.05), "rear", 0.016, RED, 0.02, -0.03, closed=True)
    line(v, "LightsRear", [(0.60, 0.732), (0.80, 0.732)], "rear", 0.028, STOP, -0.034, 0.014)
    line(v, "LightsRear", [(0.83, 0.732), (0.95, 0.738)], "rear", 0.022, AMBER, -0.034, 0.014)
    line(v, "LightsRear", [(0.0, 0.732), (0.47, 0.732)], "rear", 0.008, RED, -0.03, 0.014)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.55, 0.05), (1.0, 0.60, 0.06), (-0.3, 0.60)], 0.07), "rear", under=True)
    diffuser = rounded([(-0.25, 0.14), (0.66, 0.14, 0.03), (0.80, 0.385, 0.05), (-0.25, 0.400)], 0.06)
    b.recess(diffuser, "rear", 0.10, BLACK, GLOSS, (0, 0, -1.0))
    if not v.far:
        for x in (0.0, 0.20, 0.40, 0.60):
            pos, _ = b.at((x, 0.26), "rear")
            box(v.h("BumperR") if x else v.w("BumperR"), pos + [0, -0.02, -0.08], (0.014, 0.22, 0.20), GLOSS, 0.005, 1, euler(x=-14))
        line(v, "LightsRear", [(0.0, 0.415), (0.09, 0.415)], "rear", 0.022, BACKUP, 0.002)
    v.badge("BumperR", (0, 0.86), "rear", "kite", 0.032)
    dress(v, "PTRL 9", 0.42, 0.50, "BumperR", [("DoorL", 0.28, 0.61)], -0.60, mirror_look=GLOSS, mirror_size=(0.19, 0.105, 0.11))
    # Tail blade on two posts
    if True:
        blade = v.w("Trunk")

        def sweep(q, p):
            p[..., 2] += 0.06 * q[..., 0] ** 2
            p[..., 1] += 0.012 * q[..., 0] ** 2
            return p
        for side in (-1, 1):
            box(blade, (side * 0.40, 1.055, 1.99), (0.80, 0.022, 0.20), GLOSS, 0.009, 1, euler(x=7), None)
            if not v.far:
                box(blade, (side * 0.45, 0.97, 1.96), (0.018, 0.17, 0.11), GLOSS, 0.007, 1, euler(x=-12))
    for x in (0.10,):
        exhaust(v, x, 0.465, 0.042, look=DARK_CHROME, out=0.03)


PETREL = dict(
    id="sports", name="Astrel Petrel", length=4.40, radius=0.340, rim=0.262, tyre=0.265, track=1.655, arch=0.385, wheel="twin", rim_look=DARK_CHROME,
    front=-1.28, rear=1.32, door_span=(-0.73, 0.44), hinge_hood=(0, 0.80, -1.10), hinge_trunk=(0, 1.08, 0.62), hinge_door=(0.94, 0.5, -0.75), belt=7,
    sculpt=[flare(-1.28, 0.34, 0.385, 0.030, 0.18), flare(1.32, 0.34, 0.385, 0.045, 0.22), ridge(PETREL_LINE, 0.024, 0.06, 0.16, -1.9, 2.15), scoop(-0.9, 1.0, 0.24, 0.62, 0.050, 0.4)],
    crown_front=0.0, crown_rear=0.0, hull_floor=0.2,
    rings=[
        Ring(-2.05, 2.02, 0.82, [(-2.0, 0.135), (-1.3, 0.125), (1.3, 0.125), (2.0, 0.20)], 0.70, 2.3, 0.45, 2.8),
        Ring(-2.16, 2.12, 0.905, [(-2.1, 0.165), (-1.3, 0.150), (1.3, 0.150), (2.1, 0.23)], 0.74, 2.3, 0.45, 2.9, r=0.025),
        Ring(-2.19, 2.17, 0.940, [(-2.1, 0.27), (0, 0.26), (2.1, 0.36)], 0.78, 2.3, 0.46, 2.9),
        Ring(-2.19, 2.20, 0.955, [(-2.1, 0.39), (0, 0.42), (2.1, 0.54)], 0.82, 2.3, 0.48, 2.9),
        Ring(-2.14, 2.21, 0.950, [(-2.1, 0.50), (-1.2, 0.60), (0, 0.58), (1.3, 0.70), (2.1, 0.74)], 0.84, 2.3, 0.50, 2.8),
        Ring(-2.02, 2.20, 0.925, [(-2.0, 0.555), (-1.25, 0.735), (0, 0.72), (1.3, 0.855), (2.1, 0.865)], 0.84, 2.3, 0.52, 2.7, cf=0.01, r=0.04),
        Ring(-1.86, 2.14, 0.850, [(-1.9, 0.600), (-1.25, 0.780), (0, 0.765), (1.3, 0.905), (2.1, 0.920)], 0.78, 2.3, 0.50, 2.7, cf=0.005, r=0.05),
        *cabin(Ring(-1.14, 1.62, 0.775, [(-1.2, 0.790), (-0.5, 0.800), (0.4, 0.820), (1.0, 0.880), (1.6, 0.930)], 0.56, 2.3, 0.95, 2.3, cf=0.04, cr=0.03, r=0.035),
               Ring(-0.36, 0.46, 0.560, [(-0.4, 1.070), (0.0, 1.105), (0.4, 1.090), (0.7, 1.060)], 0.26, 2.4, 0.30, 2.3, cf=0.03, cr=0.02, r=0.05), 0.050, 0.08, 0.08),
    ],
    interior=dict(firewall=-0.88, back=0.62, half=0.72, dash_y=0.80, dash_z=-0.62, rows=[0.10], hip=0.31, floor=0.17, seat_h=0.54, seat_w=0.48, lean=24, seat="1c1d20", accent="b23a22", column=-18, bulkhead=(0.66, 0.2, 0.86)),
    seat_x=0.36, silencer=0.0, draw=draw_petrel)


# ================================================================= Dunmarrow Fellside, pickup

def draw_fellside(v):
    b = v.b
    four_doors(v, 1.70, (2.05, 3.04), 3.62, 0.02, -0.88, 0.50, (0.86, 0.93), low=7.07, high=7.94, radii=(0.03, 0.06, 0.04, 0.04), pillar=0.04, lean=0.02)
    v.crisp(FELL_LINE)
    b.panel("Hood", v.wrap([(-0.3, 5.25), (0.74, 5.25, 0.06), (0.86, 5.9, 0.08), (0.88, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    # Load bed: a deep pocket in the rear deck, then the tailgate.
    bed = rounded([(-0.3, 1.13), (0.765, 1.13, 0.05), (0.765, 2.60, 0.05), (-0.3, 2.60)], 0.12)
    b.recess(bed, "top", 0.50, Look("1d1f20", 0, 0.85), Look("222425", 0, 0.8), (0, -1.0, 0), z_range=(0.98, 2.9))
    b.panel("Trunk", rounded([(-0.3, 0.66), (0.735, 0.66, 0.05), (0.735, 1.115, 0.05), (-0.3, 1.115)], 0.08), "rear", under=True)
    if not v.far:
        for x in np.linspace(0.08, 0.68, 6):
            box(v.h("Body"), (x, 0.665, 1.86), (0.05, 0.016, 1.42), Look("2b2d2e", 0, 0.8), 0.006)
        box(v.h("Body"), (0.70, 0.80, 1.62), (0.12, 0.26, 0.75), Look("222425", 0, 0.8), 0.05, 2)
        b.strip(v.h("Body"), [(0.80, 1.14), (0.80, 2.58)], "top", 0.075, TRIM, 0.014, 0.0, step=0.2, z_range=(0.98, 2.9))
        # Load bar behind the cab
        tube(v.w("Body"), [(-0.78, 1.17, 1.24), (-0.74, 1.62, 1.12), (-0.62, 1.74, 1.09), (0.62, 1.74, 1.09), (0.74, 1.62, 1.12), (0.78, 1.17, 1.24)], 0.032, TRIM, 10)
        for x in (-0.3, 0.3):
            box(v.w("LightsFront"), (x, 1.80, 1.08), (0.24, 0.085, 0.06), GLOSS, 0.02, 2)
            box(v.w("LightsFront"), (x, 1.80, 1.052), (0.205, 0.055, 0.02), lamp(HEAD, "fff4dc"), 0.008, 1)
    # Face: a bluff panel with two stacked slots; square lamps with a bright corner bracket.
    for lo, hi, n in ((0.905, 1.005, 2), (0.745, 0.865, 3)):
        slot = rounded([(-0.25, lo), (0.545, lo, 0.03), (0.545, hi, 0.03), (-0.25, hi)], 0.08)
        b.recess(slot, "front", 0.06, BLACK, TRIM)
        v.bars("Body", slot, "front", [0.06 + 0.08 * k for k in range(7)], 0.03, 0.016, TRIM, vertical=True)
    b.tint(rounded([(-0.25, 0.715), (0.58, 0.715, 0.04), (0.58, 1.035, 0.04), (-0.25, 1.035)], 0.08), "front", TRIM)
    v.badge("Body", (0, 0.885), "front", "bars", 0.055, SATIN, reverse=True)
    head = rounded([(0.61, 0.79, 0.025), (0.93, 0.79, 0.03), (1.02, 0.83, 0.03), (1.02, 1.00, 0.03), (0.61, 1.00, 0.025)], 0.05)
    pocket(v, "Body", head, "front", 0.08, GLOSS)
    v.projector("LightsFront", (0.715, 0.900), "front", 0.052, 0.035)
    v.projector("LightsFront", (0.850, 0.900), "front", 0.045, 0.035)
    line(v, "LightsFront", [(0.635, 0.805), (0.635, 0.980), (0.94, 0.980)], "front", 0.018, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(0.72, 0.812), (0.98, 0.830)], "front", 0.018, AMBER, -0.014)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.655, 0.05), (1.10, 0.695, 0.05), (-0.3, 0.695)], 0.08), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.60, 0.05), (1.06, 0.62, 0.05), (-0.3, 0.62)], 0.08), "front", TRIM)
    low = rounded([(-0.25, 0.44), (0.60, 0.44, 0.03), (0.54, 0.56, 0.03), (-0.25, 0.56)], 0.08)
    b.recess(low, "front", 0.05, BLACK, TRIM)
    if not v.far:
        for x in (0.42,):
            pos, nor = b.at((x, 0.40), "front")
            tube(v.h("BumperF"), [pos + [-0.03, 0, 0.03], pos + [-0.03, 0, -0.05], pos + [0.03, 0, -0.05], pos + [0.03, 0, 0.03]], 0.014, Look("b5432a", 0.3, 0.5), 7)
        v.projector("LightsFront", (0.83, 0.50), "front", 0.042, 0.004, bezel=TRIM)
    # Tail
    tail = rounded([(0.775, 0.70, 0.02), (0.93, 0.70, 0.02), (0.96, 1.10, 0.03), (0.775, 1.10, 0.02)], 0.06)
    pocket(v, "Body", tail, "rear", 0.04, Look("2a0506", 0, 0.3), RED_LENS)
    line(v, "LightsRear", [(0.80, 0.97), (0.80, 1.075), (0.92, 1.075), (0.92, 0.97)], "rear", 0.020, RED, -0.014)
    line(v, "LightsRear", [(0.80, 0.925), (0.92, 0.925)], "rear", 0.050, STOP, -0.016)
    line(v, "LightsRear", [(0.80, 0.845), (0.92, 0.845)], "rear", 0.050, AMBER, -0.016)
    line(v, "LightsRear", [(0.80, 0.765), (0.92, 0.765)], "rear", 0.050, BACKUP, -0.016)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.60, 0.05), (0.80, 0.635, 0.05), (-0.3, 0.635)], 0.08), "rear", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.58, 0.05), (0.80, 0.615, 0.05), (-0.3, 0.615)], 0.08), "rear", TRIM)
    if not v.far:
        b.text(v.w("Trunk"), "FELLSIDE", (0.0, 0.93), 0.11, "rear", Look("8f9396", 0.9, 0.35), lift=0.006, stretch=1.25)
        pos, nor = b.at((0.0, 0.93), "rear")
        box(v.w("Trunk"), (0, 1.07, pos[2] + 0.01), (0.20, 0.035, 0.03), GLOSS, 0.01, 2)
        b.strip(v.h("Body"), [(-1.18, 0.40), (1.02, 0.40)], "side", 0.10, TRIM, 0.05, -0.012, step=0.25)
        exhaust(v, 0.62, 0.40, 0.032, both=False)
    dress(v, "DFL 4402", 0.575, 0.76, "Trunk", [("DoorL", -0.14, 0.985), ("Body", 0.74, 0.995)], -0.74, mirror_look=TRIM, mirror_size=(0.19, 0.22, 0.12))


FELL_LINE = [(-2.5, 1.00), (-1.5, 1.025), (0, 1.03), (1.5, 1.045), (2.6, 1.05)]
FELLSIDE = dict(
    id="pickup", name="Dunmarrow Fellside", length=5.36, radius=0.395, rim=0.225, tyre=0.260, track=1.68, arch=0.468, arch_power=2.5, arch_trim=0.075, wheel="five", rim_look=Look("4b4e50", 0.9, 0.4),
    front=-1.76, rear=1.66, door_span=(-0.88, 0.02), hinge_hood=(0, 1.16, -1.22), hinge_trunk=(0, 0.66, 2.66), hinge_door=(0.97, 0.8, -0.90),
    sculpt=[flare(-1.76, 0.395, 0.468, 0.035, 0.16), flare(1.66, 0.395, 0.468, 0.035, 0.16), ridge(FELL_LINE, 0.018, 0.05, 0.12, -2.4, 2.65), scoop(-1.15, 1.05, 0.50, 0.95, 0.022),
            bonnet_ridge([(-2.5, 0.50), (-1.4, 0.52)], 0.022, 0.09, 0.06, -2.55, -1.15)],
    crown_front=0.03, crown_rear=0.0, hull_floor=0.42, mesh=0.15,
    rings=[
        Ring(-2.52, 2.52, 0.86, [(-2.5, 0.40), (-1.8, 0.35), (1.7, 0.35), (2.5, 0.42)], 0.40, 3.0, 0.28, 4.0),
        Ring(-2.62, 2.62, 0.930, [(-2.6, 0.43), (-1.8, 0.375), (1.7, 0.375), (2.6, 0.45)], 0.40, 3.2, 0.26, 4.0, r=0.03),
        Ring(-2.665, 2.67, 0.945, [(-2.6, 0.54), (0, 0.50), (2.6, 0.55)], 0.42, 3.2, 0.24, 4.0),
        Ring(-2.665, 2.675, 0.952, [(-2.6, 0.70), (0, 0.68), (2.6, 0.72)], 0.44, 3.2, 0.22, 4.0),
        Ring(-2.645, 2.675, 0.952, [(-2.6, 0.92), (0, 0.91), (2.6, 0.94)], 0.46, 3.2, 0.22, 4.0),
        Ring(-2.605, 2.670, 0.940, [(-2.6, 1.045), (-1.5, 1.115), (0, 1.135), (1.5, 1.150), (2.6, 1.155)], 0.48, 3.1, 0.22, 4.0, cf=0.02, r=0.045),
        Ring(-2.50, 2.645, 0.890, [(-2.5, 1.090), (-1.5, 1.155), (0, 1.170), (1.5, 1.175), (2.6, 1.175)], 0.48, 3.0, 0.20, 4.0, cf=0.015, r=0.035),
        *cabin(Ring(-1.36, 1.02, 0.840, [(-1.4, 1.190), (-0.5, 1.190), (0.5, 1.195), (1.0, 1.195)], 0.42, 2.7, 0.14, 4.0, cf=0.03, r=0.03),
               Ring(-0.66, 0.945, 0.690, [(-0.7, 1.730), (0.0, 1.775), (0.6, 1.775), (1.0, 1.755)], 0.28, 2.8, 0.16, 3.8, cf=0.03, r=0.055), 0.070, 0.13, 0.09),
    ],
    interior=dict(firewall=-1.10, back=0.92, half=0.80, dash_y=1.16, dash_z=-0.90, rows=[-0.22, 0.56], hip=0.70, floor=0.46, seat_w=0.54, seat="33302b", accent="4d4a43", column=-28),
    seat_x=0.42, draw=draw_fellside)


# ================================================================= Dunmarrow Packhorse, delivery van

def draw_packhorse(v):
    b = v.b
    b.window(v.screen(1.70, 7.08, 7.95, 0.07), "uv", frit=0.04)
    split, front = -0.62, -1.46
    door = rounded([(front, 0.33, 0.07), (split, 0.31, 0.05), (split, v.y(split, 0.86), 0.10), (*v.zy(1.97, 7.86), 0.12), (*v.zy(1.97, 6.98), 0.06), (front - 0.02, 0.80, 0.12)], 0.09)
    b.panel("DoorL", door)
    b.window(v.glass([(2.04, 7.06, 0.03), (("z", split - 0.06), 7.06, 0.05), (("z", split - 0.07), 7.76, 0.06), (2.04, 7.76, 0.10)]), "uv", node="DoorL")
    # Load space: sliding door, its rail, and two pressed panels.
    y0 = 0.31
    b.panel("Body", rounded([(split + 0.05, y0, 0.05), (0.72, y0, 0.05), (0.72, v.y(0.5, 0.90), 0.06), (split + 0.05, v.y(split, 0.90), 0.06)], 0.12))
    for z0, z1, lo in ((split + 0.14, 0.63, 0.92), (0.84, 2.30, 1.16)):
        press = rounded([(z0, lo, 0.05), (z1, lo, 0.05), (z1, 1.80, 0.05), (z0, 1.80, 0.05)], 0.14)
        b.recess(press, "side", 0.010, PAINT_LOOK, PAINT_LOOK)
    if not v.far:
        b.strip(v.h("Body"), [(0.78, 1.06), (2.12, 1.06)], "side", 0.030, TRIM, 0.012, 0.0, step=0.3)
        for a, c in ((-1.18, 1.10), (2.02, 2.36)):
            b.strip(v.h("Body"), [(a, 0.50), (c, 0.50)], "side", 0.085, TRIM, 0.022, 0.0, step=0.3)
    b.panel("Hood", v.wrap([(-0.3, 5.25), (0.72, 5.25, 0.07), (0.84, 5.9, 0.08), (0.84, 6.92, 0.05), (-0.3, 6.92)]), "uv", under=True)
    # Face: a deep dark bib from bumper to bonnet with lamps high in the corners.
    bib = rounded([(-0.25, 0.60), (0.40, 0.60, 0.05), (0.56, 0.86, 0.05), (-0.25, 0.86)], 0.08)
    b.recess(bib, "front", 0.05, BLACK, TRIM)
    v.bars("Body", bib, "front", [0.645, 0.695, 0.745, 0.795, 0.835], 0.02, 0.020, TRIM)
    v.badge("Body", (0, 0.745), "front", "bars", 0.06, SATIN, reverse=True)
    head = rounded([(0.66, 0.78, 0.04), (0.92, 0.74, 0.05), (1.10, 0.86, 0.04), (1.18, 1.06, 0.03), (0.98, 0.99, 0.06), (0.68, 0.90, 0.03)], 0.06)
    pocket(v, "Body", head, "front", 0.08, GLOSS)
    v.projector("LightsFront", (0.80, 0.845), "front", 0.050, 0.035)
    v.projector("LightsFront", (0.93, 0.880), "front", 0.045, 0.035)
    line(v, "LightsFront", [(0.70, 0.790), (0.91, 0.758), (1.06, 0.862)], "front", 0.016, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(1.02, 0.930), (1.12, 1.010)], "front", 0.026, AMBER, -0.014)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.54, 0.05), (-0.3, 0.56)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.52, 0.05), (-0.3, 0.54)], 0.09), "front", TRIM)
    low = rounded([(-0.25, 0.27), (0.62, 0.27, 0.03), (0.62, 0.37, 0.03), (-0.25, 0.37)], 0.09)
    b.recess(low, "front", 0.05, BLACK, TRIM)
    # Tail: twin barn doors with hinges, tall lamps on the corners.
    b.panel("Trunk", v.wrap([(-0.4, 2.5), (0.74, 2.5, 0.05), (0.74, 7.0, 0.05), (0.72, 7.93, 0.06), (-0.4, 7.93)], rear=True, step=0.12), "uv", under=False)
    b.window(v.wrap([(0.07, 7.10, 0.05), (0.62, 7.10, 0.06), (0.61, 7.55, 0.06), (0.07, 7.55, 0.05)], rear=True, step=0.10), "uv", node="Trunk")
    if not v.far:
        sh = v.shell
        for y in np.linspace(2.6, 7.86, 24):
            pass
        uv = np.array([(sh.scale[0] - 0.0005, sh.v_at(r)) for r in np.linspace(2.55, 7.92, 16)])
        b.strip(v.w("Trunk"), uv, "uv", 0.012, BLACK, 0.003, 0.0, step=0.3)
        for r in (4.0, 7.15, 7.75):
            p, n = sh.sample(np.array(sh.unroll([(0.765, r)], True)))
            box(v.h("Body"), p[0] + n[0] * 0.012, (0.10, 0.045, 0.03), TRIM, 0.01, 2)
        p, n = b.at((0.10, 0.96), "rear")
        box(v.w("Trunk"), p + n * 0.02, (0.05, 0.16, 0.03), TRIM, 0.012, 2)
    tail = rounded([(0.80, 0.68, 0.03), (0.98, 0.68, 0.03), (0.98, 1.02, 0.03), (0.80, 1.02, 0.03)], 0.07)
    pocket(v, "Body", tail, "rear", 0.03, Look("2a0506", 0, 0.3), RED_LENS)
    for y, look, w in ((0.985, RED, 0.03), (0.915, STOP, 0.06), (0.83, AMBER, 0.06), (0.745, BACKUP, 0.06)):
        line(v, "LightsRear", [(0.82, y), (0.95, y)], "rear", w, look, -0.012)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.46, 0.05), (-0.3, 0.46)], 0.09), "rear", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.42, 0.05), (1.42, 0.45, 0.05), (-0.3, 0.45)], 0.09), "rear", TRIM)
    dress(v, "PKH 731", 0.455, 0.62, "Trunk", [("DoorL", -0.76, 0.985), ("Body", -0.40, 0.985)], -1.32, mirror_look=TRIM, mirror_size=(0.18, 0.28, 0.12))


PACKHORSE = dict(
    id="van", name="Dunmarrow Packhorse", length=5.24, radius=0.345, rim=0.205, tyre=0.225, track=1.72, arch=0.405, arch_trim=0.05, wheel="steel", rim_look=Look("9a9ea1", 0.8, 0.45),
    front=-1.66, rear=1.60, door_span=(-1.46, -0.63), hinge_hood=(0, 1.18, -1.95), hinge_trunk=(0, 1.95, 2.52), hinge_door=(0.98, 0.8, -1.48),
    sculpt=[flare(-1.66, 0.345, 0.405, 0.016), flare(1.60, 0.345, 0.405, 0.016), scoop(-1.3, 1.2, 0.36, 0.90, 0.012)],
    crown_front=0.06, crown_rear=0.0, bulge=0.030, hull_floor=0.3, mesh=0.17, liner="77736c",
    rings=[
        Ring(-2.46, 2.52, 0.90, [(-2.4, 0.22), (-1.7, 0.20), (1.6, 0.20), (2.5, 0.28)], 0.55, 2.7, 0.22, 4.0),
        Ring(-2.56, 2.59, 0.965, [(-2.5, 0.25), (-1.7, 0.225), (1.6, 0.225), (2.5, 0.31)], 0.58, 2.7, 0.20, 4.0, r=0.03),
        Ring(-2.61, 2.615, 0.985, [(-2.5, 0.40), (0, 0.38), (2.5, 0.42)], 0.60, 2.7, 0.18, 4.0),
        Ring(-2.61, 2.605, 0.992, [(-2.5, 0.60), (0, 0.58), (2.5, 0.60)], 0.62, 2.7, 0.18, 4.0),
        Ring(-2.56, 2.60, 0.992, [(-2.5, 0.84), (0, 0.80), (2.5, 0.80)], 0.64, 2.7, 0.18, 4.0),
        Ring(-2.47, 2.598, 0.985, [(-2.4, 0.980), (-1.6, 1.030), (0, 1.000), (2.5, 1.000)], 0.66, 2.6, 0.18, 4.0, cf=0.02),
        Ring(-2.34, 2.596, 0.975, [(-2.3, 1.050), (-1.6, 1.085), (0, 1.060), (2.5, 1.060)], 0.66, 2.6, 0.18, 4.0, cf=0.02, r=0.05),
        *cabin(Ring(-2.02, 2.594, 0.955, [(-2.0, 1.150), (-1.4, 1.120), (0, 1.115), (2.5, 1.115)], 0.55, 2.5, 0.18, 4.0, cf=0.03, r=0.04),
               Ring(-1.18, 2.545, 0.835, [(-1.2, 1.995), (-0.6, 2.090), (1.0, 2.110), (2.5, 2.090)], 0.42, 2.6, 0.20, 3.8, cf=0.03, r=0.08), 0.110, 0.18, 0.12),
    ],
    interior=dict(firewall=-1.75, back=-0.30, half=0.86, dash_y=1.13, dash_z=-1.42, rows=[-0.72], hip=0.74, floor=0.42, seat_w=0.50, lean=10, seat="2f3338", accent="48505a", column=-36, bulkhead=(-0.32, 0.4, 2.0)),
    seat_x=0.46, draw=draw_packhorse)


# ================================================================= Quillan Parlour, taxi

PARLOUR_LINE = [(-2.0, 0.84), (-1.0, 0.875), (0.3, 0.885), (2.1, 0.90)]


def draw_parlour(v):
    b = v.b
    four_doors(v, 1.72, (2.04, 3.10), 3.50, 0.36, -0.72, 0.31, (0.98, 1.06), radii=(0.03, 0.07, 0.10, 0.06), lean=0.03)
    v.crisp(PARLOUR_LINE)
    # Livery: a dark teal skirt with a cut-corner wave along the doors.
    teal = Look("0f4a48", 0.0, 0.3)
    b.tint(rounded([(-2.4, 0.0), (2.4, 0.0), (2.4, 0.505), (0.86, 0.505, 0.04), (0.70, 0.62, 0.04), (-0.50, 0.62, 0.04), (-0.66, 0.505, 0.04), (-2.4, 0.505)], 0.12), "side", teal)
    b.panel("Hood", v.wrap([(-0.3, 5.3), (0.68, 5.3, 0.07), (0.80, 5.9, 0.10), (0.80, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 4.05), (0.56, 4.05, 0.06), (0.60, 5.2, 0.06), (0.74, 5.6, 0.08), (0.74, 6.92, 0.05), (-0.3, 6.92)], rear=True), "uv", under=True)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.545, 0.05), (0.92, 0.565, 0.05), (-0.3, 0.565)], 0.07), "front", under=True)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.560, 0.04), (0.95, 0.580, 0.06), (-0.3, 0.580)], 0.07), "rear", under=True)
    # Face: an arched grille like a shopfront awning, tall oval lamps.
    awning = np.array([(x, 0.60) for x in np.linspace(-0.25, 0.36, 8)] + [(0.36 * math.cos(a) , 0.66 + 0.175 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 9)] + [(-0.25, 0.835)])
    b.recess(resample(awning, 0.06), "front", 0.055, BLACK, CHROME)
    v.bars("Body", resample(awning, 0.06), "front", [0.045 + 0.055 * k for k in range(7)], 0.018, 0.012, CHROME, vertical=True)
    if not v.far:
        b.strip(v.h("Body"), [(0.36 * math.cos(a), 0.66 + 0.175 * math.sin(a)) for a in np.linspace(-0.0, math.pi / 2, 10)], "front", 0.024, CHROME, 0.014, 0.0)
        b.strip(v.h("Body"), [(0, 0.598), (0.37, 0.598)], "front", 0.024, CHROME, 0.014, 0.0)
    lampshape = ellipse(0.70, 0.735, 0.135, 0.105, 24, 2.6)
    pocket(v, "Body", lampshape, "front", 0.07, GLOSS)
    v.projector("LightsFront", (0.675, 0.735), "front", 0.062, 0.030, bezel=CHROME)
    if not v.far:
        b.strip(v.h("LightsFront"), ellipse(0.70, 0.735, 0.118, 0.089, 22, 2.6), "front", 0.012, WHITE_LAMP, 0.006, -0.012, closed=True)
    line(v, "LightsFront", [(0.775, 0.700), (0.775, 0.770)], "front", 0.034, AMBER, -0.016)
    low = rounded([(-0.25, 0.27), (0.60, 0.27, 0.05), (0.56, 0.39, 0.05), (-0.25, 0.39)], 0.07)
    b.recess(low, "front", 0.05, BLACK, TRIM)
    v.bars("BumperF", low, "front", [0.31, 0.35], 0.02, 0.012, TRIM)
    v.badge("Hood", (0, 0.905), "front", "bars", 0.034, reverse=True)
    # Tail
    tail = ellipse(0.81, 0.765, 0.125, 0.115, 26, 3.0)
    pocket(v, "Body", tail, "rear", 0.045, Look("2a0506", 0, 0.3), RED_LENS)
    if not v.far:
        b.strip(v.h("LightsRear"), ellipse(0.81, 0.765, 0.107, 0.097, 24, 3.0), "rear", 0.016, RED, 0.008, -0.014, closed=True)
    line(v, "LightsRear", [(0.735, 0.80), (0.885, 0.80)], "rear", 0.044, STOP, -0.018)
    line(v, "LightsRear", [(0.735, 0.745), (0.885, 0.745)], "rear", 0.036, AMBER, -0.018)
    line(v, "LightsRear", [(0.745, 0.700), (0.875, 0.700)], "rear", 0.030, BACKUP, -0.018)
    v.badge("Trunk", (0, 0.90), "rear", "bars", 0.036)
    dress(v, "CAB 118", 0.475, 0.70, "Trunk", [("DoorL", 0.18, 0.835), ("Body", 1.04, 0.845)], -0.60, chrome=True)
    v.rail("Body", 6.93, 1.98, 3.4, 0.016, CHROME, 0.008)
    # Roof sign
    roof = v.shell.sample(np.array([[v.u_of(2.35, 11), v.shell.scale[1]]]), False)[0]
    sign = v.w("Body")

    def wedge(q, p):
        p[..., 0] *= 1 - 0.10 * q[..., 1]
        p[..., 2] *= 1 - 0.30 * q[..., 1]
        return p
    c = np.array([0, roof[1] + 0.095, 0.02])
    box(sign, c, (0.62, 0.15, 0.17), Look("ffc64a", 0, 0.35, SIGN), 0.03, 1 if v.far else 2, warp=wedge)
    if not v.far:
        box(sign, c - [0, 0.078, 0], (0.68, 0.028, 0.22), TRIM, 0.012, 2)
        flat = text_outline("TAXI", 0.082).reshape(-1, 2) * [1.25, 1]
        for s in (-1, 1):
            tilt = 0.30 * 0.085 / 0.075
            p = np.stack([flat[:, 0] * s, flat[:, 1] + c[1], c[2] + s * (0.0865 - flat[:, 1] * tilt)], 1)
            sign.add(p.reshape(-1, 3, 3), np.broadcast_to([0, 0.3, s * 0.95], (len(p) // 3, 3, 3)), Look("14201f", 0, 0.5))
        for reverse, node in ((True, "R"), (False, "L")):
            word = Part()
            b.text(word, "PORT MAREN CABS", (0.12, 0.545), 0.050, "side", Look("f3e3bd", 0, 0.4), reverse=reverse, stretch=1.1)
            v.w("DoorR" if reverse else "DoorL").merge(word, mirror=not reverse)
        exhaust(v, 0.50, 0.27, 0.03, both=False)


PARLOUR = dict(
    id="taxi", name="Quillan Parlour", length=4.48, radius=0.330, rim=0.215, tyre=0.205, track=1.565, arch=0.378, wheel="cap", rim_look=Look("c9cccd", 0.9, 0.22),
    front=-1.36, rear=1.40, door_span=(-0.74, 0.36), hinge_hood=(0, 1.07, -1.08), hinge_trunk=(0, 1.10, 1.76), hinge_door=(0.89, 0.6, -0.74),
    sculpt=[flare(-1.36, 0.33, 0.378, 0.026), flare(1.40, 0.33, 0.378, 0.026), ridge(PARLOUR_LINE, 0.012, 0.05, 0.10, -1.95, 2.1), scoop(-0.95, 1.0, 0.30, 0.60, 0.014)],
    crown_front=0.045, crown_rear=0.03,
    rings=[
        Ring(-2.08, 2.08, 0.79, [(-2.0, 0.22), (-1.4, 0.185), (1.4, 0.19), (2.1, 0.25)], 0.58, 2.4, 0.50, 2.6),
        Ring(-2.18, 2.18, 0.865, [(-2.1, 0.245), (-1.4, 0.215), (1.4, 0.22), (2.1, 0.28)], 0.60, 2.4, 0.50, 2.7, r=0.03),
        Ring(-2.23, 2.23, 0.888, [(-2.1, 0.37), (0, 0.34), (2.1, 0.42)], 0.62, 2.4, 0.52, 2.7),
        Ring(-2.24, 2.24, 0.898, [(-2.1, 0.56), (0, 0.55), (2.1, 0.60)], 0.64, 2.4, 0.54, 2.7),
        Ring(-2.22, 2.23, 0.898, [(-2.1, 0.74), (0, 0.78), (2.1, 0.79)], 0.66, 2.4, 0.56, 2.7),
        Ring(-2.15, 2.20, 0.882, [(-2.1, 0.865), (-1.2, 0.965), (0, 0.975), (1.2, 0.985), (2.1, 0.965)], 0.68, 2.4, 0.56, 2.6, cf=0.02, r=0.05),
        Ring(-2.00, 2.14, 0.825, [(-1.9, 0.935), (-1.2, 1.015), (0, 1.015), (1.2, 1.030), (2.1, 1.035)], 0.66, 2.4, 0.52, 2.6, cf=0.015, cr=0.01, r=0.05),
        *cabin(Ring(-1.12, 1.80, 0.780, [(-1.1, 1.070), (-0.5, 1.040), (0.5, 1.045), (1.3, 1.070), (1.8, 1.095)], 0.48, 2.4, 0.46, 2.6, cf=0.03, cr=0.015, r=0.03),
               Ring(-0.52, 1.38, 0.660, [(-0.5, 1.545), (0.1, 1.592), (0.9, 1.580), (1.4, 1.540)], 0.32, 2.5, 0.36, 2.6, cf=0.03, cr=0.02, r=0.055), 0.078, 0.13, 0.11),
    ],
    interior=dict(firewall=-0.90, back=1.36, half=0.75, dash_y=1.03, dash_z=-0.66, rows=[0.02, 0.96], hip=0.56, floor=0.29, seat="26221f", accent="3b332c", shelf=(1.05, 1.32, 1.70)),
    draw=draw_parlour)


# ================================================================= Brannoch Bulwark, patrol car

BULWARK_LINE = [(-2.2, 0.80), (-1.2, 0.86), (0, 0.885), (1.2, 0.91), (2.4, 0.93)]


def draw_bulwark(v):
    b = v.b
    four_doors(v, 1.73, (2.03, 2.80), 3.66, 0.30, -0.80, 0.33, (0.96, 1.08), radii=(0.03, 0.09, 0.05, 0.03), lean=0.03, screens=(7.08, 7.95, 7.12, 7.90))
    b.window(v.glass([(2.875, 7.07, 0.03), (3.16, 7.07, 0.05), (3.12, 7.94, 0.08), (2.875, 7.94, 0.03)]), "uv")
    v.crisp(BULWARK_LINE)
    # Livery: Port Maren Constabulary. Slanted blades in navy and sea-lime sweep back from the front wheel.
    navy, lime = Look("14264a", 0.0, 0.32), Look("b7d334", 0.0, 0.35)
    for z0, z1, look in ((-0.98, 0.10, navy), (0.16, 0.32, lime), (0.38, 0.90, navy), (0.96, 1.06, lime), (1.12, 1.40, navy)):
        lean = 0.30
        b.tint(rounded([(z0, 0.40, 0.01), (z1, 0.40, 0.01), (z1 + lean, 0.735, 0.01), (z0 + lean, 0.735, 0.01)], 0.15), "side", look)
    b.panel("Hood", v.wrap([(-0.3, 5.3), (0.70, 5.3, 0.06), (0.84, 5.9, 0.10), (0.84, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 3.4), (0.64, 3.4, 0.07), (0.70, 5.2, 0.05), (0.76, 6.8, 0.05), (0.84, 7.97, 0.08), (-0.3, 7.97)], rear=True), "uv", under=False)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.60, 0.05), (1.12, 0.635, 0.05), (-0.3, 0.635)], 0.08), "front", under=True)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.62, 0.05), (0.98, 0.655, 0.06), (0.68, 0.565, 0.05), (-0.3, 0.565)], 0.08), "rear", under=True)
    # Face: the maker's split shield, deeper here, behind a push frame.
    grille = rounded([(-0.25, 0.665), (0.44, 0.665, 0.05), (0.56, 0.800, 0.05), (-0.25, 0.815)], 0.07)
    b.recess(grille, "front", 0.055, BLACK, GLOSS)
    v.bars("Body", grille, "front", [0.695, 0.722, 0.768, 0.792], 0.02, 0.011, GLOSS)
    line(v, "Body", [(0, 0.745), (0.52, 0.750)], "front", 0.020, SATIN, -0.008, 0.012)
    v.badge("Body", (0, 0.745), "front", "gate", 0.045, reverse=True)
    lower = rounded([(-0.25, 0.30), (0.68, 0.30, 0.04), (0.62, 0.47, 0.05), (-0.25, 0.48)], 0.07)
    b.recess(lower, "front", 0.05, BLACK, TRIM)
    v.bars("BumperF", lower, "front", [0.335, 0.375, 0.415, 0.45], 0.02, 0.012, TRIM)
    head = rounded([(0.65, 0.685, 0.03), (1.12, 0.700, 0.04), (1.32, 0.845, 0.03), (1.02, 0.820, 0.05), (0.65, 0.795, 0.02)], 0.05)
    pocket(v, "Body", head, "front", 0.09, GLOSS)
    for x in (0.74, 0.85):
        v.projector("LightsFront", (x, 0.745), "front", 0.036, 0.035)
    line(v, "LightsFront", [(0.67, 0.782), (0.94, 0.800), (1.22, 0.824)], "front", 0.013, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(0.93, 0.720), (1.10, 0.726)], "front", 0.016, AMBER, -0.014)
    if not v.far:
        pos, _ = b.at((0.0, 0.5), "front")
        z = pos[2] - 0.085
        frame_ = v.w("BumperF")
        for x in (-0.33, 0.33):
            box(frame_, (x, 0.60, z + 0.01), (0.05, 0.44, 0.045), TRIM, 0.015, 2, euler(x=-4))
            box(frame_, (x, 0.44, z + 0.07), (0.04, 0.06, 0.16), TRIM, 0.01)
        for y in (0.80, 0.585):
            tube(frame_, [(-0.44, y, z + 0.075), (-0.36, y, z), (0.36, y, z), (0.44, y, z + 0.075)], 0.022, TRIM, 9)
    # Tail
    tail = rounded([(0.72, 0.72, 0.03), (1.02, 0.74, 0.04), (1.12, 0.90, 0.04), (1.00, 0.955, 0.04), (0.755, 0.965, 0.03)], 0.05)
    pocket(v, "Body", tail, "rear", 0.05, Look("2a0506", 0, 0.3), RED_LENS)
    line(v, "LightsRear", [(0.755, 0.742), (1.00, 0.760), (1.08, 0.892), (0.99, 0.934), (0.778, 0.942)], "rear", 0.015, RED, -0.015)
    line(v, "LightsRear", [(0.785, 0.900), (0.99, 0.894)], "rear", 0.036, STOP, -0.020)
    line(v, "LightsRear", [(0.780, 0.845), (0.99, 0.840)], "rear", 0.036, AMBER, -0.020)
    line(v, "LightsRear", [(0.775, 0.790), (0.98, 0.792)], "rear", 0.030, BACKUP, -0.020)
    b.tint(rounded([(-0.25, 0.10), (0.72, 0.10, 0.03), (0.80, 0.40, 0.05), (-0.25, 0.41)], 0.07), "rear", TRIM)
    dress(v, "PMC 9 04", 0.555, 0.70, "Trunk", [("DoorL", 0.14, 0.835), ("Body", 0.96, 0.855)], -0.70, mirror_look=GLOSS)
    # Beacon bar
    roof = v.shell.sample(np.array([[v.u_of(2.35, 11), v.shell.scale[1]]]), False)[0]
    y = roof[1] + 0.075
    bar = v.w("Body")

    def tuck(q, p):
        p[..., 0] *= 1 - 0.03 * q[..., 1]
        p[..., 2] = p[..., 2] * (1 - 0.18 * q[..., 1]) + 0.05 * q[..., 0] ** 2
        return p
    for s in (-1, 1):
        box(bar, (s * 0.31, y, 0.0), (0.62, 0.075, 0.24), GLOSS, 0.025, 1 if v.far else 2)
        for k in range(3):
            x = s * (0.16 + k * 0.185)
            look = Look("2f6dff", 0, 0.2, BEACON_A if s > 0 else BEACON_B) if k > 0 else Look("f4f7ff", 0, 0.2, BEACON_B if s > 0 else BEACON_A)
            for f in (-1, 1):
                box(bar, (x, y + 0.002, f * 0.116), (0.165, 0.050, 0.022), look, 0.009, 1)
        box(bar, (s * 0.621, y + 0.002, 0), (0.016, 0.046, 0.15), Look("2f6dff", 0, 0.2, BEACON_A if s > 0 else BEACON_B), 0.007, 1)
        if not v.far:
            box(bar, (s * 0.52, roof[1] + 0.022, 0.0), (0.05, 0.07, 0.10), TRIM, 0.01)
    if not v.far:
        for reverse, door in ((True, "DoorR"), (False, "DoorL")):
            word = Part()
            b.text(word, "CONSTABULARY", (0.60, 0.795), 0.0, "side", navy, reverse=reverse) if False else None
            b.text(word, "PORT MAREN", (-0.24, 0.625), 0.070, "side", Look("f2f4f6", 0, 0.4), reverse=reverse, stretch=1.05)
            b.text(word, "CONSTABULARY", (-0.24, 0.505), 0.052, "side", Look("f2f4f6", 0, 0.4), reverse=reverse, stretch=1.05)
            v.w(door).merge(word, mirror=not reverse)
        b.text(v.w("Trunk"), "CONSTABULARY", (0.0, 0.945), 0.055, "rear", navy, stretch=1.05)
        tube(v.w("Body"), [(0.0, roof[1] - 0.02, 1.15), (0.0, roof[1] + 0.34, 1.30)], [0.007, 0.003], TRIM, 5)
        exhaust(v, 0.60, 0.29)


BULWARK = dict(
    id="patrol", name="Brannoch Bulwark", length=4.86, radius=0.350, rim=0.235, tyre=0.235, track=1.63, arch=0.405, wheel="steel", rim_look=Look("2c2e30", 0.7, 0.42),
    front=-1.46, rear=1.44, door_span=(-0.82, 0.30), hinge_hood=(0, 1.05, -1.12), hinge_trunk=(0, 1.53, 1.92), hinge_door=(0.92, 0.6, -0.84),
    sculpt=[flare(-1.46, 0.35, 0.405, 0.026), flare(1.44, 0.35, 0.405, 0.028), ridge(BULWARK_LINE, 0.018, 0.05, 0.15, -2.2, 2.4), bonnet_ridge([(-2.1, 0.52), (-1.25, 0.70)], 0.012, z0=-2.3, z1=-1.05)],
    crown_front=0.03,
    rings=[
        Ring(-2.28, 2.28, 0.83, [(-2.2, 0.24), (-1.5, 0.215), (1.5, 0.22), (2.3, 0.28)], 0.56, 2.6, 0.45, 2.9),
        Ring(-2.38, 2.38, 0.900, [(-2.3, 0.265), (-1.5, 0.245), (1.5, 0.25), (2.3, 0.31)], 0.58, 2.6, 0.45, 3.0, r=0.03),
        Ring(-2.425, 2.42, 0.925, [(-2.3, 0.40), (0, 0.38), (2.3, 0.45)], 0.60, 2.6, 0.46, 3.0),
        Ring(-2.43, 2.43, 0.937, [(-2.3, 0.58), (0, 0.57), (2.3, 0.62)], 0.62, 2.6, 0.48, 3.0),
        Ring(-2.41, 2.42, 0.935, [(-2.3, 0.755), (-1.2, 0.79), (0, 0.81), (2.3, 0.84)], 0.64, 2.6, 0.50, 3.0),
        Ring(-2.36, 2.39, 0.915, [(-2.3, 0.850), (-1.2, 0.945), (0, 0.965), (1.2, 0.990), (2.3, 1.000)], 0.66, 2.6, 0.50, 2.9, cf=0.015, r=0.045),
        Ring(-2.22, 2.355, 0.855, [(-2.1, 0.910), (-1.2, 0.995), (0, 1.005), (1.2, 1.030), (2.3, 1.055)], 0.66, 2.6, 0.48, 2.9, cf=0.012, r=0.045),
        *cabin(Ring(-1.20, 2.310, 0.808, [(-1.2, 1.050), (-0.5, 1.030), (0.5, 1.040), (1.3, 1.065), (2.3, 1.110)], 0.50, 2.4, 0.42, 2.9, cf=0.03, r=0.03),
               Ring(-0.42, 1.985, 0.665, [(-0.4, 1.450), (0.2, 1.495), (1.2, 1.490), (2.0, 1.450)], 0.32, 2.5, 0.36, 2.9, cf=0.03, cr=0.015, r=0.05), 0.070, 0.13, 0.11),
    ],
    interior=dict(firewall=-0.98, back=1.45, half=0.77, dash_y=1.025, dash_z=-0.74, rows=[-0.02, 0.90], hip=0.55, floor=0.31, seat="1f2226", accent="2d3238", shelf=(1.04, 1.40, 2.2)),
    draw=draw_bulwark)


DESIGNS = [TANSY, ALDER, NIGHTJAR, PETREL, FELLSIDE, PACKHORSE, PARLOUR, BULWARK]
