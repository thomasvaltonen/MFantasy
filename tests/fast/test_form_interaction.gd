extends GutTest


func test_size_changes_the_cost_and_noise_of_the_configured_interaction() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	var stash := Stash.new()
	autofree(stash)
	stash.egg = "sleeper"

	assert_true(GameState.run.force_evolve("goblin_shadow"))
	var small_time := stash.hold_time(player)
	var small_noise := stash.interaction_noise(player)
	assert_true(GameState.run.force_evolve("goblin_brute"))
	assert_lt(stash.hold_time(player), small_time)
	assert_gt(stash.interaction_noise(player), small_noise)
	assert_eq(stash.interaction_noise(null), 7.0)

	stash.opened = true
	assert_eq(stash.hold_time(player), 0.0)
	stash.egg = ""
	stash.style = "niche"
	assert_eq(stash.interaction_noise(player), stash.interaction_noise(null))
