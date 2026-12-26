"""Vehicles in service: the ambulance. See vehicle_designs.py.

Like the lorry they draw the cab as a shell, with a body of flat walls behind it on a frame. The walls are cut out by `prism`,
so doors, windows and wheel arches are real openings and one can look inside.
"""
from vehicle_designs_2 import *  # noqa: F403

WHITE = Look("e9ebe6", 0.0, 0.34)
GREEN = Look("0f6a48", 0.0, 0.32)
LIME = Look("b4d235", 0.0, 0.35)
CREAM = Look("d9d6c9", 0.0, 0.6)
CREAM_DARK = Look("b5b3a6", 0.0, 0.65)
LINO = Look("5b6a63", 0.0, 0.8)
TREAD = Look("8b8f90", 0.8, 0.5)
STRIP_LIGHT = lamp(RUNNING, "f1f4ea")
FROST = Look("c9d6d3", 0.0, 0.25)
BLUE = "2f6dff"


def wall_outline(z0, z1, y0, y1, arches=(), step=9):
    """A side wall in (z, y) with half-round wheel arches cut into its lower edge: (z, radius, height of the hub) from front to rear."""
    points = [(z0, y0)]
    for z, r, hub in arches:
        low = math.asin(np.clip((y0 - hub) / r, -1, 1))
        for a in np.linspace(math.pi - low, low, step * 2 + 1):
            points.append((z + r * math.cos(a), hub + r * math.sin(a)))
    return np.array([*points, (z1, y0), (z1, y1), (z0, y1)])


def oblong(x0, x1, y0, y1, r=0.05):
    return rounded([(x0, y0, r), (x1, y0, r), (x1, y1, r), (x0, y1, r)], 0.3)


def beacon(part, at, size, channel, look=BLUE):
    box(part, at, size, Look(look, 0, 0.2, channel), min(size) * 0.3, 1)


def light_bar(v, y, z, half, tall=0.085, deep=0.26, blocks=3, base=GLOSS):
    """A bar of roof beacons across the vehicle, one half taking turns with the other."""
    bar = v.w("Body")
    step = (half - 0.10) / blocks
    for s in (-1, 1):
        box(bar, (s * half / 2, y, z), (half, tall, deep), base, 0.025, 1 if v.far else 2)
        for k in range(blocks):
            for f in (-1, 1):
                beacon(bar, (s * (0.10 + step * (k + 0.5)), y + 0.002, z + f * (deep / 2 - 0.004)), (step - 0.02, tall * 0.68, 0.022), BEACON_A if s > 0 else BEACON_B)
        beacon(bar, (s * (half + 0.001), y + 0.002, z), (0.016, tall * 0.62, deep * 0.6), BEACON_A if s > 0 else BEACON_B)


def shifted(rings, dz):
    """The same rings further along the vehicle."""
    out = []
    for r in rings:
        keys = [(k[0] + dz, *k[1:]) for k in r.keys] if not np.isscalar(r.keys) else r.keys
        out.append(Ring(r.zf + dz, r.zr + dz, r.w, keys, r.af, r.nf, r.ar, r.nr, r.cf, r.cr, r.r))
    return out


# ================================================================= Dunmarrow Almoner, ambulance

MOD_Z0, MOD_Z1, MOD_X = -0.66, 2.78, 1.03  # the ward behind the cab
MOD_Y0, MOD_Y1, MOD_FLOOR, MOD_TOP = 0.42, 2.60, 0.72, 2.44
GATE_X, GATE_Y0, GATE_Y1 = 0.90, 0.66, 2.40  # half the doorway at the back, and its height
BED_AT = (-0.34, MOD_FLOOR, 1.62)
RAMP_AT = (-0.34, MOD_FLOOR - 0.01, 2.72)
RAMP_LONG = 1.60


def flame(size):
    """The two hospitals' own mark: the blue light that sits on mastheads in a storm, as a flame with a smaller one inside."""
    t = np.linspace(0, 1, 9)
    right = np.stack([0.42 * np.sin(math.pi * t ** 0.75) * (1 - 0.35 * t), -0.5 + 1.0 * t], 1)
    return np.concatenate([right, (right * [-1, 1])[::-1][1:-1]]) * size


def hospital_mark(v, part, facing, at, size):
    if v.far:
        return
    out = {"left": (-1, 0, 0), "right": (1, 0, 0), "rear": (0, 0, 1)}[facing]
    for k, (shape, look) in enumerate(((ellipse(0, 0, size * 0.62, size * 0.62, 26), GREEN), (flame(size), LIME), (flame(size * 0.46) + [0, -size * 0.20], GREEN))):
        decal(part, shape, facing, np.asarray(at) + np.array(out) * 0.002 * (k + 1), look)


def draw_almoner(v):
    b = v.b
    dz = -0.29
    b.window(v.screen(1.66, 7.08, 7.95, 0.07), "uv", frit=0.04)
    split, front = -0.86, -1.46 + dz
    b.panel("DoorL", rounded([(front, 0.33, 0.07), (split, 0.31, 0.05), (split, v.y(split, 0.90), 0.10), (*v.zy(1.91, 7.88), 0.12), (*v.zy(1.91, 6.98), 0.06), (front - 0.02, 0.80, 0.12)], 0.09))
    b.window(v.glass([(1.97, 7.06, 0.03), (("z", split - 0.06), 7.06, 0.05), (("z", split - 0.07), 7.80, 0.06), (1.97, 7.80, 0.10)]), "uv", node="DoorL")
    # The green belt begins in a slant on the door and runs on along the ward.
    b.tint(rounded([(front + 0.10, 0.62), (0.2, 0.62), (0.2, 0.96), (front + 0.38, 0.96)], 0.12), "side", GREEN)
    b.tint(rounded([(front - 0.06, 0.62), (front + 0.03, 0.62), (front + 0.31, 0.96), (front + 0.22, 0.96)], 0.12), "side", LIME)
    b.panel("Hood", v.wrap([(-0.3, 5.25), (0.72, 5.25, 0.07), (0.84, 5.9, 0.08), (0.84, 6.92, 0.05), (-0.3, 6.92)]), "uv", under=True)
    # The Packhorse's face with bright bars across the bib.
    bib = rounded([(-0.25, 0.60), (0.40, 0.60, 0.05), (0.56, 0.86, 0.05), (-0.25, 0.86)], 0.08)
    b.recess(bib, "front", 0.05, BLACK, TRIM)
    v.bars("Body", bib, "front", [0.645, 0.695, 0.795, 0.835], 0.02, 0.020, SATIN)
    v.badge("Body", (0, 0.745), "front", "bars", 0.06, SATIN, reverse=True)
    head = rounded([(0.66, 0.78, 0.04), (0.92, 0.74, 0.05), (1.10, 0.86, 0.04), (1.18, 1.06, 0.03), (0.98, 0.99, 0.06), (0.68, 0.90, 0.03)], 0.06)
    pocket(v, "Body", head, "front", 0.08, GLOSS)
    v.projector("LightsFront", (0.80, 0.845), "front", 0.050, 0.035)
    v.projector("LightsFront", (0.93, 0.880), "front", 0.045, 0.035)
    line(v, "LightsFront", [(0.70, 0.790), (0.91, 0.758), (1.06, 0.862)], "front", 0.016, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(1.02, 0.930), (1.12, 1.010)], "front", 0.026, AMBER, -0.014)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.54, 0.05), (-0.3, 0.56)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.42, 0.05), (-0.3, 0.44)], 0.09), "front", TRIM)
    low = rounded([(-0.25, 0.27), (0.62, 0.27, 0.03), (0.62, 0.37, 0.03), (-0.25, 0.37)], 0.09)
    b.recess(low, "front", 0.05, BLACK, TRIM)
    v.plate("BumperF", 0.495, "ALM 260", "front", 0.44, 0.10)
    if not v.far:
        for x in (0.58, ):  # beacons in the grille
            p, n = b.at((x + 0.02, 0.665), "front")
            beacon(v.h("Body"), p + n * 0.015, (0.13, 0.045, 0.03), BEACON_A)
        b.text(v.w("Hood"), "AMBULANCE", (0.0, 1.035), 0.085, "front", GREEN, reverse=True, stretch=1.15)
    v.handles([("DoorL", -1.06, 0.985)])
    v.mirror(-1.32 + dz, size=(0.18, 0.28, 0.12), look=TRIM)
    v.wipers()
    _ward(v)
    _ward_inside(v)


def _ward(v):
    """Walls, roof and back of the ward, and what is on them."""
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    arch = [(s["rear"], 0.455, s["radius"])]
    side = wall_outline(MOD_Z0, MOD_Z1, MOD_Y0, MOD_Y1, arch, 4 if v.far else 9)
    pane = oblong(0.02, 1.02, 1.56, 2.10, 0.07)
    prism(half, side, "x", MOD_X - 0.05, MOD_X, WHITE, [] if v.far else [pane])
    if v.far:
        prism(half, pane, "x", MOD_X, MOD_X + 0.004, FROST)
    else:
        prism(v.h("Glass"), pane, "x", MOD_X - 0.030, MOD_X - 0.024, Look("9fb4ae", 0, 0.35, slot=GLASS))
        prism(half, grow(pane, 0.028), "x", MOD_X, MOD_X + 0.007, TRIM, [pane])
    belt = np.array([(MOD_Z0 + 0.02, 0.66), (s["rear"] - 0.52, 0.66), (s["rear"] - 0.40, 0.84), (s["rear"] + 0.40, 0.84), (s["rear"] + 0.52, 0.66), (MOD_Z1 - 0.05, 0.66), (MOD_Z1 - 0.05, 1.12), (MOD_Z0 + 0.02, 1.12)])
    prism(half, belt, "x", MOD_X, MOD_X + 0.004, GREEN)
    prism(half, np.array([(MOD_Z0 + 0.02, 1.15), (MOD_Z1 - 0.05, 1.15), (MOD_Z1 - 0.05, 1.20), (MOD_Z0 + 0.02, 1.20)]), "x", MOD_X, MOD_X + 0.004, LIME)
    # Front wall, roof with its slope down over the cab.
    prism(whole, np.array([(-MOD_X + 0.05, MOD_Y0 + 0.1), (MOD_X - 0.05, MOD_Y0 + 0.1), (MOD_X - 0.05, MOD_Y1), (-MOD_X + 0.05, MOD_Y1)]), "z", MOD_Z0, MOD_Z0 + 0.05, WHITE)
    box(whole, (0, MOD_Y1 - 0.03, (MOD_Z0 + MOD_Z1) / 2), (MOD_X * 2 - 0.05, 0.05, MOD_Z1 - MOD_Z0 - 0.02), WHITE, 0.012)
    brow = np.array([(-1.36, 1.99), (MOD_Z0 + 0.02, 1.90), (MOD_Z0 + 0.02, 2.585), (-0.92, 2.545), (-1.36, 2.17)])
    prism(whole, brow, "x", -0.66, 0.66, WHITE)
    prism(half, np.array([(-1.30, 1.95), (MOD_Z0 + 0.02, 1.85), (MOD_Z0 + 0.02, 2.50), (-0.88, 2.44), (-1.30, 2.09)]), "x", 0.66, 0.74, WHITE)
    for z in (MOD_Z0 + 0.025, MOD_Z1 - 0.025):  # rounded corner posts, and rails along the roof
        box(half, (MOD_X - 0.03, (MOD_Y0 + MOD_Y1) / 2 + 0.02, z), (0.075, MOD_Y1 - MOD_Y0 - 0.02, 0.075), WHITE, 0.03, 1 if v.far else 3)
    box(half, (MOD_X - 0.03, MOD_Y1 - 0.03, (MOD_Z0 + MOD_Z1) / 2), (0.075, 0.075, MOD_Z1 - MOD_Z0), WHITE, 0.03, 1 if v.far else 3)
    light_bar(v, 2.60, -0.86, 0.70, 0.10, 0.22)
    v.mudguard("Body", s["rear"], s["radius"], 0.68, MOD_X - 0.04, 0.44, 0, 180, UNDER)
    if not v.far:
        t = np.linspace(-0.12, math.pi + 0.12, 22)
        lip = np.stack([np.full(22, MOD_X + 0.004), s["radius"] + 0.462 * np.sin(t), s["rear"] + 0.462 * np.cos(t)], 1)
        tube(half, lip, 0.018, TRIM, 6)
        for z0, z1 in ((MOD_Z0 + 0.05, s["rear"] - 0.50), (s["rear"] + 0.50, MOD_Z1 - 0.03)):
            box(half, (MOD_X + 0.004, MOD_Y0 + 0.05, (z0 + z1) / 2), (0.03, 0.09, z1 - z0), TRIM, 0.012, 1)
        for z in (-0.42, 1.10):  # seams of the locker and the side door
            box(half, (MOD_X + 0.001, 1.42, z), (0.006, 1.80, 0.010), BLACK, 0.002)
        box(half, (MOD_X + 0.001, 2.32, 0.34), (0.006, 0.010, 1.52), BLACK, 0.002)
        box(half, (MOD_X + 0.012, 1.34, 1.00), (0.03, 0.04, 0.16), TRIM, 0.012, 2)
        for z in (-0.30, 1.0, 2.62):
            box(v.h("LightsFront"), (MOD_X + 0.008, 0.585, z), (0.014, 0.03, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)
        for z in (-0.30, 2.55):
            beacon(half, (MOD_X + 0.010, 2.36, z), (0.03, 0.075, 0.20), BEACON_A)
        box(whole, (0.35, MOD_Y1 + 0.05, 1.3), (0.62, 0.10, 0.62), WHITE, 0.03, 2)  # air
        for facing in ("left", "right"):
            x = MOD_X * (-1 if facing == "left" else 1)
            out = math.copysign(0.006, x)
            v.letters("Body", "AMBULANCE", (x + out, 0.985, 0.36), 0.185, facing, WHITE, 1.0)
            hospital_mark(v, whole, facing, (x, 1.80, 1.92), 0.46)
        for town, words in (("", ("ST. ELMO", "HOSPITAL")), ("_Skelmar", ("SOUTHSIDE", "INFIRMARY"))):  # see VehicleModel.build
            for reverse, door in ((True, "DoorR"), (False, "DoorL")):
                word = Part()
                for k, row in enumerate(words):
                    v.b.text(word, row, (-1.18, 0.835 - k * 0.115), 0.075, "side", WHITE, reverse=reverse)
                v.signs[door + town] = Part().merge(word, mirror=not reverse)
    # The back: a frame, two doors that open, a tail board and a step.
    z = MOD_Z1
    frame_ = np.array([(-MOD_X + 0.04, MOD_Y0 + 0.02), (MOD_X - 0.04, MOD_Y0 + 0.02), (MOD_X - 0.04, MOD_Y1 - 0.01), (-MOD_X + 0.04, MOD_Y1 - 0.01)])
    hole = np.array([(-GATE_X, GATE_Y0), (GATE_X, GATE_Y0), (GATE_X, GATE_Y1), (-GATE_X, GATE_Y1)])
    prism(whole, frame_, "z", z - 0.05, z, WHITE, [hole])
    leaf = oblong(0.006, GATE_X - 0.004, GATE_Y0 + 0.006, GATE_Y1 - 0.006, 0.02)
    glass = oblong(0.12, 0.74, 1.58, 2.16, 0.06)
    gate = v.h("GateL")
    prism(gate, leaf, "z", z - 0.035, z + 0.012, WHITE, [] if v.far else [glass], None)
    prism(gate, np.array([(0.012, 0.70), (GATE_X - 0.01, 0.70), (GATE_X - 0.01, 1.12), (0.012, 1.12)]), "z", z + 0.012, z + 0.016, GREEN)
    prism(gate, np.array([(0.012, 1.15), (GATE_X - 0.01, 1.15), (GATE_X - 0.01, 1.20), (0.012, 1.20)]), "z", z + 0.012, z + 0.016, LIME)
    if v.far:
        prism(gate, glass, "z", z + 0.012, z + 0.016, Look("0a0f10", 0.2, 0.08))
    else:
        prism(gate, glass, "z", z - 0.015, z - 0.009, Look("0d1512", 0, 0.04, slot=GLASS))
        prism(gate, grow(glass, 0.024), "z", z + 0.012, z + 0.019, TRIM, [glass])
        for y in (0.84, 1.40, 2.26):
            box(gate, (GATE_X - 0.01, y, z + 0.022), (0.12, 0.05, 0.024), SATIN, 0.009, 1)
        box(gate, (0.055, 1.34, z + 0.03), (0.035, 0.24, 0.03), TRIM, 0.012, 2)
    lamp_block(v, 0.965, 1.02, z + 0.02, [(0.11, STOP), (0.11, AMBER), (0.10, RED), (0.08, BACKUP)], 0.065)
    if not v.far:
        for x in (0.62, ):
            beacon(half, (x, 2.50, z + 0.012), (0.30, 0.065, 0.03), BEACON_A)
        box(v.w("LightsRear"), (0, 2.50, z + 0.010), (0.30, 0.04, 0.02), STOP, 0.008, 1)
    board = v.w("Trunk")
    box(board, (0, 0.545, z + 0.02), (GATE_X * 2, 0.20, 0.03), GREEN, 0.010, 1)
    v.plate("Trunk", 0.545, "ALM 260", "rear", 0.44, 0.10, z=z + 0.035)
    step = v.w("BumperR")
    box(step, (0, 0.40, z + 0.02), (1.96, 0.075, 0.22), TRIM, 0.02, 1 if v.far else 2)
    if not v.far:
        box(step, (0, 0.44, z + 0.03), (1.70, 0.012, 0.17), TREAD, 0.004)
        for x in np.arange(-0.80, 0.81, 0.10):
            box(step, (x, 0.448, z + 0.03), (0.05, 0.008, 0.012), STEEL, 0.003, 1, euler(y=35))
        for x in (0.90,):
            box(v.h("BumperR"), (x, 0.40, z + 0.128), (0.12, 0.045, 0.012), Look("c81d18", 0, 0.2), 0.005, 1)
            tube(half, [(x + 0.03, 0.44, z - 0.02), (x + 0.03, 0.36, z - 0.1)], 0.02, UNDER, 6)


def _ward_inside(v):
    if v.far:
        return
    part = v.w("Interior")
    x, z0, z1, f, top = MOD_X - 0.06, MOD_Z0 + 0.055, MOD_Z1 - 0.055, MOD_FLOOR, MOD_TOP
    box(part, (0, f - 0.03, (z0 + z1) / 2), (x * 2, 0.06, z1 - z0), LINO, 0.004)
    box(part, (0, top + 0.015, (z0 + z1) / 2), (x * 2, 0.03, z1 - z0), CREAM, 0.004)
    prism(part, np.array([(-x, f), (x, f), (x, top), (-x, top)]), "z", z0 + 0.02, z0, CREAM)
    pane = oblong(0.0, 1.04, 1.54, 2.12, 0.07)
    for s in (-1, 1):
        prism(part, np.array([(z0, f), (z1, f), (z1, top), (z0, top)]), "x", s * x, s * (x - 0.02), CREAM, [pane])
        box(part, (s * (x - 0.03), f + 0.10, (z0 + z1) / 2), (0.02, 0.20, z1 - z0), CREAM_DARK, 0.004)
        box(part, (s * 0.30, top - 0.012, (z0 + z1) / 2), (0.11, 0.025, 2.4), STRIP_LIGHT, 0.008, 1)
    box(part, (-x + 0.16, f + 0.06, v.s["rear"]), (0.32, 0.14, 0.94), CREAM_DARK, 0.02, 1)  # over the wheel
    # Right: a bench with belts, bottles of gas, the seat for whoever sits by the head of the bed.
    box(part, (x - 0.23, f + 0.21, 1.42), (0.44, 0.42, 1.90), CREAM_DARK, 0.02, 1)
    box(part, (x - 0.24, f + 0.46, 1.42), (0.45, 0.09, 1.88), GREEN, 0.035, 2)
    box(part, (x - 0.045, f + 0.78, 1.42), (0.07, 0.42, 1.88), GREEN, 0.03, 2)
    for z in (0.85, 1.45, 2.05):
        box(part, (x - 0.24, f + 0.508, z), (0.42, 0.012, 0.045), Look("23262a", 0, 0.8), 0.004)
    for k in (0, 1):
        revolve(part, [(0.001, 0.0), (0.075, 0.0), (0.08, 0.02), (0.08, 0.62), (0.05, 0.70), (0.022, 0.72), (0.022, 0.78), (0.001, 0.78)], Look("e8e9e4" if k else "1d5fa8", 0.1, 0.4), "y", (x - 0.13 - k * 0.19, f, -0.42), 14)
    # Left: lockers above the bed, a work top behind the cab, bags, a screen, a rail for drips.
    box(part, (-x + 0.17, top - 0.24, 1.20), (0.30, 0.42, 2.3), CREAM, 0.02, 1)
    for k in range(4):
        z = 0.34 + k * 0.575
        box(part, (-x + 0.325, top - 0.24, z), (0.012, 0.36, 0.53), Look("8fa7a1", 0, 0.15), 0.006, 1)
        box(part, (-x + 0.335, top - 0.38, z), (0.015, 0.02, 0.14), SATIN, 0.005)
    box(part, (-x + 0.30, f + 0.45, -0.32), (0.58, 0.90, 0.46), CREAM, 0.02, 1)
    box(part, (-x + 0.30, f + 0.92, -0.32), (0.62, 0.035, 0.50), Look("6d7d78", 0, 0.4), 0.01)
    for k in range(3):
        box(part, (-x + 0.30, f + 0.18 + k * 0.28, -0.083), (0.50, 0.24, 0.012), CREAM_DARK, 0.008, 1)
    box(part, (-x + 0.24, f + 1.14, -0.40), (0.34, 0.26, 0.16), Look("22303a", 0, 0.4), 0.03, 2)
    box(part, (-x + 0.24, f + 1.15, -0.315), (0.27, 0.17, 0.01), lamp(RUNNING, "4fd08a"), 0.004, 1)
    box(part, (0.18, f + 0.16, -0.40), (0.42, 0.30, 0.26), Look("c5571d", 0, 0.75), 0.05, 2)
    tube(part, [(0.02, top - 0.05, 0.1), (0.02, top - 0.05, 2.5)], 0.012, SATIN, 6)
    for z in (1.0, ):
        tube(part, [(0.02, top - 0.05, z), (0.02, top - 0.17, z)], 0.006, SATIN, 5)
        box(part, (0.02, top - 0.27, z), (0.10, 0.19, 0.03), Look("cfe0de", 0, 0.15), 0.014, 2)
    # The ramp stands folded up between the bed and the doors.
    ramp = v.w("Ramp")
    rx, ry, rz = RAMP_AT
    box(ramp, (rx, ry + RAMP_LONG / 2, rz), (0.78, RAMP_LONG, 0.022), TREAD, 0.006, 1)
    for s in (-1, 1):
        box(ramp, (rx + s * 0.385, ry + RAMP_LONG / 2, rz - 0.018), (0.022, RAMP_LONG, 0.055), SATIN, 0.006, 1)
    for k in range(13):
        box(ramp, (rx, ry + 0.09 + k * 0.12, rz - 0.014), (0.70, 0.014, 0.010), STEEL, 0.003)
    _bed(v.w("Bed"))


def _bed(part):
    """A bed on wheels, 0.7 m high, head to the front. The game lays somebody on it at `lying` in VehicleModel's Bed node."""
    at = np.array(BED_AT)
    steel, rubber = Look("a9aeb0", 0.85, 0.35), Look("1b1c1e", 0, 0.8)
    long, wide, high = 0.95, 0.27, 0.56  # half length, half width, height of the frame

    def p(x, y, z):
        return at + [x, y, z]
    for s in (-1, 1):
        tube(part, [p(s * wide, high, -long), p(s * wide, high, long)], 0.017, steel, 7)
        tube(part, [p(s * wide, 0.11, -0.62), p(s * wide, 0.11, 0.62)], 0.014, steel, 6)
        for d in (-1, 1):  # legs that cross
            tube(part, [p(s * (wide - 0.012), 0.11, d * 0.62), p(s * (wide - 0.012), high, -d * 0.55)], 0.012, steel, 6)
            revolve(part, [(0.001, -0.018), (0.062, -0.018), (0.072, -0.008), (0.072, 0.008), (0.062, 0.018), (0.001, 0.018)], rubber, "x", p(s * wide, 0.072, d * 0.62), 14)
            box(part, p(s * wide, 0.12, d * 0.62), (0.05, 0.03, 0.05), steel, 0.008)
        # Side rails
        tube(part, [p(s * (wide + 0.02), high, -0.42), p(s * (wide + 0.02), high + 0.20, -0.38), p(s * (wide + 0.02), high + 0.20, 0.30), p(s * (wide + 0.02), high, 0.34)], 0.010, steel, 6)
        tube(part, [p(s * (wide + 0.02), high + 0.10, -0.40), p(s * (wide + 0.02), high + 0.10, 0.32)], 0.007, steel, 5)
    for z in (-0.62, 0.62):
        tube(part, [p(-wide, 0.11, z), p(wide, 0.11, z)], 0.012, steel, 6)
    for z in (-long, -0.3, 0.3, long):
        tube(part, [p(-wide, high, z), p(wide, high, z)], 0.014, steel, 6)
    for d in (-1, 1):  # bars to push it by, at the height of the hands
        tube(part, [p(-0.21, high, d * long), p(-0.21, 0.92, d * (long + 0.05)), p(-0.17, 0.97, d * (long + 0.055)), p(0.17, 0.97, d * (long + 0.055)), p(0.21, 0.92, d * (long + 0.05)), p(0.21, high, d * long)], 0.013, rubber, 7)
    box(part, p(0, high + 0.055, 0), (0.54, 0.085, 1.86), Look("1c4a3a", 0, 0.7), 0.035, 3)
    box(part, p(0, high + 0.10, 0.10), (0.50, 0.012, 1.55), Look("dfe5e2", 0, 0.9), 0.005, 1)
    box(part, p(0, high + 0.125, -0.74), (0.42, 0.08, 0.28), Look("eef0ec", 0, 0.9), 0.036, 3)
    for z in (-0.18, 0.36):
        box(part, p(0, high + 0.060, z), (0.555, 0.092, 0.05), Look("c5571d", 0, 0.8), 0.02, 1)


_VAN = shifted(PACKHORSE["rings"][:7], -0.29)
for _ring in _VAN:  # the van's nose on a cab that ends behind the driver
    _ring.zr = -0.62
_WAIST, _RAIL = shifted(PACKHORSE["rings"][7:9], -0.29)
_WAIST.zr, _RAIL.zr = -0.62, -0.62
ALMONER = dict(
    id="ambulance", name="Dunmarrow Almoner", length=5.80, radius=0.345, rim=0.205, tyre=0.225, track=1.72, arch=0.405, arch_trim=0.05, wheel="steel", rim_look=Look("c3c6c7", 0.8, 0.4),
    front=-1.95, rear=1.62, frame=(-2.55, 2.70, 0.60), door_span=(-1.75, -0.87), hinge_hood=(0, 1.18, -2.24), hinge_trunk=(0, 0.64, MOD_Z1), hinge_door=(0.98, 0.8, -1.77),
    origins={"GateL": (-GATE_X, 0.7, MOD_Z1 + 0.01), "GateR": (GATE_X, 0.7, MOD_Z1 + 0.01), "Bed": BED_AT, "Ramp": RAMP_AT},
    sculpt=[flare(-1.95, 0.345, 0.405, 0.016)],
    crown_front=0.06, crown_rear=0.0, bulge=0.030, hull_floor=0.3, mesh=0.17, liner="77736c",
    hulls={"HullWard": ((0, 1.52, 1.10), (2.06, 2.20, 3.52))},
    rings=[*_VAN, *cabin(_WAIST, _RAIL, 0.110, 0.18, 0.05)],
    interior=dict(firewall=-2.04, back=-0.70, half=0.86, dash_y=1.13, wheel_z=-1.294, dash_z=-1.71, rows=[-1.09], hip=0.74, floor=0.42, seat_w=0.50, lean=10, seat="2f3338", accent="2c5f4a", column=-36, bulkhead=(-0.70, 0.4, 2.0)),
    seat_x=0.46, draw=draw_almoner)


SERVICE_DESIGNS = [ALMONER]
