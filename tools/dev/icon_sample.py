"""Ikonien koekuva: Kyrisen esineikonit ja valitut taitoikonit noir-sävytyksellä ja -kehyksillä (kehitys, ei peli-assetti)."""
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
import os
B = "C:/Users/thoma/Projects/mfantasy-b/debug/output/ui_ref/"
K = B + "items_ref/Kyrise's 16x16 RPG Icon Pack - V1.3/icons/32x32/"
SK = B + "skill_ref/"
BG = (12, 9, 7)
TIER = [(150, 140, 120), (92, 168, 230), (232, 176, 72)]
T = 112
S = 4

def grade(im, sat=0.55, bright=0.92, warm=(1.04, 1.0, 0.9)):
    a = im.split()[3] if im.mode == "RGBA" else None
    rgb = im.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    rgb = ImageEnhance.Brightness(rgb).enhance(bright)
    r, g, b = rgb.split()
    r = r.point(lambda v: min(255, int(v * warm[0]))); g = g.point(lambda v: int(v * warm[1])); b = b.point(lambda v: int(v * warm[2]))
    out = Image.merge("RGB", (r, g, b)).convert("RGBA")
    if a: out.putalpha(a)
    return out

def frame(canvas, x, y, col, octa=False):
    d = ImageDraw.Draw(canvas)
    c = 10 * S
    b = [x * S, y * S, (x + T) * S, (y + T) * S]
    pts = [(b[0] + c, b[1]), (b[2] - c, b[1]), (b[2], b[1] + c), (b[2], b[3] - c), (b[2] - c, b[3]), (b[0] + c, b[3]), (b[0], b[3] - c), (b[0], b[1] + c)] if octa else \
          [(b[0] + c, b[1]), (b[2], b[1]), (b[2], b[3] - c), (b[2] - c, b[3]), (b[0], b[3]), (b[0], b[1] + c)]
    d.polygon(pts, fill=(22, 16, 12))
    inner = [(px + (3 * S if px < (b[0] + b[2]) / 2 else -3 * S), py + (3 * S if py < (b[1] + b[3]) / 2 else -3 * S)) for px, py in pts]
    d.polygon(inner, outline=tuple(int(v * .35) for v in col), width=S)
    return pts

def place(canvas, im, x, y, col, octa=False, pad=14):
    pts = frame(canvas, x, y, col, octa)
    size = (T - 2 * pad) * S
    im = im.resize((size, size), Image.NEAREST if im.width <= 64 else Image.LANCZOS)
    canvas.alpha_composite(im, (x * S + pad * S, y * S + pad * S))
    d = ImageDraw.Draw(canvas)
    d.line(pts + [pts[0]], fill=col, width=2 * S, joint="curve")

def font(sz, caps=False):
    return ImageFont.truetype("assets/fonts/Cinzel.ttf" if caps else "assets/fonts/EBGaramond.ttf", sz)

items = [("helmet_03a", 0), ("gloves_02b", 1), ("boots_01c", 2), ("necklace_04a", 1), ("staff_05a", 0), ("potion_06a", 1)]
skills = [83, 25, 15, 32, 96, 54]
W, H = 840, 520
cv = Image.new("RGBA", (W * S, H * S), BG + (255,))
d = ImageDraw.Draw(cv)
def label(x, y, s, big=False): d.text((x * S, y * S), s, font=font((22 if big else 17) * S, big), fill=(214, 198, 166) if big else (122, 109, 89))
label(24, 12, "ESINEET", True); label(24, 40, "Kyrisen pikselikuvat: alkuperäinen (ylhäällä) ja noir-sävytetty kehyksessä (alhaalla)")
for i, (n, t) in enumerate(items):
    x = 24 + i * 132
    p = K + n + ".png"
    if not os.path.exists(p):
        p = [K + f for f in sorted(os.listdir(K)) if f.startswith(n.split("_")[0])][0]
    im = Image.open(p).convert("RGBA")
    big = im.resize((64 * S, 64 * S), Image.NEAREST)
    cv.alpha_composite(big, ((x + 24) * S, 68 * S))
    place(cv, grade(im), x, 150, TIER[t])
label(24, 285, "TAIDOT", True); label(24, 313, "Valitut kuvat: kehys leikattu pois, sävytetty noir-paletille, kahdeksankulmaisessa kehyksessä; alkuperäinen yläpuolella")
for i, n in enumerate(skills):
    x = 24 + i * 132
    im = Image.open(SK + f"{n}.png").convert("RGBA")
    m = int(im.width * 0.07)
    core = im.crop((m, m, im.width - m, im.height - m))
    small = core.resize((64 * S, 64 * S), Image.LANCZOS)
    cv.alpha_composite(small, ((x + 24) * S, 342 * S))
    place(cv, grade(core, 0.62, 0.8), x, 410, TIER[1 if i % 2 == 0 else 2], True)
cv.convert("RGB").resize((W, H), Image.LANCZOS).save("debug/output/ui_ref/icon_sample.png")
print("ok")
