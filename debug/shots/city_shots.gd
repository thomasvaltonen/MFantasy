extends Node3D
## Developer tool: pictures of the dwarf city (area r4) as the game builds it, at the player's eye height, into the given folder.
## Run: godot --path . debug/shots/city_shots.tscn -- <folder> --no-enemies [--lit] [--heir] [--only=<prefix>]   (--lit: extra light, to judge shapes;
## --heir: three seals and the vault opened, picture the awake guardians kneeling)

## [name, stand, look at]
const VIEWS := [
	["sky_workshop", Vector3(-16, 3.0, 20.0), Vector3(-14, 9, 45)],
	["sky_sanctuary", Vector3(2, 2.5, -34.0), Vector3(10, 11, -66)],
	["sky_throne", Vector3(22, 2.5, -10.0), Vector3(46, 9, -18)],
	["sky_treasure", Vector3(55, 2.5, 3.0), Vector3(70, 8, 14)],
	["way_in", Vector3(-112, 1.7, -7.5), Vector3(-87, 5, -7.5)],
	["past_gate", Vector3(-76, 1.7, -12), Vector3(-45, 3, 3)],
	["courtyard", Vector3(-16.5, 1.7, 7.5), Vector3(10.5, 4, -3)],
	["workshop", Vector3(-18, 1.7, 28.5), Vector3(-15, 2, 46.5)],
	["workshop_front", Vector3(-13, 2.2, 23.0), Vector3(-13, 6, 40.0)],
	["workshop_west", Vector3(-34, 2.0, 27.0), Vector3(-20, 5, 42.0)],
	["workshop_east", Vector3(7.0, 2.0, 36.0), Vector3(-6, 6, 49.0)],
	["workshop_chimney", Vector3(6.0, 2.0, 42.0), Vector3(-4, 9, 53)],
	["workshop_walk", Vector3(-24, 1.7, 26.0), Vector3(-10, 5, 40)],
	["workshop_forge", Vector3(-12.0, 1.8, 42.0), Vector3(-10, 1.8, 49.5)],
	["workshop_golem", Vector3(-16.0, 1.8, 43.5), Vector3(-23, 1.8, 50.0)],
	["workshop_spill", Vector3(-19.5, 1.7, 24.0), Vector3(-25.5, 2.5, 32.0)],
	["workshop_inside", Vector3(-13, 2.0, 38.5), Vector3(-16, 2, 50.0)],
	["sanctuary", Vector3(1.5, 1.7, -49.5), Vector3(12, 8, -67.5)],
	["throne", Vector3(27, 1.7, -17.2), Vector3(48, 3, -17.2)],
	["treasure_house", Vector3(64, 1.7, 13.5), Vector3(76, 1.8, 13.5)],
	["vault_front", Vector3(70, 1.7, 15.5), Vector3(76, 1.5, 13.0)],
	["vault_inside", Vector3(91, 1.9, 13.5), Vector3(100, 1.2, 13.5)],
	["carving_court", Vector3(1.5, 1.7, 13.0), Vector3(-5.1, 1.9, 15.5)],
	["water", Vector3(-25, 1.7, 17), Vector3(-6, -1, 6)],
	["report_statue", Vector3(-95.2, 1.3, -7.1), Vector3(-96.5, -0.2, 2.6)],
	["report_walls", Vector3(-91.2, 3.9, -4.1), Vector3(-96.2, -4.7, -4.5)],
	["report_floor", Vector3(-48.3, 1.3, 0.2), Vector3(-57.2, -2.8, 2.3)],
	["sleep_workshop", Vector3(-15, 2.2, 36.0), Vector3(-15, 1.2, 45.0)],
	["sleep_vault", Vector3(59.0, 2.0, 14.0), Vector3(70, 1.2, 14.0)],
	["sleep_throne", Vector3(42.0, 2.0, -17.0), Vector3(52, 1.4, -13.0)],
	# the Trials of the Heir (world/city/heir_trials.gd)
	["trial_hammer", Vector3(-10.0, 2.0, 37.5), Vector3(-15.0, 0.8, 43.5)],
	["trial_runes", Vector3(46.0, 2.2, -17.2), Vector3(51.5, 0.8, -17.2)],
	["trial_runes_top", Vector3(50.0, 2.6, -17.2), Vector3(51.5, 1.0, -17.2)],
	["trial_slabs", Vector3(9.8, 2.2, -57.0), Vector3(9.8, 0.0, -66.0)],
	["trial_slabs_high", Vector3(3.0, 4.5, -58.5), Vector3(11.0, 0.0, -67.0)],
	["trial_seal", Vector3(96.5, 1.7, 14.2), Vector3(100.5, 1.3, 13.5)],
	["trial_altar", Vector3(9.8, 2.0, -68.0), Vector3(9.8, 1.5, -72.8)],
	# the city's hiding places (world/city/city_cache.gd)
	["cache_edge", Vector3(-17.69, 1.4, 21.58), Vector3(-15.43, 0.4, 22.87)],
	["cache_names", Vector3(2.4, 1.3, -67.6), Vector3(0.2, 0.4, -69.0)],
	["cache_drain", Vector3(12.3, 1.6, -5.0), Vector3(10.3, 0, -7.0)],
	# F8 11.12.2026 (camera of each report)
	["bug_tower", Vector3(-90.7, 1.5, -8.7), Vector3(-88.5, 5.5, 0.2)],
	["bug_perf", Vector3(-82.6, 1.6, -6.3), Vector3(-73.1, 0.1, -8.9)],
	["bug_slabs", Vector3(-78.3, 2.3, -6.8), Vector3(-70.0, -2.7, -9.3)],
	["bug_young", Vector3(-77.6, 1.4, -11.5), Vector3(-69.5, 0.0, -17.2)],
	["bug_nest", Vector3(-42.4, 1.6, 17.7), Vector3(-44.9, 1.3, 27.3)],
	["bug_nest_close", Vector3(-42.6, 2.2, 31.0), Vector3(-47.0, 0.2, 37.5)],
	["bug_roof", Vector3(-14.7, 1.2, -64.9), Vector3(-23.1, 4.3, -66.6)],
	["bug_stone", Vector3(-12.7, 1.6, -41.2), Vector3(-17.0, 0.9, -50.2)],
]


func _ready() -> void:
	GameState.new_world(7)
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "res://debug/output/_tmpshots"
	var r := Region.new()
	add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build("r4", false)
	while not done[0]:
		await get_tree().process_frame
	if args.has("--lit"):
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, 150, 0)
		sun.light_energy = 1.1
		add_child(sun)
		if r.env != null:
			r.env.ambient_light_energy = 1.2
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var views: Array = VIEWS.duplicate()
	if args.has("--heir"):   # three seals and the vault opened (world/city/heir_trials.gd): picture the awake guardians as they bow
		for id in HeirTrials.TRIALS:
			Quests.set_story(GameState.world, "trial_" + id, 1.0)
		HeirTrials.become_heir(get_tree(), Vector3(69, 0, 13.5))
		for o in get_tree().get_nodes_in_group("enemies"):
			var en := o as Enemy
			if en != null and en.guard_mode and not en.dormant:
				en.kneel_to(Vector3(69, 0, 13.5), 6.0)
		await get_tree().create_timer(2.5).timeout
		views = []
		for o in get_tree().get_nodes_in_group("enemies"):
			var en := o as Enemy
			if en == null or not en.guard_mode:
				continue
			print("GUARD %s dormant %s kneel %.1f attitude %s at %s" % [en.monster_id, en.dormant, en.kneel_t, en.attitude(), en.global_position])
			if not en.dormant and views.size() < 3:
				var side := Basis(Vector3.UP, en._facing) * Vector3(0, 0, -3.5)
				views.append(["kneel_%d" % views.size(), en.global_position + side + Vector3(1.2, 1.6, 0), en.global_position + Vector3(0, 0.8, 0)])
	if args.has("--panels"):   # every history carving, seen from in front of it
		views = []
		for p in DwarfCity.PANELS:
			var at := Vector3(p[1], 0, p[2])
			var front := Basis(Vector3.UP, p[3]) * Vector3(0, 0, 1)
			views.append(["panel_" + p[0], at + front * maxf(3.0, p[4] * 0.65) + Vector3(0, 1.7, 0), at + Vector3(0, 2.0, 0)])
	for v in views:
		if Array(args).any(func(a: String) -> bool: return a.begins_with("--only=")) and not Array(args).any(func(a: String) -> bool: return a.begins_with("--only=") and String(v[0]).begins_with(a.substr(7))):
			continue
		if args.has("--sky") and not (String(v[0]).begins_with("sky") or v[0] in ["way_in", "courtyard"]):
			continue
		cam.global_position = v[1]
		cam.look_at(v[2])
		for _f in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path(folder) + "/%s.png" % v[0]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(folder) + "/%s.png" % v[0])
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var started := Time.get_ticks_usec()
		for _f in 60:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - started) / 60000.0
		print("SHOT %s draw calls %d triangles %d frame %.1f ms" % [v[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), ms])
	get_tree().quit()
