extends Node
## Kehittäjätyökalu: kuvat muodon liikeasennoista (juoksu eri kohdissa) normaalin goblinin rinnalla. Käyttö: godot --path . debug/shots/move_shot.tscn -- <kuvan-etuliite> [muoto]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 6:
		await get_tree().physics_frame
	var reg: Region = w.get("region")
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("player") as Player
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).queue_free()
	var forms := ["goblin_weak", a[1] if a.size() > 1 else "goblin_shadow"]
	for fid in forms:
		p.run.form_id = fid
		p._apply_form()
		p._yaw = PI * 0.5   # sivusta
		p._pitch = -0.05
		for k in 3:
			p._play("Jog_Fwd", 1.0, 0.0, true)
			if p._em != null:
				p._em.ap.seek(0.12 * k, true)
			else:
				GoblinRig.anim_player(p._model).seek(0.12 * k, true)
			p.set_physics_process(false)
			for _i in 12:
				await get_tree().process_frame
			DirAccess.make_dir_recursive_absolute(str("%s_%s_%d.png" % [a[0], fid, k]).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [a[0], fid, k])
			p.set_physics_process(true)
	get_tree().quit()
