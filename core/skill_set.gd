class_name SkillSet
extends RefCounted
## Omistetut taidot, osaaminen (mastery), avautuminen ja vaikutukset.

signal unlocked(id: String)
signal leveled(id: String, level: int)

var defs: Dictionary
var mastery_cfg: Dictionary
var owned: Dictionary = {}  # id -> {"level": int, "mastery": float}
var equipped: Array = []    # käytössä olevat taidot (passiivisia enintään max_passive, aktiivisia enintään max_active); järjestys = pikapalkin järjestys
signal merge_ready(id: String)
var _merge_notified: Dictionary = {}


func _init(p_defs: Dictionary, p_mastery_cfg: Dictionary) -> void:
	defs = p_defs
	mastery_cfg = p_mastery_cfg


func owns(id: String) -> bool:
	return owned.has(id)


func level(id: String) -> int:
	return int(owned[id]["level"]) if owned.has(id) else 0


func max_level(id: String) -> int:
	return int(defs[id].get("max_level", mastery_cfg["max_level"]))


## MP-taidon todellinen hinta: alkuhinta halpenee osaamistason mukana lineaarisesti tasolta 1 (koko hinta) huipputasolle (`mp_cost_min_frac` x hinta).
## Koskee kaikkia MP:tä kuluttavia taitoja, myös tutkimista (Arviointi-taito).
func mp_cost(id: String, base: float) -> float:
	var top := max_level(id)
	if top <= 1 or not owned.has(id):
		return base
	var frac := float(mastery_cfg.get("mp_cost_min_frac", 1.0))
	return base * (1.0 - (1.0 - frac) * float(level(id) - 1) / float(top - 1))


func mastery_needed(id: String) -> float:
	var l := level(id)
	var need := float(mastery_cfg["base"]) * pow(float(mastery_cfg["growth"]), maxi(l - 1, 0)) * float(defs[id].get("mastery_scale", 1.0))
	if l == 1:
		need += float(defs[id].get("mastery_first_offset", 0.0))   # vain ensimmäinen taso (esim. -10 = taso 2 kymmenen osaamispistettä aiemmin)
	return maxf(need, 1.0)


## Taidon laji: "active" (aktiivinen) tai "passive" (passiivinen ja vastustus).
func kind_of(id: String) -> String:
	return "active" if defs[id].has("active") else "passive"


## Aloitustaidot (start) ovat aina käytössä eivätkä vie paikkaa.
func is_permanent(id: String) -> bool:
	return bool(defs[id].get("start", false))


func slot_limit(kind: String) -> int:
	return int(mastery_cfg.get("max_active", 4)) if kind == "active" else int(mastery_cfg.get("max_passive", 10))


func slots_used(kind: String) -> int:
	var n := 0
	for id in equipped:
		if owned.has(id) and kind_of(id) == kind:
			n += 1
	return n


func is_equipped(id: String) -> bool:
	return owned.has(id) and (is_permanent(id) or id in equipped)


func can_equip(id: String) -> bool:
	return owned.has(id) and not is_permanent(id) and not id in equipped and slots_used(kind_of(id)) < slot_limit(kind_of(id))


func equip(id: String) -> bool:
	if not can_equip(id):
		return false
	equipped.append(id)
	return true


func unequip(id: String) -> bool:
	if not id in equipped:
		return false
	equipped.erase(id)
	return true


func grant(id: String, silent: bool = false) -> bool:
	if owned.has(id) or not defs.has(id):
		return false
	owned[id] = {"level": 1, "mastery": 0.0}
	equip(id)   # uusi taito otetaan automaattisesti käyttöön, jos paikkoja on vapaana
	if not silent:
		unlocked.emit(id)
	return true


func add_mastery(id: String, amount: float) -> void:
	if not owned.has(id) or level(id) >= max_level(id):
		return
	owned[id]["mastery"] += amount * maxf(0.2, 1.0 + modifier("mastery_gain_mult"))
	while level(id) < max_level(id) and owned[id]["mastery"] >= mastery_needed(id):
		owned[id]["mastery"] -= mastery_needed(id)
		owned[id]["level"] += 1
		leveled.emit(id, level(id))
	if level(id) >= max_level(id):
		owned[id]["mastery"] = 0.0


## Laskuri kasvoi: kerrytä osaamista omistetuille taidoille ja tarkista avautuvat.
func on_counter(counter: String, delta: float, ctx: Dictionary) -> void:
	for id in owned.keys():
		var rate: float = float(defs[id].get("mastery", {}).get(counter, 0.0))
		if rate > 0.0:
			add_mastery(id, rate * delta)
	check_unlocks(ctx)
	check_merges()


func check_unlocks(ctx: Dictionary) -> void:
	for id in defs:
		if owned.has(id) or _consumed(id):
			continue
		var u: Variant = defs[id].get("unlock")
		if u is Dictionary and Conditions.evaluate(u, ctx):
			grant(id)


## Passiivisten vaikutusten summa: arvo per taso * taso.
func modifier(key: String) -> float:
	var total := 0.0
	for id in owned:
		if not is_equipped(id):
			continue   # vain käytössä olevat taidot vaikuttavat
		var eff: Dictionary = defs[id].get("effects", {})
		if eff.has(key):
			total += float(eff[key]) * level(id)
	return total


func active_ids() -> Array:
	var out := []
	for id in equipped:
		if owned.has(id) and defs[id].has("active"):
			out.append(id)
	return out


func buyable(ctx: Dictionary) -> Array:
	var out := []
	for id in defs:
		if owned.has(id):
			continue
		var b: Variant = defs[id].get("buy")
		if b is Dictionary and Conditions.evaluate(b.get("when", {}), ctx):
			out.append(id)
	return out


## Kaikki osaaminen, jonka taito on kerryttänyt (nykyiset tasot + kesken oleva).
func total_mastery(id: String) -> float:
	if not owned.has(id):
		return 0.0
	var total := float(owned[id]["mastery"])
	var scale := float(defs[id].get("mastery_scale", 1.0))
	for l in range(1, level(id)):
		total += float(mastery_cfg["base"]) * pow(float(mastery_cfg["growth"]), l - 1) * scale
		if l == 1:
			total += float(defs[id].get("mastery_first_offset", 0.0))
	return total


## Yhdistyvät taidot: kun kaikki lähdetaidot ovat vaadittavalla tasolla, ne korvautuvat uudella taidolla.
signal merged(id: String, sources: Array)


## Yhdistettävissä olevat taidot: kaikki lähdetaidot ovat vaadittavalla tasolla (yleensä 10). Yhdistäminen on pelaajan valinta (merge()).
func merge_options() -> Array:
	var out := []
	for id in defs:
		if owned.has(id):
			continue
		var m: Variant = defs[id].get("merge")
		if not (m is Dictionary):
			continue
		var ok := true
		for src in m["from"]:
			if level(src) < int(m["level"]):
				ok = false
				break
		if ok:
			out.append(id)
	return out


## Ilmoittaa (kerran), kun jokin yhdistäminen on tullut mahdolliseksi.
func check_merges() -> void:
	for id in merge_options():
		if not _merge_notified.has(id):
			_merge_notified[id] = true
			merge_ready.emit(id)


## Yhdistää lähdetaidot uudeksi taidoksi: lähteet korvautuvat, uusi taito otetaan käyttöön vapautuneeseen paikkaan.
func merge(id: String) -> bool:
	if not id in merge_options():
		return false
	var m: Dictionary = defs[id]["merge"]
	for src in m["from"]:
		owned.erase(src)
		equipped.erase(src)
	owned[id] = {"level": clampi(int(m.get("start_level", 1)), 1, max_level(id)), "mastery": 0.0}
	equip(id)
	merged.emit(id, m["from"])
	unlocked.emit(id)
	return true


## Onko taito sulautunut omistettuun yhdistettyyn taitoon (ei avaudu uudelleen).
func _consumed(id: String) -> bool:
	for oid in owned:
		var m: Variant = defs[oid].get("merge")
		if m is Dictionary and id in m["from"]:
			return true
	return false
