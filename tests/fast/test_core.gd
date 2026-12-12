extends GutTest

var run: RunState


func before_each() -> void:
	run = RunState.new(DataDB.balance, DataDB.skills)


func test_data_has_no_validation_errors() -> void:
	assert_eq(DataDB.errors.size(), 0, str(DataDB.errors))


# --- Ehtokieli ---
func test_condition_all_any_not() -> void:
	var ctx := {"counters": {"a": 5.0}, "skills": {"s": 3}, "stats": {"speed": 10.0}}
	assert_true(Conditions.evaluate({"all": [{"counter": "a", "gte": 5}, {"skill": "s", "eq": 3}]}, ctx))
	assert_false(Conditions.evaluate({"all": [{"counter": "a", "gte": 6}, {"skill": "s", "eq": 3}]}, ctx))
	assert_true(Conditions.evaluate({"any": [{"counter": "a", "gte": 6}, {"stat": "speed", "gt": 9}]}, ctx))
	assert_true(Conditions.evaluate({"not": {"counter": "missing", "gt": 0}}, ctx))
	assert_true(Conditions.evaluate({}, ctx))


func test_condition_validation_catches_errors() -> void:
	assert_gt(Conditions.validate({"counter": "x"}, "t").size(), 0)
	assert_eq(Conditions.validate({"counter": "x", "gte": 1}, "t").size(), 0)


# --- Taso ---
func _level_to(level: int) -> void:
	while run.progression.level < level:
		run.add_xp(run.progression.xp_needed())


func test_xp_levels_up_and_grants_points() -> void:
	run.add_xp(run.progression.xp_needed())
	assert_eq(run.progression.level, 2)
	assert_eq(run.progression.skill_points, 1)
	_level_to(3)
	assert_eq(run.progression.skill_points, 2)
	_level_to(4)
	assert_eq(run.progression.skill_points, 3, "yksi piste joka tasolla")


func test_each_evolution_tier_needs_its_target_xp_total() -> void:
	# koko katolle tarvittava XP evoluutiotasoittain (datassa xp_tiers): 2000, 4000, 8000, 13000 ...; taso 1 -> 2 on evoluution jälkeen kalliimpi
	var targets := [2000.0, 4000.0, 8000.0]
	var caps := [20, 24, 32]
	for t in targets.size():
		run.progression.tier = t
		run.progression.cap_override = int(caps[t])
		var total := 0.0
		for l in range(1, int(caps[t])):
			total += run.progression.xp_needed(l)
		assert_almost_eq(total, float(targets[t]), float(targets[t]) * 0.03, "evoluutiotaso %d: katolle tarvittava XP" % t)
	run.progression.tier = 0
	run.progression.cap_override = 20
	var first := run.progression.xp_needed(1)
	run.progression.tier = 1
	run.progression.cap_override = 24
	assert_gt(run.progression.xp_needed(1), first * 3.0, "evoluution jälkeen taso 1 -> 2 maksaa selvästi enemmän")


func test_progression_is_slow_and_stats_scale_down() -> void:
	# ensimmäiseen evoluutioon tarvitaan taso 20 ja noin 2000 XP; taso 20:n statit vastaavat entistä tasoa 10 (kasvu 9/19)
	assert_eq(run.progression.level_cap(), 20)
	var total := 0.0
	for l in range(1, 20):
		total += run.progression.xp_needed(l)
	assert_almost_eq(total, 2000.0, 100.0, "taso 20 vaatii noin 2000 XP")
	_level_to(20)
	var t: Dictionary = DataDB.balance["stats"]
	assert_almost_eq(run.stat("attack"), float(t["attack"]["base"]) + float(t["attack"]["growth"]) * 9.0, 0.1, "taso 20 = vanha taso 10")
	assert_almost_eq(run.stat("max_hp"), float(t["max_hp"]["base"]) + float(t["max_hp"]["growth"]) * 9.0, 0.5)
	assert_eq(run.progression.skill_points, 19, "yksi taitopiste per taso: tasolle 20 mennessä 19")


func test_xp_banks_at_cap() -> void:
	run.add_xp(1000000.0)
	assert_eq(run.progression.level, run.progression.level_cap())
	assert_gt(run.progression.xp, 0.0)


func test_stats_grow_with_level() -> void:
	var a := run.stat("attack")
	run.add_xp(run.progression.xp_needed())
	assert_gt(run.stat("attack"), a)


# --- Taidot ---
func test_start_skill_owned() -> void:
	var started := false
	for id in DataDB.skills:
		if DataDB.skills[id].get("start", false):
			assert_true(run.skills.owns(id))
			started = true
	assert_true(started)


func test_repetition_unlocks_skill_and_emits_message() -> void:
	var msgs: Array = []
	run.message.connect(func(t: String, k: String) -> void: msgs.append(k))
	# Etsi taito, joka avautuu yhdellä laskurilla
	var found := ""
	for id in DataDB.skills:
		var u: Dictionary = DataDB.skills[id].get("unlock", {})
		if u.has("counter") and u.has("gte") and not run.skills.owns(id):
			found = id
			run.add_counter(u["counter"], float(u["gte"]))
			break
	assert_ne(found, "")
	assert_true(run.skills.owns(found))
	assert_true("milestone" in msgs)   # uusi taito: virstanpylväsilmoitus


func test_mastery_levels_skill() -> void:
	var id := ""
	for k in DataDB.skills:
		if run.skills.owns(k):
			id = k
	var counter: String = DataDB.skills[id]["mastery"].keys()[0]
	var before := run.skills.level(id)
	run.add_counter(counter, 1000.0)
	assert_gt(run.skills.level(id), before)


func test_modifier_scales_with_level() -> void:
	var id := "club_sense"
	run.skills.grant(id, true)
	var m1 := run.mod("damage_mult")
	run.skills.add_mastery(id, 1000.0)
	assert_gt(run.mod("damage_mult"), m1)


func test_old_save_with_the_removed_bought_skill_gets_the_points_back() -> void:
	run.forms = DataDB.forms
	var data := Save.serialize(run, 1)
	data["skills"]["frenzy"] = {"level": 2, "mastery": 0.0}
	data["skill_points"] = 1
	assert_eq(Save.validate(data, DataDB.forms, DataDB.skills), "")
	Save.restore(run, data)
	assert_false(run.skills.owns("frenzy"))
	assert_eq(run.progression.skill_points, 6)


func test_discovery_gives_xp_once() -> void:
	assert_true(run.discover("test_enemy"))
	assert_false(run.discover("test_enemy"))


func test_damaged_save_is_refused_instead_of_crashing_restore() -> void:
	run.forms = DataDB.forms
	var good := Save.serialize(run, 1)
	assert_eq(Save.validate(good, DataDB.forms, DataDB.skills), "")
	for k in ["skills", "counters", "stat_table"]:
		var bad := good.duplicate(true)
		bad[k] = []
		assert_ne(Save.validate(bad, DataDB.forms, DataDB.skills), "", k + " as a list is refused")
	var broken_skill := good.duplicate(true)
	broken_skill["skills"]["club_sense"] = 3
	assert_ne(Save.validate(broken_skill, DataDB.forms, DataDB.skills), "")
