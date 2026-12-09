extends GutTest

var hud: Hud


func before_each() -> void:
	GameState.new_run(1)
	hud = Hud.new()
	add_child_autofree(hud)
	hud.set_process(false)


func test_equal_xp_awards_each_get_a_log_entry() -> void:
	var run := GameState.run
	run.progression.level = run.progression.level_cap()
	run.add_xp(2.5)
	run.add_xp(2.5)
	run.add_xp(0.0)

	assert_eq(hud._log_items.size(), 2)
	for item in hud._log_items:
		assert_eq(item["label"].text, "+2.5 XP")
	assert_almost_eq(run.progression.xp, 5.0, 0.001)


func test_discovery_and_level_up_keep_their_feedback() -> void:
	var run := GameState.run
	run.progression.cap_override = 4
	run.progression.xp = run.progression.xp_needed() - 0.5
	assert_true(run.discover("obj_feedback_fixture"))
	assert_false(run.discover("obj_feedback_fixture"))

	var banner := hud._root.get_node_or_null("LevelBanner")
	assert_not_null(banner)
	assert_eq(hud._log_items.size(), 0)
	assert_eq(hud._pending_log.size(), 1)
	if banner != null:
		banner.free()
	hud._breather_t = 0.0
	hud._update_announcements(0.0)
	assert_eq(hud._log_items.size(), 1)
	assert_string_contains(hud._log_items[0]["label"].text, "New discovery")
	assert_string_contains(hud._log_items[0]["label"].text, " XP")


func test_opening_tip_waits_for_its_own_visible_reading_time() -> void:
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	hud.player = player
	var guide := StartGuide.new()
	guide.player = player
	guide.hud = hud
	add_child_autofree(guide)
	guide.set_process(false)
	guide.step = StartGuide.Step.SNEAK
	GameState.run.form_id = "goblin_baby"
	guide._sneak_moved = guide._wait("sneak_move_s")
	guide._say("Earlier instruction", true)
	guide._plate.show()

	guide._process(0.5)
	assert_eq(guide._plate.text, "Earlier instruction")
	guide._process(guide._wait("min_line_s"))
	assert_false(guide._plate.visible)
	guide._process(guide._wait("line_gap_s"))
	assert_eq(guide._plate.text, StartGuide.SNEAK_TIP)
	assert_true(guide._plate.visible)

	hud._breather_t = 1.0
	guide._process(guide._wait("sneak_tip_s") + 1.0)
	assert_false(guide._plate.visible)
	assert_eq(guide.step, StartGuide.Step.SNEAK)
	hud._breather_t = 0.0
	guide._process(0.1)
	assert_true(guide._plate.visible)
	assert_eq(guide.step, StartGuide.Step.SNEAK)
	guide._process(guide._wait("sneak_tip_s"))
	assert_eq(guide.step, StartGuide.Step.EVOLVE)
