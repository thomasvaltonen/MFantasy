extends GutTest
## Pelitestin tasapainosäännöt (28.11.): puolustus on ainoa suoja (kiinteinä pisteinä), toistuvasta kaadosta saa vähemmän, eikä pelaaja kestä kokoluokan iskuja loputtomiin.


func test_defense_is_the_only_protection_and_bonuses_raise_it() -> void:
	assert_almost_eq(CombatMath.defense(10.0, 0.0), 10.0, 0.001)
	assert_almost_eq(CombatMath.defense(10.0, 2.0), 12.0, 0.001, "kiinteä lisä")
	for f in ["skills", "equipment", "survival"]:
		assert_false("resist_" in FileAccess.get_file_as_string("res://data/%s.json" % f).replace("sleep_crit_resist", ""), "%s: ei vastustuksia" % f)


func test_repeat_kills_teach_less_but_never_nothing() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	var first := run.kill_xp("some_species", 100.0)
	var second := run.kill_xp("some_species", 100.0)
	var last := 0.0
	for _i in 60:
		last = run.kill_xp("some_species", 100.0)
	assert_eq(first, 100.0)
	assert_lt(second, first)
	assert_almost_eq(last, 100.0 * float(DataDB.balance["progression"]["repeat_kill_floor"]), 0.01)
	assert_eq(run.kill_xp("other_species", 100.0), 100.0, "uusi laji opettaa täydet")


func test_threat_kills_have_xp_boosters() -> void:
	assert_eq(Survival.kill_xp_mult("overwhelming"), 5.0)
	assert_eq(Survival.kill_xp_mult("dangerous"), 2.0)
	assert_eq(Survival.kill_xp_mult("evenly matched"), 1.0)
	assert_eq(Survival.kill_xp_mult("weaker"), 1.0)


func test_rare_and_threat_xp_do_not_multiply_each_other() -> void:
	assert_almost_eq(Survival.additive_kill_xp(100.0, 5.0, "overwhelming"), 900.0, 0.001)
	assert_almost_eq(Survival.additive_kill_xp(100.0, 5.0, "dangerous"), 600.0, 0.001)
	assert_almost_eq(Survival.additive_kill_xp(100.0, 1.0, "overwhelming"), 500.0, 0.001)


func test_player_does_not_shrug_off_peers_and_giants() -> void:
	# [muoto, taso, kokoluokka, enintään näin monta osumaa kestetään (mediaani)]
	for row in [["goblin_weak", 1, "peer", 2], ["goblin_weak", 20, "peer", 5], ["goblin_brute", 24, "peer", 12], ["goblin_weak", 20, "large", 2], ["goblin_crusher", 32, "giant", 5]]:
		var hits: Array = []
		for sp in Matchup.of_class(row[2]):
			hits.append(int(Matchup.evaluate(row[0], row[1], sp)["survives"]) + 1)
		hits.sort()
		assert_lte(hits[hits.size() / 2], row[3], "%s L%d vs %s: kestää %d" % [row[0], row[1], row[2], hits[hits.size() / 2]])


func test_levels_give_no_defense_and_only_robust_forms_add_it() -> void:
	assert_eq(float(DataDB.balance["stats"]["defense"]["growth"]), 0.0)
	for fid in DataDB.forms:
		assert_false((DataDB.forms[fid].get("growth", {}) as Dictionary).has("defense"), "%s: ei puolustuskasvua tasoista" % fid)
	var base := float(DataDB.balance["stats"]["defense"]["base"])
	assert_almost_eq(float(Matchup.stats_of("goblin_weak", 20)["defense"]), base, 0.001)
	assert_almost_eq(float(Matchup.stats_of("goblin_shadow", 24)["defense"]), base, 0.001, "ei-robusti muoto ei saa puolustusta")
	assert_gt(float(Matchup.stats_of("goblin_brute", 24)["defense"]), base, "robusti muoto saa evoluutiossa")


func test_defense_never_takes_more_than_half_of_a_hit() -> void:
	assert_eq(float(DataDB.balance["combat"]["min_damage_taken_mult"]), 0.5)
	assert_eq(float(DataDB.balance["combat"]["base_defense"]), float(DataDB.balance["stats"]["defense"]["base"]), "ilman panostusta ei vähennystä")
