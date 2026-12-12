extends SceneTree
func _initialize() -> void:
	for p in OS.get_cmdline_user_args():
		var m = load(p)
		if m is Mesh:
			var bb: AABB = (m as Mesh).get_aabb()
			var mats: Array = []
			for s in (m as Mesh).get_surface_count():
				var sm = (m as Mesh).surface_get_material(s)
				mats.append(sm.resource_name if sm != null else "-")
			print(p.get_file(), " koko ", bb.size, " alku ", bb.position, " pinnat ", mats)
		else:
			print(p, " EI MESH ", m)
	quit()
