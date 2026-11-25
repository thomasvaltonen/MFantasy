"""Kertaluonteinen migraatio (25.11.2026): varustepaikat 5 -> 9 (pää, vartalo, kädet, amuletti, kaksi sormusta, vyö, saappaat, ase),
kuvan ja nimen yhteensovitus (kuva tunnistettu silmin), uudet sormukset, aseet ja vyöt. Ajo: python tools/migrate_equipment_slots.py"""
import json, os, shutil

P = "data/equipment.json"
e = json.load(open(P, encoding="utf-8"))
items = e["items"]

# 1. paikkatyypit
RENAME = {"body": "torso", "feet": "boots", "charm": "amulet"}
for v in items.values():
    v["slot"] = RENAME.get(v["slot"], v["slot"])
e["slots"] = ["head", "torso", "hands", "amulet", "ring1", "ring2", "belt", "boots", "weapon"]
e["slot_types"] = ["head", "torso", "hands", "amulet", "ring", "belt", "boots", "weapon"]
e["slot_names"] = {"head": "Pää", "torso": "Vartalo", "hands": "Kädet", "amulet": "Amuletti", "ring": "Sormus", "ring1": "Sormus", "ring2": "Sormus", "belt": "Vyö", "boots": "Saappaat", "weapon": "Ase"}

# 2. kuvat, jotka eivät vastaa nimeä: poistetaan (vektoripiirto jää tilalle)
bad = ["boots_ironshod", "boots_marsh", "gloves_spiked", "hood_glass", "hood_moss", "sandals_rope", "wraps_thorn"]
for i in bad:
    for ext in (".png", ".png.import"):
        f = "assets/ui/item_icons/%s%s" % (i, ext)
        if os.path.exists(f):
            os.remove(f)

# 3. nimet ja kuvaukset kuvan mukaan
FIX = {
    "charm_cone": ("Ametistiriipus", "Violetti kivi nauhassa. Raskaat iskut osuvat kovempaa."),
    "charm_tooth": ("Kiviriipus", "Pieni violetti kivi nauhassa. Jaksat juosta pidempään."),
    "charm_ember_stone": ("Jääkristalli", "Kirkas sininen kide, joka hohtaa hennosti pimeässä."),
    "charm_feather": ("Kalanruotoriipus", "Kevyt kalanruoto nauhassa. Hengitys tasaantuu nopeammin."),
    "claw_wraps": ("Kynsihansikas", "Terävät kynnet sidottu hansikkaan sormiin."),
    "cloak_dusk": ("Sarvipanssari", "Musta panssari, jossa on punaiset sarvet. Nielee varjot."),
    "helm_horned": ("Pääkallokypärä", "Luinen kypärä, jossa on pääkallo. Pelottava näky."),
    "mail_copper": ("Kultapanssari", "Sarvilla koristeltu kullattu panssari. Kestää hyviä iskuja."),
    "club_knob": ("Kivivasara", "Raskas kivinen vasara pitkällä varrella."),
    "belt_knots": ("Vyölaukku", "Nahkainen laukku vyöllä, johon mahtuu tarvikkeita."),
}
for k, (n, d) in FIX.items():
    items[k]["name"] = n
    items[k]["desc"] = d
items["club_knob"]["slot"] = "weapon"
items["club_knob"]["visual"] = {"kind": "weapon", "color": [0.55, 0.55, 0.62]}
items["belt_knots"]["slot"] = "belt"
items["belt_knots"]["visual"] = {"kind": "belt", "color": [0.55, 0.4, 0.28]}

# 4. uudet esineet (kuva paketista kopioidaan nimellä <tunnus>.png)
NEW = [
    # tunnus, nimi, paikka, taso, kuvaus, vaikutukset, väri, kuva
    ("ring_gold", "Kultasormus", "ring", 1, "Yksinkertainen kultainen sormus. Osumat tuntuvat terävämmiltä.", {"crit_chance": 0.03}, [0.95, 0.8, 0.25], "Ring1"),
    ("ring_twist", "Kierresormus", "ring", 1, "Kierretty kultalanka. Hengitys palautuu nopeammin.", {"stamina_regen_mult": 0.1}, [0.95, 0.8, 0.25], "Ring2"),
    ("ring_teal", "Sinirengas", "ring", 1, "Sinivihreä rengas. Iskut tuntuvat vähemmän.", {"resist_physical": 0.04}, [0.2, 0.55, 0.6], "Ring7"),
    ("ring_signet", "Sinettisormus", "ring", 2, "Leveä sormus punaisella sinetillä. Lyönnit osuvat kovempaa.", {"damage_mult": 0.05}, [0.9, 0.35, 0.25], "Ring3"),
    ("ring_aqua", "Vesikidesormus", "ring", 2, "Sormus, jossa on kaksi sinistä kidettä. Voima palautuu nopeammin.", {"mp_regen_mult": 0.15}, [0.4, 0.8, 0.9], "Ring4"),
    ("ring_emerald", "Smaragdisormus", "ring", 2, "Sormus vihreällä kivellä. Haavat paranevat hitaasti itsestään.", {"hp_regen": 0.4}, [0.4, 0.85, 0.5], "Ring6"),
    ("ring_amethyst", "Ametistisormus", "ring", 3, "Sormus violeteilla kivillä. Voima kasvaa ja oppiminen nopeutuu.", {"max_mp_add": 10, "mastery_gain_mult": 0.1}, [0.65, 0.4, 0.9], "Ring5"),
    ("weapon_dagger", "Tikari", "weapon", 1, "Lyhyt käyrä tikari. Kriittiset iskut yleistyvät.", {"crit_chance": 0.08, "sneak_speed_mult": 0.05}, [0.7, 0.72, 0.8], "Dagger"),
    ("weapon_sword", "Miekka", "weapon", 1, "Tasapainoinen rautamiekka.", {"damage_mult": 0.1}, [0.7, 0.72, 0.8], "Sword"),
    ("weapon_axe", "Kirves", "weapon", 2, "Pieni leveäteräinen kirves. Raskaat iskut osuvat kovempaa.", {"heavy_damage_mult": 0.2}, [0.65, 0.68, 0.75], "Axe_Small"),
    ("weapon_sword_big", "Suurmiekka", "weapon", 2, "Pitkä ja painava miekka. Hitaampi liikkua.", {"damage_mult": 0.14, "speed_mult": -0.03}, [0.7, 0.72, 0.8], "Sword_Big"),
    ("weapon_axe_double", "Kaksoiskirves", "weapon", 3, "Kaksiteräinen sotakirves. Iskut sinkoavat vihollisen kauas.", {"heavy_damage_mult": 0.3, "knockback_mult": 0.15}, [0.65, 0.68, 0.75], "Axe_Double"),
    ("weapon_sword_gold", "Kultamiekka", "weapon", 3, "Kullattu miekka. Terävä ja nopea.", {"damage_mult": 0.18, "crit_chance": 0.05}, [0.95, 0.8, 0.25], "Sword_Golden"),
    ("weapon_dagger_gold", "Kultatikari", "weapon", 3, "Kullattu tikari. Osuu usein kriittisesti.", {"crit_chance": 0.14, "crit_mult": 0.2}, [0.95, 0.8, 0.25], "Dagger_Golden"),
    ("weapon_axe_gold", "Kultakirves", "weapon", 3, "Kullattu kirves. Vahva ja nopea.", {"damage_mult": 0.1, "heavy_damage_mult": 0.2}, [0.95, 0.8, 0.25], "Axe_Small_Golden"),
    ("weapon_hammer_gold", "Kultavasara", "weapon", 3, "Kullattu sotavasara. Iskut heittävät vastustajan taakse.", {"knockback_mult": 0.3, "heavy_damage_mult": 0.2}, [0.95, 0.8, 0.25], "Hammer_Double_Golden"),
    ("belt_bag", "Nahkalaukku", "belt", 2, "Iso nahkalaukku vyöllä. Syöminen parantaa enemmän.", {"eat_heal_mult": 0.1}, [0.55, 0.4, 0.28], "Bag"),
    ("belt_rope", "Köysivyö", "belt", 1, "Tiukasti solmittu köysi. Jaksaa pidempään.", {"max_stamina_add": 8}, [0.7, 0.6, 0.4], None),
    ("belt_bone", "Luuvyö", "belt", 2, "Nahkavyö luunkappaleilla. Suojaa vähän.", {"resist_physical": 0.03}, [0.85, 0.82, 0.7], None),
    ("belt_iron", "Rautavyö", "belt", 3, "Raskas rautavyö. Kestää enemmän iskuja.", {"max_hp_add": 10, "resist_physical": 0.02}, [0.5, 0.52, 0.58], None),
]
for iid, name, slot, tier, desc, eff, col, img in NEW:
    kind = {"ring": "ring", "weapon": "weapon", "belt": "belt"}[slot]
    items[iid] = {"name": name, "slot": slot, "tier": tier, "desc": desc, "effects": eff, "visual": {"kind": kind, "color": col}}
    if img:
        shutil.copy("assets/Icons/%s.png" % img, "assets/ui/item_icons/%s.png" % iid)

# uudet efektiavaimet nimikkeiksi, jos puuttuvat
for k in {k for it in items.values() for k in it["effects"]}:
    assert k in e["labels"], k

raw = json.dumps(e, ensure_ascii=False, indent=1)
open(P, "wb").write(raw.replace("\n", "\r\n").encode("utf-8"))
print("items", len(items))
