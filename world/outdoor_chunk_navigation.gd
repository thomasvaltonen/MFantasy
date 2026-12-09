class_name OutdoorChunkNavigation
extends RefCounted
## Builds a walkable grid from the same lattice as the streamed collision mesh.


static func vertices(terrain: ForestRoute, bounds: Rect2) -> PackedVector3Array:
	var step := ForestRoute.CELL
	var edge := int(bounds.size.x / step) + 1
	var points := PackedVector3Array()
	points.resize(edge * edge)
	for x in edge:
		for z in edge:
			var p := bounds.position + Vector2(x, z) * step
			points[x * edge + z] = Vector3(p.x, terrain.height_at(p.x, p.y), p.y)
	return points


static func make(points: PackedVector3Array, obstacles: Array[Vector3], bounds: Rect2, clearance: float) -> NavigationRegion3D:
	var step := ForestRoute.CELL
	var cells := int(bounds.size.x / step)
	var edge := cells + 1
	var blocked := _blocked_cells(obstacles, bounds.position, cells, step, clearance)
	var nav := NavigationMesh.new()
	nav.vertices = points
	for x in cells:
		for z in cells:
			if blocked[x * cells + z] != 0:
				continue
			var i := x * edge + z
			nav.add_polygon(PackedInt32Array([i, i + edge, i + 1]))
			nav.add_polygon(PackedInt32Array([i + edge, i + edge + 1, i + 1]))
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	return region


static func _blocked_cells(obstacles: Array[Vector3], origin: Vector2, cells: int, step: float, clearance: float) -> PackedByteArray:
	var blocked := PackedByteArray()
	blocked.resize(cells * cells)
	for obstacle in obstacles:
		var center := Vector2(obstacle.x, obstacle.y) - origin
		var radius := obstacle.z + clearance
		var first := Vector2i(((center - Vector2.ONE * radius) / step).floor()).max(Vector2i.ZERO)
		var last := Vector2i(((center + Vector2.ONE * radius) / step).floor()).min(Vector2i.ONE * (cells - 1))
		for x in range(first.x, last.x + 1):
			for z in range(first.y, last.y + 1):
				var corner := Vector2(x, z) * step
				var closest := center.clamp(corner, corner + Vector2.ONE * step)
				if center.distance_squared_to(closest) < radius * radius:
					blocked[x * cells + z] = 1
	return blocked
