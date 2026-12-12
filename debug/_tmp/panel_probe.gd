extends SceneTree
func _init() -> void:
	for path in ["res://assets/city_lite/dwarf_ruined_wall.glb", "res://assets/props_meshy/dwarf_ruined_wall.glb"]:
		var scene := (load(path) as PackedScene).instantiate()
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).mesh
			var b := m.get_aabb()
			print(path.get_file(), " ", mi.name, " aabb ", b)
			var faces := m.get_faces()
			# coverage of the front (max z) side: for x columns, the max z reached
			var cols := 12
			var front := []
			for i in cols:
				front.append(-INF)
			for v in faces:
				var c := clampi(int((v.x - b.position.x) / b.size.x * cols), 0, cols - 1)
				front[c] = maxf(front[c], v.z)
			var line := ""
			for f in front:
				line += "%.2f " % f
			print("  front z by x: ", line)
		scene.free()
	quit()
