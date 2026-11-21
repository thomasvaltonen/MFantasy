"""Kokoaa pelin UI-pohjat Kenneyn paketeista (CC0): assets/_source/kenney_UI_kit2_owner (UI Pack - Adventure)
ja assets/_source/kenney_UI_kit_owner (Fantasy UI Borders). Kaikki "Double"-resoluutiolla; vain ruskeat/pergamenttisävyiset
Adventure-variantit (ei harmaita, future-, punaisia tai läpinäkyviä scifi-variantteja).
Täytteet tulevat Adventuresta, reunat, kulmakoristeet ja jakajat Fantasy Bordersista (väritetty).
Käyttö: python -I tools/compose_ui.py   ->  assets/ui/*.png  (sitten: godot -s tools/gen_ui_theme.gd)"""
import os
from PIL import Image, ImageEnhance, ImageChops

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ADV = os.path.join(ROOT, "assets/_source/kenney_UI_kit2_owner/PNG/Double")
BOR = os.path.join(ROOT, "assets/_source/kenney_UI_kit_owner/PNG/Double")
OUT = os.path.join(ROOT, "assets/ui")

# Kootut tiedostot (kirjataan CREDITS.md:hen)
USED = []


def adv(name):
    USED.append("kenney_UI_kit2_owner/PNG/Double/" + name)
    return Image.open(os.path.join(ADV, name)).convert("RGBA")


def bor(name):
    USED.append("kenney_UI_kit_owner/PNG/Double/" + name)
    return Image.open(os.path.join(BOR, name)).convert("RGBA")


def tint(img, rgb, alpha=1.0):
    """Valkoinen viivagrafiikka -> annettu väri (alfa säilyy)."""
    r, g, b, a = img.split()
    solid = Image.new("RGBA", img.size, rgb + (255,))
    solid.putalpha(a.point(lambda v: int(v * alpha)))
    return solid


def fill_from(img, size, crop=(0.28, 0.72), alpha=255):
    """Täyte: Adventure-paneelin keskiosa venytettynä (ei reunoja)."""
    w, h = img.size
    box = (int(w * crop[0]), int(h * crop[0]), int(w * crop[1]), int(h * crop[1]))
    c = img.crop(box).resize(size, Image.BICUBIC)
    if alpha < 255:
        c.putalpha(c.getchannel("A").point(lambda v: v * alpha // 255))
    return c


def shade(img, factor=1.0, sat=1.0):
    a = img.getchannel("A")
    rgb = img.convert("RGB")
    rgb = ImageEnhance.Brightness(rgb).enhance(factor)
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


def panel_shape(n):
    """Fantasy Borders -paketin täytetty paneeli (sama muoto kuin reuna); käytetään täytteen rajaukseen."""
    USED.append("kenney_UI_kit_owner/PNG/Double/Panel/panel-%03d.png" % n)
    return Image.open(os.path.join(BOR, "Panel", "panel-%03d.png" % n)).convert("RGBA")


def compose(fill_src, n, rgb, fill_alpha=255, fill_shade=1.0):
    """Paneeli: Adventure-täyte rajattuna Fantasy-paneelin muotoon + Fantasy-reuna väritettynä."""
    shape = panel_shape(n)
    fill = shade(fill_from(fill_src, shape.size), fill_shade)
    fill.putalpha(ImageChops.multiply(shape.getchannel("A"), fill.getchannel("A")).point(lambda v: v * fill_alpha // 255))
    out = fill
    out.alpha_composite(tint(bor("Border/panel-border-%03d.png" % n), rgb))
    return out


def save(img, name):
    img.save(os.path.join(OUT, name))
    print("OK", name, img.size)


def main():
    os.makedirs(OUT, exist_ok=True)
    dark = adv("panel_brown_dark.png")
    paper = adv("panel_brown.png")
    gold = (226, 184, 104)
    gold_dim = (170, 128, 66)
    umber = (92, 58, 30)
    blood = (122, 40, 28)

    # Ikkunat (tumma ruskea, kultainen reuna) ja pergamenttikortit (kerma, tumma ruskea reuna)
    save(compose(dark, 10, gold, fill_shade=0.62), "win.png")
    save(compose(paper, 15, umber, fill_shade=0.93), "card.png")
    save(compose(paper, 15, blood, fill_shade=0.93), "card_alert.png")
    save(compose(dark, 1, gold_dim, fill_alpha=240, fill_shade=0.5), "plate.png")
    save(compose(dark, 15, (128, 96, 52), fill_alpha=205, fill_shade=0.38), "band.png")
    save(compose(dark, 15, (96, 70, 38), fill_shade=0.36), "slot.png")
    save(compose(dark, 15, (128, 94, 50), fill_shade=0.5), "row.png")
    save(compose(dark, 15, gold, fill_shade=0.72), "row_hot.png")
    save(compose(dark, 15, gold, fill_shade=0.92), "row_on.png")
    # Fokuskehys: pelkkä kultainen viiva (läpinäkyvä keskusta)
    save(tint(bor("Border/panel-border-015.png"), (255, 226, 150)), "focus.png")
    # Pehmeä varjo paneelin alle (9-osainen, hillitty)
    from PIL import ImageFilter
    sh = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    sh.paste((0, 0, 0, 200), (36, 36, 60, 60))
    save(sh.filter(ImageFilter.GaussianBlur(10)), "shadow.png")

    # Painikkeet: Adventure button_brown (kerma, ruskea reuna)
    b = adv("button_brown.png")
    save(b, "button_normal.png")
    save(shade(b, 1.12), "button_hover.png")
    save(shade(b, 0.78), "button_pressed.png")
    d = shade(b, 0.78, 0.8)
    d.putalpha(d.getchannel("A").point(lambda v: v * 190 // 255))
    save(d, "button_disabled.png")

    # Palkit: valkoinen täyttö, väri self_modulate/modulate_color
    save(adv("progress_white.png"), "bar_fill.png")
    save(adv("progress_white_small.png"), "bar_fill_small.png")
    # Vierityspalkki, valintaruutu, liukusäätimen kahva
    save(adv("scrollbar_brown.png"), "scroll_grab.png")
    save(adv("checkbox_brown_empty.png"), "check_off.png")
    save(adv("checkbox_brown_cross.png"), "check_on.png")
    save(adv("round_brown.png").resize((40, 40), Image.LANCZOS), "knob.png")
    # Jakaja (Fantasy Borders, väri kulta; vaalenee vasemmalle)
    save(tint(bor("Divider Fade/divider-fade-004.png"), gold_dim), "divider.png")
    save(tint(bor("Divider Fade/divider-fade-004.png"), umber), "divider_ink.png")
    with open(os.path.join(OUT, "kenney_used.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(sorted(set(USED))) + "\n")


if __name__ == "__main__":
    main()
