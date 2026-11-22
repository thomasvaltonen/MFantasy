extends SceneTree
func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var inst := (load(p) as PackedScene).instantiate()
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var sm := m.mesh.surface_get_material(s) as StandardMaterial3D
				if sm:
					print(p.get_file(), " | alb ", sm.albedo_texture != null, " norm ", sm.normal_texture != null, " emis ", sm.emission_enabled, " ", sm.emission_texture != null, " orm/rough ", sm.roughness_texture != null, " metal ", sm.metallic_texture != null, " sizes ", (sm.albedo_texture.get_size() if sm.albedo_texture else Vector2.ZERO))
		inst.free()
	quit()
