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


func test_chest_opens_once_and_gives_loot() -> void:
	var p := Props.make("Chest", 1.0)
	var w := LootChest.new()
	w.add_child(p)
	room.add_child(w)
	w.global_position = player.global_position + Vector3(0, 0, 1.0)
	assert_eq(w.prompt(), "[E] Avaa arkku")
	var items_before := get_tree().get_nodes_in_group("pickups").size()
	var pts_before := GameState.run.progression.skill_points
	w.interact(player)
	assert_eq(w.prompt(), "", "avattu arkku ei kehota enää")
	var boons := 0
	for id in GameState.run.boon_ids():
		if GameState.run.skills.owns(id):
			boons += 1
	assert_eq(boons, 0, "arkun palkinto on varuste, ei löytö")
	assert_gt(GameState.run.progression.skill_points, pts_before, "ja taitopisteen")
	assert_gt(get_tree().get_nodes_in_group("pickups").size(), items_before)
	var n := get_tree().get_nodes_in_group("pickups").size()
	w.interact(player)
	assert_eq(get_tree().get_nodes_in_group("pickups").size(), n, "toinen avaus ei anna mitään")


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
