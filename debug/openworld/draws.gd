extends Node
## Where the draw calls of the open world come from. Windowed:
## godot --path . debug/openworld/draws.tscn -- x,z,lookx,lookz ...  (hides one child of the surface at a time)


func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	GameState.world.play_seconds = 4.0 * float(DataDB.ecology["clock"]["seconds_per_hour"])
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	while not s.far_ready():
		await get_tree().process_frame
	var p := w.player
	p.set_physics_process(false)
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 70.0
	add_child(cam)
	w.hud.visible = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			continue
		var v := arg.split(",")
		var at := Vector2(float(v[0]), float(v[1]))
		var dir := (Vector2(float(v[2]), float(v[3])) - at).normalized()
		var g := w.region.floor_at(at.x, at.y)
		p.global_position = g + Vector3(0, 0.1, 0)
		cam.position = g + Vector3(-dir.x * 4.5, 3.2, -dir.y * 4.5)
		cam.look_at(g + Vector3(dir.x * 12.0, 1.2, dir.y * 12.0))
		cam.current = true
		for _i in 400:
			await get_tree().process_frame
		var all := await _count()
		print("DRAWS %s total %d tris %dk" % [arg, all.x, all.y / 1000])
		var rows: Array = []
		var parts: Array = s.get_children()
		for c in s.get_children():
			if c is OpenSites:
				parts.append_array(c.get_children())
		var groups := {}
		for c in parts:
			if c is Node3D and not c is OpenSites:
				var key := str(c.name).rstrip("0123456789@").trim_prefix("@") if c.get_script() == null else str((c.get_script() as Script).get_global_name())
				key = "%s/%s" % [c.get_class(), key.split("@")[0]]
				if c.has_meta("prop_role"):
					key = "prop " + str(c.get_meta("prop_role"))
				if not groups.has(key):
					groups[key] = []
				(groups[key] as Array).append(c)
		for key in groups:
			var shown: Array = (groups[key] as Array).filter(func(n: Node3D) -> bool: return n.visible)
			if shown.is_empty():
				continue
			for n: Node3D in shown:
				n.visible = false
			var less := await _count()
			for n: Node3D in shown:
				n.visible = true
			if all.x - less.x > 8 or all.y - less.y > 100000:
				rows.append([all.x - less.x, (all.y - less.y) / 1000, key, shown.size()])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for r in rows.slice(0, 14):
			print("DRAWS   %4d draws %5dk tris  %s x%d" % r)
	get_tree().quit()


func _count() -> Vector2i:
	for _i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
