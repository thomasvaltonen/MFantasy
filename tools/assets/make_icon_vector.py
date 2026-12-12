"""Vektoripiirretyt ikonit (varalle, kun kuvaa ei ole): python tools/assets/make_icon_vector.py [skill|item]
Tyyli: docs/plans/ui/icon_style.md. Piirto 4x tarkkuudella ja pienennys. Tulos: assets/ui/skill_icons/<id>.png, assets/ui/item_icons/<id>.png."""
import math
import sys
from PIL import Image, ImageDraw, ImageFilter

SS = 4


def radial(size, color, radius, cy=0.5, alpha=150):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    cx = size / 2
    cyp = size * cy
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - cx, y - cyp) / (size * radius)
            a = max(0.0, 1.0 - d) ** 2
            px[x, y] = (color[0], color[1], color[2], int(alpha * a))
    return im


def shade(poly_mask, base, light=(255, 255, 255), dark=(20, 18, 16), size=0):
    """Täyttää maskin pystysuuntaisella valolla ylävasemmalta (kylmä) ja varjolla alaoikealta."""
    w, h = poly_mask.size
    g = Image.new("RGBA", (w, h), base + (255,))
    px = g.load()
    for y in range(h):
        for x in range(w):
            t = (x / w * 0.45 + y / h * 0.55)
            if t < 0.5:
                k = (0.5 - t) * 1.1
                c = tuple(int(base[i] + (light[i] - base[i]) * k) for i in range(3))
            else:
                k = (t - 0.5) * 1.3
                c = tuple(int(base[i] + (dark[i] - base[i]) * k) for i in range(3))
            px[x, y] = c + (255,)
    g.putalpha(poly_mask)
    return g


def outline(mask, width):
    edge = mask.filter(ImageFilter.MaxFilter(width * 2 + 1))
    return Image.composite(Image.new("L", mask.size, 255), Image.new("L", mask.size, 0), edge).point(lambda v: v)


def finish(canvas, size, out):
    canvas.resize((size, size), Image.LANCZOS).save(out)
    print("kirjoitettu", out)


def draw_skill(out, size=256):
    S = size * SS
    bg = Image.new("RGBA", (S, S), (14, 12, 11, 255))
    bg.alpha_composite(radial(S, (40, 190, 140), 0.62, 0.48, 190))
    # vinjetti
    vig = radial(S, (0, 0, 0), 0.9, 0.5, 0)
    vp = vig.load()
    for y in range(0, S, 1):
        for x in range(0, S, 1):
            d = math.hypot(x - S / 2, y - S / 2) / (S * 0.72)
            vp[x, y] = (0, 0, 0, int(min(1.0, max(0.0, d - 0.55)) * 200))
    # torahammas: kaareva keskiviiva, leveys kapenee kärkeen
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    N = 60
    cl = []
    for i in range(N + 1):
        t = i / N
        cl.append((S * (0.30 + 0.34 * t ** 1.6), S * (0.14 + 0.66 * t)))
    left, right = [], []
    for i, (x, y) in enumerate(cl):
        t = i / N
        j0, j1 = max(0, i - 1), min(N, i + 1)
        dx, dy = cl[j1][0] - cl[j0][0], cl[j1][1] - cl[j0][1]
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n, dx / n
        w = S * 0.115 * (1 - t) ** 0.85 + S * 0.004
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    fang = left + right[::-1]
    d.polygon(fang, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(SS * 3)).point(lambda v: 255 if v > 128 else 0)
    # varjo
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sm = m.filter(ImageFilter.GaussianBlur(SS * 6))
    sh.paste((0, 0, 0, 150), (SS * 6, SS * 8), sm)
    bg.alpha_composite(sh)
    # reuna
    ol = outline(m, SS * 2)
    edge = Image.new("RGBA", (S, S), (8, 7, 6, 255))
    edge.putalpha(ol)
    bg.alpha_composite(edge)
    fill = shade(m, (205, 200, 180), light=(250, 252, 245), dark=(60, 56, 48))
    bg.alpha_composite(fill)
    # vihreä myrkky hampaan kärjessä ja tippa
    dr = ImageDraw.Draw(bg)
    gland = Image.new("L", (S, S), 0)
    gd = ImageDraw.Draw(gland)
    ch = [(x, y) for (x, y), i in zip(cl, range(N + 1)) if 0.12 < i / N < 0.92]
    gd.line(ch, fill=255, width=int(S * 0.034))
    gland = gland.filter(ImageFilter.GaussianBlur(SS * 2))
    venom = shade(gland, (70, 200, 120), light=(170, 255, 190), dark=(10, 70, 50))
    glow = radial(S, (90, 255, 150), 0.26, 0.55, 150)
    bg.alpha_composite(glow)
    bg.alpha_composite(venom)
    # tippa
    drop = Image.new("L", (S, S), 0)
    dd = ImageDraw.Draw(drop)
    cx, cy, r = cl[-1][0] + S * 0.01, S * 0.90, S * 0.05
    dd.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    dd.polygon([(cx, cy - r * 2.3), (cx - r * 0.9, cy - r * 0.5), (cx + r * 0.9, cy - r * 0.5)], fill=255)
    dro = shade(drop, (80, 210, 130), light=(190, 255, 200), dark=(10, 80, 55))
    dol = Image.new("RGBA", (S, S), (8, 7, 6, 255))
    dol.putalpha(outline(drop, SS))
    bg.alpha_composite(dol)
    bg.alpha_composite(dro)
    # kiilto
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.line([(S * 0.35, S * 0.22), (S * 0.40, S * 0.44)], fill=(255, 255, 255, 170), width=int(S * 0.012))
    bg.alpha_composite(hl.filter(ImageFilter.GaussianBlur(SS)))
    bg.alpha_composite(vig)
    finish(bg.convert("RGB"), size, out)


def draw_item(out, size=512):
    S = size * SS
    cv = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # tavallisen tason harmaa hehku alaosassa
    cv.alpha_composite(radial(S, (150, 150, 150), 0.45, 0.82, 120))
    # kypärä: kupu, poskisuojat, nenäsuoja
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    d.pieslice((S * 0.22, S * 0.14, S * 0.78, S * 0.78), 180, 360, fill=255)
    d.rectangle((S * 0.22, S * 0.46, S * 0.78, S * 0.70), fill=255)
    d.polygon([(S * 0.22, S * 0.66), (S * 0.30, S * 0.84), (S * 0.40, S * 0.84), (S * 0.40, S * 0.66)], fill=255)
    d.polygon([(S * 0.78, S * 0.66), (S * 0.70, S * 0.84), (S * 0.60, S * 0.84), (S * 0.60, S * 0.66)], fill=255)
    # kasvoaukko (leikataan pois)
    face = Image.new("L", (S, S), 0)
    fd = ImageDraw.Draw(face)
    fd.rounded_rectangle((S * 0.38, S * 0.50, S * 0.62, S * 0.82), radius=int(S * 0.05), fill=255)
    m = Image.composite(Image.new("L", (S, S), 0), m, face)
    # nenäsuoja takaisin
    nd = ImageDraw.Draw(m)
    nd.rectangle((S * 0.485, S * 0.50, S * 0.515, S * 0.74), fill=255)
    m = m.filter(ImageFilter.GaussianBlur(SS * 2)).point(lambda v: 255 if v > 128 else 0)
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh.paste((0, 0, 0, 160), (SS * 8, SS * 12), m.filter(ImageFilter.GaussianBlur(SS * 8)))
    cv.alpha_composite(sh)
    ol = Image.new("RGBA", (S, S), (10, 9, 8, 255))
    ol.putalpha(outline(m, SS * 3))
    cv.alpha_composite(ol)
    steel = shade(m, (118, 120, 122), light=(225, 232, 238), dark=(26, 26, 28))
    cv.alpha_composite(steel)
    dr = ImageDraw.Draw(cv)
    # kupukaari ja keskiharja
    dr.arc((S * 0.22, S * 0.14, S * 0.78, S * 0.78), 180, 360, fill=(30, 28, 26, 255), width=int(S * 0.012))
    dr.line([(S * 0.5, S * 0.15), (S * 0.5, S * 0.50)], fill=(40, 38, 36, 255), width=int(S * 0.016))
    dr.line([(S * 0.49, S * 0.16), (S * 0.49, S * 0.49)], fill=(210, 216, 220, 140), width=int(S * 0.006))
    # reunanauha ja niitit
    dr.line([(S * 0.23, S * 0.47), (S * 0.77, S * 0.47)], fill=(30, 28, 26, 255), width=int(S * 0.018))
    for i in range(7):
        x = S * (0.27 + i * 0.077)
        r = S * 0.011
        dr.ellipse((x - r, S * 0.47 - r, x + r, S * 0.47 + r), fill=(190, 150, 80, 255), outline=(30, 24, 18, 255))
    # kulumaa: naarmuja ja ruostetta
    sc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sc)
    for a, b, c, e in [(0.30, 0.30, 0.36, 0.38), (0.62, 0.28, 0.66, 0.35), (0.34, 0.60, 0.37, 0.66), (0.66, 0.58, 0.69, 0.64)]:
        sd.line([(S * a, S * b), (S * c, S * e)], fill=(20, 18, 16, 180), width=int(S * 0.006))
    rust = radial(S, (120, 60, 30), 0.14, 0.62, 90)
    sc.alpha_composite(rust)
    clip = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    clip.paste(sc, (0, 0), m)
    cv.alpha_composite(clip)
    # kiilto
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(hl).arc((S * 0.27, S * 0.19, S * 0.73, S * 0.73), 200, 255, fill=(255, 255, 255, 200), width=int(S * 0.014))
    cv.alpha_composite(hl.filter(ImageFilter.GaussianBlur(SS)))
    finish(cv, size, out)


if __name__ == "__main__":
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    if which in ("skill", "all"):
        draw_skill("assets/ui/skill_icons/venom_glands.png")
    if which in ("item", "all"):
        draw_item("assets/ui/item_icons/hood_iron.png")
