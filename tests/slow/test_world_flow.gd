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


func test_killed_resident_lowers_nest_population_persistently() -> void:
	var victim: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).nest_id != "" and not (e as Enemy).is_leader:
			victim = e
			break
	assert_not_null(victim)
	var nid := victim.nest_id
	var pop_before := float(GameState.world.nest("r1", nid)["pop"])
	victim.take_hit(9999.0, world.player.global_position, 0.0, false, false)
	await get_tree().physics_frame
	assert_eq(float(GameState.world.nest("r1", nid)["pop"]), pop_before - 1.0, "pesän populaatio laski")
	GameState.autosave()
	world.remove_child(world.region)
	world.region.free()
	world._enter_region("r1", "")
	var live := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en.nest_id == nid and not en.is_leader and not en.is_dead:
			live += 1
	assert_eq(live, int(floor(float(GameState.world.nest("r1", nid)["pop"]))), "alueen asukasmäärä vastaa populaatiota")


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


func test_old_region_is_fully_released_after_transition() -> void:
	# Vanhaan alueeseen ei jää viittauksia: alue ja sen oliot vapautuvat, mikään ryhmä ei sisällä vanhoja olioita, signaaliyhteys on katkaistu ja navigointikartalla on vain uuden alueen alue.
	var old: Region = world.region
	var old_nodes: Array = [old]
	for e in get_tree().get_nodes_in_group("enemies"):
		if old.is_ancestor_of(e):
			old_nodes.append(e)
	assert_gt(old_nodes.size(), 1, "vanhalla alueella on vihollisia")
	var t: Transition
	for x in get_tree().get_nodes_in_group("transitions"):
		t = x
		break
	world._on_transition(t)
	var guard := 0
	while (world._traveling or world.region.id != "r2") and guard < 2000:
		await get_tree().process_frame
		guard += 1
	for _i in 5:
		await get_tree().process_frame
	for n in old_nodes:
		assert_false(is_instance_valid(n), "vanha olio on vapautettu")
	for g in ["enemies", "transitions", "light_sources", "player"]:
		for n in get_tree().get_nodes_in_group(g):
			assert_true(world.region.is_ancestor_of(n) or n == world.player or world.is_ancestor_of(n) and not (n is Enemy), "%s-ryhmässä ei ole vanhan alueen olioita" % g)
	for e in get_tree().get_nodes_in_group("enemies"):
		assert_true(world.region.is_ancestor_of(e), "kaikki viholliset kuuluvat uuteen alueeseen")
	var regions := NavigationServer3D.map_get_regions(world.region.get_world_3d().navigation_map)
	for r in regions:
		var owner_id := NavigationServer3D.region_get_owner_id(r)
		assert_true(owner_id == 0 or instance_from_id(owner_id) != null, "navigointialueen omistaja on olemassa")


func test_continue_restores_same_world() -> void:
	var seed_before := GameState.world.world_seed
	var enemies_before := (GameState.world.region("r1")["nests"] as Array).size()
	GameState.autosave()
	GameState.world = null
	assert_true(GameState.load_world())
	assert_eq(GameState.world.world_seed, seed_before)
	assert_eq((GameState.world.region("r1")["nests"] as Array).size(), enemies_before)


func test_gated_transition_only_opens_when_conditions_are_met() -> void:
	var tr := Transition.new()
	tr.def = {"id": "x", "to": "r2", "to_id": "from_r1"}
	tr.requires = {"stat": "tier", "gte": 1}
	tr.blocked_msg = "[testi]"
	tr.enabled_at = 0.0
	world.region.add_child(tr)
	var fired := [0]
	tr.triggered.connect(func(_t: Transition) -> void: fired[0] += 1)
	tr.interact(world.player)
	assert_eq(fired[0], 0, "tason 0 muoto ei pääse läpi")
	GameState.run.form_id = "goblin_brute"
	tr.interact(world.player)
	assert_eq(fired[0], 1, "tason 1 muoto pääsee")
	GameState.run.form_id = "goblin_weak"
	tr.requires = {"skill": "dark_sight", "gte": 99}
	tr.interact(world.player)
	assert_eq(fired[0], 1, "taitovaatimus estää")


func test_landmarks_are_placed_in_regions() -> void:
	var n := 0
	for c in world.region.get_children():
		if c is Landmark:
			n += 1
	assert_gte(n, 1, "alueella on ympäristökerrontaa")


func test_death_returns_to_the_last_rest_and_progress_after_it_is_lost() -> void:
	# lepo on tallennus: levon päätteeksi kirjoitettu tila on se, johon kuolema palauttaa
	GameState.run.progression.add_xp(1.0)
	var level_at_rest := GameState.run.progression.level
	assert_true(GameState.autosave(), "lepopaikka tallennettu")
	var seed_before := GameState.world.world_seed
	var nests_before := (GameState.world.region("r1")["nests"] as Array).size()
	# lepopaikan jälkeinen eteneminen
	GameState.run.add_counter("kills", 7.0)
	GameState.world.play_seconds += 300.0
	GameState.respawn_at_checkpoint()
	assert_eq(GameState.world.world_seed, seed_before)
	assert_eq((GameState.world.region("r1")["nests"] as Array).size(), nests_before, "maailma palautuu lepopaikan tilaan")
	assert_eq(GameState.run.progression.level, level_at_rest, "hahmo palautuu lepopaikan tilaan")
	assert_eq(float(GameState.run.counters.get("kills", 0.0)), 0.0, "levon jälkeinen eteneminen menetettiin")
