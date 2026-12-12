extends Node
## Kehittäjätyökalu: kuva Tab-valikosta. Käyttö: godot --path . debug/shots/menu_shot.tscn -- <kuva> <välilehti: inv|skills|settings>

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var run := GameState.run
	for id in ["helm_crest", "cloak_dusk", "gauntlet_iron", "charm_spark", "club_knob", "boots_runner"]:
		run.equipment.add_item(id)
	for id in ["helm_crest", "cloak_dusk", "gauntlet_iron"]:
		run.equipment.equip(id)
	run.add_skill_points(4)
	run.skills.grant("shadow_step", true)
	run.skills.grant("crush", true)
	w.hud._menu_tab = args[1] if args.size() > 1 else "inv"
	w.hud._set_menu(true)
	if w.hud._pause != null:
		w.hud._close_pause()
		w.hud._menu.visible = true
	await get_tree().create_timer(1.5).timeout
	DirAccess.make_dir_recursive_absolute(str(args[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
