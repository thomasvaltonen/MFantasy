extends GutTest
## Angle-graded senses and the look-around that replaced spinning (user request 13.12.2026).


func test_senses_fall_off_smoothly_with_the_angle() -> void:
	var front := Detection.angle_mult(0.0, 40.0, 0.6, 0.3)
	var side := Detection.angle_mult(90.0, 40.0, 0.6, 0.3)
	var back := Detection.angle_mult(180.0, 40.0, 0.6, 0.3)
	assert_eq(front, 1.0)
	assert_almost_eq(side, 0.6, 0.001)
	assert_almost_eq(back, 0.3, 0.001)
	assert_between(Detection.angle_mult(135.0, 40.0, 0.6, 0.3), back, side)


func test_looking_around_sweeps_both_sides_without_going_round() -> void:
	var look := LookAround.attach(null)
	add_child_autofree(look)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var facing := 0.0
	var lowest := 0.0
	var highest := 0.0
	for i in 600:
		facing = look.step(facing, 1.0 / 60.0, rng)
		lowest = minf(lowest, facing)
		highest = maxf(highest, facing)
	assert_gt(highest, 0.05, "turns one way")
	assert_lt(lowest, -0.05, "and the other")
	assert_lt(highest - lowest, PI, "never spins round")
