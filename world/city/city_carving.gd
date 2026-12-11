class_name CityCarving
extends Node3D
## One readable carving of the dwarf city: appraising it tells a piece of the history (world/city/dwarf_city.gd HISTORY).

var entry: Array = []   # [id, title, what is seen, what a trained eye adds]


func _ready() -> void:
	add_to_group("inspectables")


var inspect_kind: String:
	get:
		return "carving_" + str(entry[0])


func appraise_lines(level: int) -> Array:
	var lines: Array = [str(entry[1]), str(entry[2])]
	if level >= 3 or entry.size() > 4:
		lines.append(str(entry[3]))
	return lines
