"""Lisää uudet varusteet data/equipment.json:iin (5-kertainen määrä: 30 -> 150). Aja kerran; lisää vain puuttuvat tunnukset. Käyttö: python tools/data/gen_items_extra.py
Esine = tyyppi (paikka, muoto, perusvaikutus) x materiaali (taso, väri, lisävaikutus). Vaikutukset skaalautuvat tason mukaan."""
import json, random

P = "data/equipment.json"
raw = open(P, encoding="utf-8", newline="").read()
nl = "\r\n" if "\r\n" in raw else "\n"
d = json.loads(raw)
rng = random.Random(2411)
SCALE = {1: 1.0, 2: 1.8, 3: 2.8}
# vaikutuksen perusarvo tasolla 1: (arvo, desimaalit)
BASE = {
    "max_hp_add": (5, 0), "defense_add": (0.025, 3), "damage_mult": (0.03, 3), "heavy_damage_mult": (0.05, 3), "knockback_mult": (0.05, 3),
    "speed_mult": (0.02, 3), "sprint_cost_mult": (-0.05, 3), "dodge_cost_mult": (-0.05, 3), "max_stamina_add": (6, 0), "max_mp_add": (6, 0),
    "mp_regen_mult": (0.08, 3), "night_vision": (0.05, 3), "noise_mult_sneak": (-0.06, 3), "noise_mult_walk": (-0.05, 3), "sneak_attack_mult": (0.12, 3),
    "stamina_regen_mult": (0.06, 3), "low_hp_damage_mult": (0.06, 3), "crit_chance": (0.012, 3), "crit_mult": (0.06, 3), "life_steal": (0.008, 3),
    "heal_on_kill": (0.004, 3), "hp_regen": (0.05, 3), "poison_on_hit": (0.5, 2), "poison_duration": (0.5, 2), "bleed_on_heavy": (0.4, 2),
    "eat_heal_mult": (0.06, 3), "hunger_rate_mult": (-0.03, 3), "mastery_gain_mult": (0.03, 3),
}
def eff(key, tier, mult=1.0):
    v, dec = BASE[key]
    x = v * SCALE[tier] * mult
    return round(x, dec) if dec else int(round(x))

# tyypit: (tunnus, nimi, muoto, perusvaikutukset [(avain, kerroin)], kuvaus)
TYPES = {
 "head": [
  ("helm", "kypärä", "helm", [("max_hp_add", 1.0), ("defense_add", 0.8)], "Suojaa päätä iskuilta."),
  ("hood", "huppu", "hood", [("night_vision", 1.0), ("noise_mult_sneak", 0.8)], "Peittää kasvot ja vaimentaa äänet."),
  ("crown", "kruunu", "helm", [("mastery_gain_mult", 1.0), ("max_mp_add", 0.8)], "Painaa päässä mutta terävöittää mielen."),
  ("mask", "naamio", "hood", [("crit_chance", 1.0), ("sneak_attack_mult", 0.8)], "Peittää ilmeen: vihollinen ei näe, mihin isket."),
  ("band", "otsapanta", "hood", [("stamina_regen_mult", 1.0), ("max_stamina_add", 0.8)], "Pitää hien pois silmistä."),
  ("cap", "lakki", "helm", [("max_hp_add", 0.8), ("eat_heal_mult", 1.0)], "Pieni mutta sitkeä lakki."),
 ],
 "body": [
  ("armor", "haarniska", "plate", [("defense_add", 1.2), ("speed_mult", -0.8)], "Raskas suoja: hidastaa mutta kestää."),
  ("vest", "liivi", "plate", [("max_hp_add", 1.2), ("hp_regen", 0.8)], "Kevyt ja joustava."),
  ("cloak", "viitta", "cloak", [("noise_mult_walk", 1.0), ("noise_mult_sneak", 0.8)], "Hulmuaa hiljaa varjoissa."),
  ("robe", "kaapu", "cloak", [("max_mp_add", 1.2), ("mp_regen_mult", 1.0)], "Taikojen kuljettajan vaate."),
  ("pauldrons", "olkapanssari", "plate", [("defense_add", 0.8), ("knockback_mult", 1.0)], "Leveät olkasuojat iskujen varalle."),
  ("scarf", "kaulavaate", "cloak", [("hunger_rate_mult", 1.0), ("max_hp_add", 0.6)], "Lämmittää ja säästää voimia."),
 ],
 "hands": [
  ("gloves", "hanskat", "wraps", [("damage_mult", 1.0), ("crit_chance", 0.6)], "Pitävä ote ja terävä isku."),
  ("club", "nuija", "wraps", [("heavy_damage_mult", 1.2), ("knockback_mult", 1.0)], "Painava ase: raskaat iskut painavat."),
  ("gauntlets", "kourat", "gauntlets", [("damage_mult", 1.0), ("defense_add", 0.5)], "Panssaroidut kädet."),
  ("claws", "kynsikäsineet", "wraps", [("sneak_attack_mult", 1.2), ("bleed_on_heavy", 0.8)], "Kynnet repivät hiljaisen uhrin."),
  ("bracers", "rannekkeet", "wraps", [("dodge_cost_mult", 1.0), ("damage_mult", 0.6)], "Kevyet ja nopeat."),
  ("fists", "nyrkkirenkaat", "gauntlets", [("crit_mult", 1.2), ("damage_mult", 0.7)], "Pienet mutta tuhoisat."),
 ],
 "feet": [
  ("boots", "saappaat", "boots", [("max_stamina_add", 1.0), ("speed_mult", 0.8)], "Kestävät pitkän marssin."),
  ("sandals", "sandaalit", "wraps_feet", [("noise_mult_walk", 1.0), ("sprint_cost_mult", 0.8)], "Kevyet ja hiljaiset."),
  ("greaves", "sääripanssarit", "boots", [("defense_add", 0.8), ("knockback_mult", -0.6)], "Suojaavat säärtä ja pitävät pystyssä."),
  ("wraps", "jalkasiteet", "wraps_feet", [("stamina_regen_mult", 1.0), ("noise_mult_sneak", 0.8)], "Vaimentavat askeleen."),
  ("shoes", "kengät", "boots", [("dodge_cost_mult", 1.0), ("speed_mult", 0.6)], "Notkeat ja pitävät."),
  ("spurs", "kannukset", "boots", [("speed_mult", 1.2), ("sprint_cost_mult", 1.0)], "Antavat vauhtia juoksuun."),
 ],
 "charm": [
  ("pendant", "riipus", ("charm", "gem"), [("max_mp_add", 1.0), ("mp_regen_mult", 0.8)], "Pieni hohtava korukivi."),
  ("amulet", "amuletti", ("charm", "gem"), [("heal_on_kill", 1.2), ("hp_regen", 0.8)], "Suojaa ja parantaa."),
  ("tooth", "hammaskoru", ("charm", "tooth"), [("life_steal", 1.0), ("damage_mult", 0.6)], "Saaliin hammas, joka janoaa lisää."),
  ("ring", "sormus", ("charm", "gem"), [("crit_mult", 1.0), ("crit_chance", 0.8)], "Kapea rengas, joka tuntuu sormessa."),
  ("charm", "onnenkalu", ("charm", "tooth"), [("mastery_gain_mult", 1.2), ("eat_heal_mult", 0.8)], "Pieni kalu, jonka sanotaan tuovan onnea."),
  ("talisman", "talismaani", ("charm", "gem"), [("poison_on_hit", 1.0), ("poison_duration", 0.8)], "Katkera hajuinen talismaani."),
 ],
}
# materiaalit: (tunnus, adjektiivi, taso, väri, lisävaikutus (avain, kerroin), kuvauslisä)
MATS = [
 ("leather", "Nahkainen", 1, [0.45, 0.32, 0.22], ("max_stamina_add", 0.6), "Kulunutta nahkaa."),
 ("bone", "Luinen", 1, [0.82, 0.78, 0.65], ("damage_mult", 0.6), "Koottu luista."),
 ("rope", "Köysinen", 1, [0.62, 0.5, 0.32], ("speed_mult", 0.6), "Punottua köyttä."),
 ("moss", "Sammaleinen", 1, [0.3, 0.45, 0.25], ("hp_regen", 0.6), "Elävää sammalta."),
 ("bark", "Kaarnainen", 1, [0.4, 0.3, 0.2], ("defense_add", 0.5), "Kovaa kaarnaa."),
 ("copper", "Kuparinen", 2, [0.72, 0.45, 0.28], ("max_mp_add", 0.6), "Kuparia, jossa on vihreää patinaa."),
 ("scale", "Suomuinen", 2, [0.4, 0.55, 0.5], ("defense_add", 0.6), "Suomuja päällekkäin."),
 ("iron", "Rautainen", 2, [0.55, 0.58, 0.64], ("defense_add", 0.7), "Karkeaa rautaa."),
 ("dusk", "Hämäränvärinen", 2, [0.22, 0.24, 0.4], ("noise_mult_sneak", 0.8), "Imee valoa itseensä."),
 ("spiked", "Piikikäs", 2, [0.5, 0.5, 0.55], ("crit_chance", 0.7), "Piikkejä joka puolella."),
 ("lichen", "Jäkäläinen", 2, [0.55, 0.62, 0.4], ("poison_duration", 0.6), "Kitkerää jäkälää."),
 ("crystal", "Kristallinen", 3, [0.5, 0.8, 1.0], ("crit_mult", 0.7), "Kirkasta kristallia."),
 ("obsidian", "Obsidiaaninen", 3, [0.12, 0.12, 0.15], ("damage_mult", 0.7), "Teräviä lasimaisia särmiä."),
 ("steel", "Teräksinen", 3, [0.7, 0.72, 0.78], ("max_hp_add", 0.8), "Taottua terästä."),
 ("ember", "Tulikivinen", 3, [0.95, 0.5, 0.2], ("bleed_on_heavy", 0.7), "Hehkuu himmeästi."),
 ("silk", "Silkkinen", 3, [0.28, 0.25, 0.4], ("noise_mult_walk", 0.8), "Hämähäkinseittiä muistuttava silkki."),
]

def make(slot, tdef, mdef):
    tid, tname, kind, base, tdesc = tdef
    mid, madj, tier, color, extra, mdesc = mdef
    effects = {}
    for k, m in base + [extra]:
        if k == "knockback_mult" and m < 0:
            continue
        v = eff(k, tier, abs(m)) if m >= 0 else -eff(k, tier, abs(m))   # negatiivinen kerroin = vaihtokauppa (kustannus)
        if k in ("speed_mult",) and m < 0:
            v = -abs(eff("speed_mult", tier, 0.6))
        if v == 0:
            continue
        effects[k] = effects.get(k, 0) + v
    for k in list(effects):
        dec = BASE[k][1]
        effects[k] = round(effects[k], dec) if dec else int(round(effects[k]))
    if isinstance(kind, tuple):
        vis = {"kind": kind[0], "shape": kind[1], "color": color, "glow": tier >= 3}
    else:
        vis = {"kind": kind, "color": color}
    name = madj + " " + tname
    if tid == "club":
        slot, vis["kind"] = "weapon", "weapon"   # a club is held, not worn (user 11.12.2026)
    return "%s_%s" % (tid, mid), {"name": name, "slot": slot, "tier": tier, "desc": "%s %s" % (tdesc, mdesc), "effects": effects, "visual": vis}

added = {}
names = {v["name"] for v in d["items"].values()}
for slot, types in TYPES.items():
    combos = [(t, m) for t in types for m in MATS]
    rng.shuffle(combos)
    # 24 esinettä per paikka: 8 per taso
    per_tier = {1: 0, 2: 0, 3: 0}
    for t, m in combos:
        if per_tier[m[2]] >= 8:
            continue
        iid, item = make(slot, t, m)
        if iid in d["items"] or iid in added or item["name"] in names:
            continue
        added[iid] = item
        names.add(item["name"])
        per_tier[m[2]] += 1
        if sum(per_tier.values()) >= 24:
            break
d["items"].update(added)
open(P, "w", encoding="utf-8", newline="").write(json.dumps(d, ensure_ascii=False, indent=1).replace("\n", nl))
print("lisätty", len(added), "esinettä; yhteensä", len(d["items"]))
json.dump({k: {"name": v["name"], "slot": v["slot"], "tier": v["tier"]} for k, v in added.items()}, open("docs/plans/combat/esineet_uudet.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
