extends GutTest
## Löydöt: alueen tiloissa on löydettävää; tieto antaa kokemuksen ja laskurin, kätkö kiviä, irtokivet vahingoittavat lähellä olevaa vihollista.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(777)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func test_region_has_discoveries_of_each_kind() -> void:
	var kinds := {}
	for d in get_tree().get_nodes_in_group("discoveries"):
		kinds[(d as Discovery).kind] = true
	assert_gte(get_tree().get_nodes_in_group("discoveries").size(), 5, "tutkiminen palkitsee tasaisin välein")
	assert_true(kinds.has("lore"))


func test_lore_stash_and_rockfall_effects() -> void:
	var run := GameState.run
	var lore := Discovery.new()
	lore.kind = "lore"
	lore.disc_id = "t_lore"
	lore.text = "x"
	room.region.add_child(lore)
	lore.interact(player)
	assert_eq(float(run.counters.get("discoveries", 0.0)), 1.0)
	var stash := Discovery.new()
	stash.kind = "stash"
	stash.disc_id = "t_stash"
	room.region.add_child(stash)
	var m0 := int(run.pouch.get("mineral", 0))
	stash.interact(player)
	assert_eq(int(run.pouch.get("mineral", 0)), m0 + 2)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	var enemy := Enemy.new()
	enemy.monster_id = "test_enemy"
	room.region.add_child(enemy)
	var rf := Discovery.new()
	rf.kind = "rockfall"
	rf.disc_id = "t_rf"
	room.region.add_child(rf)
	enemy.global_position = player.global_position + Vector3(6, 0, 0)
	enemy.set_physics_process(false)
	rf.global_position = enemy.global_position
	var hp0 := enemy.hp
	rf.interact(player)
	await get_tree().create_timer(float(DataDB.survival["discoveries"]["rockfall"]["delay_s"]) + 0.3).timeout
	assert_lt(enemy.hp, hp0, "irtokivet osuivat viholliseen")
