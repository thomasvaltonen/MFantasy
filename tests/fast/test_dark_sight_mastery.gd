extends GutTest
## Pimeänäkö (aloitustaito) kerryttää osaamista pimeässä vietetystä ajasta heti alusta (myös vauvagoblinina).


func test_dark_sight_gains_mastery_from_dark_time() -> void:
	GameState.new_world(5)
	GameState.new_run()
	var sk: SkillSet = GameState.run.skills
	assert_true(sk.owned.has("dark_sight"), "aloitustaito")
	var before := float(sk.owned["dark_sight"]["mastery"]) + 100.0 * float(sk.level("dark_sight"))
	GameState.counters_paused = false
	Events.activity.emit("dark", 60.0)
	var after := float(sk.owned["dark_sight"]["mastery"]) + 100.0 * float(sk.level("dark_sight"))
	assert_ne(before, after, "osaaminen kasvaa")


func test_skill_level_up_gives_player_xp() -> void:
	GameState.new_world(5)
	GameState.new_run()
	var run: RunState = GameState.run
	var xp0 := run.progression.xp
	var lvl0 := run.progression.level
	GameState.counters_paused = false
	Events.activity.emit("dark", 60.0)   # riittää nostamaan Pimeänäön tasoa
	assert_gt(run.skills.level("dark_sight"), 1, "taito nousi")
	assert_true(run.progression.xp > xp0 or run.progression.level > lvl0, "taidon nousu antoi kokemusta")
