class_name RuneStone
extends Node3D
## E on one rune stone of the Third Ruler's trial (world/city/trial_lore.gd).

var trial: TrialLore
var glyph := ""
var reach := 1.8


func _ready() -> void:
	add_to_group("interactables")


func prompt() -> String:
	if trial == null or trial.is_down(glyph):
		return ""
	return "[E] Press: " + str(TrialLore.NAMES[glyph]).to_lower()


func interact(_player: Node) -> void:
	if trial != null:
		trial.press(glyph)
