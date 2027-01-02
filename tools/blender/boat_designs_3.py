"""The harbour tug of Tarrowmouth, and the lighter it tows, made with the parts of build_boats.py and of the trawler.

blender -b --python-exit-code 1 -P tools/blender/boat_designs_3.py -- [harbour_tug|tow_barge]

The tug is broad and low behind and high before: a thick roll of rubber round the bow to push with, a boat deck level with a quay,
a wheelhouse that looks every way, two funnels, and the hook amidships. All names, liveries and shapes are invented for this game.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boat_designs_2 import *  # noqa: F403

CREAM = Look("c9bd9c", 0.0, 0.5)
TEAL = Look("1d5a58", 0.0, 0.45)
AMBER = Look("c98a1e", 0.0, 0.5)
TUG_DECK = Look("47524c", 0.0, 0.92)
BOOT = Look("57231c", 0.0, 0.85)
TUG_WATER, MAIN, BOATS, HELM, EAVES = 3.0, 4.10, 6.70, 7.00, 9.28  # waterline, low deck, roof of the house, floor and roof of the wheelhouse
BREAK_T, AFT_T = -5.6, 11.75
HOUSE_T = (-5.6, 1.9)
HOUSE_W = 2.75
WHEEL_Z = (-5.0, -1.5)
WHEEL_W = 1.95
SILL_T, HEAD_T = 7.98, 9.02
FUNNEL = (1.95, 0.55)  # x, z
HOOK = (0.0, 5.30, 3.35)
TUG_NAME = "TARROW"  # the company's, as there are several of them


def fore_t(z):
    return 5.85 + 0.5 * np.clip((BREAK_T - np.asarray(z, float)) / 6.0, 0, 1)


class Tug(Boat):
    def shell(self):
        s, h = self.s, self.hull
        half = Part()
        t = h.ts()
        v = np.linspace(0, 1, h.nb + 1)
        low = h.keel(t)[:, None] * (1 - v)[None, :, None] + h.chine(t)[:, None] * v[None, :, None]
        surface(half, low, BOOT, lambda p: np.stack([p[..., 0] * 0.2, -np.ones(p.shape[:2]), np.zeros(p.shape[:2])], -1))
        out = lambda p: np.stack([np.ones(p.shape[:2]), np.zeros(p.shape[:2]), -0.5 * smooth(0, -s["length"] / 2, p[..., 2])], -1)
        at = lambda y: np.clip((y - h.chine_y(t)) / np.maximum(h.sheer_y(t) - h.chine_y(t), 1e-6), 0, 1)
        marks = [0 * t, at(TUG_WATER + 0.05), at(TUG_WATER + 0.20), np.maximum(at(h.sheer_y(t) - 0.20), at(TUG_WATER + 0.20)), 1 + 0 * t]
        for (a, c), look, n in zip(zip(marks, marks[1:]), (BOOT, CREAM, PAINT_LOOK, AMBER), (3, 1, h.ns, 1)):
            surface(half, np.stack([h.side(t, a * (1 - k) + c * k) for k in np.linspace(0, 1, n + 1)], 1), look, out)
        section = np.concatenate([h.keel(np.zeros(1)), h.chine(np.zeros(1)), np.stack([h.side(0.0, x) for x in np.linspace(0, 1, 9)[1:]])])
        low = section[:, 1] <= TUG_WATER + 0.25
        flat(half, np.stack([section[low] * [0, 1, 1], section[low]], 1), (0, 0, 1), BOOT)
        i = int(low.sum()) - 1
        flat(half, np.stack([section[i:] * [0, 1, 1], section[i:]], 1), (0, 0, 1), PAINT_LOOK)
        ring = 6 if self.far else 9
        # The belt of rubber: a thick roll round the bow, a thinner one along the sides, and blocks hung below the roll.
        bow = np.linspace(0.70, 1.0, 9 if self.far else 26)
        line = h.sheer(bow, 0.0) - np.stack([0 * bow, 0.62 + 0 * bow, 0 * bow], 1)
        line[:, 0] = h.skin_x(line[:, 1], line[:, 2]) + 0.20 * (1 - smooth(0.985, 1.0, bow))
        line[:, 2] -= 0.18 * smooth(0.9, 1.0, bow)
        tube(half, line, 0.40, RUBBER, ring + 3)
        side = np.linspace(h.t_at(11.9), 0.715, 8 if self.far else 24)
        y = h.sheer_y(side) - 0.62
        z = h.sheer_z(side)
        tube(half, np.stack([h.skin_x(y, z) + 0.06, y, z], 1), 0.21, RUBBER, ring)
        tube(half, h.sheer(t, 0.04, 0.0), 0.075, CREAM, ring)
        if not self.far:
            for k in np.linspace(0.74, 0.985, 11):
                c = h.sheer(np.array([k]))[0]
                for d, r in ((1.18, 0.30), (1.72, 0.27)):
                    x = float(h.skin_x(np.array([c[1] - d]), np.array([c[2] + 0.35 * d]))[0])
                    if x > 0.25:
                        box(half, (x + 0.06, c[1] - d, c[2] + 0.35 * d), (r, 0.46, 0.56), RUBBER, 0.08, 2, euler(y=-35 * smooth(0.72, 0.98, k), z=-14))
        self.decks(half)
        self.part("Body").both(half)

    def decks(self, half):
        h = self.hull
        z = np.linspace(BREAK_T, AFT_T, 7 if self.far else 30)
        t = h.t_at(z)
        x = h.skin_x(np.full(len(z), MAIN), z) - 0.14
        edge = np.stack([x, np.full(len(z), MAIN), z], 1)
        flat(half, np.stack([edge * [0, 1, 1], edge], 1), UP, TUG_DECK)
        top = h.sheer(t, 0.12)
        self.top = top
        surface(half, np.stack([edge, top], 1), CREAM, sideways(-1.0))
        for i, way in ((-1, -1.0), (0, 1.0)):
            high = top[i, 1] if i == -1 else float(fore_t(BREAK_T))
            flat(half, np.array([[0, MAIN, z[i]], [edge[i, 0], MAIN, z[i]], [0, high, z[i]], [top[i, 0], high, z[i]]]).reshape(2, 2, 3), (0, 0, way), CREAM)
        z = np.linspace(BREAK_T, -11.6, 8 if self.far else 22)
        z = z[h.skin_x(fore_t(z), z) > 0.2]
        rim = np.stack([np.maximum(h.skin_x(fore_t(z), z) - 0.12, 0.0), fore_t(z), z], 1)
        flat(half, np.stack([rim * [0, 1, 1], rim], 1), UP, TUG_DECK)
        surface(half, np.stack([rim, h.sheer(h.t_at(z), 0.12)], 1), CREAM, sideways(-1.0))

    def lid(self):
        part = Part()
        top = self.top - [0, 0.12, 0]
        flat(part, np.stack([top * [-1, 1, 1], top], 1), UP, DARK)
        return part

    def house(self):
        """A long casing with doors and round lights, its roof the boat deck, and the wheelhouse on it, glass all round and leaning out."""
        body, inner, glass = self.part("Body"), self.part("Interior"), self.part("Glass")
        seg = 1 if self.far else 3
        z0, z1 = HOUSE_T
        box(body, (0, (MAIN + BOATS) / 2 - 0.05, (z0 + z1) / 2), (HOUSE_W * 2, BOATS - MAIN - 0.10, z1 - z0), CREAM, 0.22, seg)
        box(body, (0, BOATS - 0.06, (z0 + z1) / 2 + 0.1), (HOUSE_W * 2 + 0.5, 0.12, z1 - z0 + 0.6), TUG_DECK, 0.04, 1)
        box(body, (0, BOATS - 0.11, (z0 + z1) / 2 + 0.1), (HOUSE_W * 2 + 0.56, 0.14, z1 - z0 + 0.66), AMBER, 0.05, 1)
        w0, w1, w = *WHEEL_Z, WHEEL_W
        box(body, (0, (BOATS + SILL_T) / 2, (w0 + w1) / 2), (w * 2, SILL_T - BOATS, w1 - w0), CREAM, 0.10, seg) if self.far else None
        # Its outline, cut at the corners, from the front middle round to the back.
        cut = 0.75
        ring = [(-w + cut, w0), (w - cut, w0), (w, w0 + cut), (w, w1 - 0.35), (w - 0.35, w1), (-w + 0.35, w1), (-w, w1 - 0.35), (-w, w0 + cut)]
        lean = 0.16
        sides = len(ring)
        middle = np.array([0, (w0 + w1) / 2])
        corner = lambda k, y: np.array([0, y, 0]) + np.insert((np.array(ring[k % sides]) - middle) * (1 + lean * np.clip((y - SILL_T) / (HEAD_T - SILL_T), 0, 1.25) / w) + middle, 1, 0.0)
        for k in range(sides):
            a, c = corner(k, BOATS), corner(k + 1, BOATS)
            along = (c - a) / np.linalg.norm(c - a)
            n = np.cross([0, 1, 0], along)
            n = n if n @ ((a + c) / 2 - [middle[0], BOATS, middle[1]]) > 0 else -n
            door = k == 4
            quad = lambda y0, y1, part, look, shift=0.0, sign=1.0, cut0=0.0, cut1=0.0: flat(part, np.array([[corner(k, y0) + along * cut0, corner(k, y1) + along * cut0], [corner(k + 1, y0) - along * cut1, corner(k + 1, y1) - along * cut1]]) + n * shift, n * sign, look)
            quad(BOATS, SILL_T, body, CREAM)
            quad(BOATS, SILL_T, inner, HOUSE_IN, -0.06, -1.0)
            quad(HEAD_T, EAVES, body, CREAM)
            quad(SILL_T, HEAD_T, glass, LENS, 0.0, 1.0, 0.07, 0.07)
            quad(SILL_T, HEAD_T, glass, LENS, -0.012, -1.0, 0.07, 0.07)
            tube(body, [corner(k, SILL_T - 0.03), corner(k, HEAD_T + 0.05)], 0.065, CREAM, 5 if self.far else 7)
            if not self.far:
                tube(body, [corner(k, SILL_T), corner(k + 1, SILL_T)], 0.045, TEAL, 6)
                wide = np.linalg.norm(c - a)
                for j in range(1, int(wide / 1.15) + 1):  # bars between the panes
                    f = j / (int(wide / 1.15) + 1)
                    tube(body, [corner(k, SILL_T) * (1 - f) + corner(k + 1, SILL_T) * f, corner(k, HEAD_T) * (1 - f) + corner(k + 1, HEAD_T) * f], 0.03, CREAM, 6)
        rows = [(EAVES - 0.06, 1.02, PAINT_LOOK), (EAVES + 0.10, 1.10, PAINT_LOOK), (EAVES + 0.22, 0.98, CREAM)]
        for (ya, ka, look), (yb, kb, _) in zip(rows, rows[1:]):
            for k in range(sides):
                p = lambda k_, y, f: (corner(k_, EAVES) - [0, 0, middle[1]]) * [f + 0.06, 0, f + 0.06] + [0, y, middle[1]]
                q = np.array([[p(k, ya, ka), p(k, yb, kb)], [p(k + 1, ya, ka), p(k + 1, yb, kb)]])
                n = np.cross(q[1, 0] - q[0, 0], q[0, 1] - q[0, 0])
                mid = q.mean((0, 1)) - [0, EAVES - 2.0, middle[1]]
                n = n / np.linalg.norm(n) * (1 if n @ mid > 0 else -1)
                flat(body, q, n, look)
        for y, f, way, look, part in ((EAVES + 0.22, 1.04, 1, CREAM, body), (EAVES - 0.06, 1.08, -1, CREAM, body), (HEAD_T + 0.02, 0.97, -1, HOUSE_IN, inner), (HELM, 0.97, 1, HOUSE_IN, inner)):
            # Triangle fans as grids with one side closed to the middle.
            edge = np.stack([(corner(k, EAVES if f > 1 else BOATS) - [0, 0, middle[1]]) * [f, 0, f] + [0, y, middle[1]] for k in range(sides + 1)])
            flat(part, np.stack([edge * [0, 1, 0] + [0, 0, middle[1]], edge], 1), (0, way, 0), look)
        for side in (-1, 1):  # funnels, leaning back, with a teal band
            x, z = side * FUNNEL[0], FUNNEL[1]
            sec = 7 if self.far else 20
            foot, head = np.array([x, BOATS - 0.05, z]), np.array([x, 9.75, z + 0.35])
            at = lambda f: foot * (1 - f) + head * f
            for a, c, r, look in ((0.0, 0.58, 0.46, AMBER), (0.58, 0.80, 0.475, TEAL), (0.80, 1.0, 0.46, DARK)):
                tube(body, [at(a), at(c)], r, look, sec)
            if not self.far:
                tube(body, [at(1.0), at(1.10) + [0, 0, 0.08]], 0.14, DARK, 9)
                tube(body, [at(1.0) + [0, 0, 0.22], at(1.07) + [0, 0, 0.30]], 0.09, DARK, 8)
                tube(body, [at(0.56), at(0.60)], 0.49, CREAM, sec)
                tube(body, [at(0.78), at(0.82)], 0.49, CREAM, sec)


def draw_tug(b):
    b.shell()
    s, h, far = b.s, b.hull, b.far
    b.house()
    b.helm(0.0, *s["wheel"], screen=0.04, wide=1.5, look=HOUSE_IN)
    body = b.part("Body")
    front, rear = b.part("LightsFront"), b.part("LightsRear")
    seg = 5 if far else 10
    # The mast stands on the wheelhouse, the towing lights one below the other on it.
    foot, tip = np.array([0, EAVES + 0.1, -2.1]), np.array([0, 13.3, -1.7])
    for side in (-1, 1):
        tube(body, [foot + [side * 0.55, 0, 0.5], foot * 0.35 + tip * 0.65], 0.045, AMBER, seg)
    tube(body, [foot, tip], [0.085, 0.045], AMBER, seg)
    # The hook on its post, and the hoop aft that keeps the hawser off the deck.
    hx, hy, hz = HOOK
    tube(body, [(0, MAIN, hz - 0.45), (0, hy + 0.35, hz - 0.45)], 0.24, AMBER, seg)
    for side in (-1, 1):
        tube(body, [(side * 0.85, MAIN, hz - 1.0), (0, hy + 0.05, hz - 0.45)], 0.10, AMBER, seg)
    tube(body, [(0, hy, hz - 0.3), (0, hy, hz), (0, hy - 0.22, hz + 0.16), (0, hy - 0.36, hz), (0, hy - 0.26, hz - 0.12)], [0.10, 0.10, 0.085, 0.07, 0.04], DARK, seg)
    for z, top in ((7.9, 5.95),):
        x = float(h.skin_x(np.array([MAIN + 0.5]), np.array([z]))[0]) - 0.25
        a = np.linspace(0, math.pi, 7 if far else 21)
        tube(body, np.stack([x * np.cos(a), MAIN + 0.55 + (top - MAIN - 0.55) * np.sin(a) ** 0.6, z + 0 * a], 1), 0.11, AMBER, seg)
    # A winch abaft the house.
    wz = 2.35
    for side in (-1, 1):
        box(body, (side * 1.75, MAIN + 0.45, wz + 0.25), (0.14, 0.9, 1.0), TEAL, 0.03, 1)
    revolve(body, [(0.0, 1.10), (0.44, 1.10), (0.44, 1.16), (0.24, 1.18), (0.24, 1.62), (0.44, 1.64), (0.44, 1.70), (0.0, 1.70)], ROPE, "x", (0, MAIN + 0.55, wz + 0.25), 10 if far else 22)
    revolve(body, [(0.0, -1.70), (0.44, -1.70), (0.44, -1.64), (0.24, -1.62), (0.24, -1.18), (0.44, -1.16), (0.44, -1.10), (0.0, -1.10)], ROPE, "x", (0, MAIN + 0.55, wz + 0.25), 10 if far else 22)
    # A launch on the boat deck would hide the view astern: a raft in its drum on either side instead.
    for side in (-1, 1):
        revolve(body, [(0.0, -0.62), (0.30, -0.60), (0.33, -0.5), (0.33, 0.5), (0.30, 0.60), (0.0, 0.62)], WHITE, "z", (side * 2.3, BOATS + 0.42, -1.0), 8 if far else 20)
    if far:
        return
    # Doors, round lights, grilles.
    for side in (-1, 1):
        for z in (-4.7, -3.4, -2.1, 0.9):
            revolve(body, [(0.24, 0.0), (0.24, 0.03), (0.18, 0.035)], STEEL, "x", (side * HOUSE_W, 5.55, z), 20, flip=side < 0)
            revolve(body, [(0.18, 0.03), (0.0, 0.03)], Look("1a2326", 0.0, 0.1), "x", (side * HOUSE_W, 5.55, z), 20, flip=side < 0)
        box(body, (side * (HOUSE_W + 0.005), MAIN + 1.08, -0.6), (0.05, 1.92, 0.86), TEAL, 0.03, 2)
        box(body, (side * (HOUSE_W + 0.03), MAIN + 1.05, -0.28), (0.05, 0.05, 0.16), STEEL, 0.01, 1)
        dip((side * (HOUSE_W + 0.06), 5.35, 0.18), 0.30, ORANGE, body, 0.07, "x")
        box(body, (side * 1.5, MAIN + 1.08, HOUSE_T[1] + 0.005), (0.86, 1.92, 0.05), TEAL, 0.03, 2)
        # A ladder up to the boat deck, and the rail round it.
        for d in (-0.22, 0.22):
            tube(body, [(side * 0.62 + d, MAIN, HOUSE_T[1] + 0.20), (side * 0.62 + d, BOATS + 0.9, HOUSE_T[1] + 0.34)], 0.025, STEEL, 6) if side < 0 else None
        if side < 0:
            for k in range(9):
                tube(body, [(-0.84, MAIN + 0.3 * (k + 1), HOUSE_T[1] + 0.21 + 0.006 * k), (-0.40, MAIN + 0.3 * (k + 1), HOUSE_T[1] + 0.21 + 0.006 * k)], 0.018, STEEL, 5)
        x = HOUSE_W + 0.16
        line = [(side * 0.95, HOUSE_T[1] + 0.32), (side * x, HOUSE_T[1] + 0.32), (side * x, 0.2)]
        for y in (0.5, 0.98):
            tube(body, [(px, BOATS + y, pz) for px, pz in line], 0.022, CREAM, 6)
        for px, pz in line + [(side * x, 1.2), (side * 1.9, HOUSE_T[1] + 0.32)]:
            tube(body, [(px, BOATS, pz), (px, BOATS + 0.98, pz)], 0.022, CREAM, 6)
    # Lamps: red and green at the wheelhouse, two white ones and a yellow for the tow on the mast, floodlights over the low deck.
    for side, look in ((-1, RED_LAMP), (1, GREEN_LAMP)):
        box(body, (side * (WHEEL_W + 0.34), 9.16, -3.6), (0.20, 0.05, 0.5), DARK, 0.01, 1)
        box(front, (side * (WHEEL_W + 0.34), 9.29, -3.7), (0.15, 0.18, 0.15), look, 0.03, 2)
    for y in (12.75, 12.05, 11.35):
        c = foot + (tip - foot) * ((y - foot[1]) / (tip[1] - foot[1])) + [0, 0, -0.16]
        revolve(front, [(0.0, 0.11), (0.085, 0.10), (0.085, -0.10), (0.0, -0.11)], WHITE_LAMP, "y", c, 14)
        box(body, c + [0, -0.14, 0.08], (0.11, 0.04, 0.26), DARK, 0.01, 1)
    box(rear, foot * 0.55 + tip * 0.45 + [0, 0, 0.14], (0.13, 0.16, 0.12), STERN_LAMP, 0.03, 2)
    for x in (-1.3, 1.3):
        box(body, (x, EAVES + 0.30, -1.15), (0.36, 0.24, 0.18), DARK, 0.03, 1, euler(x=-35))
        box(front, (x, EAVES + 0.245, -1.065), (0.30, 0.17, 0.03), FLOOD, 0.01, 1, euler(x=-35))
        c = np.array([x * 0.9, EAVES + 0.55, -4.5])  # searchlights
        revolve(body, [(0.0, 0.20), (0.13, 0.16), (0.19, 0.0), (0.195, -0.10)], DARK, "z", c, 18)
        revolve(front, [(0.18, -0.09), (0.10, -0.105), (0.0, -0.11)], WHITE_LAMP, "z", c, 18)
        tube(body, [c - [0, 0.35, 0], c], 0.04, DARK, 6)
    cross = foot * 0.35 + tip * 0.65
    tube(body, [cross - [1.0, 0, 0], cross + [1.0, 0, 0]], 0.03, AMBER, 7)
    revolve(body, [(0.0, 0.16), (0.15, 0.15), (0.17, 0.0), (0.0, 0.0)], WHITE, "y", cross + [0, 0.05, -0.30], 18)
    box(body, cross + [0, 0.27, -0.30], (1.7, 0.11, 0.14), WHITE, 0.03, 2, euler(y=17))
    for x, tall in ((0.9, 2.4), (-0.8, 1.9), (-0.95, 1.2)):
        tube(body, [cross + [x, 0, 0], cross + [x, tall, 0.05]], [0.013, 0.004], DARK, 5)
    # Foredeck: a winch for the bow hawser, a staple it runs through, bollards.
    y = float(fore_t(-7.6))
    revolve(body, [(0.0, -0.95), (0.50, -0.95), (0.50, -0.88), (0.30, -0.86), (0.30, 0.86), (0.50, 0.88), (0.50, 0.95), (0.0, 0.95)], ROPE, "x", (0, y + 0.55, -7.5), 22)
    for side in (-1, 1):
        box(body, (side * 1.05, y + 0.45, -7.5), (0.16, 0.9, 0.9), TEAL, 0.04, 1)
        for z in (-8.9, -8.45):
            yy = float(fore_t(z))
            tube(body, [(side * 1.35, yy, z), (side * 1.35, yy + 0.5, z)], 0.11, TEAL, 10)
        for z in (6.2, 6.75, 10.3, 10.8):
            tube(body, [(side * 3.15, MAIN, z), (side * 3.15, MAIN + 0.55, z)], 0.12, TEAL, 10)
    a = np.linspace(0, math.pi, 15)
    yy = float(fore_t(-9.9))
    tube(body, np.stack([0.62 * np.cos(a), yy + 1.15 * np.sin(a) ** 0.7, -9.9 + 0 * a], 1), 0.11, AMBER, 9)
    # Tyres along the sides, scuppers, rust.
    marks = Part()
    for z in np.arange(-4.6, 11.0, 2.2):
        c = h.sheer(np.array([h.t_at(z)]), 0.0, -0.95)[0]
        c[0] = float(h.skin_x(np.array([c[1]]), np.array([c[2]]))[0]) + 0.22
        dip(c, 0.42, RUBBER, marks, 0.15, "x")
        q = h.sheer(np.array([h.t_at(z)]), 0.02, 0.05)[0]
        for d in (-0.18, 0.18):
            tube(marks, [q + [0, 0, d], q + [0.28, -0.45, d * 0.8]], 0.015, STEEL, 5)
    random = np.random.default_rng(17)
    for z in (-3.4, 0.0, 3.4, 6.8, 9.4):
        streak(marks, h, z, MAIN + 0.04, MAIN + 0.22, 0.34, DARK)
        for k in range(3):
            at = z + random.uniform(-0.3, 0.3)
            streak(marks, h, at, MAIN - random.uniform(0.3, 0.75), MAIN + 0.05, random.uniform(0.02, 0.05), RUST)
    body.both(marks)
    for reverse in (False, True):
        flat_ = text_outline(TUG_NAME, 0.34)  # on the side of the house: the hull has no room between its fenders
        words = Part()
        p = np.stack([np.full(flat_.shape[:-1], HOUSE_W + 0.012), 6.02 + flat_[..., 1], -1.9 + (flat_[..., 0] if reverse else -flat_[..., 0])], -1)
        words.add(p, np.broadcast_to((1.0, 0.0, 0.0), p.shape), TEAL)
        body.merge(words, mirror=reverse)
        flat_ = text_outline(TUG_NAME, 0.26)  # and on a board at the wheelhouse
        side = -1 if reverse else 1
        box(body, (side * (WHEEL_W + 0.02), 7.45, -3.0), (0.04, 0.40, 2.0), TEAL, 0.01, 1) if reverse else box(body, (side * (WHEEL_W + 0.02), 7.45, -3.0), (0.04, 0.40, 2.0), TEAL, 0.01, 1)
        p = np.stack([np.full(flat_.shape[:-1], WHEEL_W + 0.05), 7.45 - 0.13 + flat_[..., 1], -3.0 + (flat_[..., 0] if reverse else -flat_[..., 0])], -1)
        board = Part()
        board.add(p, np.broadcast_to((1.0, 0.0, 0.0), p.shape), CREAM)
        body.merge(board, mirror=reverse)
    for text, y, size in ((TUG_NAME, 4.38, 0.30), ("TARROWMOUTH", 3.95, 0.17)):
        flat_ = text_outline(text, size)
        p = np.stack([flat_[..., 0], y + flat_[..., 1], np.full(flat_.shape[:-1], s["length"] / 2 + 0.012)], -1)
        body.add(p, np.broadcast_to((0.0, 0.0, 1.0), p.shape), CREAM)
    # Coils of hawser on the low deck, a grating, a hose box.
    for x, z, turns in ((-2.2, 9.2, 5), (2.3, 9.4, 4), (0.0, 10.4, 5)):
        for k in range(turns):
            dip((x, MAIN + 0.05 + 0.08 * k, z), 0.62 - 0.05 * k, ROPE, body, 0.055, "y")
    box(body, (2.6, MAIN + 0.25, 4.6), (0.7, 0.5, 1.1), ORANGE, 0.04, 2)


def tug_hulls(b):
    h = b.hull
    out = {}
    t = np.linspace(0, 1, 16)
    z = np.linspace(-11.0, 12.0, 14)
    under = np.concatenate([h.keel(t), h.chine(t)])
    under[:, 1] = np.minimum(under[:, 1], MAIN)
    out["HullLow"] = twice(np.concatenate([under, np.stack([h.skin_x(np.full(14, MAIN), z), np.full(14, MAIN), z], 1)]))
    z = np.linspace(BREAK_T, -11.5, 7)
    out["HullFore"] = twice(np.concatenate([np.stack([np.maximum(h.skin_x(np.asarray(y, float) + 0 * z, z), 0), y + 0 * z, z], 1) for y in (np.full(7, MAIN), fore_t(z))]))
    wall = lambda a, c, y: np.concatenate([(h.sheer(h.t_at(np.linspace(a, c, 4)), inset) * [1, 1 if top else 0, 1]) + [0, 0 if top else y, 0] for inset in (0.0, 0.16) for top in (True, False)])
    for name, a, c, y in (("Aft", 11.9, 6.0, MAIN), ("Mid", 6.0, 0.0, MAIN), ("Side", 0.0, BREAK_T, MAIN), ("Bow", BREAK_T, -8.8, 5.85), ("Stem", -8.8, -10.8, 6.1), ("Tip", -10.8, -11.9, 6.3)):
        piece = wall(a, c, y)
        out["HullRight" + name], out["HullLeft" + name] = piece, piece * [-1, 1, 1]
    top, x = float(h.sheer_y(0.0)), float(h.sheer_x(0.0))
    out["HullStern"] = block(-x, x, MAIN, top, 11.78, 12.0)
    out["HullHouse"] = block(-HOUSE_W, HOUSE_W, MAIN, BOATS, *HOUSE_T)
    out["HullBoats"] = block(-HOUSE_W - 0.25, HOUSE_W + 0.25, BOATS - 0.15, BOATS, HOUSE_T[0] - 0.2, HOUSE_T[1] + 0.4)
    out["HullWheel"] = block(-WHEEL_W, WHEEL_W, BOATS, EAVES + 0.2, *WHEEL_Z)
    funnel = block(FUNNEL[0] - 0.46, FUNNEL[0] + 0.46, BOATS, 9.9, FUNNEL[1] - 0.46, FUNNEL[1] + 0.75)
    out["HullFunnelRight"], out["HullFunnelLeft"] = funnel, funnel * [-1, 1, 1]
    out["HullPost"] = block(-0.3, 0.3, MAIN, HOOK[1] + 0.3, HOOK[2] - 0.8, HOOK[2] - 0.15)
    out["HullWinch"] = block(-1.85, 1.85, MAIN, MAIN + 1.0, 2.1, 3.1)
    return out


HARBOUR_TUG = dict(id="harbour_tug", name="Harbour tug", make=Tug, hulls=tug_hulls, length=24.0, beam=4.35, chine=3.7, high=4.95, spring=2.45, rake=2.4, draft=TUG_WATER,
                   sole=HELM, wheel=(-4.0, 8.04), column=-20, draw=draw_tug)

# ================================================================= The lighter: a flat iron box with a deck full of other people's things

RUST_HULL = Look("3c3f40", 0.1, 0.85)
LIGHTER_DECK = Look("6d6459", 0.0, 0.92)
CRATE = Look("8b6a42", 0.0, 0.85)
TARP = Look("3f5a4b", 0.0, 0.8)
LONG, WIDE, TALL = 30.0, 9.0, 3.0  # metres, the keel at y = 0


def build_barge(far):
    body = Part()
    seg = 1 if far else 2
    prow = 3.2

    def rake(q, p):  # both ends rise from the water
        under = np.clip((1.5 - p[..., 1]) / 1.5, 0, 1)
        p[..., 2] -= np.sign(p[..., 2]) * under * prow * np.clip((np.abs(p[..., 2]) - (LONG / 2 - 4)) / 4, 0, 1)
        return p
    rows = [(-LONG / 2, 1.35, 0), (-LONG / 2 + prow, 0.0, 1), (LONG / 2 - prow, 0.0, 1), (LONG / 2, 1.35, 0)]
    line = [(LONG / 2, TALL), (-LONG / 2, TALL), (-LONG / 2, 1.35), (-LONG / 2 + prow, 0), (LONG / 2 - prow, 0), (LONG / 2, 1.35)]
    for side in (-1, 1):  # sides, in strips so that the colours can change at the water
        z = np.linspace(-LONG / 2, LONG / 2, 21)
        bottom = np.interp(z, [-LONG / 2, -LONG / 2 + prow, LONG / 2 - prow, LONG / 2], [1.35, 0, 0, 1.35])
        for y0, y1, look in ((0.0, 1.45, BOOT), (1.45, TALL, PAINT_LOOK)):
            a, c = np.maximum(bottom, y0), np.maximum(bottom, y1)
            flat(body, np.stack([np.stack([0 * z + side * WIDE / 2, a, z], 1), np.stack([0 * z + side * WIDE / 2, c, z], 1)], 1), (side, 0, 0), look)
    for end in (-1, 1):
        zz = end * LONG / 2
        flat(body, np.array([[(-WIDE / 2, 1.35, zz), (WIDE / 2, 1.35, zz)], [(-WIDE / 2, TALL, zz), (WIDE / 2, TALL, zz)]]), (0, 0, end), PAINT_LOOK)
        n = np.array([0, -prow, end * 1.35]) / math.hypot(prow, 1.35)
        flat(body, np.array([[(-WIDE / 2, 1.35, zz), (WIDE / 2, 1.35, zz)], [(-WIDE / 2, 0, zz - end * prow), (WIDE / 2, 0, zz - end * prow)]]), n, BOOT)
    flat(body, np.array([[(-WIDE / 2, 0, -LONG / 2 + prow), (WIDE / 2, 0, -LONG / 2 + prow)], [(-WIDE / 2, 0, LONG / 2 - prow), (WIDE / 2, 0, LONG / 2 - prow)]]), (0, -1, 0), BOOT)
    flat(body, np.array([[(-WIDE / 2, TALL, -LONG / 2), (WIDE / 2, TALL, -LONG / 2)], [(-WIDE / 2, TALL, LONG / 2), (WIDE / 2, TALL, LONG / 2)]]), UP, LIGHTER_DECK)
    corners = [(-WIDE / 2, TALL - 0.35, -LONG / 2), (WIDE / 2, TALL - 0.35, -LONG / 2), (WIDE / 2, TALL - 0.35, LONG / 2), (-WIDE / 2, TALL - 0.35, LONG / 2)]
    tube(body, corners, 0.20, RUBBER, 6 if far else 9, closed=True)
    # The load: crates in rows, two long things under canvas, a drum of cable.
    random = np.random.default_rng(5)
    for i, (x, z, w, tall, d, look) in enumerate(((-2.3, -7.2, 3.4, 2.3, 3.2, CRATE), (1.9, -7.6, 3.6, 1.7, 2.6, CRATE), (2.1, -4.3, 2.8, 2.5, 2.9, CRATE), (-2.4, -3.4, 2.9, 1.5, 3.0, CRATE), (0.0, 2.6, 5.4, 2.1, 6.6, TARP), (-2.2, 9.0, 2.6, 2.0, 2.6, CRATE))):
        turn = euler(y=random.uniform(-3, 3))
        box(body, (x, TALL + tall / 2, z), (w, tall, d), look, 0.35 if look is TARP else 0.04, seg, turn)
        if look is CRATE and not far:
            for u in np.linspace(-0.5, 0.5, 4):
                box(body, np.array([x, TALL + tall / 2, z]) + turn @ np.array([u * (w - 0.18), 0, 0]), (0.14, tall + 0.03, d + 0.06), WOOD, 0.01, 1, turn)
            for v in (-0.42, 0.42):
                box(body, (x, TALL + tall * (0.5 + v), z), (w + 0.06, 0.16, d + 0.06), WOOD, 0.01, 1, turn)
        if look is TARP and not far:
            for zz in np.linspace(-2.8, 2.8, 5):
                tube(body, [(x - w / 2 - 0.35, TALL + 0.02, z + zz), (x - w / 2 - 0.02, TALL + tall - 0.35, z + zz), (x - w / 2 + 0.35, TALL + tall + 0.02, z + zz), (x + w / 2 - 0.35, TALL + tall + 0.02, z + zz), (x + w / 2 + 0.02, TALL + tall - 0.35, z + zz), (x + w / 2 + 0.35, TALL + 0.02, z + zz)], 0.025, ROPE, 5)
    revolve(body, [(0.0, -0.9), (1.15, -0.9), (1.15, -0.75), (0.7, -0.74), (0.7, 0.74), (1.15, 0.75), (1.15, 0.9), (0.0, 0.9)], CRATE, "x", (2.0, TALL + 1.15, 9.0), 12 if far else 28)
    revolve(body, [(0.7, -0.74), (0.98, -0.72), (0.98, 0.72), (0.7, 0.74)], DARK, "x", (2.0, TALL + 1.15, 9.0), 12 if far else 28)
    if not far:
        for end in (-1, 1):  # the towing bridle's pads, bollards, a lamp, draught marks of rust
            for x in (-3.4, 3.4):
                for d in (0.0, 0.5):
                    tube(body, [(x, TALL, end * (13.6 - d)), (x, TALL + 0.55, end * (13.6 - d))], 0.13, DARK, 10)
            tube(body, [(0, TALL, end * 14.2), (0, TALL + 0.6, end * 14.2)], 0.18, AMBER, 12)
            tube(body, [(0.5, TALL, end * 14.4), (0.5, TALL + 1.6, end * 14.4)], 0.03, STEEL, 6)
        for side in (-1, 1):
            for z in np.arange(-10.5, 11, 3.5):
                dip((side * (WIDE / 2 + 0.12), TALL - 0.95, z), 0.40, RUBBER, body, 0.14, "x")
            for k in range(16):
                z, w_, tall = random.uniform(-14, 14), random.uniform(0.05, 0.25), random.uniform(0.4, 1.2)
                x = side * (WIDE / 2 + 0.006)
                flat(body, np.array([[(x, TALL - 0.4 - tall, z), (x, TALL - 0.4, z - w_)], [(x, TALL - 0.4 - tall, z + 0.02), (x, TALL - 0.4, z + w_)]]), (side, 0, 0), RUST if k % 2 else RUST_DARK)
    lamps = Part()
    for end in (-1, 1):
        box(lamps, (0.5, TALL + 1.68, end * 14.4), (0.14, 0.18, 0.14), WHITE_LAMP, 0.03, 1)
    return body, lamps


def build_tow_barge():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body, lamps = build_barge(False)
    far, more = build_barge(True)
    far.merge(more)
    for name, part in (("Body", body), ("LightsFront", lamps), ("Far", far)):
        part.to_object(name)
    path = os.path.join(ROOT, "assets/vehicles", "tow_barge.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True,
                              export_vertex_color="ACTIVE", export_animations=False, export_apply=False)
    print("BUILT tow_barge Body %d, Far %d" % (body.count(), far.count()))


if __name__ == "__main__":
    asked = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not asked or "harbour_tug" in asked:
        build_one(HARBOUR_TUG)
    if not asked or "tow_barge" in asked:
        build_tow_barge()
