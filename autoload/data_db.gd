extends Node
## Lataa ja validoi data/-kansion JSON-tiedostot.

var balance: Dictionary = {}
var monsters: Dictionary = {}


func _ready() -> void:
	balance = _load_json("res://data/balance.json")
	monsters = _load_json("res://data/monsters.json")
	_validate()


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("DataDB: tiedostoa ei voi avata: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("DataDB: virheellinen JSON: " + path)
		return {}
	return parsed


func _validate() -> void:
	_require(balance, ["player", "noise"], "balance")
	if balance.has("player"):
		_require(balance["player"], ["max_hp", "max_stamina", "stamina_regen", "stamina_regen_delay", "walk_speed", "run_speed", "sneak_speed", "accel", "turn_speed", "sprint_cost_per_s", "dodge_cost", "dodge_speed", "dodge_time", "dodge_iframes", "stagger_time", "light", "heavy"], "balance.player")
		for k in ["light", "heavy"]:
			if balance["player"].has(k):
				_require(balance["player"][k], ["cost", "damage", "windup", "recovery", "range", "half_arc_deg", "lunge_speed", "knockback", "assist_range", "hitstop", "shake"], "balance.player." + k)
	for id in monsters:
		_require(monsters[id], ["name", "max_hp", "poise", "walk_speed", "chase_speed", "sight_range", "close_range", "fov_deg", "lose_range", "lose_time", "attack_range", "telegraph_time", "strike_time", "strike_speed", "recover_time", "damage", "knockback", "color", "scale"], "monsters." + id)


func _require(d: Dictionary, keys: Array, ctx: String) -> void:
	for k in keys:
		if not d.has(k):
			push_error("DataDB: puuttuva kenttä '%s' kohdassa %s" % [k, ctx])
