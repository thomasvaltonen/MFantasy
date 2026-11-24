extends GutTest
## Väistäminen liikkeessä (Separation.steer): edessä oleva hahmo kierretään, takana tai kaukana oleva ei vaikuta.

func test_neighbour_ahead_bends_the_path_sideways() -> void:
	var out := Separation.steer(Vector3.ZERO, Vector3(0, 0, -1), 0.5, [{"pos": Vector3(0, 0, -1.5), "r": 0.5}])
	assert_gt(absf(out.x), 0.2, "kulkusuunta kääntyy sivuun")
	assert_lt(out.z, 0.0, "etenee silti eteenpäin")


func test_head_on_pair_both_sidestep_to_their_own_right() -> void:
	var a := Separation.steer(Vector3(0, 0, 0), Vector3(0, 0, -1), 0.5, [{"pos": Vector3(0, 0, -1.4), "r": 0.5}])
	var b := Separation.steer(Vector3(0, 0, -1.4), Vector3(0, 0, 1), 0.5, [{"pos": Vector3(0, 0, 0), "r": 0.5}])
	assert_lt(a.x * b.x, 0.0, "vastakkain tulevat väistävät eri puolille (kumpikin omalle oikealleen), eivät jää jonoon")


func test_neighbour_behind_or_far_does_not_change_direction() -> void:
	var dir := Vector3(0, 0, -1)
	assert_eq(Separation.steer(Vector3.ZERO, dir, 0.5, [{"pos": Vector3(0, 0, 1.0), "r": 0.5}]), dir, "takana")
	assert_eq(Separation.steer(Vector3.ZERO, dir, 0.5, [{"pos": Vector3(0, 0, -9.0), "r": 0.5}]), dir, "kaukana")


func test_neighbour_on_the_right_pushes_left() -> void:
	var out := Separation.steer(Vector3.ZERO, Vector3(0, 0, -1), 0.5, [{"pos": Vector3(0.9, 0, -0.6), "r": 0.5}])
	assert_lt(out.x, 0.0, "oikealla oleva väistetään vasemmalle")
