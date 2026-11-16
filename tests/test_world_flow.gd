extends GutTest
## Maailma-kohtaus: alueen lataus, siirtymät, pysyvät muutokset ja autosave.

var world: World


func before_each() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	await get_tree().physics_frame
	await get_tree().physics_frame


func after_each() -> void:
	Fx.reset()


func test_start_region_is_populated_and_has_player() -> void:
	assert_not_null(world.player)
	assert_eq(world.region.id, "r1")
	assert_gt(get_tree().get_nodes_in_group("enemies").size(), 4)
	assert_gt(get_tree().get_nodes_in_group("pickups").size(), 4)
	assert_gt(get_tree().get_nodes_in_group("transitions").size(), 0)


func test_killed_enemy_stays_dead_after_region_reload() -> void:
	var victim: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).world_id >= 0:
			victim = e
			break
	assert_not_null(victim)
	var vid := victim.world_id
	victim.take_hit(9999.0, world.player.global_position, 0.0, false, false)
	await get_tree().physics_frame
	var ids: Array = []
	for e in GameState.world.region("r1")["enemies"]:
		ids.append(int(e["id"]))
	assert_false(vid in ids, "kuollut vihollinen poistettu WorldStatesta")
	# lataa alue uudelleen
	GameState.autosave()
	world.remove_child(world.region)
	world.region.free()
	world._enter_region("r1", "")
	for e in get_tree().get_nodes_in_group("enemies"):
		assert_ne((e as Enemy).world_id, vid, "kuollut vihollinen ei palaa")


func test_picked_item_stays_gone() -> void:
	var pk: Pickup = null
	for p in get_tree().get_nodes_in_group("pickups"):
		if (p as Pickup).world_id >= 0:
			pk = p
			break
	assert_not_null(pk)
	var wid := pk.world_id
	pk.consume()
	for it in GameState.world.region("r1")["items"]:
		assert_ne(int(it["id"]), wid)


func test_transition_moves_player_to_next_region_and_back() -> void:
	var t: Transition
	for x in get_tree().get_nodes_in_group("transitions"):
		t = x
		break
	assert_not_null(t)
	world._on_transition(t)
	var guard := 0
	while (world._traveling or world.region.id != "r2") and guard < 2000:
		await get_tree().process_frame
		guard += 1
	assert_eq(world.region.id, "r2", "siirtymä vie seuraavalle alueelle")
	assert_eq(GameState.world.current_region, "r2")
	var arrive: Vector3 = world.region.arrival["from_r1"]
	assert_lt(world.player.global_position.distance_to(arrive), 3.0, "pelaaja saapuu sisääntulopisteeseen")
	assert_true(WorldState.exists(), "autosave kirjoitti maailman")
	# takaisin
	var back: Transition
	for x in get_tree().get_nodes_in_group("transitions"):
		if (x as Transition).def["id"] == "from_r1":
			back = x
	world._on_transition(back)
	guard = 0
	while (world._traveling or world.region.id != "r1") and guard < 2000:
		await get_tree().process_frame
		guard += 1
	assert_eq(world.region.id, "r1")


func test_continue_restores_same_world() -> void:
	var seed_before := GameState.world.world_seed
	var enemies_before := (GameState.world.region("r1")["enemies"] as Array).size()
	GameState.autosave()
	GameState.world = null
	assert_true(GameState.load_world())
	assert_eq(GameState.world.world_seed, seed_before)
	assert_eq((GameState.world.region("r1")["enemies"] as Array).size(), enemies_before)


func test_new_goblin_keeps_world_and_counts_generation() -> void:
	var seed_before := GameState.world.world_seed
	var gen_before := GameState.world.generation
	var kills: Array = (GameState.world.region("r1")["enemies"] as Array).duplicate()
	GameState.new_goblin()
	assert_eq(GameState.world.world_seed, seed_before)
	assert_eq(GameState.world.generation, gen_before + 1)
	assert_eq((GameState.world.region("r1")["enemies"] as Array).size(), kills.size(), "maailma ei nollaudu")
	assert_eq(GameState.run.progression.level, 1, "uusi goblin aloittaa heikkona")
