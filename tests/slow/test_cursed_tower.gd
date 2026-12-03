extends GutTest
## r5 kirottujen torni (docs/suunnitelma_r5.md): riivatut juurella, puhuvat hahmot keski- ja yläkerroksessa, toisen legendan merkit,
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
	var want := {"cursed_counter": [12.0, 19.0], "cursed_keeper": [17.0, 23.0], "cursed_whisperer": [20.5, 24.5]}   # keskitaso ja rampin pään tasanne (ylin kävellen saavutettava kohta)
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
