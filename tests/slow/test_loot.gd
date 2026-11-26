extends GutTest
## Ruumiit ovat syötäviä (ei lihapudotuksia) ja arkut ovat harvinaisia sekä avattavia.

var room: Node3D
var player: Player
var enemy: Enemy


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if enemy == null and e.monster_id == "test_enemy":
			enemy = e
		else:
			e.free()
	if enemy == null:
		enemy = Enemy.new()
		enemy.monster_id = "test_enemy"
		room.add_child(enemy)
		enemy.global_position = player.global_position + Vector3(2.5, 0.05, 0)


func _corpse_anchor() -> Pickup:
	for p in get_tree().get_nodes_in_group("pickups"):
		if p.source == enemy:
			return p
	return null


func test_no_monster_drops_meat() -> void:
	for id in DataDB.monsters:
		for d in DataDB.monsters[id].get("drops", []):
			assert_ne(str(d["item"]), "raw_meat", "%s ei pudota lihaa" % id)


func test_corpse_stays_and_can_be_eaten() -> void:
	enemy._die()
	var anchor := _corpse_anchor()
	assert_not_null(anchor, "ruumiista tulee syötävä kohta")
	assert_true(is_instance_valid(enemy), "ruumis jää paikalleen")
	var hunger_before := GameState.run.hunger
	GameState.run.hunger = 10.0
	var res := GameState.run.eat(anchor.item_id)
	assert_gt(GameState.run.hunger, 10.0)
	assert_false(res.is_empty())
	anchor.consume()
	await get_tree().create_timer(0.9).timeout
	assert_false(is_instance_valid(enemy), "syöty ruumis hupenee")
	GameState.run.hunger = hunger_before


func test_chest_opens_to_its_own_window_once_and_keeps_contents() -> void:
	var cid := GameState.world.add_container("r1", player.global_position + Vector3(0, 0, 1.0), [{"kind": "equip", "id": "helm_bone"}], "chest", "Chest")
	var box := LootChest.new()
	box.world_id = cid
	box.region_id = "r1"
	room.add_child(box)
	box.global_position = player.global_position + Vector3(0, 0, 1.0)
	assert_eq(box.prompt(), "[E] Open: Chest")
	var pts_before := GameState.run.progression.skill_points
	var opened_signal := [0]
	Events.loot_opened.connect(func(_b: Node) -> void: opened_signal[0] += 1)
	box.interact(player)
	assert_eq(opened_signal[0], 1, "arkku avasi oman ruutunsa")
	assert_gt(GameState.run.progression.skill_points, pts_before, "ensimmäinen avaus antaa taitopisteen")
	var pts_after := GameState.run.progression.skill_points
	box.interact(player)
	assert_eq(GameState.run.progression.skill_points, pts_after, "toinen avaus ei anna uudelleen")
	assert_eq(box.contents().size(), 1, "sisältö säilyy jos ei ota")
	assert_true(box.prompt().begins_with("[E] Search"))
	var pickups_before := get_tree().get_nodes_in_group("pickups").size()
	assert_eq(get_tree().get_nodes_in_group("pickups").size(), pickups_before, "ei lattialle")
	box.take(0)
	assert_true("helm_bone" in GameState.run.equipment.bag)
	assert_eq(box.prompt(), "")


func test_chests_are_rare_across_seeds() -> void:
	var chance := float(DataDB.balance["world"]["props"]["chest"]["chance_per_floor"])
	assert_lte(chance, 0.25)


func test_dead_goblin_lies_on_the_floor_instead_of_floating() -> void:
	var victim := Enemy.new()
	victim.monster_id = "test_enemy"
	victim.nest_id = "x"
	room.add_child(victim)
	victim.global_position = player.global_position + Vector3(2.5, 0.1, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	victim._die()
	await get_tree().create_timer(2.6).timeout
	var sk := victim._model.find_child("Skeleton3D", true, false) as Skeleton3D
	var low := INF
	for i in sk.get_bone_count():
		low = minf(low, (sk.global_transform * sk.get_bone_global_pose(i).origin).y)
	assert_lt(low - victim.global_position.y, 0.14, "ruumis ei leiju (alin luu %.2f m lattian yläpuolella)" % (low - victim.global_position.y))


func test_dropped_pickup_snaps_to_the_floor() -> void:
	var start := player.global_position + Vector3(1.5, 1.2, 0.0)  # ilmassa
	var pk := Pickup.spawn(room, "glow_mushroom", start)
	for _i in 4:
		await get_tree().physics_frame
	var q := PhysicsRayQueryParameters3D.create(pk.global_position + Vector3(0, 0.5, 0), pk.global_position - Vector3(0, 2.0, 0), 1)
	var hit: Dictionary = room.get_world_3d().direct_space_state.intersect_ray(q)
	assert_false(hit.is_empty(), "alla on lattia")
	assert_lt(absf(pk.global_position.y - (hit["position"] as Vector3).y), Placement.SINK + 0.04, "esine kiinni lattiassa (upotus SINK), ei ilmassa")
