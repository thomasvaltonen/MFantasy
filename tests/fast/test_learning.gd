extends GutTest
## Learning by doing: a skill's own route learns it at full speed, others slowly, and the share carries over.

var run: RunState


func before_each() -> void:
	run = RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)


func test_route_decides_the_speed() -> void:
	assert_eq(run.learn_speed("blood_rush"), 0.5, "before the first evolution")
	assert_eq(run.learn_speed("venom_breath"), 0.0, "only the magic route")
	run.force_evolve("goblin_shadow")
	assert_eq(run.learn_speed("blood_rush"), 0.25, "another route")
	assert_eq(run.learn_speed("predator_sight"), 1.0)


func test_progress_adds_up_to_the_skill_and_survives_saving() -> void:
	run.add_counter("kills_while_hidden", 4.0)
	assert_false(run.skills.owns("predator_sight"))
	assert_almost_eq(float(run.learning["predator_sight"]), 0.5, 0.01)
	var loaded := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	Save.restore(loaded, Save.serialize(run, 1))
	assert_almost_eq(float(loaded.learning["predator_sight"]), 0.5, 0.01)
	loaded.force_evolve("goblin_shadow")
	var passives := loaded.skills.slots_used("passive")
	loaded.add_counter("kills_while_hidden", 2.0)
	assert_true(loaded.skills.owns("predator_sight"))
	assert_true(loaded.skills.is_equipped("predator_sight"), "goes into a free active slot")
	assert_eq(loaded.skills.slots_used("passive"), passives)


func test_magic_form_grants_the_fireball() -> void:
	run.force_evolve("goblin_spore")
	assert_true(run.skills.owns("fireball"))


func test_magic_only_skills_are_not_learned_elsewhere() -> void:
	run.force_evolve("goblin_brute")
	run.add_counter("ate_from_spider", 20.0)
	assert_false(run.skills.owns("venom_breath"))
	assert_false(run.learning.has("venom_breath"))
	var mage := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	mage.force_evolve("goblin_spore")
	mage.add_counter("ate_from_spider", 5.0)
	mage.add_counter("slain_young_golem", 6.0)
	assert_true(mage.skills.owns("venom_breath"))
	assert_true(mage.skills.owns("summon_elemental"))
