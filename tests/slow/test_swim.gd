extends GutTest
## Uimaallas aloituskammiossa: pelaaja kelluu pinnalla syvässä vedessä, ei hyökkää uidessaan ja pääsee rannalle.

var room: Node3D
var player: Player


func after_each() -> void:
	GameState.dry_start = true


func before_each() -> void:
	GameState.dry_start = false   # these tests need the real start at the bottom of the pool
	Intro.prologue_enabled = false
	GameState.new_world(1234)
	GameState.intro_pending = false
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var frames := 0
	while (not room.get("_build_done") or get_tree().get_first_node_in_group("player") == null) and frames < 4000:
		frames += 1
		await get_tree().physics_frame
	for _i in 30:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func _pool() -> Dictionary:
	return (DataDB.region_def("r1")["cave"]["water"] as Array).back()


func test_player_floats_at_the_surface_in_deep_water() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 1.5, c.y)
	for _i in 90:
		await get_tree().physics_frame
	assert_true(player.swimming, "uimassa")
	assert_lt(player.global_position.y, float(w["y"]) - Player.SWIM_DEPTH + 0.3, "ei nouse veden yläpuolelle")
	player._start_attack("light")
	assert_ne(player.state, Player.State.ATTACK, "ei hyökkäystä uidessa")


func test_player_can_leave_the_pool_on_foot() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 1.5, c.y)
	for _i in 60:
		await get_tree().physics_frame
	var best_out := false
	# kokeillaan neljää suuntaa: vähintään yhdestä pääsee rannalle (uinti pysähtyy)
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		player.global_position = Vector3(c.x, float(w["y"]) - 0.8, c.y)
		player.velocity = Vector3.ZERO
		for _i in 40:
			await get_tree().physics_frame
		for _i in 420:
			player.velocity.x = dir.x * 2.0
			player.velocity.z = dir.y * 2.0
			await get_tree().physics_frame
		if not player.swimming and Vector2(player.global_position.x - c.x, player.global_position.z - c.y).length() > float(w["radius"]) * 0.9:
			best_out = true
			break
	assert_true(best_out, "rannalle pääsee")


func test_player_controls_depth_while_swimming() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 3.0, c.y)
	for _i in 20:
		await get_tree().physics_frame
	var y0 := player.global_position.y
	for _i in 30:
		await get_tree().physics_frame
	assert_almost_eq(player.global_position.y, y0, 0.3, "ei nouse itsestään")
	Input.action_press("jump")
	for _i in 60:
		await get_tree().physics_frame
	Input.action_release("jump")
	assert_gt(player.global_position.y, y0 + 0.8, "hyppy nostaa")
	var y1 := player.global_position.y
	Input.action_press("sprint")
	for _i in 60:
		await get_tree().physics_frame
	Input.action_release("sprint")
	assert_lt(player.global_position.y, y1 - 0.8, "juoksu painaa alas")
