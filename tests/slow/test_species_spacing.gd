extends GutTest
## Caves: species at war do not start next to each other, no two species share a spot, and a lone traveller does not live inside another kind's den.

const REGIONS := ["r1", "r2", "r3", "r4", "r5"]
const WAR_GAP := 12.0     # horizontal distance on the same level
const STACK_GAP := 1.8


func _build(rid: String) -> Region:
	GameState.world.current_region = rid
	var reg := Region.new()
	add_child(reg)
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	reg.build(rid)
	reg.process_mode = Node.PROCESS_MODE_DISABLED
	var waited := 0
	while not done[0] and waited < 20000:
		await get_tree().process_frame
		waited += 1
	return reg


func test_hostile_species_keep_apart_at_the_start() -> void:
	GameState.new_world(194454)
	GameState.warm_neighbors = false
	for rid in REGIONS:
		var reg: Region = await _build(rid)
		var foes: Array = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return reg.is_ancestor_of(n))
		assert_gt(foes.size(), 5, rid)
		var war: Array[String] = []
		var stacked: Array[String] = []
		for i in foes.size():
			for j in range(i + 1, foes.size()):
				var a := foes[i] as Enemy
				var b := foes[j] as Enemy
				if a.monster_id == b.monster_id:
					continue
				if a.nest_id != "" and a.nest_id == b.nest_id:
					continue   # sekapesä (nests cast: vartija ja tulisijan asukas) asuu tarkoituksella yhdessä
				var flat := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
				if absf(a.global_position.y - b.global_position.y) > 3.0:
					continue
				if flat < STACK_GAP:
					stacked.append("%s / %s at %s" % [a.monster_id, b.monster_id, str(a.global_position.snappedf(0.1))])
				if flat < WAR_GAP and (a.is_wanderer or b.is_wanderer) and Factions.at_war(a.faction_id(), b.faction_id()):
					war.append("%s / %s %.1f m at %s" % [a.monster_id, b.monster_id, flat, str(a.global_position.snappedf(0.1))])
		assert_eq(war, [] as Array[String], "%s: travellers do not start next to an enemy species" % rid)
		assert_eq(stacked, [] as Array[String], "%s: two species do not share a spot" % rid)
		reg.queue_free()
		for i in 4:
			await get_tree().process_frame


func test_war_neighbours_fight_or_flee_without_turning_on_the_player() -> void:
	GameState.new_world(77)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child_autofree(floor_body)
	var pair: Array = []
	for spec in [["rock_lizard", Vector3(0, 0.1, 0)], ["crystal_goblin", Vector3(4, 0.1, 0)]]:
		var e := Enemy.new()
		e.monster_id = spec[0]
		e.position = spec[1]
		e.is_wanderer = true
		add_child_autofree(e)
		pair.append(e)
	assert_true(Factions.at_war((pair[0] as Enemy).faction_id(), (pair[1] as Enemy).faction_id()), "the two are at war")
	var hp: Array = pair.map(func(e: Enemy) -> float: return e.hp)
	var noticed := false
	for i in 420:
		await get_tree().physics_frame
		for k in 2:
			var e := pair[k] as Enemy
			if is_instance_valid(e) and (e.hp < float(hp[k]) or e.state == Enemy.S.FLEE or e.state == Enemy.S.HUNT):
				noticed = true
	for e in pair:
		if is_instance_valid(e):
			assert_false((e as Enemy).provoked, "%s: a fight between creatures does not turn it on the player" % (e as Enemy).monster_id)
	assert_true(noticed, "they notice each other")
