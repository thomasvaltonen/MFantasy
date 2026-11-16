extends Node
## Lataa ja validoi data/-kansion JSON-tiedostot.

var balance: Dictionary = {}
var monsters: Dictionary = {}
var skills: Dictionary = {}
var models: Dictionary = {}
var forms: Dictionary = {}
var items: Dictionary = {}
var zones: Dictionary = {}
var errors: Array[String] = []

const MONSTER_KEYS := ["model", "radius", "height", "name", "max_hp", "poise", "xp", "aggressive", "flee_hp_frac", "walk_speed", "chase_speed", "sight_range", "close_range", "fov_deg", "lose_range", "lose_time", "chase_time", "search_time", "attack_range", "telegraph_time", "strike_time", "strike_speed", "recover_time", "damage", "knockback", "color", "scale", "appraise_weakness", "appraise_secret"]
const ATTACK_KEYS := ["cost", "damage", "windup", "recovery", "range", "half_arc_deg", "lunge_speed", "knockback", "assist_range", "hitstop", "shake"]
const LIGHT_KEYS := ["combo_len", "combo_window", "finisher_damage_mult", "finisher_knockback_mult", "finisher_windup", "finisher_recovery", "finisher_range_bonus", "finisher_shake"]
const HEAVY_KEYS := ["armor_windup", "armor_knockback_mult", "ring_radius"]
const PLAYER_KEYS := ["form_name", "mp_regen", "stamina_regen", "stamina_regen_delay", "walk_speed", "run_speed", "sneak_speed", "accel", "turn_speed", "sprint_cost_per_s", "dodge_cost", "dodge_speed", "dodge_time", "dodge_iframes", "stagger_time", "light", "heavy"]
const ACTIVE_EFFECTS := ["burst", "lunge", "buff"]


func _ready() -> void:
	balance = _load_json("res://data/balance.json")
	monsters = _load_json("res://data/monsters.json")
	skills = _load_json("res://data/skills.json")
	models = _load_json("res://data/models.json")
	forms = _load_json("res://data/evolutions.json")
	items = _load_json("res://data/items.json")
	zones = _load_json("res://data/zones.json")
	_validate()
	_validate_forms()
	_validate_items()
	_validate_zones()
	for e in errors:
		push_error(e)


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		errors.append("DataDB: tiedostoa ei voi avata: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		errors.append("DataDB: virheellinen JSON: " + path)
		return {}
	return parsed


func _validate() -> void:
	_require(balance, ["player", "noise", "stats", "combat", "progression", "mastery", "spawner", "world"], "balance")
	if balance.has("player"):
		_require(balance["player"], PLAYER_KEYS, "balance.player")
		for k in ["light", "heavy"]:
			if balance["player"].has(k):
				_require(balance["player"][k], ATTACK_KEYS, "balance.player." + k)
				_require(balance["player"][k], LIGHT_KEYS if k == "light" else HEAVY_KEYS, "balance.player." + k)
	if balance.has("stats"):
		_require(balance["stats"], ["attack", "defense", "speed", "magic", "max_hp", "max_stamina", "max_mp"], "balance.stats")
		for s in balance["stats"]:
			_require(balance["stats"][s], ["base", "growth"], "balance.stats." + s)
	if balance.has("progression"):
		_require(balance["progression"], ["xp_base", "xp_growth", "level_cap", "skill_points_per_level", "heal_fraction", "discovery_xp"], "balance.progression")
	if balance.has("mastery"):
		_require(balance["mastery"], ["base", "growth", "max_level"], "balance.mastery")
	if balance.has("combat"):
		_require(balance["combat"], ["base_attack", "base_defense", "base_speed", "attack_stat_scale", "defense_stat_scale", "speed_stat_scale", "sneak_attack_mult", "sneak_behind_dot", "low_hp_frac", "min_damage_taken_mult"], "balance.combat")
	if balance.has("world"):
		_require(balance["world"], ["grid", "cell", "rooms", "room_radius_min", "room_radius_max", "corridor_width", "room_gap", "wall_height", "torch_spacing", "max_torches", "lights", "base_ambient", "ambient_color", "saturation", "vision_light", "lava", "props", "vision_floor"], "balance.world")
	if balance.has("spawner"):
		_require(balance["spawner"], ["rooms", "respawn_s", "max_alive", "min_player_dist", "respawn_types"], "balance.spawner")
		for room_list in balance["spawner"].get("rooms", []):
			for pair in room_list:
				if not monsters.has(pair[0]):
					errors.append("balance.spawner: tuntematon vihollinen '%s'" % pair[0])
		for t in balance["spawner"].get("respawn_types", []):
			if not monsters.has(t):
				errors.append("balance.spawner: tuntematon vihollinen '%s'" % t)
	for id in monsters:
		_require(monsters[id], MONSTER_KEYS, "monsters." + id)
		if monsters[id].has("model") and not models.has(monsters[id]["model"]):
			errors.append("monsters.%s: tuntematon malli '%s'" % [id, monsters[id]["model"]])
	for id in skills:
		_validate_skill(id, skills[id])


func _validate_skill(id: String, s: Dictionary) -> void:
	var ctx := "skills." + id
	_require(s, ["name", "type", "desc"], ctx)
	if s.get("type", "") not in ["active", "passive", "resistance"]:
		errors.append("%s: tuntematon type" % ctx)
	if not (s.has("start") or s.has("unlock") or s.has("buy") or s.has("merge") or s.get("form_skill", false)):
		errors.append("%s: taidolla ei ole avaustapaa (start/unlock/buy)" % ctx)
	if s.has("merge"):
		_require(s["merge"], ["from", "level"], ctx + ".merge")
		for src in s["merge"].get("from", []):
			if not skills.has(src):
				errors.append("%s: yhdistyvä lähdetaito '%s' puuttuu" % [ctx, src])
	if s.has("unlock"):
		errors.append_array(Conditions.validate(s["unlock"], ctx + ".unlock"))
	if s.has("buy"):
		_require(s["buy"], ["cost", "when"], ctx + ".buy")
		if s["buy"].has("when"):
			errors.append_array(Conditions.validate(s["buy"]["when"], ctx + ".buy.when"))
	if s["type"] == "active":
		if not s.has("active"):
			errors.append("%s: aktiiviselta puuttuu 'active'" % ctx)
		else:
			_require(s["active"], ["cooldown", "mp", "stamina", "effect", "scale_per_level"], ctx + ".active")
			var eff: Dictionary = s["active"].get("effect", {})
			if eff.get("type", "") not in ACTIVE_EFFECTS:
				errors.append("%s: tuntematon aktiivinen efekti" % ctx)


func _require(d: Dictionary, keys: Array, ctx: String) -> void:
	for k in keys:
		if not d.has(k):
			errors.append("DataDB: puuttuva kenttä '%s' kohdassa %s" % [k, ctx])


func _validate_forms() -> void:
	if not forms.has("goblin_weak"):
		errors.append("evolutions: lähtömuoto 'goblin_weak' puuttuu")
	for id in forms:
		var f: Dictionary = forms[id]
		_require(f, ["name", "tier", "level_cap", "from", "desc", "appearance"], "evolutions." + id)
		for p in f.get("from", []):
			if not forms.has(p):
				errors.append("evolutions.%s: tuntematon lähtömuoto '%s'" % [id, p])
		if int(f.get("tier", 0)) > 0:
			if not f.has("conditions"):
				errors.append("evolutions.%s: ehdot puuttuvat" % id)
			else:
				errors.append_array(Conditions.validate(f["conditions"], "evolutions.%s.conditions" % id))
			_require(f, ["bonus", "growth", "skills"], "evolutions." + id)
		for sid in f.get("skills", []):
			if not skills.has(sid):
				errors.append("evolutions.%s: tuntematon taito '%s'" % [id, sid])
		for k in f.get("bonus", {}):
			if not balance.get("stats", {}).has(k):
				errors.append("evolutions.%s: tuntematon stat '%s'" % [id, k])
		var ap: Dictionary = f.get("appearance", {})
		_require(ap, ["scale", "tint", "parts"], "evolutions.%s.appearance" % id)


func _validate_items() -> void:
	for id in items:
		_require(items[id], ["name", "hunger", "heal", "shape", "eat_time"], "items." + id)
	for id in monsters:
		for d in monsters[id].get("drops", []):
			if not items.has(d["item"]):
				errors.append("monsters.%s: tuntematon pudotus '%s'" % [id, d["item"]])


func _validate_zones() -> void:
	if not zones.has("order") or not zones.has("zones"):
		errors.append("zones: 'order' tai 'zones' puuttuu")
		return
	for zid in zones["order"]:
		if not zones["zones"].has(zid):
			errors.append("zones: järjestyksessä tuntematon alue '%s'" % zid)
			continue
		var z: Dictionary = zones["zones"][zid]
		_require(z, ["name", "floors", "boss", "theme", "monsters", "elites", "per_room", "items"], "zones." + zid)
		if not monsters.has(z.get("boss", "")):
			errors.append("zones.%s: tuntematon pomo '%s'" % [zid, z.get("boss", "")])
		elif not monsters[z["boss"]].has("boss"):
			errors.append("zones.%s: '%s' ei ole pomo (boss-kenttä puuttuu)" % [zid, z["boss"]])
		if int(z.get("floors", 0)) < 1:
			errors.append("zones.%s: kerroksia pitää olla vähintään 1" % zid)
		for m in z.get("monsters", []) + z.get("elites", []):
			if not monsters.has(m["type"]):
				errors.append("zones.%s: tuntematon vihollinen '%s'" % [zid, m["type"]])
		for iid in z.get("items", {}):
			if not items.has(iid):
				errors.append("zones.%s: tuntematon esine '%s'" % [zid, iid])
		_require(z.get("theme", {}), ["tint", "ambient_color", "fog", "lava", "setpiece"], "zones.%s.theme" % zid)


## Syvyys (0 = ensimmäinen kerros) -> {zone_id, floor (alueen sisällä), boss (bool), depth, total}.
func zone_info(depth: int) -> Dictionary:
	var cursor := 0
	for zid in zones["order"]:
		var n := int(zones["zones"][zid]["floors"])
		if depth < cursor + n:
			return {"zone": zid, "floor": depth - cursor, "boss": false, "depth": depth}
		if depth == cursor + n:
			return {"zone": zid, "floor": n, "boss": true, "depth": depth}
		cursor += n + 1
	return {"zone": zones["order"][-1], "floor": 0, "boss": true, "depth": depth}


func depth_count() -> int:
	var n := 0
	for zid in zones["order"]:
		n += int(zones["zones"][zid]["floors"]) + 1
	return n


func is_last_depth(depth: int) -> bool:
	return depth >= depth_count() - 1
