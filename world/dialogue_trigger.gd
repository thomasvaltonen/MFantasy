class_name DialogueTrigger
extends Node3D
## Makes a figure talkable: press E close to it. Add as a child of the figure (PropHolder etc.). The HUD opens the dialogue panel.

var dialogue_id := ""
var speaker := ""
var reach := 2.6


func _ready() -> void:
	add_to_group("interactables")


func prompt() -> String:
	return "[E] Talk: %s" % speaker if Dialogue.exists(dialogue_id) else ""


func interact(_player: Node) -> void:
	if Dialogue.exists(dialogue_id):
		Events.dialogue_requested.emit(dialogue_id, speaker)
