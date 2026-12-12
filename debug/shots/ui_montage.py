"""Koostekuva: kaikki UI-ruudut rinnakkain. Käyttö: python -I debug/shots/ui_montage.py <kuvakansio> <ulostulo.png>"""
import sys, os
from PIL import Image, ImageDraw
src, out = sys.argv[1], sys.argv[2]
files = sorted(f for f in os.listdir(src) if f.endswith(".png"))
cols, tw = 4, 640
th = tw * 9 // 16
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols * (tw + 8) + 8, rows * (th + 28) + 8), (20, 18, 16))
d = ImageDraw.Draw(sheet)
for n, f in enumerate(files):
    im = Image.open(os.path.join(src, f)).convert("RGB").resize((tw, th), Image.LANCZOS)
    x, y = 8 + (n % cols) * (tw + 8), 8 + (n // cols) * (th + 28)
    sheet.paste(im, (x, y + 18))
    d.text((x, y + 2), f[:-4], fill=(230, 200, 130))
sheet.save(out)
print(out, sheet.size)
