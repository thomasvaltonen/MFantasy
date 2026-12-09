extends Node
## Open world screenshots. Windowed:  godot --path . debug/openworld/shots.tscn -- name=x,z,lookx,lookz ... | air=name,x,y,z,tx,ty,tz
## Output: debug/openworld/<name>.png
func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	GameState.world.play_seconds = 4.0 * 90.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hour="):   # time of day (the clock starts at 8)
			GameState.world.play_seconds = fposmod(float(arg.trim_prefix("hour=")) - 8.0, 24.0) * 90.0
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	while not s.far_ready():
		await get_tree().process_frame
	for _i in 300:
		await get_tree().process_frame   # the loading screen fades out
	var p := w.player
	p.set_physics_process(false)
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 70.0
	add_child(cam)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("map"):   # the world map; map_all reveals everything, map walks a few routes first
			GameState.world.flags["map"] = true
			for road in s.layout.roads:
				if arg == "map_all" or str(road["id"]) in ["camp_path", "ford_path", "capital_road"]:
					var pts: PackedVector3Array = road["points"]
					for i in pts.size() - 1:
						for k in 20:
							Exploration.reveal("r6", pts[i].lerp(pts[i + 1], k / 20.0))
			var seen := {}
			for a in DataDB.openworld["areas"]:
				if arg == "map_all" or Exploration.is_explored(Exploration.OPEN, Vector2(a["c"][0], a["c"][1])):
					seen[a["id"]] = true
			GameState.world.flags["open_areas"] = seen
			w.hud._toggle_map()
			for _i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://debug/openworld/%s.png" % arg)
			w.hud._toggle_map()
			continue
		if arg.begins_with("hour="):
			continue
		var kv := arg.split("=")
		var v := kv[1].split(",")
		var air := kv[0].begins_with("air_")
		var look := Vector3.ZERO
		if air:
			var eye := Vector3(float(v[0]), s.layout.base + float(v[1]), float(v[2]))
			look = Vector3(float(v[3]), s.layout.base + float(v[4]), float(v[5]))
			p.global_position = w.region.floor_at(look.x, look.z) + Vector3(0, 0.4, 0)
			cam.position = eye
		else:
			var at := Vector2(float(v[0]), float(v[1]))
			var to := Vector2(float(v[2]), float(v[3]))
			var g := w.region.floor_at(at.x, at.y)
			p.global_position = g + Vector3(0, 0.1, 0)
			var dir := (to - at).normalized()
			cam.position = g + Vector3(-dir.x * 4.5, 3.2, -dir.y * 4.5)
			look = g + Vector3(dir.x * 12.0, 1.2, dir.y * 12.0)
			p.facing = atan2(dir.x, dir.y)
		cam.look_at(look)
		cam.current = true
		var t := 0
		var quiet := 0
		var last := -1
		while t < 900 and quiet < 40:
			await get_tree().process_frame
			t += 1
			quiet = quiet + 1 if int(s.stats["loaded"]) == last else 0
			last = int(s.stats["loaded"])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://debug/openworld/%s.png" % kv[0])
		print("SHOT ", kv[0], " ", s.stats, " fps ", Engine.get_frames_per_second())
	get_tree().quit()
