extends GutTest
## Kehittäjäkäynnistimen evoluutiopolku (RunState.force_evolve, debug/play/play_form.gd): tason 14 raakalaisgoblin, joka on kasvanut
## vauvasta heikon goblinin kautta, on selvästi vahvempi kuin pelkällä muodon nimellä merkitty heikko goblin samalla tasolla.

func _level_to(run: RunState, lvl: int) -> void:
	while run.progression.level < lvl:
		run.add_xp(run.progression.xp_needed() + 1.0)


func test_evolved_brute_is_stronger_than_a_relabelled_weak_goblin() -> void:
	RunState.start_form = "goblin_baby"
	var real := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	for fid in ["goblin_weak", "goblin_brute"]:
		while not real.progression.at_cap():
			real.add_xp(real.progression.xp_needed() + 1.0)
		assert_true(real.force_evolve(fid), fid)
	_level_to(real, 14)
	RunState.start_form = "goblin_weak"
	var fake := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	_level_to(fake, 14)
	RunState.start_form = "goblin_baby"
	assert_eq(real.form_id, "goblin_brute")
	assert_eq(real.progression.level, 14)
	gut.p("real: hp %.0f atk %.1f def %.1f | fake: hp %.0f atk %.1f def %.1f" % [real.stat("max_hp"), real.stat("attack"), real.stat("defense"), fake.stat("max_hp"), fake.stat("attack"), fake.stat("defense")])
	assert_gt(real.stat("max_hp"), fake.stat("max_hp") * 1.5)
	assert_gt(real.stat("attack"), fake.stat("attack"))
	assert_true(real.skills.owned.has("raw_might"), "muodon taito tulee evoluutiosta")
