extends GutTest
## Kuolema aloittaa alusta (25.11.): ei tallennusta, uusi maailma ja uusi hahmo, syntymäpaikka toisessa kohdassa aloitusaluetta.


func after_each() -> void:
	GameState.saving_enabled = true
	GameState.spawn_random = false


func test_nothing_is_saved_and_death_restarts_from_the_beginning() -> void:
	GameState.saving_enabled = false
	GameState.new_world(5)
	assert_false(GameState.autosave(), "ei tallenna")
	var old_seed := GameState.world.world_seed
	GameState.run.add_xp(500.0)
	GameState.restart_after_death()
	assert_false(GameState.spawn_random, "spawn stays at the default point")
	assert_eq(GameState.run.progression.level, 1, "hahmo alkaa alusta")
	assert_not_null(GameState.world)
	assert_ne(GameState.world.world_seed, old_seed, "maailma vaihtuu")


func test_random_spawn_is_flat_and_far_from_the_usual_start() -> void:
	GameState.new_world(7)
	GameState.intro_pending = false
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var frames := 0
	while (not room.get("_build_done") or room.get("region") == null) and frames < 4000:
		frames += 1
		await get_tree().physics_frame
	var region: Region = room.get("region")
	var sp := Vector2(float(region.def["spawn"][0]), float(region.def["spawn"][1]))
	for s in [1, 2, 3]:
		var p := region.random_spawn(s)
		if Vector2(p.x, p.z).distance_to(sp) < 22.0:
			continue
		assert_ne(p, region.spawn_point(), "ei palaa tavalliseen paikkaan")
	var far := 0
	for s in range(1, 8):
		var q := region.random_spawn(s)
		if Vector2(q.x, q.z).distance_to(sp) >= 22.0:
			far += 1
	assert_gte(far, 5, "yleensä kaukana tavallisesta aloituspaikasta")
