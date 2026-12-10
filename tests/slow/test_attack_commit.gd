extends GutTest
## A swing commits the player: momentum stops when it starts and walking stays slow for a moment after it ends.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for i in 30:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func test_swing_stops_momentum_and_slows_afterwards() -> void:
	assert_true(player.is_on_floor(), "player stands on the floor")
	player.velocity = Vector3(4.6, 0.0, 0.0)
	player._start_attack("light")
	assert_eq(Vector2(player.velocity.x, player.velocity.z), Vector2.ZERO, "no slide into the swing")
	player._tick_attack(float(player._atk["windup"]) + float(player._atk["recovery"]) + 0.01)
	assert_eq(player.state, Player.State.MOVE)
	assert_almost_eq(player._swing_factor(), float(player.cfg["after_swing"]["speed_mult"]), 0.001)
	player._clock += float(player.cfg["after_swing"]["s"]) + 0.01
	assert_eq(player._swing_factor(), 1.0, "full speed returns")
