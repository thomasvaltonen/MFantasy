extends GutTest
## The Trials of the Heir in the dwarf city (r4, world/city/heir_trials.gd, 12.12.2026): three seals, the rune stones' order, the listening
## slabs, and the Delver's hunger growing with the seals (actors/enemies/wyrm.gd).


func before_each() -> void:
	GameState.new_world(5)
	GameState.new_run(1)


func test_three_seals_make_an_heir_only_once() -> void:
	assert_eq(HeirTrials.seal_count(), 0)
	assert_false(HeirTrials.become_heir(get_tree(), Vector3.ZERO), "no heir without the seals")
	assert_true(HeirTrials.pass_trial("strength"))
	assert_false(HeirTrials.pass_trial("strength"), "a seal is won once")
	var sp := GameState.run.progression.skill_points
	HeirTrials.pass_trial("shadow")
	assert_gte(GameState.run.progression.skill_points, sp + 1, "each seal gives a skill point (its XP may add a level too)")
	assert_false(HeirTrials.become_heir(get_tree(), Vector3.ZERO))
	HeirTrials.pass_trial("lore")
	assert_eq(HeirTrials.seal_count(), 3)
	assert_true(HeirTrials.become_heir(get_tree(), Vector3.ZERO))
	assert_true(HeirTrials.is_heir())
	assert_eq(Wyrm.level(), 4, "every seal and the heir rouse the Delver")


func _runes() -> TrialLore:
	var t := TrialLore.new()
	t.spots = [Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(4, 0, 0)]
	add_child_autofree(t)
	return t


func test_rune_stones_take_the_rulers_order() -> void:
	var t := _runes()
	await wait_physics_frames(4)
	t.press("hammer")
	assert_false(HeirTrials.passed("lore"))
	await wait_seconds(0.6)
	assert_false(t.is_down("hammer"), "out of order: the stones grind back up")
	t.press("pick")
	t.press("hammer")
	assert_false(HeirTrials.passed("lore"))
	t.press("faceless")
	assert_true(HeirTrials.passed("lore"), "pick, hammer, the faceless one")


func test_listening_slab_puts_the_altar_out() -> void:
	var t := TrialShadow.new()
	t.slabs = [Vector3(0, 0, 3)]
	t.doors = [Vector3(0, 0, 0)]
	t.altar = Vector3(0, 1, 8)
	t.altar_top = Vector3(0, 1.4, 8.5)
	add_child_autofree(t)
	await wait_physics_frames(4)
	t.touch_altar()
	assert_false(HeirTrials.passed("shadow"), "the walk must begin at a door")
	t._armed = true
	t._ring(t.slabs[0])
	assert_false(t.armed(), "a ring ends the walk")
	assert_lt(GameState.noise_age(), 0.5, "and is heard")
	t._armed = true
	t.touch_altar()
	assert_true(HeirTrials.passed("shadow"))


func test_deep_seal_turns_only_for_the_heir() -> void:
	var seal := DeepSeal.new()
	add_child_autofree(seal)
	assert_eq(seal.prompt(), "", "not the heir: the wheel does not answer")
	seal.interact(null)
	assert_false(DeepSeal.sealed())
	for id in HeirTrials.TRIALS:
		Quests.set_story(GameState.world, "trial_" + id, 1.0)
	HeirTrials.become_heir(get_tree(), Vector3.ZERO)
	assert_ne(seal.prompt(), "")
	seal.interact(null)
	assert_true(DeepSeal.sealed(), "the heir closes the deep")
	assert_eq(seal.prompt(), "", "once")
