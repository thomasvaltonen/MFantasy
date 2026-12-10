extends GutTest
## r5 kirottujen torni (docs/plans/world/suunnitelma_r5.md): riivatut juurella, puhuvat hahmot keski- ja yläkerroksessa, toisen legendan merkit,
## keskikerroksen selväjärkisten tappo kasvattaa laskuria (Portaiden vartijan ehto).

var reg: Region


func before_all() -> void:
	GameState.new_world(4545)
	GameState.warm_neighbors = false
	GameState.world.current_region = "r5"
	reg = Region.new()
	add_child(reg)
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	reg.build("r5")
	var waited := 0
	while not done[0] and waited < 20000:
		await get_tree().process_frame
		waited += 1
	for _i in 10:
		await get_tree().physics_frame


func after_all() -> void:
	reg.queue_free()


func _mine() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return reg.is_ancestor_of(n) and not (n as Enemy).is_dead)


func test_only_the_thrown_live_in_the_tower() -> void:
	var all := _mine()
	assert_gt(all.size(), 8)
	for e in all:
		assert_eq((e as Enemy).faction_id(), "cursed", "tornissa asuvat vain heitetyt: %s" % e.monster_id)


func test_speakers_stand_on_their_floors() -> void:
	var want := {"cursed_counter": [21.0, 27.0], "cursed_keeper": [29.0, 35.0], "cursed_whisperer": [37.0, 45.0]}   # versio 2 (docs/plans/world/suunnitelma_torni.md): 2., 3. kerros ja huippu
	var found := {}
	for e in _mine():
		for c in (e as Node).get_children():
			if c is DialogueTrigger:
				found[c.dialogue_id] = (e as Enemy).global_position.y
				assert_eq((e as Enemy).temper_of(), "passive", "puhuva hahmo ei hyökkää")
				assert_ne((e as Enemy).post, Vector3.INF, "puhuva hahmo pysyy paikallaan")
	for d in want:
		assert_true(found.has(d), "puhuja %s on paikalla" % d)
		if found.has(d):
			assert_between(float(found[d]), float(want[d][0]), float(want[d][1]), "%s oikeassa kerroksessa" % d)


func test_marks_climb_the_tower() -> void:
	var ys := {}
	for lm in get_tree().get_nodes_in_group("landmarks"):
		if reg.is_ancestor_of(lm) and (str(lm.kind).begins_with("mark_") or lm.kind == "stone_bed"):
			ys[lm.kind] = (lm as Node3D).global_position.y
			assert_gt((lm.appraise_lines(4) as Array).size(), 2, "merkillä on tekstit")
	assert_eq(ys.size(), 4, "kolme merkkiä ja makuusija: %s" % str(ys))
	if ys.size() == 4:
		assert_lt(float(ys["mark_root"]), float(ys["mark_mid"]))
		assert_lt(float(ys["mark_mid"]), float(ys["mark_top"]))


func test_killing_the_lucid_below_breaks_the_keepers_trust() -> void:
	var lucid := _mine().filter(func(e: Enemy) -> bool: return e.has_meta("kill_counter"))
	assert_eq(lucid.size(), 2, "keskikerroksen selväjärkiset")
	var before := float(GameState.run.counters.get("killed_lucid", 0.0))
	GameState._on_enemy_killed(lucid[0])
	var after := float(GameState.run.counters.get("killed_lucid", 0.0))
	assert_eq(after, before + 1.0)
	assert_true(Dialogue.exists("cursed_keeper") and Dialogue.exists("cursed_counter") and Dialogue.exists("cursed_whisperer"))


func test_floors_grow_saner_upward() -> void:
	# versio 2 (T2): juuren onkalossa riivattuja, kerroksessa 3 selväjärkisten hiillos (lepopaikka: valo, ei pesää lähellä)
	var root_possessed := 0
	for e in _mine():
		var y := (e as Enemy).global_position.y
		if (e as Enemy).monster_id == "cursed_goblin" and y < 12.0 and Vector2((e as Enemy).global_position.x, (e as Enemy).global_position.z).length() < 6.0:
			root_possessed += 1
	assert_gte(root_possessed, 1, "juuren onkalossa asuu riivattuja")
	var hearth: Node3D = null
	var upper := false
	for lm in get_tree().get_nodes_in_group("landmarks"):
		if reg.is_ancestor_of(lm) and lm.kind == "hearth":
			var hy := (lm as Node3D).global_position.y
			if hy > 22.0 and hy < 26.0:
				hearth = lm
			elif hy > 30.0 and hy < 34.0:
				upper = true
	assert_not_null(hearth, "kerroksen 3 hiillos")
	assert_true(upper, "kerroksen 4 hiillos (vartijan tuli)")
	if hearth != null:
		var ctx := Survival.scan(get_tree(), hearth.global_position + Vector3(1.2, 0, 0), 12.0, 999.0, Vector3.ZERO)
		assert_lt(float(Survival.rest_risk(ctx)["risk"]), 0.35, "hiilloksen äärellä on turvallista levätä")


func test_hidden_cache_and_the_way_down_from_the_summit() -> void:
	# T4: kerroksen 2 piilokätkö ahtaan raon takana ja syvä allas laen reunan alla (yksisuuntainen paluu)
	var d := DataDB.region_def("r5")
	var sdf := CaveSdf.new(d["cave"])
	assert_eq((d["caches"] as Array).size(), 1, "tornissa yksi piilokätkö")
	var cc: Dictionary = d["caches"][0]
	var fl := sdf.floor_y(float(cc["pos"][0]), float(cc["pos"][1]), float(cc["y"]) + 1.5, float(cc["y"]) - 1.5, 0.05)
	assert_lt(absf(fl - float(cc["y"])), 0.5, "kätkö on kerroksen 2 tasolla")
	var w: Dictionary = d["cave"]["water"][0]
	var wc := Vector2(float(w["center"][0]), float(w["center"][1]))
	var bottom := sdf.floor_y(wc.x, wc.y, 12.0, 0.0, 0.05)
	assert_gt(float(w["y"]) - bottom, 1.5, "allas on uintisyvä")
	var top := sdf.floor_y(wc.normalized().x * 6.0, wc.normalized().y * 6.0, 48.0, 30.0, 0.05)
	assert_gt(top - float(w["y"]), 25.0, "laki on altaan yläpuolella")



func test_the_howler_waits_at_the_foot_of_the_climb() -> void:
	var howlers := _mine().filter(func(e: Enemy) -> bool: return e.monster_id == "howling_goblin")
	assert_eq(howlers.size(), 1)
	if howlers.size() == 1:
		assert_lt((howlers[0] as Enemy).global_position.y, 12.0)
		assert_false((howlers[0] as Enemy).can_be_fooled(), "too big to be fooled by a body on the floor")


func test_the_walls_carry_the_counting() -> void:
	for k in ["O", "Q", "R"]:
		var feature: Node = reg.get_node_or_null("RoomFeature_" + k)
		assert_not_null(feature, "room %s has features" % k)
		if feature != null:
			assert_gt(feature.find_children("*", "MeshInstance3D", true, false).size(), 0, "room %s: marks are built" % k)


func test_reaching_the_crown_pays_out_by_itself() -> void:
	var points := GameState.run.progression.skill_points
	Quests.record_visit(GameState.world, "tower_foot")
	assert_true(Quests.accepted(GameState.world, "the_count"))
	Quests.record_visit(GameState.world, "tower_crown")
	assert_true(Quests.claim(GameState.world, GameState.run, "the_count"))
	assert_gt(GameState.run.progression.skill_points, points)
