extends GutTest
## Oma leiri ulkona (world/own_camp.gd): ehdokaspaikat kylminä nuotiokehinä, perustaminen sytyttää valitun (valonlähde, lepo),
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


func test_sites_are_cold_rings_before_founding() -> void:
	assert_not_null(_camp())
	assert_eq(_camp().sites.size(), (DataDB.community["sites"] as Dictionary).size(), "jokainen data-paikka on maailmassa")
	for sid in _camp().sites:
		assert_has(_triggers(), "camp_site_" + str(sid))
		assert_true(Dialogue.exists("camp_site_" + str(sid)))
	assert_null(_camp().fire_light)
	for sid in _camp().sites:   # paikka on tasainen
		var c: Vector2 = _camp().sites[sid]
		var lo := INF
		var hi := -INF
		for o in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
			var g: Variant = region.outdoor.ground_at(c.x + o.x, c.y + o.y)
			lo = minf(lo, (g as Vector3).y)
			hi = maxf(hi, (g as Vector3).y)
		assert_lt(hi - lo, 0.6, "%s on tasainen" % sid)


func test_founding_lights_the_fire_and_residents_gather() -> void:
	var sid := str(_camp().sites.keys()[0])
	assert_true(Community.found(GameState.world, sid))
	_camp().rebuild()
	await get_tree().process_frame
	assert_not_null(_camp().fire_light, "tuli palaa")
	assert_true(_camp().fire_light.is_in_group("light_sources"))
	assert_has(_triggers(), "own_fire")
	assert_does_not_have(_triggers(), "camp_site_" + sid, "perustettua ei voi perustaa uudelleen")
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
