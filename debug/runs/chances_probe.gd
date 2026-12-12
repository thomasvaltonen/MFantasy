extends Node
## Lets the hunting chances run in a real area with an invisible player and reports what happens: a gathering trip,
## a moult, and a body left lying. Run: godot --headless --path . debug/runs/chances_probe.tscn [-- region seed]

var _world: Node
var _player: Player
var _chances: HuntingChances


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var region_id: String = args[0] if args.size() > 0 else "r1"
	Intro.prologue_enabled = false
	Instinct.enabled = false
	GameState.new_world(int(args[1]) if args.size() > 1 else 1)
	GameState.intro_pending = false
	GameState.autosave_enabled = false
	GameState.ghost_mode = true
	_world = load("res://world/world.tscn").instantiate()
	add_child(_world)
	while _world.get("region") == null:
		await get_tree().physics_frame
	var reg: Region = _world.region
	if not Events.enemy_died.is_connected(reg._on_enemy_died):
		await reg.build_finished
	for _i in 30:
		await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player")
	_player.immortal = true
	_chances = reg.get_node("HuntingChances")
	Events.message.connect(func(t: String, _k: String) -> void: print("  msg ", t))
	Engine.time_scale = 4.0
	Engine.max_physics_steps_per_frame = 32
	var last := ""
	var elapsed := 0.0
	var reported := {}
	while elapsed < 240.0:
		await get_tree().create_timer(1.0).timeout
		elapsed += 1.0
		var now := "gather=%s moult=%s" % [_chances.gather_phase, _chances.moult_phase]
		if now != last:
			var extra := ""
			if _chances._gatherer != null and is_instance_valid(_chances._gatherer):
				extra += " gatherer %.1f m from spot %s" % [_chances._gatherer.global_position.distance_to(_chances._spot), _chances._spot]
			if _chances._moulter != null and is_instance_valid(_chances._moulter):
				extra += " moulter %.1f m from nook" % _chances._moulter.global_position.distance_to(_chances._nook)
			print("t=%d %s%s" % [int(elapsed), now, extra])
			last = now
		# first stand by the barrow, then by the slag spiders (unseen), so both can happen
		if (elapsed == 2.0 or elapsed == 120.0):
			var want := Vector3(18, 4, 30) if elapsed < 100.0 else Vector3(-4, 6, 40)
			var map := reg.get_world_3d().navigation_map
			_player.global_position = NavigationServer3D.map_get_closest_point(map, want) + Vector3(0, 0.5, 0)
			print("t=%d player at %s" % [int(elapsed), _player.global_position])
		# one dead body, to see who comes for it
		if elapsed == 60.0:
			for n in get_tree().get_nodes_in_group("enemies"):
				var e := n as Enemy
				if e.monster_id == "skirmisher" and not e.is_dead:
					e.take_hit(9999.0, e.global_position, 0.0, true)
					reported["body"] = e
					print("t=%d a Scratcher body at %s" % [int(elapsed), e.global_position])
					break
		if reported.has("body") and is_instance_valid(reported["body"]) and int(elapsed) % 10 == 0:
			var body: Node3D = reported["body"]
			for n in get_tree().get_nodes_in_group("enemies"):
				var e := n as Enemy
				if not e.is_dead and e.state == Enemy.S.SEARCH and e._search_pos.distance_to(body.global_position) < 1.0:
					print("  %s on its way, %.1f m" % [e.monster_id, e.global_position.distance_to(body.global_position)])
	print("done")
	get_tree().quit()
