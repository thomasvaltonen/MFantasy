class_name Save
extends RefCounted
## Tallennus: kierroksen tila JSONina. Vaikeasti rikkoutuva: versionumero + validointi lataukselle.

const PATH := "user://save.json"
const VERSION := 1


static func serialize(run: RunState, seed_value: int, extra: Dictionary = {}) -> Dictionary:
	var owned := {}
	for id in run.skills.owned:
		owned[id] = {"level": run.skills.owned[id]["level"], "mastery": run.skills.owned[id]["mastery"]}
	return {
		"version": VERSION,
		"seed": seed_value,
		"form": run.form_id,
		"form_history": run.form_history,
		"level": run.progression.level,
		"xp": run.progression.xp,
		"skill_points": run.progression.skill_points,
		"stat_table": run.stat_table,
		"skills": owned,
		"equipped": run.skills.equipped.duplicate(),
		"sight_slot": true,
		"seen_skills": run.skills.seen.keys(),
		"learning": run.learning.duplicate(),
		"counters": run.counters,
		"discovered": run.discovered,
		"hunger": run.hunger,
		"pouch": run.pouch,
		"equipment": run.equipment.serialize(),
		"extra": extra,
	}


## Pelistä poistetut taidot: vanhan tallennuksen omistama poistettu taito ohitetaan (tallennetta ei hylätä).
const REMOVED_SKILLS := ["quick_learner", "ceiling_ear", "boon_iron", "boon_edge", "boon_swift", "boon_breath", "boon_pale", "boon_hide", "boon_well", "inner_spark", "spider_silk_step", "golem_breaker", "patient_hunter", "deep_breath", "escape_artist", "adrenaline", "lizard_hunter", "spider_hunter", "goblin_hunter", "nest_breaker", "reckless", "drake_slayer", "thick_skull", "giant_hide", "stone_gut", "omnivore", "hardy", "frenzy"]


## Removed forms: an old save continues in the closest remaining form.
const FORM_REPLACED := {"goblin_delver": "goblin_brute", "goblin_scaled": "goblin_brute", "goblin_crested": "goblin_crusher",
	"goblin_drakeblood": "goblin_warchief", "goblin_ancient": "goblin_titan"}


static func form_of(id: Variant) -> String:
	return str(FORM_REPLACED.get(str(id), str(id)))


## Palauttaa virheilmoituksen tai tyhjän, jos tallenne kelpaa.
static func validate(data: Dictionary, run_forms: Dictionary, skill_defs: Dictionary) -> String:
	for k in ["version", "seed", "form", "level", "xp", "skill_points", "stat_table", "skills", "counters", "hunger"]:
		if not data.has(k):
			return "puuttuva kenttä: " + k
	if int(data["version"]) != VERSION:
		return "väärä versio"
	for k in ["stat_table", "skills", "counters"]:   # a parseable but damaged save must be refused here, not crash in restore()
		if not (data[k] is Dictionary):
			return "väärä tyyppi: " + k
	for k in ["discovered", "learning", "pouch", "equipment", "extra"]:
		if data.has(k) and not (data[k] is Dictionary):
			return "väärä tyyppi: " + k
	for k in ["form_history", "equipped", "seen_skills"]:
		if data.has(k) and not (data[k] is Array):
			return "väärä tyyppi: " + k
	for id in data["skills"]:
		var sk: Variant = data["skills"][id]
		if not (sk is Dictionary and sk.has("level") and sk.has("mastery")):
			return "rikkinäinen taito: " + str(id)
	if not run_forms.has(form_of(data["form"])):
		return "tuntematon muoto: " + str(data["form"])
	for id in data["skills"]:
		if not skill_defs.has(id) and not id in REMOVED_SKILLS:
			return "tuntematon taito: " + str(id)
	return ""


static func restore(run: RunState, data: Dictionary) -> void:
	run.form_id = form_of(data["form"])
	run.form_history = (data.get("form_history", [data["form"]]) as Array).map(form_of)
	run.progression.level = int(data["level"])
	run.progression.xp = float(data["xp"])
	run.progression.skill_points = int(data["skill_points"])
	if (data["skills"] as Dictionary).has("frenzy"):
		run.progression.skill_points += 5   # the only bought skill is gone: refund its price
	run.progression.cap_override = int(run.forms[run.form_id]["level_cap"])
	run.progression.tier = int(run.forms[run.form_id]["tier"])
	run.stat_table = (data["stat_table"] as Dictionary).duplicate(true)
	run.skills.owned.clear()
	run.skills.equipped.clear()
	for id in data["skills"]:
		if id in REMOVED_SKILLS:
			continue
		run.skills.owned[id] = {"level": int(data["skills"][id]["level"]), "mastery": float(data["skills"][id]["mastery"])}
	run.learning = (data.get("learning", {}) as Dictionary).duplicate()
	run.skills.seen.clear()
	for id in data.get("seen_skills", run.skills.owned.keys()):   # older save: nothing counts as new
		run.skills.seen[str(id)] = true
	if data.has("equipped"):
		for id in data["equipped"]:
			if run.skills.owned.has(id):
				run.skills.equipped.append(str(id))
		if not data.has("sight_slot") and run.skills.owns("predator_sight"):
			run.skills.equip("predator_sight")   # it was an always-on passive; now it takes an active slot
	else:
		for id in run.skills.owned:
			run.skills.equip(id)   # vanha tallennus: kaikki otetaan käyttöön paikkarajoihin asti
	for form in run.form_history:
		for id in run.forms.get(form, {}).get("skills", []):
			if run.defs.get(id, {}).get("retroactive_form_grant", false):
				run.skills.grant(id, true)
	run.counters = (data["counters"] as Dictionary).duplicate(true)
	run.discovered = (data.get("discovered", {}) as Dictionary).duplicate(true)
	run.hunger = float(data["hunger"])
	run.pouch = (data.get("pouch", {}) as Dictionary).duplicate()
	run.equipment.restore(data.get("equipment", {}))
	run.changed.emit()


static var path_override := ""


static func _p(path: String) -> String:
	if path != "":
		return path
	return path_override if path_override != "" else PATH


static func write(data: Dictionary, p_path: String = "") -> bool:
	return SafeFile.write_json(_p(p_path), data, "  ")


static func read(p_path: String = "") -> Dictionary:
	return SafeFile.read_json_dict(_p(p_path))   # a broken file falls back to the previous good save


static func delete(p_path: String = "") -> void:
	SafeFile.delete(_p(p_path))
