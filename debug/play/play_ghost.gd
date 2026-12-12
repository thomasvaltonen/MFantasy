extends Node
## Developer launcher: the normal game start with ghost mode on (no enemy notices the player). Usage: godot --path . debug/play/play_ghost.tscn (windowed)
func _ready() -> void:
	GameState.ghost_mode = true
	get_tree().change_scene_to_file.call_deferred("res://debug/play/play_intro.tscn")
