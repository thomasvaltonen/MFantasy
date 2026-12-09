class_name OutdoorChunkVegetation
extends RefCounted
## Deterministic tile vegetation that shares the outdoor assets and terrain sampler.

const TREE_SPACING := 8.0
const TREE_FILL := 0.72
const ROOT_RADIUS_SCALE := 0.085
const GRASS_PER_TILE := 160

var _terrain: ForestRoute
var _clearings: Dictionary[Vector2, float]
var _tree_mesh: Mesh
var _tree_size: float
var _tree_offset: float
var _grass_meshes: Array[Mesh] = []
var _layouts: Dictionary[Vector2, Array] = {}


func _init(terrain: ForestRoute, clearings: Dictionary[Vector2, float]) -> void:
	_terrain = terrain
	_clearings = clearings
	var path := Outdoor.MESHY + Outdoor.FOREST_TREE + ".glb"
	_tree_mesh = Outdoor._mesh_of(path)
	_tree_size = float(Outdoor.asset_defs()[Outdoor.FOREST_TREE]["size"])
	_tree_offset = Outdoor._base_offset(path)
	for id in Outdoor.GRASS:
		_grass_meshes.append(Outdoor._mesh_of(Outdoor.NATURE + id + ".gltf"))


func populate(tile: Node3D, bounds: Rect2) -> void:
	_add_trees(tile, bounds)
	_add_grass(tile, bounds)


func tree_footprints(bounds: Rect2) -> Array[Vector3]:
	var obstacles: Array[Vector3] = []
	for tree in _tree_layout(bounds):
		obstacles.append(Vector3(tree.x, tree.y, tree.z * ROOT_RADIUS_SCALE))
	return obstacles


func _tree_layout(bounds: Rect2) -> Array[Vector4]:
	if _layouts.has(bounds.position):
		return _layouts[bounds.position]
	var layout: Array[Vector4] = []
	if _tree_mesh != null:
		var columns := int(bounds.size.x / TREE_SPACING)
		var rows := int(bounds.size.y / TREE_SPACING)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(int(bounds.position.x), int(bounds.position.y), _terrain.seed_v))
		for x in columns:
			for z in rows:
				var center := bounds.position + (Vector2(x, z) + Vector2(0.5, 0.5)) * TREE_SPACING
				var p := center + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))
				var road_distance := absf(p.y - _terrain.path_z(p.x))
				if rng.randf() > TREE_FILL or road_distance < ForestRoute.FREE_HALF or _inside_clearing(p):
					continue
				var scale := _tree_size * rng.randf_range(0.85, 1.35)
				layout.append(Vector4(p.x, p.y, scale, rng.randf() * TAU))
	_layouts[bounds.position] = layout
	return layout


func _add_trees(tile: Node3D, bounds: Rect2) -> void:
	var trunks := StaticBody3D.new()
	trunks.name = "Trunks"
	tile.add_child(trunks)
	var trees: Array[Transform3D] = []
	for tree in _tree_layout(bounds):
		var scale := tree.z
		var ground := Vector3(tree.x, _terrain.height_at(tree.x, tree.y), tree.y)
		var basis := Basis(Vector3.UP, tree.w).scaled(Vector3.ONE * scale)
		trees.append(Transform3D(basis, ground + Vector3.UP * (_tree_offset * scale - 0.08)))
		_add_cylinder(trunks, ground, clampf(scale * 0.045, 0.25, 1.2), minf(scale, 24.0))
		_add_cylinder(trunks, ground, scale * ROOT_RADIUS_SCALE, 2.4)
	if not trees.is_empty():
		var batch := ForestRoute.vegetation_batch(_tree_mesh, trees, ForestRoute.VIS_END, true)
		batch.name = "Trees"
		tile.add_child(batch)


func _inside_clearing(position: Vector2) -> bool:
	for center in _clearings:
		if position.distance_to(center) < _clearings[center]:
			return true
	return false


func _add_cylinder(body: StaticBody3D, ground: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = ground + Vector3.UP * (height * 0.5 - 0.1)
	body.add_child(collider)


func _add_grass(tile: Node3D, bounds: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(int(bounds.position.x), int(bounds.position.y), _terrain.seed_v + 1))
	var batches: Array[Array] = []
	for _i in _grass_meshes.size():
		batches.append([])
	for _i in GRASS_PER_TILE:
		var p := bounds.position + Vector2(rng.randf() * bounds.size.x, rng.randf() * bounds.size.y)
		if absf(p.y - _terrain.path_z(p.x)) < ForestRoute.PATH_HALF:
			continue
		var id := rng.randi_range(0, _grass_meshes.size() - 1)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1))
		batches[id].append(Transform3D(basis, Vector3(p.x, _terrain.height_at(p.x, p.y) - 0.03, p.y)))
	for i in batches.size():
		if _grass_meshes[i] != null and not batches[i].is_empty():
			tile.add_child(ForestRoute.vegetation_batch(_grass_meshes[i], batches[i], 45.0, false))
