"""What lifts things on the quays of Tarrowmouth: a straddle carrier and a forklift. See vehicle_designs.py.

Neither has a shell: `make` hands the parts to build_vehicles.py, as for the trailer. What goes up and down is drawn as it stands with its
load on the ground; src/vehicles/lifter.gd moves it.
"""
from vehicle_designs_8 import *  # noqa: F403
from vehicle_designs_8 import _finish  # what begins with a line is not in everything

IRON = Look("2b2f31", 0.25, 0.55)
IVORY_ = Look("d9d3bf", 0.0, 0.42)
OCHRE = Look("c8811c", 0.0, 0.42)
GRATING = Look("3c4244", 0.45, 0.7)
FLOOD = Look("fff1d6", 0.0, 0.2, RUNNING)
WIRE = Look("2a2826", 0.5, 0.6)
DRIVER_CLOTH, DRIVER_CLOTH_2 = Look("23282b", 0, 0.9), Look("7a4a22", 0, 0.9)


def steering_ring(v, c, tilt, r):
    part, turn = v.w("Steering"), euler(x=tilt)
    c = np.array(c, float)
    tube(part, [c + turn @ [r * math.cos(a), r * math.sin(a), 0] for a in np.linspace(0, math.tau, 24, endpoint=False)], 0.015, RUB, 7, closed=True)
    box(part, c, (0.12, 0.09, 0.05), CARD, 0.02, 2, turn)
    for a in (0, 180, 270):
        a = math.radians(a)
        across = abs(math.cos(a)) > 0.5
        box(part, c + turn @ [r * 0.58 * math.cos(a), r * 0.58 * math.sin(a), 0], (r * 0.75 if across else 0.035, 0.03 if across else r * 0.75, 0.014), SATIN, 0.006, 1, turn)


def chevrons(part, x0, x1, y0, y1, z, back, n=4):
    """Slanting red and ivory on an end face. back: the face looks back."""
    sign = 1 if back else -1
    box(part, ((x0 + x1) / 2, (y0 + y1) / 2, z), (x1 - x0, y1 - y0, 0.02), IVORY_, 0.004, 1)
    w, tall = (x1 - x0) / n, (y1 - y0) * 0.5
    for k in range(-1, n):
        line = [(x0 + w * k, y0), (x0 + w * (k + 0.5), y0), (x0 + w * (k + 0.5) + tall, y1), (x0 + w * k + tall, y1)]
        line = np.array([(min(max(x, x0), x1), y) for x, y in line])
        if area(line) ** 2 > 1e-6:
            prism(part, line, "z", z + sign * 0.009, z + sign * 0.014, HAZARD)


def block(x, ys, zs):
    return np.array([(a, b, c) for a in ((-x, x) if np.isscalar(x) else x) for b in ys for c in zs])


def assemble(spec, draw, wheels):
    """Parts near and far. wheels: where the distance version has them, on the right side."""
    near, far_ = Bare(spec), Bare(spec, far=True)
    draw(near)
    parts = _finish(near)
    parts["Wheel"] = near.wheel()
    draw(far_)
    far = Part()
    for part in _finish(far_).values():
        far.merge(part)
    round_ = near.wheel(far=True)
    for at in wheels:
        for side in (1, -1):
            far.merge(round_, mirror=side < 0, matrix=(np.eye(3), at))
    for slot in far.slot:
        slot[slot == GLASS] = DETAIL
    parts["Far"] = far
    return parts


# ================================================================= Dunmarrow Longshanks, straddle carrier

LS_X, LS_R = 2.12, 0.72          # middle of the legs, radius of the wheels
LS_WHEELS = (-3.72, -1.42, 1.42, 3.72)
LS_LEG, LS_TOP = 3.0, 10.50      # where the legs stand along it, top of the frame
LS_CAB = (-2.36, -0.64, 8.78, 11.02, -5.0, -3.34)  # x, y and z, from and to
LS_SEAT = (-1.50, 9.44, -4.12)
LS_WHEEL = (-1.50, 9.71, -4.45)
ROPE_TOP = 9.80


def _longshanks(v):
    whole, half = v.w("Body"), v.h("Body")
    r = 0.05
    # The sills over the wheels, and what each wheel hangs on.
    box(half, (LS_X, 1.97, 0), (0.50, 0.56, 9.20), PAINT_LOOK, r, 2)
    box(half, (LS_X, 1.66, 0), (0.42, 0.08, 9.00), IRON, 0.01)
    for z in LS_WHEELS:
        revolve(half, [(0.001, 1.56), (0.25, 1.56), (0.25, 1.70), (0.001, 1.70)], STEEL, "y", (LS_X, 0, z), 10 if v.far else 20)
    yoke = v.w("Yoke") if not v.far else None
    if yoke:  # drawn round the origin: src/vehicles/lifter.gd hangs one on each wheel
        box(yoke, (-0.01, 0.815, 0), (0.60, 0.075, 0.40), IRON, 0.02, 1)
        prism(yoke, np.array([(-0.20, 0.84), (0.20, 0.84), (0.15, 0.10), (0.11, -0.14), (-0.11, -0.14), (-0.15, 0.10)]), "x", -0.335, -0.275, IRON)
        revolve(yoke, [(0.001, -0.37), (0.17, -0.37), (0.19, -0.33), (0.19, -0.20), (0.001, -0.20)], STEEL, "x", sides=18)
        box(yoke, (-0.30, 0.45, 0), (0.11, 0.55, 0.10), IRON, 0.02, 1)
    # Four legs, wider at head and foot.
    for z in (-LS_LEG, LS_LEG):
        box(half, (LS_X, 6.02, z), (0.44, 7.60, 0.60), PAINT_LOOK, r, 2)
        for a, c in ((2.24, 1), (9.80, -1)):
            prism(half, np.array([(z - 0.85, a), (z + 0.85, a), (z + 0.31, a + c * 0.75), (z - 0.31, a + c * 0.75)]), "x", LS_X - 0.17, LS_X + 0.17, PAINT_LOOK)
    tube(half, [(LS_X, 6.05, -LS_LEG + 0.2), (LS_X, 6.05, LS_LEG - 0.2)], 0.13, IVORY_, 8 if v.far else 14)
    for z in (-1, 1):
        tube(half, [(LS_X, 6.10, 0), (LS_X, 9.75, z * 2.72)], 0.10, IVORY_, 7 if v.far else 12)
    # The frame on top of them. It stops short on the left, where the cab hangs before it.
    for side, z0 in ((1, -4.72), (-1, -3.30)):
        box(whole, (side * LS_X, 10.14, (z0 + 4.85) / 2), (0.44, 0.70, 4.85 - z0), PAINT_LOOK, r, 2)
    for z in (-LS_LEG, 0.0, LS_LEG, 4.72):
        box(whole, (0, 10.16, z), (LS_X * 2, 0.62 if abs(z) == LS_LEG else 0.36, 0.46 if abs(z) == LS_LEG else 0.26), PAINT_LOOK, 0.03, 1)
    box(whole, (0, LS_TOP + 0.02, 1.10), (LS_X * 2 + 0.44, 0.05, 7.60), GRATING, 0.008)
    _ls_roof(v)
    _ls_cab(v)
    _ls_hoist(v)
    _ls_lamps(v)


def _ls_roof(v):
    """The engine in its house, the drums, the rails round the deck."""
    whole, half = v.w("Body"), v.h("Body")
    box(whole, (-0.35, 11.08, 3.05), (2.70, 1.06, 2.10), PAINT_LOOK, 0.10, 2)
    box(whole, (-0.35, 11.635, 3.05), (2.40, 0.05, 1.80), IRON, 0.01)
    hood = v.w("Hood")
    box(hood, (-0.35, 11.10, 4.115), (2.20, 0.80, 0.05), IRON, 0.02, 1)
    for k in range(0 if v.far else 9):
        box(hood, (-0.35, 10.78 + k * 0.08, 4.15), (2.05, 0.022, 0.05), STEEL, 0.006, 1, euler(x=28))
    for x in (0.55, 0.85):
        tube(whole, [(x, 11.5, 2.5), (x, 11.86, 2.5), (x, 11.95, 2.62)], 0.065, STEEL, 7 if v.far else 12)
    # The cabinet for the drives, its door to the front.
    box(whole, (1.35, 11.02, -1.55), (1.30, 0.94, 0.80), IVORY_, 0.05, 1)
    box(v.w("Trunk"), (1.35, 11.02, -1.965), (1.16, 0.80, 0.035), IVORY_, 0.012, 1)
    for z in (-0.62, 0.72):
        revolve(whole, [(0.001, -1.45), (0.34, -1.45), (0.34, -1.38), (0.23, -1.36), (0.23, -0.10), (0.30, -0.08), (0.30, 0.08), (0.23, 0.10), (0.23, 1.36), (0.34, 1.38), (0.34, 1.45), (0.001, 1.45)],
                WIRE, "x", (0, 10.92, z), 10 if v.far else 24)
    box(whole, (-1.78, 10.92, 0.05), (0.44, 0.62, 2.10), OCHRE, 0.06, 2)
    if v.far:
        return
    revolve(whole, [(0.001, -0.02), (0.62, -0.02), (0.66, 0.0), (0.66, 0.05), (0.60, 0.06), (0.001, 0.06)], IRON, "y", (-0.95, 11.66, 3.05), 28)
    for k in range(6):
        box(whole, (-0.95, 11.725, 3.05), (1.16, 0.016, 0.07), STEEL, 0.004, 1, euler(y=k * 30))
    for side in (-1, 1):
        for k in range(7):  # louvres
            box(whole, (-0.35 + side * 1.355, 10.82 + k * 0.085, 3.05), (0.03, 0.03, 1.5), IRON, 0.008, 1)
    x = LS_X + 0.16
    for y in (11.05, 11.58):
        tube(half, [(x, y, -2.62), (x, y, 4.84), (1.3, y, 4.84)], 0.022, OCHRE, 7)
        tube(whole, [(-1.3, y, 4.84), (1.3, y, 4.84)], 0.022, OCHRE, 7)
        tube(whole, [(-0.5, y, -2.62), (x, y, -2.62)], 0.022, OCHRE, 7)
    for z in np.linspace(-2.62, 4.84, 7):
        tube(half, [(x, LS_TOP, z), (x, 11.58, z)], 0.022, OCHRE, 7)
    # The ladder up the back of the left hind leg, with hoops.
    z, a, c = LS_LEG + 0.47, -2.33, -1.91
    for x in (a, c):
        tube(whole, [(x, 2.30, z), (x, 11.50, z)], 0.024, OCHRE, 7)
    for y in np.arange(2.45, 10.6, 0.32):
        tube(whole, [(a, y, z), (c, y, z)], 0.014, STEEL, 6)
    for y in np.arange(4.4, 10.3, 0.95):
        tube(whole, [((a + c) / 2 + 0.33 * math.cos(t), y, z + 0.62 * math.sin(t)) for t in np.linspace(0, math.pi, 9)], 0.014, OCHRE, 6)
    for x in (a + 0.02, (a + c) / 2, c - 0.02):
        tube(whole, [(x, 4.4, z + (0.62 if x == (a + c) / 2 else 0.05)), (x, 10.15, z + (0.62 if x == (a + c) / 2 else 0.05))], 0.012, OCHRE, 6)
    for x in (a, c):  # steps up to the sill
        tube(whole, [(x, 0.55, 2.57), (x, 1.75, 2.57)], 0.020, OCHRE, 6)
    for y in (0.58, 0.95, 1.32):
        box(whole, ((a + c) / 2, y, 2.57), (c - a, 0.03, 0.12), GRATING, 0.006)
    for side, facing in ((-1, "left"), (1, "right")):
        v.letters("Body", "LONGSHANKS", (side * (LS_X + 0.222), 10.14, 0.6), 0.40, facing, IVORY_, 1.25)
        v.letters("Body", "DUNMARROW", (side * (LS_X + 0.252), 1.97, 0.0), 0.24, facing, IVORY_, 1.3)


def _ls_cab(v):
    """A glass box that looks down as well as ahead."""
    whole, inside = v.w("Body"), v.w("Interior")
    x0, x1, y0, y1, z0, z1 = LS_CAB
    mx, mz, wide, long = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0
    box(whole, (mx, y1 - 0.07, mz + 0.02), (wide + 0.06, 0.15, long + 0.02), IVORY_, 0.05, 2)
    box(whole, (mx, y0 + 0.05, mz + 0.28), (wide, 0.10, long - 0.56), IVORY_, 0.03, 1)
    box(whole, (mx, (y0 + y1) / 2, z1 - 0.03), (wide, y1 - y0 - 0.1, 0.06), IVORY_, 0.02, 1)
    for x in (x0 + 0.04, x1 - 0.04):
        box(whole, (x, (y0 + y1) / 2 + 0.16, z0 + 0.04), (0.07, y1 - y0 - 0.36, 0.07), IRON, 0.015, 1)
        box(whole, (x, (y0 + y1) / 2, z1 - 0.05), (0.08, y1 - y0 - 0.1, 0.10), IVORY_, 0.015, 1)
        tube(whole, [(x, y0 + 0.36, z0 + 0.04), (x, y0 + 0.06, z0 + 0.52)], 0.035, IRON, 6)
        box(whole, (x, y0 + 0.06, mz + 0.26), (0.08, 0.10, long - 0.52), IVORY_, 0.015, 1)
    for y in (y0 + 0.36, y0 + 1.06):
        box(whole, (mx, y, z0 + 0.03), (wide, 0.05, 0.05), IRON, 0.012, 1)
    for x in (x0 + 0.45, x1 - 0.45):  # what it hangs by
        box(whole, (x, 10.72, z1 + 0.25), (0.14, 0.20, 0.70), IRON, 0.02, 1)
    box(whole, (mx, y1 + 0.10, mz + 0.30), (0.90, 0.20, 0.60), IVORY_, 0.05, 2)
    glass = v.w("Glass")
    box(glass, (mx, y0 + 0.71, z0 + 0.02), (wide - 0.14, 0.66, 0.012), PANE, 0.003)
    box(glass, (mx, y0 + 1.57, z0 + 0.02), (wide - 0.14, 0.98, 0.012), PANE, 0.003)
    box(glass, (mx, y0 + 0.21, z0 + 0.28), (wide - 0.14, 0.012, 0.56), PANE, 0.003, 1, euler(x=32))
    for node, x in (("DoorL", x0 + 0.02), ("DoorR", x1 - 0.02)):
        part, mid, span = v.w(node), mz + 0.02, long - 0.24
        for y in (y0 + 0.16, y0 + 0.78, y1 - 0.19):
            box(part, (x, y, mid), (0.045, 0.06, span), IRON, 0.01, 1)
        for z in (mid - span / 2, mid + span / 2):
            box(part, (x, (y0 + y1) / 2, z), (0.045, y1 - y0 - 0.34, 0.05), IRON, 0.01, 1)
        box(part, (x, y0 + 1.42, mid), (0.012, 1.20, span - 0.06), PANE, 0.003)
        box(part, (x, y0 + 0.47, mid), (0.012, 0.56, span - 0.06), PANE, 0.003)
    if v.far:
        return
    box(inside, (mx, y0 + 0.115, mz + 0.30), (wide - 0.12, 0.03, long - 0.66), DECKING, 0.008)
    sx, sy, sz = LS_SEAT
    v.seat(inside, sx, sz + 0.06, sy - 0.02, DRIVER_CLOTH, DRIVER_CLOTH_2, 0.50, 10, 0.60)
    box(inside, (sx, (y0 + sy) / 2, sz + 0.08), (0.30, sy - y0 - 0.22, 0.30), CARD, 0.04, 1)
    for s in (-1, 1):  # consoles with a lever each
        box(inside, (sx + s * 0.40, sy + 0.07, sz - 0.02), (0.16, 0.10, 0.52), CARD, 0.03, 2)
        tube(inside, [(sx + s * 0.40, sy + 0.10, sz - 0.18), (sx + s * 0.40, sy + 0.24, sz - 0.20)], 0.012, STEEL, 6)
        revolve(inside, [(0.001, -0.03), (0.026, -0.02), (0.030, 0.01), (0.001, 0.035)], RUB, "y", (sx + s * 0.40, sy + 0.25, sz - 0.20), 10)
    box(inside, (x1 - 0.20, sy + 0.35, z0 + 0.35), (0.26, 0.34, 0.06), CARD, 0.02, 1, euler(y=-24))
    box(inside, (x1 - 0.205, sy + 0.35, z0 + 0.382), (0.21, 0.27, 0.012), SCREEN, 0.004, 1, euler(y=-24))
    steering_ring(v, LS_WHEEL, -40, 0.20)
    tube(inside, [LS_WHEEL, (LS_WHEEL[0], y0 + 0.14, LS_WHEEL[2] - 0.20)], 0.04, CARD, 8)
    v.letters("Body", "TARROWMOUTH", (x0 - 0.002, y1 - 0.07, mz), 0.085, "left", INK, 1.1)


def _ls_hoist(v):
    """Ropes one metre long, which the game stretches, and the frame that locks into a container's corners."""
    ropes, out = v.w("Ropes"), v.h("Spreader")
    frame_ = v.w("Spreader")
    for x in (-0.62, 0.62):
        for z in (-1.30, 1.30):
            for d in (-0.05, 0.05):
                tube(ropes, [(x + d, ROPE_TOP, z), (x + d, ROPE_TOP - 1.0, z)], 0.016, WIRE, 5, caps=False)
    y = 2.60
    box(frame_, (0, y + 0.50, 0), (1.60, 0.20, 3.10), IRON, 0.03, 1)
    for x in (-0.62, 0.62):
        for z in (-1.30, 1.30):
            revolve(frame_, [(0.001, -0.07), (0.17, -0.07), (0.17, -0.045), (0.13, -0.03), (0.13, 0.03), (0.17, 0.045), (0.17, 0.07), (0.001, 0.07)], STEEL, "x", (x, y + 0.66, z), 8 if v.far else 18)
    box(frame_, (0, y + 0.27, 0), (0.95, 0.30, 7.00), OCHRE, 0.03, 1)
    for z in (-1, 1):
        box(out, (0.27, y + 0.25, z * 4.60), (0.20, 0.20, 2.90), OCHRE, 0.02, 1)
        box(frame_, (0, y + 0.19, z * 5.94), (2.42, 0.28, 0.26), OCHRE, 0.03, 1)
        box(out, (1.13, y + 0.05, z * 5.98), (0.17, 0.13, 0.17), STEEL, 0.02, 1)
        revolve(out, [(0.001, -0.09), (0.035, -0.07), (0.045, 0.0), (0.045, 0.02)], SATIN, "y", (1.13, y - 0.01, z * 5.98), 8)
        for k in range(0 if v.far else 3):
            box(frame_, (-0.50 + k * 0.50, y + 0.19, z * 6.073), (0.24, 0.20, 0.006), IVORY_ if k % 2 else HAZARD, 0.001)
        # Guides at the corners, which draw it over the container.
        prism(out, np.array([(z * 5.72, y + 0.26), (z * 5.98, y + 0.26), (z * 5.98, y - 0.18), (z * 5.86, y - 0.30)][:: int(z)]), "x", 1.225, 1.260, OCHRE)
        box(v.h("Spreader"), (0.72, y + 0.02, z * 5.86), (0.16, 0.05, 0.10), FLOOD, 0.01, 1)


def _ls_lamps(v):
    half = v.h("Body")
    front, rear = v.h("BumperF"), v.h("BumperR")
    chevrons(front, LS_X - 0.24, LS_X + 0.24, 1.38, 1.68, -4.62, False, 3)
    chevrons(rear, LS_X - 0.24, LS_X + 0.24, 1.38, 1.60, 4.62, True, 3)
    lights = v.h("LightsFront")
    for x in (LS_X - 0.12, LS_X + 0.12):
        revolve(half, [(0.085, -0.02), (0.085, -0.04), (0.105, -0.035), (0.105, 0.05)], GLOSS, "z", (x, 2.04, -4.62), 10 if v.far else 20)
        revolve(lights, [(0.001, -0.05), (0.05, -0.045), (0.086, -0.03)], Look("e6edf5", 0.6, 0.1, HEAD), "z", (x, 2.04, -4.62), 10 if v.far else 20)
    box(lights, (LS_X, 1.82, -4.625), (0.36, 0.07, 0.03), lamp(SIGNAL_R, "ff9a2e"), 0.01, 1)
    lamp_block(v, LS_X, 1.96, 4.62, [(0.10, AMBER), (0.12, STOP), (0.10, RED)], 0.30)
    box(v.h("LightsRear"), (LS_X, 2.19, 4.625), (0.26, 0.06, 0.03), BACKUP, 0.01, 1)
    for z in (-2.5, 2.5):  # floods under the frame, on the load
        box(half, (1.84, 9.72, z), (0.14, 0.10, 0.34), IRON, 0.02, 1)
        box(lights, (1.84, 9.655, z), (0.11, 0.03, 0.28), FLOOD, 0.008, 1)
    for x in (1.95, 2.25):
        box(v.w("Body"), (x, 9.72, -4.62), (0.20, 0.16, 0.14), IRON, 0.02, 1)
        box(v.w("LightsFront"), (x, 9.715, -4.695), (0.16, 0.12, 0.02), FLOOD, 0.006, 1)
    for z in (-4.2, 2.2, 4.2):
        box(lights, (LS_X + 0.255, 2.12, z), (0.016, 0.05, 0.14), lamp(RUNNING, "ffab3d"), 0.005, 1)
    amber_lamp(v, (2.05, 10.66 + 0.95, 4.60))
    tube(half, [(2.05, LS_TOP, 4.60), (2.05, 11.55, 4.60)], 0.03, IRON, 6)


def make_longshanks(spec):
    parts = assemble(spec, _longshanks, [(spec["track"] / 2, LS_R, z) for z in LS_WHEELS])
    x0, x1, y0, y1, z0, z1 = LS_CAB
    origins = {"Steering": LS_WHEEL, "Hood": (-0.35, 11.5, 4.1), "Trunk": (1.95, 11.02, -1.95), "DoorL": (x0, 9.8, z1 - 0.1), "DoorR": (x1, 9.8, z1 - 0.1),
               "BumperF": (0, 1.53, -4.62), "BumperR": (0, 1.5, 4.62), "Ropes": (0, ROPE_TOP, 0), "Spreader": (0, 0, 0)}
    solids = {"HullTop": block(2.5, (9.80, 10.9), (-3.30, 5.0)), "HullHouse": block(1.9, (10.8, 11.95), (-2.0, 4.2)), "HullCab": block((x0, x1), (y0, y1), (z0, z1))}
    for side, name in ((-1, "L"), (1, "R")):
        solids["HullSill" + name] = block((side * 1.86, side * 2.5), (0.42, 2.25), (-4.62, 4.62))
        for z, which in ((-LS_LEG, "F"), (LS_LEG, "B")):
            solids["HullLeg" + name + which] = block((side * 1.90, side * 2.34), (2.2, 9.85), (z - 0.3, z + 0.3))
    return parts, origins, solids


LONGSHANKS = dict(id="straddle_carrier", name="Dunmarrow Longshanks", length=10.0, radius=LS_R, rim=0.40, tyre=0.42, track=4.30, arch=0.8, wheel="steel", rim_look=Look("d9d3bf", 0.0, 0.5),
                  front=LS_WHEELS[0], rear=LS_WHEELS[3], make=make_longshanks)

# ================================================================= Quillan Limpet, forklift

LP_F, LP_B, LP_R = -0.90, 0.88, 0.33
LP_SEAT, LP_WHEEL = (0.0, 0.99, 0.26), (0.0, 1.20, -0.16)
LP_MAST = -1.14


def _limpet(v):
    whole, half = v.w("Body"), v.h("Body")
    # Chassis, the low step, and wings over the front wheels.
    box(whole, (0, 0.38, -0.10), (0.74, 0.30, 1.75), IRON, 0.03, 1)
    box(half, (0.49, 0.35, -0.02), (0.24, 0.06, 0.66), GRATING, 0.012, 1)
    v.mudguard("Body", LP_F, LP_R, 0.36, 0.615, LP_R + 0.055, 8, 168, PAINT_LOOK, 0.020)
    box(half, (0.365, 0.58, LP_F + 0.06), (0.03, 0.42, 0.66), PAINT_LOOK, 0.01, 1)
    # Cowl before the driver's knees.
    prism(whole, np.array([(-0.86, 0.45), (-0.50, 0.45), (-0.47, 0.78), (-0.50, 1.10), (-0.60, 1.16), (-0.74, 1.10), (-0.86, 0.72)]), "x", -0.36, 0.36, PAINT_LOOK)
    # The counterweight: most of what it weighs, drawn round like its namesake.
    step, r = 0.16 if v.far else 0.04, LP_R + 0.065
    back = [(1.22, 1.09, 0.14), (1.365, 0.86, 0.14), (1.375, 0.44, 0.10)]
    above = rounded([(0.56, 0.72, 0.01), (0.56, 1.09, 0.03), *back, (1.34, 0.72, 0.01)], step)
    prism(whole, above, "x", -0.44, 0.44, PAINT_LOOK)
    box(whole, (0, 0.50, 0.94), (0.50, 0.52, 0.72), IRON, 0.03, 1)  # narrow between the wheels, which need room to turn
    box(whole, (0, 0.46, 1.325), (0.94, 0.54, 0.09), PAINT_LOOK, 0.03, 2)
    arc = [(LP_B + r * math.cos(t), LP_R + r * math.sin(t)) for t in np.linspace(0.02, math.pi - math.acos(0.32 / r), 9 if v.far else 24)]
    flank = np.concatenate([np.array(arc), np.array([(0.56, 1.09)]), rounded([(0.9, 1.09), *back, (1.33, 0.34, 0.02), (0.9, 1.0)], step)[1:-1]])
    for x0, x1, cut in ((0.38, 0.53, 0.0), (0.53, 0.59, 0.045)):
        slim = np.array([(z, y) if y < 0.80 and z < 1.28 else (z - cut * max(z - 1.0, 0) * 2.2, y - cut * (1.0 if y > 1.0 else 0.4)) for z, y in flank])
        prism(half, slim, "x", x0, x1, PAINT_LOOK)
    hood = v.w("Hood")
    box(hood, (0, 0.71, 0.24), (0.70, 0.36, 0.70), PAINT_LOOK, 0.05, 2)
    gate = v.w("Trunk")
    box(gate, (0, 0.68, 1.383), (0.46, 0.30, 0.03), IRON, 0.015, 1)
    for k in range(0 if v.far else 6):
        box(gate, (0, 0.575 + k * 0.042, 1.402), (0.42, 0.014, 0.02), STEEL, 0.004, 1)
    chevrons(v.w("BumperR"), -0.46, 0.46, 0.26, 0.38, 1.366, True, 6)
    box(v.w("BumperF"), (0, 0.30, -1.03), (0.72, 0.16, 0.05), IRON, 0.015, 1)
    # Guard over the driver's head.
    roof = 2.12
    sides = 7 if v.far else 12
    tube(half, [(0.47, 0.72, -0.72), (0.47, 1.10, -0.68), (0.45, roof - 0.07, -0.47), (0.45, roof, -0.38), (0.45, roof, 0.62), (0.45, roof - 0.07, 0.72), (0.47, 1.06, 0.92)], 0.030, IRON, sides)
    for z in (-0.38, 0.62):
        tube(whole, [(-0.45, roof, z), (0.45, roof, z)], 0.028, IRON, sides)
    for x in np.linspace(-0.30, 0.30, 3 if v.far else 5):
        box(whole, (x, roof, 0.12), (0.030, 0.045, 1.0), IRON, 0.008, 1)
    box(v.w("Glass"), (0, roof + 0.040, 0.12), (0.84, 0.010, 0.94), Look("8ea7a4", 0, 0.05, slot=GLASS), 0.003)
    # Mast: the outer rails stay, the inner ones go up half as far as the fork.
    for x in (0.345,):
        box(half, (x, 1.12, LP_MAST), (0.07, 2.02, 0.15), IRON, 0.01, 1)
        tube(half, [(0.20, 0.30, LP_MAST + 0.05), (0.20, 1.55, LP_MAST + 0.05)], 0.036, OCHRE, sides)
        tube(half, [(0.34, 0.95, LP_MAST + 0.06), (0.34, 0.72, -0.72)], 0.030, STEEL, sides)
    for y in (0.24, 2.10):
        box(whole, (0, y, LP_MAST + 0.055), (0.74, 0.10, 0.05), IRON, 0.01, 1)
    inner = v.h("Mast")
    box(inner, (0.275, 1.10, LP_MAST - 0.01), (0.055, 1.94, 0.11), STEEL, 0.008, 1)
    tube(inner, [(0.20, 0.55, LP_MAST + 0.05), (0.20, 2.02, LP_MAST + 0.05)], 0.022, CHROME, sides)
    tube(inner, [(0.12, 0.60, LP_MAST - 0.03), (0.12, 2.00, LP_MAST - 0.03)], 0.012, WIRE, 5)
    box(v.w("Mast"), (0, 2.03, LP_MAST - 0.01), (0.60, 0.07, 0.10), STEEL, 0.01, 1)
    _lp_fork(v)
    _lp_lamps(v)
    if not v.far:
        _lp_seat(v)


def _lp_fork(v):
    whole, half = v.w("Tines"), v.h("Tines")
    z = LP_MAST - 0.115
    for y in (0.19, 0.55):
        box(whole, (0, y, z), (0.98, 0.10, 0.045), IRON, 0.010, 1)
    for x in (0.17, 0.455):  # what keeps the load off the mast
        box(half, (x, 0.86, z), (0.030, 0.62, 0.030), IRON, 0.006, 1)
    box(whole, (0, 1.17, z), (0.98, 0.035, 0.035), IRON, 0.008, 1)
    box(half, (0.25, 0.345, z - 0.045), (0.105, 0.60, 0.045), SATIN, 0.008, 1)

    def point(q, p):
        p[..., 1] += np.where(q[..., 2] < 0, 0.016 * q[..., 2] * np.sign(q[..., 1]) * -1 * 1.0, 0) * (q[..., 1] < 0)
        p[..., 0] *= np.where(q[..., 2] < -0.9, 0.72, 1.0)
        return p
    box(half, (0.25, 0.062, z - 0.045 - 0.55), (0.105, 0.042, 1.14), SATIN, 0.008, 1, None, point)


def _lp_lamps(v):
    round_lamps(v, "Body", 0.515, 1.72, -0.60, 0.065)
    box(v.h("LightsFront"), (0.515, 1.58, -0.60), (0.075, 0.045, 0.03), lamp(SIGNAL_R, "ff9a2e"), 0.008, 1)
    tube(v.h("Body"), [(0.465, 1.68, -0.56), (0.515, 1.68, -0.585)], 0.014, IRON, 6)
    lamp_block(v, 0.36, 0.87, 1.352, [(0.035, AMBER), (0.040, STOP), (0.035, RED)], 0.12)
    box(v.h("LightsRear"), (0.36, 0.765, 1.372), (0.10, 0.03, 0.02), BACKUP, 0.006, 1)
    amber_lamp(v, (0.34, 2.24, 0.60))


def _lp_seat(v):
    whole, inside = v.w("Body"), v.w("Interior")
    sx, sy, sz = LP_SEAT
    v.seat(inside, sx, sz + 0.05, sy - 0.02, DRIVER_CLOTH, DRIVER_CLOTH_2, 0.46, 8, 0.40)
    box(inside, (0, 0.545, -0.28), (0.72, 0.02, 0.44), GRATING, 0.005)
    steering_ring(v, LP_WHEEL, -44, 0.165)
    tube(inside, [LP_WHEEL, (0, 1.02, -0.50)], 0.030, CARD, 8)
    for k in range(3):  # levers for the mast
        tube(inside, [(0.20 + k * 0.05, 1.08, -0.52), (0.20 + k * 0.05, 1.24, -0.44)], 0.008, STEEL, 6)
        revolve(inside, [(0.001, -0.02), (0.017, -0.012), (0.018, 0.008), (0.001, 0.022)], (HAZARD, OCHRE, RUB)[k], "y", (0.20 + k * 0.05, 1.25, -0.435), 9)
    box(inside, (-0.20, 1.125, -0.52), (0.16, 0.09, 0.05), CARD, 0.015, 1, euler(x=-30))
    box(inside, (-0.20, 1.135, -0.493), (0.12, 0.06, 0.008), SCREEN, 0.003, 1, euler(x=-30))
    # Bars beside the seat, which swing out like doors.
    door = v.h("DoorL")
    tube(door, [(0.43, 0.88, 0.50), (0.50, 0.99, 0.44), (0.52, 1.03, 0.20), (0.52, 1.02, -0.04), (0.50, 0.90, -0.10), (0.44, 0.84, -0.08)], 0.018, OCHRE, 8)
    # The gas bottle in its cradle.
    c = (0, 1.265, 1.00)
    bottle = Look("b9beb4", 0.1, 0.45)
    revolve(whole, [(0.001, -0.37), (0.07, -0.36), (0.135, -0.31), (0.155, -0.25), (0.155, 0.23), (0.135, 0.29), (0.07, 0.33), (0.045, 0.335), (0.045, 0.38), (0.001, 0.38)], bottle, "x", c, 24)
    for x in (-0.17, 0.15):
        revolve(whole, [(0.158, -0.022), (0.166, -0.02), (0.166, 0.02), (0.158, 0.022)], IRON, "x", (x, c[1], c[2]), 24)
        box(whole, (x, 1.10, 1.00), (0.05, 0.08, 0.30), IRON, 0.01, 1)
    revolve(whole, [(0.10, 0.36), (0.115, 0.36), (0.115, 0.45), (0.10, 0.45)], IRON, "x", c, 18)
    tube(whole, [(0.41, 1.265, 1.00), (0.50, 1.24, 0.98), (0.50, 1.12, 0.90), (0.42, 1.04, 0.80)], 0.011, RUB, 6)
    v.letters("Body", "QUILLAN", (-0.593, 0.83, 1.02), 0.085, "left", IVORY_, 1.15)
    v.letters("Body", "QUILLAN", (0.593, 0.83, 1.02), 0.085, "right", IVORY_, 1.15)
    v.letters("Trunk", "LIMPET", (0, 1.00, 1.335), 0.07, "rear", IVORY_, 1.2)
    for x, y in ((0.40, 0.50), (0.40, 0.62)):
        box(v.h("Body"), (0.386, y, -0.30), (0.02, 0.03, 0.30), IRON, 0.005, 1)


def make_limpet(spec):
    parts = assemble(spec, _limpet, [(0.50, LP_R, LP_F), (0.50, LP_R, LP_B)])
    origins = {"Steering": LP_WHEEL, "Hood": (0, 0.55, 0.58), "Trunk": (0, 0.55, 1.37), "DoorL": (-0.45, 0.9, 0.50), "DoorR": (0.45, 0.9, 0.50),
               "BumperF": (0, 0.30, -1.03), "BumperR": (0, 0.32, 1.34), "Mast": (0, 0, 0), "Tines": (0, 0, 0)}
    solids = {"HullLower": np.concatenate([block(0.62, (0.24, 1.0), (-1.05, 1.28)), block(0.45, (0.30, 1.08), (1.20, 1.375))]),
              "HullGuard": np.concatenate([block(0.50, (0.98,), (-0.74, 0.94)), block(0.48, (2.18,), (-0.42, 0.68))]),
              "HullMast": block(0.50, (0.28, 2.15), (-1.375, -1.0))}
    return parts, origins, solids


LIMPET = dict(id="forklift", name="Quillan Limpet", length=2.75, radius=LP_R, rim=0.185, tyre=0.20, track=1.0, arch=0.4, wheel="steel", rim_look=Look("d9d3bf", 0.0, 0.5),
              front=LP_F, rear=LP_B, make=make_limpet)

PORT_DESIGNS = [LONGSHANKS, LIMPET]
