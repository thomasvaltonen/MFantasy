"""Taitokuvien pikselöinti: maalattu 512 px -kuva -> 32 px, rajattu paletti, tumma sisäreuna; sopii esineikuvien viereen (kehitys)."""
import sys
sys.path.insert(0, "tools/dev")
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageChops, ImageFont
import icon_items as II
B = "C:/Users/thoma/Projects/mfantasy-b/debug/output/ui_ref/skill_ref/"

def pixelize(path, px=32, colors=14, sat=0.8, contrast=1.25):
    im = Image.open(path).convert("RGB")
    m = int(im.width * .07)
    im = im.crop((m, m, im.width - m, im.height - m))
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(sat)).enhance(contrast)
    small = im.resize((px, px), Image.BOX)
    q = small.quantize(colors=colors, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    # tumma ääriviiva kuvan reunaan (1 px) ja hieman tummennettu nurkat -> tulee "ikoni-ruutu"
    d = ImageDraw.Draw(q)
    d.rectangle([0, 0, px - 1, px - 1], outline=(18, 14, 12))
    return q.convert("RGBA")

if __name__ == "__main__":
    S = 4; T = 112
    ids = [83, 25, 15, 32, 96, 54]
    cv = Image.new("RGBA", (6 * 124 + 40, 3 * 124 + 60), (12, 9, 7, 255))
    cv = cv.resize((cv.width * S, cv.height * S))
    d = ImageDraw.Draw(cv); f = ImageFont.truetype("assets/fonts/Cinzel.ttf", 20 * S)
    def tile(x, y, im, col, octa=True, nearest=True, pad=12):
        c = 10 * S; b = [x * S, y * S, (x + T) * S, (y + T) * S]
        pts = [(b[0]+c,b[1]),(b[2]-c,b[1]),(b[2],b[1]+c),(b[2],b[3]-c),(b[2]-c,b[3]),(b[0]+c,b[3]),(b[0],b[3]-c),(b[0],b[1]+c)]
        d.polygon(pts, fill=(22, 16, 12))
        size = (T - 2 * pad) * S
        cv.alpha_composite(im.resize((size, size), Image.NEAREST if nearest else Image.LANCZOS), (x * S + pad * S, y * S + pad * S))
        d.line(pts + [pts[0]], fill=col, width=2 * S, joint="curve")
    rows = [("A: pikselöity 32 px, 16 väriä", 32, 16, 0.85), ("B: pikselöity 32 px, 10 väriä, kirkkaampi", 32, 10, 1.0), ("C: pikselöity 48 px, 20 väriä", 48, 20, 0.85)]
    for r, (lab, px, cols, sat) in enumerate(rows):
        d.text((20 * S, (6 + r * 124) * S), lab, font=f, fill=(214, 198, 166))
        for i, n in enumerate(ids):
            tile(20 + i * 124, 34 + r * 124, pixelize(B + f"{n}.png", px, cols, sat), II.RARITY[1 + (i % 3)])
    cv.convert("RGB").resize((cv.width // S, cv.height // S), Image.LANCZOS).save("debug/output/ui_ref/icon_pixelize.png")
    print("ok")
