"""Kontaktiarkki otoskuvista: python debug/shots/prologue_montage.py <etuliite> -> debug/output/prologue/<etuliite>_sheet_N.png (3 saraketta, aikaleima kuvaan)."""
import glob, sys
from PIL import Image, ImageDraw
pre = sys.argv[1]
fs = sorted(glob.glob(f"debug/output/prologue/{pre}_*.png"), key=lambda f: float(f.rsplit("_", 1)[1][:-4]) if f.rsplit("_", 1)[1][:-4].replace(".", "").isdigit() else 0)
fs = [f for f in fs if "sheet" not in f]
per = 9
for n in range(0, len(fs), per):
    chunk = fs[n:n + per]
    w, h = 640, 360
    rows = (len(chunk) + 2) // 3
    m = Image.new("RGB", (w * 3, h * rows))
    for i, f in enumerate(chunk):
        im = Image.open(f).resize((w, h))
        ImageDraw.Draw(im).text((8, 6), f.rsplit("_", 1)[1][:-4] + " s", fill=(255, 255, 0))
        m.paste(im, ((i % 3) * w, (i // 3) * h))
    m.save(f"debug/output/prologue/{pre}_sheet_{n // per + 1}.png")
print(len(fs), "kuvaa")
