extends GutTest
## Pelitestin tasapainosäännöt (28.11.): vastustus ei ylitä kattoa, toistuvasta kaadosta saa vähemmän, eikä pelaaja kestä kokoluokan iskuja loputtomiin.


func test_resistance_has_diminishing_returns_and_a_cap() -> void:
	var cap := float(DataDB.balance["combat"]["resist_cap"])
	assert_almost_eq(CombatMath.resist(0.0), 0.0, 0.001)
	assert_gt(CombatMath.resist(0.03), 0.025, "pieni lähde tuntuu lähes kokonaan")
	assert_lt(CombatMath.resist(0.3), 0.3, "yhteissumma heikkenee")
	assert_lte(CombatMath.resist(5.0), cap, "katto")
	assert_lte(cap, 0.5)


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


func test_player_does_not_shrug_off_peers_and_giants() -> void:
	# [muoto, taso, kokoluokka, enintään näin monta osumaa kestetään (mediaani)]
	for row in [["goblin_weak", 1, "peer", 2], ["goblin_weak", 20, "peer", 5], ["goblin_brute", 24, "peer", 12], ["goblin_weak", 20, "large", 2], ["goblin_crusher", 32, "giant", 5]]:
		var hits: Array = []
		for sp in Matchup.of_class(row[2]):
			hits.append(int(Matchup.evaluate(row[0], row[1], sp)["survives"]) + 1)
		hits.sort()
		assert_lte(hits[hits.size() / 2], row[3], "%s L%d vs %s: kestää %d" % [row[0], row[1], row[2], hits[hits.size() / 2]])
