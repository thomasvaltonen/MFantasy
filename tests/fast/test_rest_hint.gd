extends GutTest


func test_rest_hint_waits_until_low_health_is_actionable() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	var hints := Hints.new()
	autofree(hints)

	assert_false(hints._state("low_hp", player, GameState.run))
	player.vitals.hp = player.vitals.max_hp * 0.25
	player._hunted_cache = true
	assert_false(hints._state("low_hp", player, GameState.run))
	player._hunted_cache = false
	assert_true(hints._state("low_hp", player, GameState.run))
	player.resting = true
	assert_false(hints._state("low_hp", player, GameState.run))
	player.resting = false
	player.vitals.hp = 0.0
	assert_false(hints._state("low_hp", player, GameState.run))
