class_name Settings
extends RefCounted
## Pelaajan asetukset (äänet, hiiren herkkyys). Tallennus: user://settings.json.

const PATH := "user://settings.json"
const DEFAULTS := {"master": 0.8, "sfx": 0.9, "ambient": 0.6, "mouse_sens": 1.0}
static var _data: Dictionary = {}
static var path_override := ""


static func _path() -> String:
	return path_override if path_override != "" else PATH


static func get_value(key: String) -> float:
	if _data.is_empty():
		_load()
	return float(_data.get(key, DEFAULTS[key]))


static func set_value(key: String, v: float) -> void:
	if _data.is_empty():
		_load()
	_data[key] = clampf(v, 0.0, 2.0 if key == "mouse_sens" else 1.0)
	_save()
	apply()


static func _load() -> void:
	_data = DEFAULTS.duplicate()
	if FileAccess.file_exists(_path()):
		var f := FileAccess.open(_path(), FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			for k in DEFAULTS:
				if parsed.has(k):
					_data[k] = float(parsed[k])


static func _save() -> void:
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_data, "  "))


static func reset_cache() -> void:
	_data = {}


## Päivittää äänikanavien voimakkuudet.
static func apply() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(get_value("master"), 0.0001)))
