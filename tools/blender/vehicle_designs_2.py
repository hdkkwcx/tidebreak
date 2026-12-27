"""Vehicles added for the second island: a goods lorry, an old farm truck and a grand tourer. See vehicle_designs.py.

The two trucks draw only their cab as a shell. Their frame, rear axle and load bed are built from solids behind it.
"""
from vehicle_designs import *  # noqa: F403

ALLOY = Look("a9adaf", 0.85, 0.42)
BOX_WALL = Look("cdc9bd", 0.0, 0.5)
BOX_DARK = Look("26282a", 0.0, 0.75)
HAZARD = Look("b3202a", 0.0, 0.4)
RUST = Look("5b2f1b", 0.15, 0.92)
RUST_DARK = Look("3a2015", 0.1, 0.95)
PRIMER = Look("6e6a62", 0.0, 0.85)
PLANK = [Look(c, 0.0, 0.9) for c in ("6b5842", "5d4c39", "76634b", "635340")]
STRAW = Look("b39a5a", 0.0, 0.97)
STRAW_DARK = Look("93794a", 0.0, 0.97)
CHURN = Look("8d9190", 0.85, 0.5)


def lamp_block(v, x, y, z, stack, width=0.13):
    """Upright tail lamp unit on a flat rear face: rows of (height, look) in a dark case behind red glass."""
    part = v.h("LightsRear")
    tall = sum(h for h, _ in stack) + 0.03
    box(v.h("Body"), (x, y, z - 0.02), (width + 0.03, tall + 0.02, 0.06), GLOSS, 0.012)
    top = y + tall / 2 - 0.015
    for h, look in stack:
        box(part, (x, top - h / 2, z + 0.012), (width, h - 0.012, 0.022), look, 0.007, 1)
        top -= h


# ================================================================= Dunmarrow Stevedore, goods lorry

def draw_stevedore(v):
    b = v.b
    b.window(v.screen(1.70, 7.08, 7.95, 0.07), "uv", frit=0.045)
    split, front = -2.27, -3.47
    door = rounded([(front, 0.82, 0.05), (-3.33, 0.82, 0.05), (-3.16, 1.12, 0.12), (split, 1.13, 0.06), (split, v.y(split, 1.02), 0.06),
                    (*v.zy(2.02, 8.04), 0.10), (*v.zy(1.97, 6.98), 0.05), (front - 0.01, 1.30, 0.10)], 0.09)
    b.panel("DoorL", door)
    b.window(v.glass([(2.09, 7.07, 0.03), (("z", split - 0.10), 7.07, 0.05), (("z", split - 0.10), 7.90, 0.07), (2.09, 7.90, 0.10)]), "uv", node="DoorL")
    # The face lifts in one piece for the coolant and the wipers.
    b.panel("Hood", rounded([(-0.3, 0.97), (0.96, 0.97, 0.06), (0.92, 1.66, 0.08), (-0.3, 1.66)], 0.10), "front", under=True)
    # Face: a wide dark ladder of four rungs, each shorter than the one above, like a crane's load chart.
    for k, (y, reach) in enumerate(((1.46, 0.80), (1.33, 0.68), (1.20, 0.56), (1.07, 0.44))):
        rung = rounded([(-0.25, y - 0.040), (reach - 0.03, y - 0.040, 0.012), (reach, y + 0.040, 0.012), (-0.25, y + 0.040)], 0.07)
        b.recess(rung, "front", 0.045, BLACK, TRIM)
        line(v, "Hood", [(0, y - 0.004), (reach - 0.05, y - 0.004)], "front", 0.018, SATIN if k == 0 else TRIM, -0.02, 0.012)
    v.badge("Hood", (0, 1.585), "front", "bars", 0.055, SATIN, reverse=True)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.78, 0.04), (1.05, 0.93, 0.05), (-0.3, 0.93)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.60, 0.04), (-0.3, 0.60)], 0.09), "front", TRIM)
    low = rounded([(-0.25, 0.51), (0.52, 0.51, 0.03), (0.52, 0.60, 0.03), (-0.25, 0.60)], 0.09)
    b.recess(low, "front", 0.05, BLACK, TRIM)
    head = rounded([(0.66, 0.67, 0.03), (1.20, 0.69, 0.04), (1.27, 0.86, 0.03), (0.66, 0.875, 0.03)], 0.06)
    pocket(v, "BumperF", head, "front", 0.07, GLOSS)
    v.projector("LightsFront", (0.765, 0.775), "front", 0.068, 0.030)
    v.projector("LightsFront", (0.945, 0.778), "front", 0.058, 0.030)
    line(v, "LightsFront", [(0.68, 0.692), (1.02, 0.700)], "front", 0.016, WHITE_LAMP, -0.012)
    line(v, "LightsFront", [(1.10, 0.735), (1.11, 0.835)], "front", 0.045, AMBER, -0.014)
    b.recess(rounded([(-3.52, 0.58, 0.02), (-3.32, 0.58, 0.02), (-3.32, 0.72, 0.02), (-3.52, 0.72, 0.02)], 0.06), "side", 0.10, BLACK, TRIM)
    v.plate("BumperF", 0.745, v.s.get("number", "DSV 8015"), "front")
    v.handles([("DoorL", -2.42, 1.40)])
    v.mirror(-3.28, v.y(-3.28, 0.42), (0.18, 0.44, 0.12), TRIM, 0.14)
    v.wipers()
    if not v.far:
        # Sun visor and marker lamps over the windscreen, a grab rail behind each door.
        z = v.shell.sample(np.array([[0.0, v.shell.v_at(8.2)]]), False)[0]
        for side in (-1, 1):
            box(v.w("Body"), (side * 0.42, z[1] - 0.03, z[2] - 0.13), (0.84, 0.016, 0.22), Look("1b2226", 0.0, 0.2), 0.006, 1, euler(x=-14),
                lambda q, p, s=side: np.concatenate([p[..., :1], p[..., 1:2], p[..., 2:] + 0.16 * np.clip(p[..., :1] * s / 0.84 + 0.5, 0, 1) ** 2], -1))
        for x in (0.0, 0.30, 0.60):
            at = v.shell.sample(np.array(v.shell.unroll([(x, 8.75)])), False)[0]
            for side in ((-1, 1) if x else (1,)):
                box(v.w("LightsFront"), (at[0] * side, at[1] + 0.012, at[2] - 0.005), (0.085, 0.032, 0.05), lamp(RUNNING, "ffab3d"), 0.012, 2)
        tube(v.h("Body"), [(1.125, 1.22, -2.12), (1.165, 1.25, -2.12), (1.165, 1.80, -2.12), (1.125, 1.83, -2.12)], 0.012, TRIM, 7)
    v.s.get("load", _box_body)(v)
    _lorry_chassis(v)


BOX_Z0, BOX_Z1, BOX_Y0, BOX_Y1, BOX_X = -1.84, 3.96, 1.00, 3.20, 1.16


def _box_body(v):
    """The load box: ribbed walls with a painted band, alloy edges, and a shutter at the back."""
    mid, long = (BOX_Z0 + BOX_Z1) / 2, BOX_Z1 - BOX_Z0
    whole, half = v.w("Body"), v.h("Body")
    box(whole, (0, (BOX_Y0 + BOX_Y1) / 2, mid), (BOX_X * 2 - 0.04, BOX_Y1 - BOX_Y0 - 0.04, long - 0.06), BOX_WALL, 0.01)
    band = 0.52
    box(half, (BOX_X - 0.016, BOX_Y0 + band / 2 + 0.06, mid), (0.012, band, long - 0.10), PAINT_LOOK, 0.003)
    box(whole, (0, BOX_Y0 + band / 2 + 0.06, BOX_Z0 + 0.022), (BOX_X * 2 - 0.10, band, 0.012), PAINT_LOOK, 0.003)
    box(half, (BOX_X - 0.012, BOX_Y0 + band + 0.09, mid), (0.012, 0.030, long - 0.10), SATIN, 0.003)
    if not v.far:
        for z in np.arange(BOX_Z0 + 0.48, BOX_Z1 - 0.2, 0.483):
            box(half, (BOX_X - 0.008, (BOX_Y0 + BOX_Y1) / 2 + 0.31, z), (0.024, BOX_Y1 - BOX_Y0 - 0.80, 0.045), BOX_WALL, 0.008)
        for x in (0.25, 0.75):
            box(half, (x, (BOX_Y0 + BOX_Y1) / 2 + 0.31, BOX_Z0 + 0.018), (0.045, BOX_Y1 - BOX_Y0 - 0.80, 0.022), BOX_WALL, 0.008)
        for z in np.arange(BOX_Z0 + 0.5, BOX_Z1 - 0.2, 0.9):
            box(whole, (0, BOX_Y1 - 0.014, z), (BOX_X * 2 - 0.1, 0.024, 0.05), BOX_WALL, 0.008)
        for side in ("left", "right"):
            v.letters("Body", "HOLDFAST CARRIERS", ((-1 if side == "left" else 1) * (BOX_X - 0.009), BOX_Y0 + 0.33, mid), 0.27, side, Look("f2efe4", 0, 0.45), 1.15)
    # Alloy edges
    for z in (BOX_Z0 + 0.03, BOX_Z1 - 0.03):
        box(half, (BOX_X - 0.03, (BOX_Y0 + BOX_Y1) / 2, z), (0.065, BOX_Y1 - BOX_Y0, 0.065), ALLOY, 0.022, 1 if v.far else 2)
        box(whole, (0, BOX_Y1 - 0.03, z), (BOX_X * 2 - 0.06, 0.065, 0.065), ALLOY, 0.022, 1)
    box(half, (BOX_X - 0.03, BOX_Y1 - 0.03, mid), (0.065, 0.065, long), ALLOY, 0.022, 1 if v.far else 2)
    box(half, (BOX_X - 0.03, BOX_Y0 - 0.01, mid), (0.070, 0.12, long), ALLOY, 0.012)
    # Shutter: hangs from the top, so a hard knock leaves it swinging.
    shutter = v.w("Trunk")
    slats = 5 if v.far else 14
    y0, y1 = BOX_Y0 + 0.08, BOX_Y1 - 0.12
    step = (y1 - y0) / slats
    for k in range(slats):
        look = BOX_DARK if k == 0 else PAINT_LOOK
        box(shutter, (0, y0 + step * (k + 0.5), BOX_Z1 + 0.006), (BOX_X * 2 - 0.20, step - 0.006, 0.026), look, 0.010, 1)
    box(whole, (0, (BOX_Y0 + BOX_Y1) / 2, BOX_Z1 - 0.035), (BOX_X * 2 - 0.12, BOX_Y1 - BOX_Y0 - 0.1, 0.02), BLACK, 0.004)
    if v.far:
        return
    for x in (-0.30, 0.30):
        tube(shutter, [(x - 0.08, y0 + 0.10, BOX_Z1 + 0.02), (x - 0.08, y0 + 0.10, BOX_Z1 + 0.055), (x + 0.08, y0 + 0.10, BOX_Z1 + 0.055), (x + 0.08, y0 + 0.10, BOX_Z1 + 0.02)], 0.010, SATIN, 6)
    for x in (0.97, ):
        for y in (BOX_Y1 - 0.055,):
            box(v.h("LightsRear"), (x, y, BOX_Z1 + 0.012), (0.12, 0.035, 0.02), lamp(TAIL, "ff1c14"), 0.008, 1)


def _lorry_chassis(v):
    half, whole = v.h("Body"), v.w("Body")
    s = v.s
    if not v.far:
        for z in np.linspace(BOX_Z0 + 0.25, BOX_Z1 - 0.15, 9):  # bearers under the floor
            box(whole, (0, 0.945, z), (BOX_X * 2 - 0.12, 0.09, 0.07), UNDER, 0.01)
        box(whole, (0, 0.60, -2.08), (1.70, 0.5, 0.05), UNDER, 0.02)  # behind the cab
    # Twin rear tyres: the inner one turns too little to notice, so it stays still.
    inner = Part()
    r, w = s["radius"], s["tyre"]
    revolve(inner, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.36), (r, w * 0.36), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("17181a", 0, 0.86), sides=14 if v.far else 28)
    half.merge(inner, matrix=(np.eye(3), (s["track"] / 2 - w - 0.035, r, s["rear"])))
    v.mudguard("Body", s["rear"], r, 0.56, 1.13, r + 0.055, 8, 70, TRIM)
    v.mudguard("Body", s["rear"], r, 0.56, 1.13, r + 0.055, 110, 172, TRIM)
    if v.far:
        box(half, (1.09, 0.66, -0.24), (0.04, 0.34, 2.5), TRIM, 0.01)
    else:
        box(half, (0.845, 0.32, s["rear"] + 0.60), (0.55, 0.42, 0.016), Look("101112", 0, 0.8), 0.004)  # mud flap
        for y in (0.55, 0.78):  # side guards keep cyclists out from under it
            box(half, (1.105, y, 0.28), (0.03, 0.11, 1.62), ALLOY, 0.010, 1)
        for z in (-0.30, 0.86):
            box(half, (1.07, 0.75, z), (0.05, 0.46, 0.06), UNDER, 0.01)
        box(half, (1.105, 0.67, s["rear"] + 1.35), (0.03, 0.11, 1.15), ALLOY, 0.010, 1)
        for z in (-0.35, 1.0, 3.1):
            box(v.h("LightsFront"), (1.128, 0.93, z), (0.016, 0.03, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)
    tank = Part()  # fuel on the right, batteries and air on the left
    revolve(tank, [(0.001, -0.52), (0.25, -0.50), (0.27, -0.47), (0.27, 0.47), (0.25, 0.50), (0.001, 0.52)], ALLOY, "z", (0.83, 0.66, -1.10), 12 if v.far else 24)
    whole.merge(tank)
    box(whole, (-0.84, 0.64, -1.35), (0.46, 0.46, 0.62), TRIM, 0.03, 1)
    if not v.far:
        for z in (-1.42, -0.80):
            revolve(whole, [(0.274, -0.025), (0.281, -0.022), (0.281, 0.022), (0.274, 0.025)], UNDER, "z", (0.83, 0.66, z), 24)
        revolve(whole, [(0.001, 0.05), (0.05, 0.045), (0.055, 0.0)], TRIM, "x", (1.06, 0.80, -1.28), 14)
        for y in (0.50, 0.72):
            revolve(whole, [(0.001, -0.30), (0.09, -0.27), (0.10, -0.22), (0.10, 0.22), (0.09, 0.27), (0.001, 0.30)], Look("1d1f21", 0.2, 0.5), "z", (-0.86, y, -0.62), 14)
        tube(whole, [(-0.52, 0.52, -1.7), (-0.56, 0.50, -0.2), (-0.78, 0.46, 0.4), (-1.0, 0.46, 0.5)], 0.045, STEEL, 9)
    # Tail: lamps in a dark beam, the bar that stops cars going under, a striped board.
    z = BOX_Z1
    box(whole, (0, 0.80, z - 0.10), (2.24, 0.20, 0.08), BOX_DARK, 0.015)
    lamp_block(v, 0.90, 0.80, z - 0.05, [(0.055, AMBER), (0.060, STOP), (0.055, RED)], 0.26)
    box(v.h("LightsRear"), (0.68, 0.80, z - 0.05), (0.13, 0.10, 0.025), BACKUP, 0.01, 1)
    v.plate("Body", 0.80, s.get("number", "DSV 8015"), "rear", z=z - 0.055)
    bar = v.w("BumperR")
    box(bar, (0, 0.52, z - 0.16), (2.20, 0.13, 0.07), ALLOY, 0.02, 1)
    if not v.far:
        for k in range(8):
            x = 0.12 + k * 0.125
            box(v.h("BumperR"), (x, 0.52, z - 0.122), (0.07, 0.10, 0.006), HAZARD, 0.002, 1, euler(z=0))
    for x in (-0.42, 0.42):
        box(bar, (x, 0.62, z - 0.20), (0.07, 0.26, 0.05), UNDER, 0.01)


CAB_W = 1.125  # half the cab's width
STEVEDORE = dict(
    id="lorry", name="Dunmarrow Stevedore", length=8.0, radius=0.46, rim=0.275, tyre=0.255, track=1.96, arch=0.555, arch_trim=0.05, wheel="steel", rim_look=Look("b7babb", 0.7, 0.42),
    front=-2.70, rear=1.85, frame=(-3.75, 3.80, 0.90), door_span=(-3.47, -2.27), hinge_hood=(0, 1.66, -3.95), hinge_trunk=(0, BOX_Y1 - 0.12, BOX_Z1), hinge_door=(1.13, 1.0, -3.48),
    sculpt=[scoop(-3.45, -2.05, 1.18, 1.60, 0.014, 0.12)],
    crown_front=0.02, crown_rear=0.0, bulge=0.020, hull_floor=0.45, mesh=0.17, liner="6f6c66",
    hulls={"HullLoad": ((0, 1.84, 1.03), (2.32, 2.72, 5.86))},
    rings=[
        Ring(-3.88, -2.10, CAB_W - 0.085, [(-4.0, 0.42), (-3.3, 0.46), (-2.7, 0.62), (-2.0, 0.84)], 0.40, 3.0, 0.14, 4.0),
        Ring(-3.95, -2.05, CAB_W - 0.03, [(-4.0, 0.45), (-3.3, 0.49), (-2.7, 0.65), (-2.0, 0.87)], 0.42, 3.0, 0.12, 4.0, r=0.03),
        Ring(-3.985, -2.03, CAB_W - 0.006, [(-4.0, 0.62), (-3.0, 0.72), (-2.0, 0.98)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.99, -2.02, CAB_W, [(-4.0, 0.88), (-3.0, 0.95), (-2.0, 1.12)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.98, -2.02, CAB_W, [(-4.0, 1.16), (-2.0, 1.30)], 0.44, 3.0, 0.12, 4.0),
        Ring(-3.96, -2.02, CAB_W - 0.005, [(-4.0, 1.46), (-2.0, 1.50)], 0.44, 3.0, 0.12, 4.0, r=0.03),
        Ring(-3.94, -2.02, CAB_W - 0.010, [(-4.0, 1.63), (-2.0, 1.64)], 0.44, 3.0, 0.12, 4.0),
        *cabin(Ring(-3.91, -2.02, CAB_W - 0.022, [(-4.0, 1.74), (-2.0, 1.74)], 0.44, 3.0, 0.12, 4.0, cf=0.02, r=0.03),
               Ring(-3.66, -2.04, CAB_W - 0.105, [(-4.0, 2.56), (-3.0, 2.60), (-2.0, 2.60)], 0.36, 3.0, 0.14, 4.0, cf=0.02, r=0.07), 0.10, 0.14, 0.10),
    ],
    interior=dict(firewall=-3.62, back=-2.12, half=0.98, dash_y=1.76, wheel_z=-2.90, dash_z=-3.30, rows=[-2.68], hip=1.37, floor=1.05, seat_w=0.54, lean=10, seat="2b3236", accent="7a3d22", column=-40, bulkhead=(-2.12, 1.05, 2.62)),
    seat_x=0.60, draw=draw_stevedore)


# ================================================================= Dunmarrow Crofter, old farm truck

def spots(seed, count, z, y, size):
    """Ragged rust patches: rounded, uneven outlines scattered in a box of (z, y)."""
    rng = np.random.default_rng(seed)
    out = []
    for _ in range(count):
        at = np.array([rng.uniform(*z), rng.uniform(*y)])
        r = rng.uniform(*size)
        t = np.linspace(0, math.tau, 13, endpoint=False)
        out.append(at + np.stack([np.cos(t) * 1.35, np.sin(t)], 1) * (r * rng.uniform(0.55, 1.15, 13))[:, None])
    return out


def draw_crofter(v):
    b = v.b
    b.window(v.screen(1.74, 7.12, 7.93, 0.06), "uv", frit=0.03)
    b.window(v.screen(4.30, 7.16, 7.86, 0.08, rear=True), "uv", frit=0.03)
    split, front = 0.24, -0.70
    b.panel("DoorL", rounded([(front, 0.52, 0.05), (split, 0.52, 0.06), (split, v.y(split, 0.0), 0.02), (split - 0.02, v.y(split - 0.02, 1.02), 0.05),
                              (*v.zy(1.97, 8.03), 0.10), (*v.zy(1.95, 6.98), 0.04), (front - 0.01, 0.80, 0.10)], 0.08))
    b.window(v.glass([(2.06, 7.09, 0.03), (("z", split - 0.09), 7.09, 0.04), (("z", split - 0.10), 7.90, 0.07), (2.06, 7.90, 0.08)]), "uv", node="DoorL")
    # Tired skin: primer where a dent was filled, rust along the seams and over the wheels.
    b.tint(rounded([(-1.24, 0.62, 0.08), (-0.86, 0.58, 0.08), (-0.80, 0.80, 0.10), (-1.02, 0.90, 0.10), (-1.20, 0.78, 0.08)], 0.06), "side", PRIMER)
    seams = [*spots(3, 9, (-0.66, 0.36), (0.50, 0.60), (0.05, 0.11)), *spots(5, 5, (-1.28, -1.00), (0.48, 0.62), (0.04, 0.10)),
             *spots(8, 6, (-2.05, -1.45), (0.88, 1.0), (0.03, 0.07)), *spots(13, 6, (-0.62, 0.30), (0.68, 1.18), (0.015, 0.045))]
    for k, patch in enumerate(seams):
        b.tint(patch, "side", RUST)
        if k % 2 == 0 and not v.far:
            b.tint(patch.mean(0) + (patch - patch.mean(0)) * 0.5, "side", RUST_DARK)
    b.panel("Hood", v.wrap([(-0.3, 5.85), (0.44, 5.85, 0.05), (0.72, 6.02, 0.10), (0.72, 6.94, 0.05), (-0.3, 6.94)]), "uv", under=True)
    # Face: a separate upright radiator, slats fanning out like a sheaf, with round lamps standing on the wings.
    shell = v.w("Body")

    def flare_top(q, p):
        p[..., 0] *= 0.93 + 0.12 * q[..., 1]
        return p
    box(shell, (0, 0.90, -2.45), (0.56, 0.62, 0.16), Look("8b8a82", 0.75, 0.45), 0.05, 1 if v.far else 3, None, flare_top)
    box(shell, (0, 0.90, -2.50), (0.47, 0.53, 0.075), BLACK, 0.03, 1 if v.far else 2, None, flare_top)
    if not v.far:
        for k in range(-5, 6):
            tube(shell, [(k * 0.030, 0.645, -2.536), (k * 0.036, 0.88, -2.546), (k * 0.046, 1.145, -2.532)], 0.0075, RUST if k in (-2, 4) else SATIN, 6)
        box(shell, (0, 0.88, -2.548), (0.44, 0.022, 0.02), SATIN, 0.006)
        revolve(shell, [(0.030, 0.0), (0.032, 0.02), (0.018, 0.03), (0.016, 0.05), (0.001, 0.052)], CHROME, "y", (0, 1.205, -2.45), 14)
    lampy = 0.985
    for part, x in ((v.h("Body"), 0.66),):  # separate lamp shells on the wing tops
        c = np.array([x, lampy, -2.33])
        sides = 10 if v.far else 22
        revolve(part, [(0.095, -0.045), (0.108, -0.03), (0.105, 0.0), (0.085, 0.12), (0.045, 0.20), (0.001, 0.22)], PAINT_LOOK, "z", c, sides)
        revolve(part, [(0.098, -0.056), (0.112, -0.05), (0.110, -0.030)], CHROME, "z", c, sides)
        revolve(v.h("LightsFront"), [(0.001, -0.080), (0.035, -0.076), (0.07, -0.066), (0.100, -0.046)], Look("e9e4d2", 0.6, 0.12, HEAD), "z", c, sides)
        tube(part, [(x, lampy - 0.20, -2.27), (x, lampy - 0.06, -2.27)], 0.035, PAINT_LOOK, 8)
    if not v.far:
        small = Part()  # side lamp and winker lower on the wing
        revolve(small, [(0.001, -0.030), (0.026, -0.024), (0.036, -0.012), (0.036, 0.02)], Look("ff9a2e", 0, 0.3, SIGNAL_R), "z", sides=14)
        pos, _ = b.at((0.80, 0.74), "front")
        v.h("LightsFront").merge(small, matrix=(euler(y=-28), pos))
        pos, _ = b.at((0.62, 0.70), "front")
        tiny = Part()
        revolve(tiny, [(0.001, -0.026), (0.020, -0.022), (0.030, -0.012), (0.030, 0.02)], WHITE_LAMP, "z", sides=14)
        v.h("LightsFront").merge(tiny, matrix=(euler(y=-14), pos))
    # A bent channel for a bumper
    front_bar = v.w("BumperF")
    for side in (-1, 1):
        box(front_bar, (side * 0.43, 0.545, -2.68), (0.86, 0.15, 0.045), Look("5a5954", 0.6, 0.65), 0.015, 1, None,
            lambda q, p, s=side: np.concatenate([p[..., :2], p[..., 2:] + 0.10 * np.clip(p[..., :1] * s / 0.86 + 0.5, 0, 1) ** 2], -1))
        box(front_bar, (side * 0.40, 0.55, -2.55), (0.06, 0.09, 0.26), UNDER, 0.01)
        if not v.far:
            box(front_bar, (side * 0.62, 0.545, -2.690), (0.20, 0.09, 0.03), RUST, 0.012, 1, euler(y=-side * 9))
    v.plate("BumperF", 0.545, "OLD 417", "front", 0.44, 0.10, z=-2.712)
    # Running boards
    box(v.h("Body"), (0.865, 0.445, -0.32), (0.21, 0.035, 1.30), TRIM, 0.012, 1)
    if not v.far:
        for x in (0.80, 0.85, 0.90, 0.95):
            box(v.h("Body"), (x, 0.466, -0.32), (0.014, 0.010, 1.22), Look("25272a", 0, 0.85), 0.003)
    v.handles([("DoorL", 0.12, 1.06)], chrome=True, size=0.14)
    v.mirror(-0.52, v.y(-0.52, 0.12), (0.15, 0.20, 0.05), TRIM, 0.15)
    v.wipers()
    if not v.far:  # exhaust pipe up behind the cab
        tube(v.w("Body"), [(0.62, 0.55, 0.30), (0.66, 0.62, 0.42), (0.66, 1.95, 0.42), (0.66, 2.02, 0.47)], 0.032, Look("6a4a35", 0.6, 0.8), 10)
        for y in np.arange(1.15, 1.70, 0.07):
            revolve(v.w("Body"), [(0.034, -0.02), (0.047, -0.015), (0.047, 0.015), (0.034, 0.02)], Look("77726a", 0.7, 0.6), "y", (0.66, y, 0.42), 12)
    _stake_bed(v)


BED_Z0, BED_Z1, BED_Y, BED_X = 0.54, 2.66, 0.97, 0.95


def _stake_bed(v):
    """A plank bed with slatted sides, and the morning's load on it."""
    whole, half = v.w("Body"), v.h("Body")
    s = v.s
    long, mid = BED_Z1 - BED_Z0, (BED_Z0 + BED_Z1) / 2
    rng = np.random.default_rng(4)
    if v.far:
        box(whole, (0, BED_Y - 0.02, mid), (BED_X * 2, 0.06, long), PLANK[0], 0.01)
        for y in (1.10, 1.32, 1.54):
            box(half, (BED_X - 0.02, y, mid), (0.03, 0.13, long), PLANK[1], 0.005)
            box(whole, (0, y, BED_Z0 + 0.02), (BED_X * 2, 0.13, 0.03), PLANK[2], 0.005)
            box(v.w("Trunk"), (0, y, BED_Z1), (BED_X * 2, 0.13, 0.03), PLANK[2], 0.005)
    else:
        count = 13
        wide = BED_X * 2 / count
        for k in range(count):
            box(whole, (-BED_X + wide * (k + 0.5), BED_Y - 0.02 + rng.uniform(-0.003, 0.003), mid), (wide - 0.008, 0.035, long), PLANK[rng.integers(4)], 0.005)
        for z in np.linspace(BED_Z0 + 0.12, BED_Z1 - 0.12, 5):
            box(whole, (0, BED_Y - 0.08, z), (BED_X * 2 - 0.05, 0.09, 0.08), RUST_DARK, 0.01)
        for k, y in enumerate((1.09, 1.31, 1.53)):
            for part, x in ((whole, BED_X - 0.045), (whole, -BED_X + 0.045)):
                box(part, (x, y + rng.uniform(-0.008, 0.008), mid), (0.024, 0.135, long - 0.02), PLANK[rng.integers(4)], 0.006, 1, euler(x=rng.uniform(-0.5, 0.5)))
            box(whole, (0, y, BED_Z0 + 0.045), (BED_X * 2 - 0.12, 0.135, 0.024), PLANK[rng.integers(4)], 0.006)
            box(v.w("Trunk"), (0, y, BED_Z1 - 0.010), (BED_X * 2 - 0.10, 0.135, 0.024), PLANK[rng.integers(4)], 0.006, 1, euler(z=rng.uniform(-0.4, 0.4)))
        for z in np.linspace(BED_Z0 + 0.05, BED_Z1 - 0.06, 5):
            box(half, (BED_X - 0.012, 1.30, z), (0.042, 0.74, 0.07), PLANK[rng.integers(4)], 0.008)
            box(half, (BED_X + 0.012, 1.02, z), (0.010, 0.16, 0.05), RUST, 0.003)
        for x in (0.32, 0.85):
            box(half, (x, 1.30, BED_Z0 + 0.012), (0.07, 0.74, 0.042), PLANK[rng.integers(4)], 0.008)
            box(v.h("Trunk"), (x, 1.31, BED_Z1 + 0.022), (0.07, 0.66, 0.040), PLANK[rng.integers(4)], 0.008)
        for y in (1.10, 1.52):  # hooks and eyes at the back corners
            tube(half, [(BED_X - 0.03, y, BED_Z1 - 0.02), (BED_X + 0.015, y, BED_Z1 + 0.02), (BED_X - 0.06, y, BED_Z1 + 0.055)], 0.008, RUST_DARK, 5)
    # Load: two bales, a pair of churns, a spare wheel against the headboard.
    for at, turn in (((-0.42, 1.185, 1.00), 4), ((-0.38, 1.185, 1.62), -5), ((-0.42, 1.55, 1.28), 9)):
        rot = euler(y=turn)
        if v.far:
            box(whole, at, (0.92, 0.37, 0.48), STRAW, 0.02, 1, rot)
        else:
            for k in range(12):  # the slices a baler presses
                tone = Look(["a8915a", "b09a62", "9c8651", "ab945c"][rng.integers(4)], 0.0, 0.98)
                grow_ = 1 + rng.uniform(-0.035, 0.03)
                box(whole, np.asarray(at) + rot @ [-0.422 + k * 0.0767, rng.uniform(-0.004, 0.004), rng.uniform(-0.006, 0.006)], (0.080, 0.37 * grow_, 0.48 * grow_), tone, 0.012, 1, rot)
            for x in (-0.24, 0.24):
                box(whole, np.asarray(at) + rot @ [x, 0, 0], (0.012, 0.386, 0.498), Look("3f5661", 0, 0.8), 0.012, 1, rot)
            for k in range(60):  # loose stalks break the outline
                p = rng.uniform(-1, 1, 3) * [0.44, 0.17, 0.22]
                face = rng.integers(3)
                p[face] = [0.46, 0.185, 0.24][face] * rng.choice([-1, 1])
                d = rng.normal(size=3) * [0.09, 0.05, 0.09]
                tube(whole, [np.asarray(at) + rot @ (p - d * 0.4), np.asarray(at) + rot @ (p + d)], 0.004, STRAW_DARK if k % 2 else Look("cbb573", 0, 0.95), 3, caps=False)
    churn = [(0.001, 0.0), (0.155, 0.0), (0.16, 0.02), (0.16, 0.40), (0.15, 0.45), (0.095, 0.55), (0.095, 0.60), (0.125, 0.615), (0.125, 0.655), (0.06, 0.675), (0.001, 0.675)]
    for x, z in ((0.55, 2.05), (0.58, 2.42)):
        revolve(whole, churn, CHURN, "y", (x, BED_Y, z), 10 if v.far else 22)
    spare = Part()
    r, w = s["radius"], s["tyre"]
    revolve(spare, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.3), (r, w * 0.3), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("1b1b1c", 0, 0.9), sides=14 if v.far else 28)
    revolve(spare, [(s["rim"] + 0.01, w * 0.2), (0.12, w * 0.05), (0.001, w * 0.05)], RUST, sides=20)
    revolve(spare, [(s["rim"] + 0.01, -w * 0.2), (0.12, -w * 0.05), (0.001, -w * 0.05)], RUST, sides=20, flip=True)
    whole.merge(spare, matrix=(euler(z=0) @ euler(y=90) @ euler(z=12), (0.52, BED_Y + r + 0.01, 0.76)))
    # Behind: round-topped rear guards, lamps on brackets, a plank for a bumper.
    v.mudguard("Body", s["rear"], s["radius"], 0.60, 0.94, s["radius"] + 0.085, 12, 168, PAINT_LOOK)
    if not v.far:
        v.mudguard("Body", s["rear"], s["radius"], 0.935, 0.952, s["radius"] + 0.080, 12, 168, RUST, 0.022)
    z = BED_Z1
    for x in (0.74,):
        box(half, (x, 0.82, z - 0.03), (0.05, 0.16, 0.03), RUST_DARK, 0.006)
        revolve(v.h("LightsRear"), [(0.055, -0.03), (0.055, 0.012), (0.04, 0.026), (0.001, 0.032)], RED, "z", (x, 0.79, z), 10 if v.far else 18)
        revolve(v.h("LightsRear"), [(0.045, -0.03), (0.045, 0.012), (0.03, 0.022), (0.001, 0.026)], STOP, "z", (x - 0.12, 0.79, z), 10 if v.far else 18)
        revolve(v.h("LightsRear"), [(0.035, -0.03), (0.035, 0.012), (0.02, 0.020), (0.001, 0.022)], AMBER, "z", (x + 0.105, 0.79, z), 10 if v.far else 18)
    box(v.w("LightsRear"), (-0.44, 0.79, z + 0.002), (0.09, 0.055, 0.03), BACKUP, 0.01, 1)
    v.plate("Body", 0.80, "OLD 417", "rear", 0.40, 0.10, z=z + 0.006)
    box(whole, (0, 0.80, z - 0.02), (1.80, 0.07, 0.03), RUST_DARK, 0.006)
    bar = v.w("BumperR")
    box(bar, (0, 0.58, z + 0.03), (1.62, 0.15, 0.05), PLANK[1], 0.012)
    if not v.far:
        for x in (-0.6, -0.40, 0.40, 0.6):
            revolve(bar, [(0.018, 0.0), (0.016, 0.010), (0.001, 0.012)], RUST, "z", (x, 0.58, z + 0.055), 8)
        tube(bar, [(0, 0.50, z - 0.05), (0, 0.50, z + 0.07), (0, 0.53, z + 0.07)], 0.018, STEEL, 7)
    for x in (-0.40, 0.40):
        box(bar, (x, 0.64, z - 0.05), (0.06, 0.16, 0.14), UNDER, 0.01)


WING = [(-2.7, 1.0), (-2.2, 1.0), (-1.6, 1.0), (-1.25, 0.975), (-1.0, 0.905), (-0.80, 0.868), (-0.5, 0.86), (0.0, 0.86), (0.5, 0.86)]
CROFTER = dict(
    id="farm_truck", name="Dunmarrow Crofter", length=5.46, radius=0.375, rim=0.205, tyre=0.195, track=1.52, arch=0.445, arch_trim=0.03, wheel="cap", rim_look=Look("8a8578", 0.35, 0.6),
    front=-1.72, rear=1.60, frame=(-2.45, 2.62, 0.84), frame_half=0.36, door_span=(-0.70, 0.24), hinge_hood=(0, 1.26, -0.98), hinge_trunk=(0, 1.62, BED_Z1), hinge_door=(0.84, 0.8, -0.71),
    crown_front=0.05, crown_rear=0.0, bulge=0.012, hull_floor=0.42, mesh=0.13, liner="8b8468",
    hulls={"HullLoad": ((0, 1.09, 1.615), (1.92, 1.10, 2.19)), "HullBumper": ((0, 0.80, -2.56), (1.72, 0.66, 0.30))},
    rings=[
        Ring(-2.33, 0.40, 0.880, [(-2.6, 0.54), (-2.0, 0.48), (-1.0, 0.46), (0.4, 0.46)], 0.50, 2.5, 0.12, 4.0, taper=WING),
        Ring(-2.43, 0.43, 0.925, [(-2.6, 0.57), (-2.0, 0.51), (-1.0, 0.49), (0.4, 0.49)], 0.52, 2.5, 0.12, 4.0, r=0.03, taper=WING),
        Ring(-2.49, 0.44, 0.945, [(-2.6, 0.67), (-1.72, 0.72), (-1.0, 0.62), (0.4, 0.62)], 0.55, 2.5, 0.12, 4.0, taper=WING),
        Ring(-2.49, 0.44, 0.945, [(-2.6, 0.78), (-1.72, 0.90), (-1.1, 0.78), (-0.7, 0.75), (0.4, 0.75)], 0.56, 2.5, 0.12, 4.0, taper=WING),
        Ring(-2.42, 0.44, 0.900, [(-2.6, 0.84), (-2.2, 0.95), (-1.72, 1.005), (-1.2, 0.92), (-0.8, 0.89), (0.4, 0.90)], 0.56, 2.4, 0.12, 4.0,
             taper=[(-2.7, 0.97), (-1.6, 1.0), (-1.25, 0.98), (-1.0, 0.93), (-0.80, 0.905), (0.0, 0.90), (0.5, 0.90)]),
        Ring(-2.40, 0.44, 0.812, [(-2.6, 0.80), (-2.2, 0.93), (-1.72, 0.985), (-1.2, 0.96), (-0.8, 1.02), (0.4, 1.04)], 0.42, 2.6, 0.12, 4.0, r=0.03,
             taper=[(-2.7, 0.60), (-2.2, 0.63), (-1.6, 0.72), (-1.2, 0.84), (-0.95, 0.96), (-0.75, 0.995), (0.0, 1.0), (0.5, 1.0)]),
        Ring(-2.38, 0.44, 0.805, [(-2.6, 1.13), (-1.7, 1.19), (-0.9, 1.215), (0.4, 1.19)], 0.36, 2.7, 0.12, 4.0, cf=0.02, r=0.05,
             taper=[(-2.7, 0.52), (-2.2, 0.56), (-1.6, 0.66), (-1.2, 0.78), (-0.95, 0.92), (-0.75, 0.985), (0.0, 1.0), (0.5, 1.0)]),
        *cabin(Ring(-0.98, 0.43, 0.795, [(-1.0, 1.275), (-0.5, 1.275), (0.4, 1.275)], 0.36, 2.6, 0.12, 4.0, cf=0.02, r=0.03),
               Ring(-0.66, 0.36, 0.690, [(-0.7, 1.775), (-0.2, 1.820), (0.4, 1.800)], 0.28, 2.5, 0.20, 3.2, cf=0.03, cr=0.02, r=0.07), 0.105, 0.14, 0.13),
    ],
    interior=dict(firewall=-0.98, back=0.36, half=0.72, dash_y=1.22, wheel_z=-0.345, dash_z=-0.74, rows=[-0.09], hip=0.81, floor=0.50, seat_w=0.50, seat_h=0.46, lean=12, seat="4a3526", accent="5c4431", dash="4d4a3a", card="4d4a3a", column=-34),
    seat_x=0.36, draw=draw_crofter)


# ================================================================= Velmora Solan, grand tourer

SOLAN_LINE = [(-2.2, 0.655), (-1.3, 0.745), (0, 0.735), (0.9, 0.78), (1.5, 0.855), (2.3, 0.845)]


def draw_solan(v):
    b = v.b
    two_doors(v, 1.72, (2.04, 3.02), 3.46, 0.62, -0.62, 0.28, gate=True, lean=0.12, radii=(0.03, 0.07, 0.14, 0.05), low=7.06, high=7.93, screens=(7.08, 7.95, 7.10, 7.92))
    v.crisp(SOLAN_LINE)
    b.panel("Hood", v.wrap([(-0.3, 5.35), (0.62, 5.35, 0.07), (0.80, 6.0, 0.10), (0.80, 6.93, 0.05), (-0.3, 6.93)]), "uv", under=True)
    b.panel("Trunk", v.wrap([(-0.3, 4.55), (0.58, 4.55, 0.06), (0.66, 5.3, 0.06), (0.74, 6.8, 0.05), (0.80, 7.97, 0.08), (-0.3, 7.97)], rear=True), "uv", under=False)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.46, 0.05), (1.46, 0.50, 0.05), (1.12, 0.545, 0.05), (0.66, 0.550, 0.05), (0.58, 0.625, 0.05), (-0.3, 0.635)], 0.07), "front", under=True)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.46, 0.05), (1.46, 0.60, 0.05), (1.0, 0.640, 0.06), (-0.3, 0.640)], 0.07), "rear", under=True)
    # Face: a gannet's bill. A painted beak runs down the middle and parts two long hollow cheeks, each crossed by two blades.
    v.crisp([(0.38, -1.95), (0.55, -1.02)], "top")
    cheek = rounded([(0.13, 0.405, 0.012), (0.30, 0.315, 0.05), (0.70, 0.290, 0.05), (0.90, 0.350, 0.05), (0.80, 0.450, 0.05), (0.42, 0.455, 0.06)], 0.05)
    b.recess(cheek, "front", 0.085, BLACK, GLOSS)
    if not v.far:
        for y, x0, x1 in ((0.352, 0.27, 0.86), (0.402, 0.20, 0.86)):
            b.strip(v.h("BumperF"), [(x0, y), (x1, y + 0.012)], "front", 0.020, PAINT_LOOK, 0.030, -0.060, step=0.07)
        b.strip(v.h("BumperF"), [(0, 0.185), (0.8, 0.190), (1.25, 0.215)], "front", 0.045, GLOSS, 0.035, 0.0, step=0.10)
    v.badge("Hood", (0, 0.690), "front", "fin", 0.045, reverse=True)
    head = rounded([(0.60, 0.592, 0.012), (0.84, 0.572, 0.04), (1.20, 0.630, 0.05), (1.42, 0.725, 0.02), (1.10, 0.700, 0.06), (0.80, 0.650, 0.05)], 0.05)
    pocket(v, "Body", head, "front", 0.08, GLOSS)
    for x, y in ((0.86, 0.615), (0.965, 0.636)):
        v.projector("LightsFront", (x, y), "front", 0.030, 0.034)
    line(v, "LightsFront", [(0.64, 0.596), (0.84, 0.584), (1.16, 0.640), (1.33, 0.706)], "front", 0.011, WHITE_LAMP, -0.012)
    line(v, "LightsFront", [(1.05, 0.676), (1.27, 0.702)], "front", 0.012, AMBER, -0.012)
    # Flank: a slim gill behind the front wheel.
    gill = rounded([(-0.90, 0.50, 0.015), (-0.83, 0.50, 0.015), (-0.745, 0.665, 0.015), (-0.80, 0.665, 0.015)], 0.05)
    b.recess(gill, "side", 0.05, BLACK, SATIN)
    # Tail: one fine red line across the car that drops at each end, lamps in the fall.
    band = rounded([(-0.25, 0.755), (0.70, 0.755, 0.04), (0.86, 0.665, 0.03), (1.10, 0.680, 0.05), (1.22, 0.835, 0.04), (-0.25, 0.825)], 0.05)
    b.recess(band, "rear", 0.045, Look("12090a", 0, 0.3), GLOSS, (0, 0, -1.0), RED_LENS)
    line(v, "LightsRear", [(0.0, 0.803), (0.72, 0.808), (1.13, 0.812), (1.04, 0.705)], "rear", 0.014, RED, -0.018)
    line(v, "LightsRear", [(0.80, 0.772), (1.05, 0.776)], "rear", 0.030, STOP, -0.022)
    line(v, "LightsRear", [(0.86, 0.734), (1.02, 0.738)], "rear", 0.024, AMBER, -0.022)
    line(v, "LightsRear", [(0.89, 0.700), (0.99, 0.704)], "rear", 0.020, BACKUP, -0.022)
    line(v, "LightsRear", [(0.0, 0.775), (0.30, 0.775)], "rear", 0.012, STOP, -0.022)
    v.badge("Trunk", (0, 0.700), "rear", "fin", 0.045)
    b.tint(rounded([(-0.25, 0.10), (0.78, 0.10, 0.03), (0.86, 0.36, 0.05), (-0.25, 0.375)], 0.07), "rear", TRIM)
    if not v.far:
        for x in (0.14, 0.30):
            pos, _ = b.at((x, 0.26), "rear")
            box(v.h("BumperR"), pos + [0, 0.03, -0.05], (0.012, 0.10, 0.10), GLOSS, 0.004, 1, euler(x=-14))
    dress(v, "VSL 505", 0.235, 0.520, "BumperR", [("DoorL", 0.44, 0.735)], -0.42, mirror_look=PAINT_LOOK, mirror_size=(0.19, 0.115, 0.12))
    v.rail("Body", 6.93, 1.98, 3.3, 0.015, SATIN, 0.008)
    for x in (0.56, 0.70):
        exhaust(v, x, 0.285, 0.040, look=DARK_CHROME, out=0.015)


SOLAN = dict(
    id="tourer", name="Velmora Solan", length=4.72, radius=0.345, rim=0.265, tyre=0.250, track=1.63, arch=0.392, wheel="twin", rim_look=SATIN,
    front=-1.48, rear=1.40, door_span=(-0.62, 0.61), hinge_hood=(0, 0.90, -0.92), hinge_trunk=(0, 1.22, 0.86), hinge_door=(0.91, 0.55, -0.64),
    sculpt=[flare(-1.48, 0.345, 0.392, 0.026, 0.16), flare(1.40, 0.345, 0.392, 0.042, 0.20), ridge(SOLAN_LINE, 0.022, 0.05, 0.15, -2.1, 2.3),
            scoop(-1.0, 1.0, 0.30, 0.68, 0.030, 0.35), bonnet_ridge([(-2.1, 0.36), (-0.95, 0.56)], 0.014, z0=-2.25, z1=-0.80)],
    crown_front=0.025, hull_floor=0.22,
    rings=[
        Ring(-2.18, 2.16, 0.80, [(-2.2, 0.165), (-1.5, 0.150), (1.4, 0.155), (2.2, 0.225)], 0.64, 2.4, 0.48, 2.7),
        Ring(-2.29, 2.27, 0.885, [(-2.2, 0.190), (-1.5, 0.175), (1.4, 0.180), (2.2, 0.255)], 0.66, 2.4, 0.48, 2.8, r=0.028),
        Ring(-2.335, 2.33, 0.915, [(-2.2, 0.31), (0, 0.30), (2.2, 0.39)], 0.70, 2.4, 0.50, 2.8),
        Ring(-2.36, 2.36, 0.930, [(-2.2, 0.46), (0, 0.47), (2.2, 0.57)], 0.74, 2.4, 0.52, 2.8),
        Ring(-2.33, 2.365, 0.928, [(-2.3, 0.585), (-1.3, 0.66), (0, 0.68), (1.3, 0.77), (2.3, 0.775)], 0.76, 2.4, 0.54, 2.7),
        Ring(-2.24, 2.335, 0.905, [(-2.2, 0.660), (-1.4, 0.795), (0, 0.815), (1.3, 0.905), (2.3, 0.880)], 0.78, 2.4, 0.54, 2.6, cf=0.012, r=0.045),
        Ring(-2.07, 2.26, 0.840, [(-2.0, 0.710), (-1.4, 0.840), (0, 0.865), (1.3, 0.955), (2.3, 0.930)], 0.76, 2.4, 0.50, 2.6, cf=0.010, r=0.05),
        *cabin(Ring(-0.90, 1.90, 0.775, [(-1.0, 0.905), (-0.5, 0.900), (0.5, 0.905), (1.2, 0.950), (1.9, 0.960)], 0.50, 2.3, 0.70, 2.3, cf=0.03, cr=0.02, r=0.03),
               Ring(-0.14, 0.80, 0.590, [(-0.2, 1.205), (0.2, 1.235), (0.6, 1.222), (0.9, 1.190)], 0.28, 2.4, 0.34, 2.4, cf=0.03, cr=0.03, r=0.05), 0.058, 0.10, 0.10),
    ],
    interior=dict(firewall=-0.76, back=1.06, half=0.70, dash_y=0.87, wheel_z=0.015, dash_z=-0.38, rows=[0.17, 0.88], low_back=True, hip=0.38, floor=0.20, seat_h=0.52, seat_w=0.48, lean=20,
                  seat="d6c9b0", accent="b9a98b", dash="1f2022", card="8a7c64", column=-21, shelf=(0.90, 1.12, 1.60)),
    seat_x=0.36, silencer=0.0, draw=draw_solan)


MORE_DESIGNS = [STEVEDORE, CROFTER, SOLAN]
