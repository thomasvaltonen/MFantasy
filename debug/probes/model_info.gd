extends SceneTree
## Kehittäjätyökalu: mallin mitat. Käyttö: godot --headless --path . -s debug/probes/model_info.gd -- res://malli.glb ...
func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var n: Node3D = (load(p) as PackedScene).instantiate()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var a := m.get_aabb()
			var arr := m.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var top := Vector3.ZERO
			var cnt := 0
			for q in v:
				if q.y > a.position.y + a.size.y * 0.92:
					top += q
					cnt += 1
			print(p, " aabb ", a, " mesh xf ", m.transform, " toppoint ", top / maxf(cnt, 1))
	quit()
