extends GutTest

const WAR_GAP := 12.0
const STACK_GAP := 1.8


func test_r2_initial_spawns_respect_territory_spacing() -> void:
	GameState.new_world(194454)
	GameState.warm_neighbors = false
	var region := Region.new()
	add_child_autofree(region)
	var built := [false]
	region.build_finished.connect(func() -> void: built[0] = true)
	region.build("r2")
	region.process_mode = Node.PROCESS_MODE_DISABLED
	var waited := 0
	while not built[0] and waited < 20000:
		await get_tree().process_frame
		waited += 1
	assert_true(built[0], "R2 finishes building")

	var foes: Array = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return region.is_ancestor_of(n))
	assert_gt(foes.size(), 5, "R2 has a populated encounter layout")
	var war: Array[String] = []
	var stacked: Array[String] = []
	for i in foes.size():
		for j in range(i + 1, foes.size()):
			var a := foes[i] as Enemy
			var b := foes[j] as Enemy
			if a.monster_id == b.monster_id:
				continue
			var flat := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
			if absf(a.global_position.y - b.global_position.y) > 3.0:
				continue
			if flat < STACK_GAP:
				stacked.append("%s / %s at %s" % [a.monster_id, b.monster_id, str(a.global_position.snappedf(0.1))])
			if flat < WAR_GAP and (a.is_wanderer or b.is_wanderer) and Factions.at_war(a.faction_id(), b.faction_id()):
				war.append("%s / %s %.1f m at %s" % [a.monster_id, b.monster_id, flat, str(a.global_position.snappedf(0.1))])
	assert_eq(war, [] as Array[String], "wandering species begin outside hostile territory")
	assert_eq(stacked, [] as Array[String], "different species do not share a starting position")
