extends SceneTree
func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var inst := (load(p) as PackedScene).instantiate()
		var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		print("== ", p.get_file(), " luut ", sk.get_bone_count(), " skel_path ", inst.get_path_to(sk))
		var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			for a in ap.get_animation_list():
				print("  anim ", a, " ", ap.get_animation(a).length, " raitoja ", ap.get_animation(a).get_track_count())
		for i in sk.get_bone_count():
			var par := sk.get_bone_parent(i)
			var depth := 0
			var q := par
			while q >= 0:
				depth += 1
				q = sk.get_bone_parent(q)
			print("  ".repeat(depth + 1), sk.get_bone_name(i), " ", sk.get_bone_global_rest(i).origin.snapped(Vector3(0.01, 0.01, 0.01)))
		inst.free()
	quit()
