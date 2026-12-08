extends GutTest
## Ei tasoskaalausta (docs/core/decisions.md 19.11.): vihollisen arvot ovat lajikohtaisia ja kiinteitä; ne eivät riipu pelaajan tasosta, etenemisestä tai alueesta.
## Vain harvinainen yksilö poikkeaa (selvästi, ja se erottuu ulkonäöltä).


func _enemy(species: String, region: String, rare_flag := false) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = region
	e.rare = rare_flag
	add_child_autofree(e)
	return e


func test_regions_have_no_power_multiplier() -> void:
	for rid in DataDB.regions["regions"]:
		assert_false(DataDB.region_def(rid).has("power"), "%s: alueella ei ole voimakerrointa" % rid)
	assert_false("power" in _enemy("test_enemy", "r1"), "vihollisella ei ole voimakerrointa")


func test_enemy_values_do_not_depend_on_player_level_progress_or_region() -> void:
	GameState.new_world(11)
	var base := {}
	for sid in DataDB.monsters:
		var e := _enemy(sid, "r1")
		base[sid] = [e.max_hp, e.damage_value(), e.xp_value()]
		assert_eq(e.max_hp, float(DataDB.monsters[sid]["max_hp"]), "%s: HP on lajin kiinteä arvo" % sid)
		assert_almost_eq(e.damage_value(), CombatMath.enemy_damage(DataDB.monsters[sid]), 0.001, "%s: vahinko on lajin kiinteä arvo (x kokoluokan kiinteä kerroin)" % sid)
	# pelaaja vahvistuu monella tasolla ja evoluutiolla, vihollisia luodaan eri alueille
	for _i in 12:
		GameState.run.add_xp(GameState.run.progression.xp_needed())
	GameState.run.form_id = "goblin_crusher"
	for rid in ["r2", "r5", "r6"]:
		for sid in DataDB.monsters:
			var e2 := _enemy(sid, rid)
			assert_eq([e2.max_hp, e2.damage_value()], base[sid].slice(0, 2), "%s alueella %s: voima ei muutu pelaajan tasosta tai alueesta" % [sid, rid])
	GameState.run.form_id = "goblin_weak"


func test_rare_individuals_are_the_only_exception_and_look_different() -> void:
	var common := _enemy("test_enemy", "r1")
	var rare := _enemy("test_enemy", "r1", true)
	assert_gt(rare.max_hp, common.max_hp, "harvinainen yksilö on vahvempi")
	assert_gt(rare._em.root.scale.x, common._em.root.scale.x * 1.04, "harvinainen yksilö on hieman isompi (balance.world.rare_scale 1,08, 3.12.; tunnistetaan ensisijaisesti sävystä)")
	for c in rare.get_children():
		assert_false(c is OmniLight3D, "harvinaisella yksilöllä ei ole valoa (pimeys on OK)")
	assert_true((rare.appraise_lines(2)[0] as String).contains("rare"), "Arviointi mainitsee harvinaisuuden")
	var base_xp := float(DataDB.monsters["test_enemy"]["xp"])
	assert_almost_eq(rare.xp_value(), Survival.additive_kill_xp(base_xp, 5.0, rare.threat_text()) * 1.2, 0.001, "harvinaisuus- ja vaikeusbonus lisätään perus-XP:n päälle (vihollisten XP x1,2 7.12.)")


func test_difficulty_grows_with_depth_through_species_not_multipliers() -> void:
	# alueen keskimääräinen uhka (sqrt(HP x vahinko), painotettu) kasvaa syvemmälle mentäessä, ja syvemmällä on myös heikkoja lajeja (helppoa saalista)
	var order := ["r1", "r2", "r3", "r4", "r5", "r6"]
	var means: Array = []
	var weak_deep := 0
	for rid in order:
		var tot := 0.0
		var wsum := 0.0
		for m in DataDB.region_def(rid)["monsters"]:
			tot += Ecology.species_strength(str(m["type"])) * float(m["weight"])
			wsum += float(m["weight"])
			if rid in ["r4", "r5", "r6"] and Ecology.species_strength(str(m["type"])) < 20.0:
				weak_deep += 1
		means.append(tot / wsum)
	# pääreitti r1 -> r4 kovenee; r5 on vapaaehtoinen sivuhaara (kirottujen torni, decisions.md 3.12. ja 6.12.), jonka vaara on hulluudessa
	# ja korkeudessa eikä lajien voimassa, joten sitä ei verrata syvyysjärjestykseen
	for i in range(1, 4):
		assert_gt(float(means[i]), float(means[i - 1]) * 0.98, "%s ei ole selvästi helpompi kuin %s" % [order[i], order[i - 1]])
	assert_gt(float(means[3]), float(means[0]) * 3.0, "syvä alue on selvästi vaikeampi kuin aloitusalue")
	assert_gt(weak_deep, 0, "syvemmällä on myös heikkoja lajeja (helppoa saalista)")
