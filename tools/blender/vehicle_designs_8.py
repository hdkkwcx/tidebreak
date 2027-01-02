"""An articulated lorry: a tractor unit and the box trailer it pulls. See vehicle_designs.py.

The tractor's cab is a shell like the goods lorry's, with a bunk behind the seats; its frame, tanks and fifth wheel are solids behind it.
The trailer has no shell: `make` hands its parts to build_vehicles.py. src/vehicles/tractor.gd and trailer.gd know where the two meet.
"""
from vehicle_designs_7 import *  # noqa: F403

SKY = Look("949a94", 0.0, 0.6)  # paler, the sides glow in the sun of noon
ROOF = Look("7d8583", 0.0, 0.75)  # she looks at it all the time she drives, so it must not glare
GREASE = Look("1c1a17", 0.35, 0.38)
REFLECT_W, REFLECT_R = Look("e8e6dc", 0.0, 0.3), Look("a81c1c", 0.0, 0.3)
RUBBER = Look("101112", 0.0, 0.8)

# ================================================================= Dunmarrow Bosun, tractor unit

FIFTH = (0, 1.10, 1.55)        # top of the plate; CarSpec.fifth_wheel
BS_BACK, BS_TAIL = -0.72, 2.85  # back of the cab, end of the frame


def draw_bosun(v):
    b = v.b
    whole, half = v.w("Body"), v.h("Body")
    b.window(v.screen(1.70, 7.08, 7.93, 0.07), "uv", frit=0.05)
    split, front = -1.27, -2.44
    door = rounded([(front, 0.82, 0.05), (-2.30, 0.82, 0.05), (-2.12, 1.12, 0.12), (split, 1.13, 0.06), (split, v.y(split, 1.02), 0.06),
                    (*v.zy(2.02, 8.02), 0.10), (*v.zy(1.97, 6.98), 0.05), (front - 0.01, 1.30, 0.10)], 0.09)
    b.panel("DoorL", door)
    b.window(v.glass([(2.09, 7.07, 0.03), (("z", split - 0.10), 7.07, 0.05), (("z", split - 0.10), 7.86, 0.07), (2.09, 7.86, 0.10)]), "uv", node="DoorL")
    # Face: bow waves. Three chevrons that rise to the middle, cut into a tall dark shield.
    b.panel("Hood", rounded([(-0.3, 0.97), (0.92, 0.97, 0.06), (0.86, 1.67, 0.08), (-0.3, 1.67)], 0.10), "front", under=True)
    b.recess(rounded([(-0.25, 1.02), (0.50, 1.02, 0.06), (0.74, 1.50, 0.08), (-0.25, 1.60)], 0.07), "front", 0.05, BLACK, TRIM)
    for k, (y, reach) in enumerate(((1.50, 0.70), (1.36, 0.63), (1.22, 0.56), (1.08, 0.49))):
        line(v, "Hood", [(0, y + 0.03), (reach * 0.5, y - 0.005), (reach - 0.03, y - 0.055)], "front", 0.040 if k == 0 else 0.026, SATIN if k == 0 else PAINT_LOOK, -0.012, 0.016)
    v.badge("Hood", (0, 1.63), "front", "bars", 0.040, SATIN, reverse=True)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.78, 0.04), (1.05, 0.93, 0.05), (-0.3, 0.93)], 0.09), "front", under=True)
    b.tint(rounded([(-0.3, 0.05), (1.62, 0.05), (1.62, 0.54, 0.04), (-0.3, 0.54)], 0.09), "front", TRIM)
    head = rounded([(0.70, 0.62, 0.03), (1.22, 0.64, 0.04), (1.27, 0.88, 0.03), (0.62, 0.885, 0.03)], 0.06)
    pocket(v, "BumperF", head, "front", 0.07, GLOSS)
    v.projector("LightsFront", (0.79, 0.760), "front", 0.072, 0.030)
    v.projector("LightsFront", (0.97, 0.763), "front", 0.060, 0.030)
    line(v, "LightsFront", [(0.70, 0.858), (1.05, 0.862)], "front", 0.018, WHITE_LAMP, -0.012)
    line(v, "LightsFront", [(1.12, 0.70), (1.14, 0.84)], "front", 0.045, AMBER, -0.014)
    b.recess(rounded([(-2.49, 0.58, 0.02), (-2.29, 0.58, 0.02), (-2.29, 0.72, 0.02), (-2.49, 0.72, 0.02)], 0.06), "side", 0.10, BLACK, TRIM)
    v.plate("BumperF", 0.70, "BSN 4402", "front")
    # A band in the carrier's cream round the bunk.
    b.tint(rounded([(-1.20, 1.30), (0.2, 1.30), (0.2, 1.62), (-1.10, 1.62)], 0.09), "side", SKY)
    v.handles([("DoorL", split - 0.15, 1.40)])
    v.mirror(-2.25, v.y(-2.25, 0.46), (0.18, 0.52, 0.12), TRIM, 0.14)
    v.wipers()
    _bosun_roof(v)
    _bosun_chassis(v)


def _bosun_roof(v):
    """The fairing that lifts the wind over the trailer, marker lamps, a horn and the visor."""
    whole, half = v.w("Body"), v.h("Body")
    side = np.array([(-2.18, 2.98), (-1.70, 3.28), (-1.15, 3.50), (-0.78, 3.56), (-0.78, 2.93), (-2.0, 2.93)])
    prism(half, side, "x", 0.93, 0.975, PAINT_LOOK)
    top = np.array([(-0.80, 3.545), (-1.15, 3.485), (-1.70, 3.265), (-2.17, 2.975)])
    sheet(whole, top[::-1], -0.95, 0.95, PAINT_LOOK)
    sheet(whole, top - [0.0, 0.02], -0.95, 0.95, UNDER)
    if v.far:
        return
    for x in (0.0, 0.36, 0.72):
        for s in ((-1, 1) if x else (1,)):
            box(v.w("LightsFront"), (x * s, 3.085, -2.005), (0.095, 0.036, 0.04), lamp(RUNNING, "ffab3d"), 0.012, 2, euler(x=-34))
    z = v.shell.sample(np.array([[0.0, v.shell.v_at(8.15)]]), False)[0]
    for s in (-1, 1):
        box(whole, (s * 0.42, z[1] - 0.02, z[2] - 0.13), (0.84, 0.016, 0.24), Look("1b2226", 0.0, 0.2), 0.006, 1, euler(x=-14),
            lambda q, p, s=s: np.concatenate([p[..., :1], p[..., 1:2], p[..., 2:] + 0.16 * np.clip(p[..., :1] * s / 0.84 + 0.5, 0, 1) ** 2], -1))
        revolve(whole, [(0.012, 0.10), (0.018, 0.0), (0.030, -0.16), (0.062, -0.22)], CHROME, "z", (s * 1.02, 2.99, -1.70), 14)
    tube(half, [(1.125, 1.22, -1.14), (1.165, 1.25, -1.14), (1.165, 1.95, -1.14), (1.125, 1.98, -1.14)], 0.012, TRIM, 7)


def _bosun_chassis(v):
    s, whole, half = v.s, v.w("Body"), v.h("Body")
    r, w = s["radius"], s["tyre"]
    inner = Part()  # twin tyres, see the Stevedore
    revolve(inner, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.36), (r, w * 0.36), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("17181a", 0, 0.86), sides=14 if v.far else 28)
    half.merge(inner, matrix=(np.eye(3), (s["track"] / 2 - w - 0.035, r, s["rear"])))
    v.mudguard("Body", s["rear"], r, 0.56, 1.13, r + 0.055, 6, 174, TRIM)
    x, y, z = FIFTH
    # The fifth wheel: a greased plate with a mouth that opens to the back, on two feet.
    plate_ = rounded([(-0.45, z - 0.38, 0.14), (0.45, z - 0.38, 0.14), (0.45, z + 0.18, 0.05), (0.22, z + 0.52, 0.03), (0.06, z + 0.10, 0.03), (-0.06, z + 0.10, 0.03), (-0.22, z + 0.52, 0.03), (-0.45, z + 0.18, 0.05)], 0.3 if v.far else 0.07)
    prism(whole, plate_, "y", y - 0.045, y, GREASE)
    box(whole, (0, y - 0.13, z), (0.98, 0.10, 0.16), UNDER, 0.02, 1)
    box(half, (0.43, y - 0.17, z), (0.10, 0.18, 0.34), UNDER, 0.02, 1)
    # Tail beam with its lamps.
    box(whole, (0, 0.76, BS_TAIL - 0.02), (2.10, 0.16, 0.08), BOX_DARK, 0.015)
    lamp_block(v, 0.88, 0.76, BS_TAIL + 0.03, [(0.045, AMBER), (0.050, STOP), (0.045, RED)], 0.24)
    box(v.h("LightsRear"), (0.67, 0.76, BS_TAIL + 0.035), (0.12, 0.09, 0.022), BACKUP, 0.01, 1)
    v.plate("Body", 0.76, "BSN 4402", "rear", z=BS_TAIL + 0.02)
    box(v.w("BumperR"), (0, 0.55, BS_TAIL - 0.06), (1.90, 0.10, 0.06), ALLOY, 0.02, 1)
    for side in (-1, 1):  # tank on the right, a shorter one and the batteries on the left
        long = 0.92 if side > 0 else 0.50
        mid = 0.02 if side > 0 else -0.20
        tank = Part()
        revolve(tank, [(0.001, -long / 2 - 0.02), (0.27, -long / 2), (0.30, -long / 2 + 0.03), (0.30, long / 2 - 0.03), (0.27, long / 2), (0.001, long / 2 + 0.02)], ALLOY, "z", (side * 0.82, 0.66, mid), 12 if v.far else 26)
        whole.merge(tank)
    box(whole, (-0.82, 0.64, 0.36), (0.50, 0.46, 0.42), TRIM, 0.03, 1)
    if v.far:
        return
    box(whole, (0, 0.62, BS_BACK - 0.05), (1.75, 0.55, 0.05), UNDER, 0.02)
    box(v.w("Trunk"), (0, 0.925, 0.20), (0.72, 0.022, 1.25), TREAD, 0.004)  # a walkway to the couplings, over the locker for chains
    for x, look in ((-0.18, Look("b3261a", 0, 0.5)), (0.0, TRIM), (0.18, Look("2f4f9a", 0, 0.5))):  # air and current, coiled up behind the cab
        turns = [(x + 0.055 * math.cos(a), 1.75 - a * 0.018, BS_BACK + 0.13 + 0.055 * math.sin(a)) for a in np.linspace(0, math.tau * 6, 72)]
        tube(whole, [(x, 1.95, BS_BACK), (x, 1.95, BS_BACK + 0.10), *turns, (x, 1.0, BS_BACK + 0.12)], 0.011, look, 5)
    tube(whole, [(0.86, 0.95, BS_BACK + 0.14), (0.86, 2.95, BS_BACK + 0.14), (0.90, 3.10, BS_BACK + 0.18)], 0.055, CHROME, 14)
    for k in range(9):
        revolve(whole, [(0.057, -0.03), (0.075, -0.026), (0.075, 0.026), (0.057, 0.03)], SATIN, "y", (0.86, 1.35 + k * 0.10, BS_BACK + 0.14), 14)
    box(half, (0.845, 0.32, s["rear"] + 0.62), (0.55, 0.42, 0.016), RUBBER, 0.004)
    for z in (-0.25, 0.30):
        revolve(whole, [(0.304, -0.022), (0.311, -0.019), (0.311, 0.019), (0.304, 0.022)], UNDER, "z", (0.82, 0.66, z), 24)
    for z in (-0.36, 0.45):
        box(v.h("LightsFront"), (1.10, 0.96, z), (0.016, 0.03, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)


_D = 1.04  # how far forward of the Stevedore's its cab is drawn


def _low(rows, d=0.0):
    return [(z + _D, y + d) for z, y in rows]


BOSUN = dict(
    id="tractor", name="Dunmarrow Bosun", length=5.90, radius=0.46, rim=0.275, tyre=0.255, track=1.96, arch=0.555, arch_trim=0.05, wheel="steel", rim_look=Look("c9cccd", 0.8, 0.34),
    front=-1.66, rear=1.95, frame=(-2.70, BS_TAIL - 0.05, 0.90), door_span=(-2.44, -1.27), hinge_hood=(0, 1.67, -2.91), hinge_trunk=(0, 0.925, -0.42), hinge_door=(1.13, 1.0, -2.45),
    sculpt=[scoop(-2.42, -0.95, 1.18, 1.62, 0.014, 0.12)], crown_front=0.02, crown_rear=0.0, bulge=0.020, hull_floor=0.45, mesh=0.17, liner="6f6c66",
    hulls={"HullRoof": np.array([(x, y, z) for x in (-0.96, 0.96) for y, z in ((2.90, -2.15), (2.90, -0.76), (3.50, -1.10), (3.55, -0.78))]),
           "HullFrame": ((0, 0.72, 1.06), (1.90, 0.44, 3.56))},
    rings=[
        Ring(-2.84, BS_BACK - 0.06, 1.040, _low([(-4.0, 0.42), (-3.3, 0.46), (-2.7, 0.62), (-1.7, 0.84)]), 0.40, 3.0, 0.14, 4.0),
        Ring(-2.91, BS_BACK - 0.03, 1.095, _low([(-4.0, 0.45), (-3.3, 0.49), (-2.7, 0.65), (-1.7, 0.87)]), 0.42, 3.0, 0.12, 4.0, r=0.03),
        Ring(-2.945, BS_BACK - 0.01, 1.119, _low([(-4.0, 0.62), (-3.0, 0.72), (-1.7, 0.98)]), 0.44, 3.0, 0.12, 4.0),
        Ring(-2.95, BS_BACK, 1.125, _low([(-4.0, 0.88), (-3.0, 0.95), (-1.7, 1.12)]), 0.44, 3.0, 0.12, 4.0),
        Ring(-2.94, BS_BACK, 1.125, _low([(-4.0, 1.16), (-1.7, 1.30)]), 0.44, 3.0, 0.12, 4.0),
        Ring(-2.92, BS_BACK, 1.120, _low([(-4.0, 1.46), (-1.7, 1.50)]), 0.44, 3.0, 0.12, 4.0, r=0.03),
        Ring(-2.90, BS_BACK, 1.115, _low([(-4.0, 1.63), (-1.7, 1.64)]), 0.44, 3.0, 0.12, 4.0),
        *cabin(Ring(-2.87, BS_BACK, 1.103, _low([(-4.0, 1.74), (-1.7, 1.74)]), 0.44, 3.0, 0.12, 4.0, cf=0.02, r=0.03),
               Ring(-2.58, BS_BACK - 0.02, 1.030, _low([(-4.0, 2.86), (-3.0, 2.92), (-1.7, 2.92)]), 0.36, 3.0, 0.14, 4.0, cf=0.02, r=0.07), 0.10, 0.14, 0.10),
    ],
    interior=dict(firewall=-2.58, back=-0.84, half=0.98, dash_y=1.76, wheel_z=-1.86, dash_z=-2.26, rows=[-1.64], hip=1.37, floor=1.05, seat_w=0.54, lean=10, seat="28343c", accent="8a6a2c", column=-40, bulkhead=(-0.84, 1.05, 2.80)),
    seat_x=0.60, draw=draw_bosun)


# ================================================================= Holdfast box trailer

TR_L, TR_X = 4.80, 1.22             # half its length and width
TR_FLOOR, TR_TOP = 1.14, 3.72       # its underside in front, which rides on the plate, and the roof
KINGPIN = -3.90
AXLES = (2.35, 3.55)
LEG_Z, LEG_X = -1.95, 0.72


class Bare:
    """Just enough of a Vehicle for the shared pieces: parts and no shell."""

    def __new__(cls, spec, far=False):
        v = Vehicle.__new__(Vehicle)
        v.s, v.far, v.half, v.whole, v.signs = spec, far, {}, {}, {}
        return v


def _finish(v):
    out = {}
    for name, part in v.half.items():
        if name in PAIRS:
            out.setdefault(PAIRS[name], Part()).merge(part)
            out.setdefault(name, Part()).merge(part, mirror=True)
        else:
            out.setdefault(name, Part()).both(part)
    for name, part in v.whole.items():
        out.setdefault(name, Part()).merge(part)
    return out


def _trailer(v):
    whole, half = v.w("Body"), v.h("Body")
    y0, y1, mid = TR_FLOOR + 0.05, TR_TOP, (TR_FLOOR + TR_TOP) / 2
    box(whole, (0, (y0 + y1) / 2, 0), (TR_X * 2 - 0.05, y1 - y0 - 0.03, TR_L * 2 - 0.08), SKY, 0.01)
    box(whole, (0, y1 - 0.017, 0), (TR_X * 2 - 0.10, 0.016, TR_L * 2 - 0.12), ROOF, 0.003)
    # The carrier's wave: a band in the lorry's paint that climbs towards the back.
    wave = [(-TR_L + 0.08, 1.30), (TR_L - 0.08, 1.30), (TR_L - 0.08, 2.75)] + [(TR_L - 0.08 - t * (2 * TR_L - 0.16), 2.75 - 1.05 * smooth(0, 1, t) - 0.10 * math.sin(t * math.pi * 2)) for t in np.linspace(0.06, 1, 6 if v.far else 22)]
    prism(half, np.array(wave), "x", TR_X - 0.030, TR_X - 0.016, PAINT_LOOK)
    box(whole, (0, 1.55, -TR_L + 0.034), (TR_X * 2 - 0.12, 0.50, 0.012), PAINT_LOOK, 0.003)
    seg = 1 if v.far else 2
    for z in (-TR_L + 0.035, TR_L - 0.035):
        box(half, (TR_X - 0.035, (y0 + y1) / 2, z), (0.075, y1 - y0, 0.075), ALLOY, 0.024, seg)
        box(whole, (0, y1 - 0.035, z), (TR_X * 2 - 0.08, 0.075, 0.075), ALLOY, 0.024, 1)
    box(half, (TR_X - 0.035, y1 - 0.035, 0), (0.075, 0.075, TR_L * 2), ALLOY, 0.024, seg)
    box(half, (TR_X - 0.030, y0 + 0.04, 0), (0.065, 0.13, TR_L * 2), ALLOY, 0.012)
    # The plate that slides on to the tractor, and the pin.
    box(whole, (0, TR_FLOOR + 0.025, KINGPIN + 0.10), (2.0, 0.05, 1.70), GREASE, 0.012)
    # Two rails that step down behind the plate, and cross-members.
    rail = np.array([(-3.0, TR_FLOOR + 0.03), (-2.4, 0.86), (TR_L - 0.10, 0.86), (TR_L - 0.10, TR_FLOOR + 0.06), (-3.0, TR_FLOOR + 0.06)])
    prism(half, rail, "x", 0.42, 0.52, UNDER)
    # Rear doors with their bars; each hangs on its own side.
    gate = v.h("GateL")
    box(gate, (TR_X / 2 - 0.03, (y0 + y1) / 2 + 0.04, TR_L + 0.004), (TR_X - 0.12, y1 - y0 - 0.22, 0.040), SKY, 0.010, 1)
    box(gate, (TR_X / 2 - 0.03, 1.62, TR_L + 0.026), (TR_X - 0.16, 0.46, 0.010), PAINT_LOOK, 0.003)
    box(whole, (0, (y0 + y1) / 2, TR_L - 0.045), (TR_X * 2 - 0.12, y1 - y0 - 0.1, 0.02), BLACK, 0.004)
    # Axles, springs, guards.
    s, r, w = v.s, v.s["radius"], v.s["tyre"]
    for z in AXLES:
        tube(whole, [(-0.85, r, z), (0.85, r, z)], 0.065, UNDER, 6 if v.far else 10)
        v.mudguard("Body", z, r, 0.80, 1.18, r + 0.060, 8, 172, TRIM)
    # Tail beam and the bar that stops cars going under.
    z = TR_L
    box(whole, (0, 0.93, z - 0.09), (2.30, 0.20, 0.10), BOX_DARK, 0.015)
    lamp_block(v, 0.93, 0.93, z - 0.03, [(0.050, AMBER), (0.056, STOP), (0.050, RED)], 0.30)
    box(v.h("LightsRear"), (0.70, 0.93, z - 0.03), (0.12, 0.10, 0.025), BACKUP, 0.01, 1)
    v.plate("Body", 0.93, "HF 7731", "rear", z=z - 0.045)
    bar = v.w("BumperR")
    box(bar, (0, 0.52, z - 0.14), (2.30, 0.13, 0.07), ALLOY, 0.02, 1)
    for x in (-0.50, 0.50):
        box(bar, (x, 0.70, z - 0.18), (0.08, 0.40, 0.05), UNDER, 0.01)
    # Legs: the sleeves stay, the feet go up and down with the node Stand.
    box(half, (LEG_X, 0.88, LEG_Z), (0.15, 0.56, 0.15), UNDER, 0.015, 1)
    feet = v.h("Stand")
    box(feet, (LEG_X, 0.45, LEG_Z), (0.105, 0.82, 0.105), STEEL, 0.010, 1)
    box(feet, (LEG_X, 0.025, LEG_Z), (0.30, 0.05, 0.30), UNDER, 0.012, 1)
    if v.far:
        return
    _trailer_details(v)


def _trailer_details(v):
    whole, half, gate = v.w("Body"), v.h("Body"), v.h("GateL")
    y0, y1 = TR_FLOOR + 0.05, TR_TOP
    revolve(whole, [(0.001, -0.085), (0.036, -0.082), (0.036, -0.055), (0.026, -0.05), (0.026, -0.02), (0.045, 0.0)], STEEL, "y", (0, TR_FLOOR, KINGPIN), 14)
    for z in np.arange(-TR_L + 0.55, TR_L - 0.3, 0.60):  # posts, and hoops over the roof
        box(half, (TR_X - 0.012, 3.12, z), (0.024, 0.98, 0.045), SKY, 0.008)
        box(whole, (0, y1 - 0.012, z), (TR_X * 2 - 0.12, 0.024, 0.05), ROOF, 0.008)
    for x in (0.0, 0.40, 0.80):
        box(half, (x, 2.72, -TR_L + 0.022), (0.045, 1.70, 0.022), SKY, 0.008)
    for facing in ("left", "right"):
        x = (TR_X + 0.002) * (-1 if facing == "left" else 1)
        v.letters("Body", "HOLDFAST", (x, 2.86, -1.9), 0.46, facing, INK, 1.2)
        v.letters("Body", "CARRIERS", (x, 2.44, -1.9), 0.20, facing, INK, 1.5)
        v.letters("Body", "SHORE TO SHORE", ((TR_X - 0.010) * (-1 if facing == "left" else 1), 1.52, 1.4), 0.17, facing, SKY, 1.25)
    v.letters("Body", "HOLDFAST", (0, 3.60, TR_L + 0.03), 0.10, "rear", INK, 1.2)
    for z in np.arange(-2.2, TR_L - 0.3, 0.62):
        box(whole, (0, TR_FLOOR + 0.01, z), (TR_X * 2 - 0.14, 0.09, 0.07), UNDER, 0.01)
    for x in (0.26, 0.92):  # locking bars, their cams and handles
        tube(gate, [(x, y0 + 0.10, TR_L + 0.050), (x, y1 - 0.12, TR_L + 0.050)], 0.017, SATIN, 8)
        for y in (y0 + 0.16, 2.0, 2.9, y1 - 0.18):
            box(gate, (x, y, TR_L + 0.036), (0.085, 0.05, 0.030), SATIN, 0.008, 1)
        box(gate, (x - 0.10, 1.98, TR_L + 0.066), (0.24, 0.032, 0.016), SATIN, 0.006, 1)
    for y in (1.45, 2.2, 2.95, 3.5):  # hinges
        box(gate, (TR_X - 0.09, y, TR_L + 0.032), (0.12, 0.06, 0.018), ALLOY, 0.006, 1)
    for k in range(4):  # reflecting tape round the edges
        look = REFLECT_R if k % 2 else REFLECT_W
        box(gate, (0.16 + k * 0.27, y0 + 0.055, TR_L + 0.028), (0.24, 0.045, 0.004), look, 0.001)
    for k in range(9):
        box(half, (TR_X + 0.004, y0 + 0.04, -4.2 + k * 1.05), (0.004, 0.050, 0.34), REFLECT_R if k % 2 else REFLECT_W, 0.001)
    for z in (-3.6, -1.8, 0.0, 1.55, TR_L - 0.35):
        box(v.h("LightsFront"), (TR_X - 0.012, 1.06, z), (0.016, 0.032, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)
    box(v.h("LightsRear"), (1.02, y1 - 0.035, TR_L + 0.006), (0.14, 0.035, 0.02), lamp(TAIL, "ff1c14"), 0.008, 1)
    for y in (0.58, 0.82):  # side guards
        box(half, (1.17, y, 0.10), (0.03, 0.11, 3.05), ALLOY, 0.010, 1)
    for z in (-1.30, 0.10, 1.50):
        box(half, (1.13, 0.83, z), (0.05, 0.60, 0.06), UNDER, 0.01)
    for z in AXLES:
        for x in (0.47,):
            tube(half, [(x, 0.80, z - 0.42), (x, 0.52, z - 0.10), (x, 0.50, z + 0.12)], 0.035, UNDER, 6)
            revolve(half, [(0.001, -0.13), (0.10, -0.12), (0.115, 0.0), (0.10, 0.12), (0.001, 0.13)], RUBBER, "y", (x, 0.70, z + 0.20), 14)
    box(half, (0.99, 0.31, AXLES[1] + 0.62), (0.36, 0.44, 0.016), RUBBER, 0.004)
    revolve(whole, [(0.001, -0.42), (0.14, -0.40), (0.155, -0.34), (0.155, 0.34), (0.14, 0.40), (0.001, 0.42)], TRIM, "z", (0.0, 0.72, 1.30), 16)
    tube(whole, [(-0.74, 0.86, LEG_Z), (0.74, 0.86, LEG_Z)], 0.022, STEEL, 7)  # the shaft that winds both legs, and its crank
    tube(whole, [(0.74, 0.86, LEG_Z), (1.10, 0.86, LEG_Z), (1.12, 0.62, LEG_Z), (1.18, 0.62, LEG_Z)], 0.014, SATIN, 7)
    for x in (-0.22, 0.0, 0.22):  # where the lorry's lines plug in
        box(whole, (x, 1.42, -TR_L - 0.004), (0.07, 0.07, 0.05), (HAZARD, TRIM, Look("2f4f9a", 0, 0.5))[int((x + 0.22) / 0.22 + 0.5)], 0.010, 1)


def make_trailer(spec):
    near, far_ = Bare(spec), Bare(spec, far=True)
    _trailer(near)
    parts = _finish(near)
    parts["Wheel"] = near.wheel()
    _trailer(far_)
    far = Part()
    for part in _finish(far_).values():
        far.merge(part)
    round_ = near.wheel(far=True)
    for z in AXLES:
        for side in (1, -1):
            far.merge(round_, mirror=side < 0, matrix=(np.eye(3), (spec["track"] / 2, spec["radius"], z)))
    for slot in far.slot:
        slot[slot == GLASS] = DETAIL
    parts["Far"] = far
    origins = {"GateL": (-TR_X + 0.03, 1.2, TR_L), "GateR": (TR_X - 0.03, 1.2, TR_L), "BumperR": (0, 0.70, TR_L - 0.15), "Stand": (0, 0.0, LEG_Z)}

    def block(x, ys, zs):
        return np.array([(a, b, c) for a in (-x, x) for b in ys for c in zs])
    solids = {"HullBox": block(TR_X, (TR_FLOOR + 0.02, TR_TOP), (-TR_L, TR_L)),
              "HullBelly": block(1.17, (0.50, 1.2), (-1.40, 1.55)), "HullTail": block(1.17, (0.47, 1.2), (TR_L - 0.35, TR_L))}
    return parts, origins, solids


TRAILER = dict(id="trailer", name="Holdfast box trailer", length=TR_L * 2, radius=0.46, rim=0.275, tyre=0.32, track=2.02, arch=0.55, wheel="steel", rim_look=Look("c9cccd", 0.8, 0.34),
               front=AXLES[0], rear=AXLES[1], make=make_trailer)

LONG_DESIGNS = [BOSUN, TRAILER]
