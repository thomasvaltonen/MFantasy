extends GutTest


func test_meal_inspection_matches_duration_transport_and_family_effect() -> void:
	var source := Enemy.new()
	autofree(source)
	source.cfg = {"name": "Test", "size": "large", "family": "lizard"}
	var pickup := Pickup.new()
	autofree(pickup)
	pickup.source = source
	pickup.def = {"eat_time": 1.0}

	var lines := pickup.appraise_lines(3)
	assert_eq(pickup.meal_duration(), 16.0)
	assert_true(str(lines[1]).contains(KeyBindings.key_name("stash")))
	assert_true(str(lines[2]).contains("%.1f" % pickup.meal_duration()))
	assert_eq(lines[3], DataDB.survival["heavy_eating"]["family_effects"]["lizard"]["appraise"])
	source.cfg["size"] = "giant"
	assert_eq(pickup.meal_duration(), 28.0)
	assert_eq(pickup.appraise_lines(1)[1], "Too heavy to drag.")
	pickup.source = null
	assert_eq(pickup.meal_duration(), 1.0)

func test_diet_progress_shows_food_counts_for_a_known_path() -> void:
	GameState.new_run(1)
	var view := EvolutionView.new()
	autofree(view)
	view.run = GameState.run
	view.run.counters["ate_from_lizard"] = 2
	var condition := {"any": [
		{"counter": "ate_from_lizard", "gte": 3},
		{"skill": "lizard_scales", "gte": 1},
	]}
	assert_eq(view._diet_progress(condition), ["Lizard meals: 2 / 3"])
	view.run.counters["ate_from_lizard"] = 6
	assert_eq(view._diet_progress(condition), ["Lizard meals: 3 / 3"])
