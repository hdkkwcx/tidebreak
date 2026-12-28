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


WORK_DESIGNS = [SUMPTER, BRACKEN]
