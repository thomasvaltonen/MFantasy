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
	var shown := hud._log_items.map(func(item: Dictionary) -> String: return item["label"].text)
	shown.sort()
	assert_eq(shown, ["Experience +2 XP", "Experience +3 XP"], "vain kokonaislukuja, summa vastaa saatua")
	for item in hud._log_items:
		assert_eq(item["label"].get_parent().name, &"XpFeed", "XP näkyy vain vasemman alakulman tason yläpuolella")
	assert_eq(hud._log_box.get_child_count(), 0)
	assert_almost_eq(run.progression.xp, 5.0, 0.001)


func test_discovery_and_level_up_keep_their_feedback() -> void:
	var run := GameState.run
	run.progression.cap_override = 4
	run.progression.xp = run.progression.xp_needed() - 0.5
	assert_true(run.discover("obj_feedback_fixture"))
	assert_false(run.discover("obj_feedback_fixture"))

	assert_not_null(hud._root.get_node_or_null("LevelBanner"))
	assert_eq(hud._log_items.size(), 1, "rivi näkyy heti, ei odota tason nousun jälkeen")
	assert_eq(hud._pending_log.size(), 0)
	assert_string_contains(hud._log_items[0]["label"].text, "New item")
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


func test_each_column_keeps_five_lines_and_drops_the_oldest_from_the_top() -> void:
	for i in 8:
		Events.message.emit("[line %d]" % i, "info")
		GameState.run.add_xp(1.0, "xp %d" % i)
	assert_eq(hud._log_items.size(), 10)
	var right := hud._log_box.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	assert_eq(right.size(), 5)
	assert_string_contains(right[0].text, "line 3")
	assert_string_contains(right[4].text, "line 7")
