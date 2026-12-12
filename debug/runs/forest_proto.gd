extends Node3D
## Developer tool: performance prototype of a ~1 km forest route. Chunked (100 m) terrain strip + per-chunk MultiMeshes of the real tree assets,
## visibility ranges, no per-tree collision bodies (collision is meant to be streamed near the player). The camera walks the whole route and the
## frame rate, draw primitives and instance counts are written to user://forest_proto.txt and printed.
## Usage: godot --path . debug/runs/forest_proto.tscn -- [length_m] [trees_per_chunk] [vis_end] [chunk_m]
var CHUNK := 100.0
const HALF_W := 60.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var length := float(a[0]) if a.size() > 0 else 1000.0
	var per_chunk := int(a[1]) if a.size() > 1 else 420   # trees per chunk (scaled by chunk size below)
	var vis_end := float(a[2]) if a.size() > 2 else 150.0
	CHUNK = float(a[3]) if a.size() > 3 else 100.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.55, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.8)
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.5, 0.58, 0.68)
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var ids: Array = Outdoor._ids("tree")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var noise := FastNoiseLite.new()
	noise.frequency = 0.01
	var chunks := int(ceil(length / CHUNK))
	var total_trees := 0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.42, 0.22)
	mat.roughness = 1.0
	for ci in chunks:
		var x0 := ci * CHUNK
		# terrain chunk: 2 m grid
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := int(CHUNK / 2.0)
		var nz := int(2.0 * HALF_W / 2.0)
		for ix in nx:
			for iz in nz:
				var p00 := Vector3(x0 + ix * 2.0, _h(noise, x0 + ix * 2.0, -HALF_W + iz * 2.0), -HALF_W + iz * 2.0)
				var p10 := Vector3(x0 + ix * 2.0 + 2.0, _h(noise, x0 + ix * 2.0 + 2.0, -HALF_W + iz * 2.0), -HALF_W + iz * 2.0)
				var p01 := Vector3(x0 + ix * 2.0, _h(noise, x0 + ix * 2.0, -HALF_W + iz * 2.0 + 2.0), -HALF_W + iz * 2.0 + 2.0)
				var p11 := Vector3(x0 + ix * 2.0 + 2.0, _h(noise, x0 + ix * 2.0 + 2.0, -HALF_W + iz * 2.0 + 2.0), -HALF_W + iz * 2.0 + 2.0)
				for tri in [[p00, p01, p10], [p10, p01, p11]]:
					var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
					for v in tri:
						st.set_normal(n)
						st.add_vertex(v)
		var tm := MeshInstance3D.new()
		tm.mesh = st.commit()
		tm.material_override = mat
		tm.visibility_range_end = 260.0
		add_child(tm)
		# trees: one MultiMesh per species per chunk
		var per: Dictionary = {}
		for _i in int(per_chunk * CHUNK / 100.0):
			var x := x0 + rng.randf() * CHUNK
			var z := rng.randf_range(-HALF_W, HALF_W)
			if absf(z) < 5.0 + 3.0 * noise.get_noise_1d(x * 0.5):
				continue   # the path stays free
			var id: String = ids[rng.randi() % ids.size()]
			var sz := float(Outdoor.asset_defs()[id]["size"]) * rng.randf_range(0.85, 1.2)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sz)
			if not per.has(id):
				per[id] = []
			(per[id] as Array).append(Transform3D(b, Vector3(x, _h(noise, x, z) + Outdoor._base_offset(Outdoor.MESHY + id + ".glb") * sz - 0.1, z)))
			total_trees += 1
		for id in per:
			var mesh := Outdoor._mesh_of(Outdoor.MESHY + str(id) + ".glb")
			if mesh == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = (per[id] as Array).size()
			for i in (per[id] as Array).size():
				mm.set_instance_transform(i, (per[id] as Array)[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.visibility_range_end = vis_end
			add_child(mmi)
	var cam := Camera3D.new()
	cam.far = 400.0
	add_child(cam)
	cam.current = true
	var frames := 0
	var times: Array = []
	var prims := 0
	var walk := length - 60.0
	var speed := 25.0   # fast fly-through: the walk covers the whole route in ~40 s
	var t := 0.0
	while t * speed < walk:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		var x := 20.0 + t * speed
		cam.global_position = Vector3(x, _h(noise, x, 0.0) + 1.7, 0.0)
		cam.look_at(cam.global_position + Vector3(10.0, 0.0, 0.0))
		if frames > 30:
			times.append(d)
			prims = maxi(prims, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		frames += 1
	times.sort()
	var sum := 0.0
	for v in times:
		sum += float(v)
	var avg_ms := sum / maxf(times.size(), 1) * 1000.0
	var p95_ms := float(times[int(times.size() * 0.95)]) * 1000.0 if times.size() > 0 else 0.0
	var out := "forest proto: length %d m, trees %d, vis_end %d m, chunks %d | avg %.1f ms (%.0f fps), p95 %.1f ms, max primitives %d | gpu %s" % [int(length), total_trees, int(vis_end), chunks, avg_ms, 1000.0 / maxf(avg_ms, 0.01), p95_ms, prims, RenderingServer.get_video_adapter_name()]
	print(out)
	var f := FileAccess.open("user://forest_proto.txt", FileAccess.WRITE)
	f.store_string(out + "\n")
	f.close()
	get_tree().quit()


func _h(noise: FastNoiseLite, x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 6.0 + absf(z) * 0.02
