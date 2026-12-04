extends GutTest
## Yhteisö ulkona (world/own_camp.gd): pelaaja liittyy goblinien leiriin, jonka tuli on yhteisön tuli (valonlähde, lepo),
## asukkaat ilmestyvät tulen ääreen eivätkä seuraa pelaajaa, kiinni jäänyt asukas näkyy vain perustamisen jälkeen.

var region: Region


func before_all() -> void:
	GameState.saving_enabled = false
	GameState.new_world(31)
	region = Region.new()
	add_child(region)
	region.build("r6", true)


func after_all() -> void:
	region.free()
	GameState.saving_enabled = true


func _camp() -> OwnCamp:
	return region.outdoor.own_camp


func _triggers() -> Array:
	var out: Array = []
	for t in _camp().find_children("*", "DialogueTrigger", true, false):
		out.append((t as DialogueTrigger).dialogue_id)
	return out


func test_joining_happens_at_the_goblin_camp_and_needs_no_cold_rings() -> void:
	assert_not_null(_camp())
	assert_eq(_camp().sites.keys(), ["ember_camp"], "ainoa paikka on goblinien leiri")
	assert_true(DataDB.community["sites"].has("ember_camp"))
	assert_eq(_camp().find_children("*", "DialogueTrigger", true, false).size(), 0, "ei kylmiä nuotiokehiä")
	assert_null(_camp().fire_light)


func test_founding_lights_the_fire_and_residents_gather() -> void:
	var sid := str(_camp().sites.keys()[0])
	assert_true(Community.found(GameState.world, sid))
	_camp().rebuild()
	await get_tree().process_frame
	assert_not_null(_camp().fire_light, "tuli palaa")
	assert_true(_camp().fire_light.is_in_group("light_sources"))
	assert_has(_triggers(), "own_fire")
	assert_eq(_camp().fire_light, region.outdoor.ember_light, "yhteisön tuli on leirin tuli")
	assert_true(_camp().residents.has("stranded"), "kiinni jäänyt näkyy perustamisen jälkeen")
	Community.invite(GameState.world, "ember_crafter")
	Community.invite(GameState.world, "ember_tracker")
	_camp().rebuild()
	await get_tree().process_frame
	assert_true(_camp().residents.has("ember_crafter"))
	assert_true(_camp().residents.has("ember_tracker"))
	assert_false(_camp().residents.has("stranded"), "pelastettu on nyt leirissä")
	var fire: Vector3 = _camp().fire_light.global_position
	for rid in ["ember_crafter", "ember_tracker"]:
		assert_lt((_camp().residents[rid] as Node3D).global_position.distance_to(fire), 6.0, "%s on tulen ääressä" % rid)
	assert_gte(int(Community.state(GameState.world)["stage"]), 1)
	assert_eq(str(Community.state(GameState.world)["path"]), "goblin")


func test_a_pack_comes_to_the_fire_and_defending_it_gives_influence() -> void:
	if _camp().fire_light == null:
		Community.found(GameState.world, str(_camp().sites.keys()[0]))
		_camp().rebuild()
		await get_tree().process_frame
	var n := _camp().raid(1)
	assert_gt(n, 0, "lauma tulee")
	for e in _camp().raiders:
		assert_lt((e as Enemy).route[0].distance_to(_camp().fire_light.global_position), 6.0, "kohti tulta")
	var before := Community.influence(GameState.world)
	for e in _camp().raiders.duplicate():
		(e as Enemy).queue_free()
	await get_tree().create_timer(1.3).timeout
	assert_eq(_camp().raiders.size(), 0)
	assert_gt(Community.influence(GameState.world), before, "puolustus antaa valtaa")
