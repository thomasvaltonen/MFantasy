extends SceneTree
func _init():
	for id in ["ruined_arch", "ruined_wall", "stone_bowl", "stone_pillar", "cobblestone_floor_tile", "stone_wall", "stone_altar"]:
		var line: String = id
		for base in ["res://assets/props_meshy/dwarf_%s.glb", "res://assets/city_lite/dwarf_%s.glb"]:
			var path: String = base % id
			if not ResourceLoader.exists(path):
				line += "  -"
				continue
			var n: Node = load(path).instantiate()
			var t := 0
			for m in n.find_children("*", "MeshInstance3D", true, false):
				t += (m as MeshInstance3D).mesh.get_faces().size() / 3
			line += "  %d" % t
			n.free()
		print("TRI ", line)
	quit()
