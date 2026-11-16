extends GutTest
## Bottiajo: tasapainon raja-arvot (ensimmäinen evoluutio noin 8-12 min, kaikki haarat saavutettavissa).


func test_first_evolution_timing_is_in_target_window() -> void:
	var rep := Sim.report(40, 3)
	for a in rep:
		var s: Dictionary = rep[a]["first_evo_min"]
		assert_gt(int(s["n"]), 30, "%s: suurin osa kierroksista evolvoituu" % a)
		assert_between(float(s["mean"]), 6.0, 14.0, "%s: ensimmäinen evoluutio keskimäärin %.1f min" % [a, float(s["mean"])])
		assert_eq(int(rep[a]["stuck_before_first"]), 0, "%s: ei jumiin" % a)


func test_every_second_tier_form_is_reachable_by_some_style() -> void:
	var rep := Sim.report(60, 11)
	var seen := {}
	for a in rep:
		for f in rep[a]["tier2_forms"]:
			seen[f] = true
	for id in DataDB.forms:
		if int(DataDB.forms[id]["tier"]) == 2:
			assert_true(seen.has(id), "%s on saavutettavissa jollain pelityylillä" % id)


func test_second_evolution_is_not_absurdly_late() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for a in Sim.ARCHETYPES:
		var r := Sim.simulate_run(rng, a)
		if float(r["second_evo_s"]) > 0.0:
			assert_lt(float(r["second_evo_s"]) / 60.0, 45.0, "%s: toinen evoluutio %.0f min" % [a, float(r["second_evo_s"]) / 60.0])


func test_sim_is_deterministic_for_a_seed() -> void:
	var a := Sim.report(10, 99)
	var b := Sim.report(10, 99)
	assert_eq(JSON.stringify(a), JSON.stringify(b))
