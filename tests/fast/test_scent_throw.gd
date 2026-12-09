extends GutTest


func test_prepared_throw_leaves_a_scent_only_after_discovery() -> void:
	GameState.new_world(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	var source := Enemy.new()
	autofree(source)
	var pickup := Pickup.new()
	autofree(pickup)
	pickup.source = source
	player._carry = pickup
	player.sneaking = true
	await get_tree().physics_frame

	var run := GameState.run
	var region := GameState.world.current_region
	var item := str(DataDB.survival["throw"]["item"])
	run.pouch[item] = 4
	for i in 4:
		player._throw_cd = 0.0
		player._try_throw()
		var stones := get_tree().get_nodes_in_group("thrown_stones")
		var stone := stones.back() as ThrownStone
		autofree(stone)
		stone.global_position = stone._to
		stone._land()
		var mark: Variant = GameState.freshest_drag_scent(stone.global_position, region, [])
		if i < 3:
			assert_null(mark)
		else:
			assert_eq(mark, stone.global_position)
	assert_true(run.skills.owns("scent_stone"))
	assert_eq(run.pouch[item], 0)
