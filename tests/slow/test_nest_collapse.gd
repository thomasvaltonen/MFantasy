extends GutTest
## Pesää ei lyödä rikki: tyhjäksi tapettu pesä on romahtanut, kun pelaaja on käynyt poissa.


func test_cleared_nest_collapses_after_leaving() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 30:
		await get_tree().physics_frame
	var reg: Region = room.region
	var player := get_tree().get_first_node_in_group("player") as Player
	var nid: String = reg._nest_nodes.keys()[0]
	var node: Nest = reg._nest_nodes[nid]
	for e in reg._live.get(nid, []):
		(e as Enemy).take_hit(99999.0, node.global_position, 0.0, false)
	var n := GameState.world.nest(reg.id, nid)
	n["pop"] = 0.0
	n["leader_alive"] = false
	reg._check_cleared(nid)
	assert_true(bool(n.get("cleared", false)))
	player.set_physics_process(false)
	player.global_position = node.global_position + Vector3(3, 0.5, 0)
	for _i in 90:
		await get_tree().process_frame
	assert_false(node.is_destroyed, "ei romahda silmien edessä")
	player.global_position = node.global_position + Vector3(40, 5, 0)
	for _i in 120:
		await get_tree().process_frame
	assert_true(node.is_destroyed and bool(n["destroyed"]), "romahtanut, kun pelaaja on poistunut")
