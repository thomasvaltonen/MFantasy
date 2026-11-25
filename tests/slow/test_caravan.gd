extends GutTest
## Travellers with a cart on the road (world/caravan.gd): they walk the route, stop for someone standing on the road ahead, and walk on when it is clear.

var region: Region


func before_all() -> void:
	GameState.new_world(5)
	region = Region.new()
	add_child(region)
	region.build("r6", true)


func after_all() -> void:
	region.free()


func _van() -> Caravan:
	for c in region.outdoor.get_children():
		if c is Caravan:
			return c
	return null


func test_caravan_exists_on_the_route_and_walks() -> void:
	var van := _van()
	assert_not_null(van, "there is a caravan")
	assert_gte(van.route.size(), 2)
	var p0 := van.global_position
	for _i in 120:
		await get_tree().physics_frame
	assert_gt(van.global_position.distance_to(p0), 0.5, "it moves along the road")


func test_caravan_waits_for_a_player_on_the_road_and_goes_on_when_clear() -> void:
	var van := _van()
	var pl := Player.new()
	region.add_child(pl)
	var dir := ((van.route[van._i] as Vector3) - van.global_position)
	dir.y = 0.0
	dir = dir.normalized()
	pl.global_position = van.global_position + dir * 3.0
	pl.add_to_group("player")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var before := van.global_position
	for _i in 30:
		await get_tree().physics_frame
	assert_true(van.is_waiting(), "it yields to someone on the road")
	assert_lt(van.global_position.distance_to(before), 0.3, "and does not push through")
	pl.global_position = van.global_position + Vector3(0, 0, 12.0)   # stepped well aside
	for _i in 60:
		await get_tree().physics_frame
	assert_false(van.is_waiting(), "it walks on when the road is clear")
	pl.free()
