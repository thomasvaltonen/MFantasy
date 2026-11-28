extends GutTest
## Kiven heitto näkyy: kivi lähtee, lentää ja putoaa kauas pelaajasta, ja varasto vähenee yhdellä.


func test_thrown_stone_flies_and_lands() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 30:
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	GameState.run.pouch["mineral"] = 2
	player.state = Player.State.MOVE
	var start := player.global_position
	player._try_throw()
	assert_eq(int(GameState.run.pouch["mineral"]), 1)
	var stones := get_tree().get_nodes_in_group("thrown_stones")
	assert_eq(stones.size(), 1, "kivi on maailmassa")
	if stones.is_empty():
		return
	var at: Array = []
	(stones[0] as ThrownStone).landed.connect(func(p: Vector3) -> void: at.append(p))
	for _i in 120:
		await get_tree().process_frame
		if not at.is_empty():
			break
	assert_eq(at.size(), 1, "kivi putoaa")
	if not at.is_empty():
		assert_gt((at[0] as Vector3).distance_to(start), 1.0, "irti heittäjästä")
