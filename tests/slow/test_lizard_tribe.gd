extends GutTest
## r3 liskojen heimopesä (docs/suunnitelma_heimot.md kohta 7): hydra johtaa, heimo kattaa eteläpuoliskon (noin 10 tilaa, kolme
## siirtokuntaa sotureineen); hämähäkkiheimo asuu luoteisnurkassa.

var reg: Region


func before_all() -> void:
	GameState.new_world(4343)
	GameState.warm_neighbors = false
	GameState.world.current_region = "r3"
	reg = Region.new()
	add_child(reg)
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	reg.build("r3")
	var waited := 0
	while not done[0] and waited < 20000:
		await get_tree().process_frame
		waited += 1
	for _i in 10:
		await get_tree().physics_frame


func after_all() -> void:
	reg.queue_free()


func _mine() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return reg.is_ancestor_of(n) and not (n as Enemy).is_dead)


func test_the_lizard_tribe_is_large_and_spread_over_the_south() -> void:
	assert_eq(DataDB.region_def("r3")["spaces"].size(), 24, "r3:lla on 24 tilaa")
	var tribe := _mine().filter(func(e: Enemy) -> bool: return e.faction_id() == "wyrm" and e.has_meta("tribe_of"))
	assert_gte(tribe.size(), 22, "heimossa on paljon jäseniä (%d)" % tribe.size())
	var colonies := tribe.filter(func(e: Enemy) -> bool: return e.monster_id == "crest_lizard" and str(e.get_meta("tribe_role", "")) == "colony")
	assert_eq(colonies.size(), 3, "kolmessa siirtokunnassa on soturi")
	var south := tribe.filter(func(e: Enemy) -> bool: return (e as Enemy).global_position.z < -30.0)
	assert_gte(south.size(), tribe.size() - 2, "heimo asuu eteläpuoliskolla")


func test_the_spider_tribe_lives_in_the_north_west_corner() -> void:
	var web := _mine().filter(func(e: Enemy) -> bool: return e.faction_id() == "weavers" and e.has_meta("tribe_of") and str(e.get_meta("tribe_role", "")) != "gatherers")
	assert_gt(web.size(), 0)
	for e in web:
		var p: Vector3 = (e as Enemy).global_position
		assert_true(p.x < 0.0 and p.z > 5.0, "hämähäkkiheimo luoteisnurkassa: %s %s" % [e.monster_id, str(p)])
