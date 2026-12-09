extends GutTest


func test_authored_discoveries_each_reward_once_across_save_restore() -> void:
	GameState.new_run(1)
	var run := GameState.run
	var region := DataDB.region_def(str(DataDB.regions["start_region"]))
	var authored: Array = region["landmarks"].filter(func(entry: Dictionary) -> bool: return entry.has("discovery"))
	assert_true(authored.size() >= 2)
	assert_true(run.discover("obj_landmark"))
	assert_false(run.discover("obj_landmark"))

	for entry: Dictionary in authored:
		var landmark := Landmark.new()
		autofree(landmark)
		landmark.kind = str(entry["kind"])
		landmark.inspect_id = str(entry["discovery"])
		assert_gt(landmark.appraise_lines(2).size(), 1)
		assert_eq(run.discovery_tier("obj_landmark"), "observation")
		assert_true(run.discover("obj_landmark", landmark.inspect_id))
		assert_false(run.discover("obj_landmark", landmark.inspect_id))

	var saved := Save.serialize(run, 1)
	Save.restore(run, saved)
	for entry: Dictionary in authored:
		assert_false(run.discover("obj_landmark", str(entry["discovery"])))
