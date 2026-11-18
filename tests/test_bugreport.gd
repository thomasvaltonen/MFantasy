extends GutTest
## F8-bugiraportti: tallentaa sijainnin, kameran suunnan, alueen, siemenen ja ajan; raportin voi lukea takaisin.

func test_report_contains_position_camera_region_seed_and_time() -> void:
	GameState.new_world(4242)
	var room: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	BugReport.dir_override = "user://test_bugreports"
	var dir := BugReport.capture(get_tree())
	assert_ne(dir, "", "raportti tallentui")
	var r := BugReport.read(dir)
	for k in ["time", "region", "seed", "play_seconds", "player_pos", "camera_pos", "camera_dir"]:
		assert_true(r.has(k), k)
	assert_eq(int(r["seed"]), 4242)
	assert_eq((r["player_pos"] as Array).size(), 3)
	assert_eq(BugReport.latest(), dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute("user://test_bugreports")
	BugReport.dir_override = ""
