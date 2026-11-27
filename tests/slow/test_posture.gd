extends GutTest
## Asentokerros: data kattaa muodot ja lajit, modifioija kallistaa luita animaation päällä ja häivyttää arvot.

## Luun paikallinen asento modifioijien ajon jälkeen.
func _pose_of(model: Node3D, bone: String) -> Quaternion:
	var sk := GoblinRig.skeleton(model)
	return sk.get_bone_pose_rotation(sk.find_bone(bone))


func test_every_form_and_species_with_posture_has_valid_keys() -> void:
	for fid in DataDB.forms:
		if int(DataDB.forms[fid]["tier"]) > 0 and str(DataDB.forms[fid].get("model", "")) == "":   # omalla mallilla oma ryhti
			assert_true(DataDB.posture["forms"].has(fid), "muodolla %s on oma ryhti" % fid)
	var weak := Posture.for_form("goblin_weak")
	assert_gt(weak["hunch"], 10.0, "aloitusgoblin on kumara")
	assert_ne(weak["lean"], 0.0, "ja kallistuu sivulle")
	assert_eq(Posture.for_form("ei_ole")["hunch"], 0.0, "tuntematon = ei ryhtiä")
	assert_lt(Posture.for_form("goblin_stone")["hunch"], weak["hunch"])


func test_posture_modifier_bends_spine_over_animation_and_blends() -> void:
	var m := GoblinRig.create(Color.WHITE)
	add_child_autofree(m)
	var ap := GoblinRig.anim_player(m)
	ap.play("Idle")
	GoblinRig.set_posture(m, {"hunch": 30.0, "lean": 10.0}, true)
	for _i in 3:
		await get_tree().process_frame
	var sk := GoblinRig.skeleton(m)
	var pm := sk.get_node("Posture") as PostureModifier
	assert_gt(pm.process_count, 0, "asentokerros ajetaan joka ruudulla")
	# kutsutaan modifioijaa suoraan: luun paikallinen asento muuttuu animaation asennosta
	var i := sk.find_bone("Spine1")
	var before := sk.get_bone_pose_rotation(i)
	pm.set_target({"hunch": 30.0, "lean": 10.0}, true)
	pm._process_modification()
	var bent := sk.get_bone_pose_rotation(i)
	assert_gt(before.angle_to(bent), deg_to_rad(8.0), "selkä kumartuu animaation päällä")
	# nollaan: palaa
	sk.set_bone_pose_rotation(i, before)
	pm.set_target({"hunch": 0.0, "lean": 0.0}, true)
	pm._process_modification()
	assert_lt(before.angle_to(sk.get_bone_pose_rotation(i)), deg_to_rad(0.5), "ilman ryhtiä asento ei muutu")
	# häivytys: tavoite vaihtuu, nykyinen lähestyy
	pm.set_target({"hunch": 30.0}, true)
	GoblinRig.set_posture(m, {"hunch": 0.0, "lean": 0.0}, false)
	await get_tree().process_frame
	assert_gt(float(pm.current["hunch"]), 0.0, "ei hyppää heti")
	for _i in 120:
		await get_tree().process_frame
	assert_lt(float(pm.current["hunch"]), 1.0, "häipyy lopulta")


func test_player_starts_hunched_and_enemy_species_use_their_own_values() -> void:
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var pm := GoblinRig.skeleton(w.player._model).get_node("Posture") as PostureModifier
	assert_almost_eq(float(pm.target["hunch"]), float(Posture.for_form("goblin_weak")["hunch"]), 0.01)
	var e := Enemy.new()
	e.monster_id = "test_enemy"
	w.region.add_child(e)
	await get_tree().physics_frame
	var pm2 := GoblinRig.skeleton(e._em.root).get_node("Posture") as PostureModifier
	assert_almost_eq(float(pm2.target["hunch"]), float(Posture.for_monster("test_enemy")["hunch"]), 0.01)
	# evoluutio vaihtaa ryhdin
	GameState.run.form_id = "goblin_stone"
	w.player._apply_form()
	assert_almost_eq(float(pm.target["hunch"]), float(Posture.for_form("goblin_stone")["hunch"]), 0.01)
	GameState.run.form_id = "goblin_weak"
