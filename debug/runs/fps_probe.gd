extends Node
## Suorituskykymittaus (ikkunallinen): rakentaa alueen (oletus aloitusalue; argumentti: alue, esim. -- r3) ja mittaa kuvataajuuden ja piirtotiedot spawn-pisteessä. Käyttö: godot --path . debug/runs/fps_probe.tscn
func _ready() -> void:
	GameState.new_world(7)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		GameState.world.current_region = args[0]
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
	if OS.get_environment("FPS_NO_SHADOW") != "":
		for l in get_tree().root.find_children("*", "OmniLight3D", true, false):
			(l as OmniLight3D).shadow_enabled = false
	if OS.get_environment("FPS_NO_GIANTS") != "":
		for e in get_tree().get_nodes_in_group("enemies"):
			if (e as Enemy).is_giant:
				e.queue_free()
	if OS.get_environment("FPS_NO_ENEMIES") != "":
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
	if OS.get_environment("FPS_NAVTIME") != "":
		var sp := reg.spawn_point()
		for ci in reg.nav_maps.size():
			var m: RID = reg.nav_maps[ci]
			var t0q := Time.get_ticks_usec()
			var cnt := 0
			for k in 20:
				var to := sp + Vector3(cos(float(k)) * 30.0, 0, sin(float(k)) * 30.0)
				var a2 := NavigationServer3D.map_get_closest_point(m, sp)
				var b2 := NavigationServer3D.map_get_closest_point(m, to)
				NavigationServer3D.map_get_path(m, a2, b2, true)
				cnt += 1
			print("NAVTIME luokka ", ci, ": ", snappedf(float(Time.get_ticks_usec() - t0q) / 1000.0 / float(cnt), 0.01), " ms / kysely")
	await get_tree().create_timer(4.0).timeout
	var n := 0
	var sum := 0.0
	var t0 := Time.get_ticks_msec()
	var phys_sum := 0.0
	var proc_sum := 0.0
	while Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
		n += 1
		phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("FPSPROBE_AVG prosessi_ms=", snappedf(proc_sum / n, 0.01), " fysiikka_ms=", snappedf(phys_sum / n, 0.01))
	print("FPSPROBE_CPU prosessi_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01), " fysiikka_ms=", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01), " navi_ms=", snappedf(Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0, 0.01))
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en.is_giant or en.body_radius > 0.9:
			print("FPSPROBE_GIANT ", en.monster_id, " etäisyys=", snappedf(en.global_position.distance_to(pl.global_position), 0.1), " jäädytetty=", en._lod_frozen, " tila=", Enemy.S.keys()[en.state], " säde=", snappedf(en.body_radius, 0.01))
	var lights := get_tree().get_nodes_in_group("light_sources").size()
	var rid := get_viewport().get_viewport_rid()
	print("FPSPROBE fps=", snappedf(float(n) / 5.0, 0.1), " valoja(light_sources)=", lights,
		" objekteja=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" kolmioita=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" piirtokutsuja=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
