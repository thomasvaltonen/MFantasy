"""Ikonityylien esimerkkikuva (docs: ikonisetin suunta): sama sisältö kolmella tyylillä. Ei peli-assetti."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math

S = 4          # ylinäytteistys
T = 96         # ruudun koko
BG = (12, 9, 7)
TIER = [(150, 140, 120), (92, 168, 230), (232, 176, 72)]
INK = (214, 198, 166)
EMBER = (200, 104, 46)

def mirror(pts):
    return [(64 - x, y) for x, y in pts]

# prim: (kind, data, role)  kind: poly, ell(cx,cy,rx,ry), line(pts,w)
ICONS = {
 "kypärä": [("poly", [(14,42),(14,30),(20,20),(32,15),(44,20),(50,30),(50,42)], "main"),
            ("poly", [(11,41),(53,41),(53,47),(11,47)], "main"),
            ("poly", [(15,32),(5,22),(7,12),(17,26)], "detail"), ("poly", mirror([(15,32),(5,22),(7,12),(17,26)]), "detail"),
            ("line", [(32,22),(32,41)], 2.5)],
 "viitta": [("poly", [(22,10),(42,10),(55,53),(41,47),(32,55),(23,47),(9,53)], "main"),
            ("ell", (32,13,6,4), "detail"), ("line", [(32,20),(32,46)], 2.0), ("line", [(24,22),(18,46)], 2.0), ("line", [(40,22),(46,46)], 2.0)],
 "käsine": [("poly", [(20,28),(44,28),(46,50),(18,50)], "main"),
            ("poly", [(20,14),(25,14),(25,28),(20,28)], "main"), ("poly", [(27,10),(32,10),(32,28),(27,28)], "main"),
            ("poly", [(34,10),(39,10),(39,28),(34,28)], "main"), ("poly", [(41,14),(46,14),(46,28),(41,28)], "main"),
            ("poly", [(18,34),(10,30),(8,38),(18,44)], "main"), ("poly", [(17,50),(47,50),(48,58),(16,58)], "detail")],
 "riipus": [("line", [(14,8),(22,30),(32,36),(42,30),(50,8)], 2.5),
            ("poly", [(32,26),(43,38),(32,57),(21,38)], "main"), ("line", [(32,26),(32,57)], 2.0), ("line", [(21,38),(43,38)], 2.0)],
 "nuija": [("poly", [(29,58),(35,58),(37,32),(27,32)], "detail"), ("ell", (32,22,13,15), "main"),
           ("ell", (26,18,2.6,2.6), "detail"), ("ell", (38,17,2.6,2.6), "detail"), ("ell", (32,28,2.6,2.6), "detail")],
 "saappaat": [("poly", [(22,8),(38,8),(38,34),(54,42),(54,55),(18,55),(18,34)], "main"), ("poly", [(16,52),(56,52),(56,58),(16,58)], "detail"), ("line", [(22,22),(38,22)], 2.0)],
 "pullo": [("poly", [(27,8),(37,8),(37,24),(48,50),(16,50),(27,24)], "main"), ("poly", [(22,40),(42,40),(48,50),(16,50)], "detail"), ("poly", [(26,5),(38,5),(38,10),(26,10)], "detail")],
}
SKILLS = {
 "isku": [("poly", [(12,50),(20,50),(52,14),(44,14)], "main"), ("poly", [(22,54),(30,54),(58,22),(50,22)], "main"), ("poly", [(4,44),(12,44),(40,8),(32,8)], "main")],
 "kilpi": [("poly", [(32,8),(52,16),(50,38),(32,56),(14,38),(12,16)], "main"), ("line", [(32,14),(32,50)], 2.5), ("line", [(18,26),(46,26)], 2.5)],
 "räjähdys": [("poly", [(32+ (26 if i%2==0 else 11)*math.sin(i*math.pi/8), 32- (26 if i%2==0 else 11)*math.cos(i*math.pi/8)) for i in range(16)], "main"), ("ell", (32,32,6,6), "detail")],
 "ryntäys": [("poly", [(8,16),(26,32),(8,48),(16,48),(34,32),(16,16)], "main"), ("poly", [(30,16),(48,32),(30,48),(38,48),(56,32),(38,16)], "main")],
}

def font(sz, caps=False):
    return ImageFont.truetype("assets/fonts/Cinzel.ttf" if caps else "assets/fonts/EBGaramond.ttf", sz)

def draw_icon(img, prims, ox, oy, size, style, col, accent):
    sc = size * S / 64.0
    d = ImageDraw.Draw(img)
    def P(p): return (ox * S + p[0] * sc, oy * S + p[1] * sc)
    for kind, data, role in prims:
        if style == "A":      # vaalea silhuetti
            fill = col if role == "main" else tuple(int(c * 0.62) for c in col); line = tuple(int(c * 0.35) for c in col)
            lw = 2.0
        elif style == "B":    # viivapiirros
            fill = None; line = col if role == "main" else tuple(int(c * 0.7) for c in col); lw = 2.2
        else:                 # täyttö + yksi korostusväri
            fill = tuple(int(c * 0.55) for c in col) if role == "main" else accent; line = col; lw = 1.6
        if kind == "poly":
            pts = [P(p) for p in data]
            if fill: d.polygon(pts, fill=fill)
            d.line(pts + [pts[0]], fill=line, width=int(lw * S), joint="curve")
        elif kind == "ell":
            cx, cy, rx, ry = data
            box = [P((cx - rx, cy - ry)), P((cx + rx, cy + ry))]
            if fill: d.ellipse(box, fill=fill)
            d.ellipse(box, outline=line, width=int(lw * S))
        elif kind == "line":
            d.line([P(p) for p in data], fill=(col if style != "C" else accent), width=int(float(role) * S * (0.9 if style != "A" else 1.0)), joint="curve")

def tile(img, x, y, tier_col, shape="sq"):
    d = ImageDraw.Draw(img)
    box = [x * S, y * S, (x + T) * S, (y + T) * S]
    if shape == "sq":
        c = 8 * S
        d.polygon([(box[0]+c,box[1]),(box[2],box[1]),(box[2],box[3]-c),(box[2]-c,box[3]),(box[0],box[3]),(box[0],box[1]+c)], fill=(24,18,13), outline=tier_col, width=2 * S)
        d.polygon([(box[0]+c+3*S,box[1]+3*S),(box[2]-3*S,box[1]+3*S),(box[2]-3*S,box[3]-c-3*S),(box[2]-c-3*S,box[3]-3*S),(box[0]+3*S,box[3]-3*S),(box[0]+3*S,box[1]+c+3*S)], outline=tuple(int(v * 0.35) for v in tier_col), width=S)
    else:   # taitoruutu: viistetty rombi
        cx, cy, r = (x + T / 2) * S, (y + T / 2) * S, T / 2 * S
        d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=(24,18,13), outline=tier_col, width=2 * S)
        r2 = r - 5 * S
        d.polygon([(cx, cy - r2), (cx + r2, cy), (cx, cy + r2), (cx - r2, cy)], outline=tuple(int(v * 0.35) for v in tier_col), width=S)

W, H = 1500, 1180
img = Image.new("RGB", (W * S, H * S), BG)
rows = [("A", "Vaalea silhuetti"), ("B", "Viivapiirros"), ("C", "Täyttö ja yksi korostusväri")]
names = list(ICONS)
tiers = [0, 1, 2, 1, 0, 2, 1]
y = 70
for style, label in rows:
    dd = ImageDraw.Draw(img)
    dd.text((30 * S, (y - 46) * S), style, font=font(26 * S, True), fill=EMBER)
    dd.text((70 * S, (y - 42) * S), label, font=font(22 * S), fill=INK)
    for i, n in enumerate(names):
        x = 40 + i * 120
        tile(img, x, y, TIER[tiers[i]])
        draw_icon(img, ICONS[n], x + 16, y + 16, 64, style, INK if style != "C" else TIER[tiers[i]], EMBER if style == "C" else TIER[tiers[i]])
    for i, n in enumerate(SKILLS):
        x = 40 + 7 * 120 + 40 + i * 120
        tile(img, x, y, TIER[2 if i == 1 else 1], "dia")
        draw_icon(img, SKILLS[n], x + 20, y + 20, 56, style, INK if style != "C" else TIER[1], EMBER)
    y += 130 + 20
# ison koon vertailu (1. kypärä ja räjähdys) + pieni koko
dd = ImageDraw.Draw(img)
dd.text((30 * S, (y + 6) * S), "Pienenä (40 px, kuten repussa)", font=font(22 * S), fill=INK)
x = 40
for style, _ in rows:
    for n in names[:4]:
        tile_small = Image.new("RGB", (T * S, T * S), BG)
        sub = Image.new("RGB", (T * S, T * S), BG)
        tile(sub, 0, 0, TIER[1])
        draw_icon(sub, ICONS[n], 16, 16, 64, style, INK if style != "C" else TIER[1], EMBER if style == "C" else TIER[1])
        sm = sub.resize((40 * S, 40 * S), Image.LANCZOS)
        img.paste(sm, (x * S, (y + 50) * S))
        x += 56
    x += 24
out = img.resize((W, H), Image.LANCZOS)
out.save("debug/output/ui_ref/icon_styles.png")
print("ok")
