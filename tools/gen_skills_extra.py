"""Lisää uudet taidot data/skills.json:iin (aja kerran; lisää vain puuttuvat tunnukset). Käyttö: python tools/gen_skills_extra.py
Taidot avautuvat käytöksestä (laskurit: syöty lajiryhmää `ate_from_<ryhmä>`, kaadot `kills_<ryhmä>`, ym.). Passiivisten vaikutus = arvo x taso."""
import json, sys

P = "data/skills.json"
raw = open(P, encoding="utf-8", newline="").read()
nl = "\r\n" if "\r\n" in raw else "\n"
d = json.loads(raw)
S = {}

def passive(id, name, desc, unlock, effects, mastery, hidden=False, scale=1.0):
    S[id] = {"name": name, "type": "passive", "max_level": 10, "desc": desc, "unlock": unlock, "mastery": mastery, "effects": effects}
    if hidden: S[id]["hidden"] = True
    if scale != 1.0: S[id]["mastery_scale"] = scale

def active(id, name, desc, unlock, cooldown, mp, effect, mastery, scale_per_level=0.1, hidden=False):
    S[id] = {"name": name, "type": "active", "max_level": 10, "desc": desc, "unlock": unlock, "mastery": mastery,
             "active": {"cooldown": cooldown, "mp": mp, "stamina": 0, "effect": effect, "scale_per_level": scale_per_level}}
    if hidden: S[id]["hidden"] = True

def merge(id, name, desc, sources, effects=None, active_def=None, mastery=None):
    S[id] = {"name": name, "type": "active" if active_def else "passive", "max_level": 10, "desc": desc + " Yhdistetty taito.",
             "merge": {"from": sources, "level": 10, "start_level": 6}, "mastery": mastery or {"kills": 0.3}}
    if effects: S[id]["effects"] = effects
    if active_def: S[id]["active"] = active_def

C = lambda c, n: {"counter": c, "gte": n}

# --- syömisestä avautuvat ---
passive("venom_glands", "Myrkkyrauhaset", "Hämähäkkien syöminen on muuttanut kehoa: iskusi myrkyttävät kohteen.", C("ate_from_spider", 6), {"poison_on_hit": 0.7}, {"poison_hits": 1, "kills_spider": 1})
active("venom_breath", "Myrkkyhengitys", "Puhallat myrkyllisen pilven: lähellä olevat viholliset myrkyttyvät. Maksaa MP:tä.", C("ate_from_spider", 12), 16, 12,
       {"type": "poison_burst", "radius": 3.6, "dps": 3.0, "duration": 5.0}, {"use_venom_breath": 3, "poison_hits": 0.5})
passive("spider_silk_step", "Seittiaskel", "Hämähäkin lihasta saatu kevyt askel: kävely on hiljaisempaa.", C("ate_from_spider", 3), {"noise_mult_walk": -0.045}, {"ate_from_spider": 2, "unnoticed_passes": 2})
passive("lizard_scales", "Hilseinen iho", "Lisko-ruoka kovettaa ihoa: iskut tuntuvat vähemmän.", C("ate_from_lizard", 4), {"resist_physical": 0.012, "max_hp_add": 2}, {"ate_from_lizard": 2, "damage_taken_physical": 0.05})
passive("tough_flesh", "Sitkeä liha", "Liskojen liha vahvistaa: terveys palautuu hitaasti itsestään.", C("ate_from_lizard", 8), {"hp_regen": 0.05}, {"ate_from_lizard": 2, "kills_lizard": 1})
passive("slow_burn", "Hidas palo", "Lohikäärmeiden syöminen hidastaa nälän kasvua ja tehostaa ruokaa.", C("ate_from_drake", 2), {"hunger_rate_mult": -0.035, "eat_heal_mult": 0.06}, {"ate_from_drake": 3, "ate": 0.3}, hidden=True)
passive("stone_gut", "Kivimaha", "Mineraalien syöminen tekee vatsasta rautaisen: kestävyys ja vastus kasvavat.", C("ate_mineral", 8), {"resist_physical": 0.01, "max_hp_add": 2.5}, {"ate_mineral": 2})
passive("carrion_stomach", "Raadonsyöjän vatsa", "Raa'an lihan syöminen ei enää väsytä: nälkä kasvaa hitaammin.", C("ate_raw_meat", 15), {"hunger_rate_mult": -0.03}, {"ate_raw_meat": 1.5})
passive("mushroom_taste", "Sienien maku", "Hehkusienet ravitsevat taikaa: MP ja sen palautuminen kasvavat.", C("ate_glow_mushroom", 10), {"max_mp_add": 2, "mp_regen_mult": 0.03}, {"ate_glow_mushroom": 2})
passive("kin_eater", "Sukulaisten maku", "Omien kaltaisten syöminen kovettaa: iskut tekevät enemmän vahinkoa ja osuvat kriittisesti.", C("ate_from_goblin", 5), {"damage_mult": 0.025, "crit_chance": 0.008}, {"ate_from_goblin": 3, "kills_goblin": 1}, hidden=True)

# --- kaadoista avautuvat ---
passive("spider_hunter", "Hämähäkinmetsästäjä", "Kaadettuasi monta hämähäkkiä tiedät, mihin iskeä: kriittiset osumat yleistyvät.", C("kills_spider", 8), {"crit_chance": 0.01}, {"kills_spider": 1.2})
passive("lizard_hunter", "Liskonmetsästäjä", "Liskojen kaataminen opettaa väistämään niiden hännän iskuja.", C("kills_lizard", 6), {"dodge_cost_mult": -0.02, "speed_mult": 0.008}, {"kills_lizard": 1.2})
passive("golem_breaker", "Kivimurskaaja", "Kivihahmojen kaataminen opettaa raskaita iskuja.", C("kills_golem", 4), {"heavy_damage_mult": 0.05, "knockback_mult": 0.05}, {"kills_golem": 2})
passive("goblin_hunter", "Heimon vihollinen", "Goblinien ja örkkien kaataminen terävöittää iskuja.", C("kills_goblin", 10), {"damage_mult": 0.02, "sneak_attack_mult": 0.04}, {"kills_goblin": 1})
passive("drake_slayer", "Käärmeen kaataja", "Lohikäärmeen kaataminen kasvattaa terveyttä pysyvästi.", C("kills_drake", 1), {"max_hp_add": 6, "resist_physical": 0.01}, {"kills_drake": 5}, hidden=True)
passive("giant_slayer", "Jättiläisen kaataja", "Jättiläisen kaataminen antaa voimaa, jota ei unohdu.", C("giants_killed", 1), {"max_hp_add": 8, "damage_mult": 0.025}, {"giants_killed": 6}, hidden=True)
passive("blood_memory", "Verenmaku", "Jokaisesta kaadosta palautuu osa terveyttä.", C("kills", 25), {"heal_on_kill": 0.004}, {"kills": 0.5})
passive("bloodthirst", "Verenhimo", "Osuminen tekee sinut elinvoimaisemmaksi: osa vahingosta palautuu terveytenä.", C("hits_landed", 60), {"life_steal": 0.01}, {"hits_landed": 0.4})
passive("keen_edge", "Terävä katse", "Kevyet iskut löytävät heikon kohdan: kriittisten osumien todennäköisyys kasvaa.", C("attacks_light", 40), {"crit_chance": 0.012}, {"attacks_light": 0.7})
passive("precision_strike", "Tarkka isku", "Raskaat iskut osuvat kriittisesti yhä tuhoisammin.", C("attacks_heavy", 20), {"crit_mult": 0.05}, {"attacks_heavy": 1.2})
passive("bleeding_blows", "Repivät iskut", "Raskaat iskut jättävät vuotavan haavan.", C("attacks_heavy", 15), {"bleed_on_heavy": 0.5}, {"attacks_heavy": 1.2})
passive("patient_hunter", "Kärsivällinen metsästäjä", "Hiljaiset kaadot ovat kohtalokkaampia.", C("kills_while_hidden", 5), {"sneak_attack_mult": 0.1}, {"kills_while_hidden": 3, "sneak_attacks": 1})
passive("nest_breaker", "Pesänmurtaja", "Pesän tuhoaminen opettaa iskemään rakenteisiin ja kaikkeen, joka puolustaa kotiaan.", C("nests_destroyed", 1), {"damage_mult": 0.02, "heavy_damage_mult": 0.03}, {"nests_destroyed": 8})

# --- liikkeestä, havainnosta ja kestämisestä ---
passive("light_feet", "Kevyt astunta", "Huomaamatta ohi kulkeminen tekee kävelystäkin hiljaisempaa.", C("unnoticed_passes", 12), {"noise_mult_walk": -0.04}, {"unnoticed_passes": 1.5})
passive("quick_learner", "Nopea oppija", "Kohteiden tutkiminen nopeuttaa kaikkien taitojesi kehittymistä.", C("appraisals", 6), {"mastery_gain_mult": 0.04}, {"appraisals": 2})
passive("deep_breath", "Syvä henkäys", "Pitkät juoksut kasvattavat kestävyyttä ja nopeuttavat sen palautumista.", C("sprint_seconds", 60), {"stamina_regen_mult": 0.03, "max_stamina_add": 2}, {"sprint_seconds": 0.5})
passive("pathfinder", "Reitinhaku", "Pitkä juokseminen parantaa liikkumisnopeutta.", C("sprint_seconds", 120), {"speed_mult": 0.012}, {"sprint_seconds": 0.4})
passive("night_stalker", "Pimeän kulkija", "Pitkään pimeässä kulkeminen tekee hiipimisestä hiljaisempaa ja näkemisestä tarkempaa.", C("dark_seconds", 300), {"noise_mult_sneak": -0.04, "night_vision": 0.03}, {"dark_seconds": 0.5}, hidden=True)
passive("thick_skull", "Paksu kallo", "Iskujen vastaanottaminen opettaa kestämään niitä.", C("damage_taken_physical", 120), {"resist_physical": 0.01, "max_hp_add": 2}, {"damage_taken_physical": 0.08})
passive("adrenaline", "Adrenaliini", "Väistäminen terävöittää refleksejä: väistö kuluttaa vähemmän ja liike on nopeampaa.", C("dodges", 25), {"dodge_cost_mult": -0.03, "speed_mult": 0.01}, {"dodges": 1})
passive("hardy", "Sinnikkyys", "Nälässä selviäminen opettaa säästämään voimia: nälkä kasvaa hitaammin.", C("starved_seconds", 30), {"hunger_rate_mult": -0.04}, {"starved_seconds": 0.4}, hidden=True)
passive("calm_mind", "Tyyni mieli", "Tarkkaileminen rauhoittaa mielen: MP palautuu nopeammin.", C("observations", 8), {"mp_regen_mult": 0.04, "max_mp_add": 1}, {"observations": 1.5})
passive("reckless", "Uhkarohkea", "Kun terveys on vähissä, iskut ovat tuhoisampia.", C("damage_taken", 60), {"low_hp_damage_mult": 0.04}, {"damage_taken": 0.1})
passive("treasure_hunter", "Aarteenetsijän vaisto", "Arkkujen avaaminen kehittää kaikkea oppimista ja parantaa ruoan vaikutusta.", C("chests_opened", 3), {"mastery_gain_mult": 0.02, "eat_heal_mult": 0.03}, {"chests_opened": 6})
passive("toxin_lore", "Myrkkytietous", "Myrkytysten käyttö pidentää niiden kestoa.", C("poison_hits", 40), {"poison_duration": 0.4}, {"poison_hits": 0.6}, hidden=True)

# --- aktiiviset ---
active("blood_rush", "Verenpaine", "Hetkeksi tuhoisampi ja osa vahingosta palautuu terveytenä. Maksaa MP:tä.", C("hits_landed", 120), 22, 12,
       {"type": "buff", "time": 8, "glow": [0.9, 0.1, 0.15], "mods": {"damage_mult": 0.22, "life_steal": 0.1}}, {"use_blood_rush": 3, "hits_landed": 0.1}, hidden=True)
active("battle_howl", "Taisteluhuuto", "Ärjäisy pelottaa lähellä olevat viholliset pakenemaan hetkeksi (ei jättiläisiä). Maksaa MP:tä.", C("kills", 40), 25, 14,
       {"type": "scare", "radius": 7.5, "seconds": 4.0}, {"use_battle_howl": 3, "kills": 0.1})
active("rapid_mend", "Nopea paraneminen", "Parantaa osan enimmäisterveydestä. Maksaa MP:tä.", C("ate", 20), 40, 16,
       {"type": "heal", "frac": 0.25}, {"use_rapid_mend": 3, "ate": 0.1})
active("shadow_veil", "Varjoharso", "Hetkeksi lähes äänetön ja nopeampi. Maksaa MP:tä.", C("unnoticed_passes", 20), 28, 12,
       {"type": "buff", "time": 10, "glow": [0.3, 0.35, 0.8], "mods": {"noise_mult_sneak": -0.5, "noise_mult_walk": -0.5, "speed_mult": 0.1}}, {"use_shadow_veil": 3, "unnoticed_passes": 0.3}, hidden=True)
active("stone_skin", "Kivinahka", "Hetkeksi vahva suoja fyysistä vahinkoa vastaan. Maksaa MP:tä.", C("damage_taken_physical", 200), 30, 10,
       {"type": "buff", "time": 9, "glow": [0.6, 0.6, 0.65], "mods": {"resist_physical": 0.35}}, {"use_stone_skin": 3, "damage_taken_physical": 0.04})

# --- yhdistelmät (tasolla 10 yhdistettävissä) ---
merge("rending_fury", "Raastava raivo", "Verenvuoto ja kriittinen voima sulautuvat tuhoisaksi.", ["bleeding_blows", "precision_strike"],
      effects={"bleed_on_heavy": 0.6, "crit_mult": 0.06, "heavy_damage_mult": 0.05}, mastery={"attacks_heavy": 0.8})
merge("vampiric_edge", "Elämänterä", "Elämänvarkaus ja terävä katse yhdessä.", ["bloodthirst", "keen_edge"],
      effects={"life_steal": 0.012, "crit_chance": 0.012, "damage_mult": 0.02}, mastery={"hits_landed": 0.4})
merge("venom_lore", "Myrkkymestaruus", "Myrkkyrauhaset ja myrkkytietous yhdessä.", ["venom_glands", "toxin_lore"],
      effects={"poison_on_hit": 0.8, "poison_duration": 0.3}, mastery={"poison_hits": 0.6})
merge("omnivore", "Kaikkiruokainen", "Raadonsyöjän vatsa ja kivimaha yhdessä: ruoka ravitsee ja kestää.", ["carrion_stomach", "stone_gut"],
      effects={"hunger_rate_mult": -0.04, "resist_physical": 0.01, "eat_heal_mult": 0.05}, mastery={"ate": 0.4})
merge("giant_hide", "Jättiläisen nahka", "Paksu kallo ja sinnikkyys yhdessä.", ["thick_skull", "hardy"],
      effects={"resist_physical": 0.012, "max_hp_add": 3, "hunger_rate_mult": -0.03}, mastery={"damage_taken_physical": 0.06})
merge("night_hunter", "Yön metsästäjä", "Pimeän kulkija ja kevyt astunta yhdessä.", ["night_stalker", "light_feet"],
      effects={"noise_mult_sneak": -0.05, "noise_mult_walk": -0.05, "night_vision": 0.04}, mastery={"sneak_seconds": 0.8})
merge("plague_howl", "Ruttohuuto", "Myrkkyhengitys ja taisteluhuuto yhdessä: myrkyllinen pilvi, joka sulattaa vastustajat.", ["venom_breath", "battle_howl"],
      active_def={"cooldown": 24, "mp": 20, "stamina": 0, "effect": {"type": "poison_burst", "radius": 6.0, "dps": 4.5, "duration": 6.0}, "scale_per_level": 0.1}, mastery={"poison_hits": 0.5})
merge("crimson_surge", "Karmiininousu", "Verenpaine ja nopea paraneminen yhdessä.", ["blood_rush", "rapid_mend"],
      active_def={"cooldown": 30, "mp": 20, "stamina": 0, "effect": {"type": "buff", "time": 12, "glow": [0.95, 0.15, 0.2], "mods": {"damage_mult": 0.3, "life_steal": 0.14, "hp_regen": 1.5}}, "scale_per_level": 0.1}, mastery={"hits_landed": 0.3})

# --- Näytös I: raskas syöminen, heitto, uni ja löydöt (outoja taitoja, joiden arvo selviää vasta myöhemmin) ---
passive("pack_back", "Kantajan selkä", "Raskaan saaliin raahaaminen on kovettanut selän: kuorma hidastaa vähemmän.", C("carried_m", 250), {"carry_relief": 0.04}, {"carried_m": 0.02})
passive("stone_arm", "Heittokäsi", "Kivet lentävät kauemmas kuin pitäisi.", C("stones_thrown", 8), {"throw_range_mult": 0.05}, {"stones_thrown": 1.5})
passive("light_sleeper", "Kevyt uni", "Uni ei enää ole täysin avutonta: hyökkäys nukkuvaan osuu vähemmän kriittisesti.", C("rests_survived", 3), {"sleep_crit_resist": 0.05}, {"rests_survived": 2}, hidden=True)
passive("ceiling_ear", "Katon kuuntelija", "Kivien putoamisen kuunteleminen on terävöittänyt aisteja pimeässä.", C("rockfalls", 1), {"night_vision": 0.03, "noise_mult_walk": -0.03}, {"rockfalls": 3}, hidden=True)
passive("curious_gut", "Utelias vatsa", "Jokainen löytö tuntuu vatsassa: palautuminen ja nälän sietokyky kasvavat.", C("discoveries", 6), {"hp_regen": 0.04, "hunger_rate_mult": -0.02}, {"discoveries": 1.0})
passive("heavy_feeder", "Raskas ruokailija", "Isojen saaliiden syöminen on opettanut hyödyntämään ne: ruoka ravitsee tehokkaammin.", C("heavy_meals", 3), {"hunger_rate_mult": -0.04, "eat_heal_mult": 0.1}, {"heavy_meals": 2.0})

added = [k for k in S if k not in d]
for k in added:
    d[k] = S[k]
open(P, "w", encoding="utf-8", newline="").write(json.dumps(d, ensure_ascii=False, indent=1).replace("\n", nl))
print("lisätty", len(added), "taitoa; yhteensä", len(d))
open("docs/taitokuvat_tarvittavat.json", "w", encoding="utf-8").write(json.dumps({k: {"name": S[k]["name"], "type": S[k]["type"]} for k in added}, ensure_ascii=False, indent=1))
