extends GutTest
## Uudelleenasutus: kuollut kulkija korvautuu ajan kuluessa tulijalla muualta; ainutkertaiset (ei lisäänny) eivät palaa; tulijat eivät ilmesty pelaajan lähelle.

func _defs() -> Array:
	return DataDB.region_def("r1")["wanderers"]


func _renewable_id() -> String:
	for w in _defs():
		if float(Ecology.species(str(w["species"])).get("birth_per_hour", 0.0)) > 0.0:
			return str(w["id"])
	return ""


func _unique_id() -> String:
	for w in _defs():
		if float(Ecology.species(str(w["species"])).get("birth_per_hour", 0.0)) <= 0.0:
			return str(w["id"])
	return ""


func test_dead_wanderer_returns_after_delay_but_not_before() -> void:
	GameState.new_world(11)
	var w := GameState.world
	var wid := _renewable_id()
	assert_ne(wid, "")
	var st := w.region("r1")
	st["wanderers_dead"] = [wid]
	st["wanderers_dead_at"] = {wid: 10.0}
	w.game_hours = 20.0
	assert_eq(Ecosystem.resettle_hour(w, "r1", _defs()).size(), 0, "liian aikaisin: ei vielä")
	w.game_hours = 10.0 + float(DataDB.ecology["resettle"]["after_h"]) + 1.0
	var back := Ecosystem.resettle_hour(w, "r1", _defs())
	assert_true(wid in back, "tulija saapuu")
	assert_false(wid in st["wanderers_dead"])
	assert_true(wid in st["wanderers_arriving"], "tulijat odottavat sisäänpääsyä siirtymän kautta")


func test_unique_creatures_do_not_return() -> void:
	GameState.new_world(12)
	var w := GameState.world
	var uid := _unique_id()
	if uid == "":
		pass_test("alueella ei ole ainutkertaista kulkijaa")
		return
	var st := w.region("r1")
	st["wanderers_dead"] = [uid]
	st["wanderers_dead_at"] = {uid: 0.0}
	w.game_hours = 500.0
	assert_eq(Ecosystem.resettle_hour(w, "r1", _defs()).size(), 0)
	assert_true(uid in st["wanderers_dead"], "ainutkertainen pysyy kuolleena")


func test_arrival_enters_through_transition_away_from_player() -> void:
	GameState.new_world(13)
	var room: World = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var g := 0   # alueen rakennus etenee viipaleina (saapumispisteet ja kulkijat valmistuvat vasta lopussa): odota kuten läpipeluumittari
	while (room.region == null or not Events.enemy_died.is_connected(room.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var reg := room.region
	assert_not_null(reg, "alue on ryhmässä regions")
	var wid := _renewable_id()
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).wander_id == wid:
			(e as Enemy).queue_free()
	await get_tree().physics_frame
	GameState.world.region("r1")["wanderers_arriving"] = [wid]
	var far := reg.floor_at(float(reg.def["spawn"][0]), float(reg.def["spawn"][1]))   # herätyspaikka voi olla lähellä siirtymää: tulija ei ilmesty pelaajan näkyviin
	player.global_position = far + Vector3(0, 0.2, 0)
	reg.arrive_wanderers()
	await get_tree().physics_frame
	var found: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).wander_id == wid and not (e as Enemy).is_dead:
			found = e as Enemy
	assert_not_null(found, "tulija ilmestyi")
	if found != null:
		assert_gt(found.global_position.distance_to(player.global_position), float(DataDB.ecology["resettle"]["min_dist_from_player"]) - 1.0, "tulija ei synny pelaajan lähelle")
	assert_eq((GameState.world.region("r1")["wanderers_arriving"] as Array).size(), 0)
