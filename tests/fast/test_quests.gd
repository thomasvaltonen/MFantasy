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
