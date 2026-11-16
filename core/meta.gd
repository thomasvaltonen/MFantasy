class_name Meta
extends RefCounted
## Roguelite-muistot: kuoleman jälkeen jäävät talteen avatut evoluutiohaarat (harmaina) ja pieni osa taitojen osaamisesta.
## Tiedosto: user://meta.json. Kaikki muu etenemisestä nollautuu.

const PATH := "user://meta.json"
static var _cache: Dictionary = {}
static var path_override := ""


static func _path() -> String:
	return path_override if path_override != "" else PATH


static func data() -> Dictionary:
	if _cache.is_empty():
		_cache = _load()
	return _cache


static func _blank() -> Dictionary:
	return {"runs": 0, "deaths": 0, "wins": 0, "best_depth": 0, "forms": {}, "mastery": {}}


static func _load() -> Dictionary:
	var d := _blank()
	if FileAccess.file_exists(_path()):
		var f := FileAccess.open(_path(), FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			for k in d:
				if parsed.has(k):
					d[k] = parsed[k]
	return d


static func save() -> void:
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data(), "  "))


static func reset_cache() -> void:
	_cache = {}


static func remembered_forms() -> Dictionary:
	return data()["forms"]


## Kierros päättyi: tallenna avatut haarat ja osa osaamisesta.
static func record_run_end(run: RunState, depth: int, victory: bool) -> void:
	var d := data()
	d["runs"] = int(d["runs"]) + 1
	if victory:
		d["wins"] = int(d["wins"]) + 1
	else:
		d["deaths"] = int(d["deaths"]) + 1
	d["best_depth"] = maxi(int(d["best_depth"]), depth)
	for id in run.seen_forms:
		d["forms"][id] = true
	var carry := float(run.balance.get("meta", {}).get("mastery_carry", 0.15))
	for id in run.skills.owned:
		if run.defs[id].get("form_skill", false) or run.defs[id].get("boon", false):
			continue
		var carried := run.skills.total_mastery(id) * carry
		d["mastery"][id] = maxf(float(d["mastery"].get(id, 0.0)), carried)
	save()


## Uuden kierroksen alussa: muistetut taidot saavat osaamista.
static func apply_to_run(run: RunState) -> void:
	for id in data()["mastery"]:
		if not run.defs.has(id):
			continue
		var m := float(data()["mastery"][id])
		if m <= 0.0:
			continue
		if not run.skills.owns(id):
			run.skills.grant(id, true)
		run.skills.add_mastery(id, m)
	run.seen_forms = {}
