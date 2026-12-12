"""Pelaajan turkoosi iho (intron ensimmäisten kuvien vauva): python tools/assets/make_player_skin.py
Vain vihreät ja oliivit pikselit (iho) sävytetään; kangas, silmät ja suu säilyvät. Muut goblinit käyttävät alkuperäistä tekstuuria."""
import colorsys
from PIL import Image

HUE = 174.0 / 360.0     # turkoosi
SKINS = {
    # tulos: (lähde, kylläisyys, kirkkauden kerroin)
    "assets/player/skin_goblin_baby.png": ("assets/generated/meshy/goblin_baby_a.jpg", 0.34, 1.35),
    "assets/player/skin_goblin_weak.png": ("assets/goblin/goblin_Image_0.webp", 0.40, 1.55),
}

for out, (src, sat, gain) in SKINS.items():
    im = Image.open(src).convert("RGBA")
    cache = {}
    px = list(im.getdata())
    res = []
    for p in px:
        if p not in cache:
            r, g, b, a = p
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            q = p
            if 62 <= h * 360 <= 172 and s > 0.12:
                nr, ng, nb = colorsys.hsv_to_rgb(HUE, sat, min(1.0, v * gain))
                q = (round(nr * 255), round(ng * 255), round(nb * 255), a)
            cache[p] = q
        res.append(cache[p])
    im.putdata(res)
    im.save(out)
    print("kirjoitettu", out, im.size)
