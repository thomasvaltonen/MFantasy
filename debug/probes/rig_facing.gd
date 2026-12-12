extends SceneTree
## Prints, for each glb given, the horizontal direction from the hips bone to the head bone in the model's own space (rest pose),
## and the yaw that turns it to face -Z (the way the creature walks). Use: godot --headless --path . -s debug/probes/rig_facing.gd -- <res://a.glb> ...

func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var ps := load(p) as PackedScene
		if ps == null:
			print("%s missing" % p)
			continue
		var inst: Node3D = ps.instantiate()
		var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		var to_model := Transform3D.IDENTITY
		var n: Node = sk
		while n != inst and n != null:
			to_model = (n as Node3D).transform * to_model if n is Node3D else to_model
			n = n.get_parent()
		var hips := -1
		var head := -1
		for i in sk.get_bone_count():
			var bn := sk.get_bone_name(i).to_lower()
			if hips < 0 and (bn == "hips" or bn == "pelvis" or bn == "root"):
				hips = i
			if head < 0 and bn == "head":
				head = i
		var a := to_model * sk.get_bone_global_rest(hips).origin
		var b := to_model * sk.get_bone_global_rest(head).origin
		var f := b - a
		f.y = 0.0
		f = f.normalized()
		# Godot rotation about +Y by yaw maps (x, z) -> (x cos + z sin, -x sin + z cos); we want f to become (0, 0, -1)
		var yaw := rad_to_deg(atan2(f.x, f.z)) + 180.0
		print("%s hips=%s head=%s forward=%s yaw_to_minus_z=%.1f" % [p, sk.get_bone_name(hips), sk.get_bone_name(head), f, wrapf(yaw, -180.0, 180.0)])
		# the mesh's own long axis (horizontal principal axis of the vertices, rest pose) and its angle to the hips -> head line
		var pts: Array[Vector3] = []
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var t := Transform3D.IDENTITY
			var q: Node = m
			while q != inst and q != null:
				t = (q as Node3D).transform * t if q is Node3D else t
				q = q.get_parent()
			for si in m.mesh.get_surface_count():
				var arr: PackedVector3Array = m.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				for k in range(0, arr.size(), 7):
					pts.append(t * arr[k])
		var c := Vector3.ZERO
		for v in pts:
			c += v
		c /= maxf(1.0, pts.size())
		var sxx := 0.0
		var szz := 0.0
		var sxz := 0.0
		for v in pts:
			sxx += (v.x - c.x) * (v.x - c.x)
			szz += (v.z - c.z) * (v.z - c.z)
			sxz += (v.x - c.x) * (v.z - c.z)
		var ang := 0.5 * atan2(2.0 * sxz, sxx - szz)
		var axis := Vector3(cos(ang), 0, sin(ang))
		if axis.dot(f) < 0.0:
			axis = -axis
		print("   mesh long axis=%s angle to rig forward=%.1f deg, verts=%d" % [axis, rad_to_deg(f.signed_angle_to(axis, Vector3.UP)), pts.size()])
		var csv := FileAccess.open(OS.get_environment("RIG_DUMP") + "/" + p.get_file().get_basename() + ".csv", FileAccess.WRITE) if OS.get_environment("RIG_DUMP") != "" else null
		if csv != null:
			for v in pts:
				csv.store_line("%f,%f,%f" % [v.x, v.y, v.z])
			for i in sk.get_bone_count():
				var o := to_model * sk.get_bone_global_rest(i).origin
				csv.store_line("B,%s,%f,%f,%f" % [sk.get_bone_name(i), o.x, o.y, o.z])
		inst.free()
	quit()
