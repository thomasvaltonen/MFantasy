extends Node
## Kehittäjätyökalu: kuva evoluutioruudusta (puun ikonit). Käyttö: godot --path . debug/shots/evo_tree_shot.tscn -- <kuva.png> [muoto]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1600, 900)
	var a := OS.get_cmdline_user_args()
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var run := GameState.run
	if a.size() > 1:
		run.form_id = a[1]
	run.progression.xp = 1.0e9
	run.progression.level = run.progression.level_cap()
	for key in ["attacks_heavy", "sneak_attacks", "ate_glow_mushroom"]:
		run.counters[key] = 30
	w.hud._set_evo(true)
	await get_tree().create_timer(1.5).timeout
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
