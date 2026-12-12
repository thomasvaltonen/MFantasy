"""Kokoaa uuden (noir) UI:n tekstuurit proseduraalisesti: viistekulmaiset 9-osaiset pohjat, hiillosliukuma, palkit, koriste.
Mittapuu: docs/plans/ui/reference/ui_v3b_tausta.html, variaatio B. Käyttö: python -I tools/ui/compose_noir.py  ->  assets/ui/noir_*.png
Ei kolmannen osapuolen kuvia. Värit samat kuin ui/noir.gd."""
import os, math
from PIL import Image, ImageDraw, ImageChops

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui")
SS = 4  # ylinäytteistys reunojen pehmennykseen

ACCENT = (200, 104, 46)
ACCENT_D = (122, 58, 22)
LINE = (90, 70, 48)
LINE_D = (46, 35, 24)


def poly(w, h, c_tl, c_tr, c_br, c_bl, inset=0.0):
    """Suorakulmio viistetyin kulmin (c_* = viisteen pituus px, 0 = suora), sisennetty `inset` px. Pisteet myötäpäivään."""
    i = inset
    k = math.sqrt(2.0) - 1.0
    def e(c):
        return c + i * k
    pts = []
    pts += [(i, e(c_tl)), (e(c_tl), i)] if c_tl > 0 else [(i, i)]
    pts += [(w - e(c_tr), i), (w - i, e(c_tr))] if c_tr > 0 else [(w - i, i)]
    pts += [(w - i, h - e(c_br)), (w - e(c_br), h - i)] if c_br > 0 else [(w - i, h - i)]
    pts += [(e(c_bl), h - i), (i, h - e(c_bl))] if c_bl > 0 else [(i, h - i)]
    return pts


def mask(w, h, pts):
    m = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(m).polygon([(x * SS, y * SS) for x, y in pts], fill=255)
    return m.resize((w, h), Image.LANCZOS)


def vgrad(w, h, top, bottom, a_top=255, a_bottom=255):
    g = Image.new("RGBA", (w, h))
    px = g.load()
    for y in range(h):
        t = y / max(1, h - 1)
        col = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (int(a_top + (a_bottom - a_top) * t),)
        for x in range(w):
            px[x, y] = col
    return g


def apply_mask(img, m):
    img = img.copy()
    img.putalpha(ImageChops.multiply(img.getchannel("A"), m))
    return img


def framed(w, h, cs, border_img, fill_img):
    """Reunus + täyte viistetyllä muodolla. cs = (tl, tr, br, bl)."""
    outer = mask(w, h, poly(w, h, *cs))
    inner = mask(w, h, poly(w, h, *cs, inset=1.0))
    ring = ImageChops.subtract(outer, inner)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(apply_mask(fill_img, inner))
    out.alpha_composite(apply_mask(border_img, ring))
    return out


def solid(w, h, rgb):
    return Image.new("RGBA", (w, h), rgb + (255,))


def save(img, name):
    img.save(os.path.join(OUT, name))
    print("OK", name, img.size)


def main():
    os.makedirs(OUT, exist_ok=True)
    # Pääpaneeli 96x96 (marginaali 12): 1 px pronssiviiva, tumma liukuma, ylhäällä keskellä ohut hiillosviiva
    w = h = 96
    p = framed(w, h, (12, 12, 12, 12), solid(w, h, LINE), vgrad(w, h, (18, 14, 10), (10, 8, 6)))
    px = p.load()
    for x in range(12, w - 12):                      # keskiosa venyy: profiili 0 (30 %) -> huippu (50 %) -> 0 (70 %)
        t = (x - 12) / (w - 24 - 1)
        a = max(0.0, 1.0 - abs(t - 0.5) / 0.2) * 0.75
        for y in (0, 1):
            r0, g0, b0, a0 = px[x, y]
            px[x, y] = tuple(int(r0 + (ACCENT[i] - r0) * a) for i, r0 in enumerate((r0, g0, b0))) + (255,)
    save(p, "noir_panel.png")

    # Valintakortti: yläkulmat viistetty 10 px, reunus kirkkaasta ylhäällä häipyen alas
    w, h = 64, 96
    fade = vgrad(w, h, LINE_D, LINE_D, 255, 0)
    save(framed(w, h, (10, 10, 0, 0), fade, vgrad(w, h, (17, 13, 9), (10, 8, 6))), "noir_card.png")
    fade_s = vgrad(w, h, ACCENT, ACCENT, 255, 0)
    save(framed(w, h, (10, 10, 0, 0), fade_s, vgrad(w, h, (29, 18, 11), (10, 8, 6))), "noir_card_sel.png")

    # Taitoruutu 48x48 (marginaali 6): viiste vasemmassa ylä- ja oikeassa alakulmassa
    w = h = 48
    save(framed(w, h, (6, 0, 6, 0), solid(w, h, LINE), vgrad(w, h, (14, 11, 8), (8, 6, 4))), "noir_slot.png")

    # Valikkorivi: vaakasuuntainen hiillosliukuma ja ohuet viivat ylä- ja alapuolella (häipyvät reunoille)
    def row(alpha, line_alpha):
        w, h = 128, 34
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = img.load()
        for x in range(w):
            t = x / (w - 1)
            band = max(0.0, 1.0 - abs(t - 0.5) * 2.0)           # 0 reunoilla, 1 keskellä
            la = max(0.0, 1.0 - abs(t - 0.5) / 0.4) * line_alpha  # viiva 10 %..90 %
            for y in range(h):
                a = alpha * band
                col = ACCENT + (int(255 * a),)
                px[x, y] = col
            for y in (0, h - 1):
                px[x, y] = ACCENT_D + (int(255 * la),)
        return img
    save(row(0.16, 1.0), "noir_row.png")
    save(row(0.26, 1.0), "noir_row_press.png")

    # Palkin täyttö: valkoinen -> tummempi (väritetään modulaatiolla), 1x16
    g = vgrad(4, 16, (255, 255, 255), (110, 110, 110))
    save(g, "noir_bar.png")

    # Palkin kehys 24x12: 1 px musta reuna, 2 px vaaleampi pronssi (#7a6040), tumma ura (#050403); päissä pieni viiste (3 px)
    w, h = 24, 12
    bar = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for inset, col in ((0.0, (0, 0, 0)), (1.0, (122, 96, 64)), (3.0, (5, 4, 3))):
        m = mask(w, h, poly(w, h, 3, 3, 3, 3, inset=inset))
        layer = Image.new("RGBA", (w, h), col + (255,))
        layer.putalpha(m)
        bar.alpha_composite(layer)
    save(bar, "noir_bar_frame.png")

    # Ilmoitusnauha (kevyt, puoliläpinäkyvä): viiste vasemmassa ylä- ja oikeassa alakulmassa (6 px), ohut tumma viiva
    w = h = 32
    save(framed(w, h, (6, 0, 6, 0), solid(w, h, LINE_D), vgrad(w, h, (10, 8, 6), (6, 5, 4), 175, 175)), "noir_band.png")

    # Listalaatikko (maailmarivit): suora, ohut viiva; kuuma = kuultava hiillos reunassa
    w = h = 24
    save(framed(w, h, (4, 0, 4, 0), solid(w, h, LINE_D), vgrad(w, h, (14, 11, 8), (9, 7, 5))), "noir_rowbox.png")
    save(framed(w, h, (4, 0, 4, 0), solid(w, h, ACCENT_D), vgrad(w, h, (28, 17, 10), (12, 8, 5))), "noir_rowbox_hot.png")

    # Liukusäätimen kahva (viistetty neliö 45°) ja valintaruudut 20x20
    def diamond(rgb_fill, rgb_line, size=18):
        o = Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
        d = ImageDraw.Draw(o)
        c0 = size * SS / 2
        r = (size / 2 - 1) * SS
        d.polygon([(c0, c0 - r), (c0 + r, c0), (c0, c0 + r), (c0 - r, c0)], fill=rgb_line + (255,))
        r2 = r - 1.6 * SS
        d.polygon([(c0, c0 - r2), (c0 + r2, c0), (c0, c0 + r2), (c0 - r2, c0)], fill=rgb_fill + (255,))
        return o.resize((size, size), Image.LANCZOS)
    save(diamond((207, 194, 166), LINE), "noir_knob.png")
    def box(checked):
        w = h = 20
        im = framed(w, h, (4, 0, 4, 0), solid(w, h, ACCENT if checked else LINE), vgrad(w, h, (10, 8, 6), (6, 5, 4)))
        if checked:
            m = mask(w, h, poly(w, h, 2, 0, 2, 0, inset=5.0))
            lay = Image.new("RGBA", (w, h), ACCENT + (255,)); lay.putalpha(m); im.alpha_composite(lay)
        return im
    save(box(False), "noir_check_off.png")
    save(box(True), "noir_check_on.png")

    # Jakaja: ohut viiva, häipyy reunoille
    w, h = 128, 13   # viiva keskirivillä; ylä- ja alareunat (6 px) eivät veny
    dv = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = dv.load()
    for x in range(w):
        t = 1.0 - abs(x - (w - 1) / 2) / ((w - 1) / 2)
        px[x, 6] = LINE + (int(255 * min(1.0, t * 1.6)),)
    save(dv, "noir_divider.png")

    # Koriste: viiva - salmiakki - viiva (keskitetty), 200x11
    w, h = 200, 11
    o = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(o)
    cx, cy = w * SS // 2, h * SS // 2
    r = 2.6 * SS
    d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=LINE + (255,))
    o = o.resize((w, h), Image.LANCZOS)
    px = o.load()
    for x in range(w):
        dist = abs(x - w / 2) - 6
        if dist > 0 and dist < 72:
            a = 1.0 - dist / 72.0
            px[x, h // 2] = LINE + (int(255 * a),)
    save(o, "noir_ornament.png")


if __name__ == "__main__":
    main()
