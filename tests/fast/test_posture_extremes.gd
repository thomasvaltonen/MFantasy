extends GutTest
## Asentokerroksen neljä ääriasentoa (datan suurimmat arvot): kädet eteen, kädet sivulle, polvet ja lantio alas, selkä ja pää kumaraan.
## Riggattujen UAL-mallien raajojen pitää pysyä järkevinä: polvi ei taivu taaksepäin eikä yli 100 astetta, kädet eivät mene vartalon sisään,
## jalat eivät uppoa lattiaan eivätkä nouse sen yli ja ruumis pysyy koossa (luut eivät karkaa).

const MODELS := ["orc", "ape_monster"]


## Pienin ja suurin arvo jokaiselle asentoavaimelle lajien tiedoista.
func _extremes() -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/posture.json"))
	var ex := {}
	for sp in d["monsters"]:
		for k in d["monsters"][sp]:
			var v := float(d["monsters"][sp][k])
			if not ex.has(k):
				ex[k] = [v, v]
			else:
				ex[k] = [minf(ex[k][0], v), maxf(ex[k][1], v)]
	return ex


func _poses() -> Array:
	var e := _extremes()
	var out := []
	var hi := func(k: String) -> float: return float(e.get(k, [0.0, 0.0])[1])
	var lo := func(k: String) -> float: return float(e.get(k, [0.0, 0.0])[0])
	out.append({"name": "kädet eteen", "v": {"arm_fwd": hi.call("arm_fwd")}})
	out.append({"name": "kädet sivulle", "v": {"arm_open": hi.call("arm_open")}})
	out.append({"name": "polvet ja lantio alas", "v": {"knee_bend": hi.call("knee_bend"), "stance_drop": hi.call("stance_drop")}})
	out.append({"name": "selkä ja pää kumaraan", "v": {"hunch": hi.call("hunch"), "head_pitch": lo.call("head_pitch"), "pelvis_pitch": lo.call("pelvis_pitch")}})
	return out


func _rig(id: String) -> Array:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/autorig.json"))
	var inst := (load(str(cfg[id]["out"])) as PackedScene).instantiate() as Node3D
	add_child_autofree(inst)
	return [inst, inst.find_child("Skeleton3D", true, false) as Skeleton3D]


func _p(sk: Skeleton3D, bone: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bone)).origin


## Piste p etäisyys janasta a-b.
func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func test_extreme_poses_keep_limbs_sensible() -> void:
	for id in MODELS:
		var r := _rig(id)
		var sk: Skeleton3D = r[1]
		sk.reset_bone_poses()
		var rest_foot_y := minf(_p(sk, "foot_l").y, _p(sk, "foot_r").y)
		var height := _p(sk, "Head").y
		var rest_arm := {}
		for side in ["l", "r"]:
			rest_arm[side] = _p(sk, "hand_" + side).distance_to(_p(sk, "upperarm_" + side))
		var pm := PostureModifier.new()
		sk.add_child(pm)
		for pose in _poses():
			sk.reset_bone_poses()
			pm.configure(Posture.bone_preset("ue"), pose["v"], true)
			pm._process_modification()
			var tag := "%s / %s" % [id, pose["name"]]
			for side in ["l", "r"]:
				var hip := _p(sk, "thigh_" + side)
				var knee := _p(sk, "calf_" + side)
				var foot := _p(sk, "foot_" + side)
				# polvi: ei taaksepäin (malli katsoo +Z) eikä yli 100 asteen koukussa
				var line_z := lerpf(hip.z, foot.z, clampf((hip.y - knee.y) / maxf(hip.y - foot.y, 0.001), 0.0, 1.0))
				assert_gte(knee.z, line_z - 0.02 * height, "%s: polvi %s ei taivu taaksepäin" % [tag, side])
				var bend := rad_to_deg((hip - knee).angle_to(foot - knee))
				assert_gt(bend, 80.0, "%s: polvi %s ei taitu yli 100 astetta (kulma %.0f)" % [tag, side, bend])
				# jalat lattialla: eivät uppoa eivätkä nouse yli 8 % pituudesta
				assert_gt(foot.y, rest_foot_y - 0.08 * height, "%s: jalka %s ei uppoa lattiaan" % [tag, side])
				assert_lt(foot.y, rest_foot_y + 0.08 * height, "%s: jalka %s ei nouse ilmaan" % [tag, side])
				# käsi: ei vartalon sisällä eikä yli käsivarren mitan päässä olkapäästä
				var sh := _p(sk, "upperarm_" + side)
				var hand := _p(sk, "hand_" + side)
				var torso := _seg_dist(hand, _p(sk, "pelvis"), _p(sk, "neck_01"))
				var half_w := absf(_p(sk, "upperarm_l").x - _p(sk, "upperarm_r").x) * 0.5
				assert_gt(torso, half_w * 0.55, "%s: käsi %s ei vartalon sisällä (%.2f / %.2f)" % [tag, side, torso, half_w])
				assert_almost_eq(hand.distance_to(sh), float(rest_arm[side]), 0.02 * height, "%s: käsivarsi %s ei veny" % [tag, side])
			assert_gt(_p(sk, "Head").y, 0.55 * height, "%s: pää pysyy ylhäällä" % tag)
		pm.queue_free()
