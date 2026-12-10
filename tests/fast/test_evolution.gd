extends GutTest

var run: RunState


func before_each() -> void:
	run = RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)


func _to_cap() -> void:
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())


func test_data_valid() -> void:
	assert_eq(DataDB.errors.size(), 0, str(DataDB.errors))


func test_start_form_and_cap() -> void:
	assert_eq(run.form_id, "goblin_weak")
	assert_eq(run.progression.level_cap(), int(DataDB.forms["goblin_weak"]["level_cap"]))


func test_cannot_evolve_below_cap() -> void:
	run.add_counter("attacks_heavy", 50)
	assert_false(run.can_evolve())
	assert_false(run.evolve("goblin_brute"))


func test_only_forms_with_met_conditions_are_offered() -> void:
	_to_cap()
	assert_eq(run.available_forms().size(), 0, "ilman ehtoja ei yhtään haaraa")
	assert_false(run.can_evolve())
	run.add_counter("attacks_heavy", 8)
	assert_true("goblin_brute" in run.available_forms())
	assert_false("goblin_shadow" in run.available_forms())
	assert_false("goblin_spore" in run.available_forms())
	run.add_counter("sneak_attacks", 2)
	assert_true("goblin_shadow" in run.available_forms())


func test_branches_lead_to_different_forms_and_stats() -> void:
	var brute := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	brute.add_xp(1000000.0)
	brute.add_counter("attacks_heavy", 10)
	var shadow := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	shadow.add_xp(1000000.0)
	shadow.add_counter("sneak_attacks", 3)
	assert_true(brute.evolve("goblin_brute"))
	assert_true(shadow.evolve("goblin_shadow"))
	assert_ne(brute.form_id, shadow.form_id)
	assert_gt(brute.stat("attack"), shadow.stat("attack"), "raaka voima kasvattaa hyökkäystä")
	assert_gt(shadow.stat("speed"), brute.stat("speed"), "varjopolku on nopeampi")
	assert_gt(brute.stat("max_hp"), shadow.stat("max_hp"))


func test_evolution_resets_level_keeps_stats_and_grants_skills() -> void:
	_to_cap()
	run.add_counter("attacks_heavy", 10)
	var attack_before := run.stat("attack")
	var cap_level := run.progression.level
	assert_true(run.evolve("goblin_brute"))
	assert_eq(run.progression.level, 1)
	assert_gt(run.stat("attack"), attack_before, "statit säilyvät ja kasvavat")
	assert_true(run.skills.owns("raw_might"), "muoto antaa lajitaidon")
	assert_eq(run.progression.level_cap(), int(DataDB.forms["goblin_brute"]["level_cap"]))
	assert_gt(run.progression.level_cap(), cap_level)


func test_deferring_evolution_banks_xp() -> void:
	_to_cap()
	var banked := run.progression.xp
	run.add_xp(500.0)
	assert_gt(run.progression.xp, banked, "kokemus kertyy talteen katossa")
	run.add_counter("attacks_heavy", 10)
	run.evolve("goblin_brute")
	assert_gt(run.progression.level, 1, "lykätty kokemus nostaa tasoa heti")


func test_second_tier_requires_first() -> void:
	_to_cap()
	run.add_counter("attacks_heavy", 40)
	run.add_counter("kills", 20)
	assert_false("goblin_crusher" in run.available_forms(), "ei suoraan tason 2 muotoon")
	run.evolve("goblin_brute")
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	assert_true("goblin_crusher" in run.available_forms())
	assert_true(run.evolve("goblin_crusher"))
	assert_eq(run.form_id, "goblin_crusher")


func test_unusual_style_unlocks_stone_form_from_any_branch() -> void:
	_to_cap()
	run.add_counter("sneak_attacks", 3)
	run.evolve("goblin_shadow")
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("ate_mineral", 4)
	assert_false("goblin_stone" in run.available_forms(), "tarvitsee myös kipua")
	run.add_counter("damage_taken", 150)
	assert_true("goblin_stone" in run.available_forms())


func test_every_form_is_reachable() -> void:
	# Jokaiselle muodolle on polku: lähtömuodot löytyvät ja ehdot ovat validit
	for id in DataDB.forms:
		var f: Dictionary = DataDB.forms[id]
		if int(f["tier"]) == 0:
			continue
		for p in f["from"]:
			assert_true(DataDB.forms.has(p), "%s: lähtömuoto %s" % [id, p])
			assert_lt(int(DataDB.forms[p]["tier"]), int(f["tier"]))


# --- Nälkä ja syöminen ---
func test_hunger_decays_and_starves() -> void:
	var start := run.hunger
	run.tick_hunger(10.0)
	assert_lt(run.hunger, start)
	run.hunger = 0.0
	assert_gt(run.tick_hunger(1.0), 0.0, "nälkiintyminen tekee vahinkoa")
	run.hunger = 50.0
	assert_eq(run.tick_hunger(1.0), 0.0)


func test_low_hunger_warns() -> void:
	var msgs: Array = []
	run.message.connect(func(t: String, k: String) -> void: msgs.append(k))
	run.hunger = float(DataDB.balance["hunger"]["low"]) + 0.1
	run.tick_hunger(2.0)
	assert_true("warn" in msgs)


func test_eating_restores_hunger_and_counts() -> void:
	run.hunger = 10.0
	var r := run.eat("glow_mushroom")
	assert_gt(run.hunger, 10.0)
	assert_eq(float(run.counters["ate_glow_mushroom"]), 1.0)
	assert_eq(float(run.counters["ate"]), 1.0)
	assert_true(r.has("hunger"))
	run.hunger = run.hunger_max() - 1.0
	run.eat("raw_meat")
	assert_eq(run.hunger, run.hunger_max(), "ei yli maksimin")
	assert_eq(run.eat("tuntematon"), {})


func test_eating_counters_drive_evolution() -> void:
	_to_cap()
	for i in 4:
		run.eat("glow_mushroom")
	assert_true("goblin_spore" in run.available_forms())


# --- Tallennus ---
func test_save_roundtrip_restores_everything() -> void:
	_to_cap()
	run.add_counter("attacks_heavy", 10)
	run.evolve("goblin_brute")
	run.hunger = 42.0
	run.add_counter("kills", 7)
	var data := Save.serialize(run, 1234, {"player_pos": [1.0, 2.0, 3.0]})
	var json := JSON.stringify(data)
	var back: Dictionary = JSON.parse_string(json)
	assert_eq(Save.validate(back, DataDB.forms, DataDB.skills), "")
	var other := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Save.restore(other, back)
	assert_eq(other.form_id, "goblin_brute")
	assert_eq(other.progression.level, run.progression.level)
	assert_eq(other.hunger, 42.0)
	assert_eq(float(other.counters["kills"]), 7.0)
	assert_almost_eq(other.stat("attack"), run.stat("attack"), 0.001)
	assert_eq(other.skills.level("raw_might"), run.skills.level("raw_might"))
	assert_eq(other.progression.level_cap(), run.progression.level_cap())


func test_save_validation_rejects_bad_data() -> void:
	assert_ne(Save.validate({}, DataDB.forms, DataDB.skills), "")
	var data := Save.serialize(run, 1)
	data["form"] = "olematon"
	assert_ne(Save.validate(data, DataDB.forms, DataDB.skills), "")
	data = Save.serialize(run, 1)
	data["version"] = 99
	assert_ne(Save.validate(data, DataDB.forms, DataDB.skills), "")


func test_save_file_roundtrip() -> void:
	var path := "user://test_save.json"
	assert_true(Save.write(Save.serialize(run, 77), path))
	var data := Save.read(path)
	assert_eq(int(data["seed"]), 77)
	Save.delete(path)
	assert_eq(Save.read(path), {})


func test_lines_do_not_cross() -> void:
	run.force_evolve("goblin_shadow")
	run.force_evolve("goblin_stone")
	assert_eq(run.route(), "shadow", "the shared form keeps the route you came by")
	assert_false(run.route_allows("goblin_warlord"), "a shadow line cannot turn back to strength")
	assert_true(run.route_allows("goblin_wraith"))


func test_removed_forms_in_an_old_save_continue_in_a_remaining_form() -> void:
	run.force_evolve("goblin_brute")
	var data := Save.serialize(run, 1)
	data["form"] = "goblin_crested"
	data["form_history"] = ["goblin_weak", "goblin_scaled", "goblin_crested"]
	assert_eq(Save.validate(data, DataDB.forms, DataDB.skills), "")
	var loaded := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Save.restore(loaded, data)
	assert_eq(loaded.form_id, "goblin_crusher")
	assert_eq(loaded.route(), "strength")
