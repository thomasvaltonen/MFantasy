class_name Settings
extends RefCounted
## Pelaajan asetukset (äänet, hiiren herkkyys). Tallennus: user://settings.json.

const PATH := "user://settings.json"
const DEFAULTS := {"master": 0.8, "sfx": 0.9, "ambient": 0.6, "mouse_sens": 1.0, "invert_mouse_y": 0.0, "camera_shake": 1.0, "sound_captions": 0.0, "larger_notice_text": 0.0, "fullscreen": 1.0}
const SLIDER_OPTIONS := [
	["master", "Volume"],
	["sfx", "Effects"],
	["ambient", "Ambience"],
	["mouse_sens", "Mouse sensitivity"],
	["camera_shake", "Camera shake"],
]
const TOGGLE_OPTIONS := [
	["invert_mouse_y", "Invert vertical look"],
	["fullscreen", "Fullscreen (F11)"],
	["sound_captions", "Sound captions"],
	["larger_notice_text", "Larger gameplay notices"],
]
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
	if key == "larger_notice_text":
		Events.notice_text_size_changed.emit()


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


## Koko näytön tila päälle tai pois (F11 ja asetukset). Ei vaikuta ilman ikkunaa (testit, headless).
static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if get_value("fullscreen") >= 0.5 else DisplayServer.WINDOW_MODE_WINDOWED)


static func toggle_fullscreen() -> void:
	set_value("fullscreen", 0.0 if get_value("fullscreen") >= 0.5 else 1.0)


## Päivittää äänikanavien voimakkuudet ja ikkunatilan.
static func apply() -> void:
	apply_window()
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(get_value("master"), 0.0001)))
