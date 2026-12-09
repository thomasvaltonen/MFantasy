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
