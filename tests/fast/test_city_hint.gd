extends GutTest
## The carving beside the treasure house hints at the heirloom to anyone, and reading it is remembered for later.


func test_the_hint_is_readable_untrained_and_remembered() -> void:
	GameState.new_world(5)
	var carving := CityCarving.new()
	carving.entry = DwarfCity.HISTORY.filter(func(h: Array) -> bool: return h[0] == "vault")[0]
	assert_eq(carving.appraise_lines(1).size(), 3, "the last line needs no trained eye")
	carving.free()
	DwarfCity.remember_hints(GameState.run, GameState.world)
	assert_false(GameState.world.flags.get("story", {}).has("heirloom_hint"), "not before it is read")
	GameState.run.discovered["obj_carving_vault"] = true
	DwarfCity.remember_hints(GameState.run, GameState.world)
	assert_eq(float(GameState.world.flags["story"]["heirloom_hint"]), 1.0)
