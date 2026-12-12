extends Node
## Kehittäjätyökalu: kuvat pelaajan muodoista (malli ja animaatiot). Käyttö: godot --path . debug/shots/form_shot.tscn -- <kuvan-etuliite> [muodot pilkulla] [animaatiot pilkulla, esim. jog,telegraph]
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
	var forms: PackedStringArray = (a[1] if a.size() > 1 else "goblin_weak,goblin_brute,goblin_shadow,goblin_spore,goblin_crusher,goblin_assassin,goblin_myco,goblin_stone,goblin_warlord,goblin_wraith").split(",")
	for fid in forms:
		p.run.form_id = fid
		p._apply_form()
		p._yaw = PI
		p._pitch = -0.1
		for _i in 40:
			await get_tree().physics_frame
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%s.png" % [a[0], fid]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], fid])
		if a.size() > 2 and p._em != null:
			for an in a[2].split(","):
				p._em.play(an)
				for _i in 24:
					await get_tree().physics_frame
					await get_tree().process_frame
				DirAccess.make_dir_recursive_absolute(str("%s_%s_%s.png" % [a[0], fid, an]).get_base_dir())   # output folders under debug/output are created on demand
				get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [a[0], fid, an])
			p._em.play("idle")
	get_tree().quit()
