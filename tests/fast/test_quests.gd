extends GutTest
## Tasks (core/quests.gd): data validates, deeds count before accepting, claiming pays out and raises standing.


func _world() -> WorldState:
	return WorldState.create(1, str(DataDB.regions["start_region"]))


func test_quest_data_is_valid() -> void:
	assert_eq(Quests.validate(), [] as Array[String])
	assert_eq(Dialogue.validate_all(DataDB.dialogue), [] as Array[String])


func test_deeds_count_before_the_task_is_taken() -> void:
	var w := _world()
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	assert_eq(Quests.state(w, run, "road_wolves"), Quests.OFFERED)
	for i in 3:
		Quests.record_kill(w, "gray_wolf")
	assert_eq(Quests.state(w, run, "road_wolves"), Quests.READY)
	assert_true(Quests.claim(w, run, "road_wolves"))
	assert_eq(Quests.state(w, run, "road_wolves"), Quests.CLAIMED)
	assert_eq(Quests.standing(w), 1)


func test_later_tasks_wait_for_standing_and_earlier_ones() -> void:
	var w := _world()
	assert_eq(Quests.state(w, null, "road_beast"), Quests.NONE, "needs a known adventurer")
	assert_eq(Quests.state(w, null, "deep_fire"), Quests.NONE, "needs the earlier camp tasks")
	for id in ["mine_vermin", "winter_stores", "road_wolves", "lost_carts"]:
		(w.flags.get_or_add("quests", {}) as Dictionary)[id] = "done"
	assert_eq(Quests.rank(w), 2)
	assert_eq(Quests.state(w, null, "road_beast"), Quests.OFFERED)


func test_delivery_takes_the_goods() -> void:
	var w := _world()
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Quests.accept(w, "ember_food")
	assert_eq(Quests.state(w, run, "ember_food"), Quests.ACTIVE)
	run.pouch["raw_meat"] = 6
	assert_true(Quests.claim(w, run, "ember_food"))
	assert_eq(int(run.pouch["raw_meat"]), 1)


func test_a_found_place_starts_its_task_and_story_marks_steer_tasks() -> void:
	var w := _world()
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	var old_w := GameState.world
	var old_r := GameState.run
	GameState.world = w
	GameState.run = run
	Quests.record_visit(w, "overturned_cart")
	assert_true(Quests.accepted(w, "cart_trail"), "seeing the place starts the task without a giver")
	Quests.record_visit(w, "bandit_hideout")
	assert_eq(Quests.state(w, run, "cart_trail"), Quests.READY)
	assert_true(Quests.claim(w, run, "cart_trail"))
	assert_eq(Quests.state(w, run, "hideout_goods"), Quests.OFFERED)
	run.counters["hideout_bandits"] = 3.0
	assert_eq(Quests.state(w, run, "hideout_goods"), Quests.READY, "a counter goal counts the run's counter")
	Quests.set_story(w, "bandit_deal", 1.0)
	var w2 := _world()
	GameState.world = w2
	(w2.flags.get_or_add("quests", {}) as Dictionary)["cart_trail"] = "done"
	Quests.set_story(w2, "bandit_deal", 1.0)
	assert_eq(Quests.state(w2, run, "hideout_goods"), Quests.NONE, "a deal with the robbers closes the task")
	assert_true(Conditions.evaluate({"story": "bandit_deal", "gte": 1}, run.ctx()), "story marks are a condition source")
	GameState.world = old_w
	GameState.run = old_r


func test_wanderers_can_keep_hours_and_seeded_chances() -> void:
	var w := _world()
	var old_w := GameState.world
	GameState.world = w
	w.game_hours = 12.0
	assert_false(Region.wanderer_present({"id": "a", "hours": [20, 5]}), "night-only wanderer is away at noon")
	w.game_hours = 23.0
	assert_true(Region.wanderer_present({"id": "a", "hours": [20, 5]}))
	var seen := 0
	for i in 200:
		if Region.wanderer_present({"id": "w%d" % i, "chance": 0.5}):
			seen += 1
	assert_between(seen, 60, 140, "about half appear")
	assert_eq(Region.wanderer_present({"id": "w7", "chance": 0.5}), Region.wanderer_present({"id": "w7", "chance": 0.5}), "same world, same road")
	GameState.world = old_w


func test_the_smoke_names_a_form_the_current_one_can_grow_into() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	run.form_id = "goblin_weak"
	var hints: Array = []
	for fid in DataDB.forms:
		if "goblin_weak" in (DataDB.forms[fid].get("from", []) as Array):
			hints.append(str(DataDB.forms[fid].get("hint", "")))
	var said := Dialogue.rite_hint(run)
	assert_true(hints.any(func(h: String) -> bool: return said.contains(h)) or said.contains("cannot read"), said)


func test_a_search_counts_only_after_the_task_is_taken() -> void:
	var w := _world()
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Quests.record_visit(w, "child_hollow")   # kävi paikalla ennen tehtävää: ei löytöä
	Quests.accept(w, "lost_child")
	assert_eq(Quests.state(w, run, "lost_child"), Quests.ACTIVE)
	Quests.record_visit(w, "child_hollow")
	assert_eq(Quests.state(w, run, "lost_child"), Quests.READY)


func test_villagers_keep_a_daily_rhythm() -> void:
	var v := Villager.new()
	var work := [Vector3(1, 0, 0), Vector3.ZERO, "work"]
	var idle := [Vector3(2, 0, 0), Vector3.ZERO, "idle"]
	var inn_seat := [Vector3(9, 0, 9), Vector3.ZERO, "idle"]
	v.spots = [work, idle]
	v.evening = [inn_seat]
	assert_eq(v.pick_spot(18.5), inn_seat, "evenings at the inn")
	var works := 0
	for i in 40:
		if v.pick_spot(8.0) == work:
			works += 1
	assert_gt(works, 20, "mornings mostly at work")
	v.wary = true
	assert_ne(v.pick_spot(18.5), inn_seat, "a wary village stays out of the inn")
	v.free()


func test_the_forest_feud_has_four_endings_and_a_story_can_undo_a_decision() -> void:
	var ends := {}
	for did in ["village_hunter", "own_tracker"]:
		for nid in DataDB.dialogue["dialogues"][did]["nodes"]:
			for ch in DataDB.dialogue["dialogues"][did]["nodes"][nid].get("choices", []):
				for e in ch.get("do", []):
					if str(e.get("story", "")) == "feud_end":
						ends[int(e["set"])] = true
	assert_eq(ends.keys().size(), 4, "camp side, village side, shared woods, a lie to both")
	var w := _world()
	Community.found(w, "ember_camp")
	Community.decide(w, "traps", 1)
	Community.decide(w, "traps", 0)
	assert_eq(Community.decision(w, "traps"), 1, "a council decision stays")
	Community.decide(w, "traps", 0, true)
	assert_eq(Community.decision(w, "traps"), 0, "a story consequence can undo it")


func test_road_events_roll_together_and_keep_their_hours() -> void:
	var w := _world()
	GameState.world = w
	var group: Array = []
	for wd in DataDB.region_def("r6")["strip"]["wanderers"]:
		if str(wd.get("chance_key", "")) == "robbery":
			group.append(wd)
	assert_eq(group.size(), 3)
	w.game_hours = 12.0
	var first := Region.wanderer_present(group[0])
	for wd in group:
		assert_eq(Region.wanderer_present(wd), first, "a road event appears whole or not at all")
	w.game_hours = 2.0
	for wd in group:
		assert_false(Region.wanderer_present(wd), "the robbery happens by day")
	GameState.world = null
