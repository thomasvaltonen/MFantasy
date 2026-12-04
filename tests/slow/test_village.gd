extends GutTest
## Kylä: asukkaita kulkee ja yöksi ne menevät sisään; vartijat ovat ainoat vahingoitettavat eivätkä aloita.


func test_village_has_residents_and_passive_guards() -> void:
	GameState.new_world(4321)
	GameState.world.current_region = "r6"
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var early: Player = null
	for _i in 120:
		await get_tree().physics_frame
		if early == null:
			early = get_tree().get_first_node_in_group("player") as Player
		if early != null:
			early.set_physics_process(false)
			early.global_position = Vector3(-60, 40, -60)   # kaukana, ettei kylä näe vielä
	var villagers := get_tree().get_nodes_in_group("villagers")
	assert_eq(villagers.size(), 13, "12 asukasta ja majatalon isäntä")
	var inn := get_tree().get_first_node_in_group("inns") as Inn
	assert_not_null(inn, "kylässä on sisätila")
	if inn != null:
		var keeper: Array = villagers.filter(func(v: Node) -> bool: return (v as Villager).keeper)
		assert_eq(keeper.size(), 1)
		var region := inn.get_parent().get_parent() as Region
		var door := inn.global_transform * inn.door_local
		var seat: Vector3 = inn.global_transform * (inn.inside_spots[0][0] as Vector3)   # pöydän vieri (isännän oma vartalo peittää tiskin takaisen kohdan verkosta)
		var path := NavigationServer3D.map_get_path(region.nav_maps[0], door, seat, true)
		assert_gt(path.size(), 1, "oviaukosta pääsee navigointiverkkoa sisään")
		if path.size() > 1:
			assert_lt(path[path.size() - 1].distance_to(seat), 1.2, "reitti päättyy pöydän viereen")
	var guards: Array = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return (n as Enemy).monster_id == "village_guard")
	assert_eq(guards.size(), 2)
	for v in villagers:
		assert_false(v is Enemy, "asukasta ei voi vahingoittaa")
	for g in guards:
		assert_false((g as Enemy).provoked)
		assert_eq((g as Enemy).temper_of(), "passive")
	var start: Array = villagers.map(func(v: Node) -> Vector3: return (v as Node3D).global_position)
	for _i in 900:
		await get_tree().process_frame
	var moved := 0
	for i in villagers.size():
		if (villagers[i] as Node3D).global_position.distance_to(start[i]) > 1.0:
			moved += 1
	assert_gt(moved, 2, "asukkaat liikkuvat")

	# huppupäinen ja kaukana: kulkija; paljaana lähellä: tunnistetaan, asukkaat pakenevat ja vartijat käyvät kimppuun
	var watch: VillageWatch = room.region.get_node("VillageWatch")
	var player := get_tree().get_first_node_in_group("player") as Player
	var calm_range := watch.recognise_range(player)
	GameState.run.flags["hooded"] = true
	assert_lt(watch.recognise_range(player), calm_range, "huppu lyhentää tunnistusetäisyyttä")
	GameState.run.flags["hooded"] = false
	var v := villagers[0] as Villager
	if v.is_inside():
		v._set_inside(false)
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.global_position = v.global_position + v.facing_dir() * 3.0
	for _i in 200:
		await get_tree().physics_frame
		player.global_position = v.global_position + v.facing_dir() * 3.0
		if watch.alarmed:
			break
	assert_true(watch.alarmed, "tunnistettiin")
	for g in guards:
		assert_true((g as Enemy).provoked, "vartija käy kimppuun")

	# kylä muistaa: valpas tunnistaa kauempaa, tila tallentuu ja rauhoittuu vasta ajan kuluessa
	assert_true(watch.mind.is_wary())
	assert_gt(watch.recognise_range(player), calm_range * 1.2, "valpas kylä näkee kauemmas")
	assert_true((GameState.world.region("r6")["village"] as Dictionary).has("mind"))
	var h := GameState.world.game_hours
	watch.mind.tick(h + 1.0)
	assert_true(watch.mind.is_wary(), "ei unohda tunnissa")
	watch.mind.tick(h + 60.0)
	watch.mind.tick(h + 120.0)
	assert_false(watch.mind.is_wary(), "ajan myötä rauhoittuu")

	# vaihtokauppa vain huppupäiselle ja vain, kun kylä on rauhassa
	var run := GameState.run
	run.pouch["glow_mushroom"] = 7
	run.flags["hooded"] = true
	run.flags["village_wary"] = false
	var talk := Dialogue.new("village_keeper")
	var texts := func() -> Array: return talk.choices().map(func(c: Dictionary) -> String: return c["text"])
	assert_has(texts.call(), "Let us trade.")
	talk.choose(0)
	var before := run.equipment.bag.size()
	talk.choose(0)
	assert_eq(int(run.pouch["glow_mushroom"]), 2, "maksu otettiin")
	assert_eq(run.equipment.bag.size(), before + 1, "tavara saatiin")
	run.flags["village_wary"] = true
	talk = Dialogue.new("village_keeper")
	talk.choose(0)
	assert_eq(talk.node_id, "refuse", "valpas kylä kieltäytyy")

