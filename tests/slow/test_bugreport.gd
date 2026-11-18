extends GutTest
## F8-bugiraportti: tallentaa sijainnin, kameran suunnan, alueen, siemenen ja ajan; raportin voi lukea takaisin.

func test_report_contains_position_camera_region_seed_and_time() -> void:
	GameState.new_world(4242)
	var room: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	BugReport.dir_override = "user://test_bugreports"
	var dir := BugReport.capture(get_tree(), "testiteksti")
	assert_ne(dir, "", "raportti tallentui")
	var r := BugReport.read(dir)
	for k in ["time", "region", "seed", "play_seconds", "player_pos", "camera_pos", "camera_dir"]:
		assert_true(r.has(k), k)
	assert_eq(int(r["seed"]), 4242)
	assert_eq((r["player_pos"] as Array).size(), 3)
	assert_eq(str(r["note"]), "testiteksti", "teksti tallentuu samaan raporttiin")
	assert_eq(BugReport.latest(), dir)
	var items := BugReport.list()
	assert_eq(items.size(), 1)
	assert_eq(str(items[0]["note"]), "testiteksti")
	assert_eq(str(items[0]["region"]), str(r["region"]))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute("user://test_bugreports")
	BugReport.dir_override = ""


func test_prompt_pauses_saves_note_on_enter_and_none_on_escape() -> void:
	BugReport.dir_override = "user://test_bugreports2"
	var p := BugPrompt.new()
	add_child_autofree(p)
	await get_tree().process_frame
	assert_true(get_tree().paused, "peli pysähtyy kentän ajaksi")
	p._finish("tekstiä")
	assert_false(get_tree().paused, "peli jatkuu")
	var p2 := BugPrompt.new()
	add_child_autofree(p2)
	await get_tree().process_frame
	await get_tree().create_timer(1.1).timeout   # eri aikaleima
	p2._finish("")
	var notes: Array = []
	for it in BugReport.list():
		notes.append(it["note"])
	assert_true("tekstiä" in notes and "" in notes, str(notes))
	for it in BugReport.list():
		for f in DirAccess.get_files_at(it["dir"]):
			DirAccess.remove_absolute(it["dir"] + "/" + f)
		DirAccess.remove_absolute(it["dir"])
	DirAccess.remove_absolute("user://test_bugreports2")
	BugReport.dir_override = ""


func test_game_keys_do_not_act_while_typing_and_game_stays_paused() -> void:
	GameState.new_world(99)
	var room: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	var hud: Hud = room.hud
	var p := BugPrompt.new()
	room.add_child(p)
	await get_tree().process_frame
	assert_true(BugPrompt.typing)
	assert_true(get_tree().paused)
	for action in ["evolve", "menu", "map", "retry"]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = true
		hud._input(ev)
	assert_true(get_tree().paused, "V, Tab, M eivät avaa tai sulje mitään eivätkä poista pysäytystä kirjoittaessa")
	p._finish("")
	assert_false(BugPrompt.typing)
	assert_false(get_tree().paused)
