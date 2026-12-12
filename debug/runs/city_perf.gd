extends Node3D
## Developer tool: what one view of the dwarf city (r4) draws. Hides one group of nodes at a time and reports how many triangles and
## draw calls that group costs in the frame. Run (windowed): godot --path . debug/runs/city_perf.tscn -- <x,y,z> <look x,y,z>


func _ready() -> void:
	GameState.new_world(7)
	var args := OS.get_cmdline_user_args()
	var r := Region.new()
	add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build("r4", false)
	while not done[0]:
		await get_tree().process_frame
	var at := _vec(args[0] if args.size() > 0 else "-82.6,1.6,-6.3")
	var look := _vec(args[1] if args.size() > 1 else "-73.1,0.1,-8.9")
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	cam.global_position = at
	cam.look_at(look)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var groups := {}
	for n in r.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		groups[_group_of(gi, r)] = (groups.get(_group_of(gi, r), []) as Array) + [gi]
	var base := await _measure()
	print("PERF all: tris %d calls %d frame %.1f ms" % base)
	var rows := []
	for g in groups:
		for gi in groups[g]:
			if is_instance_valid(gi):
				(gi as GeometryInstance3D).visible = false
		var m := await _measure()
		for gi in groups[g]:
			if is_instance_valid(gi):
				(gi as GeometryInstance3D).visible = true
		rows.append([base[0] - m[0], base[1] - m[1], g, (groups[g] as Array).size()])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row in rows:
		print("PERF %9d tris %4d calls  %s (x%d)" % row)
	get_tree().quit()


func _measure() -> Array:
	for _f in 4:
		await get_tree().process_frame
	var started := Time.get_ticks_usec()
	for _f in 10:
		await get_tree().process_frame
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), (Time.get_ticks_usec() - started) / 10000.0]


func _group_of(gi: GeometryInstance3D, r: Node) -> String:
	var path := String(r.get_path_to(gi))
	var top := path.get_slice("/", 0)
	var plain := ""
	for ch in top:
		if not ch.is_valid_int() and ch != "@" and ch != "_":
			plain += ch
	top = plain
	if gi is MultiMeshInstance3D:
		return top + " multimesh"
	var mesh: Mesh = (gi as MeshInstance3D).mesh if gi is MeshInstance3D else null
	var src := mesh.resource_path.get_file().get_slice("::", 0) if mesh != null else ""
	if src == "" and mesh != null and mesh.get_surface_count() > 0:
		var mat := mesh.surface_get_material(0)
		if mat is ShaderMaterial:
			for p in (mat as ShaderMaterial).shader.get_shader_uniform_list():
				var v: Variant = (mat as ShaderMaterial).get_shader_parameter(p["name"])
				if v is Texture2D and (v as Texture2D).resource_path != "":
					src = (v as Texture2D).resource_path.get_file()
					break
		elif mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
			src = (mat as BaseMaterial3D).albedo_texture.resource_path.get_file()
	return top + " " + (src if src != "" else gi.get_class())


func _vec(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))
