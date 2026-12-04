extends GutTest
## Saapuminen uudelle alueelle ei laskeudu kulkijan viereen (yötyö 4.12.2026: läpipeluumittarissa ensimmäinen isku 1,6 s saapumisesta,
## koska kulkijan kotipaikka oli 3 m saapumispisteestä). Kulkija aloittaa silloin reittinsä toisesta päästä.


func _built(w: World) -> bool:
	return w.region != null and Events.enemy_died.is_connected(w.region._on_enemy_died)


func test_no_wanderer_starts_next_to_an_arrival_point() -> void:
	GameState.new_world(1)
	GameState.world.current_region = "r3"
	GameState.autosave_enabled = false
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	var g := 0
	while not _built(w) and g < 3000:
		g += 1
		await get_tree().physics_frame
	var reg: Region = w.region
	assert_false(reg.arrival.is_empty(), "alueella on saapumispisteitä")
	var near: Array = []
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or not reg.is_ancestor_of(en) or not en.is_wanderer or en.post != Vector3.INF:
			continue
		n += 1
		if reg._near_arrival(en.global_position, Region.ARRIVAL_CLEAR - 0.5):
			near.append("%s %s" % [en.monster_id, str(en.global_position.snapped(Vector3(0.1, 0.1, 0.1)))])
	assert_gt(n, 3, "kulkijoita on")
	assert_eq(near.size(), 0, "kulkija saapumispisteen vieressä: %s" % str(near))
	remove_child(w)
	w.free()
