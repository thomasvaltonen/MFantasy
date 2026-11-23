extends GutTest
## Intron aikana mikään ei kerry: pimeänäön ja muiden taitojen osaaminen sekä evoluutioehtojen laskurit alkavat vasta, kun intro on ohi.


func after_each() -> void:
	GameState.counters_paused = false


func test_counters_and_mastery_do_not_grow_while_paused() -> void:
	GameState.new_world(3)
	GameState.new_run()
	GameState.counters_paused = true
	Events.activity.emit("dark", 30.0)
	Events.counter.emit("kills", 3.0)
	assert_eq(float(GameState.run.counters.get("dark_seconds", 0.0)), 0.0, "pimeäaika ei kerry intron aikana")
	assert_eq(float(GameState.run.counters.get("kills", 0.0)), 0.0, "muutkaan laskurit eivät kerry")
	var sk := GameState.run.skills
	var lvl_before := sk.level("dark_sight") if sk.owns("dark_sight") else 0
	GameState.counters_paused = false
	Events.activity.emit("dark", 30.0)
	assert_gt(float(GameState.run.counters.get("dark_seconds", 0.0)), 29.0, "intron jälkeen pimeäaika kerryttää")
	if sk.owns("dark_sight"):
		assert_gte(sk.level("dark_sight"), lvl_before)
