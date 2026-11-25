extends GutTest
## Karttaikkuna: jokaisen alueen kartta piirtyy muodoista, yleiskartta näyttää käydyt alueet ja niiden tuntemattomat naapurit, ja kortin painaminen avaa alueen kartan.

## Kartta vain kerää tietoa: siirtymät ja naapurit näkyvät vasta, kun niiden luona on käyty.
func _explore_gates(rid: String) -> void:
	for t in DataDB.region_def(rid).get("transitions", []):
		Exploration.reveal(rid, Vector3(float(t["pos"][0]), 0.0, float(t["pos"][1])))


func before_each() -> void:
	GameState.new_world(77)
	GameState.world.current_region = "r1"
	GameState.world.region("r1")["visited"] = true
	_explore_gates("r1")


func test_every_region_map_builds_with_shapes_within_shader_limits() -> void:
	for rid in DataDB.regions["regions"]:
		var def := DataDB.region_def(str(rid))
		var mv := MapView.new()
		mv.def = def
		mv.show_player = false
		mv.size = Vector2(900, 600)
		add_child_autofree(mv)
		var art := mv.get_child(0) as CaveMapArt
		assert_gt(art.world_size.x, 1.0, "%s: kartan leveys" % rid)
		assert_gt(art.scale_px, 0.0, "%s: mittakaava" % rid)
		var cave: Dictionary = def["cave"]
		assert_lte(cave["halls"].size(), CaveMapArt.MAX_ELL, "%s: salit mahtuvat shaderiin" % rid)
		var segs := 0
		for t in cave["tubes"]:
			segs += t["points"].size() - 1
		assert_lte(segs, CaveMapArt.MAX_SEG, "%s: käytäväosat mahtuvat shaderiin" % rid)
		assert_lte(cave.get("rooms", []).size(), CaveMapArt.MAX_BOX, "%s: huoneet" % rid)
		assert_lte(cave.get("solids", []).size(), CaveMapArt.MAX_SOL, "%s: pylväät" % rid)


func test_known_regions_are_visited_plus_unknown_neighbours() -> void:
	var k := MapScreen.known_regions()
	assert_eq(k.get("r1"), "visited")
	assert_eq(k.get("r2"), "unknown", "käymätön naapuri näkyy tuntemattomana")
	assert_false(k.has("r5"), "kaukaiset alueet pysyvät piilossa")
	GameState.world.region("r2")["visited"] = true
	_explore_gates("r2")
	k = MapScreen.known_regions()
	assert_eq(k.get("r2"), "visited")
	assert_eq(k.get("r3"), "unknown")


func test_overview_card_opens_the_region_map() -> void:
	GameState.world.region("r2")["visited"] = true
	_explore_gates("r2")
	var ms := MapScreen.new()
	ms.size = Vector2(1000, 700)
	add_child_autofree(ms)
	await get_tree().process_frame
	assert_eq(ms.tab, "r1", "avautuu nykyisen alueen kartalle")
	ms.select(MapScreen.TAB_OVERVIEW)
	await get_tree().process_frame
	var ov := ms.find_children("*", "MapOverview", true, false)[0] as MapOverview
	assert_eq(ov._cards.size(), 4, "r1, r2 sekä tuntemattomat r3 ja r4")
	var chosen := []
	ov.region_chosen.connect(func(rid: String) -> void: chosen.append(rid))
	var buttons := (ov._cards["r2"] as Node).find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 1)
	(buttons[0] as Button).pressed.emit()
	assert_eq(chosen, ["r2"])
	assert_eq((ov._cards["r3"] as Node).find_children("*", "Button", true, false).size(), 0, "tuntematonta ei voi avata")
	ms.select("r2")
	await get_tree().process_frame
	assert_eq(ms.tab, "r2")
	var mv := ms.find_children("*", "MapView", true, false)[0] as MapView
	assert_false(mv.show_player, "pelaajan nuoli vain nykyisellä alueella")


func test_map_shows_only_explored_cells() -> void:
	Exploration.reset()
	assert_false(Exploration.is_explored("r1", Vector2(0, 0)))
	Exploration.reveal("r1", Vector3(0, 0, 0), 9.0)
	assert_true(Exploration.is_explored("r1", Vector2(2, 2)), "lähellä paljastuu")
	assert_false(Exploration.is_explored("r1", Vector2(40, 40)), "kaukana ei")
