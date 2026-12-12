extends Node
## Developer tool: the Delver in r4 (actors/enemies/wyrm.gd). Checks where it may come up, then lets it hunt a walking player on open
## ground and prints its modes; windowed, it also saves pictures of the hunt into the folder given.
## godot [--headless] --path . debug/probes/wyrm_probe.tscn -- [<folder>] [level] [debut]

var _cam: Camera3D
var _out := ""
var _n := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	var lvl := int(args[1]) if args.size() > 1 else 0
	GameState.new_world(4321)
	GameState.world.current_region = "r4"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	for i in lvl:
		Quests.set_story(GameState.world, "trial_" + HeirTrials.TRIALS[i], 1.0)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 120:
		await get_tree().physics_frame
	var reg: Region = room.region
	var wyrm := reg.get_node_or_null("TheDelver") as Wyrm
	if wyrm == null:
		print("NO WYRM")
		get_tree().quit()
		return
	var city := reg.get_node("DwarfCity") as DwarfCity
	wyrm._ensure_spots()
	print("WYRM level ", Wyrm.level(), " spots ", wyrm._spots.size(), " body ", snappedf(wyrm.body.length_world(), 0.1), " m")
	for p in [["road fork", Vector3(-24, 0, 17.2)], ["first square", Vector3(-51.8, 0, 0)], ["courtyard", Vector3(3.8, 0, -1.5)],
			["workshop inside", Vector3(-15, 0, 45.8)], ["throne hall", Vector3(48, 0, -17.2)], ["still pool", Vector3(37.5, 0, 45)], ["west hollow", Vector3(-45, 0, 36)]]:
		print("  diggable %-16s %s  floor %.2f" % [p[0], wyrm.diggable(p[1]), wyrm.floor_at(p[1])])
	var player := get_tree().get_first_node_in_group("player") as Player
	player.immortal = true
	player.set_physics_process(false)
	player.sneaking = false
	var stand := Vector3(-24, 0, 17.2)
	stand = wyrm.surface(stand)
	player.global_position = stand + Vector3.UP * 0.1
	player.velocity = Vector3(3, 0, 0)   # walking (noise_radius reads the velocity)
	print("player noise ", player.noise_radius(), " heard from 8 m: ", wyrm._hears_player(stand + Vector3(8, 0, 0)))
	if _out != "" and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(_out)
		for c in get_tree().root.find_children("*", "Camera3D", true, false):
			(c as Camera3D).current = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
		for c in get_tree().root.find_children("*", "CameraRig", true, false):
			c.process_mode = Node.PROCESS_MODE_DISABLED
		_cam = Camera3D.new()
		_cam.fov = 70.0
		add_child(_cam)
		_cam.current = true
		_cam.global_position = stand + Vector3(-12, 5, 10)
		_cam.look_at(stand + Vector3(0, 3, 0))
	if not args.has("debut"):   # "debut": let it find the player by itself (its first appearance)
		wyrm._travel_to(stand, "player")
	var last := -1
	var t := 0.0
	var taken := [0.0]
	Events.took_damage.connect(func(_t: String, a: float) -> void: taken[0] += a)
	while t < 30.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if wyrm.mode != last:
			last = wyrm.mode
			print("  %5.1f s  %s  head %s  hole %s" % [t, Wyrm.M.keys()[wyrm.mode], wyrm.head.snapped(Vector3.ONE * 0.1), wyrm.hole.snapped(Vector3.ONE * 0.1)])
			if wyrm.mode in [Wyrm.M.BREACH, Wyrm.M.FIGHT, Wyrm.M.BITE, Wyrm.M.SLAM, Wyrm.M.LISTEN]:
				await _shot(Wyrm.M.keys()[wyrm.mode], wyrm, 0.0)
				await _shot(Wyrm.M.keys()[wyrm.mode] + "_b", wyrm, 0.5)
		if t > 18.0 and player.velocity != Vector3.ZERO:
			player.velocity = Vector3.ZERO   # steps clear and stands still: it should lose the player
			player.sneaking = true
			player.global_position = wyrm.surface(wyrm.hole + Vector3(5.5, 0, 0)) + Vector3.UP * 0.1
			print("  %5.1f s  player stands still" % t)
	print("player took ", snappedf(taken[0], 1.0), " damage (immortal: counted only)")
	get_tree().quit()


func _shot(tag: String, wyrm: Wyrm, wait: float) -> void:
	if _cam == null:
		return
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	var focus := wyrm.hole + Vector3.UP * 3.0
	_cam.global_position = focus + Vector3(-13, 3, 9)
	_cam.look_at(focus)
	_cam.make_current()
	await get_tree().process_frame
	await get_tree().process_frame
	_n += 1
	get_viewport().get_texture().get_image().save_png(_out.path_join("%02d_%s.png" % [_n, tag.to_lower()]))
