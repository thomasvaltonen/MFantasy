extends GutTest

var v: Vitals


func before_each() -> void:
	v = Vitals.new(30, 50, 10, 1.0)


func test_damage_clamps_at_zero() -> void:
	v.damage(100)
	assert_eq(v.hp, 0.0)
	assert_true(v.is_dead())


func test_heal_clamps_at_max() -> void:
	v.damage(10)
	v.heal(100)
	assert_eq(v.hp, 30.0)


func test_spend_fails_without_stamina() -> void:
	assert_true(v.spend_stamina(40))
	assert_false(v.spend_stamina(40))
	assert_eq(v.stamina, 10.0)


func test_regen_waits_for_delay() -> void:
	v.spend_stamina(20)
	v.tick(0.5)
	assert_eq(v.stamina, 30.0)
	v.tick(0.6)
	assert_gt(v.stamina, 30.0)


func test_drain_reports_empty() -> void:
	assert_true(v.drain_stamina(10))
	assert_false(v.drain_stamina(100))
	assert_eq(v.stamina, 0.0)


func test_balance_data_is_valid() -> void:
	assert_true(DataDB.balance.has("player"))
	assert_true(DataDB.monsters.has("test_enemy"))
