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


func test_opening_guide_allows_urgent_hints_and_defers_routine_hints() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	var hud := Hud.new()
	hud.player = player
	add_child_autofree(hud)
	hud.set_process(false)
	var guide := Control.new()
	guide.name = "GuideHint"
	hud._root.add_child(guide)
	var hints := Hints.new()
	autofree(hints)
	hints.hud = hud

	var run := GameState.run
	run.hunger = 1.0
	run.progression.skill_points = 2
	player.vitals.hp = player.vitals.max_hp * 0.25
	hints._process(0.5)
	assert_true(run.discovered.has("hint_hungry"), "hunger can interrupt the hint delay")
	hints._process(0.5)
	assert_true(run.discovered.has("hint_low_hp"), "the rest hint can appear during the guide")

	hints._gap = 0.0
	hud._quiet_t = float(DataDB.hints["quiet_s"])
	hints._process(0.5)
	assert_false(run.discovered.has("hint_points"), "routine hints wait for the guide to clear")
	guide.hide()
	hints._process(0.5)
	assert_true(run.discovered.has("hint_points"), "routine hints resume after the guide clears")
