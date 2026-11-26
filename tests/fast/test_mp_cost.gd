extends GutTest
## MP-taitojen hinta: alussa kallis, halpenee osaamistason mukana (puolet huipputasolla); tutkimista riittää täydellä MP:llä alussa noin kolmeen kertaan.


func before_each() -> void:
	GameState.new_world(5)
	GameState.new_run()


func test_cost_falls_with_mastery_down_to_half() -> void:
	var sk: SkillSet = GameState.run.skills
	var id := "appraisal"
	assert_true(sk.owns(id))
	var base := 10.0
	assert_almost_eq(sk.mp_cost(id, base), base, 0.001, "tasolla 1 koko hinta")
	var prev := sk.mp_cost(id, base)
	while sk.level(id) < sk.max_level(id):
		sk.owned[id]["level"] += 1
		var c := sk.mp_cost(id, base)
		assert_lt(c, prev, "hinta laskee joka tasolla")
		prev = c
	assert_almost_eq(sk.mp_cost(id, base), base * float(DataDB.balance["mastery"]["mp_cost_min_frac"]), 0.001, "huipputasolla hinta on min_frac x perushinta")


func test_the_baby_goblin_can_appraise_on_full_mp() -> void:
	var run := GameState.run
	# 26.11.: tutkimisen hinta 10 MP, jotta vauvagoblin (MP 10) pystyy tutkimaan sienet
	var cost := run.skills.mp_cost("appraisal", float(DataDB.survival["appraise"]["mp_cost"]))
	var uses := int(floor(run.stat("max_mp") / cost + 0.0001))
	assert_gte(uses, 1, "täydellä MP:llä voi tutkia (MP %.1f, hinta %.2f)" % [run.stat("max_mp"), cost])
	assert_lte(cost, Stats.value(DataDB.balance["stats"], "max_mp", 1) * float(DataDB.forms["goblin_baby"]["stat_mult"]["max_mp"]) + 0.01, "vauvan täysi MP riittää")
	assert_lte(float(DataDB.balance["player"]["mp_regen"]), 1.0, "MP palautuu kohtalaisesti (25.11.: nopeammin kuin ennen)")
