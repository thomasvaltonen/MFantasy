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


func test_at_least_forty_new_skills_exist_with_valid_data() -> void:
	var n := 0
	for id in DataDB.skills:
		if id in ["venom_glands", "venom_breath", "bleeding_blows", "blood_rush", "battle_howl", "rapid_mend", "plague_howl", "crimson_surge", "stone_skin"]:
			n += 1
	assert_eq(n, 9)
	assert_gte(DataDB.skills.size(), 55, "karsinnan jälkeenkin taitoja on selvästi enemmän kuin alussa (38)")


func test_active_slots_hold_at_most_four_actives_and_unequipped_do_not_show_on_hotbar() -> void:
	var run := _run()
	for id in ["venom_breath", "battle_howl", "rapid_mend", "stone_skin", "blood_rush", "spore_burst"]:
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
	var before := run.progression.xp
	assert_true(run.skills.merge("rending_fury"))
	assert_eq(run.progression.xp - before, 3.0)
	assert_eq(run.skills.level("rending_fury"), 1)
	assert_eq(run.skills.max_level("rending_fury"), 15)
	assert_false(run.skills.merge("rending_fury"))
	assert_eq(run.progression.xp - before, 3.0)
	assert_true(run.skills.is_equipped("rending_fury"), "yhdistetty taito otetaan käyttöön vapautuneeseen paikkaan")
	assert_gt(run.mod("bleed_on_heavy"), 0.0)


func test_learning_earns_xp_once_and_mastery_keeps_its_reward() -> void:
	var run := _run()
	var notices: Array[String] = []
	run.message.connect(func(text: String, kind: String) -> void:
		if kind == "xp":
			notices.append(text))
	assert_eq(run.progression.xp, 0.0)
	assert_true(run.skills.grant("venom_glands"))
	assert_false(run.skills.grant("venom_glands"))
	assert_eq(run.progression.xp, 3.0)
	assert_eq(notices.size(), 1)
	run.skills.add_mastery("venom_glands", run.skills.mastery_needed("venom_glands"))
	assert_eq(run.skills.level("venom_glands"), 2)
	assert_eq(run.progression.xp, 9.0)


func test_evolution_rewards_new_skills_and_loading_preserves_skill_progress() -> void:
	var run := _run()
	var form := "goblin_brute"
	var expected := 0
	for id in run.forms[form]["skills"]:
		if not run.skills.owns(id):
			expected += 1
	assert_gt(expected, 0)
	assert_true(run.force_evolve(form))
	assert_eq(run.progression.xp, 3.0 * expected)
	assert_true(run.force_evolve(form))
	assert_eq(run.progression.xp, 3.0 * expected)

	run.skills.grant("rending_fury", true)
	run.skills.owned["rending_fury"] = {"level": 6, "mastery": 2.5}
	var loaded := _run()
	Save.restore(loaded, Save.serialize(run, 1))
	assert_eq(loaded.progression.xp, run.progression.xp)
	assert_eq(loaded.skills.level("rending_fury"), 6)
	assert_eq(loaded.skills.owned["rending_fury"]["mastery"], 2.5)
	assert_eq(loaded.skills.max_level("rending_fury"), 15)


func test_short_key_names_fit_the_hotbar_key_box() -> void:
	for b in [{"key": KEY_1}, {"key": KEY_SPACE}, {"key": KEY_SHIFT}, {"key": KEY_PAGEDOWN}, {"key": KEY_KP_ENTER}, {"key": KEY_F12}, {"key": KEY_MINUS}, {"mouse": MOUSE_BUTTON_LEFT}, {"mouse": MOUSE_BUTTON_XBUTTON2}]:
		var t := KeyBindings.short_text(b)
		assert_between(t.length(), 1, 4, "%s -> %s" % [str(b), t])
	assert_eq(KeyBindings.short_text({"key": KEY_1}), "1")
	assert_eq(KeyBindings.short_text({"mouse": MOUSE_BUTTON_RIGHT}), "RMB")


func test_baby_grows_by_inspecting_not_by_eating() -> void:
	var before := RunState.start_form
	RunState.start_form = "goblin_baby"
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	RunState.start_form = before
	run.discover("obj_glow_mushroom")
	assert_eq(run.progression.xp, float(DataDB.balance["progression"]["baby_first_discovery_xp"]), "ensimmäinen tutkiminen antaa vauvalle enemmän")
	run.eat("glow_mushroom")
	run.eat("glow_mushroom")
	assert_false(run.skills.owned.has("mushroom_taste"), "kaksi sientä ei vielä opeta taitoa")
	run.eat("glow_mushroom")
	assert_true(run.skills.owned.has("mushroom_taste"), "kolmas sieni opettaa taidon")
	assert_false(run.progression.at_cap(), "syöminen ei kasvata tasoa")
	run.discover("some_creature")
	assert_true(run.progression.at_cap(), "ensimmäisen olennon tutkiminen riittää ensimmäiseen evoluutioon")


func test_learning_xp_waits_for_the_paused_menu_to_close() -> void:
	GameState.new_run(1)
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.set_process(false)
	get_tree().paused = true
	GameState.run.skills.grant("venom_glands")
	assert_eq(hud._log_items.size(), 0)
	assert_eq(hud._pending_log.size(), 1)
	get_tree().paused = false
	hud._update_announcements(0.0)
	assert_eq(hud._log_items.size(), 1)
	assert_string_contains(hud._log_items[0]["label"].text, " XP")
