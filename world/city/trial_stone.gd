class_name TrialStone
extends Node3D
## What appraising a proving stone or a rune stone tells (world/city/trial_strength.gd, trial_lore.gd).

const inspect_kind := "heir_trial"

var trial: Node
var index := 0
var lines: Array = []


func _ready() -> void:
	add_to_group("inspectables")


func appraise_lines(level: int) -> Array:
	if not lines.is_empty():
		var out: Array = [lines[0]]
		for k in range(1, lines.size()):
			if level >= k + 1:
				out.append(lines[k])
		return out
	var l: Array = ["Proving stone"]
	if level >= 2:
		l.append("Scarred all over, and every scar deep: no one here was tested with light blows.")
	if level >= 3:
		l.append("Three of them, three seals over the vault door. The one over the workshop is a hammer.")
	return l
