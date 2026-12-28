"""Work and leisure: a box van for the shops, an open off-roader, a refuse lorry and a three-wheeled cart. See vehicle_designs.py.

The van and the lorry are a cab drawn as a shell with a body of flat walls on a frame behind it, like the vehicles in service.
"""
from vehicle_designs_5 import *  # noqa: F403

CARTON = [Look(c, 0.0, 0.92) for c in ("a37f52", "93703f", "b08d60")]
TAPE = Look("cdb98c", 0.0, 0.5)
FLOORING = Look("5a4a38", 0.0, 0.9)


# ================================================================= Dunmarrow Sumpter, box van

SUM_DZ = -0.46  # the Packhorse's cab, set forward to make room for the box
LOAD_Z0, LOAD_Z1, LOAD_X, LOAD_Y0, LOAD_Y1 = -0.83, 3.07, 1.08, 0.80, 3.02
PEAK_Z, PEAK_Y = -2.02, 2.29  # the part of the box over the cab: how far forward it reaches, and its underside
LEAF_X, LEAF_Y0, LEAF_Y1 = 0.98, 0.94, 2.90  # half the doorway at the back, and its height
LETTERS = Look("f3efe2", 0, 0.45)


def basket():
    """The grocer's sign: a round basket with a handle, as one outline and its opening."""
    t = np.linspace(0, math.pi, 13)
    body = np.array([(-0.50, 0.02), (-0.36, -0.46), (0.36, -0.46), (0.50, 0.02)])
    over = np.stack([0.46 * np.cos(t), 0.02 + 0.50 * np.sin(t)], 1)
    under_ = np.stack([0.34 * np.cos(t), 0.02 + 0.38 * np.sin(t)], 1)
    return body, np.concatenate([over, under_[::-1]])


def draw_sumpter(v):
    b = v.b
    dz = SUM_DZ
    b.window(v.screen(1.66, 7.08, 7.95, 0.07), "uv", frit=0.04)
    split, front = -0.57 + dz, -1.46 + dz
    b.panel("DoorL", rounded([(front, 0.33, 0.07), (split, 0.31, 0.05), (split, v.y(split, 0.90), 0.10), (*v.zy(1.91, 7.88), 0.12), (*v.zy(1.91, 6.98), 0.06), (front - 0.02, 0.80, 0.12)], 0.09))
    b.window(v.glass([(1.97, 7.06, 0.03), (("z", split - 0.06), 7.06, 0.05), (("z", split - 0.07), 7.80, 0.06), (1.97, 7.80, 0.10)]), "uv", node="DoorL")
    b.panel("Hood", v.wrap([(-0.3, 5.25), (0.72, 5.25, 0.07), (0.84, 5.9, 0.08), (0.84, 6.92, 0.05), (-0.3, 6.92)]), "uv", under=True)
    # Face: a pack saddle seen from the front, wide at the foot, with upright bars; lamps standing on end beside it.
    mouth = rounded([(-0.25, 0.60), (0.60, 0.60, 0.05), (0.50, 0.80, 0.05), (0.30, 0.885, 0.06), (-0.25, 0.885)], 0.07)
    b.recess(mouth, "front", 0.05, BLACK, SATIN)
    v.bars("Body", mouth, "front", [0.07, 0.17, 0.27, 0.37, 0.47], 0.018, 0.026, SATIN, vertical=True)
    v.badge("Hood", (0, 0.965), "front", "bars", 0.052, SATIN, reverse=True)
    head = rounded([(0.70, 0.645, 0.05), (0.97, 0.660, 0.06), (1.06, 0.96, 0.05), (0.76, 0.945, 0.06)], 0.06)
    pocket(v, "Body", head, "front", 0.08, GLOSS)
    v.projector("LightsFront", (0.850, 0.865), "front", 0.056, 0.035)
    v.projector("LightsFront", (0.830, 0.735), "front", 0.044, 0.035)
    line(v, "LightsFront", [(0.735, 0.675), (0.765, 0.920)], "front", 0.016, WHITE_LAMP, -0.014)
    line(v, "LightsFront", [(0.955, 0.700), (0.995, 0.925)], "front", 0.024, AMBER, -0.014)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.45, 0.05), (1.45, 0.54, 0.05), (-0.3, 0.56)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.52, 0.05), (-0.3, 0.54)], 0.09), "front", TRIM)
    low = rounded([(-0.25, 0.27), (0.62, 0.27, 0.03), (0.62, 0.37, 0.03), (-0.25, 0.37)], 0.09)
    b.recess(low, "front", 0.05, BLACK, TRIM)
    v.plate("BumperF", 0.455, "SMP 344", "front")
    v.handles([("DoorL", split - 0.14, 0.985)])
    v.mirror(-1.32 + dz, size=(0.18, 0.32, 0.12), look=TRIM, out=0.15)
    v.wipers()
    if not v.far:
        b.strip(v.h("Body"), [(front + 0.02, 0.50), (split - 0.03, 0.50)], "side", 0.085, TRIM, 0.022, 0.0, step=0.3)
    _load_box(v)
    _load_inside(v)
    _load_chassis(v)


def _load_box(v):
    whole, half = v.w("Body"), v.h("Body")
    mid = (LOAD_Z0 + LOAD_Z1) / 2
    # Side walls run forward over the cab and are rounded there.
    outline = rounded([(LOAD_Z0, LOAD_Y0), (LOAD_Z1, LOAD_Y0), (LOAD_Z1, LOAD_Y1), (PEAK_Z, LOAD_Y1, 0.34), (PEAK_Z + 0.10, PEAK_Y, 0.10), (LOAD_Z0, PEAK_Y)], 0.5 if v.far else 0.12)
    prism(half, outline, "x", LOAD_X - 0.04, LOAD_X, BOX_WALL)
    # Nose, roof and underside of the part over the cab are one bent sheet.
    bend = outline[np.argmin(np.hypot(*(outline - [LOAD_Z1, LOAD_Y1]).T)):]
    keep = bend[bend[:, 1] > PEAK_Y - 0.001]
    d = np.gradient(keep, axis=0)
    n2 = np.stack([d[:, 1], -d[:, 0]], 1)
    n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
    p = np.stack([np.stack([np.full(len(keep), x), keep[:, 1], keep[:, 0]], 1) for x in (-LOAD_X + 0.02, LOAD_X - 0.02)], 1)
    n = np.repeat(np.stack([np.zeros(len(keep)), n2[:, 1], n2[:, 0]], 1)[:, None], 2, 1)
    whole.grid(p, n, BOX_WALL)
    prism(whole, np.array([(-LOAD_X + 0.03, LOAD_Y0), (LOAD_X - 0.03, LOAD_Y0), (LOAD_X - 0.03, PEAK_Y + 0.02), (-LOAD_X + 0.03, PEAK_Y + 0.02)]), "z", LOAD_Z0 + 0.03, LOAD_Z0, BOX_WALL)
    box(whole, (0, LOAD_Y0 + 0.02, mid), (LOAD_X * 2 - 0.05, 0.05, LOAD_Z1 - LOAD_Z0 - 0.02), UNDER, 0.004)
    # A band in the colour of the cab, rising to the front, with the name in it.
    band = np.array([(LOAD_Z0 + 0.03, 1.02), (LOAD_Z1 - 0.06, 1.02), (LOAD_Z1 - 0.06, 1.62), (LOAD_Z0 + 0.03, 1.62)])
    prism(half, band, "x", LOAD_X, LOAD_X + 0.005, PAINT_LOOK)
    prism(half, np.array([(LOAD_Z0 + 0.03, 1.66), (LOAD_Z1 - 0.06, 1.66), (LOAD_Z1 - 0.06, 1.70), (LOAD_Z0 + 0.03, 1.70)]), "x", LOAD_X, LOAD_X + 0.005, SAFFRON)
    if not v.far:
        for facing in ("left", "right"):
            x = LOAD_X * (-1 if facing == "left" else 1)
            v.letters("Body", "MERRIDEW", (x + math.copysign(0.008, x), 1.385, mid), 0.30, facing, LETTERS, 1.2)
            v.letters("Body", "PROVISIONS TO THE DOOR", (x + math.copysign(0.008, x), 1.115, mid), 0.088, facing, LETTERS, 1.3)
            for shape in basket():
                decal(whole, shape * 0.62, facing, (x + math.copysign(0.004, x), 2.26, mid), PAINT_LOOK)
            for k in range(3):
                decal(whole, np.array([(-0.255 + 0.02 * k, -0.075 - k * 0.075), (0.255 - 0.02 * k, -0.075 - k * 0.075), (0.250 - 0.02 * k, -0.055 - k * 0.075), (-0.250 + 0.02 * k, -0.055 - k * 0.075)]), facing, (x + math.copysign(0.007, x), 2.26, mid), BOX_WALL)
    # Alloy along every edge.
    for z in (LOAD_Z0 + 0.02, LOAD_Z1 - 0.025):
        top = PEAK_Y if z < 0 else LOAD_Y1
        box(half, (LOAD_X - 0.022, (LOAD_Y0 + top) / 2, z), (0.055, top - LOAD_Y0, 0.055), ALLOY, 0.018, 1 if v.far else 2)
    box(half, (LOAD_X - 0.022, LOAD_Y1 - 0.022, (LOAD_Z1 + PEAK_Z + 0.36) / 2), (0.055, 0.055, LOAD_Z1 - PEAK_Z - 0.36), ALLOY, 0.018, 1 if v.far else 2)
    box(half, (LOAD_X - 0.022, LOAD_Y0, mid), (0.060, 0.10, LOAD_Z1 - LOAD_Z0), ALLOY, 0.012)
    if not v.far:
        curve = keep[(keep[:, 0] < PEAK_Z + 0.40)]
        tube(half, np.stack([np.full(len(curve), LOAD_X - 0.014), curve[:, 1], curve[:, 0]], 1), 0.024, ALLOY, 7)
        tube(half, [(LOAD_X - 0.014, PEAK_Y, PEAK_Z + 0.16), (LOAD_X - 0.014, PEAK_Y, LOAD_Z0)], 0.024, ALLOY, 7)
        for x in (0.0, 0.62):  # marker lamps in the brow
            for side in ((-1, 1) if x else (1,)):
                box(v.w("LightsFront"), (side * x, 2.80, PEAK_Z + 0.004), (0.10, 0.035, 0.03), lamp(RUNNING, "ffab3d"), 0.010, 1)
        for z in (-0.55, 1.0, 2.80):
            box(v.h("LightsFront"), (LOAD_X + 0.010, 0.80, z), (0.014, 0.032, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)
        for z in np.arange(-1.2, 2.9, 0.75):
            box(whole, (0, LOAD_Y1 + 0.004, z), (LOAD_X * 2 - 0.12, 0.018, 0.05), BOX_WALL, 0.006)
    # The back: a frame and two doors with rods to hold them.
    z = LOAD_Z1
    frame_ = np.array([(-LOAD_X + 0.03, LOAD_Y0), (LOAD_X - 0.03, LOAD_Y0), (LOAD_X - 0.03, LOAD_Y1 - 0.01), (-LOAD_X + 0.03, LOAD_Y1 - 0.01)])
    prism(whole, frame_, "z", z - 0.05, z, ALLOY, [np.array([(-LEAF_X, LEAF_Y0), (LEAF_X, LEAF_Y0), (LEAF_X, LEAF_Y1), (-LEAF_X, LEAF_Y1)])])
    gate = v.h("GateL")
    prism(gate, oblong(0.006, LEAF_X - 0.004, LEAF_Y0 + 0.006, LEAF_Y1 - 0.006, 0.02), "z", z - 0.035, z + 0.006, BOX_WALL)
    prism(gate, np.array([(0.012, 1.02), (LEAF_X - 0.01, 1.02), (LEAF_X - 0.01, 1.62), (0.012, 1.62)]), "z", z + 0.006, z + 0.011, PAINT_LOOK)
    prism(gate, np.array([(0.012, 1.66), (LEAF_X - 0.01, 1.66), (LEAF_X - 0.01, 1.70), (0.012, 1.70)]), "z", z + 0.006, z + 0.011, SAFFRON)
    if not v.far:
        for y in (1.10, 1.92, 2.72):
            box(gate, (LEAF_X - 0.02, y, z + 0.016), (0.15, 0.055, 0.022), SATIN, 0.008, 1)
        for x in (0.10, 0.50):
            tube(gate, [(x, LEAF_Y0 + 0.02, z + 0.030), (x, LEAF_Y1 - 0.02, z + 0.030)], 0.013, SATIN, 7)
            for y in (LEAF_Y0 + 0.08, 1.80, LEAF_Y1 - 0.08):
                box(gate, (x, y, z + 0.022), (0.055, 0.04, 0.03), STEEL, 0.006, 1)
            box(gate, (x + 0.09, 1.36, z + 0.040), (0.20, 0.030, 0.014), SATIN, 0.006, 1)
        for x in (0.90,):
            box(v.h("LightsRear"), (x, LOAD_Y1 - 0.055, z + 0.010), (0.12, 0.034, 0.02), RED, 0.008, 1)


def carton(part, at, size, k=0, turn=0.0):
    """A cardboard box on its foot, taped along the top."""
    rot = euler(y=turn)
    c = np.asarray(at, float) + [0, size[1] / 2, 0]
    box(part, c, size, CARTON[k % 3], 0.008, 1, rot)
    box(part, c + [0, size[1] / 2, 0], (0.06, 0.004, size[2] * 0.99), TAPE, 0.001, 1, rot)
    box(part, c + rot @ [0, size[1] * 0.38, size[2] / 2], (0.06, size[1] * 0.22, 0.004), TAPE, 0.001, 1, rot)


def _load_inside(v):
    """Seen when the doors stand open: a boarded floor, slats along the walls and what is left of the morning's goods."""
    if v.far:
        return
    part = v.w("Interior")
    f, x, z0, z1 = LOAD_Y0 + 0.06, LOAD_X - 0.05, LOAD_Z0 + 0.04, LOAD_Z1 - 0.05
    mid, long = (z0 + z1) / 2, z1 - z0
    box(part, (0, f - 0.01, mid), (x * 2, 0.03, long), FLOORING, 0.004)
    box(part, (0, LOAD_Y1 - 0.035, mid), (x * 2, 0.02, long), CREAM, 0.004)
    prism(part, np.array([(-x, f), (x, f), (x, LOAD_Y1 - 0.04), (-x, LOAD_Y1 - 0.04)]), "z", z0 + 0.02, z0, CREAM_DARK)
    for s in (-1, 1):
        box(part, (s * x, (f + LOAD_Y1) / 2, mid), (0.012, LOAD_Y1 - f - 0.05, long), CREAM, 0.004)
        for y in (1.20, 1.60, 2.00, 2.40):
            box(part, (s * (x - 0.016), y, mid), (0.022, 0.09, long - 0.05), PLANK[2], 0.005)
    box(part, (0, LOAD_Y1 - 0.055, 1.2), (0.14, 0.024, 1.5), STRIP_LIGHT, 0.008, 1)
    for k, (cx, cz, w, h, d, turn) in enumerate([(-0.70, 0.0, 0.56, 0.44, 0.52, 2), (-0.72, 0.60, 0.52, 0.40, 0.50, -3), (-0.10, 0.05, 0.54, 0.50, 0.54, 1), (0.66, 0.0, 0.60, 0.42, 0.56, 0),
                                                 (0.70, 0.64, 0.50, 0.52, 0.50, 4), (-0.05, 0.68, 0.50, 0.36, 0.48, -6), (-0.72, 1.24, 0.46, 0.34, 0.46, 8), (0.72, 1.30, 0.44, 0.38, 0.52, -4)]):
        carton(part, (cx, f, cz), (w, h, d), k, turn)
    for k, (cx, y, cz, w, h, d, turn) in enumerate([(-0.70, 0.44, 0.02, 0.50, 0.40, 0.48, -5), (-0.10, 0.50, 0.06, 0.48, 0.38, 0.46, 7), (0.66, 0.42, 0.02, 0.52, 0.44, 0.50, -2), (-0.70, 0.84, 0.04, 0.44, 0.34, 0.42, 3), (0.68, 0.52, 0.64, 0.42, 0.32, 0.40, 9)]):
        carton(part, (cx, f + y, cz), (w, h, d), k + 1, turn)


def _load_chassis(v):
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    z, r = LOAD_Z1, s["radius"]
    v.mudguard("Body", s["rear"], r, 0.62, LOAD_X - 0.03, r + 0.065, 12, 168, TRIM)
    # Boards along the sides, and a dark beam at the back with lamps, plate and a step.
    for z0, z1 in ((LOAD_Z0 + 0.04, s["rear"] - 0.50), (s["rear"] + 0.50, z - 0.08)):
        box(half, (LOAD_X - 0.05, 0.62, (z0 + z1) / 2), (0.03, 0.26, z1 - z0), TRIM, 0.012, 1)
    beam = v.w("Trunk")
    box(beam, (0, 0.66, z - 0.06), (1.30, 0.20, 0.05), TRIM, 0.012, 1)
    v.plate("Trunk", 0.66, "SMP 344", "rear", 0.46, 0.105, z=z - 0.03)
    lamp_block(v, 0.86, 0.66, z - 0.055, [(0.055, AMBER), (0.060, STOP), (0.055, RED)], 0.24)
    box(v.h("LightsRear"), (0.64, 0.66, z - 0.045), (0.08, 0.10, 0.022), BACKUP, 0.008, 1)
    step = v.w("BumperR")
    box(step, (0, 0.42, z - 0.02), (1.86, 0.07, 0.24), TRIM, 0.02, 1 if v.far else 2)
    if v.far:
        return
    box(step, (0, 0.458, z - 0.02), (1.70, 0.012, 0.19), TREAD, 0.004)
    for x in (-0.44, 0.44):
        box(step, (x, 0.52, z - 0.12), (0.06, 0.18, 0.05), UNDER, 0.008)
    box(v.h("BumperR"), (0.80, 0.42, z + 0.098), (0.16, 0.04, 0.010), Look("c81d18", 0, 0.2), 0.004, 1)
    for zc in np.linspace(LOAD_Z0 + 0.2, z - 0.2, 8):  # bearers
        box(whole, (0, 0.755, zc), (LOAD_X * 2 - 0.12, 0.07, 0.06), UNDER, 0.008)
    box(half, (0.80, 0.26, s["rear"] + 0.47), (0.30, 0.30, 0.014), Look("101112", 0, 0.8), 0.004)  # mud flap
    box(whole, (0.66, 0.46, 0.20), (0.44, 0.30, 0.70), STEEL, 0.05, 2)  # tank
    tube(whole, [(-0.46, 0.40, -0.9), (-0.50, 0.38, 0.4), (-0.80, 0.36, 0.8), (-1.02, 0.36, 0.84)], 0.034, STEEL, 9)


_SUM = shifted(PACKHORSE["rings"][:7], SUM_DZ)
_SUM_WAIST, _SUM_RAIL = shifted(PACKHORSE["rings"][7:9], SUM_DZ)
for _ring in (*_SUM, _SUM_WAIST, _SUM_RAIL):  # the cab ends behind the driver
    _ring.zr = LOAD_Z0 + 0.03
SUMPTER = dict(
    id="box_van", name="Dunmarrow Sumpter", length=6.14, radius=0.345, rim=0.205, tyre=0.225, track=1.76, arch=0.405, arch_trim=0.05, wheel="steel", rim_look=Look("b7babb", 0.7, 0.42),
    front=-1.66 + SUM_DZ, rear=1.62, frame=(-2.70, 2.98, 0.72), frame_half=0.36, door_span=(-1.46 + SUM_DZ, -0.58 + SUM_DZ), hinge_hood=(0, 1.18, -1.95 + SUM_DZ), hinge_trunk=(0, 0.76, LOAD_Z1 - 0.06), hinge_door=(0.98, 0.8, -1.48 + SUM_DZ),
    origins={"GateL": (-LEAF_X, 1.0, LOAD_Z1), "GateR": (LEAF_X, 1.0, LOAD_Z1)},
    sculpt=[flare(-1.66 + SUM_DZ, 0.345, 0.405, 0.016)],
    crown_front=0.06, crown_rear=0.0, bulge=0.030, hull_floor=0.3, mesh=0.17, liner="77736c",
    hulls={"HullLoad": ((0, 1.76, 1.12), (2.16, 2.52, 3.90)), "HullPeak": ((0, 2.66, -1.42), (2.10, 0.70, 1.18))},
    rings=[*_SUM, *cabin(_SUM_WAIST, _SUM_RAIL, 0.110, 0.18, 0.05)],
    interior=dict(firewall=-1.75 + SUM_DZ, back=-0.86, half=0.86, dash_y=1.13, wheel_z=-1.004 + SUM_DZ, dash_z=-1.42 + SUM_DZ, rows=[-0.80 + SUM_DZ], hip=0.74, floor=0.42, seat_w=0.50, lean=10, seat="33302c", accent="6b4a2c", column=-36, bulkhead=(-0.86, 0.4, 2.0)),
    seat_x=0.46, draw=draw_sumpter)


# ================================================================= Brannoch Bracken, open off-roader

BR_COWL, BR_TAIL = -0.60, 1.62  # the cockpit, which is a hole in a flat deck
SCREEN = ((1.085, -0.700), (1.655, -0.500))  # foot and head of the windscreen: y, z
HOOP_Z = 0.44
RAIL_BLACK = Look("1e2021", 0.25, 0.42)
SPLASH = Look("c9bfa6", 0.0, 0.7)
WEBBING = Look("c8552a", 0.0, 0.8)


def _screen(v):
    """A windscreen of its own in a painted frame, as there is no roof to hold it."""
    whole, half, glass = v.w("Body"), v.h("Body"), v.w("Glass")
    (y0, z0), (y1, z1) = SCREEN
    up = np.array([0.0, y1 - y0, z1 - z0])
    long = np.linalg.norm(up)
    up /= long
    ahead = np.array([0.0, up[2], -up[1]])
    lean = euler(x=math.degrees(math.atan2(z1 - z0, y1 - y0)))
    mid = np.array([0.0, (y0 + y1) / 2, (z0 + z1) / 2])
    q = np.array([mid + [sx * 0.70, 0, 0] + up * sy * (long / 2 - 0.02) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    look = Look("0d1512", 0, 0.04, slot=GLASS)
    glass.add([q[[0, 2, 1]], q[[0, 3, 2]]], np.broadcast_to(ahead, (2, 3, 3)), look)
    q = q - ahead * 0.008
    glass.add([q[[0, 1, 2]], q[[0, 2, 3]]], np.broadcast_to(-ahead, (2, 3, 3)), look)
    seg = 1 if v.far else 2
    for t in (-1, 1):
        box(whole, mid + up * t * (long / 2 - 0.012), (1.50, 0.055, 0.045), RAIL_BLACK, 0.015, seg, lean)
    box(half, mid + [0.728, 0, 0], (0.050, long + 0.03, 0.045), RAIL_BLACK, 0.015, seg, lean)
    if v.far:
        return
    for x0, x1 in ((0.50, 0.06), (-0.04, -0.46)):  # wipers
        a, c = mid + ahead * 0.022 + up * (-long / 2 + 0.05), mid + ahead * 0.022 + up * (-long / 2 + 0.09)
        tube(whole, [a + [x0, 0, 0], c + [x1, 0, 0]], 0.006, TRIM, 5)
    box(whole, mid + up * (long / 2 - 0.09) - ahead * 0.05, (0.22, 0.06, 0.028), GLOSS, 0.013, 2)
    tube(whole, [mid + up * (long / 2 - 0.02) - ahead * 0.02, mid + up * (long / 2 - 0.08) - ahead * 0.05], 0.008, TRIM, 5)
    box(half, (0.735, y0 + 0.02, z0 + 0.02), (0.05, 0.07, 0.11), RAIL_BLACK, 0.012, 1)  # its hinges


def _hoop(v):
    """The roll bar: a hoop behind the front seats, stayed to the tail, with a cross-tube for the belts."""
    whole, half = v.w("Body"), v.h("Body")
    sides = 6 if v.far else 12
    side = [(0.735, 0.92, HOOP_Z), (0.728, 1.30, HOOP_Z), (0.700, 1.62, HOOP_Z), (0.660, 1.725, HOOP_Z), (0.575, 1.782, HOOP_Z), (0.45, 1.790, HOOP_Z), (0.0, 1.790, HOOP_Z)]
    tube(half, side, 0.032, RAIL_BLACK, sides)
    tube(half, [(0.672, 1.70, HOOP_Z + 0.01), (0.690, 1.50, 0.86), (0.715, 1.08, 1.50)], 0.026, RAIL_BLACK, sides)
    tube(half, [(0.716, 1.46, HOOP_Z), (0.0, 1.46, HOOP_Z)], 0.022, RAIL_BLACK, sides)
    if v.far:
        return
    box(half, (0.735, 1.085, HOOP_Z), (0.05, 0.03, 0.12), RAIL_BLACK, 0.008, 1)
    box(half, (0.715, 1.105, 1.50), (0.05, 0.03, 0.12), RAIL_BLACK, 0.008, 1, euler(x=28))
    tube(half, [(0.30, 1.790, HOOP_Z), (0.30, 1.72, HOOP_Z + 0.02), (0.30, 1.46, HOOP_Z)], 0.012, RAIL_BLACK, 6)
    for x in (0.22, 0.50):  # belts from the cross-tube to the seats
        box(half, (x, 1.36, HOOP_Z - 0.050), (0.045, 0.22, 0.008), WEBBING, 0.003, 1, euler(x=-20))
    for s in (-1, 1):  # padding over the heads
        tube(whole, [(s * 0.50, 1.790, HOOP_Z), (s * 0.14, 1.790, HOOP_Z)], 0.046, Look("2a2c2d", 0, 0.9), 12)


def draw_bracken(v):
    b = v.b
    whole, half = v.w("Body"), v.h("Body")
    z = v.s["length"] / 2
    edge, (far_u, far_v) = v.shell.v_at(8.0), v.shell.scale
    b.hole(resample(np.array([(-0.3, edge), (far_u + 0.3, edge), (far_u + 0.3, far_v + 0.3), (-0.3, far_v + 0.3)]), 0.07), "uv")
    split, front = 0.26, -0.58
    # Low doors with a dip where the elbow goes.
    b.panel("DoorL", rounded([(front, 0.66, 0.08), (split, 0.66, 0.10), (split, v.y(split, -0.02), 0.03), (front, v.y(front, -0.02), 0.03)], 0.07))
    b.panel("Hood", v.wrap([(-0.3, 5.45), (0.50, 5.45, 0.06), (0.60, 6.1, 0.08), (0.62, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", rounded([(-0.3, 0.66), (0.56, 0.66, 0.07), (0.56, 1.045, 0.05), (-0.3, 1.045)], 0.08), "rear", under=True)
    # Face: one wide oblong mouth of pale metal with the lamps inside it, a bar across, and the Brannoch mark in the middle.
    face = rounded([(-0.25, 0.735), (0.66, 0.735, 0.13), (0.66, 0.995, 0.13), (-0.25, 0.995)], 0.06)
    b.recess(face, "front", 0.035, SPLASH, TRIM)
    pos, _ = b.at((0.50, 0.865), "front")
    round_lamps(v, "Body", 0.50, 0.865, pos[2] + 0.02, 0.095)
    slats = rounded([(-0.25, 0.775), (0.33, 0.775, 0.03), (0.33, 0.955, 0.03), (-0.25, 0.955)], 0.05)
    b.recess(slats, "front", 0.06, BLACK, TRIM)
    v.bars("Body", slats, "front", [0.815, 0.865, 0.915], 0.044, 0.018, RAIL_BLACK)
    v.badge("Hood", (0, 1.035), "front", "kite", 0.045, SATIN, reverse=True)
    line(v, "LightsFront", [(0.715, 0.80), (0.735, 0.93)], "front", 0.034, AMBER, 0.004)
    bar = v.w("BumperF")
    box(bar, (0, 0.575, -z + 0.06), (1.36, 0.15, 0.12), RAIL_BLACK, 0.035, 1 if v.far else 3)
    v.plate("BumperF", 0.575, "BRK 58", "front", 0.42, 0.10, z=-z - 0.006)
    rear = v.w("BumperR")
    box(rear, (0, 0.575, z - 0.06), (1.44, 0.13, 0.10), RAIL_BLACK, 0.03, 1 if v.far else 3)
    lamp_block(v, 0.700, 0.86, z - 0.150, [(0.060, AMBER), (0.075, STOP), (0.050, RED)], 0.10)
    v.plate("BumperR", 0.462, "BRK 58", "rear", 0.42, 0.10, z=z - 0.03)  # below the spare wheel
    spare(v, (0.0, 1.055, z - 0.02), euler(y=90), "Trunk")
    v.handles([("DoorL", 0.14, 0.93)], size=0.14)
    for wheel in (v.s["front"], v.s["rear"]):  # wide guards of black plastic over the tyres
        v.mudguard("Body", wheel, v.s["radius"] + 0.03, 0.70, 0.915, 0.470, 8, 172, RAIL_BLACK, 0.030)
    _screen(v)
    _hoop(v)
    if v.far:
        return
    v.mirror(-0.50, v.y(-0.50, -0.04), (0.17, 0.15, 0.06), RAIL_BLACK, 0.12)
    # Pale band along the flank, with the name of the type where the door ends.
    b.strip(v.h("Body"), [(split + 0.05, 0.905), (0.78, 0.915)], "side", 0.05, SPLASH, 0.004)
    b.strip(v.h("DoorL"), [(front + 0.06, 0.900), (split - 0.22, 0.904)], "side", 0.05, SPLASH, 0.004)
    box(half, (0.855, 0.50, -0.04), (0.12, 0.045, 1.22), RAIL_BLACK, 0.018, 2)  # step tube between the wheels
    for z_ in (-0.45, 0.42):
        box(half, (0.80, 0.515, z_), (0.16, 0.03, 0.05), RAIL_BLACK, 0.008)
    # Guard with two lamps before the nose, and tow eyes painted red.
    tube(bar, [(-0.40, 0.62, -z + 0.03), (-0.40, 0.98, -z - 0.030), (-0.30, 1.03, -z - 0.035), (0.30, 1.03, -z - 0.035), (0.40, 0.98, -z - 0.030), (0.40, 0.62, -z + 0.03)], 0.022, RAIL_BLACK, 10)
    for x in (-0.20, 0.20):
        revolve(bar, [(0.001, 0.045), (0.05, 0.040), (0.072, 0.0), (0.072, -0.02)], RAIL_BLACK, "z", (x, 1.085, -z - 0.045), 16)
        revolve(v.w("LightsFront"), [(0.001, -0.026), (0.04, -0.024), (0.068, -0.018)], Look("e6edf5", 0.85, 0.10, HEAD), "z", (x, 1.085, -z - 0.045), 16)
        box(bar, (x, 1.035, -z - 0.040), (0.03, 0.05, 0.02), RAIL_BLACK, 0.005)
    red = Look("b3261a", 0.1, 0.5)
    for zc, part in ((-z - 0.02, bar), (z + 0.01, rear)):
        for x in (-0.50, 0.50):
            s_ = -1 if zc < 0 else 1
            tube(part, [(x, 0.60, zc - s_ * 0.03), (x, 0.60, zc + s_ * 0.035), (x, 0.54, zc + s_ * 0.035), (x, 0.54, zc - s_ * 0.03)], 0.012, red, 7)
    # The deck round the cockpit is covered with ribbed rubber behind the seats; a rolled tilt is strapped there.
    roll = [(-0.60, 1.165, BR_TAIL + 0.055), (0.60, 1.165, BR_TAIL + 0.055)]
    tube(whole, roll, 0.060, SPLASH, 12)
    for x in (-0.42, 0.0, 0.42):
        tube(whole, [np.array([x, 1.165, BR_TAIL + 0.055]) + 0.064 * np.array([0, math.cos(a), math.sin(a)]) for a in np.linspace(0, math.tau, 13)], 0.008, WEBBING, 5)
    exhaust(v, 0.50, 0.46, 0.028, both=False)


_BR_LOW = [(-1.9, 0.55), (-1.2, 0.49), (1.2, 0.49), (1.9, 0.56)]
_BR_TOP = [(-1.9, 0.985), (-1.55, 1.045), (-0.70, 1.080), (-0.35, 1.035), (0.10, 1.015), (0.44, 1.050), (0.80, 1.080), (1.9, 1.075)]


def _raised(keys, d):
    return [(z, y + d) for z, y in keys]


BRACKEN = dict(
    id="trail_car", name="Brannoch Bracken", length=3.86, radius=0.405, rim=0.205, tyre=0.265, track=1.54, arch=0.480, arch_power=2.3, wheel="five", rim_look=Look("c9c4b4", 0.2, 0.5), open=True,
    front=-1.24, rear=1.16, door_span=(-0.58, 0.26), hinge_hood=(0, 1.09, -0.76), hinge_trunk=(0, 0.66, 1.84), hinge_door=(0.80, 0.8, -0.59),
    crown_front=0.02, crown_rear=0.01, bulge=0.012, hull_floor=0.48, mesh=0.12, liner="9a9280",
    hulls={"HullHoop": ((0, 1.42, HOOP_Z), (1.44, 0.80, 0.12)), "HullScreen": ((0, 1.36, -0.60), (1.46, 0.60, 0.22)), "HullGuards": ((0, 0.72, 0), (1.80, 0.24, 3.80))},
    rings=[
        Ring(-1.70, 1.74, 0.70, _BR_LOW, 0.34, 3.6, 0.26, 4.2),
        Ring(-1.79, 1.80, 0.745, _raised(_BR_LOW, 0.03), 0.36, 3.4, 0.26, 4.2, r=0.03),
        Ring(-1.83, 1.83, 0.775, [(-1.9, 0.66), (0, 0.63), (1.9, 0.67)], 0.38, 3.2, 0.26, 4.2),
        Ring(-1.845, 1.845, 0.790, [(-1.9, 0.78), (0, 0.77), (1.9, 0.79)], 0.38, 3.2, 0.26, 4.2),
        Ring(-1.835, 1.845, 0.792, [(-1.9, 0.90), (-0.7, 0.93), (0, 0.90), (1.9, 0.93)], 0.38, 3.2, 0.26, 4.2),
        Ring(-1.80, 1.835, 0.785, _BR_TOP, 0.38, 3.2, 0.26, 4.2, cf=0.01, r=0.03),
        Ring(-1.70, 1.80, 0.760, _raised(_BR_TOP, 0.028), 0.38, 3.0, 0.26, 4.0, cf=0.01, r=0.03),
        *cabin(Ring(-0.80, 1.76, 0.735, _raised(_BR_TOP[2:], 0.034), 0.16, 4.2, 0.22, 4.2, r=0.02),
               Ring(BR_COWL, BR_TAIL, 0.692, _raised(_BR_TOP[2:], 0.036), 0.14, 4.6, 0.16, 4.6, r=0.02), 0.004, 0.03, 0.03),
    ],
    interior=dict(firewall=-0.86, back=1.60, half=0.66, dash_y=1.115, wheel_z=-0.275, dash_z=-0.66, rows=[0.0, 0.92], hip=0.76, floor=0.55, seat_w=0.47, seat_h=0.50, lean=14, seat="b9ab8c", accent="8c4a2c", dash="2a2c2d", card="8f8873", column=-28, low_back=True),
    seat_x=0.355, draw=draw_bracken)


# ================================================================= Dunmarrow Raker, refuse lorry

RK_Z0, RK_Z1, RK_Z2 = -1.24, 2.28, 3.66  # front of the body, where the tail joins it, the back of the tail
RK_X, RK_Y0, RK_Y1 = 1.15, 0.96, 3.04
MOUTH_X, SILL, BROW = 0.99, 1.04, 2.24  # half the opening at the back, its lower and its upper edge
PRESS = (2.30, 2.74)  # hinge of the plate that packs the load: y, z
LIFT = (1.06, 3.70)  # hinge of the comb that tips the bins
WORN = Look("6f7476", 0.75, 0.55)
SCRAPED = Look("50504c", 0.45, 0.72)
TOWN_CREAM = Look("ddd8c6", 0.0, 0.45)
KERB_GLASS = Look("0e1618", 0.0, 0.08)
AMBER_LENS = Look("ff9a1e", 0, 0.2)


def sheet(part, line, x0, x1, look):
    """A bent sheet across the vehicle along a line of (z, y), its face to the left of the way the line runs."""
    line = np.asarray(line, float)
    d = np.gradient(line, axis=0)
    n2 = np.stack([-d[:, 1], d[:, 0]], 1)
    n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
    p = np.stack([np.stack([np.full(len(line), x), line[:, 1], line[:, 0]], 1) for x in (x0, x1)], 1)
    n = np.repeat(np.stack([np.zeros(len(line)), n2[:, 1], n2[:, 0]], 1)[:, None], 2, 1)
    part.grid(p, n, look)


def stripes(part, x0, x1, y0, y1, z, wide=0.13):
    """Slanting red stripes on a pale ground, on a face that looks back."""
    box(part, ((x0 + x1) / 2, (y0 + y1) / 2, z), (x1 - x0, y1 - y0, 0.008), TOWN_CREAM, 0.002, 1)
    rise = x1 - x0
    y = y0
    while y + wide + rise < y1 + 0.001:
        prism(part, np.array([(x0, y), (x1, y + rise), (x1, y + rise + wide), (x0, y + wide)]), "z", z + 0.004, z + 0.007, HAZARD)
        y += wide * 2


def draw_raker(v):
    b = v.b
    b.window(v.screen(1.70, 7.06, 7.95, 0.07), "uv", frit=0.045)
    split, front = -2.56, -3.62
    b.panel("DoorL", rounded([(front, 0.46, 0.05), (split, 0.46, 0.05), (split, v.y(split, 1.02), 0.06), (*v.zy(2.02, 8.04), 0.10), (*v.zy(1.97, 6.98), 0.05), (front - 0.01, 1.05, 0.10)], 0.09))
    b.window(v.glass([(2.09, 7.05, 0.03), (("z", split - 0.10), 7.05, 0.05), (("z", split - 0.10), 7.90, 0.07), (2.09, 7.90, 0.10)]), "uv", node="DoorL")
    b.window(v.glass([(("z", split + 0.12), 7.05, 0.05), (("z", RK_Z0 - 0.30), 7.05, 0.05), (("z", RK_Z0 - 0.30), 7.90, 0.07), (("z", split + 0.12), 7.90, 0.07)]), "uv")
    # The kerb is seen through the foot of the door.
    b.tint(rounded([(front + 0.16, 0.72, 0.05), (split - 0.12, 0.72, 0.05), (split - 0.12, 1.22, 0.05), (front + 0.12, 1.22, 0.06)], 0.07), "side", KERB_GLASS)
    b.panel("Hood", rounded([(-0.3, 0.84), (0.98, 0.84, 0.06), (0.94, 1.36, 0.08), (-0.3, 1.36)], 0.10), "front", under=True)
    # Face: a rake lying on its back. A pale beam from lamp to lamp, and tines that hang from it, longest in the middle.
    b.tint(rounded([(-0.25, 1.12), (0.90, 1.12, 0.03), (0.90, 1.24, 0.03), (-0.25, 1.24)], 0.08), "front", TOWN_CREAM)
    for k, x in enumerate((0.0, 0.15, 0.30, 0.45, 0.60)):
        foot = 0.88 + 0.022 * k
        b.recess(rounded([(x - 0.036, foot, 0.012), (x + 0.036, foot, 0.012), (x + 0.036, 1.08, 0.012), (x - 0.036, 1.08, 0.012)], 0.05), "front", 0.045, BLACK, SATIN)
    v.badge("Hood", (0, 1.30), "front", "bars", 0.048, SATIN, reverse=True)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.74, 0.04), (1.05, 0.80, 0.05), (-0.3, 0.80)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.56, 0.04), (-0.3, 0.56)], 0.09), "front", TRIM)
    head = rounded([(0.72, 0.585, 0.04), (1.20, 0.605, 0.05), (1.24, 0.745, 0.04), (0.72, 0.755, 0.04)], 0.06)
    pocket(v, "BumperF", head, "front", 0.07, GLOSS)
    for x, r in ((0.815, 0.062), (0.980, 0.054)):
        v.projector("LightsFront", (x, 0.672), "front", r, 0.030)
    line(v, "LightsFront", [(1.10, 0.630), (1.115, 0.725)], "front", 0.045, AMBER, -0.014)
    line(v, "LightsFront", [(0.74, 0.600), (1.04, 0.608)], "front", 0.014, WHITE_LAMP, -0.012)
    v.plate("BumperF", 0.665, "RKR 205", "front")
    v.handles([("DoorL", split - 0.14, 1.34)])
    v.mirror(-3.42, v.y(-3.42, 0.42), (0.18, 0.46, 0.12), TRIM, 0.14)
    v.wipers()
    if not v.far:
        for town in ("PORT MAREN", "SKELMAR"):  # see VehicleModel.build
            for reverse, door in ((True, "DoorR"), (False, "DoorL")):
                word = Part()
                b.text(word, town, ((front + split) / 2, 0.585), 0.072, "side", TOWN_CREAM, reverse=reverse)
                v.signs[door if town == "PORT MAREN" else door + "_Skelmar"] = Part().merge(word, mirror=not reverse)
    for x in (0.62,):
        amber_lamp(v, (x, 2.745, -2.70))
    _raker_body(v)
    _raker_tail(v)
    _raker_chassis(v)


def amber_lamp(v, at):
    """A round flashing lamp on a foot. Left and right take turns."""
    for s, channel in ((-1, BEACON_A), (1, BEACON_B)):
        c = (s * at[0], at[1], at[2])
        revolve(v.w("Body"), [(0.085, -0.09), (0.085, -0.03), (0.070, -0.02), (0.001, -0.02)], TRIM, "y", c, 8 if v.far else 16)
        revolve(v.w("Body"), [(0.066, -0.02), (0.066, 0.05), (0.050, 0.075), (0.001, 0.080)], Look(AMBER_LENS.colour, 0, 0.2, channel), "y", c, 8 if v.far else 16)


def _raker_body(v):
    """The box the load is pressed into: bulging walls held by hoops."""
    whole, half = v.w("Body"), v.h("Body")
    mid = (RK_Z0 + RK_Z1) / 2
    wall = rounded([(0.0, RK_Y0), (1.00, RK_Y0, 0.05), (RK_X - 0.03, 1.22, 0.30), (RK_X - 0.03, 2.62, 0.45), (0.90, RK_Y1, 0.16), (0.0, RK_Y1)], 0.4 if v.far else 0.10)
    line_ = wall[np.argmin(np.hypot(*(wall - [0.0, RK_Y0]).T)):]
    line_ = np.concatenate([line_, [[0.0, RK_Y1]]]) if line_[-1, 0] > 0.01 else line_
    d = np.gradient(line_, axis=0)
    n2 = np.stack([d[:, 1], -d[:, 0]], 1)
    n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
    p = np.stack([np.stack([line_[:, 0], line_[:, 1], np.full(len(line_), z)], 1) for z in (RK_Z0, RK_Z1)], 1)
    half.grid(p, np.repeat(np.stack([n2[:, 0], n2[:, 1], np.zeros(len(line_))], 1)[:, None], 2, 1), PAINT_LOOK)
    full = np.concatenate([line_, line_[::-1] * [-1, 1]])
    prism(whole, full, "z", RK_Z0 + 0.02, RK_Z0, PAINT_LOOK)
    prism(whole, full, "z", RK_Z1 - 0.02, RK_Z1, PAINT_LOOK)
    for z in () if v.far else (RK_Z0 + 0.05, -0.42, 1.42, RK_Z1 - 0.05):
        out = np.stack([n2[:, 0], n2[:, 1], np.zeros(len(line_))], 1)
        at = np.stack([line_[:, 0], line_[:, 1], np.full(len(line_), z)], 1)
        rib = [at + out * lift_ + [0, 0, dz] for lift_, dz in ((0.0, -0.045), (0.024, -0.038), (0.024, 0.038), (0.0, 0.045))]
        for k, facing_ in enumerate((np.array([0, 0, -1.0]), out, np.array([0, 0, 1.0]))):
            half.grid(np.stack([rib[k], rib[k + 1]], 1), np.repeat(np.broadcast_to(facing_, out.shape)[:, None], 2, 1), PAINT_LOOK)
    if v.far:
        box(half, (RK_X - 0.02, 1.92, mid), (0.012, 0.52, 1.7), TOWN_CREAM, 0.003)
        return
    # A pale board between the middle hoops, with the promise of the town on it.
    box(half, (RK_X - 0.018, 1.92, 0.50), (0.022, 0.62, 1.66), TOWN_CREAM, 0.008, 1)
    for facing in ("left", "right"):
        x = (RK_X - 0.005) * (-1 if facing == "left" else 1)
        v.letters("Body", "CLEANSING", (x, 2.03, 0.50), 0.175, facing, PAINT_LOOK, 1.15)
        v.letters("Body", "CLEAR STREETS BY NOON", (x, 1.77, 0.50), 0.066, facing, PAINT_LOOK, 1.15)
    for z in (-0.95, 0.5, 1.9):  # marker lamps along the sill
        box(v.h("LightsFront"), (1.03, 1.00, z), (0.014, 0.032, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)
    for z in (-0.6, 0.3, 1.2):
        box(whole, (0, RK_Y1 + 0.004, z), (1.4, 0.02, 0.05), PAINT_LOOK, 0.006)
    # Rungs up the front corner on the left, and a pipe that stands behind the cab.
    for y in np.arange(1.35, 2.75, 0.30):
        tube(whole, [(-0.98, y, RK_Z0), (-0.98, y, RK_Z0 - 0.06), (-0.66, y, RK_Z0 - 0.06), (-0.66, y, RK_Z0)], 0.010, SATIN, 6)
    tube(whole, [(0.92, 0.95, RK_Z0 - 0.04), (0.92, 2.60, RK_Z0 - 0.04)], 0.045, STEEL, 12)


def _raker_tail(v):
    """The hopper at the back: two cheeks with a trough between them, a plate that packs, a comb that lifts bins and steps to ride on."""
    whole, half = v.w("Body"), v.h("Body")
    z0, z = RK_Z1, RK_Z2
    cheek = rounded([(z0, 0.98), (2.62, 0.66, 0.10), (3.42, 0.66, 0.12), (z, 0.96, 0.06), (z, 2.30, 0.20), (2.98, RK_Y1 + 0.02, 0.22), (z0, RK_Y1 + 0.02)], 0.4 if v.far else 0.10)
    prism(half, cheek, "x", MOUTH_X, RK_X, PAINT_LOOK)
    brow = rounded([(z0, RK_Y1 + 0.02), (2.98, RK_Y1 + 0.02, 0.22), (z, 2.30, 0.20), (z, BROW)], 0.5 if v.far else 0.08)
    sheet(whole, brow, -MOUTH_X, MOUTH_X, PAINT_LOOK)
    sheet(whole, (brow - [0.03, 0.03])[::-1], -MOUTH_X, MOUTH_X, SCRAPED)
    box(whole, (0, BROW + 0.03, z - 0.02), (MOUTH_X * 2, 0.09, 0.05), PAINT_LOOK, 0.012, 1)
    trough = np.array([(z, SILL), (3.52, 0.86), (3.28, 0.76), (2.96, 0.76), (2.70, 0.90), (2.50, 1.20), (2.42, 1.60), (2.42, 3.0)])
    sheet(whole, trough, -MOUTH_X, MOUTH_X, WORN)
    sheet(whole, (trough - [0.0, 0.03])[::-1], -MOUTH_X, MOUTH_X, UNDER)
    box(whole, (0, SILL - 0.02, z - 0.01), (MOUTH_X * 2, 0.07, 0.07), SATIN, 0.02, 1 if v.far else 2)
    if v.far:
        box(half, (1.07, 1.65, z + 0.004), (0.15, 1.2, 0.008), HAZARD, 0.002)
    else:
        stripes(half, MOUTH_X + 0.006, RK_X - 0.006, 1.06, 2.26, z + 0.004)
        for s in (-1, 1):  # rams that hold the tail shut
            tube(whole, [(s * 1.165, 1.42, z0 - 0.18), (s * 1.165, 2.30, 2.86)], 0.030, TRIM, 9)
            tube(whole, [(s * 1.165, 2.05, 2.66), (s * 1.165, 2.62, 3.06)], 0.018, CHROME, 9)
        box(half, (RK_X + 0.012, 1.42, 3.36), (0.05, 0.26, 0.17), TRIM, 0.012, 1)  # the levers
        for k, look in enumerate((Look("2f7a3c", 0, 0.4), Look("b3261a", 0, 0.4))):
            revolve(half, [(0.026, 0.0), (0.026, 0.012), (0.001, 0.016)], look, "x", (RK_X + 0.037, 1.49 - k * 0.12, 3.36), 12)
        box(v.h("LightsRear"), (0.78, 2.42, z - 0.052), (0.16, 0.05, 0.03), RED, 0.010, 1, euler(x=-20))
    amber_lamp(v, (0.86, 3.13, 2.52))
    # The packing plate, bent like a cupped hand.
    y, zc = PRESS
    plate = np.array([(zc, y), (zc + 0.02, y - 0.45), (zc + 0.08, y - 0.80), (zc + 0.20, y - 1.05)])
    press = v.w("Hopper")
    sheet(press, plate, -MOUTH_X + 0.03, MOUTH_X - 0.03, SCRAPED)
    sheet(press, (plate - [0.03, 0.0])[::-1], -MOUTH_X + 0.03, MOUTH_X - 0.03, SCRAPED)
    box(press, (0, y - 1.05, zc + 0.19), (MOUTH_X * 2 - 0.06, 0.05, 0.07), YELLOW, 0.012, 1)
    tube(press, [(-MOUTH_X + 0.01, y, zc), (MOUTH_X - 0.01, y, zc)], 0.045, WORN, 8 if v.far else 14)
    if not v.far:
        for x in (-0.55, 0.0, 0.55):
            box(press, (x, y - 0.42, zc + 0.035), (0.05, 0.78, 0.05), WORN, 0.01, 1, euler(x=-3))
    # The comb.
    y, zc = LIFT
    comb = v.w("Lift")
    tube(comb, [(-0.62, y, zc), (0.62, y, zc)], 0.030, WORN, 6 if v.far else 12)
    box(comb, (0, y - 0.13, zc + 0.025), (1.10, 0.07, 0.035), YELLOW, 0.010, 1)
    for x in (-0.42, 0.42):
        box(comb, (x, y - 0.07, zc + 0.012), (0.06, 0.17, 0.035), WORN, 0.008, 1)
    if not v.far:
        for x in np.linspace(-0.50, 0.50, 11):
            box(comb, (x, y - 0.085, zc + 0.045), (0.035, 0.07, 0.020), YELLOW, 0.005, 1, euler(x=14))
    # A step at each corner with a rail to hold on to.
    step = v.h("BumperR")
    box(step, (0.92, 0.425, z + 0.19), (0.44, 0.045, 0.38), TRIM, 0.012, 1)
    if not v.far:
        box(step, (0.92, 0.451, z + 0.19), (0.41, 0.010, 0.35), TREAD, 0.003)
        box(step, (0.92, 0.425, z + 0.384), (0.42, 0.035, 0.008), HAZARD, 0.002, 1)
        for x in (0.74, 1.10):
            tube(step, [(x, 0.42, z + 0.25), (x, 0.44, z - 0.02), (x, 0.70, z - 0.12)], 0.018, UNDER, 7)
        tube(half, [(1.07, 1.18, z), (1.07, 1.20, z + 0.075), (1.07, 2.02, z + 0.075), (1.07, 2.04, z)], 0.015, YELLOW, 8)
        tube(half, [(MOUTH_X, 1.86, 3.37), (0.72, 1.86, 3.31), (0.72, 1.42, 3.31), (MOUTH_X, 1.42, 3.37)], 0.016, YELLOW, 8)  # for the hand of whoever rides
        tube(half, [(0.70, SILL + 0.0, z), (0.70, SILL + 0.09, z + 0.03), (0.94, SILL + 0.09, z + 0.03), (0.94, SILL, z)], 0.013, YELLOW, 8)


def _raker_chassis(v):
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    z, r, w = RK_Z2, s["radius"], s["tyre"]
    inner = Part()  # twin tyres, see the Stevedore
    revolve(inner, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.36), (r, w * 0.36), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("17181a", 0, 0.86), sides=14 if v.far else 28)
    half.merge(inner, matrix=(np.eye(3), (s["track"] / 2 - w - 0.035, r, s["rear"])))
    v.mudguard("Body", s["rear"], r, 0.56, 1.12, r + 0.055, 12, 168, TRIM)
    beam = v.w("Trunk")  # lamps and plate under the tail
    box(beam, (0, 0.74, z - 0.10), (1.30, 0.20, 0.06), BOX_DARK, 0.015)
    lamp_block(v, 0.50, 0.74, z - 0.075, [(0.055, AMBER), (0.060, STOP), (0.055, RED)], 0.22)
    box(v.h("LightsRear"), (0.32, 0.74, z - 0.066), (0.09, 0.10, 0.022), BACKUP, 0.008, 1)
    v.plate("Trunk", 0.585, "RKR 205", "rear", 0.46, 0.105, z=z - 0.085)
    if v.far:
        box(half, (1.09, 0.66, -0.05), (0.04, 0.34, 2.2), TRIM, 0.01)
        return
    for zc in np.linspace(RK_Z0 + 0.2, RK_Z1 - 0.1, 7):  # bearers under the floor
        box(whole, (0, 0.925, zc), (1.96, 0.07, 0.07), UNDER, 0.01)
    box(half, (0.845, 0.32, s["rear"] + 0.60), (0.55, 0.42, 0.016), Look("101112", 0, 0.8), 0.004)
    for y in (0.52, 0.76):  # side guards
        box(half, (1.085, y, 0.10), (0.03, 0.11, 2.30), ALLOY, 0.010, 1)
    for zc in (-0.85, 0.10, 1.05):
        box(half, (1.05, 0.74, zc), (0.05, 0.44, 0.06), UNDER, 0.01)
    box(whole, (0.74, 0.66, -0.35), (0.52, 0.44, 0.95), STEEL, 0.05, 2)  # tank
    box(whole, (-0.76, 0.66, -0.55), (0.46, 0.44, 0.60), TRIM, 0.03, 1)  # batteries
    tube(half, [(0.95, 0.98, RK_Z0 + 0.1), (0.95, 0.985, 1.6)], 0.018, TRIM, 6)


_RK_W = 1.125
RAKER = dict(
    id="refuse_lorry", name="Dunmarrow Raker", length=8.0, radius=0.46, rim=0.275, tyre=0.255, track=1.96, arch=0.555, arch_trim=0.05, wheel="steel", rim_look=Look("d9d6cc", 0.3, 0.4),
    front=-1.98, rear=1.90, frame=(-3.75, 3.30, 0.90), door_span=(-3.62, -2.56), hinge_hood=(0, 1.36, -3.95), hinge_trunk=(0, 0.84, RK_Z2 - 0.10), hinge_door=(1.13, 1.0, -3.63),
    origins={"Hopper": (0, *PRESS), "Lift": (0, *LIFT)},
    sculpt=[], crown_front=0.02, crown_rear=0.0, bulge=0.020, hull_floor=0.40, mesh=0.17, liner="6f6c66",
    hulls={"HullLoad": ((0, 2.00, 0.52), (2.30, 2.10, 3.52)), "HullTail": np.array([(x, y, z) for x in (-1.15, 1.15) for z, y in ((2.28, 0.98), (2.62, 0.66), (3.42, 0.66), (3.70, 0.96), (3.68, 2.32), (2.98, 3.06), (2.28, 3.06))]),
           "HullStep": ((0, 0.43, 3.84), (2.26, 0.10, 0.34))},
    rings=[
        Ring(-3.88, -1.34, _RK_W - 0.085, [(-4.0, 0.36), (-2.6, 0.38), (-1.3, 0.44)], 0.40, 3.0, 0.14, 4.0),
        Ring(-3.95, -1.30, _RK_W - 0.03, [(-4.0, 0.39), (-2.6, 0.41), (-1.3, 0.47)], 0.42, 3.0, 0.12, 4.0, r=0.03),
        Ring(-3.985, -1.28, _RK_W - 0.006, [(-4.0, 0.54), (-1.3, 0.62)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.99, -1.27, _RK_W, [(-4.0, 0.76), (-1.3, 0.84)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.98, -1.27, _RK_W, [(-4.0, 1.00), (-1.3, 1.08)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.96, -1.27, _RK_W - 0.005, [(-4.0, 1.24), (-1.3, 1.28)], 0.44, 3.0, 0.12, 4.0, r=0.03),
        Ring(-3.945, -1.27, _RK_W - 0.010, [(-4.0, 1.36), (-1.3, 1.40)], 0.44, 3.0, 0.12, 4.0),
        *cabin(Ring(-3.925, -1.27, _RK_W - 0.020, [(-4.0, 1.44), (-1.3, 1.48)], 0.44, 3.0, 0.12, 4.0, cf=0.02, r=0.03),
               Ring(-3.70, -1.29, _RK_W - 0.105, [(-4.0, 2.56), (-3.0, 2.62), (-1.3, 2.62)], 0.36, 3.0, 0.14, 4.0, cf=0.02, r=0.07), 0.10, 0.14, 0.10),
    ],
    interior=dict(firewall=-3.66, back=-1.40, half=0.98, dash_y=1.44, wheel_z=-3.02, dash_z=-3.40, rows=[-2.78], hip=1.08, floor=0.72, seat_w=0.54, lean=10, seat="2b3236", accent="3f5a4c", column=-42, bulkhead=(-1.40, 0.72, 2.62)),
    seat_x=0.60, draw=draw_raker)


# ================================================================= Quillan Cockle, three-wheeled cart

CK_Z0, CK_Z1, CK_X, CK_FLOOR, CK_TOP = 0.32, 1.46, 0.63, 0.53, 0.86  # the bed
CK_NOSE = [(-1.5, 0.66), (-1.2, 0.78), (-0.8, 0.93), (-0.4, 1.0), (0.4, 1.0)]
CK_GLASS = [(-1.5, 0.78), (-1.1, 0.88), (-0.8, 0.96), (-0.4, 1.0), (0.4, 1.0)]
ROPE = Look("b49a68", 0.0, 0.95)
LEMON, LEAF = Look("d9b52a", 0, 0.55), Look("3e5e2c", 0, 0.8)
ORANGE = Look("cf6a1e", 0, 0.6)


def crate(part, at, size, fruit, far=False, turn=0.0):
    """A slatted box of fruit."""
    x, y, z = at
    w, h, d = size
    rot = euler(y=turn)

    def on(px, py, pz):
        return np.array(at) + rot @ [px, py, pz]
    box(part, on(0, 0.012, 0), (w, 0.02, d), PLANK[1], 0.003, 1, rot)
    rows = (h * 0.5,) if far else (h * 0.27, h * 0.80)
    for py in rows:
        tall = h if far else h * 0.40
        for s in (-1, 1):
            box(part, on(s * (w / 2 - 0.006), py, 0), (0.012, tall, d), PLANK[2], 0.003, 1, rot)
            box(part, on(0, py, s * (d / 2 - 0.006)), (w, tall, 0.012), PLANK[0], 0.003, 1, rot)
    if far:
        box(part, on(0, h * 0.9, 0), (w * 0.9, h * 0.3, d * 0.9), fruit, 0.02, 1, rot)
        return
    for sx in (-1, 1):
        for sz in (-1, 1):
            box(part, on(sx * (w / 2 - 0.022), h * 0.52, sz * (d / 2 - 0.022)), (0.022, h * 1.02, 0.022), PLANK[3], 0.003, 1, rot)
    rng = np.random.default_rng(int(abs(x * 100) + abs(z * 1000)))
    r = 0.040
    for px in np.arange(-w / 2 + 0.055, w / 2 - 0.04, 0.076):
        for pz in np.arange(-d / 2 + 0.055, d / 2 - 0.04, 0.076):
            c = on(px + rng.uniform(-0.008, 0.008), h * 0.82 + rng.uniform(-0.010, 0.022), pz + rng.uniform(-0.008, 0.008))
            revolve(part, [(0.001, r), (r * 0.75, r * 0.62), (r, 0.0), (r * 0.8, -r * 0.6)], fruit, "y", c, 7)
    for _ in range(3):
        box(part, on(rng.uniform(-0.3, 0.3) * w, h * 0.98, rng.uniform(-0.3, 0.3) * d), (0.07, 0.006, 0.035), LEAF, 0.002, 1, euler(y=rng.uniform(0, 180), x=15))


def draw_cockle(v):
    b = v.b
    whole, half = v.w("Body"), v.h("Body")
    s = v.s
    b.window(v.screen(1.62, 7.10, 7.92, 0.06), "uv", frit=0.03)
    b.window(v.screen(4.36, 7.16, 7.84, 0.06, rear=True), "uv", frit=0.03)
    split, front = 0.10, -0.68
    b.panel("DoorL", rounded([(front, 0.40, 0.05), (split, 0.37, 0.06), (split, v.y(split, 1.02), 0.05), (*v.zy(1.92, 8.02), 0.08), (*v.zy(1.90, 6.98), 0.04), (front - 0.01, 0.70, 0.08)], 0.06))
    b.window(v.glass([(1.99, 7.09, 0.03), (("z", split - 0.06), 7.09, 0.04), (("z", split - 0.06), 7.88, 0.06), (1.99, 7.88, 0.08)]), "uv", node="DoorL")
    b.panel("Hood", rounded([(-0.3, 0.66), (0.20, 0.66, 0.05), (0.27, 0.93, 0.06), (-0.3, 0.93)], 0.05), "front", under=True)
    # Face: a shell that is a little open. Ribs fan out from the foot of the nose, with a round lamp on either side.
    for a in (0, 14, 28, 42):
        t = math.radians(a)
        foot, tip = np.array([math.sin(t) * 0.07, 0.690 + 0.03 * math.cos(t)]), np.array([math.sin(t) * 0.235, 0.690 + 0.205 * math.cos(t)])
        line(v, "Hood", [foot, tip], "front", 0.014, IVORY, 0.0, 0.010)
    z = b.at((0.34, 0.70), "front")[0][2]
    round_lamps(v, "Body", 0.345, 0.70, z - 0.005, 0.080)
    b.tint(rounded([(-0.3, 0.30), (0.60, 0.30), (0.60, 0.50, 0.03), (-0.3, 0.50)], 0.05), "front", IVORY)
    b.tint(rounded([(-1.6, 0.20), (0.4, 0.20), (0.4, 0.50), (-1.6, 0.50)], 0.08), "side", IVORY)
    line(v, "LightsFront", [(0.44, 0.555), (0.50, 0.560)], "front", 0.034, AMBER, 0.004)
    bar = v.w("BumperF")
    nose = -s["length"] / 2
    tube(bar, [(-0.36, 0.42, nose + 0.17), (-0.22, 0.42, nose + 0.05), (0.0, 0.42, nose + 0.02), (0.22, 0.42, nose + 0.05), (0.36, 0.42, nose + 0.17)], 0.022, CHROME, 7 if v.far else 12)
    v.plate("BumperF", 0.555, "CKL 73", "front", 0.34, 0.085, z=b.at((0.0, 0.555), "front")[0][2] - 0.012)
    v.handles([("DoorL", split - 0.09, 0.86)], chrome=True, size=0.12)
    v.wipers()
    if not v.far:
        v.mirror(-0.62, v.y(-0.62, 0.10), (0.12, 0.13, 0.05), CHROME, 0.10)
    # What holds the front wheel, and its guard under the nose.
    zf, r = s["front"], s["radius"]
    v.mudguard("Body", zf, r, 0.0, 0.10, r + 0.045, 5, 175, TRIM)
    box(whole, (0, 0.60, zf), (0.16, 0.12, 0.16), UNDER, 0.02, 1)
    if not v.far:
        box(whole, (0, 0.395, -0.35), (0.90, 0.03, 0.95), UNDER, 0.01)  # the floor from below
    _cockle_bed(v)


def _cockle_bed(v):
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    long, mid = CK_Z1 - CK_Z0, (CK_Z0 + CK_Z1) / 2
    tall = CK_TOP - CK_FLOOR
    if v.far:
        box(whole, (0, CK_FLOOR, mid), (CK_X * 2, 0.04, long), PLANK[1], 0.004)
    else:
        n = 9
        for k in range(n):
            w = CK_X * 2 / n
            box(whole, (-CK_X + w * (k + 0.5), CK_FLOOR, mid), (w - 0.006, 0.026, long), PLANK[k * 3 % 4], 0.004)
        for z in np.linspace(CK_Z0 + 0.08, CK_Z1 - 0.08, 4):
            box(whole, (0, CK_FLOOR - 0.045, z), (CK_X * 2 - 0.04, 0.05, 0.05), UNDER, 0.006)
    for x in (CK_X - 0.012,):  # pressed sides with a rolled edge
        box(half, (x, (CK_FLOOR + CK_TOP) / 2, mid), (0.022, tall, long), PAINT_LOOK, 0.008, 1)
        tube(half, [(x, CK_TOP, CK_Z0), (x, CK_TOP, CK_Z1)], 0.016, IVORY, 6 if v.far else 9)
    box(whole, (0, (CK_FLOOR + CK_TOP) / 2 + 0.05, CK_Z0 + 0.012), (CK_X * 2 - 0.02, tall + 0.10, 0.022), PAINT_LOOK, 0.008, 1)
    gate = v.w("Trunk")
    box(gate, (0, (CK_FLOOR + CK_TOP) / 2, CK_Z1 - 0.012), (CK_X * 2 - 0.06, tall, 0.022), PAINT_LOOK, 0.008, 1)
    tube(gate, [(-CK_X + 0.03, CK_TOP, CK_Z1 - 0.012), (CK_X - 0.03, CK_TOP, CK_Z1 - 0.012)], 0.016, IVORY, 6 if v.far else 9)
    if not v.far:
        for z in (0.58, 0.89, 1.20):
            box(half, (CK_X + 0.002, (CK_FLOOR + CK_TOP) / 2, z), (0.018, tall - 0.08, 0.07), PAINT_LOOK, 0.008, 1)
        for x in (-0.36, 0.0, 0.36):
            box(gate, (x, (CK_FLOOR + CK_TOP) / 2, CK_Z1 + 0.002), (0.07, tall - 0.08, 0.018), PAINT_LOOK, 0.008, 1)
        for x in (-CK_X + 0.05, CK_X - 0.05):
            box(gate, (x, CK_TOP - 0.06, CK_Z1 + 0.004), (0.05, 0.05, 0.022), SATIN, 0.006, 1)
        # A hoop behind the cab to lash things to.
        tube(whole, [(-0.56, 0.60, CK_Z0 + 0.03), (-0.56, 1.36, CK_Z0 + 0.03), (-0.48, 1.44, CK_Z0 + 0.03), (0.48, 1.44, CK_Z0 + 0.03), (0.56, 1.36, CK_Z0 + 0.03), (0.56, 0.60, CK_Z0 + 0.03)], 0.014, SATIN, 8)
    y = CK_FLOOR + 0.014
    crate(whole, (-0.33, y, 0.62), (0.50, 0.24, 0.36), LEMON, v.far, 2)
    crate(whole, (0.29, y, 0.60), (0.50, 0.24, 0.36), ORANGE, v.far, -3)
    crate(whole, (-0.31, y, 1.03), (0.50, 0.24, 0.36), ORANGE, v.far, -2)
    crate(whole, (-0.30, y + 0.245, 0.66), (0.50, 0.24, 0.36), LEMON, v.far, 5)
    if not v.far:  # a tarpaulin rolled up, and a rope
        tube(whole, [(0.10, y + 0.075, 1.02), (0.56, y + 0.075, 1.10)], 0.075, CANVAS, 12)
        for x in (0.20, 0.46):
            tube(whole, [np.array([x, y + 0.075, 1.02 + (x - 0.10) * 0.17]) + 0.079 * np.array([0, math.cos(a), math.sin(a)]) for a in np.linspace(0, math.tau, 11)], 0.006, ROPE, 5)
        tube(whole, [np.array([0.36, y + 0.022 + k * 0.004, 1.30]) + 0.085 * np.array([math.cos(a), 0, math.sin(a) * 0.8]) for k, a in enumerate(np.linspace(0, math.tau * 2.6, 40))], 0.011, ROPE, 5)
    # Under the bed: guards, lamps on a rail, the plate, an engine the size of a bucket.
    r = s["radius"]
    v.mudguard("Body", s["rear"], r, 0.455, 0.625, r + 0.040, 25, 172, TRIM)
    z = CK_Z1
    box(whole, (0, 0.44, z - 0.05), (1.16, 0.085, 0.035), TRIM, 0.01, 1)
    lamp_block(v, 0.49, 0.44, z - 0.035, [(0.030, AMBER), (0.034, STOP), (0.030, RED)], 0.12)
    box(v.h("LightsRear"), (0.385, 0.44, z - 0.028), (0.05, 0.05, 0.016), BACKUP, 0.006, 1)
    v.plate("Body", 0.44, "CKL 73", "rear", 0.34, 0.085, z=z - 0.028)
    box(v.w("BumperR"), (0, 0.34, z - 0.06), (0.90, 0.05, 0.04), TRIM, 0.012, 1)
    if not v.far:
        box(whole, (0, 0.33, 0.66), (0.36, 0.24, 0.34), STEEL, 0.05, 2)
        exhaust(v, 0.30, 0.27, 0.018, both=False)


CK_LOW = [(-1.45, 0.385), (-1.12, 0.40), (-0.72, 0.30), (0.30, 0.28)]


def _ck(d):
    return [(z, y + d) for z, y in CK_LOW]


COCKLE = dict(
    id="delivery_cart", name="Quillan Cockle", length=2.92, radius=0.235, rim=0.130, tyre=0.130, track=1.08, arch=0.29, wheel="cap", rim_look=Look("e6dfca", 0.0, 0.4), single_front=True,
    front=-1.10, rear=0.98, frame=(-0.75, 1.42, 0.46), frame_half=0.24, door_span=(-0.68, 0.10), hinge_hood=(0, 0.93, -1.40), hinge_trunk=(0, CK_FLOOR, CK_Z1 - 0.012), hinge_door=(0.60, 0.6, -0.69),
    sculpt=[], crown_front=0.05, crown_rear=0.0, bulge=0.014, hull_floor=0.32, mesh=0.085, liner="8b8468",
    hulls={"HullLoad": ((0, 0.62, 0.89), (1.30, 0.50, 1.16)), "HullCrate": ((-0.02, 0.95, 0.64), (1.06, 0.20, 0.44))},
    rings=[
        Ring(-1.30, 0.20, 0.53, _ck(0.0), 0.40, 2.3, 0.10, 4.0, taper=CK_NOSE),
        Ring(-1.385, 0.24, 0.585, _ck(0.025), 0.44, 2.3, 0.10, 4.0, r=0.025, taper=CK_NOSE),
        Ring(-1.425, 0.26, 0.612, _ck(0.10), 0.46, 2.3, 0.10, 4.0, taper=CK_NOSE),
        Ring(-1.440, 0.27, 0.624, [(-1.45, 0.58), (0.3, 0.52)], 0.48, 2.3, 0.10, 4.0, taper=CK_NOSE),
        Ring(-1.435, 0.27, 0.624, [(-1.45, 0.71), (0.3, 0.68)], 0.48, 2.3, 0.10, 4.0, taper=CK_NOSE),
        Ring(-1.405, 0.27, 0.618, [(-1.45, 0.84), (0.3, 0.82)], 0.46, 2.3, 0.10, 4.0, r=0.03, taper=CK_NOSE),
        Ring(-1.355, 0.27, 0.608, [(-1.45, 0.925), (0.3, 0.915)], 0.44, 2.3, 0.10, 4.0, taper=CK_GLASS),
        *cabin(Ring(-1.300, 0.265, 0.596, [(-1.45, 0.98), (0.3, 0.975)], 0.42, 2.3, 0.10, 4.0, cf=0.02, r=0.025, taper=CK_GLASS),
               Ring(-0.930, 0.235, 0.525, [(-1.0, 1.595), (-0.4, 1.625), (0.3, 1.615)], 0.30, 2.3, 0.12, 3.6, cf=0.02, r=0.05, taper=CK_GLASS), 0.075, 0.14, 0.10),
    ],
    interior=dict(firewall=-0.90, back=0.20, half=0.50, dash_y=0.94, wheel_z=-0.445, dash_z=-0.79, rows=[-0.13], hip=0.66, floor=0.42, seat_w=0.42, seat_h=0.44, lean=8, seat="7a3b28", accent="8f4a33", dash="3a4a48", card="3a4a48", column=-44, bulkhead=(0.20, 0.42, 1.0)),
    seat_x=0.25, draw=draw_cockle)


WORK_DESIGNS = [SUMPTER, BRACKEN, RAKER, COCKLE]
