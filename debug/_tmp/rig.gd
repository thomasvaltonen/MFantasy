extends SceneTree
func _init():
	for id in ["young", "stone"]:
		var n: Node = load("res://assets/generated/golem_%s_rigged.scn" % id).instantiate()
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var line: String = id + ": "
		for b in ["pelvis", "spine_02", "thigh_l", "calf_l", "foot_l", "upperarm_l", "hand_l"]:
			line += "%s %s  " % [b, sk.get_bone_global_rest(sk.find_bone(b)).origin.snapped(Vector3.ONE * 0.01)]
		print(line)
		var cnt := {}
		var top := -INF
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for i in v.size():
					top = maxf(top, v[i].y)
					var bn: String = sk.get_bone_name(bones[i * 4])
					cnt[bn] = int(cnt.get(bn, 0)) + 1
		print("  H=", top, " ", cnt)
		n.free()
	quit()
