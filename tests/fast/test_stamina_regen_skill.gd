extends GutTest
## Kestävyys-taito nopeuttaa kestävyyden palautumista tasoittain.


func test_endurance_raises_stamina_regen_by_level() -> void:
	GameState.new_world(5)
	GameState.new_run()
	var sk: SkillSet = GameState.run.skills
	sk.grant("endurance", true)
	assert_almost_eq(sk.modifier("stamina_regen_mult"), 0.06, 0.0001, "taso 1")
	sk.owned["endurance"]["level"] = 5
	assert_almost_eq(sk.modifier("stamina_regen_mult"), 0.30, 0.0001, "taso 5")
	sk.owned["endurance"]["level"] = 10
	assert_almost_eq(sk.modifier("stamina_regen_mult"), 0.60, 0.0001, "taso 10")
