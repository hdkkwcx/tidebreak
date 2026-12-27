"""Vehicles of the garrison on Sollen Field: a field car, a lorry for troops and an armoured car. See vehicle_designs.py.

The lorry has the Stevedore's cab and frame under a canvas tilt. The armoured car is one shell with slits for windows and a turret on top.
"""
from vehicle_designs_4 import *  # noqa: F403

CANVAS = Look("5a5a40", 0.0, 0.95)
CANVAS_IN = Look("3c3d2c", 0.0, 0.95)
STRAP = Look("3b3828", 0.0, 0.9)
MARK = Look("cfcbb4", 0.0, 0.6)
CAN = Look("4a4f38", 0.1, 0.6)
GUN = Look("2c2f31", 0.6, 0.5)


def spare(v, at, turn, node="Body"):
    s, part = v.s, Part()
    r, w = s["radius"], s["tyre"]
    revolve(part, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.3), (r, w * 0.3), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("1b1b1c", 0, 0.9), sides=14 if v.far else 28)
    revolve(part, [(s["rim"] + 0.01, w * 0.25), (0.13, w * 0.1), (0.001, w * 0.1)], s["rim_look"], sides=20)
    revolve(part, [(s["rim"] + 0.01, -w * 0.25), (0.13, -w * 0.1), (0.001, -w * 0.1)], s["rim_look"], sides=20, flip=True)
    v.w(node).merge(part, matrix=(turn, at))


def can(part, at, turn=0.0):
    """A fuel can: a flat box with a pressed cross, a handle and a spout."""
    rot = euler(y=turn)
    c = np.asarray(at, float)
    box(part, c, (0.34, 0.44, 0.16), CAN, 0.035, 2, rot)
    box(part, c + rot @ [0, 0, 0.082], (0.24, 0.02, 0.008), STRAP, 0.003, 1, rot)
    box(part, c + [0, 0.245, 0], (0.20, 0.022, 0.03), CAN, 0.008, 1, rot)
    revolve(part, [(0.028, 0.0), (0.028, 0.04), (0.001, 0.045)], STEEL, "y", c + rot @ [0.13, 0.215, 0], 8)


def round_lamps(v, node, x, y, z, r=0.085):
    """A drum lamp behind a small guard, on the flat face."""
    half, front = v.h(node), v.h("LightsFront")
    sides = 10 if v.far else 22
    revolve(half, [(r + 0.018, -0.05), (r + 0.024, -0.03), (r + 0.024, 0.06)], TRIM, "z", (x, y, z), sides)
    revolve(front, [(0.001, -0.052), (r * 0.5, -0.048), (r, -0.034)], Look("e6edf5", 0.85, 0.10, HEAD), "z", (x, y, z), sides)


# ================================================================= Dunmarrow Whin, field car

def draw_whin(v):
    b = v.b
    whole, half = v.w("Body"), v.h("Body")
    b.window(v.screen(1.74, 7.10, 7.93, 0.04), "uv", frit=0.03)
    split, front = 0.18, -0.66
    b.panel("DoorL", rounded([(front, 0.62, 0.05), (split, 0.62, 0.05), (split, v.y(split, 1.02), 0.04), (*v.zy(1.97, 8.03), 0.06), (*v.zy(1.95, 6.98), 0.04), (front, 0.80, 0.08)], 0.08))
    b.window(v.glass([(2.06, 7.09, 0.03), (("z", split - 0.07), 7.09, 0.03), (("z", split - 0.07), 7.90, 0.04), (2.06, 7.90, 0.05)]), "uv", node="DoorL")
    b.window(v.glass([(("z", split + 0.16), 7.16, 0.05), (("z", 1.52), 7.16, 0.05), (("z", 1.52), 7.84, 0.05), (("z", split + 0.16), 7.84, 0.05)]), "uv")
    b.window(v.screen(4.30, 7.16, 7.84, 0.06, rear=True), "uv", frit=0.03)
    b.panel("Hood", v.wrap([(-0.3, 5.45), (0.62, 5.45, 0.04), (0.70, 6.0, 0.05), (0.72, 6.93, 0.04), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", rounded([(-0.3, 0.68), (0.62, 0.68, 0.04), (0.62, 1.10, 0.04), (-0.3, 1.10)], 0.08), "rear", under=True)
    b.tint(oblong(-0.3, 0.9, -0.34, 1.86, 0.08), "top", CANVAS, z_range=(-0.36, 1.92))  # the tilt is laced to the frame
    # Face: the Dunmarrow ladder in a plain plate, lamps standing wide.
    for y, reach in ((0.965, 0.42), (0.875, 0.34), (0.785, 0.26)):
        rung = rounded([(-0.25, y - 0.028), (reach - 0.02, y - 0.028, 0.01), (reach, y + 0.028, 0.01), (-0.25, y + 0.028)], 0.06)
        b.recess(rung, "front", 0.05, BLACK, TRIM)
    pos, _ = b.at((0.62, 0.90), "front")
    round_lamps(v, "Body", 0.62, 0.90, pos[2] - 0.01)
    line(v, "LightsFront", [(0.55, 0.715), (0.70, 0.715)], "front", 0.035, AMBER, 0.006)
    bar = v.w("BumperF")
    z = -v.s["length"] / 2
    box(bar, (0, 0.55, z + 0.03), (1.62, 0.17, 0.07), TRIM, 0.015, 1)
    for x in (-0.42, 0.42):
        box(bar, (x, 0.56, z + 0.12), (0.07, 0.12, 0.18), UNDER, 0.01)
    v.plate("BumperF", 0.55, "SF 12", "front", 0.40, 0.10, z=z - 0.012)
    rear = v.w("BumperR")
    box(rear, (0, 0.55, -z - 0.03), (1.56, 0.15, 0.06), TRIM, 0.015, 1)
    lamp_block(v, 0.745, 0.86, -z - 0.085, [(0.055, AMBER), (0.060, STOP), (0.055, RED)], 0.085)
    v.plate("Body", 0.60, "SF 12", "rear", 0.40, 0.10, z=-z - 0.075)
    spare(v, (0.0, 1.18, -z + 0.07), euler(y=90))
    v.handles([("DoorL", 0.06, 1.0)], size=0.13)
    v.mirror(-0.52, v.y(-0.52, 0.10), (0.15, 0.22, 0.05), TRIM, 0.13)
    v.wipers()
    if v.far:
        return
    tube(bar, [(-0.34, 0.60, z + 0.02), (-0.34, 1.02, z - 0.03), (0.34, 1.02, z - 0.03), (0.34, 0.60, z + 0.02)], 0.024, TRIM, 8)  # brush guard
    box(half, (0.83, 0.475, -0.22), (0.20, 0.03, 1.0), TREAD, 0.008)  # step
    for z_bow in (0.05, 0.62, 1.20, 1.74):  # bows of the tilt show through the canvas
        p, n = v.shell.sample(np.stack([np.full(12, v.u_of(("z", z_bow), 8)), np.linspace(v.shell.v_at(8.05), v.shell.v_at(9.0), 12)], 1))
        line_ = np.concatenate([p, p[::-1] * [-1, 1, 1]])
        tube(whole, line_ + [0, 0.006, 0], 0.014, STRAP, 5)
    tube(whole, [(-0.80, 1.10, -0.80), (-0.86, 1.30, -0.80), (-0.86, 2.02, -0.70)], 0.007, TRIM, 5)  # aerial
    can(whole, (-0.52, 0.99, -z + 0.05))
    v.letters("DoorL", "SOLLEN FIELD", (-0.862, 0.86, -0.24), 0.075, "left", MARK)
    v.letters("DoorR", "SOLLEN FIELD", (0.862, 0.86, -0.24), 0.075, "right", MARK)
    exhaust(v, 0.52, 0.44, 0.026, both=False)


WHIN = dict(
    id="field_car", name="Dunmarrow Whin", length=3.96, radius=0.375, rim=0.205, tyre=0.215, track=1.46, arch=0.450, arch_power=2.8, arch_trim=0.06, wheel="steel", rim_look=Look("4d5140", 0.1, 0.6),
    front=-1.28, rear=1.20, door_span=(-0.66, 0.18), hinge_hood=(0, 1.16, -0.92), hinge_trunk=(0, 0.68, 1.95), hinge_door=(0.84, 0.8, -0.67),
    crown_front=0.012, crown_rear=0.0, bulge=0.006, hull_floor=0.46, mesh=0.14, liner="4c4d3c",
    rings=[
        Ring(-1.84, 1.86, 0.78, [(-1.9, 0.48), (-1.2, 0.44), (1.2, 0.44), (1.9, 0.50)], 0.22, 5.0, 0.18, 5.0),
        Ring(-1.90, 1.90, 0.825, [(-1.9, 0.50), (-1.2, 0.46), (1.2, 0.46), (1.9, 0.52)], 0.22, 5.0, 0.18, 5.0, r=0.02),
        Ring(-1.915, 1.92, 0.835, [(-1.9, 0.60), (0, 0.58), (1.9, 0.62)], 0.22, 5.0, 0.18, 5.0),
        Ring(-1.915, 1.92, 0.840, [(-1.9, 0.76), (0, 0.76), (1.9, 0.77)], 0.22, 5.0, 0.18, 5.0),
        Ring(-1.910, 1.92, 0.840, [(-1.9, 0.94), (0, 0.95), (1.9, 0.95)], 0.22, 5.0, 0.18, 5.0),
        Ring(-1.900, 1.915, 0.835, [(-1.9, 1.075), (-0.9, 1.110), (0, 1.115), (1.9, 1.115)], 0.22, 5.0, 0.18, 5.0, cf=0.01, r=0.03),
        Ring(-1.86, 1.90, 0.805, [(-1.9, 1.110), (-0.9, 1.145), (0, 1.150), (1.9, 1.150)], 0.22, 5.0, 0.18, 5.0, cf=0.01, r=0.03),
        *cabin(Ring(-0.86, 1.88, 0.785, [(-0.9, 1.175), (0.5, 1.175), (1.9, 1.175)], 0.20, 4.6, 0.18, 4.6, cf=0.012, r=0.02),
               Ring(-0.56, 1.80, 0.715, [(-0.6, 1.800), (0.6, 1.835), (1.8, 1.800)], 0.18, 4.0, 0.18, 4.0, cf=0.012, r=0.04), 0.075, 0.09, 0.08),
    ],
    interior=dict(firewall=-0.88, back=1.70, half=0.70, dash_y=1.19, wheel_z=-0.300, dash_z=-0.68, rows=[-0.02, 0.86], hip=0.78, floor=0.52, seat_w=0.48, seat_h=0.44, lean=10, seat="3b3e2e", accent="4a4c38", dash="2e3126", card="3f4232", column=-30, low_back=True),
    seat_x=0.36, draw=draw_whin)


# ================================================================= Dunmarrow Tranter, lorry for troops

def _tilt(v):
    """A steel bed with low boards, benches along both sides and a canvas tilt over five bows."""
    whole, half = v.w("Body"), v.h("Body")
    mid, long = (BOX_Z0 + BOX_Z1) / 2, BOX_Z1 - BOX_Z0
    floor, board = BOX_Y0 + 0.06, 1.62
    box(whole, (0, floor - 0.04, mid), (BOX_X * 2, 0.09, long), PAINT_LOOK, 0.01)
    box(half, (BOX_X - 0.02, (floor + board) / 2, mid), (0.045, board - floor, long), PAINT_LOOK, 0.01)
    box(whole, (0, (floor + 2.3) / 2, BOX_Z0 + 0.03), (BOX_X * 2 - 0.05, 2.3 - floor, 0.045), PAINT_LOOK, 0.01)
    box(half, (BOX_X - 0.02, board, mid), (0.07, 0.05, long), PAINT_LOOK, 0.012)
    # The canvas, over the bows and hanging a little between them.
    arch = np.array([(-1.150, 1.50), (-1.155, 1.95), (-1.135, 2.42), (-1.02, 2.68), (-0.78, 2.83), (-0.40, 2.91), (0, 2.93), (0.40, 2.91), (0.78, 2.83), (1.02, 2.68), (1.135, 2.42), (1.155, 1.95), (1.150, 1.50)])
    tangent = np.gradient(arch, axis=0)
    out = np.stack([-tangent[:, 1], tangent[:, 0]], 1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    bows = np.linspace(BOX_Z0 + 0.05, BOX_Z1 - 0.06, 6)
    zs = bows if v.far else np.linspace(bows[0], bows[-1], 41)
    sag = 0.0 if v.far else 0.045
    dip = sag * np.abs(np.sin(math.pi * (zs - bows[0]) / (bows[1] - bows[0]))) ** 0.8
    hang = np.clip((arch[:, 1] - 1.5) / 0.5, 0, 1)
    for shift, sign, look in ((0.0, 1.0, CANVAS), (-0.012, -1.0, CANVAS_IN)):
        p = np.zeros((len(zs), len(arch), 3))
        p[..., :2] = arch[None] + out[None] * (shift - dip[:, None, None] * hang[None, :, None])
        p[..., 2] = zs[:, None]
        n = np.zeros_like(p)
        n[..., :2] = out[None] * sign
        slope = np.gradient(dip, zs) if not v.far else np.zeros(len(zs))
        n[..., 2] = (slope[:, None] * hang[None]) * sign
        whole.grid(p, n / np.linalg.norm(n, axis=-1, keepdims=True), look)
    fan_ = np.concatenate([arch, [(1.150, 1.50), (-1.150, 1.50)]])
    prism(whole, fan_[:-2], "z", BOX_Z0 + 0.05, BOX_Z0 + 0.065, CANVAS)
    tail = v.w("Trunk")
    box(tail, (0, (floor + board) / 2, BOX_Z1 - 0.01), (BOX_X * 2 - 0.10, board - floor, 0.045), PAINT_LOOK, 0.01)
    if v.far:
        return
    for z in bows:
        tube(whole, [(x * 0.992, y - 0.02, z) for x, y in arch], 0.018, STEEL, 6)
    for z in np.linspace(BOX_Z0 + 0.4, BOX_Z1 - 0.4, 8):  # ropes that hold it down
        tube(half, [(1.160, 1.56, z), (1.150, 1.38, z)], 0.007, STRAP, 5)
        box(half, (1.150, 1.37, z), (0.025, 0.05, 0.03), STEEL, 0.006)
    for z in np.linspace(BOX_Z0 + 0.5, BOX_Z1 - 0.5, 6):
        box(half, (BOX_X + 0.004, (floor + board) / 2, z), (0.02, board - floor, 0.06), PAINT_LOOK, 0.006)
    # The flap at the back is rolled up under the last bow.
    roll = [(x * 0.90, y - 0.10, BOX_Z1 - 0.02) for x, y in arch[3:10]]
    tube(whole, roll, 0.055, CANVAS, 9)
    for k in (1, 3, 5):
        tube(whole, [np.array(roll[k]) + [0, 0.07, 0.0], np.array(roll[k]) + [0, 0.0, 0.066], np.array(roll[k]) + [0, -0.07, 0.0]], 0.012, STRAP, 5)
    for x in (-0.86, 0.86):  # benches
        for d in (-0.13, 0.0, 0.13):
            box(whole, (x + d, floor + 0.44, mid), (0.115, 0.03, long - 0.3), PLANK[1], 0.006)
        for z in np.linspace(BOX_Z0 + 0.4, BOX_Z1 - 0.4, 5):
            box(whole, (x, floor + 0.21, z), (0.05, 0.43, 0.05), STEEL, 0.008)
    for side in ("left", "right"):
        v.letters("Body", "SF 31", ((-1 if side == "left" else 1) * (BOX_X + 0.0035), 1.34, BOX_Z1 - 0.98), 0.16, side, MARK)
    for x in (-0.80, 0.80):  # steps in the tailboard
        box(tail, (x, floor + 0.12, BOX_Z1 + 0.03), (0.26, 0.03, 0.06), TREAD, 0.006)
        box(tail, (x, board - 0.12, BOX_Z1 + 0.02), (0.05, 0.12, 0.03), STEEL, 0.008)


TRANTER = dict(STEVEDORE)
TRANTER.update(id="troop_lorry", name="Dunmarrow Tranter", load=_tilt, number="SF 31", rim_look=Look("4d5140", 0.1, 0.6), hinge_trunk=(0, BOX_Y0 + 0.04, BOX_Z1),
               hulls={"HullLoad": ((0, 1.96, 1.05), (2.32, 1.94, 5.80))})
TRANTER["interior"] = dict(STEVEDORE["interior"], seat="3b3e2e", accent="4a4c38")


# ================================================================= Dunmarrow Revet, armoured car

TURRET = (0.0, 2.10, 0.42)


def _turret(v):
    body = v.w("Body")
    x, y, z = TURRET
    # An eight-sided drum whose walls lean in.
    ring = [(math.cos(a), math.sin(a)) for a in np.linspace(math.pi / 8, math.tau + math.pi / 8, 9)[:-1]]
    lower = np.array([[c * 0.74 + x, y, s * 0.84 + z] for c, s in ring])
    upper = np.array([[c * 0.56 + x, y + 0.46, s * 0.64 + z] for c, s in ring])
    for k in range(8):
        a, c, d, e = lower[k], lower[(k + 1) % 8], upper[(k + 1) % 8], upper[k]
        n = np.cross(c - a, e - a)
        n /= np.linalg.norm(n)
        if n @ ((a + d) / 2 - [x, y, z]) < 0:
            n = -n
        body.add([(a, c, d), (a, d, e)], np.broadcast_to(n, (2, 3, 3)), PAINT_LOOK)
        body.add([(e, d, (x, y + 0.46, z))], np.broadcast_to([0, 1.0, 0], (1, 3, 3)), PAINT_LOOK)
    revolve(body, [(0.80, -0.03), (0.80, 0.03)], TRIM, "y", (x, y - 0.01, z), 12 if v.far else 28)
    front = z - 0.70
    box(body, (x, y + 0.24, front), (0.46, 0.30, 0.30), PAINT_LOOK, 0.05, 1)
    tube(body, [(x, y + 0.25, front - 0.10), (x, y + 0.25, front - 0.62)], [0.052, 0.045], GUN, 6 if v.far else 14)
    tube(body, [(x, y + 0.25, front - 0.60), (x, y + 0.25, front - 1.22)], 0.028, GUN, 6 if v.far else 12)
    if v.far:
        return
    tube(body, [(x, y + 0.25, front - 1.16), (x, y + 0.25, front - 1.32)], 0.042, GUN, 12)
    revolve(body, [(0.27, 0.0), (0.27, 0.045), (0.24, 0.06), (0.001, 0.065)], PAINT_LOOK, "y", (x - 0.02, y + 0.46, z + 0.16), 20)  # hatch
    tube(body, [(x - 0.14, y + 0.53, z + 0.30), (x - 0.14, y + 0.57, z + 0.30), (x + 0.10, y + 0.57, z + 0.30), (x + 0.10, y + 0.53, z + 0.30)], 0.010, STEEL, 6)
    for a in (-0.6, 0.0, 0.6):  # vision blocks round the hatch
        c = np.array([x + 0.33 * math.sin(a), y + 0.49, z + 0.10 - 0.33 * math.cos(a)])
        box(body, c, (0.13, 0.07, 0.06), GLOSS, 0.012, 1, euler(y=-math.degrees(a)))
    for s in (-1, 1):  # smoke pots
        for k in range(3):
            at = np.array([x + s * (0.58 + 0.02 * k), y + 0.20, z - 0.30 + 0.13 * k])
            tube(body, [at, at + np.array([s * 0.13, 0.11, -0.08])], 0.040, GUN, 9)
    tube(body, [(x + 0.40, y + 0.40, z + 0.55), (x + 0.42, y + 1.35, z + 0.70)], 0.007, TRIM, 5)


def draw_revet(v):
    b = v.b
    half, whole = v.h("Body"), v.w("Body")
    b.window(rounded([(v.u_of(0.18, 7.3), v.shell.v_at(7.30)), (v.u_of(1.35, 7.3), v.shell.v_at(7.30), 0.03), (v.u_of(1.35, 7.7), v.shell.v_at(7.72), 0.03), (v.u_of(0.18, 7.7), v.shell.v_at(7.72))], 0.06), "uv", frit=0.03)
    split, front = -0.30, -1.16
    b.panel("DoorL", rounded([(front, 1.06, 0.06), (split, 1.06, 0.06), (split, v.y(split, 0.94), 0.06), (front, v.y(front, 0.94), 0.06)], 0.08))
    b.window(v.glass([(("z", -0.94), 7.32, 0.03), (("z", -0.52), 7.32, 0.03), (("z", -0.52), 7.66, 0.03), (("z", -0.94), 7.66, 0.03)], 0.05), "uv", node="DoorL")
    for z in (0.95, 1.75):
        b.window(v.glass([(("z", z - 0.17), 7.34, 0.03), (("z", z + 0.17), 7.34, 0.03), (("z", z + 0.17), 7.62, 0.03), (("z", z - 0.17), 7.62, 0.03)], 0.05), "uv")
    b.panel("Hood", v.wrap([(-0.3, 5.25), (0.62, 5.25, 0.05), (0.70, 6.0, 0.05), (0.70, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", rounded([(-0.3, 0.98), (0.62, 0.98, 0.05), (0.62, 1.52, 0.05), (-0.3, 1.52)], 0.08), "rear", under=True)
    # Face: louvres behind two thick bars, small lamps in cages.
    low = rounded([(-0.25, 0.90), (0.44, 0.90, 0.03), (0.52, 1.10, 0.03), (-0.25, 1.10)], 0.07)
    b.recess(low, "front", 0.07, BLACK, TRIM)
    v.bars("Body", low, "front", [0.95, 1.00, 1.05], 0.03, 0.024, STEEL)
    pos, _ = b.at((0.78, 1.02), "front")
    round_lamps(v, "Body", 0.78, 1.02, pos[2] - 0.01, 0.075)
    line(v, "LightsFront", [(0.70, 0.88), (0.86, 0.88)], "front", 0.035, AMBER, 0.006)
    z = v.s["length"] / 2
    bar = v.w("BumperF")
    box(bar, (0, 0.74, -z + 0.05), (1.96, 0.24, 0.10), TRIM, 0.02, 1)
    v.plate("BumperF", 0.74, "SF 7", "front", 0.36, 0.10, z=-z - 0.012)
    rear = v.w("BumperR")
    box(rear, (0, 0.74, z - 0.05), (1.90, 0.20, 0.08), TRIM, 0.02, 1)
    lamp_block(v, 0.86, 1.14, z - 0.095, [(0.055, AMBER), (0.060, STOP), (0.055, RED)], 0.10)
    v.plate("BumperR", 0.74, "SF 7", "rear", 0.36, 0.10, z=z)
    v.handles([("DoorL", -0.42, 1.42)], size=0.16)
    _turret(v)
    if v.far:
        return
    v.mirror(-1.16, v.y(-1.16, 0.10), (0.15, 0.24, 0.05), TRIM, 0.13)
    for x in (-0.52, 0.52):  # tow eyes and shackles
        tube(bar, [(x, 0.66, -z + 0.02), (x, 0.66, -z - 0.06), (x, 0.74, -z - 0.06), (x, 0.74, -z + 0.02)], 0.020, STEEL, 7)
    for x_z in np.linspace(-1.0, 2.1, 13):  # rivets along the belt
        p, n = b.at((x_z, 1.66), "side")
        box(half, p, (0.016, 0.026, 0.026), PAINT_LOOK, 0.007, 1)
    for z_box in (0.55, 1.35):  # stowage
        p, _ = b.at((z_box, 1.18), "side")
        box(half, p + [0.07, 0, 0], (0.18, 0.34, 0.62), PAINT_LOOK, 0.02, 2)
        box(half, p + [0.162, 0.05, 0], (0.012, 0.05, 0.10), STEEL, 0.004)
    can(whole, (0.45, 1.30, z + 0.02))
    can(whole, (-0.45, 1.30, z + 0.02))
    tube(half, [(0.99, 1.62, 1.0), (1.05, 1.66, 1.0), (1.05, 1.66, 2.0), (0.99, 1.62, 2.0)], 0.014, STEEL, 6)
    v.letters("Body", "SF 7", (-1.082, 1.46, 0.12), 0.17, "left", MARK)
    v.letters("Body", "SF 7", (1.082, 1.46, 0.12), 0.17, "right", MARK)
    exhaust(v, 0.70, 0.62, 0.040, both=False)


REVET = dict(
    id="armoured_car", name="Dunmarrow Revet", length=5.50, radius=0.52, rim=0.290, tyre=0.330, track=1.86, arch=0.610, arch_power=2.8, arch_trim=0.07, wheel="steel", rim_look=Look("4d5140", 0.1, 0.6), tyre_sides=36,
    front=-1.72, rear=1.62, door_span=(-1.16, -0.30), hinge_hood=(0, 1.62, -1.55), hinge_trunk=(0, 0.98, 2.72), hinge_door=(1.05, 1.2, -1.17),
    crown_front=0.01, crown_rear=0.0, bulge=0.0, hull_floor=0.62, mesh=0.16, liner="4c4d3c",
    hulls={"HullTurret": ((0, 2.32, 0.42), (1.3, 0.46, 1.5))},
    rings=[
        Ring(-2.44, 2.50, 0.80, [(-2.6, 0.72), (-1.7, 0.58), (1.6, 0.58), (2.6, 0.72)], 0.30, 4.0, 0.24, 5.0),
        Ring(-2.56, 2.58, 0.92, [(-2.6, 0.78), (-1.7, 0.66), (1.6, 0.66), (2.6, 0.78)], 0.30, 4.0, 0.24, 5.0, r=0.02),
        Ring(-2.64, 2.65, 1.04, [(-2.6, 0.92), (0, 0.90), (2.6, 0.93)], 0.32, 4.0, 0.24, 5.0),
        Ring(-2.67, 2.67, 1.08, [(-2.6, 1.10), (0, 1.14), (2.6, 1.14)], 0.34, 4.0, 0.24, 5.0),
        Ring(-2.60, 2.66, 1.08, [(-2.6, 1.24), (-1.5, 1.40), (0, 1.42), (2.6, 1.40)], 0.36, 4.0, 0.24, 5.0),
        Ring(-2.42, 2.64, 1.06, [(-2.6, 1.32), (-1.5, 1.54), (0, 1.58), (2.6, 1.56)], 0.38, 3.8, 0.24, 5.0, cf=0.01, r=0.03),
        Ring(-2.30, 2.62, 1.02, [(-2.6, 1.36), (-1.5, 1.60), (0, 1.64), (2.6, 1.62)], 0.38, 3.8, 0.24, 5.0, cf=0.01, r=0.03),
        *cabin(Ring(-1.56, 2.58, 0.99, [(-1.6, 1.66), (0, 1.68), (2.6, 1.66)], 0.26, 4.2, 0.24, 4.6, cf=0.01, r=0.02),
               Ring(-1.14, 2.36, 0.80, [(-1.2, 2.06), (0, 2.08), (2.4, 2.04)], 0.24, 4.0, 0.22, 4.2, cf=0.01, r=0.03), 0.06, 0.08, 0.08),
    ],
    interior=dict(firewall=-1.60, back=2.30, half=0.88, dash_y=1.62, wheel_z=-0.96, dash_z=-1.34, rows=[-0.64, 1.4], hip=1.12, floor=0.76, seat_w=0.52, seat_h=0.50, lean=12, seat="33362a", accent="43462f", dash="2a2c24", card="3a3d2f", column=-34, low_back=True),
    seat_x=0.46, draw=draw_revet)


FIELD_DESIGNS = [WHIN, TRANTER, REVET]
