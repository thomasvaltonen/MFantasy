class_name NameAltar
extends Node3D
## E on the sanctuary's name altar (world/city/trial_shadow.gd).

const inspect_kind := "name_altar"

var trial: TrialShadow
var reach := 2.4


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")


func prompt() -> String:
	if trial == null or HeirTrials.passed("shadow"):
		return ""
	return "[E] Lay a hand on the name altar"


func interact(_player: Node) -> void:
	if trial != null:
		trial.touch_altar()


func appraise_lines(level: int) -> Array:
	var l: Array = ["The name altar"]
	if level >= 2:
		l.append("Names were spoken over it, quietly. A pale mark is set in its top, worn by hands.")
	if level >= 3:
		l.append("The mark wakes for one who came from the door unheard, and goes dark at any sound from the floor.")
	return l
