extends GutTest
## Uudet taidot: avautuvat käytöksestä (lajiryhmälaskurit), käyttöönottopaikat ja yhdistelmät toimivat datassa.

func _run() -> RunState:
	return RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)


func test_eating_a_family_unlocks_its_skills() -> void:
	var run := _run()
	assert_false(run.skills.owns("venom_glands"))
	for _i in 6:
		run.eat("raw_meat", "spider")
	assert_true(run.skills.owns("venom_glands"), "hämähäkkien syöminen avaa myrkkyrauhaset")
	assert_gt(run.mod("poison_on_hit"), 0.0, "uusi taito otetaan automaattisesti käyttöön ja vaikuttaa")
	assert_eq(float(run.counters.get("ate_from_spider", 0.0)), 6.0)


func test_kills_by_family_counter_unlocks_hunter_skill() -> void:
	var run := _run()
	run.add_counter("kills_golem", 4.0)
	assert_true(run.skills.owns("golem_breaker"))


func test_at_least_forty_new_skills_exist_with_valid_data() -> void:
	var n := 0
	for id in DataDB.skills:
		if id in ["venom_glands", "venom_breath", "bleeding_blows", "blood_rush", "battle_howl", "rapid_mend", "plague_howl", "crimson_surge", "stone_skin"]:
			n += 1
	assert_eq(n, 9)
	assert_gte(DataDB.skills.size(), 80, "taitoja on paljon enemmän kuin alussa (38)")


func test_active_slots_hold_at_most_four_actives_and_unequipped_do_not_show_on_hotbar() -> void:
	var run := _run()
	for id in ["venom_breath", "battle_howl", "rapid_mend", "stone_skin", "shockwave", "spore_burst"]:
		run.skills.grant(id, true)
	assert_lte(run.skills.active_ids().size(), 4, "pikapalkissa enintään 4 aktiivista")
	assert_eq(run.skills.slots_used("active"), run.skills.active_ids().size())


func test_new_merge_pairs_exist_and_need_level_ten_sources() -> void:
	var run := _run()
	run.skills.grant("bleeding_blows", true)
	run.skills.grant("precision_strike", true)
	run.skills.owned["bleeding_blows"]["level"] = 10
	assert_false("rending_fury" in run.skills.merge_options(), "toisen lähteen taso puuttuu")
	run.skills.owned["precision_strike"]["level"] = 10
	assert_true("rending_fury" in run.skills.merge_options())
	assert_true(run.skills.merge("rending_fury"))
	assert_true(run.skills.is_equipped("rending_fury"), "yhdistetty taito otetaan käyttöön vapautuneeseen paikkaan")
	assert_gt(run.mod("bleed_on_heavy"), 0.0)


func test_short_key_names_fit_the_hotbar_key_box() -> void:
	for b in [{"key": KEY_1}, {"key": KEY_SPACE}, {"key": KEY_SHIFT}, {"key": KEY_PAGEDOWN}, {"key": KEY_KP_ENTER}, {"key": KEY_F12}, {"key": KEY_MINUS}, {"mouse": MOUSE_BUTTON_LEFT}, {"mouse": MOUSE_BUTTON_XBUTTON2}]:
		var t := KeyBindings.short_text(b)
		assert_between(t.length(), 1, 4, "%s -> %s" % [str(b), t])
	assert_eq(KeyBindings.short_text({"key": KEY_1}), "1")
	assert_eq(KeyBindings.short_text({"mouse": MOUSE_BUTTON_RIGHT}), "RMB")


func test_baby_reaches_its_first_level_by_inspecting_and_eating_without_the_guide() -> void:
	var before := RunState.start_form
	RunState.start_form = "goblin_baby"
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	RunState.start_form = before
	run.discovered["first_inspect"] = true
	run.grow_baby()
	assert_false(run.progression.at_cap(), "tutkiminen antaa vasta puolet")
	run.eat("glow_mushroom")
	assert_true(run.progression.at_cap(), "tutkiminen ja syöminen riittävät ensimmäiseen evoluutioon")
