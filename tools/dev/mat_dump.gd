extends SceneTree
func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var inst := (load(p) as PackedScene).instantiate()
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(s)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					print(p.get_file().left(40), " | ", m.name, " | albedo ", sm.albedo_color, " tex ", sm.albedo_texture, " normal ", sm.normal_texture != null, " metal ", sm.metallic, " rough ", sm.roughness)
				else:
					print(p.get_file().left(40), " | ", m.name, " | ", mat)
		inst.free()
	quit()
