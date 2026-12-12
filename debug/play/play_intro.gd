extends Node
## Kehittäjäkäynnistin: uusi maailma ja intro pelattavana (ikkunallinen, ei mittausta): godot --path . debug/play/play_intro.tscn
func _ready() -> void:
	GameState.new_world(int(Time.get_unix_time_from_system()) % 100000)
	GameState.intro_pending = true
	GameState.autosave_enabled = false
	add_child(load("res://world/world.tscn").instantiate())
