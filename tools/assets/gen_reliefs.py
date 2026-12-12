"""Carved wall reliefs of the dwarf city: one scene per piece of history (world/city/dwarf_city.gd HISTORY) and two worn friezes.
Each is drawn as a height map and turned into a stone colour image and a normal map -> assets/city_reliefs/.
Run: python tools/assets/gen_reliefs.py"""
import math, os, random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "assets", "city_reliefs")
H = 512
S = 2                       # drawn at twice the size, then reduced
FIELD, CUT, LOW, MID, HIGH = 110, 55, 150, 185, 225


class Carving:
    def __init__(self, aspect, seed):
        self.w = int(H * aspect)
        self.img = Image.new("L", (self.w * S, H * S), FIELD)
        self.d = ImageDraw.Draw(self.img)
        self.rng = random.Random(seed)
        self.frame()

    # coordinates are given in the finished image's pixels
    def _p(self, pts):
        return [(x * S, y * S) for x, y in pts]

    def poly(self, pts, tone=MID, edge=CUT):
        self.d.polygon(self._p(pts), fill=tone, outline=edge, width=3 * S)

    def box(self, x0, y0, x1, y1, tone=MID, edge=CUT):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], tone, edge)

    def disc(self, x, y, r, tone=MID, edge=CUT):
        self.d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=tone, outline=edge, width=3 * S)

    def line(self, pts, width=4, tone=CUT):
        self.d.line(self._p(pts), fill=tone, width=int(width * S), joint="curve")

    def frame(self):
        self.box(8, 8, self.w - 8, H - 8, FIELD, CUT)
        x = 22
        while x < self.w - 30:
            for y in (20, H - 40):
                self.poly([(x, y + 18), (x + 10, y), (x + 20, y + 18)], LOW)
            x += 24

    def dwarf(self, x, ground, h, face=True, beard=True, arm=None, tone=MID, helmet=True):
        """A stocky figure of height h standing on `ground`. arm: list of points (relative, in h) from the shoulder."""
        u = h / 100.0
        for side in (-1, 1):
            self.box(x + side * 6 * u, ground - 24 * u, x + side * 19 * u, ground, LOW)
        self.poly([(x - 28 * u, ground - 22 * u), (x - 22 * u, ground - 66 * u), (x + 22 * u, ground - 66 * u), (x + 28 * u, ground - 22 * u)], tone)
        self.box(x - 26 * u, ground - 40 * u, x + 26 * u, ground - 33 * u, HIGH)
        self.disc(x, ground - 76 * u, 14 * u, tone)
        if not face:
            self.disc(x, ground - 76 * u, 11 * u, HIGH, HIGH)
            return
        if beard:
            self.poly([(x - 15 * u, ground - 74 * u), (x + 15 * u, ground - 74 * u), (x, ground - 40 * u)], HIGH)
            for dx in (-5, 0, 5):
                self.line([(x + dx * u, ground - 68 * u), (x + dx * 0.4 * u, ground - 48 * u)], 2)
        for dx in (-5, 5):
            self.disc(x + dx * u, ground - 79 * u, 2.2 * u, CUT)
        if helmet:
            self.poly([(x - 16 * u, ground - 83 * u), (x - 10 * u, ground - 95 * u), (x, ground - 100 * u), (x + 10 * u, ground - 95 * u), (x + 16 * u, ground - 83 * u)], HIGH)
        if arm:
            pts = [(x + ax * u, ground - ay * u) for ax, ay in arm]
            self.line(pts, 12 * u, CUT)
            self.line(pts, 8 * u, HIGH)

    def axe(self, x, y, size, down=False):
        k = -1 if down else 1
        self.line([(x, y), (x, y - k * size)], 7, HIGH)
        top = y - k * size
        self.poly([(x, top), (x + size * 0.34, top - k * size * 0.08), (x + size * 0.38, top + k * size * 0.26), (x, top + k * size * 0.2)], HIGH)

    def pick(self, x, y, size):
        self.line([(x, y), (x, y - size)], 7, HIGH)
        self.line([(x - size * 0.38, y - size * 0.78), (x, y - size), (x + size * 0.38, y - size * 0.78)], 10, HIGH)

    def hammer(self, x, y, size):
        self.line([(x, y), (x, y - size)], 7, HIGH)
        self.box(x - size * 0.22, y - size * 1.12, x + size * 0.22, y - size * 0.86, HIGH)

    def golem(self, x, ground, h, arm_up=False, face_left=True):
        u = h / 100.0
        for side in (-1, 1):
            self.box(x + side * 7 * u, ground - 30 * u, x + side * 24 * u, ground, LOW)
        self.box(x - 30 * u, ground - 74 * u, x + 30 * u, ground - 30 * u, MID)
        self.box(x - 14 * u, ground - 96 * u, x + 14 * u, ground - 74 * u, MID)
        self.box(x - 10 * u, ground - 88 * u, x + 10 * u, ground - 83 * u, CUT)
        for side in (-1, 1):
            if arm_up and side == (-1 if face_left else 1):
                self.box(x + side * 31 * u, ground - 108 * u, x + side * 47 * u, ground - 62 * u, MID)
                self.box(x + side * 27 * u, ground - 126 * u, x + side * 51 * u, ground - 106 * u, HIGH)
            else:
                self.box(x + side * 31 * u, ground - 72 * u, x + side * 45 * u, ground - 28 * u, MID)
                self.box(x + side * 29 * u, ground - 28 * u, x + side * 48 * u, ground - 12 * u, HIGH)
        self.disc(x, ground - 52 * u, 8 * u, LOW)

    def arch(self, x, ground, w, h, tone=LOW):
        r = w / 2.0
        outer = [(x - r - 18, ground)] + [(x - (r + 18) * math.cos(a), ground - h + r - (r + 18) * math.sin(a)) for a in [i * math.pi / 14 for i in range(15)]] + [(x + r + 18, ground)]
        self.poly(outer, tone)
        inner = [(x - r, ground)] + [(x - r * math.cos(a), ground - h + r - r * math.sin(a)) for a in [i * math.pi / 14 for i in range(15)]] + [(x + r, ground)]
        self.poly(inner, CUT)

    def chest(self, x, ground, w):
        self.box(x - w / 2, ground - w * 0.55, x + w / 2, ground, MID)
        self.poly([(x - w / 2, ground - w * 0.55), (x - w * 0.36, ground - w * 0.82), (x + w * 0.36, ground - w * 0.82), (x + w / 2, ground - w * 0.55)], HIGH)
        self.box(x - w * 0.08, ground - w * 0.6, x + w * 0.08, ground - w * 0.36, HIGH)

    def runes(self, x0, x1, y, size, mark=True):
        x = x0
        while x < x1 - size:
            for _ in range(self.rng.randint(2, 3)):
                a = (x + self.rng.choice([0, 0.5, 1]) * size * 0.6, y + self.rng.choice([0, 0.5, 1]) * size)
                b = (x + self.rng.choice([0, 0.5, 1]) * size * 0.6, y + self.rng.choice([0, 0.5, 1]) * size)
                self.line([(x + size * 0.3, y), (x + size * 0.3, y + size)], 3, HIGH)
                self.line([a, b], 3, HIGH)
            x += size
        if mark and self.rng.random() < 0.6:
            self.disc(x1 + 4, y + size / 2, 4, HIGH)

    def ground_line(self, y, x0=24, x1=None):
        self.box(x0, y, x1 if x1 else self.w - 24, y + 12, LOW)

    def save(self, name, seed):
        height = self.img.resize((self.w, H), Image.LANCZOS)
        soft = height.filter(ImageFilter.GaussianBlur(2.2))
        px = soft.load()
        rng = random.Random(seed)
        grain = Image.effect_noise((self.w, H), 30)
        blot = Image.effect_noise((self.w // 56 + 2, H // 56 + 2), 55).resize((self.w, H), Image.BICUBIC)
        wide = soft.filter(ImageFilter.GaussianBlur(11))
        colour = Image.new("RGB", (self.w, H))
        normal = Image.new("RGB", (self.w, H))
        cp, np_, gp, bp, wp = colour.load(), normal.load(), grain.load(), blot.load(), wide.load()
        for y in range(H):
            for x in range(self.w):
                dx = (px[min(x + 1, self.w - 1), y] - px[max(x - 1, 0), y]) / 255.0
                dy = (px[x, min(y + 1, H - 1)] - px[x, max(y - 1, 0)]) / 255.0
                nx, ny, nz = -dx * 5.0, dy * 5.0, 1.0
                k = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
                np_[x, y] = (int((nx * k * 0.5 + 0.5) * 255), int((ny * k * 0.5 + 0.5) * 255), int((nz * k * 0.5 + 0.5) * 255))
                # raised stone is paler, the hollows around it hold shadow and grime; light falls from above
                v = 0.78 + (px[x, y] - FIELD) / 255.0 * 0.62 + (px[x, y] - wp[x, y]) / 255.0 * 0.75 + dy * 0.55
                v *= 1.0 + (gp[x, y] - 128) / 1500.0 + (bp[x, y] - 128) / 800.0
                v = max(0.12, min(1.25, v))
                cp[x, y] = (int(min(255, 150 * v)), int(min(255, 132 * v)), int(min(255, 108 * v)))
        crack = ImageDraw.Draw(colour)
        for _ in range(max(2, self.w // 320)):
            x, y = rng.uniform(20, self.w - 20), 8.0
            pts = [(x, y)]
            while y < H * rng.uniform(0.35, 0.9):
                x += rng.uniform(-18, 18)
                y += rng.uniform(10, 32)
                pts.append((x, y))
            crack.line(pts, fill=(52, 44, 36), width=2)
        colour.save(os.path.join(OUT, name + ".png"), optimize=True)
        normal.save(os.path.join(OUT, name + "_n.png"), optimize=True)
        print("relief", name, self.w, H)


def gate():
    c = Carving(3.6 / 2.8, 1)
    g = 380
    c.arch(c.w / 2, g, 200, 300)
    c.ground_line(g)
    for x, face in ((105, 1), (c.w - 105, -1)):
        c.dwarf(x, g, 190, arm=[(face * 20, 58), (face * 42, 34)])
        a, b = x + face * 48, x + face * 112                   # laid down before the gate
        c.line([(a, g - 9), (b, g - 9)], 7, HIGH)
        c.poly([(b, g - 9), (b - face * 6, g - 34), (b + face * 18, g - 30), (b + face * 12, g - 4)], HIGH)
    c.dwarf(c.w / 2, g, 120)
    c.runes(70, c.w - 90, 405, 22, False)
    return c


def court():
    c = Carving(3.4 / 2.8, 2)
    g = 420
    c.ground_line(g)
    for i, x in enumerate((110, c.w / 2, c.w - 110)):
        c.box(x - 66, g - 34, x + 66, g, LOW)
        c.dwarf(x, g - 34, 250, face=i < 2, beard=i < 2, helmet=i < 2, arm=[(20, 58), (36, 46)] if i < 2 else None)
        if i == 0:
            c.pick(x + 96, g - 90, 170)
        elif i == 1:
            c.hammer(x + 96, g - 90, 165)
    return c


def throne():
    c = Carving(9.0 / 2.8, 3)
    w = c.w
    # halls under halls, the diggers going down
    for i in range(4):
        x0, y = 40 + i * w * 0.14, 130 + i * 88
        c.box(x0, y, x0 + w * 0.19, y + 12, LOW)
        for k in range(3 if i < 3 else 2):
            x = x0 + 45 + k * 85
            c.dwarf(x, y, 74, arm=[(20, 58), (34, 60)])
            c.pick(x + 30, y - 22, 40)
    # something below opens its eyes
    ex, ey = w * 0.64, H - 92
    c.poly([(ex - 190, H - 42), (ex - 120, ey - 52), (ex, ey - 76), (ex + 120, ey - 52), (ex + 190, H - 42)], LOW)
    for side in (-1, 1):
        x = ex + side * 62
        c.poly([(x - 42, ey), (x, ey - 24), (x + 42, ey), (x, ey + 22)], HIGH)
        c.box(x - 6, ey - 16, x + 6, ey + 14, CUT)
    # the high seat: a ruler points at the stone and figures rise from it
    sx = w - 120
    c.box(sx - 78, 300, sx + 78, 420, LOW)
    c.box(sx - 56, 120, sx + 56, 300, LOW)
    c.dwarf(sx, 330, 190, arm=[(-20, 60), (-58, 66), (-92, 60)])
    for i, x in enumerate((w * 0.66, w * 0.74, w * 0.82)):
        sink = 30 - i * 14
        c.golem(x, 262 + sink, 90 + i * 14)
        c.poly([(x - 50, 262 + sink), (x - 30, 244 + sink), (x - 8, 258 + sink), (x + 18, 240 + sink), (x + 50, 262 + sink), (x + 50, 282), (x - 50, 282)], LOW)
    c.ground_line(282, int(w * 0.6), int(w * 0.87))
    return c


def workshop():
    c = Carving(4.6 / 2.8, 4)
    g = 420
    c.ground_line(g)
    c.golem(c.w * 0.36, g, 250)
    c.dwarf(c.w * 0.12, g, 190, arm=[(20, 60), (46, 56), (68, 52)])
    c.dwarf(c.w * 0.58, g, 190, arm=[(-20, 62), (-48, 64), (-80, 60)])
    cx, cy = c.w * 0.36, g - 130
    c.disc(cx, cy, 30, HIGH)                                    # the word set in its chest
    c.line([(cx - 14, cy - 12), (cx + 12, cy - 12), (cx - 10, cy + 14), (cx + 14, cy + 14)], 6)
    c.arch(c.w * 0.83, g, 110, 250)                             # and it is sent to stand at a door
    c.golem(c.w * 0.83, g, 150, arm_up=True)
    return c


def sanctuary():
    c = Carving(4.6 / 2.8, 5)
    rows = 11
    for r in range(rows):
        y = 62 + r * 34
        if r < 7:
            c.runes(40, c.w - 70, y, 21)
        elif r == 7:
            c.runes(40, c.w * 0.47, y, 21, False)               # stops partway across, in the middle of a name
            c.line([(c.w * 0.47 + 8, y), (c.w * 0.47 + 8, y + 12)], 3, HIGH)
        if r <= 7:
            c.line([(34, y + 28), (c.w - 34 if r < 7 else c.w * 0.5, y + 28)], 2, LOW)
    return c


def edge():
    c = Carving(3.0 / 2.8, 6)
    for row in range(3):
        y = 130 + row * 70
        for i in range(8 - row):
            x = 55 + i * 46 + row * 20
            c.dwarf(x, y, 52, beard=i % 3 == 0)
        c.line([(36, y + 8), (c.w - 60, y + 8)], 3, LOW)
    c.dwarf(130, 440, 96, arm=[(18, 60), (30, 78)])             # one stays behind, facing a guardian
    c.golem(c.w - 130, 440, 160, arm_up=True)
    c.ground_line(440)
    return c


def vault():
    c = Carving(3.6 / 2.8, 7)
    g = 400
    c.ground_line(g)
    c.arch(c.w * 0.34, g, 120, 250)
    c.box(c.w * 0.34 - 60, g - 190, c.w * 0.34 + 60, g, LOW)     # the closed door
    c.line([(c.w * 0.34, g - 186), (c.w * 0.34, g - 4)], 5)
    for dx in (-14, 14):
        c.disc(c.w * 0.34 + dx, g - 92, 9, HIGH)
    for x, face in ((c.w * 0.34 - 128, True), (c.w * 0.34 + 128, False)):
        c.golem(x, g, 130, face_left=face)
    c.chest(c.w * 0.26, 462, 66)
    c.chest(c.w * 0.42, 462, 66)
    # one thing shown apart, and only a dwarf's hand reaching for it
    x, y = c.w - 105, 210
    for i in range(12):
        a = i * math.tau / 12
        c.line([(x + 50 * math.cos(a), y + 50 * math.sin(a)), (x + 72 * math.cos(a), y + 72 * math.sin(a))], 5, HIGH)
    c.poly([(x, y - 42), (x + 30, y), (x, y + 42), (x - 30, y)], HIGH)
    c.box(x - 34, 420, x + 6, 462, LOW)
    c.poly([(x - 40, 420), (x - 42, 360), (x - 28, 356), (x - 22, 392), (x - 16, 332), (x - 3, 332), (x - 2, 392), (x + 6, 340), (x + 19, 342), (x + 14, 396), (x + 30, 366), (x + 38, 376), (x + 14, 424)], MID)
    return c


def frieze_diggers():
    c = Carving(3.8 / 2.8, 8)
    g = 400
    c.ground_line(g)
    for i, x in enumerate((110, 262, 414)):
        c.dwarf(x, g, 190, arm=[(20, 58), (34, 66)])
        c.pick(x + 62, g - 100, 100) if i != 1 else c.hammer(x + 62, g - 100, 96)
    c.runes(50, c.w - 60, 428, 22, False)
    return c


def frieze_knots():
    c = Carving(3.8 / 2.8, 9)
    for y in (150, 330):
        x = 60
        while x < c.w - 60:
            c.poly([(x, y), (x + 46, y - 70), (x + 92, y), (x + 46, y + 70)], LOW)
            c.poly([(x + 22, y), (x + 46, y - 36), (x + 70, y), (x + 46, y + 36)], HIGH)
            c.disc(x + 46, y, 9, CUT)
            x += 98
    c.ground_line(234)
    return c


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i, f in enumerate([gate, court, throne, workshop, sanctuary, edge, vault, frieze_diggers, frieze_knots]):
        f().save(f.__name__, 100 + i)
