extends SceneTree
## Tulostaa mallien rajat (AABB): godot --headless --path . -s tools/assets/measure_assets.gd -- polku1 polku2 ...
func _initialize() -> void:
	for p in OS.get_cmdline_user_args():
		var ps := load(p) as PackedScene
		if ps == null:
			print(p, " EI LATAUDU")
			continue
		var n := ps.instantiate() as Node3D
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var bb: AABB = (m.global_transform if m.is_inside_tree() else Transform3D.IDENTITY) * m.get_aabb()
			# paikallinen muunnos ketjusta
			var t := Transform3D.IDENTITY
			var cur: Node = m
			while cur != null and cur != n:
				if cur is Node3D:
					t = (cur as Node3D).transform * t
				cur = cur.get_parent()
			bb = t * m.get_aabb()
			lo = lo.min(bb.position)
			hi = hi.max(bb.end)
		print(p.get_file(), " koko ", (hi - lo), " alku ", lo)
	quit()
