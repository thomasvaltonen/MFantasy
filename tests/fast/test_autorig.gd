extends GutTest
## Automaattinen UAL-riggaus (tools/assets/bake_autorig.gd): valmiit kohtaukset ovat UAL-luurankoisia, painot ovat kelvolliset, animaatiot (UAL1 ja UAL2) löytyvät,
## ja asentokerroksen lajityyli (polvet, kädet, lantio) muuttaa luiden asentoa.

func _cfg() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/autorig.json"))


func test_rigged_scenes_have_ual_skeleton_and_valid_weights() -> void:
	var n := 0
	for id in _cfg():
		if id == "comment":
			continue
		n += 1
		var scn := load(str(_cfg()[id]["out"])) as PackedScene
		assert_not_null(scn, "%s: kohtaus latautuu" % id)
		var inst := scn.instantiate() as Node3D
		add_child_autofree(inst)
		var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		assert_not_null(sk, "%s: luuranko" % id)
		assert_eq(sk.get_bone_count(), 65, "%s: UAL-luuranko (65 luuta)" % id)
		for b in ["pelvis", "spine_03", "Head", "upperarm_l", "hand_r", "thigh_l", "foot_r"]:
			assert_gte(sk.find_bone(b), 0, "%s: luu %s" % [id, b])
		var mi := inst.find_child("Body", true, false) as MeshInstance3D
		assert_not_null(mi, "%s: ihoitettu verkko" % id)
		assert_not_null(mi.skin, "%s: iho" % id)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			assert_eq(w.size(), (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4, "%s: 4 painoa per piste" % id)
			var bad := 0
			for v in range(0, w.size(), 4):
				var sum := w[v] + w[v + 1] + w[v + 2] + w[v + 3]
				if absf(sum - 1.0) > 0.01:
					bad += 1
			assert_eq(bad, 0, "%s: painojen summa 1" % id)
			for k in bi:
				assert_lt(k, sk.get_bone_count(), "%s: luuindeksi kelvollinen" % id)
	assert_gt(n, 0)


func test_models_using_rigged_scenes_resolve_all_logical_animations() -> void:
	for id in DataDB.models:
		var def: Dictionary = DataDB.models[id]
		if not def.get("ual", false) or not str(def.get("scene", "")).ends_with("_rigged.scn"):
			continue
		var em := EnemyModel.create(id, Color.WHITE, 1.0)
		add_child_autofree(em.root)
		for logical in ["idle", "walk", "jog", "sprint", "telegraph", "hit", "death"]:
			assert_true(em.has_anim(logical), "%s: animaatio %s löytyy (UAL1 tai UAL2)" % [id, logical])


func test_posture_style_keys_bend_knees_and_swing_arms() -> void:
	var scn := load(str(_cfg()["orc"]["out"])) as PackedScene
	var inst := scn.instantiate() as Node3D
	add_child_autofree(inst)
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var calf := sk.find_bone("calf_l")
	var arm := sk.find_bone("upperarm_l")
	var before_calf := sk.get_bone_global_pose(calf).basis.get_rotation_quaternion()
	var before_arm := sk.get_bone_global_pose(arm).basis.get_rotation_quaternion()
	var pm := PostureModifier.new()
	sk.add_child(pm)
	pm.configure(Posture.bone_preset("ue"), {"knee_bend": 20.0, "arm_fwd": 15.0, "arm_open": 10.0}, true)
	pm._process_modification()
	assert_gt(sk.get_bone_global_pose(calf).basis.get_rotation_quaternion().angle_to(before_calf), 0.2, "polvi taipuu")
	assert_gt(sk.get_bone_global_pose(arm).basis.get_rotation_quaternion().angle_to(before_arm), 0.2, "käsi kääntyy")
