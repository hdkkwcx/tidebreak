"""Two more boats for Tidebreak, made like those of build_boats.py and with its parts: a fast inflatable and a stern trawler.

blender -b --python-exit-code 1 -P tools/blender/boat_designs_2.py -- [dunlin|trawler]

The trawler has two nodes of its own: Boards, the two steel boards that hold the net open and hang at the stern while it is not
fishing, and Catch, the full end of the net when it has been hauled up. All names, liveries and shapes are invented for this game.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_boats import *  # noqa: F403

UP = (0, 1, 0)
upward = lambda p: np.stack([0 * p[..., 0], 1 + 0 * p[..., 0], 0 * p[..., 0]], -1)
sideways = lambda way: (lambda p: np.stack([way + 0 * p[..., 0], 0 * p[..., 0], 0 * p[..., 0]], -1))


def block(x0, x1, y0, y1, z0, z1):
    """The corners of a box, for collisions."""
    return np.array([[x, y, z] for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)], float)


def twice(points):
    return np.concatenate([points, points * [-1, 1, 1]])


# ================================================================= Skerrow Dunlin: a rigid hull between two inflated tubes

FABRIC = Look("4b5054", 0.0, 0.72)
FABRIC_DARK = Look("2e3235", 0.0, 0.78)
CONSOLE = Look("a8acaa", 0.0, 0.35)
GRIP_DECK = Look("54585a", 0.0, 0.92)
TUBE = 0.27


def tube_line(steps):
    """The middle of the tube on the right-hand side, from the cone behind the transom to the stem."""
    u = np.linspace(0, 1, steps)
    x = pchip([0, 0.12, 0.45, 0.66, 0.80, 0.91, 0.97, 1.0], [0.985, 0.985, 0.985, 0.93, 0.74, 0.42, 0.17, 0.0])
    y = pchip([0, 0.45, 0.72, 1.0], [0.72, 0.74, 0.87, 1.10])
    z = pchip([0, 0.12, 0.45, 0.66, 0.80, 0.91, 0.97, 1.0], [3.30, 2.55, 0.35, -1.20, -2.12, -2.66, -2.85, -2.89])
    return np.stack([x(u), y(u), z(u)], 1)


class Inflatable(Boat):
    def __init__(self, spec, far=False):
        super().__init__(spec, far)
        # The rigid hull is glued to the tubes, so its upper edge follows them all the way to the stem.
        line = tube_line(200)[::-1]
        z = lambda t: spec["length"] * (0.5 - np.asarray(t, float))
        self.hull.sheer_x = lambda t: np.maximum(np.interp(z(t), line[:, 2], line[:, 0]) - 0.10, 0.0)
        self.hull.sheer_y = lambda t: np.interp(z(t), line[:, 2], line[:, 1]) - 0.14

    def shell(self):
        s, h = self.s, self.hull
        half = Part()
        t = h.ts()
        v = np.linspace(0, 1, h.nb + 1)
        low = h.keel(t)[:, None] * (1 - v)[None, :, None] + h.chine(t)[:, None] * v[None, :, None]
        surface(half, low, PAINT_LOOK, lambda p: np.stack([p[..., 0] * 0.2, -np.ones(p.shape[:2]), np.zeros(p.shape[:2])], -1))
        side = np.stack([h.side(t, x) for x in np.linspace(0, 1, 4)], 1)
        surface(half, side, PAINT_LOOK, lambda p: np.stack([np.ones(p.shape[:2]), np.zeros(p.shape[:2]), -0.5 * smooth(0, -s["length"] / 2, p[..., 2])], -1))
        if not self.far:
            for a in (0.38, 0.70, 0.98):  # spray rails
                rail = h.keel(t) * (1 - a) + h.chine(t) * a
                tube(half, rail[: int(len(t) * 0.86)] + [0, -0.010, 0], 0.022, CONSOLE, 5)
        section = np.concatenate([h.keel(np.zeros(1)), h.chine(np.zeros(1)), h.sheer(np.zeros(1))])
        flat(half, np.stack([section * [0, 1, 1], section], 1), (0, 0, 1), PAINT_LOOK)
        # The sole reaches under the tubes, and rises to a deck over the bow locker.
        fore, high = -1.36, s["sole"] + 0.30
        for a, c, y, look in ((s["length"] / 2, fore, s["sole"], GRIP_DECK), (fore, -2.84, high, CONSOLE)):
            z = np.linspace(a, c, 8 if self.far else 24)
            edge = np.stack([np.interp(z, tube_line(200)[::-1, 2], tube_line(200)[::-1, 0]), np.full(len(z), y), z], 1)
            flat(half, np.stack([edge * [0, 1, 1], edge], 1), UP, look)
        step = np.array([[0, s["sole"], fore], [0.95, s["sole"], fore], [0, high, fore], [0.95, high, fore]]).reshape(2, 2, 3)
        flat(half, step, (0, 0, 1), CONSOLE)
        self.part("Body").both(half)
        body, inner = self.part("Body"), self.part("Interior")
        box(body, (0, 0.62, s["length"] / 2 - 0.05), (1.62, 0.44, 0.12), CONSOLE, 0.03, 2)
        # Tubes: one long sausage round the bow, tapering to cones behind the transom.
        line = tube_line(16 if self.far else 64)
        u = np.linspace(0, 1, len(line))
        radius = TUBE * pchip([0, 0.05, 0.115, 0.16, 0.8, 1.0], [0.10, 0.62, 0.97, 1.0, 1.0, 0.90])(u)
        whole = np.concatenate([line * [-1, 1, 1], line[-2::-1]])
        tube(body, whole, np.concatenate([radius, radius[-2::-1]]), FABRIC, 8 if self.far else 22)
        # A rubbing strake in the colour of the hull runs along the outside, between two dark ones.
        out = np.gradient(line, axis=0)
        out = np.stack([-out[:, 2], 0 * out[:, 0], out[:, 0]], 1)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        keep = u > 0.13
        half = Part()
        for lift, look, thick in ((0.0, PAINT_LOOK, 0.050), (0.085, FABRIC_DARK, 0.018), (-0.085, FABRIC_DARK, 0.018)):
            tube(half, (line + out * (np.sqrt(np.maximum(radius ** 2 - lift ** 2, 0)) - 0.012)[:, None] + [0, lift, 0])[keep], thick, look, 5 if self.far else 7)
        body.both(half)
        if self.far:
            return
        half = Part()
        for at in (0.17, 0.33, 0.49, 0.66, 0.83):  # seams between the air chambers
            i = int(at * (len(line) - 1))
            tube(half, line[i - 1:i + 2], radius[i] + 0.004, FABRIC_DARK, 22, caps=False)
        rope, spots = [], list(range(int(0.20 * len(line)), int(0.90 * len(line)), 6))
        for i in range(spots[0], spots[-1] + 1):  # the lifeline hangs in loops along the inner upper side
            sag = 0.055 * math.sin(math.pi * ((i - spots[0]) % 6) / 6)
            a = math.radians(58)
            rope.append(line[i] + (out[i] * -math.cos(a) + np.array([0, math.sin(a), 0])) * (radius[i] + 0.022) + out[i] * -sag - [0, sag * 0.6, 0])
        tube(half, rope, 0.010, ROPE, 6)
        for i in spots:
            a = math.radians(58)
            box(half, line[i] + (out[i] * -math.cos(a) + np.array([0, math.sin(a), 0])) * (radius[i] + 0.008), (0.05, 0.03, 0.07), FABRIC_DARK, 0.012, 1)
        for i in (int(0.30 * len(line)), int(0.56 * len(line))):  # carrying handles on top
            c = line[i] + [0, radius[i], 0]
            tube(half, [c + [0, -0.01, -0.12], c + [0, 0.05, -0.08], c + [0, 0.05, 0.08], c + [0, -0.01, 0.12]], 0.014, RUBBER, 7)
        body.both(half)
        box(inner, (0, high + 0.02, -1.80), (0.72, 0.05, 0.62), SEAT_DARK, 0.02, 2)

    def lid(self):
        """From tube to tube, a little under their tops."""
        line = tube_line(24)
        keep = line[:, 2] < self.s["length"] / 2
        top = line[keep] + [0, 0.10, 0]
        part = Part()
        flat(part, np.stack([top * [-1, 1, 1], top], 1), (0, 1, 0), DARK)
        return part


def draw_dunlin(b):
    b.shell()
    s = b.s
    sole = s["sole"]
    b.helm(0.0, *s["wheel"], screen=0.34, wide=0.70, look=PAINT_LOOK)
    b.outboard(0.0, 1.36, PAINT_LOOK, CONSOLE)
    body, inner = b.part("Body"), b.part("Interior")
    # She stands with her back against a bolster, a leg either side of its foot.
    z = s["hip_z"] + 0.24
    box(inner, (0, sole + 0.30, z + 0.10), (0.26, 0.60, 0.26), CONSOLE, 0.04, 1 if b.far else 2)
    box(inner, (0, sole + 0.70, z + 0.06), (0.52, 0.24, 0.20), SEAT_DARK, 0.06, 1 if b.far else 3)
    box(inner, (0, sole + 0.98, z + 0.13), (0.46, 0.34, 0.09), SEAT_DARK, 0.04, 1 if b.far else 3, euler(x=10))
    # A frame over the stern carries the lamps.
    foot, top = 2.52, 2.28
    for side in (-1, 1):
        tube(body, [(side * 0.76, sole + 0.10, foot), (side * 0.72, 1.55, foot - 0.10), (side * 0.60, 2.02, top), (side * 0.40, 2.12, top), (0, 2.13, top)], 0.026, STEEL, 5 if b.far else 9)
        if not b.far:
            tube(body, [(side * 0.73, 1.42, foot - 0.08), (side * 0.74, sole + 0.12, 1.75)], 0.018, STEEL, 7)
    tube(body, [(0, 2.12, top), (0, 2.42, top)], 0.012, STEEL, 6)
    box(b.part("LightsRear"), (0, 2.45, top), (0.05, 0.07, 0.05), STERN_LAMP, 0.015)
    for side, look in ((-1, RED_LAMP), (1, GREEN_LAMP)):
        box(b.part("LightsFront"), (side * 0.56, 2.09, top - 0.045), (0.09, 0.05, 0.05), look, 0.012)
    if b.far:
        return
    tube(body, [(0.30, 2.12, top), (0.34, 3.35, top + 0.28)], [0.009, 0.003], DARK, 5)
    revolve(body, [(0.0, 0.10), (0.13, 0.09), (0.14, 0.03), (0.12, -0.02), (0.0, -0.03)], WHITE, "y", (-0.26, 2.17, top), 20)
    lamp = np.array([0, sole + 0.98, s["wheel"][0] - 0.66])
    revolve(body, [(0.0, 0.09), (0.05, 0.07), (0.07, 0.0), (0.072, -0.04)], DARK, "z", lamp, 16)
    revolve(b.part("LightsFront"), [(0.065, -0.035), (0.04, -0.045), (0.0, -0.05)], WHITE_LAMP, "z", lamp, 16)
    # Handrail round the console, fuel tank and line, a tow post, a coil on the bow locker, cleats.
    y, zc = s["wheel"][1] + 0.02, s["wheel"][0] - 0.13
    for side in (-1, 1):
        tube(body, [(side * 0.37, sole + 0.55, zc - 0.05), (side * 0.41, y - 0.10, zc - 0.02), (side * 0.41, y - 0.02, zc - 0.10), (side * 0.40, y + 0.02, zc - 0.36), (side * 0.36, y - 0.15, zc - 0.52)], 0.013, STEEL, 7)
    box(inner, (-0.46, sole + 0.15, 2.05), (0.42, 0.28, 0.56), ORANGE, 0.05, 2)
    tube(inner, [(-0.46, sole + 0.30, 2.15), (-0.30, sole + 0.36, 2.40), (-0.16, sole + 0.42, 2.72)], 0.012, RUBBER, 6)
    box(inner, (0.46, sole + 0.13, 2.05), (0.42, 0.26, 0.56), DARK, 0.04, 2)  # the battery
    tube(body, [(0, sole + 0.28, -2.28), (0, 1.32, -2.36)], 0.035, STEEL, 9)
    tube(body, [(-0.12, 1.24, -2.35), (0.12, 1.24, -2.35)], 0.016, STEEL, 7)
    for k, r in enumerate((0.19, 0.155, 0.12)):
        dip((0.0, sole + 0.35 + 0.02 * k, -1.80), r, ROPE, inner, 0.015, "y")
    # Her name on the tubes.
    for reverse in (False, True):
        words = Part()
        flat_ = text_outline("DUNLIN", 0.13)
        z0 = 1.68 + (flat_[..., 0] if reverse else -flat_[..., 0])
        a = 0.95 + flat_[..., 1] / TUBE
        n = np.stack([np.cos(a), np.sin(a), 0 * a], -1)
        words.add(np.stack([0.985 + n[..., 0] * (TUBE + 0.004), 0.735 + n[..., 1] * (TUBE + 0.004), z0], -1), n, CONSOLE)
        body.merge(words, mirror=reverse)


def dunlin_hulls(b):
    s, h = b.s, b.hull
    t = np.linspace(0, 1, 12)
    low = np.concatenate([h.keel(t), h.chine(t), h.sheer(t)])
    low[:, 1] = np.minimum(low[:, 1], s["sole"])
    line = tube_line(33)
    ring = np.array([[math.cos(a), math.sin(a), 0] for a in np.linspace(0, 2 * math.pi, 8, endpoint=False)]) * TUBE * 0.96
    around = lambda points: np.concatenate([p + ring for p in points])
    aft = around([line[4] + [0, 0, 0.35], line[4], line[15]])
    fore = around(line[15:26:2])
    bow = around(line[25:33:2] + [0, 0, 0.05])
    z, y = s["wheel"]
    out = {"HullLow": twice(low), "HullRight": aft, "HullLeft": aft * [-1, 1, 1], "HullRightFore": fore, "HullLeftFore": fore * [-1, 1, 1], "HullBow": twice(bow)}
    out["HullConsole"] = block(-0.36, 0.36, s["sole"], y + 0.08, z - 0.62, z - 0.12)
    out["HullStern"] = block(-0.8, 0.8, s["sole"], 0.86, s["length"] / 2 - 0.12, s["length"] / 2)
    return out


DUNLIN = dict(id="dunlin", name="Skerrow Dunlin", make=Inflatable, hulls=dunlin_hulls, length=5.7, beam=0.86, chine=0.76, high=0.62, spring=0.36, rake=1.25, draft=0.40,
              sole=0.54, wheel=(0.10, 1.56), column=-48, hip_z=0.60, draw=draw_dunlin)


# ================================================================= Marthe Elin: a stern trawler of nineteen metres

NAME = "MARTHE ELIN"
RUST = Look("5a3019", 0.1, 0.9)
RUST_DARK = Look("4a2a18", 0.1, 0.92)
HULL_RED = Look("6a2a20", 0.0, 0.85)
WORK_DECK = Look("5b6156", 0.0, 0.92)
HOUSE = Look("9f9c91", 0.0, 0.55)
HOUSE_IN = Look("8f7a58", 0.0, 0.7)
BUFF = Look("b98a3c", 0.0, 0.6)
GEAR = Look("3d4a4e", 0.2, 0.65)
NET = Look("2f6b5e", 0.0, 0.95)
NET_ORANGE = Look("b8622a", 0.0, 0.95)
FISH = Look("9fb0b4", 0.5, 0.3)
FLOOD = Look("fff2d8", 0.0, 0.25, HEAD)
WATER, DECK_Y, FLOOR = 2.10, 3.20, 4.20  # the waterline, the working deck and the wheelhouse floor, above the keel
BREAK, AFT = -4.42, 9.30  # where the working deck begins under the bow, and where it ends
HOUSE_Z = (-4.40, -1.30)
HOUSE_X = 1.55
SILL, HEAD_Y, ROOF = 5.14, 6.12, 6.36


def fore_y(z):
    return 4.35 + 0.4 * np.clip((BREAK - np.asarray(z, float)) / 4.5, 0, 1)


class Trawler(Boat):
    def shell(self):
        s, h = self.s, self.hull
        half = Part()
        t = h.ts()
        v = np.linspace(0, 1, h.nb + 1)
        low = h.keel(t)[:, None] * (1 - v)[None, :, None] + h.chine(t)[:, None] * v[None, :, None]
        surface(half, low, HULL_RED, lambda p: np.stack([p[..., 0] * 0.2, -np.ones(p.shape[:2]), np.zeros(p.shape[:2])], -1))
        out = lambda p: np.stack([np.ones(p.shape[:2]), np.zeros(p.shape[:2]), -0.5 * smooth(0, -s["length"] / 2, p[..., 2])], -1)
        # The colours change at a height above the water, not along the lines of the hull.
        at = lambda y: np.clip((y - h.chine_y(t)) / np.maximum(h.sheer_y(t) - h.chine_y(t), 1e-6), 0, 1)
        marks = [0 * t, at(WATER + 0.02), at(WATER + 0.18), np.maximum(at(h.sheer_y(t) - 0.30), at(WATER + 0.18)), np.maximum(at(h.sheer_y(t) - 0.16), at(WATER + 0.18)), 1 + 0 * t]
        for (a, c), look, n in zip(zip(marks, marks[1:]), (HULL_RED, DARK, PAINT_LOOK, HOUSE, PAINT_LOOK), (3, 1, h.ns, 1, 1)):
            w = np.linspace(0, 1, n + 1)
            surface(half, np.stack([h.side(t, a * (1 - k) + c * k) for k in w], 1), look, out)
        section = np.concatenate([h.keel(np.zeros(1)), h.chine(np.zeros(1)), np.stack([h.side(0.0, x) for x in np.linspace(0, 1, 9)[1:]])])
        low = section[:, 1] <= WATER + 0.25
        flat(half, np.stack([section[low] * [0, 1, 1], section[low]], 1), (0, 0, 1), HULL_RED)
        i = int(low.sum()) - 1
        flat(half, np.stack([section[i:] * [0, 1, 1], section[i:]], 1), (0, 0, 1), PAINT_LOOK)
        # Rubbing strakes and the capping rail.
        ring = 5 if self.far else 8
        tube(half, h.sheer(t, 0.04, 0.0), 0.065, BUFF, ring)
        if not self.far:
            low_line = np.stack([h.skin_x(np.full(40, DECK_Y - 0.05), z) for z in [np.linspace(9.4, -7.6, 40)]][0:1], 0)[0]
            tube(half, np.stack([low_line + 0.02, np.full(40, DECK_Y - 0.05), np.linspace(9.4, -7.6, 40)], 1), 0.06, RUBBER, 7)
            tube(half, h.keel(np.linspace(0.02, 1, 20)) - [0, 0.01, 0], 0.06, HULL_RED, 6)
        self.decks(half)
        self.part("Body").both(half)

    def decks(self, half):
        h = self.hull
        z = np.linspace(BREAK, AFT, 6 if self.far else 26)
        t = h.t_at(z)
        x = h.skin_x(np.full(len(z), DECK_Y), z) - 0.12
        self.edge = np.stack([x, np.full(len(z), DECK_Y), z], 1)
        flat(half, np.stack([self.edge * [0, 1, 1], self.edge], 1), UP, WORK_DECK)
        top = h.sheer(t, 0.10)
        self.top = top
        surface(half, np.stack([self.edge, top], 1), HOUSE, sideways(-1.0))
        for i, way in ((-1, -1.0), (0, 1.0)):  # the stern wall inside, and the break of the foredeck
            high = top[i, 1] if i == -1 else float(fore_y(BREAK))
            wall = np.array([[0, DECK_Y, z[i]], [self.edge[i, 0], DECK_Y, z[i]], [0, high, z[i]], [top[i, 0], high, z[i]]]).reshape(2, 2, 3)
            flat(half, wall, (0, 0, way), HOUSE)
        # The raised foredeck and the bulwark round it.
        z = np.linspace(BREAK, -9.2, 7 if self.far else 20)
        z = z[h.skin_x(fore_y(z), z) > 0.16]  # short of the stem, or it would show outside
        t = h.t_at(z)
        x = np.maximum(h.skin_x(fore_y(z), z) - 0.10, 0.0)
        rim = np.stack([x, fore_y(z), z], 1)
        flat(half, np.stack([rim * [0, 1, 1], rim], 1), UP, WORK_DECK)
        surface(half, np.stack([rim, h.sheer(t, 0.10)], 1), HOUSE, sideways(-1.0))

    def lid(self):
        """Over the working deck, so that no crest shows on it."""
        part = Part()
        top = self.top - [0, 0.12, 0]
        flat(part, np.stack([top * [-1, 1, 1], top], 1), (0, 1, 0), DARK)
        return part

    def house(self):
        """The wheelhouse: a white casing, windows all round, and a way in from behind."""
        body, inner, glass = self.part("Body"), self.part("Interior"), self.part("Glass")
        z0, z1, w = *HOUSE_Z, HOUSE_X
        seg = 5 if self.far else 8
        thick = 0.07
        for side in (-1, 1):
            box(body, (side * (w - thick / 2), (DECK_Y + SILL) / 2, (z0 + z1) / 2), (thick, SILL - DECK_Y, z1 - z0), HOUSE, 0.02, 1)
            box(body, (side * (w - thick / 2), (HEAD_Y + ROOF) / 2, (z0 + z1) / 2), (thick, ROOF - HEAD_Y, z1 - z0), HOUSE, 0.01, 1)
            box(body, (side * (0.5 + w) / 2, (DECK_Y + ROOF) / 2, z1 - thick / 2), (w - 0.5, ROOF - DECK_Y, thick), HOUSE, 0.02, 1)
        box(body, (0, (DECK_Y + SILL) / 2, z0 + thick / 2), (w * 2, SILL - DECK_Y, thick), HOUSE, 0.02, 1)
        box(body, (0, (HEAD_Y + ROOF) / 2, z0 + thick / 2), (w * 2, ROOF - HEAD_Y, thick), HOUSE, 0.01, 1)
        box(body, (0, (HEAD_Y + 0.06 + ROOF) / 2, z1 - thick / 2), (1.0, ROOF - HEAD_Y - 0.06, thick), HOUSE, 0.01, 1)
        box(body, (0, (DECK_Y + FLOOR) / 2, z1 - thick / 2), (1.0, FLOOR - DECK_Y, thick), HOUSE, 0.01, 1)

        def crown(q, p):
            p[..., 1] += 0.09 * (1 - q[..., 0] ** 2) * (q[..., 1] > 0)
            return p
        box(body, (0, ROOF + 0.05, (z0 + z1) / 2 + 0.05), (w * 2 + 0.36, 0.12, z1 - z0 + 0.70), PAINT_LOOK, 0.05, 1 if self.far else 3, None, crown)
        box(body, (0, 4.62, z0 - 0.005), (w * 2 + 0.02, 0.16, 0.02), PAINT_LOOK, 0.005, 1)
        for side in (-1, 1):
            box(body, (side * (w + 0.004), 4.62, (z0 + z1) / 2), (0.02, 0.16, z1 - z0), PAINT_LOOK, 0.005, 1)
        # Posts between the windows, then the panes.
        posts = [(x, z0 + 0.035) for x in (-w + 0.04, -0.62, 0.62, w - 0.04)] + [(side * (w - 0.035), z) for side in (-1, 1) for z in (-2.85, z1 - 0.05)]
        for x, z in posts:
            box(body, (x, (SILL + HEAD_Y) / 2, z), (0.09, HEAD_Y - SILL + 0.04, 0.09), HOUSE, 0.015, 1)
        double = lambda q, n: (flat(glass, np.array(q, float), n, LENS), flat(glass, np.array(q, float) - np.array(n) * 0.010, [-k for k in n], LENS))
        for a, c in ((-w + 0.08, -0.66), (-0.58, 0.58), (0.66, w - 0.08)):
            double([[(a, SILL, z0 + 0.02), (a, HEAD_Y, z0 + 0.02)], [(c, SILL, z0 + 0.02), (c, HEAD_Y, z0 + 0.02)]], [0, 0, -1])
        for side in (-1, 1):
            for a, c in ((z0 + 0.08, -2.89), (-2.81, z1 - 0.10)):
                double([[(side * (w - 0.02), SILL, a), (side * (w - 0.02), HEAD_Y, a)], [(side * (w - 0.02), SILL, c), (side * (w - 0.02), HEAD_Y, c)]], [side, 0, 0])
        box(inner, (0, FLOOR - 0.02, (z0 + z1) / 2), (w * 2 - 0.12, 0.04, z1 - z0 - 0.10), HOUSE_IN, 0.005, 1)
        if self.far:
            return
        flat(inner, np.array([[(-w + 0.08, ROOF - 0.02, z0 + 0.08), (w - 0.08, ROOF - 0.02, z0 + 0.08)], [(-w + 0.08, ROOF - 0.02, z1 - 0.08), (w - 0.08, ROOF - 0.02, z1 - 0.08)]]), (0, -1, 0), HOUSE_IN)
        # Four steps up to the door, and a rail beside them.
        for k in range(4):
            box(body, (0, DECK_Y + 0.25 * (k + 1) - 0.03, z1 + 1.18 - 0.34 * k), (0.96, 0.05, 0.34), GEAR, 0.01, 1)
        for side in (-1, 1):
            box(body, (side * 0.48, DECK_Y + 0.48, z1 + 0.66), (0.05, 0.16, 1.62), GEAR, 0.01, 1, euler(x=36))
            tube(body, [(side * 0.50, DECK_Y, z1 + 1.32), (side * 0.50, DECK_Y + 0.95, z1 + 1.32), (side * 0.50, FLOOR + 0.95, z1 + 0.04)], 0.022, BUFF, 7)
        for side, look in ((-1, RED_LAMP), (1, GREEN_LAMP)):  # running lights on their boards
            box(body, (side * (w + 0.10), 6.02, -3.8), (0.20, 0.05, 0.42), DARK, 0.01, 1)
            box(self.part("LightsFront"), (side * (w + 0.11), 6.12, -3.92), (0.13, 0.15, 0.13), look, 0.03, 2)
        for side in (-1, 1):
            dip((side * (w + 0.05), 4.98, -2.05), 0.27, ORANGE, body, 0.065, "x")
            for z in (-3.75, -2.65):  # portholes of the casing
                revolve(body, [(0.17, 0.0), (0.17, 0.02), (0.13, 0.025)], STEEL, "x", (side * w, 3.92, z), 18, flip=side < 0)


def draw_trawler(b):
    b.shell()
    s, h = b.s, b.hull
    b.house()
    b.helm(0.0, *s["wheel"], screen=0.04, wide=1.30, look=HOUSE_IN)
    body, inner = b.part("Body"), b.part("Interior")
    far = b.far
    seg = 5 if far else 9
    # Mast with crosstrees and lamps, the boom over the hatch, and the exhaust.
    foot, tip = np.array([0, ROOF + 0.05, -1.75]), np.array([0, 10.7, -1.65])
    tube(body, [foot, tip], [0.10, 0.055], BUFF, seg)
    heel, end = np.array([0, ROOF + 0.55, -1.6]), np.array([0, 8.6, 3.2])
    tube(body, [heel, end], [0.075, 0.05], BUFF, seg)
    tube(body, [tip - [0, 0.5, 0], end], 0.012, STEEL, 4)
    tube(body, [(1.15, ROOF, -1.75), (1.15, 7.55, -1.75), (1.15, 7.80, -1.55)], 0.14, DARK, seg)
    tube(body, [(1.15, 6.95, -1.75), (1.15, 7.25, -1.75)], 0.15, PAINT_LOOK, seg)
    # The gallows at the stern, with the blocks the warps run through.
    gz, gy = 8.35, 7.45
    for side in (-1, 1):
        tube(body, [(side * 2.28, DECK_Y, gz - 0.55), (side * 2.05, gy, gz)], 0.10, BUFF, seg)
        tube(body, [(side * 2.28, DECK_Y, gz + 0.50), (side * 2.05, gy, gz)], 0.08, BUFF, seg)
    tube(body, [(-2.25, gy, gz), (2.25, gy, gz)], 0.11, BUFF, seg)
    # The net drum on its stands.
    dy, dz = DECK_Y + 1.02, 6.55
    revolve(body, [(0.0, -1.22), (0.20, -1.22), (0.20, 1.22), (0.0, 1.22)], RUST, "x", (0, dy, dz), 10 if far else 18)
    a = np.linspace(-1.14, 1.14, 5 if far else 15)
    lumps = 0.58 + 0.05 * np.sin(a * 9.0) + 0.03 * np.sin(a * 23.0)
    revolve(body, [(0.2, -1.16)] + list(zip(lumps, a)) + [(0.2, 1.16)], NET, "x", (0, dy, dz), 10 if far else 22, crease=-1)
    for side in (-1, 1):
        revolve(body, [(0.0, -0.03), (0.84, -0.03), (0.84, 0.03), (0.0, 0.03)], PAINT_LOOK, "x", (side * 1.20, dy, dz), 12 if far else 26)
        box(body, (side * 1.34, DECK_Y + 0.55, dz), (0.12, 1.15, 0.55), GEAR, 0.03, 1)
    # Winch, hatch and a stack of fish boxes.
    box(body, (0, DECK_Y + 0.10, 1.30), (2.0, 0.20, 0.85), GEAR, 0.03, 1)
    for side in (-1, 1):
        revolve(body, [(0.0, -0.40), (0.42, -0.40), (0.42, -0.36), (0.26, -0.35), (0.26, 0.35), (0.42, 0.36), (0.42, 0.40), (0.0, 0.40)], RUST_DARK, "x", (side * 0.52, DECK_Y + 0.52, 1.30), 10 if far else 24)
    box(body, (0, DECK_Y + 0.42, 1.30), (0.18, 0.75, 0.62), PAINT_LOOK, 0.04, 1)
    box(body, (0, DECK_Y + 0.20, 3.30), (1.62, 0.42, 1.42), GEAR, 0.04, 1 if far else 2)
    box(body, (0, DECK_Y + 0.43, 3.30), (1.50, 0.05, 1.30), WOOD, 0.015, 1)
    for i, (x, y, z) in enumerate(((2.12, 0, 2.60), (2.12, 0, 3.45), (2.12, 1, 2.62), (2.10, 1, 3.42), (2.13, 2, 2.95))):
        box(body, (x, DECK_Y + 0.16 + 0.30 * y, z), (0.52, 0.27, 0.78), (BUOY, NAVY, BUOY, ORANGE, NAVY)[i], 0.03, 1)
    boards = b.part("Boards")
    for side in (-1, 1):  # the boards that spread the net, hung up at the quarters
        box(boards, (side * 2.62, 4.85, 8.75), (0.09, 1.05, 1.55), RUST, 0.03, 1, euler(z=side * 4))
        if not far:
            for z in (8.25, 9.2):
                box(boards, (side * 2.68, 4.85, z), (0.05, 1.05, 0.10), RUST_DARK, 0.01, 1, euler(z=side * 4))
            tube(boards, [(side * 2.62, 5.35, 8.7), (side * 2.10, gy - 0.35, gz + 0.02)], 0.014, STEEL, 5)
    if far:
        return
    # Details from here on.
    for x in (-0.55, 0.0, 0.55):
        tube(body, [(x, DECK_Y + 0.46, 2.72), (x, DECK_Y + 0.46, 3.88)], 0.014, STEEL, 5)
    cross = np.array([0, 9.35, -1.69])
    tube(body, [cross - [0.95, 0, 0], cross + [0.95, 0, 0]], 0.035, BUFF, 7)
    front, rear = b.part("LightsFront"), b.part("LightsRear")
    # Green over white: a boat that is trawling. A white one ahead, and floodlights over the working deck.
    for y, look in ((10.45, GREEN_LAMP), (9.85, WHITE_LAMP)):
        revolve(front, [(0.0, 0.10), (0.075, 0.09), (0.075, -0.09), (0.0, -0.10)], look, "y", (0, y, -1.90), 14)
        box(body, (0, y - 0.13, -1.82), (0.10, 0.04, 0.26), DARK, 0.01, 1)
    box(front, (0, 8.75, -1.92), (0.14, 0.16, 0.12), WHITE_LAMP, 0.03, 2)
    box(rear, (0, gy + 0.22, gz + 0.12), (0.12, 0.15, 0.12), STERN_LAMP, 0.03, 2)
    for x in (-0.80, 0.80):
        box(body, cross + [x, -0.14, 0.10], (0.34, 0.20, 0.16), DARK, 0.03, 1, euler(x=-30))
        box(front, cross + [x, -0.19, 0.175], (0.28, 0.14, 0.03), FLOOD, 0.01, 1, euler(x=-30))
    for x in (-1.1, 1.1):
        box(body, (x, ROOF - 0.10, HOUSE_Z[1] + 0.26), (0.30, 0.16, 0.12), DARK, 0.03, 1)
        box(front, (x, ROOF - 0.12, HOUSE_Z[1] + 0.325), (0.24, 0.11, 0.02), FLOOD, 0.008, 1)
    for x in (-HOUSE_X, HOUSE_X):  # stays of the mast
        tube(body, [cross + [math.copysign(0.95, x), 0, 0], (math.copysign(HOUSE_X, x), ROOF, -4.0)], 0.009, STEEL, 4)
        tube(body, [tip - [0, 0.3, 0], (x, ROOF, -1.6)], 0.009, STEEL, 4)
    tube(body, [tip - [0, 0.25, 0], (0, h.sheer_y(0.985), -9.2)], 0.009, STEEL, 4)
    tube(body, [end, end - [0, 1.5, 0]], 0.010, STEEL, 5)
    box(body, end - [0, 1.6, 0], (0.12, 0.24, 0.08), RUST, 0.03, 2)
    tube(body, [end - [0, 1.72, 0], end - [0, 1.86, 0], end - [-0.06, 1.92, 0], end - [-0.12, 1.84, 0]], 0.018, STEEL, 6)
    revolve(body, [(0.0, 0.16), (0.13, 0.15), (0.15, 0.0), (0.0, 0.0)], WHITE, "y", (-0.95, ROOF + 0.32, -3.0), 18)  # radar on its post
    tube(body, [(-0.95, ROOF, -3.0), (-0.95, ROOF + 0.32, -3.0)], 0.04, WHITE, 7)
    box(body, (-0.95, ROOF + 0.52, -3.0), (1.35, 0.10, 0.13), WHITE, 0.03, 2, euler(y=24))
    for x, tall in ((0.7, 2.6), (-0.2, 1.7)):
        tube(body, [(x, ROOF + 0.05, -3.8), (x + 0.08, ROOF + tall, -3.6)], [0.012, 0.004], DARK, 5)
    c = np.array([0.75, ROOF + 0.32, -4.15])  # the searchlight
    revolve(body, [(0.0, 0.16), (0.10, 0.13), (0.15, 0.0), (0.155, -0.08)], DARK, "z", c, 18)
    revolve(front, [(0.14, -0.07), (0.08, -0.085), (0.0, -0.09)], WHITE_LAMP, "z", c, 18)
    tube(body, [c - [0, 0.30, 0], c], 0.03, DARK, 6)
    revolve(body, [(0.0, -0.55), (0.24, -0.53), (0.27, -0.44), (0.27, 0.44), (0.24, 0.53), (0.0, 0.55)], WHITE, "z", (-1.15, ROOF + 0.40, -1.95), 20)  # life raft
    # Blocks under the gallows, where the game fastens the warps.
    for side in (-1, 1):
        tube(body, [(side * 1.70, gy, gz), (side * 1.70, gy - 0.25, gz)], 0.02, STEEL, 6)
        revolve(body, [(0.0, -0.05), (0.17, -0.05), (0.13, 0.0), (0.17, 0.05), (0.0, 0.05)], RUST_DARK, "x", (side * 1.70, gy - 0.40, gz), 18)
        tube(body, [(side * 0.52, DECK_Y + 0.80, 1.40), (side * 1.70, gy - 0.24, gz)], 0.012, STEEL, 4)
        for y in (4.3, 5.2, 6.1):  # rungs between the legs
            k = (y - DECK_Y) / (gy - DECK_Y)
            tube(body, [(side * (2.28 - 0.23 * k), y, gz - 0.55 * (1 - k)), (side * (2.28 - 0.23 * k), y, gz + 0.50 * (1 - k))], 0.025, BUFF, 6)
    for x in np.arange(-0.9, 1.0, 0.3):  # floats wound into the net
        revolve(body, [(0.0, 0.10), (0.07, 0.07), (0.10, 0.0), (0.07, -0.07), (0.0, -0.10)], NET_ORANGE if int(round(x * 10)) % 2 else BUOY, "y", (x, dy + 0.60, dz + 0.10 * math.sin(x * 7)), 10)
    # The foredeck: windlass, anchor, bollards, a hatch, a rail on top of the bulwark.
    y = float(fore_y(-6.9))
    revolve(body, [(0.0, -0.55), (0.24, -0.55), (0.14, -0.35), (0.14, 0.35), (0.24, 0.55), (0.0, 0.55)], RUST, "x", (0, y + 0.36, -6.9), 18)
    box(body, (0, y + 0.20, -6.9), (0.5, 0.40, 0.42), GEAR, 0.04, 1)
    box(body, (0, float(fore_y(-5.7)) + 0.14, -5.60), (0.80, 0.30, 0.70), HOUSE, 0.05, 2)
    for side in (-1, 1):
        for z in (-7.8, -7.45):
            tube(body, [(side * 0.72, y, z), (side * 0.72, y + 0.42, z)], 0.075, GEAR, 9)
        t = np.linspace(h.t_at(-4.6), 0.985, 14)
        line = h.sheer(t, 0.06) + np.stack([0 * t, 0.45 * smooth(0, 0.15, (t - t[0]) / (t[-1] - t[0])), 0 * t], 1)
        tube(body, line * [side, 1, 1], 0.020, BUFF, 6)
        for i in (3, 6, 9, 12):
            tube(body, [line[i] * [side, 1, 1], h.sheer(t[i:i + 1], 0.06)[0] * [side, 1, 1]], 0.016, BUFF, 5)
        c = np.array([side * (float(h.skin_x(np.array([4.2]), np.array([-7.6]))[0]) + 0.10), 4.2, -7.6])  # an anchor in its pocket
        tube(body, [c + [0, 0.35, 0.10], c + [0, -0.35, -0.05]], 0.045, RUST_DARK, 7)
        tube(body, [c + [0, -0.12, -0.42], c + [0, -0.40, -0.05], c + [0, -0.12, 0.34]], [0.03, 0.06, 0.03], RUST_DARK, 7)
    # Tyres along the side, scuppers, and rust weeping from each of them.
    marks = Part()
    for z in (-3.6, -0.6, 2.4, 5.4, 8.0):
        dip(h.sheer(np.array([h.t_at(z)]), -0.13, -0.62)[0], 0.36, RUBBER, marks, 0.12, "x")
        q = h.sheer(np.array([h.t_at(z)]), 0.02, 0.05)[0]
        for d in (-0.16, 0.16):
            tube(marks, [q + [0, 0, d], q + [0.10, -0.30, d * 0.7]], 0.014, ROPE, 5)
    random = np.random.default_rng(41)
    patchy = lambda z, y0, y1, half_, look: streak(marks, h, z, y0, y1, half_, look)
    for z in (-2.2, 0.9, 3.9, 6.8):
        patchy(z, DECK_Y + 0.05, DECK_Y + 0.24, 0.30, DARK)
        for k in range(4):
            at = z + random.uniform(-0.27, 0.27)
            patchy(at, DECK_Y + 0.05 - random.uniform(0.35, 0.95), DECK_Y + 0.05, random.uniform(0.02, 0.06), RUST)
    for k in range(9):
        at = random.uniform(-7.4, 9.0)
        top = float(h.sheer_y(h.t_at(at))) - random.uniform(0.30, 0.5)
        patchy(at, top - random.uniform(0.2, 0.7), top, random.uniform(0.015, 0.045), RUST_DARK)
    patchy(-7.62, 3.0, 3.85, 0.10, RUST)
    patchy(-7.50, 2.75, 3.80, 0.04, RUST_DARK)
    body.both(marks)
    # Her name on both bows and across the stern, and her number.
    for reverse in (False, True):
        words = Part()
        hull_words(words, h, NAME, -6.05, 4.26, 0.27, HOUSE, reverse)
        hull_words(words, h, "PM 41", -1.98, 3.62, 0.34, HOUSE, reverse)
        body.merge(words, mirror=reverse)
    for text, y, size in ((NAME, 3.55, 0.26), ("PORT MAREN", 3.17, 0.15)):
        flat_ = text_outline(text, size)
        p = np.stack([flat_[..., 0], y + flat_[..., 1], np.full(flat_.shape[:-1], s["length"] / 2 + 0.012)], -1)
        body.add(p, np.broadcast_to((0.0, 0.0, 1.0), p.shape), HOUSE)
    # On deck: coils of rope, a basket, a hose, buoys on the rail, a bucket and spare net over the bulwark.
    for x, z, turns in ((-1.85, 0.9, 4), (1.75, 5.3, 4), (-1.7, 5.4, 3)):
        for k in range(turns):
            dip((x, DECK_Y + 0.03 + 0.045 * k, z), 0.30 - 0.03 * k, ROPE if x > 0 else NET_ORANGE, body, 0.035, "y")
    tube(body, [(-2.05, DECK_Y, 2.4), (-2.05, DECK_Y + 0.40, 2.4)], [0.22, 0.28], ORANGE, 16)
    revolve(body, [(0.25, 0.0), (0.0, 0.03)], FISH, "y", (-2.05, DECK_Y + 0.36, 2.4), 14)
    for z in (4.35, 4.85):
        revolve(body, [(0.0, 0.24), (0.15, 0.19), (0.22, 0.0), (0.15, -0.19), (0.0, -0.24)], NET_ORANGE, "y", (-2.18, DECK_Y + 0.80, z), 14)
    t = np.linspace(h.t_at(5.0), h.t_at(3.1), 14)
    drape = h.sheer(t, 0.02, 0.06)
    for k in range(5):
        low = 0.30 + 0.12 * math.sin(k * 2.1)
        sag = np.stack([0 * t + 0.10 + 0.01 * k, -low * (0.7 + 0.3 * np.sin(np.linspace(0, 9, 14) + k)), 0 * t], 1)
        tube(body, (drape + sag * [1, k / 4.0, 1]) * [-1, 1, 1], 0.045, NET, 6)
    # The full net, seen only when it has been hauled up.
    catch = b.part("Catch")
    c = np.array([0.0, 6.0, 8.35])
    revolve(catch, [(0.0, 1.20), (0.05, 1.15), (0.10, 0.85), (0.34, 0.55), (0.58, 0.10), (0.62, -0.30), (0.48, -0.70), (0.22, -0.92), (0.0, -0.96)], FISH, "y", c, 20)
    for k in range(14):
        a = 2 * math.pi * k / 14
        ring = [(0.05, 1.15), (0.11, 0.85), (0.36, 0.55), (0.60, 0.10), (0.64, -0.30), (0.50, -0.70), (0.23, -0.93)]
        for way in (-1, 1):
            tube(catch, [c + [r * math.cos(a + way * 0.42 * i), y, r * math.sin(a + way * 0.42 * i)] for i, (r, y) in enumerate(ring)], 0.012, NET, 4)
    tube(catch, [c + [0, -0.94, 0], c + [0.03, -1.35, 0.02]], [0.05, 0.10], NET_ORANGE, 8)


def streak(part, hull, z, y0, y1, half, look):
    """A narrow patch lying on the side of the hull."""
    zz, yy = np.meshgrid(np.array([z - half, z, z + half]), np.linspace(y0, y1, 5), indexing="ij")
    zz = z + (zz - z) * np.linspace(0.45, 1.0, 5)[None, :]
    x = hull.skin_x(yy, zz)
    e = 0.02
    n = np.stack([1 + 0 * x, -(hull.skin_x(yy + e, zz) - x) / e, -(hull.skin_x(yy, zz + e) - x) / e], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    part.grid(np.stack([x, yy, zz], -1) + n * 0.008, n, look)


def hull_words(part, hull, words, z, y, size, look, reverse):
    """Words along the right-hand side at one height, as a signwriter would paint them."""
    shape = text_outline(words, size)
    zz, yy = z + (shape[..., 0] if reverse else -shape[..., 0]), y + shape[..., 1]
    x = hull.skin_x(yy, zz)
    e = 0.02
    n = np.stack([1 + 0 * x, -(hull.skin_x(yy + e, zz) - x) / e, -(hull.skin_x(yy, zz + e) - x) / e], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    part.add(np.stack([x, yy, zz], -1) + n * 0.02, n, look)


def trawler_hulls(b):
    """Everything she can stand on, walk into or bump her head against, each piece convex."""
    s, h = b.s, b.hull
    out = {}
    t = np.linspace(0, 1, 16)
    z = np.linspace(-8.6, 9.5, 14)
    under = np.concatenate([h.keel(t), h.chine(t)])
    under[:, 1] = np.minimum(under[:, 1], DECK_Y)
    out["HullLow"] = twice(np.concatenate([under, np.stack([h.skin_x(np.full(14, DECK_Y), z), np.full(14, DECK_Y), z], 1)]))
    z = np.linspace(BREAK, -9.1, 6)
    out["HullFore"] = twice(np.concatenate([np.stack([np.maximum(h.skin_x(np.asarray(y, float) + 0 * z, z), 0), y + 0 * z, z], 1) for y in (np.full(6, DECK_Y), fore_y(z))]))
    wall = lambda a, c, y: np.concatenate([(h.sheer(h.t_at(np.linspace(a, c, 4)), inset) * [1, 1 if top else 0, 1]) + [0, 0 if top else y, 0] for inset in (0.0, 0.14) for top in (True, False)])
    for name, a, c, y in (("Aft", 9.4, 4.5, DECK_Y), ("Mid", 4.5, -0.5, DECK_Y), ("Side", -0.5, BREAK, DECK_Y), ("Bow", BREAK, -7.0, 4.35), ("Stem", -7.0, -8.6, 4.45), ("Tip", -8.6, -9.4, 4.6)):
        piece = wall(a, c, y)
        out["HullRight" + name], out["HullLeft" + name] = piece, piece * [-1, 1, 1]
    top = float(h.sheer_y(0.0))
    x = float(h.sheer_x(0.0))
    out["HullStern"] = block(-x, x, DECK_Y, top, 9.30, 9.50)
    z0, z1, w = *HOUSE_Z, HOUSE_X
    out["HullFloor"] = block(-w, w, DECK_Y, FLOOR, z0, z1)
    out["HullFront"] = block(-w, w, FLOOR, ROOF, z0, z0 + 0.10)
    side = block(w - 0.10, w, FLOOR, ROOF, z0, z1)
    out["HullHouseRight"], out["HullHouseLeft"] = side, side * [-1, 1, 1]
    door = block(0.5, w, FLOOR, ROOF, z1 - 0.10, z1)
    out["HullDoorRight"], out["HullDoorLeft"] = door, door * [-1, 1, 1]
    out["HullRoof"] = block(-w - 0.15, w + 0.15, ROOF - 0.12, ROOF + 0.10, z0 - 0.25, z1 + 0.35)
    out["HullSteps"] = np.array([[x_, y, z_] for x_ in (-0.5, 0.5) for y, z_ in ((DECK_Y, z1), (FLOOR, z1), (DECK_Y, z1 + 1.42))])
    z, y = s["wheel"]
    out["HullConsole"] = block(-0.65, 0.65, FLOOR, y + 0.06, z - 0.61, z - 0.12)
    out["HullWinch"] = block(-1.0, 1.0, DECK_Y, DECK_Y + 0.92, 0.85, 1.75)
    out["HullHatch"] = block(-0.81, 0.81, DECK_Y, DECK_Y + 0.46, 2.59, 4.01)
    out["HullBoxes"] = block(1.86, 2.45, DECK_Y, DECK_Y + 0.62, 2.2, 3.85)
    out["HullDrum"] = block(-1.40, 1.40, DECK_Y, DECK_Y + 1.60, 5.95, 7.15)
    leg = np.concatenate([block(2.16, 2.40, DECK_Y, DECK_Y + 0.02, 7.7, 8.95), block(1.94, 2.16, 7.4, 7.5, 8.2, 8.5)])
    out["HullLegRight"], out["HullLegLeft"] = leg, leg * [-1, 1, 1]
    out["HullBeam"] = block(-2.2, 2.2, 7.34, 7.56, 8.24, 8.46)
    out["HullWindlass"] = block(-0.55, 0.55, 4.45, 4.95, -7.15, -6.65)
    return out


TRAWLER = dict(id="trawler", name="Marthe Elin", make=Trawler, hulls=trawler_hulls, length=19.0, beam=2.90, chine=2.35, high=4.10, spring=1.40, rake=2.6, draft=WATER,
               sole=FLOOR, wheel=(-3.40, 5.24), column=-20, draw=draw_trawler)

DESIGNS_2 = [DUNLIN, TRAWLER]


def build_one(spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    boat = spec["make"](spec)
    spec["draw"](boat)
    parts = dict(boat.finish())
    parts["Lid"] = boat.lid()
    far = spec["make"](spec, far=True)
    spec["draw"](far)
    whole = Part()
    for part in far.finish().values():
        whole.merge(part)
    for slot in whole.slot:
        slot[slot == GLASS] = DETAIL
    parts["Far"] = whole
    z, y = spec["wheel"]
    origins = {"Steering": (0, y, z), "Outboard": (0, 0, spec["length"] / 2 + 0.05)}
    report = []
    for name, part in parts.items():
        if part.count():
            part.to_object(name, origins.get(name, (0, 0, 0)))
            report.append("%s %d" % (name, part.count()))
    for name, points in spec["hulls"](boat).items():
        write_hull(name, points)
    path = os.path.join(ROOT, "assets/vehicles", spec["id"] + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
    print("BUILT %-8s %s" % (spec["id"], ", ".join(report)))


if __name__ == "__main__":
    asked = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for design in DESIGNS_2:
        if not asked or design["id"] in asked:
            build_one(design)
