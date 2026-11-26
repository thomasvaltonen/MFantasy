extends GutTest
## Näytös I: yksilökohtainen oppiminen (raskaat), melun harhautus (Awareness), löytöjen data ja uudet taidot/evoluutioehdot.


func _heavy() -> Enemy:
	var id := ""
	for m in DataDB.monsters:
		if str(DataDB.monsters[m].get("size", "")) == "large":
			id = str(m)
			break
	var e := Enemy.new()
	e.monster_id = id
	add_child_autofree(e)
	return e


func test_heavy_individual_learns_after_enough_misses() -> void:
	var e := _heavy()
	await get_tree().physics_frame
	var need := int(DataDB.survival["heavy"]["counters"]["missed"]["count"])
	for i in need - 1:
		e._learn_note("missed")
	assert_eq(e._learn_fx("recover_mult"), 1.0, "ei vielä opittu")
	e._learn_note("missed")
	assert_lt(e._learn_fx("recover_mult"), 1.0, "oppinut: toipuu nopeammin")
	var other := _heavy()
	await get_tree().physics_frame
	assert_eq(other._learn_fx("recover_mult"), 1.0, "oppiminen on yksilökohtaista")


func test_noise_event_sends_idle_enemy_to_investigate() -> void:
	var e := _heavy()
	await get_tree().physics_frame
	e.state = Enemy.S.IDLE
	e.global_position = Vector3.ZERO
	var n := Awareness.broadcast(get_tree(), "noise", Vector3(5, 0, 0), null, "")
	if e.dormant or e.is_giant:
		return
	assert_eq(e.state, Enemy.S.SEARCH)
	assert_eq(e._search_pos, Vector3(5, 0, 0))
	assert_gte(n, 1)


func test_discovery_data_is_complete() -> void:
	var dd: Dictionary = DataDB.discoveries
	for k in dd["kinds"]:
		assert_true(dd.has(k), "kind %s tarvitsee tekstit" % k)
	assert_gt((dd["lore"] as Array).size(), 5)
	assert_true(DataDB.survival["discoveries"].has("rockfall"))


func test_new_skills_and_conditions_exist() -> void:
	for id in ["pack_back", "stone_arm", "light_sleeper", "ceiling_ear", "curious_gut", "heavy_feeder"]:
		assert_true(DataDB.skills.has(id), id)
	assert_true(Input.is_action_pressed("throw") == false and InputMap.has_action("throw"), "heiton näppäin on olemassa")


func test_heavy_meal_scales_nutrition() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	run.hunger = 10.0
	var base := float(run.items["raw_meat"]["hunger"])
	run.eat("raw_meat", "", 2.0)
	assert_almost_eq(run.hunger, 10.0 + base * 2.0, 0.01)
