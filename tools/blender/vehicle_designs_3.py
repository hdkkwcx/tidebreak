"""Vehicles in service: the ambulance, the fire engine and the school bus, and at the end the family estate. See vehicle_designs.py.

Like the lorry the first three draw the cab as a shell, with a body of flat walls behind it on a frame. The walls are cut out by `prism`,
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


# ================================================================= Dunmarrow Bellman, fire engine

PUMP_Z0, PUMP_Z1, PUMP_X, PUMP_Y0, PUMP_Y1 = -0.96, 3.84, 1.16, 0.60, 2.56  # the body with the lockers
LOCKERS = [(-0.84, 0.10, 0.74), (0.24, 1.18, 0.74), (1.32, 2.40, 1.16), (2.54, 3.66, 0.74)]  # z from and to, sill
LOCKER_TOP = 2.16
PALE = Look("ece7d8", 0.0, 0.34)
GOLD = Look("c9a23e", 0.6, 0.35)
SHUTTER = Look("a7abac", 0.75, 0.45)
CHECKER = Look("9ea2a3", 0.85, 0.42)
BRASS = Look("b98f3c", 0.9, 0.3)
CANVAS = Look("cfc19c", 0.0, 0.95)


def draw_bellman(v):
    b = v.b
    b.window(v.screen(1.70, 7.08, 7.95, 0.07), "uv", frit=0.045)
    split, front = -2.27, -3.47
    b.panel("DoorL", rounded([(front, 0.74, 0.05), (-3.34, 0.74, 0.05), (-3.17, 1.08, 0.12), (split, 1.10, 0.06), (split, v.y(split, 1.02), 0.06),
                              (*v.zy(2.02, 8.04), 0.10), (*v.zy(1.97, 6.98), 0.05), (front - 0.01, 1.26, 0.10)], 0.09))
    b.window(v.glass([(2.09, 7.07, 0.03), (("z", split - 0.10), 7.07, 0.05), (("z", split - 0.10), 7.90, 0.07), (2.09, 7.90, 0.10)]), "uv", node="DoorL")
    # The crew ride behind, with a door of their own.
    b.panel("Body", rounded([(-2.17, 1.10, 0.05), (-2.10, 0.74, 0.08), (-1.16, 0.62, 0.05), (-1.16, v.y(-1.16, 1.02), 0.06), (-2.17, v.y(-2.17, 1.02), 0.06)], 0.09))
    b.window(v.glass([(("z", -2.09), 7.07, 0.05), (("z", -1.26), 7.07, 0.05), (("z", -1.26), 7.90, 0.07), (("z", -2.09), 7.90, 0.07)]), "uv")
    b.panel("Hood", rounded([(-0.3, 0.97), (0.96, 0.97, 0.06), (0.92, 1.66, 0.08), (-0.3, 1.66)], 0.10), "front", under=True)
    # Face: pale from the bumper to the waist, with a grille like the slots of a bell cote.
    for view, reach in (("front", 1.7),):
        b.tint(rounded([(-0.3, 1.30), (reach, 1.30), (reach, 1.69), (-0.3, 1.69)], 0.10), view, PALE)
    b.tint(rounded([(-4.2, 1.30), (0.2, 1.30), (0.2, 1.46), (-4.2, 1.46)], 0.12), "side", PALE)
    for k, x in enumerate((0.07, 0.21, 0.35, 0.49)):
        slot = rounded([(x - 0.045, 1.02, 0.02), (x + 0.045, 1.02, 0.02), (x + 0.045, 1.25 - k * 0.012, 0.045), (x - 0.045, 1.25 - k * 0.012, 0.045)], 0.05)
        b.recess(slot, "front", 0.045, BLACK, SATIN)
    b.text(v.w("Hood"), "FIRE", (0.0, 1.50), 0.23, "front", Look("9c1512", 0, 0.4), reverse=True, stretch=1.35)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.78, 0.04), (1.05, 0.93, 0.05), (-0.3, 0.93)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.60, 0.04), (-0.3, 0.60)], 0.09), "front", PALE)
    head = rounded([(0.66, 0.67, 0.03), (1.20, 0.69, 0.04), (1.27, 0.86, 0.03), (0.66, 0.875, 0.03)], 0.06)
    pocket(v, "BumperF", head, "front", 0.07, GLOSS)
    v.projector("LightsFront", (0.765, 0.775), "front", 0.068, 0.030)
    v.projector("LightsFront", (0.945, 0.778), "front", 0.058, 0.030)
    line(v, "LightsFront", [(0.68, 0.692), (1.02, 0.700)], "front", 0.016, WHITE_LAMP, -0.012)
    line(v, "LightsFront", [(1.10, 0.735), (1.11, 0.835)], "front", 0.045, AMBER, -0.014)
    v.plate("BumperF", 0.745, "BRG 119", "front")
    v.handles([("DoorL", -2.40, 1.20), ("Body", -1.28, 1.20)])
    v.mirror(-3.28, v.y(-3.28, 0.42), (0.18, 0.44, 0.12), TRIM, 0.14)
    v.wipers()
    light_bar(v, 2.785, -2.90, 0.94, 0.12, 0.30, 4)
    if not v.far:
        for x in (0.42, ):  # beacons low in the face, for mirrors ahead
            p, n = b.at((x, 0.83), "front")
            beacon(v.h("BumperF"), p + n * 0.018, (0.18, 0.05, 0.03), BEACON_A)
        box(v.h("Body"), (0.70, 2.70, -2.90), (0.08, 0.10, 0.20), TRIM, 0.015, 1)
        bell = v.w("Body")  # the maker's namesake, on the nose of every one
        revolve(bell, [(0.001, 0.10), (0.03, 0.098), (0.048, 0.07), (0.055, 0.03), (0.075, 0.0), (0.066, -0.002)], BRASS, "y", (0, 1.735, -4.005), 18)
        box(bell, (0, 1.84, -3.985), (0.03, 0.03, 0.09), SATIN, 0.008)
        for town in ("PORT MAREN", "SKELMAR"):  # see VehicleModel.build
            for reverse, door in ((True, "DoorR"), (False, "DoorL")):
                word = Part()
                b.text(word, town, (-2.95, 1.215), 0.066, "side", PALE, reverse=reverse)
                b.text(word, "FIRE BRIGADE", (-2.86, 1.385), 0.080, "side", Look("9c1512", 0, 0.4), reverse=reverse)
                v.signs[door if town == "PORT MAREN" else door + "_Skelmar"] = Part().merge(word, mirror=not reverse)
    _pump_body(v)
    _pump_roof(v)
    _pump_chassis(v)


def _pump_body(v):
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    mid, long = (PUMP_Z0 + PUMP_Z1) / 2, PUMP_Z1 - PUMP_Z0
    side = wall_outline(PUMP_Z0, PUMP_Z1, PUMP_Y0, PUMP_Y1, [(s["rear"], 0.56, s["radius"])], 4 if v.far else 9)
    holes = [np.array([(a, y), (c, y), (c, LOCKER_TOP), (a, LOCKER_TOP)]) for a, c, y in LOCKERS]
    prism(half, side, "x", PUMP_X - 0.06, PUMP_X, PAINT_LOOK, [] if v.far else holes)
    if v.far:
        for hole in holes:
            prism(half, hole, "x", PUMP_X, PUMP_X + 0.004, SHUTTER)
    else:
        for (a, c, y), hole in zip(LOCKERS, holes):
            count = int(round((LOCKER_TOP - y) / 0.085))
            step = (LOCKER_TOP - y) / count
            for k in range(count):
                box(half, (PUMP_X - 0.035, y + step * (k + 0.5), (a + c) / 2), (0.018, step - 0.004, c - a), SHUTTER, 0.008, 1)
            box(half, (PUMP_X - 0.018, y + 0.05, (a + c) / 2), (0.030, 0.055, c - a - 0.02), SATIN, 0.010, 1)  # the bar it is lifted by
            prism(half, grow(hole, 0.022), "x", PUMP_X, PUMP_X + 0.006, SATIN, [hole])
        prism(half, np.array([(PUMP_Z0 + 0.03, PUMP_Y0 + 0.05), (PUMP_Z1 - 0.03, PUMP_Y0 + 0.05), (PUMP_Z1 - 0.03, LOCKER_TOP + 0.04), (PUMP_Z0 + 0.03, LOCKER_TOP + 0.04)]), "x", PUMP_X - 0.055, PUMP_X - 0.05, BLACK,
              [np.array([(s["rear"] - 0.62, PUMP_Y0), (s["rear"] + 0.62, PUMP_Y0), (s["rear"] + 0.62, 1.10), (s["rear"] - 0.62, 1.10)])])
    # A pale board along the top with the name, a fine gold line under it.
    prism(half, np.array([(PUMP_Z0 + 0.02, 2.23), (PUMP_Z1 - 0.02, 2.23), (PUMP_Z1 - 0.02, 2.49), (PUMP_Z0 + 0.02, 2.49)]), "x", PUMP_X, PUMP_X + 0.008, PALE)
    prism(half, np.array([(PUMP_Z0 + 0.02, 2.200), (PUMP_Z1 - 0.02, 2.200), (PUMP_Z1 - 0.02, 2.214), (PUMP_Z0 + 0.02, 2.214)]), "x", PUMP_X, PUMP_X + 0.007, GOLD)
    if not v.far:
        for facing in ("left", "right"):
            x = PUMP_X * (-1 if facing == "left" else 1)
            v.letters("Body", "FIRE AND RESCUE", (x + math.copysign(0.011, x), 2.36, mid), 0.175, facing, Look("9c1512", 0, 0.4), 1.25)
        for z in (-0.80, 1.25, 3.70):
            box(v.h("LightsFront"), (PUMP_X + 0.008, 0.66, z), (0.014, 0.035, 0.10), lamp(RUNNING, "ffab3d"), 0.006, 1)
        for z in (-0.60, 3.52):
            beacon(half, (PUMP_X + 0.016, 2.525, z), (0.03, 0.065, 0.24), BEACON_A)
    prism(whole, np.array([(-PUMP_X + 0.04, PUMP_Y0), (PUMP_X - 0.04, PUMP_Y0), (PUMP_X - 0.04, PUMP_Y1), (-PUMP_X + 0.04, PUMP_Y1)]), "z", PUMP_Z0 + 0.05, PUMP_Z0, PAINT_LOOK)
    box(whole, (0, PUMP_Y1 - 0.02, mid), (PUMP_X * 2 - 0.04, 0.06, long - 0.02), CHECKER, 0.012)
    box(half, (PUMP_X - 0.03, PUMP_Y1 - 0.02, mid), (0.08, 0.09, long), SATIN, 0.028, 1 if v.far else 3)
    for z in (PUMP_Z0 + 0.03, PUMP_Z1 - 0.03):
        box(half, (PUMP_X - 0.03, (PUMP_Y0 + PUMP_Y1) / 2, z), (0.08, PUMP_Y1 - PUMP_Y0, 0.08), PAINT_LOOK, 0.028, 1 if v.far else 3)
    box(whole, (0, PUMP_Y0 + 0.03, mid), (PUMP_X * 2 - 0.1, 0.05, long - 0.05), UNDER, 0.01)
    # The back: pump panel under a shutter that stands half open, lamps, and a striped board that is seen from afar.
    z = PUMP_Z1
    back = np.array([(-PUMP_X + 0.04, PUMP_Y0), (PUMP_X - 0.04, PUMP_Y0), (PUMP_X - 0.04, PUMP_Y1), (-PUMP_X + 0.04, PUMP_Y1)])
    hole = np.array([(-0.66, 0.92), (0.66, 0.92), (0.66, 2.16), (-0.66, 2.16)])
    prism(whole, back, "z", z - 0.05, z, PAINT_LOOK, [] if v.far else [hole])
    shutter = v.w("Trunk")
    low = 0.92 if v.far else 1.72
    rows = 2 if v.far else 5
    for k in range(rows):
        step = (2.16 - low) / rows
        box(shutter, (0, low + step * (k + 0.5), z - (0.0 if v.far else 0.028)), (1.31, step - 0.004, 0.02), SHUTTER, 0.008, 1)
    box(shutter, (0, low + 0.03, z - 0.010), (1.28, 0.06, 0.035), SATIN, 0.010, 1)
    if not v.far:
        prism(whole, grow(hole, 0.022), "z", z, z + 0.006, SATIN, [hole])
        _pump_panel(whole, z - 0.13)
        band = np.array([(-0.62, 2.24), (0.62, 2.24), (0.62, 2.47), (-0.62, 2.47)])
        prism(whole, band, "z", z, z + 0.006, PALE)
        v.letters("Body", "FIRE", (0, 2.355, z + 0.009), 0.17, "rear", Look("9c1512", 0, 0.4), 1.4)
        beacon(half, (0.86, 2.40, z + 0.014), (0.28, 0.10, 0.03), BEACON_A)
        stripe = Look("d9d23a", 0.0, 0.4)
        for k in range(5):  # slanting to the middle
            y0 = 0.98 + k * 0.245
            prism(half, np.array([(0.72, y0), (1.09, y0 + 0.19), (1.09, y0 + 0.30), (0.72, y0 + 0.11)]), "z", z, z + 0.005, stripe)
    lamp_block(v, 0.93, 0.76, z + 0.02, [(0.075, STOP), (0.070, AMBER), (0.065, RED)], 0.30)
    box(v.h("LightsRear"), (0.70, 0.76, z + 0.012), (0.10, 0.13, 0.022), BACKUP, 0.008, 1)
    v.plate("Body", 0.76, "BRG 119", "rear", z=z + 0.008)


def _pump_panel(part, z):
    """Dials, wheels and outlets, behind the shutter."""
    box(part, (0, 1.54, z), (1.36, 1.30, 0.02), Look("8d9192", 0.7, 0.4), 0.004)
    for s in (-1, 1):
        box(part, (s * 0.67, 1.54, z + 0.05), (0.02, 1.30, 0.12), Look("5d6162", 0.5, 0.5), 0.004)
    box(part, (0, 0.915, z + 0.05), (1.34, 0.02, 0.12), CHECKER, 0.004)
    for k, (x, y, r) in enumerate(((-0.40, 1.50, 0.105), (-0.14, 1.52, 0.085), (0.08, 1.52, 0.085), (0.30, 1.52, 0.085))):
        revolve(part, [(r, 0.01), (r, 0.032), (r * 0.9, 0.036), (r * 0.88, 0.024)], CHROME, "z", (x, y, z), 20)
        revolve(part, [(r * 0.88, 0.024), (0.001, 0.024)], Look("f0efe6", 0, 0.5), "z", (x, y, z), 20)
        a = math.radians(120 - k * 40)
        box(part, (x + math.cos(a) * r * 0.32, y + math.sin(a) * r * 0.32, z + 0.027), (r * 0.72, 0.008, 0.004), Look("a51e18", 0, 0.5), 0.001, 1, euler(z=math.degrees(a)))
    for x in (-0.44, 0.44):  # outlets with their caps and wheels
        revolve(part, [(0.001, 0.15), (0.062, 0.15), (0.070, 0.13), (0.070, 0.08), (0.05, 0.07), (0.05, 0.0)], BRASS, "z", (x, 1.16, z), 18)
        for k in range(4):
            a = k * math.pi / 2 + 0.4
            box(part, (x + math.cos(a) * 0.072, 1.16 + math.sin(a) * 0.072, z + 0.105), (0.03, 0.03, 0.03), BRASS, 0.006)
        ring = [(x + 0.055 * math.cos(a), 1.32 + 0.055 * math.sin(a), z + 0.06) for a in np.linspace(0, math.tau, 12, endpoint=False)]
        tube(part, ring, 0.009, Look("a51e18", 0, 0.4), 6, closed=True)
        tube(part, [(x, 1.32, z), (x, 1.32, z + 0.06)], 0.012, SATIN, 6)
    revolve(part, [(0.001, 0.14), (0.10, 0.14), (0.115, 0.12), (0.115, 0.06), (0.085, 0.05), (0.085, 0.0)], SATIN, "z", (0, 1.13, z), 22)
    for k in range(4):
        box(part, (-0.18 + k * 0.12, 1.36, z + 0.022), (0.022, 0.05, 0.03), Look(["2f8f4e", "2f8f4e", "c9a22a", "a51e18"][k], 0, 0.4), 0.006)


def _pump_roof(v):
    """What stands on the roof: the ladder on its rests, a monitor to throw water with, a box and rolled hoses."""
    whole = v.w("Body")
    y = PUMP_Y1
    for x in (-0.86, -0.30):  # the ladder lies on the left, two lengths one above the other
        for k, (z0, z1) in enumerate(((-1.55, 3.98), (-1.30, 3.80))):
            box(whole, (x + (0.045 if x < -0.5 else -0.045) * k, y + 0.27 + k * 0.085, (z0 + z1) / 2), (0.035, 0.075, z1 - z0), ALLOY, 0.010, 1)
    if v.far:
        for z in np.arange(-1.2, 3.8, 0.9):
            box(whole, (-0.58, y + 0.27, z), (0.52, 0.03, 0.05), ALLOY, 0.005)
        box(whole, (0.55, y + 0.13, 1.5), (0.80, 0.26, 2.0), PAINT_LOOK, 0.02)
        return
    for k, z in enumerate(np.arange(-1.42, 3.95, 0.30)):
        tube(whole, [(-0.86, y + 0.27, z), (-0.30, y + 0.27, z)], 0.015, ALLOY, 7)
        if -1.2 < z < 3.75:
            tube(whole, [(-0.82, y + 0.355, z + 0.1), (-0.34, y + 0.355, z + 0.1)], 0.015, ALLOY, 7)
    for z in (-0.70, 1.40, 3.50):  # rests, the last with a roller
        for x in (-0.92, -0.24):
            box(whole, (x, y + 0.11, z), (0.05, 0.22, 0.07), TRIM, 0.010, 1)
        box(whole, (-0.58, y + 0.215, z), (0.74, 0.035, 0.07), TRIM, 0.010, 1)
    tube(whole, [(-0.95, y + 0.235, 3.90), (-0.21, y + 0.235, 3.90)], 0.030, SATIN, 10)
    for x in (-0.86, -0.30):
        box(whole, (x, y + 0.265, 4.0), (0.05, 0.06, 0.05), Look("a51e18", 0, 0.6), 0.012, 1)
    at = np.array([0.46, y, -0.36])  # monitor
    revolve(whole, [(0.16, 0.0), (0.16, 0.03), (0.075, 0.05), (0.07, 0.20), (0.10, 0.22), (0.10, 0.27), (0.001, 0.28)], SATIN, "y", at, 18)
    tube(whole, [at + [0, 0.24, 0.05], at + [0, 0.36, 0.0], at + [0, 0.42, -0.18], at + [0, 0.46, -0.62]], [0.06, 0.055, 0.045, 0.032], PAINT_LOOK, 12)
    tube(whole, [at + [0, 0.458, -0.60], at + [0, 0.468, -0.74]], [0.042, 0.036], BRASS, 12)
    tube(whole, [at + [-0.16, 0.30, 0.20], at + [0, 0.32, 0.02], at + [0.16, 0.30, 0.20]], 0.012, TRIM, 6)
    box(whole, (0.58, y + 0.14, 1.05), (0.74, 0.26, 1.30), PAINT_LOOK, 0.02, 2)  # a long box
    box(whole, (0.58, y + 0.275, 1.05), (0.78, 0.02, 1.34), CHECKER, 0.006, 1)
    for k in range(3):  # rolled hoses in a tray
        z = 2.12 + k * 0.52
        for r in (0.19, 0.14, 0.09):
            revolve(whole, [(r - 0.022, 0.03), (r, 0.03), (r + 0.004, 0.06), (r, 0.10), (r - 0.022, 0.10)], CANVAS, "y", (0.56, y, z), 20)
        revolve(whole, [(0.035, 0.03), (0.035, 0.12), (0.001, 0.12)], BRASS, "y", (0.76, y, z), 10)
    for z0, z1 in ((-0.80, 3.60),):  # a rail along the edge
        for x in (1.06,):
            tube(whole, [(x, y + 0.02, z0), (x, y + 0.14, z0 + 0.03), (x, y + 0.14, z1 - 0.03), (x, y + 0.02, z1)], 0.014, SATIN, 7)


def _pump_chassis(v):
    half, whole, s = v.h("Body"), v.w("Body"), v.s
    inner = Part()
    r, w = s["radius"], s["tyre"]
    revolve(inner, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.36), (r, w * 0.36), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("17181a", 0, 0.86), sides=14 if v.far else 28)
    half.merge(inner, matrix=(np.eye(3), (s["track"] / 2 - w - 0.035, r, s["rear"])))
    v.mudguard("Body", s["rear"], r, 0.52, PUMP_X - 0.02, 0.545, 0, 180, UNDER)
    bar = v.w("BumperR")
    box(bar, (0, 0.54, PUMP_Z1 + 0.05), (2.20, 0.09, 0.24), CHECKER, 0.02, 1)
    if v.far:
        return
    t = np.linspace(-0.05, math.pi + 0.05, 24)
    tube(half, np.stack([np.full(24, PUMP_X + 0.004), r + 0.57 * np.sin(t), s["rear"] + 0.57 * np.cos(t)], 1), 0.022, TRIM, 6)
    for k in range(8):
        box(v.h("BumperR"), (0.12 + k * 0.125, 0.54, PUMP_Z1 + 0.172), (0.07, 0.07, 0.006), HAZARD, 0.002)
    for z0, z1 in ((PUMP_Z0 + 0.02, s["rear"] - 0.62), (s["rear"] + 0.62, PUMP_Z1 - 0.02)):
        box(half, (PUMP_X - 0.03, PUMP_Y0 - 0.05, (z0 + z1) / 2), (0.05, 0.12, z1 - z0), CHECKER, 0.012, 1)
    box(half, (PUMP_X - 0.10, 0.42, -1.60), (0.26, 0.035, 0.80), CHECKER, 0.010, 1)  # step for the crew
    for z in (-1.90, -1.30):
        box(half, (PUMP_X - 0.14, 0.50, z), (0.05, 0.16, 0.04), UNDER, 0.008)
    tube(half, [(PUMP_X - 0.02, 1.02, -1.075), (PUMP_X + 0.02, 1.05, -1.075), (PUMP_X + 0.02, 1.95, -1.075), (PUMP_X - 0.02, 1.98, -1.075)], 0.014, SATIN, 7)
    box(whole, (0, 0.62, -0.2), (1.5, 0.36, 1.1), UNDER, 0.04)  # tank and pump between the rails
    tube(whole, [(-0.52, 0.52, -1.0), (-0.56, 0.46, 0.2), (-0.80, 0.42, 0.7), (-1.05, 0.42, 0.8)], 0.045, STEEL, 9)


BELLMAN = dict(
    id="fire_engine", name="Dunmarrow Bellman", length=8.0, radius=0.46, rim=0.275, tyre=0.255, track=1.96, arch=0.555, arch_trim=0.05, wheel="steel", rim_look=Look("d9d6cc", 0.3, 0.4),
    front=-2.70, rear=1.85, frame=(-3.75, 3.80, 0.90), door_span=(-3.47, -2.27), hinge_hood=(0, 1.66, -3.95), hinge_trunk=(0, 2.16, PUMP_Z1), hinge_door=(1.13, 1.0, -3.48),
    sculpt=[], crown_front=0.02, crown_rear=0.0, bulge=0.020, hull_floor=0.42, mesh=0.17, liner="6f6c66",
    hulls={"HullLoad": ((0, 1.62, 1.44), (2.32, 2.10, 4.80))},
    rings=[
        Ring(-3.88, -1.08, CAB_W - 0.085, [(-4.0, 0.42), (-2.7, 0.47), (-1.0, 0.50)], 0.40, 3.0, 0.14, 4.0),
        Ring(-3.95, -1.04, CAB_W - 0.03, [(-4.0, 0.45), (-2.7, 0.50), (-1.0, 0.53)], 0.42, 3.0, 0.12, 4.0, r=0.03),
        Ring(-3.985, -1.02, CAB_W - 0.006, [(-4.0, 0.62), (-1.0, 0.68)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.99, -1.01, CAB_W, [(-4.0, 0.88), (-1.0, 0.92)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.98, -1.01, CAB_W, [(-4.0, 1.16), (-1.0, 1.18)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.96, -1.01, CAB_W - 0.005, [(-4.0, 1.46), (-1.0, 1.48)], 0.44, 3.0, 0.12, 4.0, r=0.03),
        Ring(-3.94, -1.01, CAB_W - 0.010, [(-4.0, 1.63), (-1.0, 1.64)], 0.44, 3.0, 0.12, 4.0),
        *cabin(Ring(-3.91, -1.01, CAB_W - 0.022, [(-4.0, 1.74), (-1.0, 1.74)], 0.44, 3.0, 0.12, 4.0, cf=0.02, r=0.03),
               Ring(-3.66, -1.03, CAB_W - 0.105, [(-4.0, 2.56), (-3.0, 2.60), (-1.0, 2.60)], 0.36, 3.0, 0.14, 4.0, cf=0.02, r=0.07), 0.10, 0.14, 0.10),
    ],
    interior=dict(firewall=-3.62, back=-1.10, half=0.98, dash_y=1.76, wheel_z=-2.90, dash_z=-3.30, rows=[-2.68, -1.60], hip=1.37, floor=1.05, seat_w=0.54, lean=10, seat="2b2d30", accent="7a1f1a", column=-40, bulkhead=(-1.10, 1.05, 2.62)),
    seat_x=0.60, draw=draw_bellman)


# ================================================================= Dunmarrow Drover, school bus

BUS_Z0, BUS_Z1, BUS_X, BUS_Y0, BUS_Y1, BUS_FLOOR = -2.14, 4.10, 1.15, 0.44, 2.78, 0.80
BUS_DOOR = (-2.02, -1.12, 0.52, 2.40)  # on the right behind the cab: z from and to, y from and to
BUS_SILL, BUS_HEAD = 1.42, 2.30  # of the windows
PINE = Look("234a3e", 0.0, 0.32)
SAFFRON = Look("d39a34", 0.0, 0.34)
IVORY = Look("e6dfca", 0.0, 0.36)
MOQUETTE = [Look("35564b", 0, 0.95), Look("7d5a22", 0, 0.95)]


def draw_drover(v):
    b = v.b
    dz = -0.16
    b.window(v.screen(1.70, 7.08, 7.95, 0.07), "uv", frit=0.045)
    split, front = -2.27 + dz, -3.47 + dz
    b.panel("DoorL", rounded([(front, 0.70, 0.05), (front + 0.13, 0.70, 0.05), (front + 0.30, 1.08, 0.12), (split, 1.10, 0.06), (split, v.y(split, 1.02), 0.06),
                              (*v.zy(2.02, 8.04), 0.10), (*v.zy(1.97, 6.98), 0.05), (front - 0.01, 1.26, 0.10)], 0.09))
    b.window(v.glass([(2.09, 7.07, 0.03), (("z", split - 0.10), 7.07, 0.05), (("z", split - 0.10), 7.90, 0.07), (2.09, 7.90, 0.10)]), "uv", node="DoorL")
    b.panel("Hood", rounded([(-0.3, 0.97), (0.90, 0.97, 0.06), (0.86, 1.60, 0.08), (-0.3, 1.60)], 0.10), "front", under=True)
    b.tint(rounded([(-0.3, 1.14), (1.7, 1.14), (1.7, 1.30), (-0.3, 1.30)], 0.10), "front", SAFFRON)
    b.tint(rounded([(-4.4, 1.14), (0.2, 1.14), (0.2, 1.30), (-4.4, 1.30)], 0.12), "side", SAFFRON)
    b.tint(v.glass([(-0.02, 8.25, 0), (5.02, 8.25, 0), (5.02, 11.0, 0), (-0.02, 11.0, 0)]), "uv", IVORY)
    # Face: round lamps in ivory rings and a grille like an open book.
    b.recess(rounded([(0.03, 0.985), (0.40, 1.02, 0.02), (0.40, 1.105, 0.02), (0.03, 1.07)], 0.05), "front", 0.040, BLACK, SATIN)
    b.text(v.w("Hood"), "SCHOOL BUS", (0.0, 1.445), 0.105, "front", IVORY, reverse=True, stretch=0.92)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.78, 0.04), (1.05, 0.93, 0.05), (-0.3, 0.93)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.58, 0.04), (-0.3, 0.58)], 0.09), "front", IVORY)
    lampshape = ellipse(0.84, 0.765, 0.125, 0.125, 24)
    pocket(v, "BumperF", lampshape, "front", 0.07, GLOSS)
    v.projector("LightsFront", (0.84, 0.765), "front", 0.088, 0.030, bezel=CHROME)
    if not v.far:
        b.strip(v.h("BumperF"), ellipse(0.84, 0.765, 0.140, 0.140, 26), "front", 0.026, IVORY, 0.008, 0.004, closed=True)
        b.strip(v.h("LightsFront"), ellipse(0.84, 0.765, 0.112, 0.112, 22), "front", 0.012, WHITE_LAMP, 0.006, -0.012, closed=True)
    line(v, "LightsFront", [(1.10, 0.70), (1.11, 0.83)], "front", 0.045, AMBER, 0.004)
    v.plate("BumperF", 0.755, "HRS 815", "front")
    v.handles([("DoorL", split - 0.15, 1.20)])
    v.mirror(-3.28 + dz, v.y(-3.28 + dz, 0.42), (0.18, 0.40, 0.12), TRIM, 0.14)
    v.wipers()
    # The board over the windscreen, lit like the taxi's sign but always on when it runs.
    board = v.w("Body")
    box(board, (0, 2.775, -3.62), (1.30, 0.19, 0.12), GLOSS, 0.03, 1 if v.far else 2, euler(x=-10))
    # It stands on a foot cut to the bow of the roof, which falls away under it to the front and the sides.
    roof = v.shell.p.reshape(-1, 3)
    roof = roof[(roof[:, 1] > 2.5) & (np.abs(roof[:, 2] + 3.60) < 0.3)]

    def roof_at(x, z):
        away = np.hypot(np.abs(roof[:, 0]) - abs(x), roof[:, 2] - z) + 1e-4
        near = np.argsort(away)[:4]
        return np.average(roof[near, 1], weights=1 / away[near])
    x = np.linspace(-0.60, 0.60, 9)
    for z0, z1 in ((-3.635, -3.605), (-3.605, -3.575)):
        low = np.array([min(roof_at(a, z0), roof_at(a, z1)) for a in x]) - 0.006
        prism(board, np.concatenate([np.stack([x, low], 1), [[0.60, 2.70], [-0.60, 2.70]]]), "z", z0, z1, GLOSS)
    if not v.far:
        flat = text_outline("HOLLIN ROAD", 0.105).reshape(-1, 2) * [1.1, 1]
        p = np.stack([-flat[:, 0], flat[:, 1], np.full(len(flat), -0.0635)], 1) @ euler(x=-10).T + [0, 2.775, -3.62]
        v.w("LightsFront").add(p.reshape(-1, 3, 3), np.broadcast_to([0, 0.17, -0.98], (len(p) // 3, 3, 3)), lamp(RUNNING, "ffc861"))
    _bus_body(v)
    _bus_inside(v)


def _bus_windows(side):
    """z from and to of the panes. The door takes the place of the first on the right."""
    panes = [(-2.02, -1.12), (-0.98, 0.06), (0.16, 1.20), (1.30, 2.34), (2.44, 3.48), (3.58, 3.98)]
    return panes[1:] if side > 0 else panes


def _bus_body(v):
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    mid, long = (BUS_Z0 + BUS_Z1) / 2, BUS_Z1 - BUS_Z0
    outline = wall_outline(BUS_Z0, BUS_Z1, BUS_Y0, BUS_Y1 - 0.10, [(s["rear"], 0.56, s["radius"])], 4 if v.far else 9)
    door = oblong(*BUS_DOOR, 0.05)
    for side in (-1, 1):
        panes = [oblong(a, c, BUS_SILL, BUS_HEAD, 0.06) for a, c in _bus_windows(side)]
        holes = [*panes, *([door] if side > 0 else [])]
        x = side * BUS_X
        prism(whole, outline, "x", x - side * 0.05, x, PAINT_LOOK, [] if v.far else holes)
        for pane in panes:
            if v.far:
                prism(whole, pane, "x", x, x + side * 0.004, Look("0a0f10", 0.2, 0.08))
            else:
                prism(v.w("Glass"), pane, "x", x - side * 0.022, x - side * 0.016, Look("0d1512", 0, 0.05, slot=GLASS))
                prism(whole, grow(pane, 0.018), "x", x, x + side * 0.006, TRIM, [pane])
        start = BUS_DOOR[1] + 0.03 if side > 0 else BUS_Z0 + 0.02
        prism(whole, np.array([(start, 1.14), (BUS_Z1 - 0.03, 1.14), (BUS_Z1 - 0.03, 1.30), (start, 1.30)]), "x", x, x + side * 0.005, SAFFRON)
        if v.far:
            continue
        v.letters("Body", "HOLLIN ROAD HIGH SCHOOL", (x + side * 0.008, 2.485, 1.05), 0.15, "left" if side < 0 else "right", IVORY, 1.15)
        for z0, z1 in ((BUS_Z0 + 0.02 if side < 0 else BUS_DOOR[1] + 0.03, s["rear"] - 0.60), (s["rear"] + 0.60, BUS_Z1 - 0.02)):
            box(whole, (x + side * 0.002, BUS_Y0 + 0.05, (z0 + z1) / 2), (0.03, 0.10, z1 - z0), TRIM, 0.012, 1)
            box(whole, (x + side * 0.004, 0.86, (z0 + z1) / 2), (0.016, 0.022, z1 - z0), IVORY, 0.005, 1)
        t = np.linspace(-0.08, math.pi + 0.08, 24)
        tube(whole, np.stack([np.full(24, x + side * 0.004), s["radius"] + 0.57 * np.sin(t), s["rear"] + 0.57 * np.cos(t)], 1), 0.020, TRIM, 6)
        for z in (-0.90, 1.30, 3.95):
            box(v.w("LightsFront"), (x + side * 0.008, 0.70, z), (0.014, 0.035, 0.10), lamp(RUNNING, "ffab3d"), 0.006, 1)
    # Roof: ivory, bowed, with hatches and a rail of amber lamps front and back.
    ribs = np.linspace(-1, 1, 5 if v.far else 13)
    arch_ = np.stack([ribs * (BUS_X - 0.005), BUS_Y1 - 0.10 + 0.14 * (1 - np.abs(ribs) ** 3.0)], 1)
    roof = np.concatenate([arch_, [[BUS_X - 0.005, BUS_Y1 - 0.13], [-BUS_X + 0.005, BUS_Y1 - 0.13]]])
    prism(whole, roof, "z", BUS_Z0 - 0.02, BUS_Z1 + 0.02, IVORY)
    if not v.far:
        for z in (0.1, 2.7):
            box(whole, (0, BUS_Y1 + 0.055, z), (0.70, 0.05, 0.62), IVORY, 0.02, 2)
    # The front of the body closes the step from the cab.
    gap = np.array([(-BUS_X + 0.02, 0.5), (BUS_X - 0.02, 0.5), (BUS_X - 0.02, BUS_Y1 - 0.10), (-BUS_X + 0.02, BUS_Y1 - 0.10)])
    inner = np.array([(-0.92, 0.95), (0.92, 0.95), (0.92, 2.45), (-0.92, 2.45)])
    prism(whole, gap, "z", BUS_Z0, BUS_Z0 + 0.03, PAINT_LOOK, [inner])
    # Back: one wide window, round lamps, the way out in an emergency.
    z = BUS_Z1
    back = np.array([(-BUS_X + 0.01, BUS_Y0), (BUS_X - 0.01, BUS_Y0), (BUS_X - 0.01, BUS_Y1 - 0.08), (-BUS_X + 0.01, BUS_Y1 - 0.08)])
    rear_pane = oblong(-0.92, 0.92, 1.46, 2.28, 0.10)
    prism(whole, back, "z", z - 0.05, z, PAINT_LOOK, [] if v.far else [rear_pane])
    if v.far:
        prism(whole, rear_pane, "z", z, z + 0.004, Look("0a0f10", 0.2, 0.08))
    else:
        prism(v.w("Glass"), rear_pane, "z", z - 0.020, z - 0.014, Look("0d1512", 0, 0.05, slot=GLASS))
        prism(whole, grow(rear_pane, 0.024), "z", z, z + 0.008, TRIM, [rear_pane])
        v.letters("Body", "SCHOOL BUS", (0, 2.49, z + 0.004), 0.16, "rear", IVORY, 1.2)
        v.letters("Body", "MIND THE CHILDREN", (0, 1.36, z + 0.004), 0.07, "rear", IVORY, 1.1)
    prism(whole, np.array([(-BUS_X + 0.03, 1.14), (BUS_X - 0.03, 1.14), (BUS_X - 0.03, 1.30), (-BUS_X + 0.03, 1.30)]), "z", z, z + 0.005, SAFFRON)
    lid = v.w("Trunk")
    box(lid, (0, 0.86, z + 0.008), (1.24, 0.48, 0.035), PAINT_LOOK, 0.02, 1 if v.far else 2)
    if not v.far:
        for k in range(5):
            box(lid, (0, 0.74 + k * 0.045, z + 0.028), (0.92, 0.016, 0.012), TRIM, 0.004)
        box(lid, (0, 1.03, z + 0.032), (0.18, 0.03, 0.02), SATIN, 0.008, 1)
    for x, y, look, r in ((0.90, 1.00, RED, 0.075), (0.90, 0.80, STOP, 0.075), (0.74, 0.90, AMBER, 0.060)):
        part = v.h("LightsRear")
        revolve(part, [(r, 0.0), (r, 0.010), (r * 0.7, 0.026), (0.001, 0.030)], look, "z", (x, y, z), 10 if v.far else 20)
        if not v.far:
            revolve(half, [(r * 1.26, 0.0), (r * 1.22, 0.012), (r * 1.02, 0.016), (r * 1.02, 0.0)], IVORY, "z", (x, y, z), 22)
    box(v.h("LightsRear"), (0.90, 0.655, z + 0.010), (0.14, 0.05, 0.02), BACKUP, 0.008, 1)
    bar = v.w("BumperR")
    box(bar, (0, 0.50, z + 0.02), (2.22, 0.16, 0.10), IVORY, 0.03, 1 if v.far else 2)
    v.plate("BumperR", 0.50, "HRS 815", "rear", 0.44, 0.10, z=z + 0.075)
    v.mudguard("Body", s["rear"], s["radius"], 0.52, BUS_X - 0.02, 0.545, 0, 180, UNDER)
    inner_tyre = Part()
    r, w = s["radius"], s["tyre"]
    revolve(inner_tyre, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.36), (r, w * 0.36), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("17181a", 0, 0.86), sides=14 if v.far else 28)
    half.merge(inner_tyre, matrix=(np.eye(3), (s["track"] / 2 - w - 0.035, r, s["rear"])))
    # The door for the pupils slides back along the outside.
    a, c, y0, y1 = BUS_DOOR
    leaf = v.w("BusDoor")
    shape, pane = oblong(a + 0.008, c - 0.008, y0 + 0.008, y1 - 0.008, 0.05), oblong(a + 0.10, c - 0.10, 0.92, 2.26, 0.07)
    prism(leaf, shape, "x", BUS_X - 0.035, BUS_X + 0.004, PAINT_LOOK, [] if v.far else [pane])
    if v.far:
        prism(leaf, pane, "x", BUS_X + 0.004, BUS_X + 0.008, Look("0a0f10", 0.2, 0.08))
    else:
        prism(leaf, pane, "x", BUS_X - 0.018, BUS_X - 0.012, Look("0d1512", 0, 0.04, slot=GLASS))
        prism(leaf, grow(pane, 0.02), "x", BUS_X + 0.004, BUS_X + 0.011, TRIM, [pane])
        prism(leaf, np.array([(a + 0.02, 0.60), (c - 0.02, 0.60), (c - 0.02, 0.76), (a + 0.02, 0.76)]), "x", BUS_X + 0.004, BUS_X + 0.009, SAFFRON)


def _bus_inside(v):
    if v.far:
        return
    part, s = v.w("Interior"), v.s
    f, x, z1 = BUS_FLOOR, BUS_X - 0.055, BUS_Z1 - 0.055
    box(part, (0, f - 0.03, (BUS_DOOR[1] + z1) / 2 + 0.01), (x * 2, 0.06, z1 - BUS_DOOR[1] - 0.02), LINO, 0.004)
    box(part, (-0.42, f - 0.03, (BUS_Z0 + BUS_DOOR[1]) / 2), (x * 2 - 0.84, 0.06, BUS_DOOR[1] - BUS_Z0 + 0.02), LINO, 0.004)
    for y in (f - 0.26, ):  # one step down behind the door
        box(part, (0.72, y - 0.02, (BUS_DOOR[0] + BUS_DOOR[1]) / 2), (0.78, 0.04, 0.92), TREAD, 0.004)
        box(part, (0.33, (y + f) / 2, (BUS_DOOR[0] + BUS_DOOR[1]) / 2), (0.02, f - y, 0.92), TREAD, 0.004)
    box(part, (0, BUS_Y1 - 0.155, (BUS_Z0 + z1) / 2), (x * 2, 0.02, z1 - BUS_Z0), CREAM, 0.004)
    for side in (-1, 1):
        panes = [oblong(a, c, BUS_SILL - 0.01, BUS_HEAD + 0.01, 0.06) for a, c in _bus_windows(side)]
        skin = np.array([(BUS_Z0 + 0.04 if side < 0 else BUS_DOOR[1] + 0.02, f), (z1, f), (z1, BUS_Y1 - 0.16), (BUS_Z0 + 0.04 if side < 0 else BUS_DOOR[1] + 0.02, BUS_Y1 - 0.16)])
        prism(part, skin, "x", side * x, side * (x - 0.02), CREAM, panes)
        box(part, (side * 0.55, BUS_Y1 - 0.175, 1.0), (0.10, 0.025, 5.4), STRIP_LIGHT, 0.008, 1)
        tube(part, [(side * 0.36, 2.30, -1.0), (side * 0.36, 2.30, 3.9)], 0.014, SAFFRON, 7)
        t = np.linspace(0.0, math.pi, 13)  # over the wheel
        hub = s["radius"]
        rise = math.asin((f - hub) / 0.62), math.asin((f - hub) / 0.57)
        curve = [np.stack([s["rear"] + r * np.cos(low + (math.pi - 2 * low) * t / math.pi), hub + r * np.sin(low + (math.pi - 2 * low) * t / math.pi)], 1) for r, low in zip((0.62, 0.57), rise)]
        prism(part, np.concatenate([curve[0], curve[1][::-1]]), "x", side * 0.52, side * x, CREAM_DARK)
        prism(part, curve[0], "x", side * 0.50, side * 0.52, CREAM_DARK, (), UNDER)
        first = -1.62 if side < 0 else -0.62
        for z in np.arange(first, 3.65, 0.80):
            look, trim = MOQUETTE
            at = side * 0.68
            box(part, (at, f + 0.42, z), (0.78, 0.11, 0.42), look, 0.04, 2)
            box(part, (at, f + 0.72, z + 0.24), (0.78, 0.62, 0.09), look, 0.04, 2, euler(x=10))
            box(part, (at, f + 0.86, z + 0.215), (0.74, 0.10, 0.075), trim, 0.03, 2, euler(x=10))
            tube(part, [(at - 0.34, f + 1.00, z + 0.29), (at - 0.32, f + 1.08, z + 0.31), (at + 0.32, f + 1.08, z + 0.31), (at + 0.34, f + 1.00, z + 0.29)], 0.012, SAFFRON, 6)
            for d in (-0.30, 0.30):
                tube(part, [(at + d, f, z + 0.05), (at + d, f + 0.38, z)], 0.018, STEEL, 6)
    prism(part, np.array([(-x, f), (x, f), (x, 1.44), (-x, 1.44)]), "z", z1, z1 - 0.02, CREAM)
    for y0, y1 in ((f, 1.55),):  # a panel behind the driver, a post and a rail by the step
        box(part, (-0.60, (y0 + y1) / 2, BUS_Z0 + 0.10), (0.95, y1 - y0, 0.03), CREAM_DARK, 0.01, 1)
    tube(part, [(0.30, f, -1.06), (0.30, BUS_Y1 - 0.17, -1.06)], 0.016, SAFFRON, 8)
    tube(part, [(0.30, f + 0.9, -1.06), (x - 0.02, f + 0.9, -1.06)], 0.014, SAFFRON, 7)


_BUS = shifted(BELLMAN["rings"][:7], -0.16)
_BUS_WAIST, _BUS_RAIL = shifted(BELLMAN["rings"][7:9], -0.16)
for _ring in (*_BUS, _BUS_WAIST, _BUS_RAIL):
    _ring.zr = BUS_Z0 + 0.02
DROVER = dict(
    id="school_bus", name="Dunmarrow Drover", length=8.30, radius=0.46, rim=0.275, tyre=0.255, track=1.96, arch=0.555, arch_trim=0.05, wheel="steel", rim_look=Look("e2dcc8", 0.2, 0.42),
    front=-2.86, rear=2.15, frame=(-3.90, 3.95, 0.74), door_span=(-3.63, -2.43), hinge_hood=(0, 1.60, -4.11), hinge_trunk=(0, 1.10, BUS_Z1), hinge_door=(1.13, 1.0, -3.64),
    origins={"BusDoor": (BUS_X, 0.52, BUS_DOOR[0])},
    sculpt=[], crown_front=0.02, crown_rear=0.0, bulge=0.020, hull_floor=0.42, mesh=0.17, liner="8f8c80",
    hulls={"HullLoad": ((0, 1.64, 0.98), (2.30, 2.34, 6.24))},
    rings=[*_BUS, *cabin(_BUS_WAIST, _BUS_RAIL, 0.10, 0.14, 0.06)],
    interior=dict(firewall=-3.78, back=-2.16, half=0.98, dash_y=1.76, wheel_z=-3.06, dash_z=-3.46, rows=[-2.84], hip=1.37, floor=1.05, seat_w=0.54, lean=10, seat="2b3b34", accent="8a6424", column=-40),
    seat_x=0.60, draw=draw_drover)


# ================================================================= Brannoch Linden, family estate

LINDEN_LINE = [(-2.2, 0.72), (-1.2, 0.775), (0, 0.80), (1.2, 0.825), (2.4, 0.85)]


def draw_linden(v):
    b = v.b
    four_doors(v, 1.74, (2.03, 2.74), 3.64, 0.33, -0.74, 0.31, (0.94, 1.05), radii=(0.03, 0.10, 0.05, 0.03), screens=(7.08, 7.95, 7.12, 7.90))
    b.window(v.glass([(2.805, 7.07, 0.03), (3.14, 7.07, 0.06), (3.10, 7.94, 0.10), (2.805, 7.94, 0.03)]), "uv")  # over the luggage
    v.crisp(LINDEN_LINE)
    b.panel("Hood", v.wrap([(-0.3, 5.35), (0.66, 5.35, 0.06), (0.80, 5.9, 0.10), (0.80, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 3.4), (0.62, 3.4, 0.07), (0.67, 5.2, 0.05), (0.73, 6.8, 0.05), (0.80, 7.97, 0.08), (-0.3, 7.97)], rear=True), "uv", under=False)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.42, 0.05), (1.42, 0.55, 0.05), (1.10, 0.590, 0.05), (-0.3, 0.590)], 0.07), "front", under=True)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.42, 0.05), (1.42, 0.58, 0.04), (0.95, 0.61, 0.06), (0.66, 0.53, 0.05), (-0.3, 0.53)], 0.07), "rear", under=True)
    # Face: three slim bars from lamp to lamp, and lamps like a leaf with its stalk to the middle.
    for y, reach in ((0.735, 0.50), (0.695, 0.53), (0.655, 0.50)):
        slot = rounded([(-0.25, y - 0.012), (reach, y - 0.012, 0.010), (reach, y + 0.012, 0.010), (-0.25, y + 0.012)], 0.06)
        b.recess(slot, "front", 0.040, BLACK, SATIN)
    v.badge("Body", (0, 0.695), "front", "gate", 0.048, reverse=True)
    lower = rounded([(-0.25, 0.28), (0.74, 0.28, 0.05), (0.66, 0.42, 0.06), (-0.25, 0.42)], 0.07)
    b.recess(lower, "front", 0.05, BLACK, TRIM)
    v.bars("BumperF", lower, "front", [0.31, 0.345, 0.38], 0.02, 0.012, TRIM)
    head = rounded([(0.58, 0.690, 0.02), (0.80, 0.625, 0.07), (1.12, 0.655, 0.06), (1.30, 0.770, 0.03), (1.00, 0.775, 0.08), (0.74, 0.755, 0.06)], 0.05)
    pocket(v, "Body", head, "front", 0.09, GLOSS)
    v.projector("LightsFront", (0.80, 0.692), "front", 0.042, 0.035)
    v.projector("LightsFront", (0.915, 0.700), "front", 0.034, 0.035)
    line(v, "LightsFront", [(0.62, 0.690), (0.80, 0.640), (1.08, 0.665), (1.24, 0.755)], "front", 0.013, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(0.99, 0.752), (1.16, 0.752)], "front", 0.014, AMBER, -0.014)
    # Tail: tall lamps that follow the pillars up beside the gate.
    tail = rounded([(0.71, 0.64, 0.03), (0.96, 0.66, 0.05), (1.02, 0.86, 0.05), (0.88, 1.005, 0.04), (0.745, 1.005, 0.03)], 0.05)
    pocket(v, "Body", tail, "rear", 0.05, Look("2a0506", 0, 0.3), RED_LENS)
    line(v, "LightsRear", [(0.765, 0.975), (0.855, 0.975)], "rear", 0.034, RED, -0.016)
    line(v, "LightsRear", [(0.760, 0.915), (0.910, 0.910)], "rear", 0.044, STOP, -0.018)
    line(v, "LightsRear", [(0.752, 0.850), (0.960, 0.846)], "rear", 0.040, RED, -0.018)
    line(v, "LightsRear", [(0.745, 0.790), (0.960, 0.788)], "rear", 0.038, AMBER, -0.018)
    line(v, "LightsRear", [(0.735, 0.725), (0.930, 0.726)], "rear", 0.032, BACKUP, -0.018)
    line(v, "Trunk", [(0, 0.915), (0.60, 0.915)], "rear", 0.020, CHROME, 0.0, 0.012)
    v.badge("Trunk", (0, 0.975), "rear", "gate", 0.042)
    b.tint(rounded([(-0.25, 0.10), (0.66, 0.10, 0.03), (0.76, 0.37, 0.05), (-0.25, 0.385)], 0.07), "rear", TRIM)
    dress(v, "PMC 552", 0.475, 0.70, "Trunk", [("DoorL", 0.17, 0.765), ("Body", 1.04, 0.785)], -0.62)
    v.rail("Body", 6.93, 1.98, 3.2, 0.016, CHROME, 0.008)
    exhaust(v, 0.58, 0.27, both=False)
    if not v.far:  # rails along the roof, for the box one always means to buy
        for z0, z1 in ((-0.10, 1.80),):
            zs = np.linspace(z0, z1, 7)
            at = [v.shell.sample(np.array([[v.u_of(("z", z), 8.55), v.shell.v_at(8.55)]]), False)[0] for z in zs]
            lift = [0.0, 0.045, 0.05, 0.05, 0.05, 0.045, 0.0]
            tube(v.h("Body"), [p + [0, d, 0] for p, d in zip(at, lift)], 0.013, SATIN, 8)
            box(v.h("Body"), at[3] + [0, 0.02, 0], (0.022, 0.05, 0.05), SATIN, 0.008, 1)
        p = v.shell.sample(np.array(v.shell.unroll([(0.0, 7.97)], True)))[0][0]
        box(v.w("Trunk"), (0, p[1] - 0.004, p[2] - 0.015), (0.98, 0.030, 0.13), PAINT_LOOK, 0.013, 2, euler(x=12))
        box(v.w("LightsRear"), (0, p[1] - 0.016, p[2] + 0.049), (0.34, 0.016, 0.012), STOP, 0.005, 1)


LINDEN = dict(
    id="estate", name="Brannoch Linden", length=4.72, radius=0.325, rim=0.230, tyre=0.215, track=1.59, arch=0.378, wheel="twin",
    front=-1.42, rear=1.42, door_span=(-0.74, 0.345), hinge_hood=(0, 0.98, -1.0), hinge_trunk=(0, 1.43, 1.90), hinge_door=(0.90, 0.6, -0.76),
    sculpt=[flare(-1.42, 0.325, 0.378, 0.022), flare(1.42, 0.325, 0.378, 0.026), ridge(LINDEN_LINE, 0.016, 0.05, 0.15, -2.1, 2.3), scoop(-1.0, 1.0, 0.34, 0.70, 0.018), bonnet_ridge([(-2.05, 0.44), (-1.15, 0.62)], 0.010, z0=-2.25, z1=-0.95)],
    crown_front=0.032,
    rings=[
        *ALDER["rings"][:4],
        Ring(-2.345, 2.36, 0.912, [(-2.3, 0.69), (-1.2, 0.74), (0, 0.77), (2.3, 0.82)], 0.64, 2.5, 0.54, 3.0),
        Ring(-2.30, 2.345, 0.895, [(-2.25, 0.765), (-1.2, 0.880), (0, 0.915), (1.2, 0.950), (2.3, 0.985)], 0.66, 2.5, 0.52, 2.9, cf=0.015, r=0.045),
        Ring(-2.16, 2.315, 0.835, [(-2.1, 0.825), (-1.2, 0.925), (0, 0.95), (1.2, 0.985), (2.3, 1.035)], 0.66, 2.5, 0.48, 2.9, cf=0.012, r=0.045),
        *cabin(Ring(-1.08, 2.270, 0.785, [(-1.0, 0.985), (-0.5, 0.970), (0.5, 0.980), (1.3, 1.010), (2.3, 1.080)], 0.50, 2.4, 0.42, 2.9, cf=0.03, r=0.03),
               Ring(-0.28, 1.960, 0.632, [(-0.3, 1.355), (0.3, 1.402), (1.2, 1.400), (2.0, 1.352)], 0.30, 2.5, 0.36, 2.9, cf=0.03, cr=0.015, r=0.052), 0.068, 0.13, 0.11),
    ],
    interior=dict(firewall=-0.85, back=1.42, half=0.75, dash_y=0.965, wheel_z=-0.117, dash_z=-0.62, rows=[0.02, 0.92], seat="3b3630", accent="5d5346", shelf=(0.98, 1.34, 2.15)),
    draw=draw_linden)


SERVICE_DESIGNS = [ALMONER, BELLMAN, DROVER, LINDEN]
