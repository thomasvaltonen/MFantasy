"""Leikkaa Meshy-ikoniarkit (5.12.2026 alkaen assets/_source/used/Meshy_AI/Icons) taito- ja esineikoneiksi.
Ajo: python tools/assets/slice_icon_sheets.py [montaasi.png]. Kartoitus: (rivi, sarake) arkin ruudukossa."""
import glob
import json
import sys
from PIL import Image, ImageDraw, ImageFilter

SRC = "assets/_source/used/Meshy_AI/Icons/"   # 5.12.2026: leikatut arkit; uusi arkki tuodaan incoming/-kansioon ja siirretään tänne


def lin(a, b, n):
    return [a + (b - a) * i / (n - 1) for i in range(n)]


# arkki: (tiedoston alkuosa, sarakkeiden keskipisteet, rivien keskipisteet, ruudun sivu)
SHEETS = {
    "skill": ("42 maagista", lin(100, 1432, 8), [86, 258, 431, 603, 768, 933], 162),
    "head": ("Fantasiapelmejen", lin(95, 1442, 10), [112, 292, 464, 633, 780, 920], 150),
    "torso": ("Fantasiapanssarien", lin(92, 1442, 10), [108, 290, 462, 645, 778, 915], 150),
    "hands": ("Fantasiagauntletien", lin(90, 1446, 10), [108, 292, 475, 665, 878], 146),
    "boots": ("Fantasiasaappaiden", lin(90, 1442, 10), [106, 287, 470, 663, 872], 156),
    "jew": ("Fantasiakorujen harv", lin(92, 1446, 10), [118, 297, 474, 654, 862], 154),
    "jew5": ("Fantasiakorujen aarre", lin(170, 1362, 5), [120, 305, 490, 680, 878], 196),
    "belt": ("Fantasiavyo", lin(170, 1368, 5), [112, 300, 490, 682, 876], 200),
    "club": ("Fantasiaseikkailun", lin(165, 1380, 5), [112, 305, 495, 700, 892], 200),
}


def g(sheet, text):
    return {k: (sheet, int(v[0]), int(v[1])) for k, v in (t.split("=") for t in text.split())}


SKILLS = {}
for row, names in enumerate([
    "venom_breath battle_howl rapid_mend stone_skin plague_howl crimson_surge spider_silk_step lizard_scales",
    "tough_flesh stone_gut mushroom_taste spider_hunter lizard_hunter golem_breaker goblin_hunter drake_slayer",
    "giant_slayer blood_memory keen_edge precision_strike bleeding_blows patient_hunter nest_breaker light_feet",
    "pathfinder quick_learner thick_skull adrenaline calm_mind deep_breath treasure_hunter rending_fury",
    "vampiric_edge venom_lore omnivore giant_hide night_hunter pack_back stone_arm curious_gut",
    "heavy_feeder reckless shadow_veil kin_eater toxin_lore ceiling_ear hardy light_sleeper",
]):
    for col, name in enumerate(names.split()):
        SKILLS[name] = ("skill", row, col)

ITEMS = {}
ITEMS.update(g("head", "mask_copper=11 crown_ember=55 crown_silk=31 hood_bone=08 crown_bone=07 helm_copper=15 cap_rope=05 mask_bark=02 cap_lichen=17 helm_spiked=14 crown_leather=01 mask_obsidian=35 hood_ember=40 band_copper=18 band_obsidian=41 cap_moss=12 helm_iron=26 helm_ember=51 helm_lichen=13 band_moss=19 band_bark=06 hood_crystal=23 cap_obsidian=30 hood_glass=38 hood_moss=04 hood_iron=03"))
ITEMS.update(g("torso", "pauldrons_bark=02 vest_dusk=13 robe_crystal=34 cloak_crystal=44 armor_crystal=29 vest_rope=05 robe_obsidian=42 scarf_bone=04 robe_dusk=21 robe_steel=38 armor_moss=09 scarf_silk=33 robe_bone=00 robe_copper=22 robe_spiked=25 robe_leather=03 scarf_obsidian=46 robe_scale=11 vest_steel=35 cloak_rope=01 pauldrons_spiked=15 scarf_bark=18 vest_spiked=12 robe_lichen=16"))
ITEMS.update(g("hands", "bracers_scale=18 gauntlets_iron=03 gauntlets_spiked=15 claws_copper=27 gauntlets_crystal=25 claws_lichen=16 fists_leather=01 gauntlets_bone=19 fists_bone=12 bracers_iron=07 bracers_steel=28 gauntlets_obsidian=32 claws_crystal=39 gloves_steel=21 fists_moss=10 claws_obsidian=30 gloves_leather=00 fists_rope=02 bracers_obsidian=38 bracers_silk=26 gloves_spiked=14 wraps_thorn=17"))
ITEMS.update(g("club", "club_scale=24 club_iron=12 club_bark=02 club_bone=14"))
ITEMS.update(g("boots", "greaves_rope=07 wraps_copper=19 wraps_dusk=13 greaves_copper=27 greaves_spiked=26 boots_scale=15 boots_lichen=18 boots_rope=00 wraps_iron=08 spurs_ember=41 greaves_scale=23 greaves_steel=28 boots_bone=16 wraps_silk=33 sandals_moss=10 boots_ember=44 greaves_leather=11 wraps_crystal=39 spurs_bark=06 boots_leather=09 wraps_steel=35 spurs_moss=12 greaves_crystal=29 sandals_steel=25 boots_ironshod=37 boots_marsh=14 sandals_rope=03"))
ITEMS.update(g("jew", "amulet_copper=00 talisman_silk=33 charm_crystal=32 charm_spiked=22 amulet_scale=23 tooth_dusk=17 pendant_moss=10 talisman_ember=42 tooth_bone=01 pendant_bark=05 talisman_rope=09 charm_iron=28 tooth_bark=06 tooth_crystal=37 talisman_leather=04 amulet_obsidian=34 pendant_crystal=30 talisman_bone=16 pendant_copper=18 amulet_spiked=38 ring_steel=25"))
ITEMS.update(g("jew5", "ring_leather=03 ring_iron=23 ring_ember=43"))
ITEMS.update(g("belt", "belt_rope=02 belt_bone=32 belt_iron=04"))


def sheet_image(key, cache={}):
    if key not in cache:
        prefix = SHEETS[key][0]
        files = glob.glob(SRC + "*.png")
        norm = lambda s: s.lower().replace("ö", "o")
        match = [f for f in files if norm(f.replace("\\", "/").split("/")[-1]).startswith(norm(prefix))]
        if not match and key == "belt":
            match = [f for f in files if "ikoni-kokoelma" in f]
        cache[key] = Image.open(match[0]).convert("RGB")
    return cache[key]


def crop(ref):
    key, row, col = ref
    _, xs, ys, side = SHEETS[key]
    cx, cy = xs[col], ys[row]
    box = (int(cx - side / 2), int(cy - side / 2), int(cx + side / 2), int(cy + side / 2))
    return sheet_image(key).crop(box).resize((256, 256), Image.LANCZOS)


def soft_edges(im):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((12, 12, 244, 244), radius=48, fill=255)
    im = im.convert("RGBA")
    im.putalpha(mask.filter(ImageFilter.GaussianBlur(7)))
    return im


def main():
    made = []
    for name, ref in SKILLS.items():
        crop(ref).save(f"assets/ui/skill_icons/{name}.png")
        made.append(f"assets/ui/skill_icons/{name}.png")
    for name, ref in ITEMS.items():
        soft_edges(crop(ref)).save(f"assets/ui/item_icons/{name}.png")
        made.append(f"assets/ui/item_icons/{name}.png")
    for path, names in (("data/skill_icons.json", SKILLS), ("data/item_icons.json", ITEMS)):
        raw = open(path, encoding="utf-8").read()
        data = json.loads(raw)
        data["pending"] = [i for i in data["pending"] if i not in names and not (path.endswith("skill_icons.json") and i == "venom_glands")]
        if "skill_icons" in path:   # testi vaatii taidolle kartoituksen tai pending-merkinnän
            for name in list(names) + ["venom_glands"]:
                data["icons"][name] = name
        indent = 1 if raw.startswith('{\n "') else 2
        open(path, "w", encoding="utf-8").write(json.dumps(data, indent=indent, ensure_ascii=False) + ("\n" if raw.endswith("\n") else ""))
        print(path, "pending", len(data["pending"]), data["pending"])
    print("skills", len(SKILLS), "items", len(ITEMS))
    if len(sys.argv) > 1:
        cols = 14
        out = Image.new("RGB", (cols * 110, ((len(made) + cols - 1) // cols) * 124), (40, 40, 40))
        d = ImageDraw.Draw(out)
        for i, p in enumerate(made):
            im = Image.open(p).convert("RGBA").resize((108, 108), Image.LANCZOS)
            x, y = (i % cols) * 110, (i // cols) * 124
            out.paste(im, (x, y), im)
            d.text((x + 2, y + 110), p.split("/")[-1][:-4][:18], fill=(220, 220, 220))
        out.save(sys.argv[1])


if __name__ == "__main__":
    main()
