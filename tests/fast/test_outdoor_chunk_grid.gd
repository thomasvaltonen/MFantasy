extends GutTest


func test_ground_stays_solid_across_both_seams_and_tiles_unload_on_return() -> void:
	var grid := OutdoorChunkGrid.new()
	add_child_autofree(grid)
	grid.set_process(false)
	var spawn := Vector2(32, 32)
	grid.start(7, spawn)
	assert_eq(grid.loaded_tiles(), [Vector2i.ZERO])
	var points := [
		spawn, Vector2(63, 63), Vector2(65, 65), Vector2(61, 61),
		Vector2(104, 104), Vector2(104, 24), Vector2(24, 104), spawn
	]
	var visited := {}
	var missed := 0
	var max_error := 0.0
	for i in range(1, points.size()):
		var from: Vector2 = points[i - 1]
		var to: Vector2 = points[i]
		var steps := ceili(from.distance_to(to) / 0.65)
		for step in range(1, steps + 1):
			var xz := from.lerp(to, float(step) / steps)
			var ground := grid.ground(xz)
			grid.stream_step(ground)
			await get_tree().physics_frame
			var tile := Vector2i((xz / OutdoorChunkGrid.TILE_SIZE).floor())
			if not tile in grid.loaded_tiles():
				missed += 1
				continue
			visited[tile] = true
			var ray := PhysicsRayQueryParameters3D.create(ground + Vector3.UP, ground + Vector3.DOWN)
			var trunks := grid._loaded[tile].get_node("Trunks") as StaticBody3D
			ray.exclude = [trunks.get_rid()]
			var hit := grid.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty():
				missed += 1
			else:
				max_error = maxf(max_error, absf(float(hit["position"].y) - ground.y))
	assert_eq(visited.size(), 4)
	assert_eq(missed, 0)
	assert_lt(max_error, 0.15)
	# The initial tile returns; the far diagonal tile is outside retention range.
	assert_true(Vector2i.ZERO in grid.loaded_tiles())
	assert_false(Vector2i.ONE in grid.loaded_tiles())


func test_trees_and_trunks_stream_together_and_regenerate_at_the_same_positions() -> void:
	var grid := OutdoorChunkGrid.new()
	add_child_autofree(grid)
	grid.set_process(false)
	var spawn := Vector2(32, 32)
	grid.start(7, spawn)
	var first := grid._loaded[Vector2i.ZERO]
	var original := _tree_positions(first)
	var trunks := first.get_node("Trunks") as StaticBody3D
	assert_gt(original.size(), 0)
	assert_eq(trunks.get_child_count(), original.size() * 2)
	var trunk := trunks.get_child(0) as CollisionShape3D
	await get_tree().physics_frame
	var center := trunk.global_position
	var ray := PhysicsRayQueryParameters3D.create(center + Vector3.LEFT * 2.0, center + Vector3.RIGHT * 2.0)
	var hit := grid.get_world_3d().direct_space_state.intersect_ray(ray)
	assert_eq(hit.get("collider"), trunks)

	grid.stream_step(grid.ground(Vector2(112, 112)))
	assert_false(Vector2i.ZERO in grid.loaded_tiles())
	assert_false(first.is_inside_tree())
	await get_tree().process_frame
	assert_false(is_instance_valid(first))

	for _i in 64:
		grid.stream_step(grid.ground(spawn))
		if Vector2i.ZERO in grid.loaded_tiles():
			break
	assert_true(Vector2i.ZERO in grid.loaded_tiles())
	assert_eq(_tree_positions(grid._loaded[Vector2i.ZERO]), original)


func _tree_positions(tile: Node3D) -> Array[Transform3D]:
	var batch := tile.get_node("Trees") as MultiMeshInstance3D
	var transforms: Array[Transform3D] = []
	for i in batch.multimesh.instance_count:
		transforms.append(batch.multimesh.get_instance_transform(i))
	return transforms


func test_discovery_survives_tile_unload_and_a_world_save() -> void:
	var world := WorldState.create(7, "")
	var grid := OutdoorChunkGrid.new()
	add_child_autofree(grid)
	grid.set_process(false)
	var spawn := Vector2(32, 32)
	grid.start(world.world_seed, spawn, world)
	var first := _discovery(grid)
	assert_not_null(first)
	assert_ne(first.prompt(), "")
	var recorded := [0]
	grid.state_recorded.connect(func() -> void: recorded[0] += 1)
	first.interact(null)
	first.interact(null)
	assert_true(first.is_discovered())
	assert_eq(recorded[0], 1)

	grid.stream_step(grid.ground(Vector2(112, 112)))
	assert_false(Vector2i.ZERO in grid.loaded_tiles())
	await get_tree().process_frame
	assert_false(is_instance_valid(first))
	for _i in 64:
		grid.stream_step(grid.ground(spawn))
		if Vector2i.ZERO in grid.loaded_tiles():
			break
	var restored_tile := _discovery(grid)
	assert_true(restored_tile.is_discovered())
	assert_eq(restored_tile.prompt(), "")
	restored_tile.interact(null)
	assert_eq(recorded[0], 1)

	const PATH := "user://test_grid_world.json"
	assert_true(world.write(PATH))
	var loaded := WorldState.read(PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	assert_not_null(loaded)
	var reloaded_grid := OutdoorChunkGrid.new()
	add_child_autofree(reloaded_grid)
	reloaded_grid.set_process(false)
	reloaded_grid.start(loaded.world_seed, spawn, loaded)
	assert_true(_discovery(reloaded_grid).is_discovered())


func _discovery(grid: OutdoorChunkGrid) -> OutdoorDiscovery:
	for child in grid._loaded[Vector2i.ZERO].get_children():
		if child is OutdoorDiscovery:
			return child as OutdoorDiscovery
	return null


func test_encounter_retains_nearby_members_and_restores_health_and_defeat() -> void:
	GameState.new_run(1)
	var world := WorldState.create(7, "")
	var grid := OutdoorChunkGrid.new()
	add_child_autofree(grid)
	grid.set_process(false)
	var spawn := Vector2(32, 32)
	grid.start(world.world_seed, spawn, world)
	var first := _encounter(grid)
	assert_not_null(first)
	var recorded := [0]
	grid.state_recorded.connect(func() -> void: recorded[0] += 1)
	var home := first.member.global_position
	var wounded_hp := first.member.max_hp * 0.5
	first.member.hp = wounded_hp
	var away := grid.ground(Vector2(112, 112))
	first.member.global_position = away
	grid.stream_step(away)
	assert_true(Vector2i.ZERO in grid.loaded_tiles())
	assert_eq(recorded[0], 0)

	first.member.global_position = home
	grid.stream_step(away)
	assert_false(Vector2i.ZERO in grid.loaded_tiles())
	assert_eq(recorded[0], 1)
	for _i in 64:
		grid.stream_step(grid.ground(spawn))
		if Vector2i.ZERO in grid.loaded_tiles():
			break
	var restored := _encounter(grid)
	assert_eq(restored.member.hp, wounded_hp)
	restored.member.take_hit(1000.0, home + Vector3.RIGHT, 0.0, false)
	assert_true(restored.member.is_dead)
	assert_eq(recorded[0], 2)

	var state := JSON.parse_string(JSON.stringify(world.serialize())) as Dictionary
	var restored_world := WorldState.from_dict(state)
	var reloaded_grid := OutdoorChunkGrid.new()
	add_child_autofree(reloaded_grid)
	reloaded_grid.set_process(false)
	reloaded_grid.start(restored_world.world_seed, spawn, restored_world)
	assert_null(_encounter(reloaded_grid).member)


func _encounter(grid: OutdoorChunkGrid) -> OutdoorChunkEncounter:
	for child in grid._loaded[Vector2i.ZERO].get_children():
		if child is OutdoorChunkEncounter:
			return child as OutdoorChunkEncounter
	return null


func test_navigation_crosses_both_tile_seams_avoids_roots_and_unloads() -> void:
	var grid := OutdoorChunkGrid.new()
	add_child_autofree(grid)
	grid.set_process(false)
	grid.start(7, Vector2(32, 32))
	var center := grid.ground(Vector2(63, 63))
	for _i in 96:
		grid.stream_step(center)
		if grid.loaded_tiles().size() == 4:
			break
	assert_eq(grid.loaded_tiles().size(), 4)
	var map := grid.get_world_3d().navigation_map
	assert_true(await _wait_for_navigation(func() -> bool: return NavigationServer3D.map_get_iteration_id(map) > 0))
	var destination := grid.ground(Vector2(80, 80))
	assert_true(await _wait_for_navigation(func() -> bool: return NavigationServer3D.map_get_closest_point(map, destination).distance_to(destination) < 3.0))
	assert_eq(NavigationServer3D.map_get_regions(map).size(), 4)
	var start := NavigationServer3D.map_get_closest_point(map, grid.ground(Vector2(52, 52)))
	var goal := NavigationServer3D.map_get_closest_point(map, destination)
	var path := NavigationServer3D.map_get_path(map, start, goal, true)
	assert_false(path.is_empty())
	if not path.is_empty():
		assert_lt(path[-1].distance_to(goal), 0.1)
		assert_lt(path[-1].distance_to(grid.ground(Vector2(80, 80))), 3.0)

	var trunks := grid._loaded[Vector2i.ZERO].get_node("Trunks")
	var root := trunks.get_child(1) as CollisionShape3D
	var root_xz := Vector2(root.global_position.x, root.global_position.z)
	var nearest := NavigationServer3D.map_get_closest_point(map, grid.ground(root_xz))
	var clearance := (root.shape as CylinderShape3D).radius + float(Region.NAV_CLASSES[0]["r"])
	assert_gte(root_xz.distance_to(Vector2(nearest.x, nearest.z)), clearance - 0.05)

	grid.stream_step(grid.ground(Vector2(24, 24)))
	assert_false(Vector2i.ONE in grid.loaded_tiles())
	assert_true(await _wait_for_navigation(func() -> bool: return NavigationServer3D.map_get_closest_point(map, goal).distance_to(goal) > 12.0))
	assert_lt(NavigationServer3D.map_get_regions(map).size(), 4)

	for _i in 96:
		grid.stream_step(center)
		if grid.loaded_tiles().size() == 4:
			break
	assert_true(await _wait_for_navigation(func() -> bool: return NavigationServer3D.map_get_closest_point(map, goal).distance_to(goal) < 0.1))


func _wait_for_navigation(ready: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 3000
	while not ready.call() and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	return ready.call()


func test_wide_navigation_connects_tiles_and_reserves_clearance_on_both_sides() -> void:
	GameState.new_run(1)
	var grid := OutdoorChunkGrid.new()
	add_child_autofree(grid)
	grid.set_process(false)
	grid.start(7, Vector2(32, 32))
	var center := grid.ground(Vector2(63, 63))
	for _i in 96:
		grid.stream_step(center)
		if grid.loaded_tiles().size() == 4:
			break
	assert_eq(grid.loaded_tiles().size(), 4)
	var wide_class := Region.NAV_CLASSES.size() - 1
	var wide := grid.navigation_map(wide_class)
	var a := grid.ground(Vector2(52, 52))
	var b := grid.ground(Vector2(80, 80))
	var maps: Array[RID] = []
	for i in Region.NAV_CLASSES.size():
		var map := grid.navigation_map(i)
		assert_false(map in maps)
		assert_true(await _wait_for_navigation(func() -> bool:
			return (NavigationServer3D.map_get_iteration_id(map) > 0
				and NavigationServer3D.map_get_regions(map).size() == 4
				and NavigationServer3D.map_get_closest_point(map, b).distance_to(b) < 6.0)))
		maps.append(map)
	var from := NavigationServer3D.map_get_closest_point(wide, a)
	var to := NavigationServer3D.map_get_closest_point(wide, b)
	assert_lt(from.distance_to(a), 6.0)
	assert_lt(to.distance_to(b), 6.0)
	var path := NavigationServer3D.map_get_path(wide, from, to, true)
	assert_false(path.is_empty())
	if not path.is_empty():
		assert_lt(path[-1].distance_to(to), 0.1)

	var clearance := float(Region.NAV_CLASSES[-1]["r"])
	var obstacles_at_seam := 0
	for obstacle in grid._navigation_obstacles:
		var distance := minf(absf(obstacle.x - OutdoorChunkGrid.TILE_SIZE), absf(obstacle.y - OutdoorChunkGrid.TILE_SIZE))
		if distance >= obstacle.z + clearance:
			continue
		obstacles_at_seam += 1
		var point := grid.ground(Vector2(obstacle.x, obstacle.y))
		var nearest := NavigationServer3D.map_get_closest_point(wide, point)
		var separation := Vector2(nearest.x - point.x, nearest.z - point.z).length()
		assert_gte(separation, obstacle.z + clearance - 0.05)
	assert_gt(obstacles_at_seam, 0)

	var entries: Dictionary = DataDB.outdoor_chunks["encounters"]
	var species: String = entries.values()[0]["species"]
	var original: Dictionary = DataDB.monsters[species]
	var fixture := original.duplicate()
	fixture["radius"] = 1.5 / float(fixture["scale"])
	DataDB.monsters[species] = fixture
	var member := Enemy.new()
	member.monster_id = species
	member.position = from
	grid._loaded[Vector2i.ZERO].add_child(member)
	member.set_physics_process(false)
	DataDB.monsters[species] = original
	assert_eq(member.nav.get_navigation_map(), wide)
	member._fit_nav_class(1.0)
	assert_eq(member._nav_class, wide_class)
	assert_almost_eq(member._body_cap.radius, 1.5, 0.001)

	grid.stream_step(grid.ground(Vector2(24, 24)))
	assert_false(Vector2i.ONE in grid.loaded_tiles())
	for map in maps:
		assert_true(await _wait_for_navigation(func() -> bool:
			return (NavigationServer3D.map_get_regions(map).size() == 1
				and NavigationServer3D.map_get_closest_point(map, from).distance_to(from) < 0.1
				and NavigationServer3D.map_get_closest_point(map, b).distance_to(b) > 12.0)))

	for _i in 96:
		grid.stream_step(center)
		if grid.loaded_tiles().size() == 4:
			break
	for map in maps:
		assert_true(await _wait_for_navigation(func() -> bool:
			return (NavigationServer3D.map_get_regions(map).size() == 4
				and NavigationServer3D.map_get_closest_point(map, b).distance_to(b) < 6.0)))
