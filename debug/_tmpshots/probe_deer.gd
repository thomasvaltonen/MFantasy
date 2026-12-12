extends SceneTree
func _init() -> void:
	var inst := (load("res://assets/generated/beasts/fire_stag_proc.glb") as PackedScene).instantiate()
	root.add_child(inst)
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var r := LizardGait._rig(sk)
	print("F ", r["F"], " PITCH ", r["PITCH"])
	for nm in ["Hips", "Spine2", "Neck", "Head", "LF_Upper", "LF_Lower"]:
		var b := sk.find_bone(nm)
		var g := sk.get_bone_global_rest(b)
		print(nm, " origin ", g.origin, " ydir ", g.basis.y.normalized(), " parent ", sk.get_bone_parent(b))
	print("skel xform ", sk.transform, " inst children ", inst.get_child_count())
	var lib := DeerGait.build(sk, String(inst.get_path_to(sk)))
	var a := lib.get_animation("idle")
	var hb := sk.find_bone("Head")
	var nb := sk.find_bone("Neck")
	for t in a.get_track_count():
		var path := str(a.track_get_path(t))
		if path.ends_with(":Neck"):
			var q: Quaternion = a.rotation_track_interpolate(t, 1.8)
			sk.set_bone_pose_rotation(nb, q)
	print("head rest ", sk.get_bone_global_rest(hb).origin, " posed ", sk.get_bone_global_pose(hb).origin)
	quit()
