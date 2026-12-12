extends Node
## Kuilupesän (r1 n3) jäljitys: luurankoja tuodaan kuilun juurelle ja kirjataan niiden tila ja paikka. Käyttö: godot --headless --path . debug/probes/shaft_probe.tscn -- [siemen] [pelaaja: base|mouth|none]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.new_world(int(args[0]) if args.size() > 0 else 604930)
	var mode: String = args[1] if args.size() > 1 else "base"
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var done := [false]
	(w.get("region") as Region).build_finished.connect(func() -> void: done[0] = true)
	var g := 0
	while not done[0] and g < 6000:
		g += 1
		await get_tree().physics_frame
	for _i in 30:
		await get_tree().physics_frame
	var reg := w.get("region") as Region
	var p := get_tree().get_first_node_in_group("player") as Player
	p.immortal = true
	var sk: Array[Enemy] = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).monster_id.contains(args[2] if args.size() > 2 else "helmed") and sk.size() < 3 and not (e as Enemy).is_guard:
			sk.append(e)
	var base := reg.floor_at(-26.0, 21.11)
	print("BASE ", base, " navpiste ", NavigationServer3D.map_get_closest_point(reg.get_world_3d().navigation_map, base))
	match mode:
		"base": p.global_position = base + Vector3(0, 0.6, 0)
		"mouth": p.global_position = reg.floor_at(-17.0, 21.0) + Vector3(0, 0.6, 0)
	var i := 0
	for e in sk:
		e.global_position = reg.floor_at(-10.0 + i * 2.0, 18.0 - i) + Vector3(0, 0.3, 0)
		e.dormant = false
		e.sleeping = false
		e._find_player()
		i += 1
	for e in sk:
		print("INFO ", e.monster_id, " wid=", e.wander_id, " nest_id=", e.nest_id, " nest_pos=", e.nest_pos, " home=", e._home, " route=", e.route, " wanderer=", e.is_wanderer, " spawn=", e._spawn_pos)
	Engine.time_scale = 4.0
	var t := 0.0
	while t < 150.0:
		for _k in 20:
			await get_tree().physics_frame
		t += 20.0 * get_physics_process_delta_time() * Engine.time_scale
		var line := "t=%d P=%s" % [int(t), str(p.global_position.snapped(Vector3(0.1, 0.1, 0.1)))]
		for e in sk:
			line += " | %s %s wt=%s %s" % [e.monster_id.left(6), Enemy.S.keys()[e.state], str(e._wander_target.snapped(Vector3(0.1, 0.1, 0.1))), str(e.global_position.snapped(Vector3(0.1, 0.1, 0.1))) + (" prey=%s@%s war=%s" % [e._prey.monster_id, str(e._prey.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(e._war)] if e._prey != null and is_instance_valid(e._prey) else "")]
		print(line)
		for e in sk:
			if e._wander_target.distance_to(Vector3(-20.4, 23.3, 21.1)) < 3.0:
				print("INFO2 ", e.monster_id, " wid=", e.wander_id, " nest_id=", e.nest_id, " nest_pos=", e.nest_pos, " home=", e._home, " anchor=", e.presence_anchor, " route=", e.route, " group=", e.group_id, " leader=", e.group_leader, " spawn=", e._spawn_pos, " reason=", e._end_reason)
	get_tree().quit()
