extends GutTest
## r2 hämähäkkien heimopesä (docs/plans/ecology/suunnitelma_heimot.md): emo ja kuningatar, laaja hierarkia, kuningattaren kuolema herättää emon,
## golemvartio suuttuu, kun pelaaja tuo hämähäkkejä sen luo (ensin hämähäkit, sitten pelaaja).

var reg: Region


func before_all() -> void:
	GameState.new_world(4242)
	GameState.warm_neighbors = false
	GameState.world.current_region = "r2"
	reg = Region.new()
	add_child(reg)
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	reg.build("r2")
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


func _giant(sp: String) -> Enemy:
	for e in _mine():
		if (e as Enemy).monster_id == sp:
			return e
	return null


func test_mother_and_queen_live_here_and_spiders_are_everywhere() -> void:
	assert_not_null(_giant("elder_spider"), "emo asuu r2:lla")
	assert_not_null(_giant("widow_giant"), "kuningatar asuu r2:lla")
	var spiders := _mine().filter(func(e: Enemy) -> bool: return e.faction_id() == "weavers")
	assert_gte(spiders.size(), 35, "hämähäkkejä on laajasti (%d)" % spiders.size())
	var kinds := {}
	for e in spiders:
		kinds[(e as Enemy).monster_id] = true
	# Check the approved roster explicitly so additional species cannot mask a missing role.
	var expected := ["slag_spider", "elder_spider", "widow_giant", "rock_spider",
		"brood_warden", "glow_spider", "reaver_spider", "shade_spider"]
	for id in expected:
		assert_true(kinds.has(id), "%s is represented in the hierarchy" % id)
	var reavers := spiders.filter(func(e: Enemy) -> bool: return e.monster_id == "reaver_spider" and str(e.get_meta("tribe_role", "")) == "colony")
	assert_eq(reavers.size(), 3, "kolmessa siirtokunnassa on soturi")
	for e in spiders:
		if (e as Enemy).monster_id == "shade_spider":
			assert_true(e.has_meta("tribe_of"), "kultainen taikahämähäkki on vain hovissa, ei reunoilla")
	var r5_elders: Array = DataDB.region_def("r5").get("giants", []).filter(func(g: Dictionary) -> bool: return g["species"] == "elder_spider")
	assert_true(r5_elders.is_empty(), "emo ei ole enää r5:llä")


func test_killing_the_queen_wakes_and_enrages_the_mother() -> void:
	var elder := _giant("elder_spider")
	var widow := _giant("widow_giant")
	assert_false(elder.provoked)
	widow.killed_by_player = true
	reg._on_enemy_killed(widow)
	assert_true(elder.provoked, "emo herää")
	assert_true(elder.enraged, "emo raivostuu")


func test_golem_watch_turns_on_spiders_brought_by_the_player_first() -> void:
	var golems := _mine().filter(func(e: Enemy) -> bool: return e.has_meta("watch_against"))
	assert_eq(golems.size(), 3, "vartiossa on johtaja ja kaksi nuorta")
	var g: Enemy = golems[0]
	var spider := _mine().filter(func(e: Enemy) -> bool: return e.monster_id == "slag_spider").front() as Enemy
	assert_false(g._border_breach(spider), "kaukana oleva hämähäkki ei suututa")
	var centre: Vector3 = g.get_meta("watch_center")
	spider.global_position = centre + Vector3(3, 0.2, 0)
	assert_true(g._border_breach(spider), "vartion luo tuotu hämähäkki")
	g._border_anger(spider)
	for e in golems:
		assert_true((e as Enemy).provoked, "koko vartio suuttuu myös pelaajalle")
	assert_eq(golems[1]._prey, spider, "kohteena ensin hämähäkki")
	assert_false(Factions.at_war("stone_kin", "weavers"), "ei sotaa: vain jännite")

