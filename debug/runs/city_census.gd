extends Node3D
## Developer tool: what the dwarf city's triangles are made of, by mesh source. Run: godot --headless --path . debug/runs/city_census.tscn


func _ready() -> void:
	GameState.new_world(7)
	var r := Region.new()
	add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build("r4", false)
	while not done[0]:
		await get_tree().process_frame
	for n in get_tree().get_nodes_in_group("enemies"):
		if n.region_id == "r4":
			print("FOE %s %s %s statue=%s dormant=%s still=%s" % [n.monster_id, n.get_meta("tribe_of", n.wander_id), str(n.global_position.round()), n.has_meta("statue"), n.dormant, n._stone_still])
	var city := r.get_node("DwarfCity")
	var faces := {}
	var sum := {}
	for n in city.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var count := 1
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			count = n.multimesh.instance_count
		elif n is MeshInstance3D:
			mesh = n.mesh
		if mesh == null:
			continue
		if not faces.has(mesh):
			faces[mesh] = mesh.get_faces().size() / 3
		var key := mesh.resource_path
		if key == "":
			var mat: Material = n.material_override if n.material_override != null else mesh.surface_get_material(0)
			var tex := ""
			if mat is BaseMaterial3D and mat.albedo_texture != null:
				tex = mat.albedo_texture.resource_path.get_file()
			elif mat is ShaderMaterial:
				for p in mat.shader.get_shader_uniform_list():
					var v: Variant = mat.get_shader_parameter(p["name"])
					if v is Texture2D and v.resource_path != "":
						tex = v.resource_path.get_file()
						break
			key = ("blocks" if n is MultiMeshInstance3D else "built") + " " + tex
		var row: Array = sum.get(key, [0, 0])
		sum[key] = [row[0] + count, row[1] + faces[mesh] * count]
	var keys := sum.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sum[a][1] > sum[b][1])
	var total := 0
	for k in keys:
		total += sum[k][1]
	print("TOTAL %d" % total)
	for k in keys.slice(0, 22):
		print("ROW %9d tris  x%-5d %s" % [sum[k][1], sum[k][0], k.get_file()])
	get_tree().quit()
