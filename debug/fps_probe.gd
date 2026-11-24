extends Node
## Suorituskykymittaus (ikkunallinen): rakentaa aloitusalueen ja mittaa kuvataajuuden ja piirtotiedot spawn-pisteessä. Käyttö: godot --path . debug/fps_probe.tscn
func _ready() -> void:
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
	await get_tree().create_timer(4.0).timeout
	var n := 0
	var sum := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
		n += 1
	var lights := get_tree().get_nodes_in_group("light_sources").size()
	var rid := get_viewport().get_viewport_rid()
	print("FPSPROBE fps=", snappedf(float(n) / 5.0, 0.1), " valoja(light_sources)=", lights,
		" objekteja=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" kolmioita=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" piirtokutsuja=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
