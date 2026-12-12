extends Node
## Kehittäjätyökalu: kuva arkkuruudusta ja inventaariosta. Käyttö: godot --path . debug/shots/loot_shot.tscn -- <kuva_arkku> <kuva_inventaario>
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var run := GameState.run
	for id in ["helm_crest", "cloak_dusk", "gauntlet_iron", "boots_runner", "charm_spark", "club_knob"]:
		run.equipment.add_item(id)
	for id in ["helm_crest", "cloak_dusk", "gauntlet_iron", "boots_runner"]:
		run.equipment.equip(id)
	run.pouch = {"glow_mushroom": 3, "raw_meat": 1}
	var cid := GameState.world.add_container("r1", w.player.global_position + Vector3(0, 0, -3), [{"kind": "equip", "id": "plate_scale"}, {"kind": "equip", "id": "charm_heart"}, {"kind": "item", "id": "mineral", "count": 2}], "chest", "Arkku")
	var box: LootChest = null
	for c in GameState.world.region("r1")["chests"]:
		if int(c["id"]) == cid:
			box = w.region._make_container(c)
	box.interact(w.player)
	await get_tree().create_timer(1.0).timeout
	DirAccess.make_dir_recursive_absolute(str(args[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(args[0])
	w.hud._close_loot()
	w.hud._menu_tab = "inv"
	w.hud._set_menu(true)
	if w.hud._pause != null:
		w.hud._close_pause()
		w.hud._menu.visible = true
	await get_tree().create_timer(1.5).timeout
	DirAccess.make_dir_recursive_absolute(str(args[1]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(args[1])
	get_tree().quit()
