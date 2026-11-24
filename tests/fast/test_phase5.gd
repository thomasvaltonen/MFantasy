extends GutTest
## Vaihe 5: taitojen yhdistyminen, kolmannen tason muodot, piilotetut haarat.

func _run() -> RunState:
	return RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)


func _max_out(run: RunState, id: String) -> void:
	run.skills.grant(id, true)
	run.skills.owned[id]["level"] = run.skills.max_level(id)


func test_skills_merge_when_all_sources_at_level() -> void:
	var run := _run()
	_max_out(run, "club_sense")
	_max_out(run, "crush")
	run.add_counter("attacks_light", 1.0)
	assert_false(run.skills.owns("titan_blow"), "yhdistäminen on pelaajan valinta, ei automaattinen")
	assert_true("titan_blow" in run.skills.merge_options())
	assert_true(run.skills.merge("titan_blow"))
	assert_true(run.skills.owns("titan_blow"))
	assert_false(run.skills.owns("club_sense"))
	assert_false(run.skills.owns("crush"))
	assert_eq(run.skills.level("titan_blow"), 6)


func test_no_merge_if_one_source_is_low() -> void:
	var run := _run()
	_max_out(run, "club_sense")
	run.skills.grant("crush", true)
	run.add_counter("attacks_light", 1.0)
	assert_false(run.skills.owns("titan_blow"))
	assert_true(run.skills.owns("club_sense"))


func test_merged_sources_do_not_unlock_again() -> void:
	var run := _run()
	_max_out(run, "club_sense")
	_max_out(run, "crush")
	run.add_counter("attacks_light", 20.0)
	run.add_counter("attacks_heavy", 20.0)
	run.skills.merge("titan_blow")
	run.add_counter("attacks_light", 20.0)
	assert_false(run.skills.owns("club_sense"))
	assert_false(run.skills.owns("crush"))


func test_merge_effects_stack_stronger_than_one_parent() -> void:
	var run := _run()
	_max_out(run, "shadow_step")
	_max_out(run, "ambush")
	var before := run.mod("noise_mult_sneak")
	run.add_counter("sneak_seconds", 1.0)
	assert_true(run.skills.merge("phantom"))
	assert_true(run.skills.owns("phantom"))
	assert_lte(run.mod("noise_mult_sneak"), before, "yhdistetty taito ei ole heikompi kuin lähdetaito")


func test_tier3_forms_exist_and_one_is_hidden() -> void:
	var t3 := 0
	var hidden := 0
	for id in DataDB.forms:
		if int(DataDB.forms[id]["tier"]) == 3:
			t3 += 1
			if DataDB.forms[id].get("hidden", false):
				hidden += 1
	assert_gte(t3, 2)
	assert_gte(hidden, 1)


func test_tier3_available_when_conditions_met() -> void:
	var run := _run()
	run.form_id = "goblin_crusher"
	run.progression.cap_override = 3
	run.progression.level = 3
	run.counters["large_killed"] = 1.0
	run.counters["kills"] = 50.0
	assert_true("goblin_warlord" in run.available_forms())
	assert_false("goblin_wraith" in run.available_forms())
	assert_true(run.can_evolve())


func test_settings_clamp_and_persist() -> void:
	Settings.path_override = "user://test_settings.json"
	Settings.reset_cache()
	Settings.set_value("master", 5.0)
	assert_eq(Settings.get_value("master"), 1.0)
	Settings.set_value("mouse_sens", 1.5)
	Settings.reset_cache()
	assert_almost_eq(Settings.get_value("mouse_sens"), 1.5, 0.001)
	DirAccess.remove_absolute("user://test_settings.json")
	Settings.path_override = ""
	Settings.reset_cache()


func test_sfx_streams_are_built() -> void:
	for id in ["hit", "swing", "hurt", "levelup", "evolve", "ambient"]:
		assert_true(Sfx._streams.has(id), id)
		assert_gt((Sfx._streams[id] as AudioStreamWAV).data.size(), 100, id)


func test_sample_sounds_load_for_every_event() -> void:
	for id in DataDB.audio["required"]:
		assert_true(Sfx._samples.has(id), "äänitiedosto ladattu: %s" % id)
		for s in Sfx._samples[id]:
			assert_true(s is AudioStream)


func test_mood_tracks_loop_and_switch() -> void:
	Sfx.set_mood("dark_1", 0.1)
	assert_not_null(Sfx._mood)
	assert_eq((Sfx._mood.stream as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)
	Sfx.set_mood("dark_2", 0.1)
	await get_tree().create_timer(0.3).timeout
	assert_eq(Sfx._mood_name, "dark_2")
	Sfx.stop_mood(0.1)
	await get_tree().create_timer(0.3).timeout
	assert_null(Sfx._mood)


func test_boon_is_new_skill_then_levels_up_and_effects_apply() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ids := run.boon_ids()
	assert_gte(ids.size(), 5)
	var hp_before := run.mod("max_hp_add") + run.mod("damage_mult") + run.mod("max_stamina_add") + run.mod("speed_mult")
	run.grant_boon(rng)
	var owned := 0
	for id in ids:
		if run.skills.owns(id):
			owned += 1
	assert_eq(owned, 1, "ensimmäinen löytö on uusi taito")
	for _i in ids.size() - 1:
		run.grant_boon(rng)
	owned = 0
	for id in ids:
		if run.skills.owns(id):
			owned += 1
	assert_eq(owned, ids.size(), "uudet löydöt ensin, vasta sitten vahvistus")
	run.grant_boon(rng)
	var max_lvl := 0
	for id in ids:
		max_lvl = maxi(max_lvl, run.skills.level(id))
	assert_eq(max_lvl, 2, "kun kaikki on, jo omistettu vahvistuu")
	assert_gt(run.mod("max_hp_add") + run.mod("damage_mult") + run.mod("max_stamina_add") + run.mod("speed_mult"), hp_before)




func test_equip_slots_limit_passives_and_actives() -> void:
	var run := _run()
	var sk := run.skills
	var passives: Array = []
	var actives: Array = []
	for id in DataDB.skills:
		if sk.is_permanent(id):
			continue
		if DataDB.skills[id].has("active"):
			actives.append(id)
		else:
			passives.append(id)
	for id in passives:
		sk.grant(id, true)
	for id in actives:
		sk.grant(id, true)
	assert_lte(sk.slots_used("passive"), sk.slot_limit("passive"), "passiivisia enintään 10 käytössä")
	assert_lte(sk.slots_used("active"), sk.slot_limit("active"), "aktiivisia enintään 4 käytössä")
	assert_eq(sk.slot_limit("passive"), 10)
	assert_eq(sk.slot_limit("active"), 4)
	# ylimääräinen ei ole käytössä eikä vaikuta; poiston jälkeen se voidaan ottaa käyttöön
	var extra := ""
	for id in passives:
		if not sk.is_equipped(id):
			extra = id
			break
	if extra != "":
		assert_false(sk.can_equip(extra))
		sk.unequip(sk.equipped[0] if sk.kind_of(str(sk.equipped[0])) == "passive" else "")
	assert_true(sk.active_ids().size() <= 4)


func test_unequipped_passive_gives_no_effect() -> void:
	var run := _run()
	run.skills.grant("evasion", true)
	run.skills.owned["evasion"]["level"] = 5
	var with_it := run.mod("dodge_cost_mult")
	run.skills.unequip("evasion")
	assert_ne(run.mod("dodge_cost_mult"), with_it, "käytöstä poistettu taito ei vaikuta")
