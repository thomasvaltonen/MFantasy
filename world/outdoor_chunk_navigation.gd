class_name OutdoorChunkNavigation
extends RefCounted
## Builds a walkable grid from the same lattice as the streamed collision mesh.

const AGENT_CLEARANCE := 0.45


static func make(terrain: ForestRoute, tile: Node3D, bounds: Rect2) -> NavigationRegion3D:
	var step := ForestRoute.CELL
	var cells := int(bounds.size.x / step)
	var edge := cells + 1
	var vertices := PackedVector3Array()
	vertices.resize(edge * edge)
	for x in edge:
		for z in edge:
			var p := bounds.position + Vector2(x, z) * step
			vertices[x * edge + z] = Vector3(p.x, terrain.height_at(p.x, p.y), p.y)
	var blocked := _blocked_cells(tile, bounds.position, cells, step)
	var nav := NavigationMesh.new()
	nav.vertices = vertices
	for x in cells:
		for z in cells:
			if blocked[x * cells + z] != 0:
				continue
			var i := x * edge + z
			nav.add_polygon(PackedInt32Array([i, i + edge, i + 1]))
			nav.add_polygon(PackedInt32Array([i + edge, i + edge + 1, i + 1]))
	var region := NavigationRegion3D.new()
	region.name = "TileNavigation"
	region.navigation_mesh = nav
	return region


static func _blocked_cells(tile: Node3D, origin: Vector2, cells: int, step: float) -> PackedByteArray:
	var blocked := PackedByteArray()
	blocked.resize(cells * cells)
	for node in tile.find_children("*", "CollisionShape3D", true, false):
		var collider := node as CollisionShape3D
		if collider.disabled or not collider.shape is CylinderShape3D:
			continue
		var point := collider.position
		var parent := collider.get_parent() as Node3D
		while parent != tile:
			point = parent.transform * point
			parent = parent.get_parent() as Node3D
		var center := Vector2(point.x, point.z) - origin
		var radius := (collider.shape as CylinderShape3D).radius + AGENT_CLEARANCE
		var first := Vector2i(((center - Vector2.ONE * radius) / step).floor()).max(Vector2i.ZERO)
		var last := Vector2i(((center + Vector2.ONE * radius) / step).floor()).min(Vector2i.ONE * (cells - 1))
		for x in range(first.x, last.x + 1):
			for z in range(first.y, last.y + 1):
				var corner := Vector2(x, z) * step
				var closest := center.clamp(corner, corner + Vector2.ONE * step)
				if center.distance_squared_to(closest) < radius * radius:
					blocked[x * cells + z] = 1
	return blocked
