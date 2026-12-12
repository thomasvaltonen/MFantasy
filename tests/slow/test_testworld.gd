extends GutTest
## Testimaailma: oma kohtaus, ei WorldStatea, maailmatallennusta tai ekosysteemiä; asemat rakentuvat.

func test_test_world_builds_stations_without_saving() -> void:
	GameState.world = null
	var before := FileAccess.file_exists(WorldState.path_override if WorldState.path_override != "" else WorldState.PATH)
	var tw: TestWorld = load("res://world/test_world/test_world.tscn").instantiate()
	add_child_autofree(tw)
	for _i in 5:
		await get_tree().physics_frame
	assert_not_null(tw.player)
	assert_false(GameState.autosave_enabled, "testimaailma ei tallenna")
	assert_false(GameState.autosave(), "autosave ei kirjoita mitään")
	assert_eq(tw.get_tree().get_nodes_in_group("nests").size(), 2, "väijytys- ja lepoaseman paikkamerkkipesät")
	assert_gte(TestWorld.STATIONS.size(), 3, "asemia on")
	assert_eq(FileAccess.file_exists(WorldState.path_override if WorldState.path_override != "" else WorldState.PATH), before, "maailmatiedostoa ei luotu")
	tw.queue_free()
	await get_tree().process_frame
	assert_true(GameState.autosave_enabled, "autosave palautuu testimaailmasta poistuttaessa")
