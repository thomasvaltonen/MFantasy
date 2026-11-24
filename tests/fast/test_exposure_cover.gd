extends GutTest
## Altistus ja kolmen säteen suoja (puhtaat funktiot): avoimessa erottuu kauemmas, ahtaassa ja seinää vasten huonommin; osittainen suoja lyhentää näkökantamaa, täysi suoja estää havainnon.

func _ex() -> Dictionary:
	return DataDB.balance["world"]["exposure"]


func _cv() -> Dictionary:
	return DataDB.balance["world"]["cover"]


func test_open_hall_exposes_more_than_a_corridor() -> void:
	var open_lens := [14.0, 14.0, 14.0, 14.0, 14.0, 14.0, 14.0, 14.0]
	var corridor := [14.0, 1.2, 14.0, 1.2, 14.0, 1.2, 14.0, 1.2]
	assert_gt(Detection.exposure(open_lens, _ex()), Detection.exposure(corridor, _ex()) + 0.3)


func test_standing_against_a_wall_lowers_exposure() -> void:
	var centre := [9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0]
	var wall := [0.4, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0]
	assert_lt(Detection.exposure(wall, _ex()), Detection.exposure(centre, _ex()), "seinää vasten erottuu huonommin")


func test_exposure_scales_sight_between_closed_and_open_multipliers() -> void:
	assert_almost_eq(Detection.exposure_mult(1.0, _ex()), float(_ex()["open_mult"]), 0.001)
	assert_almost_eq(Detection.exposure_mult(0.0, _ex()), float(_ex()["closed_mult"]), 0.001)
	assert_gt(float(_ex()["open_mult"]), 1.0)
	assert_lt(float(_ex()["closed_mult"]), 1.0)


func test_visible_fraction_of_three_rays() -> void:
	assert_eq(Detection.visible_fraction([true, true, true]), 1.0)
	assert_almost_eq(Detection.visible_fraction([true, false, false]), 1.0 / 3.0, 0.001, "matala kivi peittää vartalon ja jalat, pää näkyy")
	assert_eq(Detection.visible_fraction([false, false, false]), 0.0)


func test_partial_cover_shortens_sight_and_full_cover_blocks_it() -> void:
	assert_eq(Detection.cover_mult(0.0, _cv()), 0.0)
	assert_eq(Detection.cover_mult(1.0, _cv()), 1.0)
	assert_lt(Detection.cover_mult(1.0 / 3.0, _cv()), Detection.cover_mult(2.0 / 3.0, _cv()))
	assert_gt(Detection.cover_mult(1.0 / 3.0, _cv()), 0.0)


func test_sneaking_head_is_lower_than_standing() -> void:
	assert_lt(float(_cv()["sneak_head_h"]), float(_cv()["head_h"]), "hiipivän pää on matalammalla: matala kivi peittää hänet kokonaan")
