"""Esineikonit (32x32 pikselitaide): valmiit asekuvat epic-weapons-paketista (nobg) ja samalla tekniikalla piirretyt omat; kehykset ja taso-ääriviivat.
Käyttö: python tools/dev/icon_items.py  -> debug/output/ui_ref/icon_items.png (koekuva)."""
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont
import os

PACK = "C:/Users/thoma/Projects/mfantasy-b/debug/output/ui_ref/items_ref/fantasy_epicweapons_pack1_nobg.png"
RARITY = {1: (104, 196, 76), 2: (48, 200, 232), 3: (240, 190, 62)}   # ääriviiva tason mukaan (sama kuin paketin vihreä, syaani, kulta)
PACK_ROW = {1: 2, 2: 1, 3: 3}
N = 8   # ylinäytteistys piirrossa

def shade(c, k): return tuple(max(0, min(255, int(v * k))) for v in c)

class Art:
    def __init__(self):
        self.im = Image.new("RGBA", (32 * N, 32 * N), (0, 0, 0, 0))

    def part(self, pts, base, bevel=1.0, closed=True):
        s = 32 * N / 64.0
        pts = [(x * s, y * s) for x, y in pts]
        m = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(m).polygon(pts, fill=255)
        layer = Image.new("RGBA", self.im.size, base + (255,))
        d = int(1.6 * N * bevel)
        lo = ImageChops.subtract(m, ImageChops.offset(m, d, d))        # ylä-vasen reuna: vaalea
        sh = ImageChops.subtract(m, ImageChops.offset(m, -d, -d))      # ala-oikea reuna: tumma
        layer.paste(Image.new("RGBA", self.im.size, shade(base, 1.38) + (255,)), mask=lo)
        layer.paste(Image.new("RGBA", self.im.size, shade(base, 0.62) + (255,)), mask=sh)
        self.im.paste(layer, mask=m)

    def ell(self, cx, cy, rx, ry, base, bevel=1.0):
        pts = [(cx + rx * __import__("math").cos(a / 24 * 6.2832), cy + ry * __import__("math").sin(a / 24 * 6.2832)) for a in range(24)]
        self.part(pts, base, bevel)

    def line(self, pts, col, w=1.4):
        s = 32 * N / 64.0
        ImageDraw.Draw(self.im).line([(x * s, y * s) for x, y in pts], fill=col + (255,), width=int(w * N))

    def finish(self, rarity_col):
        small = self.im.resize((32, 32), Image.NEAREST)
        a = small.split()[3].point(lambda v: 255 if v > 100 else 0)
        small.putalpha(a)
        # tumma sisäreuna ja taso-ääriviiva (1 px ulkopuolelle)
        grown = a.filter(ImageFilter.MaxFilter(3))
        ring = ImageChops.subtract(grown, a)
        out = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        out.paste(Image.new("RGBA", (32, 32), rarity_col + (255,)), mask=ring)
        inner = ImageChops.subtract(a, a.filter(ImageFilter.MinFilter(3)))
        dark = Image.new("RGBA", (32, 32), (18, 14, 12, 255))
        small.paste(dark, mask=inner.point(lambda v: 150 if v else 0))
        out.alpha_composite(small)
        return out

class ArtRich:
    """Rikkaampi versio: pehmeä volyymivarjostus (valo ylävasemmalta), pintakohina, hehkuva tausta tason värillä; pikselöidään samoin kuin taitokuvat."""
    def __init__(self):
        import numpy as np
        self.np = np
        self.px = np.zeros((32 * N, 32 * N, 3), dtype=float)
        self.mask = np.zeros((32 * N, 32 * N), dtype=bool)
        self.rng = np.random.default_rng(7)

    def part(self, pts, base, bevel=1.0):
        np = self.np
        s = 32 * N / 64.0
        m = Image.new("L", (32 * N, 32 * N), 0)
        ImageDraw.Draw(m).polygon([(x * s, y * s) for x, y in pts], fill=255)
        h = np.array(m.filter(ImageFilter.GaussianBlur(3.2 * N * bevel)), dtype=float) / 255.0
        gy, gx = np.gradient(h)
        light = np.clip(-(gx + gy) * 62.0 * N / 8, -0.75, 0.75)
        shade_f = 1.0 + light + (h - 0.6) * 0.35
        noise = 1.0 + (self.rng.standard_normal(h.shape) * 0.035)
        col = np.array(base, dtype=float)[None, None, :] * (shade_f * noise)[..., None]
        mm = np.array(m) > 127
        # kapea tumma reuna osan ympärille (erottaa osat toisistaan)
        edge = mm & ~np.array(m.filter(ImageFilter.MinFilter(2 * N + 1))) .astype(bool)
        col[edge] *= 0.55
        self.px[mm] = np.clip(col[mm], 0, 255)
        self.mask |= mm

    def ell(self, cx, cy, rx, ry, base, bevel=1.0):
        import math
        self.part([(cx + rx * math.cos(a / 24 * 6.2832), cy + ry * math.sin(a / 24 * 6.2832)) for a in range(24)], base, bevel)

    def line(self, pts, col, w=1.4):
        s = 32 * N / 64.0
        img = Image.fromarray(self.np.clip(self.px, 0, 255).astype("uint8"))
        ImageDraw.Draw(img).line([(x * s, y * s) for x, y in pts], fill=col, width=int(w * N))
        self.px = self.np.array(img, dtype=float)
        m = Image.new("L", img.size, 0)
        ImageDraw.Draw(m).line([(x * s, y * s) for x, y in pts], fill=255, width=int(w * N))
        self.mask |= self.np.array(m) > 127

    def finish(self, rarity_col):
        np = self.np
        size = 32 * N
        obj = np.dstack([np.clip(self.px * 1.22, 0, 255), self.mask * 255.0]).astype("uint8")
        return compose_rich(Image.fromarray(obj, "RGBA"), rarity_col)


def compose_rich(obj, rarity_col, fill=0.86):
    """Kohde (RGBA) keskelle suurennettuna, hehkuva tausta tason värillä; pikselöinti kuten taitokuvissa."""
    import numpy as np
    size = 32 * N
    bb = obj.getbbox()
    obj = obj.crop(bb)
    k = fill * size / max(obj.size)
    obj = obj.resize((max(1, int(obj.width * k)), max(1, int(obj.height * k))), Image.NEAREST if obj.width <= 64 else Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(obj, ((size - obj.width) // 2, (size - obj.height) // 2))
    arr = np.array(canvas, dtype=float)
    mask = arr[..., 3] > 127
    yy, xx = np.mgrid[0:size, 0:size]
    d = np.sqrt((xx - size / 2) ** 2 + (yy - size * 0.52) ** 2) / (size * 0.66)
    glow = np.clip(1.0 - d, 0, 1) ** 1.4
    rc = np.array(rarity_col, dtype=float)
    bg = np.zeros((size, size, 3)) + np.array([22, 17, 14])
    ang = np.arctan2(yy - size * 0.52, xx - size / 2)
    rays = 0.78 + 0.22 * np.sin(ang * 9.0 + 0.7)
    bg += (glow * rays)[..., None] * rc * 0.85
    halo = np.array(Image.fromarray((mask * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(4 * N)), dtype=float) / 255.0
    bg += halo[..., None] * rc * 0.45
    # varjo kohteen alle
    sh = np.roll(np.roll(mask, 3 * N, axis=0), 2 * N, axis=1)
    bg[sh & ~mask] *= 0.55
    out = np.where(mask[..., None], arr[..., :3], bg)
    img = Image.fromarray(np.clip(out, 0, 255).astype("uint8"), "RGB")
    small = img.resize((32, 32), Image.BOX)
    q = small.quantize(colors=18, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    ImageDraw.Draw(q).rectangle([0, 0, 31, 31], outline=(18, 14, 12))
    return q.convert("RGBA")


ART = Art

# --- omat piirrokset ---------------------------------------------------------
BONE = (214, 202, 170); STEEL = (118, 124, 138); DSTEEL = (70, 74, 88); LEATHER = (134, 88, 52); DLEATHER = (86, 56, 36)
CLOTH = (96, 62, 124); GOLD = (222, 170, 56); RED = (176, 40, 40); GREEN = (84, 220, 110); BLUE = (92, 160, 236); DARK = (40, 34, 44)

def helm_bone():
    a = ART()
    a.part([(14, 44), (13, 28), (20, 17), (32, 13), (44, 17), (51, 28), (50, 44), (42, 50), (22, 50)], BONE)
    a.part([(26, 34), (30, 34), (29, 42), (27, 42)], DARK); a.part([(34, 34), (38, 34), (37, 42), (35, 42)], DARK)
    a.part([(30, 44), (34, 44), (33, 51), (31, 51)], shade(BONE, .75))
    a.part([(12, 30), (6, 20), (9, 14), (16, 26)], shade(BONE, .9)); a.part([(52, 30), (58, 20), (55, 14), (48, 26)], shade(BONE, .9))
    return a

def helm_crest():
    a = ART()
    a.part([(14, 46), (13, 30), (20, 20), (32, 16), (44, 20), (51, 30), (50, 46), (44, 50), (20, 50)], STEEL)
    a.part([(18, 36), (46, 36), (46, 42), (18, 42)], DARK)
    a.part([(30, 18), (34, 18), (34, 36), (30, 36)], DSTEEL)
    a.part([(24, 18), (28, 6), (32, 4), (36, 6), (40, 18), (32, 14)], RED)
    a.line([(24, 46), (40, 46)], DSTEEL, 1.2)
    return a

def helm_night():
    a = ART()
    a.part([(14, 52), (12, 30), (22, 14), (32, 10), (42, 14), (52, 30), (50, 52), (40, 46), (24, 46)], CLOTH)
    a.part([(22, 28), (42, 28), (44, 42), (32, 46), (20, 42)], (20, 14, 28))
    a.ell(27, 35, 2.2, 1.6, (210, 220, 120)); a.ell(37, 35, 2.2, 1.6, (210, 220, 120))
    a.line([(22, 18), (32, 12), (42, 18)], shade(CLOTH, 1.5), 1.0)
    return a

def hide_scrap():
    a = ART()
    a.part([(16, 12), (26, 8), (32, 14), (38, 8), (48, 12), (52, 26), (46, 30), (46, 54), (18, 54), (18, 30), (12, 26)], LEATHER)
    a.part([(26, 8), (32, 14), (38, 8), (36, 22), (28, 22)], DLEATHER)
    a.line([(22, 30), (22, 52)], BONE, 0.9); a.line([(42, 30), (42, 52)], BONE, 0.9)
    for y in (34, 40, 46): a.line([(20, y), (24, y)], BONE, 0.9); a.line([(40, y), (44, y)], BONE, 0.9)
    return a

def plate_scale():
    a = ART()
    a.part([(14, 14), (26, 8), (32, 12), (38, 8), (50, 14), (54, 28), (46, 30), (46, 54), (18, 54), (18, 30), (10, 28)], STEEL)
    for r, y in enumerate((20, 28, 36, 44)):
        for x in range(20 + (r % 2) * 4, 46, 8): a.ell(x, y, 4.2, 3.4, shade(STEEL, 1.1 - 0.05 * r))
    a.part([(26, 8), (32, 12), (38, 8), (36, 16), (28, 16)], DSTEEL)
    return a

def cloak_dusk():
    a = ART()
    a.part([(20, 8), (44, 8), (56, 54), (42, 48), (32, 56), (22, 48), (8, 54)], CLOTH)
    a.part([(28, 8), (36, 8), (38, 50), (32, 56), (26, 50)], shade(CLOTH, .7))
    a.ell(32, 12, 4.5, 3.2, GOLD); a.line([(32, 16), (32, 24)], GOLD, 1.0)
    a.line([(18, 18), (14, 44)], shade(CLOTH, 1.6), 1.0); a.line([(46, 18), (50, 44)], shade(CLOTH, 1.6), 1.0)
    return a

def boots_soft():
    a = ART()
    a.part([(20, 8), (38, 8), (38, 34), (54, 42), (54, 54), (16, 54), (16, 34), (20, 34)], LEATHER)
    a.part([(14, 52), (56, 52), (56, 58), (14, 58)], DLEATHER)
    for y in (14, 20, 26): a.line([(20, y), (38, y)], BONE, 1.0)
    return a

def boots_runner():
    a = ART()
    a.part([(20, 8), (38, 8), (38, 34), (54, 42), (54, 54), (16, 54), (16, 34), (20, 34)], (96, 64, 40))
    a.part([(14, 52), (56, 52), (56, 58), (14, 58)], DARK)
    a.part([(38, 18), (54, 10), (50, 24), (38, 28)], GOLD)   # siipimäinen kiilto
    a.part([(18, 44), (52, 44), (52, 48), (18, 48)], shade(GOLD, .8))
    return a

def charm_tooth():
    a = ART()
    a.line([(14, 6), (24, 22), (32, 26), (40, 22), (50, 6)], DLEATHER, 1.8)
    a.part([(28, 24), (36, 24), (38, 34), (33, 56), (31, 56), (26, 34)], BONE)
    a.part([(28, 24), (36, 24), (35, 30), (29, 30)], DLEATHER)
    return a

def charm_spark():
    a = ART()
    a.line([(14, 6), (24, 20), (32, 24), (40, 20), (50, 6)], DLEATHER, 1.8)
    a.part([(32, 22), (44, 36), (32, 58), (20, 36)], (240, 214, 80))
    a.part([(32, 22), (44, 36), (32, 40), (20, 36)], (255, 240, 150))
    a.part([(8, 40), (14, 40), (11, 46)], (255, 240, 150), 0.6); a.part([(50, 30), (56, 30), (53, 36)], (255, 240, 150), 0.6)
    return a

def charm_heart():
    a = ART()
    a.line([(14, 6), (24, 20), (32, 24), (40, 20), (50, 6)], GOLD, 1.8)
    a.part([(32, 54), (14, 34), (14, 26), (20, 22), (28, 22), (32, 28), (36, 22), (44, 22), (50, 26), (50, 34)], RED)
    a.part([(32, 52), (18, 34), (18, 28), (22, 26), (28, 26), (32, 32)], (220, 80, 76))
    a.part([(14, 20), (50, 20), (46, 24), (18, 24)], GOLD, 0.6)
    return a

def glow_mushroom():
    a = ART()
    a.part([(28, 30), (36, 30), (37, 54), (27, 54)], BONE)
    a.part([(10, 32), (14, 18), (24, 10), (32, 8), (40, 10), (50, 18), (54, 32), (42, 36), (22, 36)], GREEN)
    a.ell(22, 22, 3, 2.4, (200, 255, 210)); a.ell(36, 17, 2.4, 2, (200, 255, 210)); a.ell(44, 26, 2.4, 2, (200, 255, 210))
    return a

def mineral():
    a = ART()
    a.part([(32, 6), (42, 20), (38, 56), (26, 56), (22, 20)], BLUE)
    a.part([(14, 30), (22, 24), (26, 56), (10, 56), (8, 42)], shade(BLUE, .85)); a.part([(50, 28), (56, 42), (54, 56), (38, 56), (42, 24)], shade(BLUE, .9))
    a.line([(32, 10), (32, 52)], (200, 230, 255), 0.9)
    return a

def raw_meat():
    a = ART()
    a.part([(8, 30), (14, 18), (28, 12), (44, 16), (54, 28), (52, 42), (38, 52), (20, 52), (10, 44)], (178, 52), (178, 52, 48)) if False else None
    a.part([(8, 30), (14, 18), (28, 12), (44, 16), (54, 28), (52, 42), (38, 52), (20, 52), (10, 44)], (176, 52, 48))
    a.ell(30, 28, 9, 6, (214, 110, 104)); a.part([(46, 36), (60, 34), (60, 40), (46, 42)], BONE); a.ell(61, 34, 2.6, 3, BONE)
    return a

CUSTOM = {"helm_bone": helm_bone, "helm_crest": helm_crest, "helm_night": helm_night, "hide_scrap": hide_scrap, "plate_scale": plate_scale, "cloak_dusk": cloak_dusk,
          "boots_soft": boots_soft, "boots_runner": boots_runner, "charm_tooth": charm_tooth, "charm_spark": charm_spark, "charm_heart": charm_heart,
          "glow_mushroom": glow_mushroom, "mineral": mineral, "raw_meat": raw_meat}
# paketista: (tunnus, sarake) ; rivi tasosta
PACKED = {"club_knob": (1, 2), "claw_wraps": (1, 8), "gauntlet_iron": (3, 8)}
TIERS = {"helm_bone": 1, "helm_crest": 2, "helm_night": 2, "hide_scrap": 1, "plate_scale": 2, "cloak_dusk": 2, "club_knob": 1, "claw_wraps": 1, "gauntlet_iron": 3,
         "boots_soft": 1, "boots_runner": 2, "charm_tooth": 1, "charm_spark": 2, "charm_heart": 3, "glow_mushroom": 1, "mineral": 1, "raw_meat": 1}

def icon(item_id, rich=False):
    t = TIERS[item_id]
    if item_id in PACKED:
        t, col = PACKED[item_id]
        sheet = Image.open(PACK).convert("RGBA")
        row = PACK_ROW[t]
        cell = sheet.crop((col * 32, row * 32, col * 32 + 32, row * 32 + 32))
        if rich:
            big = cell.resize((32 * N, 32 * N), Image.NEAREST)
            # paketin oma ääriviiva pois (vain sisus), jotta tyyli on sama kuin muilla
            a = big.split()[3].filter(ImageFilter.MinFilter(N + 1))
            big.putalpha(a)
            return compose_rich(big, RARITY[t], 0.88)
        return cell
    global ART
    ART = ArtRich if rich else Art
    return CUSTOM[item_id]().finish(RARITY[t])

if __name__ == "__main__":
    ids = list(TIERS)
    S = 3; CELL = 112
    W = 6 * CELL + 40; H = ((len(ids) + 5) // 6) * (CELL + 8) + 40
    cv = Image.new("RGB", (W, H), (12, 9, 7))
    d = ImageDraw.Draw(cv)
    for i, k in enumerate(ids):
        x, y = 20 + (i % 6) * CELL, 20 + (i // 6) * (CELL + 8)
        d.polygon([(x + 8, y), (x + CELL - 8, y), (x + CELL - 8, y + CELL - 16), (x + CELL - 16, y + CELL - 8), (x + 8, y + CELL - 8), (x, y + CELL - 16), (x, y + 8)][:0] or [(x + 8, y), (x + CELL - 8, y), (x + CELL - 8, y + CELL - 16), (x + CELL - 16, y + CELL - 8), (x, y + CELL - 8), (x, y + 8)], fill=(22, 16, 12), outline=RARITY[TIERS[k]])
        im = icon(k).resize((32 * S, 32 * S), Image.NEAREST)
        cv.paste(im, (x + (CELL - 32 * S) // 2 - 2, y + (CELL - 32 * S) // 2 - 4), im)
    cv.save("debug/output/ui_ref/icon_items.png")
    print("ok", len(ids))
