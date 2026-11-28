extends GutTest
## Drawing costs with distance: cave lights fade away from the camera (never nearer than their own reach), the starting area has no sky light,
## and far creatures drop shadow, then animation.

var world: World


func before_each() -> void:
	Intro.prologue_enabled = false
	GameState.new_world(1234)
	GameState.intro_pending = false
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	var frames := 0
	while get_tree().get_first_node_in_group("player") == null and frames < 4000:
		frames += 1
		await get_tree().physics_frame
	for _i in 40:
		await get_tree().physics_frame


func test_far_things_cost_less() -> void:
	var lights := world.region.find_children("*", "OmniLight3D", true, false)
	assert_gt(lights.size(), 5)
	for l in lights:
		var o := l as OmniLight3D
		assert_true(o.distance_fade_enabled, "light fades with distance")
		assert_true(o.distance_fade_begin >= o.omni_range, "never fades within its own reach")
	assert_eq(world.region.find_children("*", "DirectionalLight3D", true, false).size(), 0, "no sky light in the starting cave")
	var e: Enemy = null
	for n in get_tree().get_nodes_in_group("enemies"):
		var c := n as Enemy
		if not c.is_giant and not c.is_dead and c._em != null and c._em.ap != null:
			e = c
			break
	assert_not_null(e)
	e.apply_view_distance(100.0)
	assert_false(e._em.ap.active, "far: no animation")
	for mi in e._view_meshes:
		assert_eq((mi as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "far: no shadow")
		assert_gt((mi as MeshInstance3D).visibility_range_end, 0.0, "far: not drawn")
	e.apply_view_distance(5.0)
	assert_true(e._em.ap.active, "near: animates again")
	for i in e._view_meshes.size():
		assert_eq((e._view_meshes[i] as MeshInstance3D).cast_shadow, e._view_near_shadow[i], "near: shadow back")
