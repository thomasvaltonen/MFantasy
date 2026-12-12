extends Node3D
## Developer tool: fly through ForestRoute (world/forest_route.gd) and write average frame time to user://forest_route_fps.txt.
## Usage: godot --path . debug/runs/forest_route_fps.tscn -- [length_m]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var length := float(a[0]) if a.size() > 0 else 1000.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.55, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.8)
	env.fog_enabled = true
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var t0 := Time.get_ticks_msec()
	var forest := ForestRoute.new()
	add_child(forest)
	forest.build(length, 7)
	var build_ms := Time.get_ticks_msec() - t0
	var cam := Camera3D.new()
	cam.far = 400.0
	add_child(cam)
	cam.current = true
	var times: Array = []
	var t := 0.0
	var frames := 0
	var prims := 0
	while t * 25.0 < length - 40.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		var x := 10.0 + t * 25.0
		var g: Vector3 = forest.ground_at(x, forest.path_z(x))
		cam.global_position = g + Vector3(0, 1.7, 0)
		cam.look_at(cam.global_position + Vector3(10.0, 0.0, forest.path_z(x + 10.0) - forest.path_z(x)))
		forest.stream_around(cam.global_position)
		if frames > 30:
			times.append(d)
			prims = maxi(prims, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		frames += 1
	times.sort()
	var sum := 0.0
	for v in times:
		sum += float(v)
	var avg_ms := sum / maxf(times.size(), 1) * 1000.0
	var out := "ForestRoute: length %d m, trees %d, build %d ms | avg %.1f ms (%.0f fps), p95 %.1f ms, max primitives %d" % [int(length), int(forest.stats["trees"]), build_ms, avg_ms, 1000.0 / maxf(avg_ms, 0.01), float(times[int(times.size() * 0.95)]) * 1000.0, prims]
	print(out)
	var f := FileAccess.open("user://forest_route_fps.txt", FileAccess.WRITE)
	f.store_string(out + "\n")
	f.close()
	get_tree().quit()
