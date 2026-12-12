"""Leikkaa Meshy-arkit (assets/Icons/Generated_Owner, 1024x1024) yksittäisiksi 256x256-ikoneiksi: assets/ui/skill_icons/<arkki>_<nn>.png.
Kehykset leikataan pois (peli piirtää oman kehyksen). Käyttö: python tools/assets/slice_skill_icons.py <arkkikansio>"""
import sys, os
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else "C:/Users/thoma/Projects/mfantasy-b/assets/Icons/Generated_Owner"
OUT = "assets/ui/skill_icons"
os.makedirs(OUT, exist_ok=True)

def grid(xs, ys, w, h):
    return [(x, y, x + w, y + h) for y in ys for x in xs]

SHEETS = {
 "senses": ("Meshy_AI_Senses and Stealth Skill Icons.png",
            [b for b in grid([40, 283, 527, 770], [38, 282, 527, 770], 213, 213)][:15], 9),
 "strikes": ("Meshy_AI_Strikes and Strength Skill Icons.png",
             [(cx - 105, cy - 105, cx + 105, cy + 105) for cy in (175, 420, 650, 875) for cx in (180, 515, 850)], 0),
 "spores": ("Meshy_AI_Spores Magic and Movement Icons.png",
            [b for b in grid([43, 286, 528, 770], [43, 287, 529, 771], 211, 211)][:12] + [(404, 770, 615, 981), (770, 770, 981, 981)], 0),
 "endurance": ("Meshy_AI_Endurance and Defense Skill Icons.png",
               [(x, y, x + 223, y + 223) for y in (150, 580) for x in (35, 279, 523, 767)], 0),
}

for key, (fn, boxes, inset) in SHEETS.items():
    im = Image.open(os.path.join(SRC, fn)).convert("RGB")
    for i, (x0, y0, x1, y1) in enumerate(boxes):
        c = im.crop((x0 + inset, y0 + inset, x1 - inset, y1 - inset)).resize((256, 256), Image.LANCZOS)
        c.save(f"{OUT}/{key}_{i:02d}.png")
print("ok")
