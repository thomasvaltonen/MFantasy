extends Node
## Kehittäjätyökalu: ruutukaappaus. Käyttö: godot --path . debug/shot.tscn -- <tiedosto> [valikko|peli]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://shot.png"
	var mode: String = args[1] if args.size() > 1 else "valikko"
	if args.size() > 2:
		GameState.new_run(7)
		GameState.depth = int(args[2])
		GameState.continue_run = true
	var room: Node = load("res://world/level.tscn").instantiate()
	add_child(room)
	await get_tree().create_timer(1.0).timeout
	var run: RunState = GameState.run
	run.add_xp(run.progression.xp_needed() * 3.0)
	run.add_counter("attacks_light", 12.0)
	run.add_counter("sneak_seconds", 10.0)
	run.skills.add_mastery("dark_sight", 100000.0)
	if args.size() > 2:
		run.add_xp(0.0)
	var hud: Hud
	for c in room.get_children():
		if c is Hud:
			hud = c
	if mode == "kehitys":
		var rs: RunState = GameState.run
		while not rs.progression.at_cap():
			rs.add_xp(rs.progression.xp_needed())
		rs.add_counter("attacks_heavy", 10)
		rs.add_counter("sneak_attacks", 3)
		rs.add_counter("ate_glow_mushroom", 5)
		hud._set_evo(true)
	elif mode.begins_with("muoto:"):
		var fid := mode.split(":")[1]
		var rs2: RunState = GameState.run
		for chain in [["goblin_brute", "goblin_crusher"], ["goblin_shadow", "goblin_assassin"], ["goblin_spore", "goblin_myco"]]:
			if fid in chain:
				for step in chain:
					while not rs2.progression.at_cap():
						rs2.add_xp(rs2.progression.xp_needed())
					rs2.add_counter("attacks_heavy", 40)
					rs2.add_counter("kills", 20)
					rs2.add_counter("sneak_attacks", 10)
					rs2.add_counter("ate_glow_mushroom", 20)
					rs2.evolve(step)
					if step == fid:
						break
		GameState.run.hunger = 60.0
	elif mode == "laava":
		hud.visible = false
		var lc: Vector3 = room.room_center(room.lava_room)
		var lcam := Camera3D.new()
		room.add_child(lcam)
		lcam.fov = 75.0
		lcam.position = lc + Vector3(7.0, 2.0, 5.0)
		lcam.look_at(lc + Vector3(0, 0.6, 0))
		lcam.current = true
	elif mode == "lohikaarme":
		hud.visible = false
		var pl2: Player = get_tree().get_first_node_in_group("player")
		for e in get_tree().get_nodes_in_group("enemies"):
			e.free()
		var dr := Enemy.new()
		dr.monster_id = "dragon"
		dr.position = pl2.global_position + Vector3(0, 0.05, 0)
		room.add_child(dr)
		await get_tree().create_timer(1.0).timeout
		print("DRAKE y=", dr.global_position.y, " on_floor=", dr.is_on_floor())
		var dcam := Camera3D.new()
		room.add_child(dcam)
		dcam.position = dr.global_position + Vector3(7.0, 0.5, 0.0)
		dcam.look_at(dr.global_position + Vector3(0, 1.0, 0))
		dcam.current = true
	elif mode == "soihtu":
		hud.visible = false
		var tv: Dictionary = room.torch_views[0]
		var tcam := Camera3D.new()
		room.add_child(tcam)
		tcam.fov = 70.0
		tcam.position = tv["pos"] + Vector3(0, 2.0, 0) - tv["dir"] * 2.6
		tcam.look_at(tv["pos"] + Vector3(0, 2.3, 0) + tv["dir"] * 1.5)
		tcam.current = true
	elif mode.begins_with("cam:"):
		var parts := mode.split(":")
		var ri := int(parts[1])
		var ang := deg_to_rad(float(parts[2]))
		hud.visible = false
		var ccam := Camera3D.new()
		room.add_child(ccam)
		ccam.fov = 75.0
		var base: Vector3 = room.room_center(ri) + Vector3(0, 1.6, 0)
		ccam.position = base
		ccam.look_at(base + Vector3(sin(ang), -0.12, cos(ang)))
		ccam.current = true
	elif mode == "kartta":
		room.get_node("Ceiling").visible = false
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-70, 30, 0)
		sun.light_energy = 1.4
		room.add_child(sun)
		var env: Environment = room.get_node("WorldEnvironment").environment if room.has_node("WorldEnvironment") else null
		for n in room.get_children():
			if n is WorldEnvironment:
				n.environment.ambient_light_energy = 1.6
				n.environment.fog_enabled = false
		hud.visible = false
		var pcam := Camera3D.new()
		room.add_child(pcam)
		pcam.fov = 55.0
		pcam.position = Vector3(0, 105, 40)
		pcam.look_at(Vector3(0, 0, 0))
		pcam.current = true
	elif mode == "viholliset":
		var pl: Player = get_tree().get_first_node_in_group("player")
		for e in get_tree().get_nodes_in_group("enemies"):
			e.free()
		var xs := [-3.5, 1.7, 3.5]
		var ids := ["test_enemy", "skirmisher", "brute"]
		for i in 3:
			var en := Enemy.new()
			en.monster_id = ids[i]
			en.position = pl.global_position + Vector3(xs[i], 0.05, 2.0 if i == 1 else 3.2)
			room.add_child(en)
			en.set_physics_process(false)
			en._facing = 0.0
			en._model.rotation.y = 0.0
		hud.visible = false
	elif mode == "vaara":
		var pl2: Player = get_tree().get_first_node_in_group("player")
		for e in get_tree().get_nodes_in_group("enemies"):
			e.free()
		var en2 := Enemy.new()
		en2.monster_id = args[3] if args.size() > 3 else "brute"
		en2.position = pl2.global_position + Vector3(0, 0.05, -2.5)
		room.add_child(en2)
		en2.set_physics_process(false)
		en2._facing = PI
		en2._begin_telegraph()
		en2._t = en2._tele() * 0.55
		en2._tick_telegraph(0.0)
	elif mode == "valikko":
		hud._set_menu(true)
	else:
		var player: Player = get_tree().get_first_node_in_group("player")
		var enemy: Enemy = get_tree().get_first_node_in_group("enemies")
		enemy.global_position = player.global_position + Vector3(0, 0, 3.5)
		enemy.set_physics_process(false)
		run.skills.add_mastery("appraisal", 40.0)
		enemy.take_hit(7.0, player.global_position, 1.0, false, false)
		player.take_hit(5.0, enemy.global_position, 1.0, "test")
		await get_tree().create_timer(0.3).timeout
		Events.appraisal_report.emit(enemy.appraise_lines(4))
	for i in 10:
		await get_tree().process_frame
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
