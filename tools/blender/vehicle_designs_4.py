"""The two that only the phone brings: the Shearwater, a supercar, and the Hammerman, a truck with a rocket. See vehicle_designs.py."""
from vehicle_designs_3 import *  # noqa: F403

CARBON = Look("121416", 0.25, 0.38)
IRON = Look("4b4f52", 0.85, 0.55)
SCORCHED = Look("5a4636", 0.9, 0.42)
BLUED = Look("4a5570", 0.95, 0.30)
SOOT = Look("0b0a0a", 0.1, 0.9)
FROSTED = Look("dfe4e4", 0.05, 0.55)
YELLOW = Look("d9a514", 0.0, 0.45)
CALIPER = Look("c23a18", 0.0, 0.4)


# ================================================================= Astrel Shearwater, supercar

SHEAR_LINE = [(-2.0, 0.530), (-1.36, 0.660), (-0.5, 0.610), (0.4, 0.63), (1.1, 0.78), (1.6, 0.86), (2.2, 0.85)]


def draw_shearwater(v):
    b = v.b
    two_doors(v, 1.74, (2.03, 3.0), None, 0.34, -0.84, 0.22, quarter=False, lean=0.17, radii=(0.03, 0.06, 0.06, 0.05), heel=0.16)
    v.crisp([(z, y) for z, y in SHEAR_LINE if z > -0.6])
    b.panel("Hood", v.wrap([(-0.3, 5.7), (0.44, 5.7, 0.08), (0.62, 6.2, 0.12), (0.66, 6.92, 0.05), (-0.3, 6.92)]), "uv", under=True)
    # Two long nostrils in the bonnet let the air from the nose out over the car.
    vent = v.wrap([(0.16, 5.98, 0.03), (0.36, 5.98, 0.05), (0.46, 6.62, 0.05), (0.26, 6.62, 0.03)])
    b.recess(vent, "uv", 0.05, BLACK, CARBON)
    b.panel("Trunk", v.wrap([(-0.3, 6.0), (0.62, 6.0, 0.08), (0.74, 6.9, 0.05), (0.80, 7.97, 0.08), (-0.3, 7.97)], rear=True), "uv", under=False)
    b.window(v.screen(3.56, 7.08, 7.90, 0.06, rear=True), "uv", node="Trunk", frit=0.03)
    if not v.far:
        for k in range(6):
            v.rail("Trunk", 7.12 + k * 0.13, 3.62, 5.0, 0.045, CARBON, 0.014, 0.004)
    # Deep intake that eats into the flank behind the door, with a blade standing in front of it.
    intake = rounded([(0.44, 0.33, 0.03), (0.80, 0.42, 0.05), (0.90, 0.75, 0.04), (0.50, 0.61, 0.04)], 0.06)
    b.recess(intake, "side", 0.13, BLACK, CARBON)
    if not v.far:
        b.strip(v.h("Body"), [(0.49, 0.36), (0.60, 0.665)], "side", 0.034, CARBON, 0.020, 0.012)
        b.strip(v.h("Body"), [(-0.92, 0.200), (0.0, 0.190), (0.86, 0.200)], "side", 0.07, CARBON, 0.060, -0.01, step=0.2)
    # Face: a beak in the middle, and at each side three slanting strokes like primaries spread in a glide.
    socket = rounded([(0.52, 0.470, 0.02), (1.02, 0.560, 0.03), (1.20, 0.672, 0.03), (0.98, 0.655, 0.03), (0.60, 0.560, 0.03)], 0.05)
    pocket(v, "Body", socket, "front", 0.07, GLOSS)
    for k in range(3):
        x = 0.64 + k * 0.155
        y = 0.502 + k * 0.034
        line(v, "LightsFront", [(x, y), (x + 0.115, y + 0.072)], "front", 0.020, WHITE_LAMP, -0.038)
        v.projector("LightsFront", (x + 0.045, y + 0.020), "front", 0.022, 0.034)
    line(v, "LightsFront", [(1.07, 0.606), (1.14, 0.645)], "front", 0.012, AMBER, -0.034)
    b.panel("BumperF", rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.44, 0.05), (1.06, 0.45, 0.06), (0.52, 0.42, 0.06), (0.34, 0.480, 0.06), (-0.3, 0.500)], 0.07), "front", under=True)
    cheek = rounded([(0.30, 0.205, 0.04), (1.02, 0.215, 0.05), (0.98, 0.400, 0.05), (0.56, 0.375, 0.06)], 0.06)
    b.recess(cheek, "front", 0.12, BLACK, CARBON)
    if not v.far:
        b.strip(v.h("BumperF"), [(0.52, 0.292), (1.00, 0.312)], "front", 0.018, PAINT_LOOK, 0.03, -0.055)
        b.strip(v.h("BumperF"), [(0, 0.135), (0.7, 0.135), (1.20, 0.150)], "front", 0.05, CARBON, 0.095, 0.0, step=0.10)
        for y in (0.285, 0.385):  # small wings on the corners
            pos, nor = b.at((-1.86, y), "side")
            box(v.h("BumperF"), pos + [0.045, 0, 0], (0.12, 0.010, 0.17), CARBON, 0.004, 1, euler(x=10, z=6))
    v.badge("BumperF", (0, 0.44), "front", "kite", 0.032, reverse=True)
    # Tail: open black grille across the whole width, a lamp stroke that falls to each side, two pipes in the middle.
    band = rounded([(-0.25, 0.560), (0.86, 0.560, 0.05), (1.08, 0.640, 0.04), (1.05, 0.800, 0.05), (-0.25, 0.800)], 0.06)
    b.recess(band, "rear", 0.07, BLACK, CARBON, (0, 0, -1.0))
    v.bars("Body", band, "rear", [0.60, 0.64, 0.68, 0.72], 0.045, 0.010, CARBON)
    for k in range(3):
        x = 0.52 + k * 0.165
        line(v, "LightsRear", [(x, 0.776), (x + 0.135, 0.700 + k * 0.004)], "rear", 0.026, RED if k != 1 else STOP, -0.045, 0.014)
    line(v, "LightsRear", [(0.0, 0.776), (0.50, 0.776)], "rear", 0.010, RED, -0.045, 0.014)
    line(v, "LightsRear", [(0.94, 0.660), (1.03, 0.672)], "rear", 0.018, AMBER, -0.045, 0.014)
    b.panel("BumperR", rounded([(-0.3, 0.05), (1.40, 0.05), (1.40, 0.48, 0.05), (1.0, 0.52, 0.06), (-0.3, 0.52)], 0.07), "rear", under=True)
    diffuser = rounded([(-0.25, 0.13), (0.78, 0.13, 0.03), (0.90, 0.400, 0.05), (-0.25, 0.430)], 0.06)
    b.recess(diffuser, "rear", 0.14, BLACK, CARBON, (0, 0, -1.0))
    if not v.far:
        for x in (0.26, 0.42, 0.58, 0.74):
            pos, _ = b.at((x, 0.26), "rear")
            box(v.h("BumperR"), pos + [0, 0.0, -0.06], (0.014, 0.23, 0.26), CARBON, 0.005, 1, euler(x=-14))
        line(v, "LightsRear", [(0.0, 0.200), (0.07, 0.200)], "rear", 0.030, BACKUP, 0.010)
    v.badge("Body", (0, 0.835), "rear", "kite", 0.032)
    dress(v, "SHRW 1", 0.30, 0.470, "BumperR", [], -0.72, mirror_look=CARBON, mirror_size=(0.19, 0.095, 0.11))
    # The wing hangs from two swan necks, wide and thin like the bird's.
    wing = v.w("Trunk")

    def sweep(q, p):
        out = np.abs(p[..., 0:1] + q[..., 0:1] * 0)
        p[..., 2:3] += 0.05 * out ** 2
        p[..., 1] *= 1 - 0.35 * np.clip(q[..., 2], 0, 1)
        return p
    for side in (-1, 1):
        box(wing, (side * 0.465, 1.200, 2.06), (0.93, 0.030, 0.30), CARBON, 0.012, 1 if v.far else 2, euler(x=8), sweep)
        box(wing, (side * 0.935, 1.165, 2.07), (0.014, 0.14, 0.34), PAINT_LOOK, 0.006, 1, euler(x=6))
        if v.far:
            box(wing, (side * 0.42, 1.03, 1.93), (0.03, 0.32, 0.08), CARBON, 0.008)
        else:
            tube(wing, [(side * 0.42, 0.88, 1.74), (side * 0.42, 1.05, 1.76), (side * 0.42, 1.20, 1.86), (side * 0.42, 1.245, 1.98), (side * 0.42, 1.215, 2.05)], [0.022, 0.020, 0.018, 0.016, 0.012], CARBON, 7)
            box(wing, (side * 0.465, 1.238, 2.205), (0.92, 0.030, 0.014), PAINT_LOOK, 0.005, 1, euler(x=8))
    if not v.far:
        # Scoop on the roof that feeds the engine and runs back as a fin.
        roof = v.shell.sample(np.array([[v.u_of(("z", 0.1), 9.0), v.shell.v_at(11)]]), False)[0]
        fin = v.w("Trunk")
        prism(fin, [(0.62, roof[1] - 0.22), (0.62, roof[1] - 0.045), (0.95, roof[1] - 0.05), (1.72, 0.97), (1.72, 0.86)], "x", -0.008, 0.008, CARBON)
    exhaust(v, 0.085, 0.630, 0.062, look=BLUED, out=0.030)


SHEARWATER = dict(
    id="supercar", name="Astrel Shearwater", length=4.62, radius=0.350, rim=0.275, tyre=0.285, track=1.640, arch=0.375, wheel="blade", rim_look=DARK_CHROME,
    front=-1.36, rear=1.34, door_span=(-0.85, 0.32), hinge_hood=(0, 0.80, -1.20), hinge_trunk=(0, 1.02, 0.50), hinge_door=(0.96, 0.5, -0.87), belt=7,
    sculpt=[flare(-1.36, 0.35, 0.375, 0.050, 0.12), flare(1.34, 0.35, 0.375, 0.060, 0.24), ridge(SHEAR_LINE, 0.026, 0.05, 0.15, -1.0, 2.2, 0.5), scoop(-1.0, 1.0, 0.20, 0.60, 0.085, 0.42)],
    crown_front=0.0, crown_rear=0.0, hull_floor=0.2, liner="1c1d20",
    rings=[
        Ring(-2.15, 2.10, 0.83, [(-2.1, 0.115), (-1.3, 0.110), (1.3, 0.110), (2.1, 0.19)], 0.66, 2.4, 0.40, 3.0),
        Ring(-2.27, 2.22, 0.920, [(-2.2, 0.140), (-1.3, 0.130), (1.3, 0.130), (2.2, 0.22)], 0.70, 2.4, 0.40, 3.1, r=0.025),
        Ring(-2.30, 2.27, 0.955, [(-2.2, 0.23), (0, 0.23), (2.2, 0.35)], 0.74, 2.4, 0.40, 3.1),
        Ring(-2.30, 2.31, 0.970, [(-2.2, 0.34), (0, 0.38), (2.2, 0.53)], 0.78, 2.4, 0.42, 3.1),
        Ring(-2.24, 2.31, 0.965, [(-2.2, 0.42), (-1.75, 0.58), (-1.36, 0.66), (0, 0.55), (1.3, 0.70), (2.2, 0.75)], 0.80, 2.4, 0.44, 3.0),
        Ring(-2.10, 2.29, 0.940, [(-2.1, 0.485), (-1.75, 0.705), (-1.36, 0.825), (-0.5, 0.715), (0.3, 0.70), (1.3, 0.865), (2.2, 0.870)], 0.80, 2.4, 0.46, 2.9, cf=0.01, r=0.04),
        Ring(-1.94, 2.22, 0.860, [(-2.0, 0.555), (-1.75, 0.745), (-1.36, 0.860), (-0.5, 0.755), (0.3, 0.745), (1.3, 0.905), (2.2, 0.910)], 0.76, 2.4, 0.46, 2.9, cf=0.0, r=0.05),
        *cabin(Ring(-1.26, 1.72, 0.760, [(-1.3, 0.770), (-0.6, 0.775), (0.3, 0.785), (1.0, 0.850), (1.7, 0.915)], 0.62, 2.2, 1.05, 2.2, cf=0.04, cr=0.02, r=0.035),
               Ring(-0.46, 0.38, 0.530, [(-0.5, 1.000), (-0.1, 1.035), (0.3, 1.020), (0.6, 0.985)], 0.28, 2.3, 0.32, 2.2, cf=0.03, cr=0.02, r=0.05), 0.048, 0.08, 0.08),
    ],
    interior=dict(firewall=-0.98, back=0.52, half=0.72, dash_y=0.765, wheel_z=-0.290, dash_z=-0.72, rows=[-0.17], hip=0.255, floor=0.15, seat_h=0.54, seat_w=0.46, lean=28, seat="17181b", accent="d0581e", dash="15161a", column=-16, bulkhead=(0.56, 0.18, 0.80)),
    seat_x=0.35, silencer=0.0, draw=draw_shearwater)


# ================================================================= Dunmarrow Hammerman, truck with a rocket

DZ = 0.35  # the Stevedore's cab, set back to make room for the plough
PLOUGH_X, PLOUGH_Y0, PLOUGH_Y1, PLOUGH_TIP, PLOUGH_END = 1.19, 0.27, 1.13, -4.02, -3.66
ROCKET_Y, ROCKET_R, ROCKET_Z0, ROCKET_Z1 = 1.98, 0.60, -1.05, 2.45
THROAT_R, MOUTH_R, MOUTH_Z = 0.26, 0.60, 3.96
DECK = 1.02


def _plough(v):
    """Two hollow steel blades that meet in a point, so that whatever it strikes goes off to a side."""
    part = v.h("BumperF")
    across = np.linspace(0, 1, 3 if v.far else 9)
    up = np.linspace(0, 1, 4 if v.far else 11)
    s, t = np.meshgrid(across, up, indexing="ij")

    def sheet(back):
        x = s * PLOUGH_X
        y = PLOUGH_Y0 + (PLOUGH_Y1 - PLOUGH_Y0) * t * (1 + 0.10 * s)
        z = PLOUGH_TIP + (PLOUGH_END - PLOUGH_TIP) * s + 0.17 * np.sin(t * math.pi * 0.85) + back
        p = np.stack([x, y, z], -1)
        n = np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1))
        n *= np.sign(-n[..., 2:]) if back == 0 else np.sign(n[..., 2:])
        return p, n / np.linalg.norm(n, axis=-1, keepdims=True)
    p, n = sheet(0.0)
    part.grid(p, n, IRON)
    q, m = sheet(0.05)
    part.grid(q, m, UNDER)
    for a, c, look, r in ((p[:, 0], q[:, 0], STEEL, 0.034), (p[:, -1], q[:, -1], PAINT_LOOK, 0.040), (p[-1], q[-1], PAINT_LOOK, 0.034)):
        tube(part, (a + c) / 2, r, look, 5 if v.far else 8)
    tube(v.w("BumperF"), [(0, y, z - 0.005) for y, z in zip(p[0, :, 1], p[0, :, 2])], 0.030, STEEL, 5 if v.far else 8)
    if v.far:
        return
    for k in range(4):  # hazard strokes along the upper edge
        a = 0.10 + k * 0.235
        i = np.array([[a, 0.80], [a + 0.11, 0.80], [a + 0.165, 0.965], [a + 0.055, 0.965]])

        def on(sv, tv):
            return np.array([sv * PLOUGH_X, PLOUGH_Y0 + (PLOUGH_Y1 - PLOUGH_Y0) * tv * (1 + 0.10 * sv),
                             PLOUGH_TIP + (PLOUGH_END - PLOUGH_TIP) * sv + 0.17 * math.sin(tv * math.pi * 0.85) - 0.006])
        c = [on(*k2) for k2 in i]
        face = np.cross(c[1] - c[0], c[2] - c[0])
        face *= -np.sign(face[2]) / np.linalg.norm(face)
        part.add([[c[0], c[1], c[2]], [c[0], c[2], c[3]]], np.broadcast_to(face, (2, 3, 3)), YELLOW)
    for f in (0.30, 0.62, 0.92):  # ribs and arms behind it
        x = f * PLOUGH_X
        z = PLOUGH_TIP + (PLOUGH_END - PLOUGH_TIP) * f
        box(part, (x, 0.70, z + 0.31), (0.03, 0.72, 0.14), UNDER, 0.006)
    for y in (0.52, 0.86):
        box(part, (0.52, y, -3.36), (0.13, 0.13, 0.50), UNDER, 0.02)
    for x in np.linspace(0.12, 1.08, 6):  # bolts of the cutting edge
        f = x / PLOUGH_X
        z = PLOUGH_TIP + (PLOUGH_END - PLOUGH_TIP) * f + 0.17 * math.sin(0.09 * math.pi * 0.85)
        revolve(part, [(0.020, 0.004), (0.020, -0.012), (0.001, -0.014)], SATIN, "z", (x, PLOUGH_Y0 + 0.08, z), 6)


def _rocket(v):
    """The rocket lies on a cradle behind the cab: a painted case, bands, pumps, and a bell that has seen use."""
    whole, half = v.w("Body"), v.h("Body")
    sides = 12 if v.far else 36
    at = (0, ROCKET_Y, 0)
    # Case with a domed front end
    dome = [(0.001, ROCKET_Z0 - 0.30), (ROCKET_R * 0.42, ROCKET_Z0 - 0.265), (ROCKET_R * 0.76, ROCKET_Z0 - 0.16), (ROCKET_R * 0.95, ROCKET_Z0 - 0.04), (ROCKET_R, ROCKET_Z0 + 0.10)]
    revolve(whole, [*dome, (ROCKET_R, ROCKET_Z1 - 0.10), (ROCKET_R * 0.90, ROCKET_Z1 + 0.03), (0.42, ROCKET_Z1 + 0.10), (THROAT_R + 0.03, ROCKET_Z1 + 0.13)], FROSTED, "z", at, sides)
    for z, wide, look in ((-0.62, 0.10, STEEL), (2.02, 0.10, STEEL), (-0.30, 0.34, PAINT_LOOK), (1.55, 0.34, PAINT_LOOK)):
        lift = 0.012 if look is PAINT_LOOK else 0.028
        revolve(whole, [(ROCKET_R - 0.01, z - wide / 2), (ROCKET_R + lift, z - wide / 2), (ROCKET_R + lift, z + wide / 2), (ROCKET_R - 0.01, z + wide / 2)], look, "z", at, sides)
    # Bell: blued near the throat, scorched at the mouth, black inside
    t = np.linspace(0, 1, 5 if v.far else 12)
    r = THROAT_R + (MOUTH_R - THROAT_R) * np.sin(t * math.pi / 2) ** 0.85
    z = ROCKET_Z1 + 0.12 + (MOUTH_Z - ROCKET_Z1 - 0.12) * t
    cut = len(t) // 2
    revolve(whole, list(zip(r[:cut + 1], z[:cut + 1])), BLUED, "z", at, sides)
    revolve(whole, list(zip(r[cut:], z[cut:])), SCORCHED, "z", at, sides)
    revolve(whole, [(MOUTH_R, MOUTH_Z), (MOUTH_R - 0.03, MOUTH_Z)], STEEL, "z", at, sides)
    revolve(whole, list(zip(r[::-1] - 0.03, z[::-1])), SOOT, "z", at, sides)
    revolve(whole, [(THROAT_R - 0.03, z[0]), (0.001, z[0])], SOOT, "z", at, sides)
    if not v.far:
        for k in range(1, 9, 2):  # cooling hoops
            tube(whole, [(r[k] * math.cos(a) + 0, ROCKET_Y + r[k] * math.sin(a), z[k]) for a in np.linspace(0, math.tau, 28, endpoint=False)], 0.013, STEEL, 5, closed=True)
        for a in np.radians(np.arange(20, 380, 40)):  # pipes from the case down the bell
            c, s = math.cos(a), math.sin(a)
            tube(whole, [(c * 0.50, ROCKET_Y + s * 0.50, ROCKET_Z1 + 0.02), (c * 0.46, ROCKET_Y + s * 0.46, ROCKET_Z1 + 0.20), (c * (r[3] + 0.03), ROCKET_Y + s * (r[3] + 0.03), z[3])], 0.018, SATIN, 6)
        revolve(half, [(0.001, 2.02), (0.10, 2.05), (0.13, 2.12), (0.13, 2.34), (0.10, 2.41), (0.001, 2.44)], SATIN, "z", (0.52, ROCKET_Y - 0.50, 0), 16)  # pumps
        tube(half, [(0.52, ROCKET_Y - 0.50, 2.42), (0.50, ROCKET_Y - 0.36, 2.62), (0.34, ROCKET_Y - 0.14, 2.72)], 0.045, BLUED, 8)
        v.letters("Body", "HAMMERMAN", (-ROCKET_R - 0.004, ROCKET_Y - 0.08, 0.62), 0.150, "left", INK, 1.05)
        v.letters("Body", "HAMMERMAN", (ROCKET_R + 0.004, ROCKET_Y - 0.08, 0.62), 0.150, "right", INK, 1.05)
    # Cradle, and struts that carry the push into the frame
    for z0 in (-0.62, 0.70, 2.02):
        box(half, (0.42, DECK + 0.26, z0), (0.10, 0.62, 0.12), IRON, 0.02, 1, euler(z=24))
        box(whole, (0, DECK + 0.10, z0), (1.36, 0.16, 0.16), IRON, 0.02)
    tube(half, [(1.00, DECK + 0.06, -1.10), (0.62, ROCKET_Y - 0.08, -0.30)], 0.045, PAINT_LOOK, 5 if v.far else 8)
    tube(half, [(1.00, DECK + 0.06, 3.10), (0.62, ROCKET_Y + 0.02, 2.02)], 0.045, PAINT_LOOK, 5 if v.far else 8)
    # The hood over the igniters: it can be knocked loose, like a boot lid.
    lid = v.w("Trunk")
    a = np.radians(np.linspace(40, 140, 5 if v.far else 12))
    for rr, sign in ((ROCKET_R + 0.075, 1.0), (ROCKET_R + 0.055, -1.0)):
        ring = np.stack([np.cos(a), np.sin(a), 0 * a], 1)
        p = np.stack([ring * rr + [0, ROCKET_Y, zz] for zz in (-0.06, 1.32)], 1)
        lid.grid(p, np.repeat((ring * sign)[:, None], 2, 1), PAINT_LOOK if sign > 0 else UNDER)
    for zz in (-0.06, 1.32):
        tube(lid, [(math.cos(k) * (ROCKET_R + 0.065), ROCKET_Y + math.sin(k) * (ROCKET_R + 0.065), zz) for k in a], 0.016, STEEL, 5)
    if not v.far:
        for x in (-0.16, 0.0, 0.16):
            box(lid, (x, ROCKET_Y + ROCKET_R + 0.075, 0.62), (0.07, 0.03, 0.80), BLACK, 0.012)


def _side_tanks(v):
    half = v.h("Body")
    sides = 10 if v.far else 24
    at = (0.90, DECK + 0.36, 0)
    revolve(half, [(0.001, -1.00), (0.17, -0.96), (0.24, -0.84), (0.24, 1.20), (0.17, 1.32), (0.001, 1.36)], SATIN, "z", at, sides)
    if v.far:
        return
    for z in (-0.62, 0.18, 0.98):
        revolve(half, [(0.235, z - 0.03), (0.252, z - 0.03), (0.252, z + 0.03), (0.235, z + 0.03)], UNDER, "z", at, sides)
        box(half, (0.90, DECK + 0.08, z), (0.36, 0.14, 0.10), IRON, 0.015)
    tube(half, [(0.90, DECK + 0.36, 1.34), (0.90, DECK + 0.38, 1.62), (0.74, DECK + 0.46, 1.90), (0.56, ROCKET_Y - 0.50, 2.06)], 0.035, FROSTED, 8)
    revolve(half, [(0.001, -0.02), (0.07, -0.015), (0.07, 0.015), (0.001, 0.02)], CALIPER, "x", (1.150, DECK + 0.36, 0.58), 14)  # a valve wheel


def _hammer_chassis(v):
    half, whole, s = v.h("Body"), v.w("Body"), v.s
    r, w = s["radius"], s["tyre"]
    # Ballast: slabs of steel in two courses on the frame. This is where the thirty tonnes are.
    box(whole, (0, DECK - 0.08, 1.12), (2.32, 0.16, 5.60), IRON, 0.02)
    if v.far:
        box(half, (1.10, 0.72, -0.35), (0.10, 0.44, 2.6), PAINT_LOOK, 0.02)
    else:
        for z in np.arange(-1.35, 3.8, 0.70):
            box(half, (1.155, DECK - 0.08, z), (0.03, 0.10, 0.62), STEEL, 0.012)
            for d in (-0.24, 0.24):
                revolve(half, [(0.022, 0.0), (0.022, 0.018), (0.001, 0.02)], SATIN, "x", (1.165, DECK - 0.08, z + d), 6)
        # Armoured skirts between the wheels
        for z0, z1 in ((-1.42, -0.42), (-0.38, 0.62), (0.66, 1.16)):
            box(half, (1.12, 0.70, (z0 + z1) / 2), (0.06, 0.52, z1 - z0), PAINT_LOOK, 0.015, 1)
            box(half, (1.152, 0.50, (z0 + z1) / 2), (0.012, 0.05, z1 - z0 - 0.08), YELLOW, 0.004)
            for z in (z0 + 0.08, z1 - 0.08):
                for y in (0.52, 0.88):
                    revolve(half, [(0.020, 0.0), (0.020, 0.014), (0.001, 0.016)], SATIN, "x", (1.15, y, z), 6)
        box(whole, (0, 0.62, -1.62), (1.70, 0.5, 0.05), UNDER, 0.02)
        box(half, (0.845, 0.34, s["rear"] + 0.68), (0.60, 0.44, 0.016), Look("101112", 0, 0.8), 0.004)
        for z in (-1.35, 0.4, 3.3):
            box(v.h("LightsFront"), (1.172, DECK - 0.01, z), (0.014, 0.03, 0.09), lamp(RUNNING, "ffab3d"), 0.006, 1)
    inner = Part()
    revolve(inner, [(s["rim"], -w * 0.45), (r - 0.02, -w * 0.47), (r, -w * 0.36), (r, w * 0.36), (r - 0.02, w * 0.47), (s["rim"], w * 0.45)], Look("17181a", 0, 0.86), sides=14 if v.far else 28)
    half.merge(inner, matrix=(np.eye(3), (s["track"] / 2 - w - 0.03, r, s["rear"])))
    v.mudguard("Body", s["rear"], r, 0.50, 1.16, r + 0.05, 4, 62, IRON)
    v.mudguard("Body", s["rear"], r, 0.50, 1.16, r + 0.05, 118, 176, IRON)
    # Between cab and rocket: a wall of steel with a stack at each side
    box(whole, (0, 1.86, -1.56), (2.10, 1.66, 0.09), IRON, 0.02)
    for x in (0.86,):
        tube(half, [(x, DECK, -1.40), (x, 2.60, -1.40), (x, 2.94, -1.38), (x, 3.10, -1.26)], [0.085, 0.085, 0.080, 0.080], CHROME if not v.far else SATIN, 7 if v.far else 14)
        if not v.far:
            for y in (1.5, 1.8, 2.1, 2.4):
                revolve(half, [(0.088, -0.03), (0.105, -0.03), (0.105, 0.03), (0.088, 0.03)], UNDER, "y", (x, y, -1.40), 14)
    # Tail: a blast plate under the bell, lamps kept low and out of the flame
    z = 3.86
    box(whole, (0, 0.80, z - 0.06), (2.28, 0.26, 0.12), IRON, 0.02)
    lamp_block(v, 0.92, 0.80, z, [(0.055, AMBER), (0.060, STOP), (0.055, RED)], 0.30)
    box(v.h("LightsRear"), (0.66, 0.80, z + 0.01), (0.13, 0.10, 0.025), BACKUP, 0.01, 1)
    v.plate("Body", 0.80, "HMR 30", "rear", z=z + 0.005)
    bar = v.w("BumperR")
    box(bar, (0, 0.50, z - 0.06), (2.28, 0.18, 0.14), PAINT_LOOK, 0.03, 1)
    if not v.far:
        for k in range(5):
            box(v.h("BumperR"), (0.18 + k * 0.215, 0.50, z + 0.012), (0.10, 0.15, 0.006), YELLOW, 0.002, 1)
        for x in (-0.42, 0.42):
            box(bar, (x, 0.62, z - 0.12), (0.09, 0.28, 0.07), UNDER, 0.01)


def draw_hammerman(v):
    b = v.b
    b.window(v.screen(1.70, 7.08, 7.95, 0.07), "uv", frit=0.045)
    split, front = -2.27 + DZ, -3.47 + DZ
    door = rounded([(front, 0.82, 0.05), (front + 0.10, 0.82, 0.05), (front + 0.26, 1.16, 0.12), (split, 1.17, 0.06), (split, v.y(split, 1.02), 0.06),
                    (*v.zy(2.02, 8.04), 0.10), (*v.zy(1.97, 6.98), 0.05), (front - 0.01, 1.30, 0.10)], 0.09)
    b.panel("DoorL", door)
    b.window(v.glass([(2.09, 7.12, 0.03), (("z", split - 0.10), 7.12, 0.05), (("z", split - 0.10), 7.82, 0.07), (2.09, 7.82, 0.10)]), "uv", node="DoorL")
    b.panel("Hood", rounded([(-0.3, 1.02), (0.96, 1.02, 0.06), (0.92, 1.66, 0.08), (-0.3, 1.66)], 0.10), "front", under=True)
    # Face: an anvil's outline cut into the plate, slats behind it.
    anvil = rounded([(-0.25, 1.16), (0.30, 1.16, 0.03), (0.24, 1.30, 0.04), (0.62, 1.40, 0.03), (0.66, 1.52, 0.03), (-0.25, 1.52)], 0.06)
    b.recess(anvil, "front", 0.06, BLACK, STEEL)
    v.bars("Hood", anvil, "front", [1.22, 1.29, 1.36, 1.43, 1.49], 0.035, 0.022, IRON)
    v.badge("Hood", (0, 1.595), "front", "bars", 0.050, SATIN, reverse=True)
    for x in (0.80, 1.00):
        v.projector("LightsFront", (x, 1.34), "front", 0.078, 0.010)
    line(v, "LightsFront", [(0.72, 1.235), (1.10, 1.245)], "front", 0.026, AMBER, 0.004)
    v.plate("Hood", 1.085, "HMR 30", "front")
    v.handles([("DoorL", -2.42 + DZ, 1.42)])
    v.mirror(-3.28 + DZ, v.y(-3.28 + DZ, 0.42), (0.18, 0.44, 0.12), TRIM, 0.14)
    v.wipers()
    if not v.far:
        body = v.w("Body")
        # Bars over the windscreen, following its curve
        for t in (7.22, 7.45, 7.68):
            p, n = v.shell.sample(np.stack([np.linspace(0, v.u_of(1.72, 7.4), 8), np.full(8, v.shell.v_at(t))], 1))
            p, n = (np.concatenate([q[:0:-1] * [-1, 1, 1], q]) for q in (p, n))
            tube(body, p + n * 0.075, 0.017, STEEL, 7)
            for k in (0, 7, 14):
                tube(body, [p[k], p[k] + n[k] * 0.08], 0.014, STEEL, 6)
        bar = np.array([(x, 2.80, -3.00 + DZ - 0.03 * (1 - x * x)) for x in np.linspace(-0.92, 0.92, 9)])
        tube(body, bar, 0.030, TRIM, 8)
        for x in (-0.80, -0.40, 0.0, 0.40, 0.80):  # five lamps on the roof
            revolve(body, [(0.001, 0.085), (0.085, 0.06), (0.105, 0.0), (0.105, -0.05)], TRIM, "z", (x, 2.86, -3.02 + DZ), 16)
            revolve(v.w("LightsFront"), [(0.098, -0.048), (0.05, -0.060), (0.001, -0.064)], Look("e6edf5", 0.85, 0.10, HEAD), "z", (x, 2.86, -3.02 + DZ), 16)
        for x in (-0.86, 0.86):
            tube(body, [(x, 2.62, -2.98 + DZ), (x, 2.80, -3.0 + DZ)], 0.022, TRIM, 6)
        tube(v.h("Body"), [(1.125, 1.24, -2.12 + DZ), (1.170, 1.27, -2.12 + DZ), (1.170, 1.84, -2.12 + DZ), (1.125, 1.87, -2.12 + DZ)], 0.014, TRIM, 7)
        for y in (0.52, 0.80):
            box(v.h("Body"), (1.08, y, -3.30 + DZ), (0.16, 0.03, 0.24), TREAD, 0.008)
    _plough(v)
    _hammer_chassis(v)
    _side_tanks(v)
    _rocket(v)


def _plough_hull():
    points = []
    for y in (0.34, 1.20):
        for x in (-1, 1):
            points += [(x * PLOUGH_X, y, PLOUGH_END), (x * PLOUGH_X, y, -3.30), (x * 0.05, y, PLOUGH_TIP)]
    return np.array(points)


HAMMERMAN = dict(
    id="rocket_truck", name="Dunmarrow Hammerman", length=8.0, radius=0.50, rim=0.290, tyre=0.300, track=1.98, arch=0.590, arch_trim=0.06, wheel="steel", rim_look=Look("c9a227", 0.2, 0.45), tyre_sides=36,
    front=-2.70 + DZ, rear=1.95, frame=(-3.45, 3.80, 0.94), door_span=(-3.47 + DZ, -2.27 + DZ), hinge_hood=(0, 1.66, -3.95 + DZ), hinge_trunk=(0, ROCKET_Y + ROCKET_R, -0.06), hinge_door=(1.13, 1.0, -3.48 + DZ),
    sculpt=[scoop(-3.45 + DZ, -2.05 + DZ, 1.24, 1.62, 0.018, 0.12)],
    crown_front=0.02, crown_rear=0.0, bulge=0.012, hull_floor=0.55, mesh=0.17, liner="4c4f52",
    hulls={"HullLoad": ((0, 1.80, 1.12), (2.32, 1.76, 5.64)), "HullPlough": _plough_hull()},
    rings=shifted(STEVEDORE["rings"], DZ),
    interior=dict(firewall=-3.62 + DZ, back=-2.12 + DZ, half=0.98, dash_y=1.76, wheel_z=-2.90 + DZ, dash_z=-3.30 + DZ, rows=[-2.68 + DZ], hip=1.37, floor=1.07, seat_w=0.54, lean=10, seat="26282b", accent="a8641a", column=-40, bulkhead=(-2.12 + DZ, 1.05, 2.62)),
    seat_x=0.60, draw=draw_hammerman)


SPECIAL_DESIGNS = [SHEARWATER, HAMMERMAN]
