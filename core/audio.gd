class_name Audio
extends RefCounted
## Äänivalinnat alueittain (data/audio.json): tunnelmamusiikki ja askelpinta.

static func mood_for(region_id: String) -> String:
	var m: Dictionary = DataDB.audio["moods"]
	return str(m["regions"].get(region_id, m["default"]))


static func surface_for(region_id: String) -> String:
	var s: Dictionary = DataDB.audio["surfaces"]
	return str(s["regions"].get(region_id, s["default"]))
