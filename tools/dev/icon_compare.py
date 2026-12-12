"""Vertailukuva: uudet esineikonit samoissa kehyksissä kuin taitoikonit (kehitys)."""
import sys, os
sys.path.insert(0, "tools/dev")
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
import icon_items as II
B = "C:/Users/thoma/Projects/mfantasy-b/debug/output/ui_ref/skill_ref/"
T = 112; S = 4
TIERC = {1: (150, 140, 120), 2: (92, 168, 230), 3: (232, 176, 72)}
TIERC = {1: II.RARITY[1], 2: II.RARITY[2], 3: II.RARITY[3]}

def frame(cv, x, y, col, octa):
    d = ImageDraw.Draw(cv); c = 10 * S; b = [x * S, y * S, (x + T) * S, (y + T) * S]
    pts = [(b[0]+c,b[1]),(b[2]-c,b[1]),(b[2],b[1]+c),(b[2],b[3]-c),(b[2]-c,b[3]),(b[0]+c,b[3]),(b[0],b[3]-c),(b[0],b[1]+c)] if octa else [(b[0]+c,b[1]),(b[2],b[1]),(b[2],b[3]-c),(b[2]-c,b[3]),(b[0],b[3]),(b[0],b[1]+c)]
    d.polygon(pts, fill=(22, 16, 12))
    return pts

def put(cv, im, x, y, col, octa, pad, nearest):
    pts = frame(cv, x, y, col, octa)
    size = (T - 2 * pad) * S
    im = im.resize((size, size), Image.NEAREST if nearest else Image.LANCZOS)
    cv.alpha_composite(im, (x * S + pad * S, y * S + pad * S))
    ImageDraw.Draw(cv).line(pts + [pts[0]], fill=col, width=2 * S, joint="curve")

def grade(im):
    rgb = ImageEnhance.Brightness(ImageEnhance.Color(im.convert("RGB")).enhance(.62)).enhance(.8).convert("RGBA")
    return rgb

ids = list(II.TIERS)
cv = Image.new("RGBA", (6 * 124 + 40, 4 * 124 + 80), (12, 9, 7, 255))
# kuvaa isompana: piirrä 4x-kankaalle
cv = Image.new("RGBA", (cv.width * S, cv.height * S), (12, 9, 7, 255))
d = ImageDraw.Draw(cv)
f = ImageFont.truetype("assets/fonts/Cinzel.ttf", 22 * S)
d.text((20 * S, 8 * S), "ESINEET", font=f, fill=(214, 198, 166))
for i, k in enumerate(ids):
    x, y = 20 + (i % 6) * 124, 44 + (i // 6) * 124
    put(cv, II.icon(k, rich=True), x, y, TIERC[II.TIERS[k] if k not in II.PACKED else 1], False, 12, True)
base_y = 44 + 3 * 124 + 14
d.text((20 * S, base_y * S), "TAIDOT (vertailuksi)", font=f, fill=(214, 198, 166))
for i, n in enumerate([83, 25, 15, 32, 96, 54]):
    im = Image.open(B + f"{n}.png").convert("RGBA"); m = int(im.width * .07)
    put(cv, grade(im.crop((m, m, im.width - m, im.height - m))), 20 + i * 124, base_y + 34, (92, 168, 230), True, 12, False)
cv.convert("RGB").resize((cv.width // S, cv.height // S), Image.LANCZOS).save("debug/output/ui_ref/icon_compare.png")
print("ok")
