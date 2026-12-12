extends Node
## Jumiseurantatyökalu: ajaa r1:n hetken ja kirjaa liikkeessä olevat, paikallaan pysyvät viholliset (tila, paikka, kohde).
## Käyttö: godot --headless --path . debug/probes/stuck_probe.tscn -- [siemen] [sekunnit] [laji-osa]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_v := int(args[0]) if args.size() > 0 else 604930
	var secs := float(args[1]) if args.size() > 1 else 600.0
	var filt: String = args[2] if args.size() > 2 else "skeleton"
	GameState.new_world(seed_v)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var guard := 0
	var done := [false]
	var reg: Variant = w.get("region")
	if reg != null:
		(reg as Region).build_finished.connect(func() -> void: done[0] = true)
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("player") as Player
	p.immortal = true
	p.global_position = Vector3(0, -200, 0) if false else p.global_position
	Engine.time_scale = 6.0
	var ref := {}
	var t := 0.0
	var last := 0.0
	while t < secs:
		await get_tree().physics_frame
		t += get_physics_process_delta_time() * Engine.time_scale
		if t - last < 10.0:
			continue
		last = t
		for e in get_tree().get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en == null or en.is_dead or not en.monster_id.contains(filt):
				continue
			var id := en.get_instance_id()
			var pos := en.global_position
			if ref.has(id) and ref[id].distance_to(pos) < 0.6 and en.state in [Enemy.S.WANDER, Enemy.S.HUNT, Enemy.S.CHASE, Enemy.S.SEARCH]:
				print("PAIKALLAAN t=%d %s tila=%s paikka=%s dormant=%s" % [int(t), en.monster_id, Enemy.S.keys()[en.state], str(pos.snapped(Vector3(0.1, 0.1, 0.1))), str(en.dormant)])
			ref[id] = pos
	print("VALMIS")
	get_tree().quit()
