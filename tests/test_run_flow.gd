extends GutTest
## Kerrokset, alueet, pomo, laskeutuminen ja roguelite-muistot.


func before_each() -> void:
	Meta.path_override = "user://test_meta.json"
	Meta.reset_cache()
	if FileAccess.file_exists("user://test_meta.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_meta.json"))
	Meta.reset_cache()


func after_each() -> void:
	GameState.depth = 0
	GameState.continue_run = false
	get_tree().paused = false
	Fx.reset()


func _level(depth: int = 0) -> Node3D:
	GameState.new_run(4242)
	GameState.depth = depth
	GameState.continue_run = true
	var lv: Node3D = load("res://world/level.tscn").instantiate()
	add_child_autofree(lv)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return lv


func test_zone_layout_matches_data() -> void:
	var total := DataDB.depth_count()
	assert_gt(total, 6, "useita kerroksia")
	var seen_zones := {}
	var bosses := 0
	for d in total:
		var info := DataDB.zone_info(d)
		seen_zones[info["zone"]] = true
		if info["boss"]:
			bosses += 1
	assert_eq(seen_zones.size(), DataDB.zones["order"].size(), "kaikki alueet käydään")
	assert_eq(bosses, DataDB.zones["order"].size(), "jokaisen alueen lopussa pomo")
	assert_true(DataDB.zone_info(total - 1)["boss"], "viimeinen kerros on pomo")
	assert_true(DataDB.is_last_depth(total - 1))
	assert_false(DataDB.is_last_depth(0))


func test_normal_floor_has_stairs_enemies_and_no_boss() -> void:
	var lv := await _level(0)
	assert_false(lv.is_boss_floor)
	assert_not_null(lv.exit_stairs, "portaat laskeutumiseen")
	assert_null(lv.boss)
	assert_gt(get_tree().get_nodes_in_group("enemies").size(), 2)
	assert_eq(lv.gen.secrets.size(), 1, "yksi salahuone")


func test_boss_floor_has_dormant_boss_and_no_stairs_until_it_dies() -> void:
	var first_boss_depth := int(DataDB.zones["zones"][DataDB.zones["order"][0]]["floors"])
	var lv := await _level(first_boss_depth)
	assert_true(lv.is_boss_floor)
	assert_not_null(lv.boss)
	assert_true(lv.boss.dormant, "pomo nukkuu, kunnes areenalle astutaan")
	assert_null(lv.exit_stairs)
	lv.boss.take_hit(99999.0, lv.boss.global_position + Vector3(1, 0, 0), 1.0, true, false)
	await get_tree().physics_frame
	assert_not_null(lv.exit_stairs, "pomon kaaduttua tie syvemmälle aukeaa")
	assert_gt(get_tree().get_nodes_in_group("bosses").size(), 0)


func test_boss_wakes_when_player_enters_arena_and_enrages() -> void:
	var first_boss_depth := int(DataDB.zones["zones"][DataDB.zones["order"][0]]["floors"])
	var lv := await _level(first_boss_depth)
	var player: Player = get_tree().get_first_node_in_group("player")
	player.global_position = lv.room_center(1) + Vector3(0, 0.05, 6)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	assert_false(lv.boss.dormant, "pomo heräsi")
	var frac: float = float(lv.boss.cfg["boss"]["enrage_hp_frac"])
	lv.boss.take_hit(lv.boss.max_hp * (1.0 - frac) + 1.0, player.global_position, 1.0, false, false)
	assert_true(lv.boss.enraged, "pomo raivostuu")
	assert_gt(lv.boss._chase_speed(), float(lv.boss.cfg["chase_speed"]))


func test_enemy_power_scales_with_depth() -> void:
	var e0 := Enemy.new()
	e0.monster_id = "test_enemy"
	e0.power = 1.0
	add_child_autofree(e0)
	var e5 := Enemy.new()
	e5.monster_id = "test_enemy"
	e5.power = 2.0
	add_child_autofree(e5)
	await get_tree().physics_frame
	assert_gt(e5.max_hp, e0.max_hp)
	assert_gt(e5.damage_value(), e0.damage_value())
	assert_gt(e5.xp_value(), e0.xp_value())


func test_rare_variant_gives_much_more_xp() -> void:
	var a := Enemy.new()
	a.monster_id = "test_enemy"
	add_child_autofree(a)
	var b := Enemy.new()
	b.monster_id = "test_enemy"
	b.rare = true
	add_child_autofree(b)
	await get_tree().physics_frame
	assert_gt(b.xp_value(), a.xp_value() * 3.0)
	assert_gt(b.max_hp, a.max_hp)


func test_descend_keeps_run_and_advances_depth() -> void:
	var lv := await _level(0)
	var run: RunState = GameState.run
	run.add_counter("kills", 7)
	var level_before := run.progression.level
	var player: Player = get_tree().get_first_node_in_group("player")
	player.vitals.hp = player.vitals.max_hp * 0.5
	GameState.descend()  # ei vaihda kohtausta testissä, mutta asettaa tilan
	assert_eq(GameState.depth, 1)
	assert_true(GameState.continue_run)
	assert_almost_eq(float(GameState.carry["hp"]), 0.5, 0.01, "HP kulkee mukana")
	lv.queue_free()
	await get_tree().process_frame
	var lv2: Node3D = load("res://world/level.tscn").instantiate()
	add_child_autofree(lv2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(GameState.run, run, "sama kierros jatkuu")
	assert_eq(float(GameState.run.counters["kills"]), 7.0)
	assert_eq(GameState.run.progression.level, level_before)
	var p2: Player = get_tree().get_first_node_in_group("player")
	assert_gt(p2.vitals.hp, p2.vitals.max_hp * 0.5, "laskeutuessa palautuu vähän HP:tä")
	assert_lt(p2.vitals.hp, p2.vitals.max_hp + 0.01)


func test_same_seed_same_floor_layout() -> void:
	GameState.new_run(777)
	GameState.depth = 1
	var a := CaveGen.new()
	a.generate(GameState.floor_seed(), DataDB.balance["world"])
	var b := CaveGen.new()
	b.generate(GameState.floor_seed(), DataDB.balance["world"])
	assert_eq(a.floor_cells, b.floor_cells)
	GameState.depth = 2
	var c := CaveGen.new()
	c.generate(GameState.floor_seed(), DataDB.balance["world"])
	assert_ne(a.floor_cells, c.floor_cells, "eri kerrokset eroavat")


func test_breaking_a_secret_wall_opens_the_pocket() -> void:
	var lv := await _level(0)
	var player: Player = get_tree().get_first_node_in_group("player")
	var sw := get_tree().get_first_node_in_group("secret_walls") as SecretWall
	assert_not_null(sw)
	var pocket: Vector2i = lv.gen.secrets[0]["pocket"]
	assert_true(lv.gen.is_floor(pocket.x, pocket.y))
	var plug: Vector2i = lv.gen.secrets[0]["plug"]
	assert_false(lv.gen.is_floor(plug.x, plug.y))
	sw.hit(false)  # kevyt isku ei riitä
	assert_false(lv.secret_claims[0]["opened"])
	sw.hit(true)
	await get_tree().process_frame
	assert_true(lv.gen.is_floor(plug.x, plug.y), "seinä avautui")
	assert_true(lv.secret_claims[0]["opened"])
	# taskussa käynti antaa palkinnon
	var xp_before := GameState.run.progression.xp
	var lvl_before := GameState.run.progression.level
	player.global_position = lv.secret_claims[0]["center"] + Vector3(0, 0.05, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(lv.secret_claims[0]["claimed"])
	assert_eq(float(GameState.run.counters.get("secrets_found", 0.0)), 1.0)
	assert_true(GameState.run.progression.xp > xp_before or GameState.run.progression.level > lvl_before)


func test_appraisal_hints_at_secret_walls() -> void:
	var sw := SecretWall.new()
	assert_eq(sw.appraise_lines(1).size(), 1)
	assert_eq(sw.appraise_lines(3).size(), 3)
	sw.free()


# --- Roguelite-muistot ---

func test_meta_remembers_forms_and_carries_mastery() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	assert_true("goblin_brute" in run.seen_forms, "avautunut haara kirjautuu")
	run.skills.grant("club_sense", true)
	run.skills.add_mastery("club_sense", 40.0)
	var total := run.skills.total_mastery("club_sense")
	Meta.record_run_end(run, 3, false)
	Meta.reset_cache()  # luetaan levyltä
	assert_true(Meta.remembered_forms().has("goblin_brute"))
	assert_eq(int(Meta.data()["deaths"]), 1)
	assert_eq(int(Meta.data()["best_depth"]), 3)
	# uusi kierros: osa osaamisesta mukana, mutta ei kaikki
	var fresh := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Meta.apply_to_run(fresh)
	assert_true(fresh.skills.owns("club_sense"))
	var got := fresh.skills.total_mastery("club_sense")
	assert_gt(got, 0.0)
	assert_lt(got, total, "vain pieni osa säilyy")
	assert_eq(fresh.form_id, "goblin_weak", "muoto nollautuu")
	assert_eq(fresh.progression.level, 1)


func test_form_skills_are_not_carried_over() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	run.evolve("goblin_brute")
	run.skills.add_mastery("raw_might", 50.0)
	Meta.record_run_end(run, 1, false)
	assert_false(Meta.data()["mastery"].has("raw_might"), "lajitaidot kuuluvat muotoon")


func test_wins_are_counted() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Meta.record_run_end(run, 8, true)
	assert_eq(int(Meta.data()["wins"]), 1)
