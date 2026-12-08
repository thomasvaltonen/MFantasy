extends GutTest
## Hulluus järjestelmänä (core/madness.gd, docs/plans/world/suunnitelma_torni.md kohta 6): kohtauksen valinta siemenellä, oma vahinko vain raivossa,
## epäröinti kerran yksilöä kohden, mutiseva kohtaus heikentää aisteja, selkeyskerroin 0 = ei kohtauksia.


func _cfg() -> Dictionary:
	return Madness.of("cursed_goblin")


func _rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r


func test_species_have_madness_data() -> void:
	assert_false(_cfg().is_empty(), "riivatulla on hulluus")
	assert_false(Madness.of("hollow_eyed_goblin").is_empty(), "puoliksi selväjärkisellä on lievempi hulluus")
	assert_false(Madness.of("hollow_eyed_goblin")["kinds"].has("frenzy"), "selväjärkisemmät eivät raivoa")


func test_pick_is_deterministic_with_a_seed_and_covers_every_kind() -> void:
	var a: Array = []
	var b: Array = []
	var r1 := _rng(77)
	var r2 := _rng(77)
	var seen := {}
	for i in 300:
		var k := Madness.pick(_cfg(), r1)
		a.append(k)
		b.append(Madness.pick(_cfg(), r2))
		seen[k] = true
	assert_eq(a, b, "sama siemen, samat kohtaukset")
	for k in ["frenzy", "freeze", "wail", ""]:
		assert_true(seen.has(k), "kohtaus %s esiintyy" % k)


func test_clarity_zero_means_no_fits() -> void:
	var r := _rng(5)
	for i in 200:
		assert_eq(Madness.pick(_cfg(), r, 0.0), "")


func test_only_frenzy_hurts_kin() -> void:
	assert_true(Madness.hurts_kin("frenzy"))
	assert_false(Madness.hurts_kin("freeze"))
	assert_false(Madness.hurts_kin("wail"))
	assert_false(Madness.hurts_kin(""))


func test_freeze_weakens_senses() -> void:
	assert_lt(Madness.sense_mult(_cfg(), "freeze"), 0.6)
	assert_eq(Madness.sense_mult(_cfg(), "frenzy"), 1.0)
	assert_eq(Madness.sense_mult(_cfg(), ""), 1.0)


func test_hesitation_happens_once() -> void:
	var r := _rng(9)
	var h := Madness.hesitation(_cfg(), false, r)
	assert_between(h, 1.0, 2.0, "ensinäkemällä epäröi 1-2 s")
	assert_eq(Madness.hesitation(_cfg(), true, r), 0.0, "toisella kerralla ei epäröi")


func test_frenzied_kin_hit_does_not_turn_the_victim_on_the_player() -> void:
	var e := Enemy.new()
	e.monster_id = "cursed_goblin"
	add_child_autofree(e)
	await get_tree().physics_frame
	e.madness_hurt(5.0, e.global_position + Vector3(1, 0, 0))
	assert_lt(e.hp, e.max_hp, "osui")
	assert_false(e.provoked, "toverin isku ei provosoi pelaajaa vastaan")
	e.madness_hurt(999.0, e.global_position + Vector3(1, 0, 0))
	assert_true(e.is_dead)
	assert_true(e.killed_by_enemy, "raivon tappo ei ole pelaajan tappo (ei laskureita)")


func test_enemy_fit_ends_on_hit_and_hesitates_once() -> void:
	var e := Enemy.new()
	e.monster_id = "cursed_goblin"
	add_child_autofree(e)
	await get_tree().physics_frame
	e.start_fit("freeze")
	assert_eq(e.madness_kind, "freeze")
	e.take_hit(1.0, e.global_position + Vector3(1, 0, 0), 0.0, false)
	assert_eq(e.madness_kind, "", "isku katkaisee kohtauksen")
	e._notice()
	assert_gt(e._hesitate_t, 0.0, "ensinäkemällä epäröi")
	e._hesitate_t = 0.0
	e._notice()
	assert_eq(e._hesitate_t, 0.0, "vain kerran")

