class_name Madness
extends RefCounted
## Hulluus järjestelmänä (docs/plans/world/suunnitelma_torni.md kohta 6, 6.12.2026). Yleinen ja datan ohjaama: lajilla on `madness` (data/monsters.json),
## kulkijalla voi olla kerroin `madness` (data/spaces.json: selkeys kerroksittain, 0 = ei kohtauksia). Tässä vain puhdas logiikka (testattava
## ilman maailmaa, tests/fast/test_madness.gd); Enemy kutsuu näitä ja toteuttaa liikkeen.
##
## cfg: { interval_s: [min, max], chance, kinds: {frenzy: {weight, dur: [a, b]}, freeze: {...}, wail: {...}},
##        freeze_sense, frenzy_hit_r, frenzy_damage_mult, wail_radius, wail_lines: [...], wail_line_chance, hesitate_s: [a, b] }


static func of(monster_id: String) -> Dictionary:
	if not DataDB.monsters.has(monster_id):
		return {}
	return DataDB.monsters[monster_id].get("madness", {})


## Seuraavan kohtauksen odotusaika (s).
static func next_wait(cfg: Dictionary, rng: RandomNumberGenerator) -> float:
	var iv: Array = cfg.get("interval_s", [20.0, 40.0])
	return rng.randf_range(float(iv[0]), float(iv[1]))


## Arpoo kohtauksen ("" = ei kohtausta tällä kertaa). mult: kulkijan selkeyskerroin (0 = ei koskaan).
static func pick(cfg: Dictionary, rng: RandomNumberGenerator, mult: float = 1.0) -> String:
	var kinds: Dictionary = cfg.get("kinds", {})
	if kinds.is_empty() or mult <= 0.0:
		return ""
	if rng.randf() >= clampf(float(cfg.get("chance", 0.5)) * mult, 0.0, 1.0):
		return ""
	var total := 0.0
	for k in kinds:
		total += float(kinds[k].get("weight", 1.0))
	var roll := rng.randf() * total
	for k in kinds:
		roll -= float(kinds[k].get("weight", 1.0))
		if roll <= 0.0:
			return str(k)
	return str(kinds.keys()[-1])


static func duration(cfg: Dictionary, kind: String, rng: RandomNumberGenerator) -> float:
	var d: Array = cfg.get("kinds", {}).get(kind, {}).get("dur", [2.0, 4.0])
	return rng.randf_range(float(d[0]), float(d[1]))


## Aistien kerroin kohtauksen aikana: mutiseva (freeze) näkee ja kuulee huonosti (hiiviskelyn ikkuna).
static func sense_mult(cfg: Dictionary, kind: String) -> float:
	return float(cfg.get("freeze_sense", 0.35)) if kind == "freeze" else 1.0


## Saako kohtauksessa oleva lyödä omaa lajiaan / ryhmittymäänsä: vain raivokohtauksessa.
static func hurts_kin(kind: String) -> bool:
	return kind == "frenzy"


## Epäröinti pelaajan ensinäkemällä (tunnistaa värin): kesto tai 0, jos yksilö on jo epäröinyt kerran.
static func hesitation(cfg: Dictionary, already: bool, rng: RandomNumberGenerator) -> float:
	if already or not cfg.has("hesitate_s"):
		return 0.0
	var h: Array = cfg["hesitate_s"]
	return rng.randf_range(float(h[0]), float(h[1]))

