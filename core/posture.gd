class_name Posture
extends RefCounted
## Asentokerroksen arvot datasta: muodoille ja vihollislajeille. Ei solmuriippuvuuksia.

const KEYS := ["hunch", "lean", "twist", "pelvis_tilt", "pelvis_pitch", "head_pitch", "head_tilt", "head_yaw"]


static func cfg() -> Dictionary:
	return DataDB.posture


static func _merge(src: Dictionary) -> Dictionary:
	var out: Dictionary = (cfg()["default"] as Dictionary).duplicate()
	for k in src:
		if k in KEYS:
			out[k] = float(src[k])
	return out


static func for_form(form_id: String) -> Dictionary:
	return _merge(cfg()["forms"].get(form_id, {}))


static func for_monster(monster_id: String) -> Dictionary:
	return _merge(cfg()["monsters"].get(monster_id, {}))


static func bone_preset(name: String) -> Dictionary:
	return cfg()["bones"][name]
