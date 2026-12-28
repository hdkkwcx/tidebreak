"""Port Maren's city bus. See vehicle_designs.py.

It has no cab or bonnet of its own, so nothing of it comes from a shell: flat walls with real openings under a bowed roof, two rounded ends, and
an inside to stand and sit in, like the tram's. `make` hands the parts to build_vehicles.py.
"""
from vehicle_designs_6 import *  # noqa: F403

HALF_L, WIDE, CAB_Z = 5.0, 1.25, 4.60      # half its length and width, and where the rounded ends begin
SKIRT, LOW, SILL_Y, HEAD_Y, CANT_Y, TOP_Y = 0.27, 0.36, 0.98, 2.24, 2.55, 2.95  # skirt, floor, window line, their top, ceiling, roof
BUS_DOORS = [(-4.46, -3.26), (-0.60, 0.70)]
DOOR_HEAD = 2.28
EAVE = 2.42                                # where the walls end and the roof begins to bow
WALL_T = 0.06
FRONT_Z, REAR_Z, HUB, ARCH_R = -2.45, 2.35, 0.46, 0.56
PANES_L = [(-4.42, -3.42), (-3.30, -2.16), (-2.08, -0.94), (-0.86, 0.28), (0.36, 1.50), (1.58, 2.72), (2.80, 3.62), (3.70, 4.48)]
PANES_R = [(-3.14, -2.00), (-1.92, -0.72), (0.82, 1.86), (1.94, 2.98), (3.06, 3.72), (3.80, 4.48)]
UPPER = Look("e4dcc4", 0.0, 0.34)          # above the windows
BAND = Look("d9912b", 0.0, 0.36)           # the line's amber
NIGHT = Look("0a0f10", 0.2, 0.08)
PANE = Look("101a18", 0, 0.04, slot=GLASS)
WALLS, CEIL, DECKING = Look("cfcabb", 0.0, 0.7), Look("dcd9cf", 0.0, 0.7), Look("4a5357", 0.0, 0.85)
FRAME = Look("5d6467", 0.0, 0.5)
CLOTH, CLOTH_2 = Look("2c4a63", 0.0, 0.95), Look("b9772a", 0.0, 0.9)
GRAB = Look("e0b52c", 0.05, 0.4)
STEP = Look("e0b52c", 0.0, 0.6)
CARD = Look("24282a", 0.0, 0.75)
SCREEN = Look("0c1a1d", 0, 0.15, RUNNING)
CEILING_LAMP = Look("fff3dd", 0.0, 0.4, RUNNING)
RUB = Look("121314", 0.0, 0.85)

# The roof's bow over half the width, and how far each end stands out in the middle, both by height.
ROOF = [(EAVE, 1.250), (2.56, 1.232), (2.68, 1.170), (2.78, 1.060), (2.86, 0.880), (2.92, 0.600), (2.945, 0.300), (2.95, 0.001)]
WIDTH = pchip(*(np.array(c) for c in zip((0.0, WIDE), (2.30, WIDE), *ROOF)))
FACE = pchip(*(np.array(c) for c in zip((0.2, 0.36), (0.50, 0.40), (0.98, 0.39), (1.6, 0.345), (2.24, 0.27), (2.42, 0.245), (2.62, 0.20), (2.80, 0.12), (2.95, 0.02))))


class CityBus:
    def __init__(self, far=False):
        self.far, self.parts = far, {}

    def at(self, name):
        return self.parts.setdefault("Body" if self.far else name, Part())

    # ------------------------------------------------------------ outside

    def end_point(self, t, y, end):
        """t from the side (0) to the middle (1). A flat face with round corners."""
        a = (1 - t) * math.pi / 2
        x = WIDTH(y) * np.sin(a) ** 0.62
        z = CAB_Z + (0.40 if end < 0 else 0.33) / 0.40 * FACE(y) * np.cos(a) ** 0.62
        return np.stack(np.broadcast_arrays(x, y, end * z), -1)

    def end_at(self, x, y, end):
        """The place on the face beside a given x, and the way out of it."""
        ts = np.linspace(0, 1, 200)
        p = self.end_point(ts, np.full(200, float(y)), end)
        k = float(np.interp(-abs(x), -p[:, 0], ts))
        a, b, c = (self.end_point(np.array(q), np.array(h), end) for q, h in ((k, y), (min(k + 0.01, 1), y), (k, y + 0.01)))
        n = np.cross(b - a, c - a)
        n /= max(np.linalg.norm(n), 1e-9)
        n *= np.sign(n @ np.array([0.2, 0.05, end]))
        return a * [1 if x >= 0 else -1, 1, 1], n * [1 if x >= 0 else -1, 1, 1]

    def sides(self):
        body = self.at("Body")
        steps = 4 if self.far else 9
        for side in (-1, 1):
            panes = [oblong(a, c, SILL_Y, HEAD_Y, 0.05) for a, c in (PANES_R if side > 0 else PANES_L)]
            doors = [np.array([(a, LOW - 0.02), (c, LOW - 0.02), (c, DOOR_HEAD), (a, DOOR_HEAD)]) for a, c in BUS_DOORS] if side > 0 else []
            outline = wall_outline(-CAB_Z, CAB_Z, SKIRT, EAVE, [(FRONT_Z, ARCH_R, HUB), (REAR_Z, ARCH_R, HUB)], steps)
            x = side * WIDE
            prism(body, outline, "x", x - side * WALL_T, x, PAINT_LOOK, ([] if self.far else [*panes]) + doors)
            # The window band: black between the panes, cream over them, the amber line under them.
            stretches = [(-CAB_Z, CAB_Z)] if side < 0 else [(-CAB_Z, BUS_DOORS[0][0]), (BUS_DOORS[0][1], BUS_DOORS[1][0]), (BUS_DOORS[1][1], CAB_Z)]
            for a, c in stretches:
                band = np.array([(a, SILL_Y - 0.05), (c, SILL_Y - 0.05), (c, HEAD_Y + 0.05), (a, HEAD_Y + 0.05)])
                prism(body, band, "x", x, x + side * 0.004, GLOSS, [] if self.far else [p for p in panes if a <= p[:, 0].min() and p[:, 0].max() <= c])
                prism(body, np.array([(a, 0.845), (c, 0.845), (c, 0.925), (a, 0.925)]), "x", x, x + side * 0.004, BAND)
            prism(body, np.array([(-CAB_Z, HEAD_Y + 0.05), (CAB_Z, HEAD_Y + 0.05), (CAB_Z, EAVE), (-CAB_Z, EAVE)]), "x", x, x + side * 0.0035, UPPER)
            for pane in panes:
                if self.far:
                    prism(body, pane, "x", x + side * 0.004, x + side * 0.007, NIGHT)
                else:
                    prism(self.at("Glass"), pane, "x", x - side * 0.020, x - side * 0.014, PANE)
            if self.far:
                continue
            t = np.linspace(-0.10, math.pi + 0.10, 24)
            for hub in (FRONT_Z, REAR_Z):
                tube(body, np.stack([np.full(24, x + side * 0.003), HUB + (ARCH_R + 0.012) * np.sin(t), hub + (ARCH_R + 0.012) * np.cos(t)], 1), 0.018, TRIM, 6)
                # The lining of the arch, open below.
                self.guard(side, hub)
            edges = [(-CAB_Z, FRONT_Z - 0.60), (FRONT_Z + 0.60, REAR_Z - 0.60), (REAR_Z + 0.60, CAB_Z)]
            for a, c in edges:
                box(body, (x + side * 0.004, SKIRT + 0.035, (a + c) / 2), (0.026, 0.075, c - a), TRIM, 0.010, 1)
            for z in (-1.55, 1.35, 4.30):
                box(self.at("LightsFront"), (x + side * 0.006, 0.60, z), (0.014, 0.035, 0.10), lamp(RUNNING, "ffab3d"), 0.006, 1)
            v = Vehicle.__new__(Vehicle)
            v.far, v.whole = False, self.parts
            facing = "left" if side < 0 else "right"
            v.letters("Body", "PORT MAREN BUSES", (x + side * 0.006, 0.70, 0.35 if side < 0 else 1.32), 0.105, facing, UPPER, 1.15) if side < 0 else \
                v.letters("Body", "PORT MAREN BUSES", (x + side * 0.006, 0.70, -1.24), 0.075, facing, UPPER, 1.10)
            self.waves(body, x, side)
            if side > 0:  # the board beside the front door
                prism(body, oblong(-3.12, -2.02, 2.02, 2.23, 0.02), "x", x - 0.004, x + 0.002, NIGHT)

    def waves(self, body, x, side):
        """Three swells in amber and cream towards the rear, on the paint."""
        for k, look in enumerate((BAND, UPPER, BAND)):
            z = np.linspace(3.02, CAB_Z, 26)
            mid = 0.40 + k * 0.125 + 0.035 * np.sin((z - 3.0) * 4.2 + k * 0.7)
            tall = 0.030 * np.clip((z - 3.0) / 0.5, 0.08, 1)
            outline = np.concatenate([np.stack([z, mid - tall], 1), np.stack([z, mid + tall], 1)[::-1]])
            prism(body, outline, "x", x, x + side * 0.004, look)

    def guard(self, side, hub):
        t = np.radians(np.linspace(-6, 186, 16))
        out = np.stack([np.zeros(len(t)), np.sin(t), np.cos(t)], 1)
        part = self.at("Body")
        p = np.stack([out * (ARCH_R + 0.004) + [x, HUB, hub] for x in (side * 0.80, side * (WIDE - 0.03))], 1)
        part.grid(p, np.repeat((-out)[:, None], 2, 1), UNDER)
        disc = np.concatenate([np.stack([hub + (ARCH_R + 0.004) * np.cos(t), HUB + (ARCH_R + 0.004) * np.sin(t)], 1)])
        prism(part, disc, "x", side * 0.80, side * 0.79, UNDER)

    def ends(self):
        ys = np.array([SKIRT, 0.42, SILL_Y, 1.6, HEAD_Y, EAVE, 2.62, 2.80, 2.95]) if self.far else \
            np.array(sorted({SKIRT, 0.34, 0.42, 0.56, 0.70, 0.845, 0.925, SILL_Y, 1.06, *np.linspace(1.06, HEAD_Y, 7), 2.30, EAVE, 2.60, 2.66, 2.72, 2.78, 2.83, 2.87, 2.91, 2.935, 2.95}))
        ts = np.linspace(0, 1, 9) if self.far else np.concatenate([np.linspace(0, 0.30, 12), np.linspace(0.30, 1, 13)[1:]])
        body, glass = self.at("Body"), self.at("Glass")
        for end in (-1, 1):
            low, high = (1.06, 2.30) if end < 0 else (1.22, HEAD_Y)
            for side in (-1, 1):
                p = self.end_point(ts[:, None], ys[None], end) * [side, 1, 1]
                du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
                n = np.cross(du, dv)
                n *= np.where(np.sum(n * [side * 1.0, 0.3, end * 1.0], 2, keepdims=True) < 0, -1, 1)
                size = np.linalg.norm(n, axis=2, keepdims=True)
                n = np.where(size > 1e-9, n / np.maximum(size, 1e-9), [0, 1.0, 0])
                for i in range(len(ts) - 1):
                    m = (ts[i] + ts[i + 1]) / 2
                    for j in range(len(ys) - 1):
                        y = (ys[j] + ys[j + 1]) / 2
                        pillar = m < (0.085 if end < 0 else 0.20)
                        part, look = body, PAINT_LOOK
                        if low < y < high and not pillar:
                            part, look = (body, NIGHT) if self.far else (glass, PANE)
                        elif end < 0 and 2.30 <= y < 2.62:
                            look = GLOSS if m > 0.06 else UPPER  # behind the board
                        elif y > HEAD_Y + 0.05:
                            look = UPPER
                        elif y > SILL_Y - 0.05 and (pillar and end < 0 or y < low and end < 0):
                            look = GLOSS
                        elif 0.845 < y < 0.925:
                            look = BAND
                        elif y < 0.42:
                            look = TRIM
                        part.grid(p[i:i + 2, j:j + 2], n[i:i + 2, j:j + 2], look)

    def roof(self):
        body = self.at("Body")
        ys = np.array([EAVE, 2.62, 2.80, 2.95]) if self.far else np.array([EAVE, 2.50, 2.58, 2.66, 2.72, 2.78, 2.83, 2.87, 2.91, 2.935, 2.95])
        for side in (-1, 1):
            p = np.stack([np.stack([side * WIDTH(ys), ys, np.full(len(ys), z)], 1) for z in (-CAB_Z, 0.0, CAB_Z)])
            slope = np.gradient(WIDTH(ys), ys)
            n = np.stack([np.full(len(ys), side * 1.0), -slope, np.zeros(len(ys))], 1)
            n /= np.linalg.norm(n, axis=1, keepdims=True)
            body.grid(p, np.broadcast_to(n, p.shape), UPPER)
        if self.far:
            return
        box(body, (0, 2.985, 1.75), (1.30, 0.15, 1.90), UPPER, 0.06, 2)  # the cooler
        for k in range(8):
            box(body, (0, 3.062, 1.05 + k * 0.20), (0.96, 0.008, 0.09), TRIM, 0.003)
        for z in (-2.7, -0.8):
            box(body, (0, 2.965, z), (0.74, 0.05, 0.66), UPPER, 0.02, 2)

    def face(self):
        """Lamps, the flap under the windscreen, bumper, wipers, mirrors."""
        for side in (-1, 1):
            for x, y, r, look in ((0.93, 0.60, 0.085, lamp(HEAD, "fffaf0")), (0.72, 0.60, 0.070, lamp(HEAD, "fffaf0"))):
                p, n = self.end_at(side * x, y, -1)
                turn = frame(n)
                bowl = Part()
                revolve(bowl, [(r * 1.28, -0.02), (r * 1.26, 0.012), (r * 1.05, 0.018), (r, 0.004)], TRIM, "z", sides=10 if self.far else 24)
                self.at("Body").merge(bowl, matrix=(turn, p))
                glow = Part()
                revolve(glow, [(r, 0.002), (r * 0.75, 0.018), (0.001, 0.024)], look, "z", sides=10 if self.far else 24)
                self.at("LightsFront").merge(glow, matrix=(turn, p))
            for x, look, size in ((1.10, lamp(SIGNAL_L if side < 0 else SIGNAL_R, "ff9a2e"), (0.10, 0.10, 0.03)), (0.83, WHITE_LAMP, (0.34, 0.022, 0.02))):
                y = 0.60 if x > 1 else 0.735
                p, n = self.end_at(side * x, y, -1)
                box(self.at("LightsFront"), p + n * 0.004, size, look, 0.008, 1, frame(n))
        p, n = self.end_at(0.0, 0.72, -1)
        flap = self.at("Hood")
        rows_ = [self.end_at(x, 0.80, -1) for x in np.linspace(-0.62, 0.62, 13)]
        grid = np.stack([np.stack([q + m * 0.012 - [0, d, 0] for d in (0.0, 0.24)]) for q, m in rows_])
        flap.grid(grid, np.stack([np.stack([m, m]) for q, m in rows_]), PAINT_LOOK)
        box(flap, p + n * 0.012, (0.10, 0.03, 0.02), SATIN, 0.008, 1)
        bar = self.at("BumperF")
        line_ = [self.end_at(x, 0.36, -1)[0] for x in np.linspace(-1.18, 1.18, 17)]
        prof = [q - [0, 0, 0.012] for q in line_]
        tube(bar, prof, 0.075, TRIM, 8)
        if self.far:
            return
        w = Vehicle.__new__(Vehicle)
        plate = np.array([(-0.24, -0.05), (0.24, -0.05), (0.24, 0.05), (-0.24, 0.05)])
        decal(bar, plate, "front", (0, 0.37, -HALF_L - 0.080), PLATE)
        decal(bar, text_outline("PMB 07", 0.066), "front", (0, 0.342, -HALF_L - 0.083), INK)
        for x in (-0.55, 0.45):  # wipers at rest
            a, m = self.end_at(x, 1.03, -1)
            b, k = self.end_at(x + 0.46, 1.17, -1)
            c, q = self.end_at(x - 0.10, 1.14, -1)
            tube(self.at("Body"), [a + m * 0.015, (b + c) / 2 + k * 0.030], 0.009, TRIM, 5)
            tube(self.at("Body"), [c + q * 0.014, (b + c) / 2 + k * 0.016, b + k * 0.014], 0.008, TRIM, 5)
        for side in (-1, 1):  # mirrors hang from the roof like ears
            arm = [(side * 1.16, 2.36, -4.72), (side * 1.32, 2.36, -4.98), (side * 1.36, 2.22, -5.00)]
            tube(self.at("Body"), arm, 0.020, TRIM, 7)
            box(self.at("Body"), (side * 1.37, 1.98, -4.99), (0.20, 0.46, 0.11), TRIM, 0.05, 2)
            box(self.at("Body"), (side * 1.37, 1.98, -4.934), (0.165, 0.42, 0.006), Look("9fb0b4", 1.0, 0.05), 0.002)

    def tail(self):
        z = CAB_Z + 0.33 / 0.40 * 0.40
        for side in (-1, 1):
            for y, look, r in ((1.02, RED, 0.072), (0.84, STOP, 0.072), (0.66, lamp(SIGNAL_L if side < 0 else SIGNAL_R, "ff9a2e"), 0.072), (0.50, BACKUP, 0.050)):
                p, n = self.end_at(side * 1.04, y, 1)
                bowl, glow = Part(), Part()
                revolve(bowl, [(r * 1.22, -0.02), (r * 1.20, 0.010), (r, 0.012), (r, 0.0)], TRIM, "z", sides=10 if self.far else 22)
                revolve(glow, [(r, 0.0), (r * 0.8, 0.014), (0.001, 0.020)], look, "z", sides=10 if self.far else 22)
                self.at("Body").merge(bowl, matrix=(frame(n), p))
                self.at("LightsRear").merge(glow, matrix=(frame(n), p))
            p, n = self.end_at(side * 0.95, 2.50, 1)
            box(self.at("LightsRear"), p + n * 0.004, (0.16, 0.045, 0.02), STOP, 0.008, 1, frame(n))
        lid = self.at("Trunk")
        rows_ = [self.end_at(x, 1.12, 1) for x in np.linspace(-0.80, 0.80, 13)]
        lid.grid(np.stack([np.stack([q + m * 0.014 - [0, d, 0] for d in (0.0, 0.62)]) for q, m in rows_]), np.stack([np.stack([m, m]) for q, m in rows_]), PAINT_LOOK)
        bar = self.at("BumperR")
        tube(bar, [self.end_at(x, 0.36, 1)[0] + [0, 0, 0.004] for x in np.linspace(-1.18, 1.18, 15)], 0.070, TRIM, 8)
        if self.far:
            return
        for k in range(7):
            q, m = self.end_at(0.0, 0.60 + k * 0.055, 1)
            box(lid, q + m * 0.018, (1.16, 0.020, 0.014), TRIM, 0.004)
        end = self.end_at(0.0, 0.37, 1)[0][2]
        decal(bar, np.array([(-0.24, -0.05), (0.24, -0.05), (0.24, 0.05), (-0.24, 0.05)]), "rear", (0, 0.37, end + 0.078), PLATE)
        decal(bar, text_outline("PMB 07", 0.066), "rear", (0, 0.342, end + 0.081), INK)
        q, m = self.end_at(0.0, 1.06, 1)
        decal(self.at("Trunk"), text_outline("DUNMARROW", 0.045), "rear", q + m * 0.018 + [0, -0.005, 0.002], UPPER)

    def underneath(self):
        body = self.at("Body")
        half = ARCH_R + 0.02
        for a, c in ((-CAB_Z - 0.2, FRONT_Z - half), (FRONT_Z + half, REAR_Z - half), (REAR_Z + half, CAB_Z + 0.2)):
            box(body, (0, LOW - 0.045, (a + c) / 2), (2.38, 0.05, c - a), UNDER, 0.004)
        for hub in (FRONT_Z, REAR_Z):
            box(body, (0, LOW - 0.045, hub), (1.58, 0.05, half * 2), UNDER, 0.004)
            if not self.far:
                tube(body, [(-0.95, HUB - 0.12, hub), (0.95, HUB - 0.12, hub)], 0.05, STEEL, 8)

    # ------------------------------------------------------------ doors

    def doors(self):
        for (z0, z1), which in zip(BUS_DOORS, "AB"):
            mid = (z0 + z1) / 2
            if not self.far:
                body = self.at("Body")
                for z, s in ((z0, 1), (z1, -1)):
                    box(body, (WIDE - 0.035, (LOW + DOOR_HEAD) / 2, z + s * 0.010), (0.075, DOOR_HEAD - LOW, 0.024), TRIM, 0.004)
                box(body, (WIDE - 0.045, DOOR_HEAD + 0.012, mid), (0.09, 0.03, z1 - z0), TRIM, 0.004)
                box(body, (WIDE - 0.045, LOW - 0.014, mid), (0.098, 0.030, z1 - z0), STEP, 0.004)
            for name, a, c in (("Leaf%sF" % which, z0 + 0.024, mid - 0.004), ("Leaf%sR" % which, mid + 0.004, z1 - 0.024)):
                part = self.at(name)
                shape = oblong(a, c, LOW + 0.012, DOOR_HEAD - 0.012, 0.02)
                pane = oblong(a + 0.055, c - 0.055, 0.52, 2.16, 0.05)
                x = WIDE - 0.030
                prism(part, shape, "x", x - 0.016, x + 0.016, GLOSS, [] if self.far else [pane])
                if self.far:
                    prism(part, pane, "x", x + 0.016, x + 0.020, NIGHT)
                    continue
                prism(part, pane, "x", x - 0.004, x + 0.004, PANE)
                edge = c - 0.05 if name.endswith("F") else a + 0.05
                tube(part, [(x - 0.02, 0.92, edge), (x - 0.065, 0.95, edge), (x - 0.065, 1.50, edge), (x - 0.02, 1.53, edge)], 0.012, GRAB, 6)

    def flaps(self):
        """The driver's own door on the left, and a flap for the batteries on the right."""
        z0, z1 = -4.50, -3.36
        door = self.at("DoorL")
        outline = oblong(z0, z1, SKIRT + 0.10, HEAD_Y + 0.03, 0.05)
        pane = oblong(-4.40, -3.46, SILL_Y + 0.02, HEAD_Y - 0.04, 0.05)
        prism(door, outline, "x", -WIDE - 0.004, -WIDE - 0.012, PAINT_LOOK, [pane])
        prism(door, grow(pane, 0.03), "x", -WIDE - 0.012, -WIDE - 0.015, GLOSS, [pane])
        prism(door, np.array([(z0 + 0.01, 0.845), (z1 - 0.01, 0.845), (z1 - 0.01, 0.925), (z0 + 0.01, 0.925)]), "x", -WIDE - 0.012, -WIDE - 0.0145, BAND)
        box(door, (-WIDE - 0.022, 0.80, z1 + 0.0 - 0.10), (0.024, 0.030, 0.14), TRIM, 0.008, 1)
        flap = self.at("DoorR")
        prism(flap, oblong(1.02, 1.66, 0.38, 0.62, 0.03), "x", WIDE + 0.004, WIDE + 0.011, PAINT_LOOK)
        box(flap, (WIDE + 0.014, 0.56, 1.58), (0.010, 0.03, 0.06), TRIM, 0.004)

    # ------------------------------------------------------------ inside

    def lining(self):
        part = self.at("Interior")
        inner = WIDE - WALL_T - 0.012
        half = ARCH_R + 0.05
        for a, c in ((-CAB_Z, FRONT_Z - half), (FRONT_Z + half, REAR_Z - half), (REAR_Z + half, CAB_Z)):
            box(part, (0, LOW - 0.012, (a + c) / 2), (inner * 2, 0.024, c - a), DECKING, 0.002)
        for hub in (FRONT_Z, REAR_Z):
            box(part, (0, LOW - 0.012, hub), (1.56, 0.024, half * 2 + 0.01), DECKING, 0.002)
        for end in (-1, 1):
            box(part, (0, LOW - 0.012, end * (CAB_Z + 0.16)), (2.16, 0.024, 0.34), DECKING, 0.002)
        box(part, (0, CANT_Y + 0.012, 0), (inner * 2 - 0.04, 0.024, CAB_Z * 2), CEIL, 0.006)
        for z in (-3.86, 0.05):
            box(part, (0.98, LOW + 0.003, z), (0.36, 0.006, 1.10), STEP, 0.002)
        for side in (-1, 1):
            x = side * inner
            panes = [grow(oblong(a, c, SILL_Y, HEAD_Y, 0.05), 0.012) for a, c in (PANES_R if side > 0 else PANES_L)]
            stretches = [(-CAB_Z, CAB_Z)] if side < 0 else [(-CAB_Z, BUS_DOORS[0][0] - 0.004), (BUS_DOORS[0][1] + 0.004, BUS_DOORS[1][0] - 0.004), (BUS_DOORS[1][1] + 0.004, CAB_Z)]
            for a, c in stretches:
                skin = wall_outline(a, c, LOW, CANT_Y, [(hub, ARCH_R + 0.03, HUB) for hub in (FRONT_Z, REAR_Z) if a < hub < c])
                prism(part, skin, "x", x, x - side * 0.014, WALLS, [p for p in panes if a <= p[:, 0].min() and p[:, 0].max() <= c])
            box(part, (side * (inner - 0.10), 2.44, 0), (0.18, 0.20, CAB_Z * 2 - 0.4), CEIL, 0.06, 2)  # the duct over the windows
            box(part, (side * 0.62, CANT_Y - 0.008, 0.1), (0.13, 0.022, 7.6), CEILING_LAMP, 0.008, 1)
            for hub in (FRONT_Z, REAR_Z):  # boxes over the wheels
                box(part, (side * 0.770, (LOW + 1.05) / 2, hub), (0.02, 1.05 - LOW, 1.24), FRAME, 0.006, 1)
                box(part, (side * 0.972, 1.042, hub), (0.42, 0.028, 1.26), FRAME, 0.010, 2)
                for z in (-0.61, 0.61):
                    box(part, (side * 0.972, (LOW + 1.05) / 2, hub + z), (0.41, 1.05 - LOW, 0.02), FRAME, 0.006, 1)
        for x in (BUS_DOORS):
            box(part, (inner - 0.06, 2.40, (x[0] + x[1]) / 2), (0.16, 0.22, x[1] - x[0]), FRAME, 0.02, 1)

    def chair(self, x, z, width=0.42):
        """Faces forward."""
        part = self.at("Interior")
        y = LOW + 0.44
        box(part, (x, y, z), (width, 0.045, 0.42), FRAME, 0.018, 2)
        box(part, (x, y + 0.03, z - 0.01), (width - 0.05, 0.045, 0.38), CLOTH, 0.018, 2)
        lean = euler(x=10)
        c = np.array([x, y + 0.30, z + 0.235])
        box(part, c, (width, 0.62, 0.035), FRAME, 0.016, 2, lean)
        box(part, c + [0, 0.0, -0.022], (width - 0.05, 0.55, 0.035), CLOTH, 0.015, 2, lean)
        box(part, c + [0, 0.23, -0.026], (width - 0.09, 0.06, 0.034), CLOTH_2, 0.012, 1, lean)
        tube(part, [(x - width * 0.40, y + 0.60, z + 0.29), (x - width * 0.32, y + 0.66, z + 0.30), (x + width * 0.32, y + 0.66, z + 0.30), (x + width * 0.40, y + 0.60, z + 0.29)], 0.013, GRAB, 6)
        tube(part, [(x, LOW, z), (x, y, z)], 0.026, FRAME, 7)

    def pole(self, x, z, foot=LOW):
        tube(self.at("Interior"), [(x, foot, z), (x, CANT_Y, z)], 0.016, GRAB, 8, caps=False)

    def furnish(self):
        part = self.at("Interior")
        for z in SEAT_ROWS:
            for x in (-0.955, -0.525):
                self.chair(x, z)
        self.chair(0.95, -1.42)
        self.chair(0.95, 1.36)
        for x in (0.955, 0.525):
            self.chair(x, 3.40)
        # The bench across the back, over the engine.
        box(part, (0, LOW + 0.20, 4.38), (2.34, 0.42, 0.62), FRAME, 0.02, 1)
        box(part, (0, LOW + 0.72, 4.64), (2.30, 0.70, 0.10), FRAME, 0.02, 1)
        for x in (-0.92, -0.46, 0.0, 0.46, 0.92):
            box(part, (x, LOW + 0.45, 4.28), (0.43, 0.07, 0.44), CLOTH, 0.025, 2)
            box(part, (x, LOW + 0.78, 4.55), (0.43, 0.58, 0.06), CLOTH, 0.025, 2, euler(x=8))
            box(part, (x, LOW + 1.00, 4.555), (0.38, 0.06, 0.05), CLOTH_2, 0.015, 1, euler(x=8))
        # Poles and rails with straps.
        for x, z in ((0.70, -3.16), (0.70, -0.70), (0.70, 0.80), (-0.28, -1.72), (-0.28, 0.24), (0.36, 3.08), (-0.36, 3.08)):
            self.pole(x, z)
        for x in (-0.40, 0.40):
            tube(part, [(x, 2.16, -2.9), (x, 2.16, 3.9)], 0.014, GRAB, 7)
            for z in np.linspace(-2.9, 3.9, 5):
                tube(part, [(x, 2.16, z), (x, CANT_Y, z)], 0.011, GRAB, 6, caps=False)
            for z in np.linspace(-2.4, 3.4, 9):
                box(part, (x, 2.06, z), (0.008, 0.18, 0.028), RUB, 0.003)
                loop = [(x, 1.94 + 0.045 * math.cos(q), z + 0.045 * math.sin(q)) for q in np.linspace(0, math.tau, 9)[:-1]]
                tube(part, loop, 0.007, FRAME, 5, closed=True)
        for z in (-0.68, 0.78):  # low screens beside the middle door
            box(part, (0.95, LOW + 0.45, z), (0.44, 0.86, 0.025), FRAME, 0.012)
        for side in (-1, 1):  # rails on the wheel boxes
            tube(part, [(side * 0.82, 1.05, -2.98), (side * 0.82, 1.20, -2.94), (side * 0.82, 1.20, -1.96), (side * 0.82, 1.05, -1.92)], 0.012, GRAB, 6)
        for z in (-1.0, 0.92):  # buttons to stop
            box(part, (0.70, 1.42, z - 0.12 if z > 0 else z + 0.30), (0.05, 0.09, 0.05), Look("b3241d", 0, 0.4), 0.012, 1)
        box(part, (0, 2.40, -2.98), (0.86, 0.20, 0.06), CARD, 0.015, 1)  # the board that names the next stop
        self.cab()

    def cab(self):
        part = self.at("Interior")
        box(part, (-0.66, LOW + 0.09, -3.86), (1.04, 0.18, 1.52), DECKING, 0.01)  # he sits a step higher
        box(part, (-0.70, LOW + 0.76, -3.12), (0.98, 1.50, 0.035), WALLS, 0.01)  # behind him
        box(part, (-0.70, 2.38, -3.12), (0.98, 0.34, 0.035), WALLS, 0.01)
        prism(self.at("Glass"), np.array([(-1.16, LOW + 1.51), (-0.24, LOW + 1.51), (-0.24, 2.21), (-1.16, 2.21)]), "z", -3.125, -3.115, PANE)
        tube(part, [(-0.20, LOW, -3.12), (-0.20, CANT_Y, -3.12)], 0.018, GRAB, 8)
        box(part, (-0.16, LOW + 0.42, -3.62), (0.035, 0.84, 0.94), WALLS, 0.01)  # his little gate
        box(part, (-0.16, LOW + 0.86, -3.62), (0.05, 0.03, 0.96), FRAME, 0.01)
        # The fare machine by the front door.
        box(part, (-0.02, LOW + 0.55, -4.18), (0.30, 1.10, 0.34), FRAME, 0.03, 2)
        box(part, (0.03, LOW + 1.18, -4.14), (0.30, 0.20, 0.24), CARD, 0.03, 2)
        box(part, (0.03, LOW + 1.22, -4.013), (0.20, 0.09, 0.008), SCREEN, 0.003)
        box(part, (0.185, LOW + 1.20, -4.14), (0.008, 0.10, 0.14), SCREEN, 0.003)
        # Dash, right across under the windscreen.
        box(part, (-0.30, 0.86, -4.72), (1.74, 0.34, 0.36), CARD, 0.07, 3)
        box(part, (0.82, 0.70, -4.74), (0.60, 0.66, 0.24), CARD, 0.05, 2)
        box(part, (-0.62, 1.06, -4.55), (0.66, 0.10, 0.26), CARD, 0.04, 2, euler(x=-22))
        for x in (-0.80, -0.62, -0.44):
            box(part, (x, 1.108, -4.50), (0.14, 0.010, 0.10), SCREEN, 0.003, 1, euler(x=-22))
        wheel_ = self.at("Steering")
        c, tilt = np.array(WHEEL_AT), euler(x=WHEEL_TILT)
        tube(wheel_, [c + tilt @ [0.225 * math.cos(a), 0.225 * math.sin(a), 0] for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)], 0.016, RUB, 7, closed=True)
        box(wheel_, c, (0.13, 0.10, 0.05), CARD, 0.02, 2, tilt)
        for a in (0, 180, 270):
            a = math.radians(a)
            box(wheel_, c + tilt @ [0.13 * math.cos(a), 0.13 * math.sin(a), 0], (0.17 if abs(math.cos(a)) > 0.5 else 0.035, 0.03 if abs(math.cos(a)) > 0.5 else 0.17, 0.014), SATIN, 0.006, 1, tilt)
        tube(part, [c, [c[0], 0.90, -4.42]], 0.035, CARD, 8)
        y = DRIVER_SEAT
        box(part, (-0.62, y - 0.08, -3.66), (0.50, 0.12, 0.48), CLOTH, 0.045, 2)
        box(part, (-0.62, y + 0.27, -3.40), (0.48, 0.66, 0.11), CLOTH, 0.045, 2, euler(x=10))
        box(part, (-0.62, y + 0.66, -3.33), (0.26, 0.15, 0.08), CLOTH_2, 0.03, 2, euler(x=10))
        box(part, (-0.62, (LOW + 0.18 + y) / 2 - 0.06, -3.66), (0.30, y - LOW - 0.26, 0.30), CARD, 0.04, 1)
        # The board's box over the windscreen, and the end walls below the glass.
        box(part, (0, 2.44, -4.70), (2.10, 0.26, 0.16), CARD, 0.02, 1)
        for end, y1 in ((-1, 1.05), (1, 1.21)):
            ts = np.linspace(-1.19, 1.19, 17)
            for lo, hi, look in ((LOW, y1, CARD if end < 0 else WALLS), (HEAD_Y + 0.04, CANT_Y, CEIL)):
                p = np.stack([np.stack([self.end_at(x, h, end)[0] - np.array([0, 0, end * 0.035]) for h in (lo, hi)]) for x in ts])
                part.grid(p, np.broadcast_to([0.0, 0, -end * 1.0], p.shape), look)

    def build(self):
        self.sides()
        self.ends()
        self.roof()
        self.face()
        self.tail()
        self.underneath()
        self.doors()
        self.at("Interior")
        if not self.far:
            self.flaps()
            self.lining()
            self.furnish()
        return {name: part for name, part in self.parts.items() if part.pos}


SEAT_ROWS = [-1.42, -0.62, 0.18, 0.98, 3.40]
DRIVER_SEAT = 1.03
WHEEL_AT, WHEEL_TILT = (-0.62, 1.29, -4.08), -58


def make_ostler(spec):
    """Parts, the distance version, where the loose ones turn, and the solid outside for a car's body."""
    bus = CityBus()
    parts = bus.build()
    wheels = Vehicle.__new__(Vehicle)
    wheels.s = spec
    parts["Wheel"] = wheels.wheel()
    far = Part()
    for part in CityBus(far=True).build().values():
        far.merge(part)
    round_ = wheels.wheel(far=True)
    for z in (spec["front"], spec["rear"]):
        for side in (1, -1):
            far.merge(round_, mirror=side < 0, matrix=(np.eye(3), (spec["track"] / 2, spec["radius"], z)))
    for slot in far.slot:
        slot[slot == GLASS] = DETAIL
    parts["Far"] = far
    origins = {"Steering": WHEEL_AT, "Hood": (0, 0.80, -4.98), "Trunk": (0, 1.12, 4.93), "DoorL": (-WIDE, 1.0, -4.50), "DoorR": (WIDE, 0.62, 1.02),
               "BumperF": (0, 0.36, -4.9), "BumperR": (0, 0.36, 4.9)}
    for (z0, z1), which in zip(BUS_DOORS, "AB"):
        origins["Leaf%sF" % which], origins["Leaf%sR" % which] = (WIDE - 0.030, LOW, z0 + 0.024), (WIDE - 0.030, LOW, z1 - 0.024)
    solids = {}
    rim = [(x, z) for end in (-1, 1) for t in np.linspace(0, 1, 6) for x, _, z in [bus.end_point(np.array(t), np.array(0.9), end)]]
    lower = [(s * x, 1.0, z) for x, z in rim for s in (-1, 1)]
    lower += [(s * x, 0.44, z) for x, z in rim for s in (-1, 1)] + [(s * 1.24, 0.29, z) for s in (-1, 1) for z in (-2.6, 2.6)]  # its ends clear the foot of a hill
    solids["HullLower"] = np.array(lower)
    solids["HullUpper"] = np.array([(s * p[0], p[1], p[2]) for s in (-1, 1) for end in (-1, 1) for y in (0.98, EAVE, 2.72, 2.90) for t in np.linspace(0, 1, 5)
                                    for p in [bus.end_point(np.array(t), np.array(y), end)]])
    return parts, origins, solids


OSTLER = dict(id="city_bus", name="Dunmarrow Ostler", length=10.0, radius=HUB, rim=0.285, tyre=0.275, track=2.12, arch=ARCH_R, wheel="steel", rim_look=Look("c9c4b4", 0.2, 0.42),
              front=FRONT_Z, rear=REAR_Z, make=make_ostler)

BUS_DESIGNS = [OSTLER]
