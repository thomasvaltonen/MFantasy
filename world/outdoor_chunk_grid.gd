class_name OutdoorChunkGrid
extends Node3D
## Streams a 2D terrain grid around one moving observer. Adjacent tiles share a
## seed and an exact sampling lattice so both meshes and colliders meet.

signal state_recorded

const WIDTH := 2
const TILE_SIZE := 64.0
const CELLS := int(TILE_SIZE / ForestRoute.CELL)
const LOAD_DISTANCE := 24.0
const KEEP_DISTANCE := 36.0
const BUILD_SLICE_USEC := 1600
const INVALID_TILE := Vector2i(-1, -1)

var observer: Node3D
var _world: WorldState
var _sites: Dictionary
var _encounters: Dictionary
var _terrain: ForestRoute
var _nav_maps: Array[RID] = []
var _navigation_obstacles: Array[Vector3] = []
var _vegetation: OutdoorChunkVegetation
var _material: StandardMaterial3D
var _loaded: Dictionary[Vector2i, StaticBody3D] = {}
var _building := INVALID_TILE
var _row := 0
var _surface: SurfaceTool


func start(seed_value: int, spawn: Vector2, world: WorldState = null) -> void:
	_world = world
	_sites = DataDB.outdoor_chunks["sites"] if world != null else {}
	_encounters = DataDB.outdoor_chunks.get("encounters", {}) if world != null else {}
	_terrain = ForestRoute.new()
	add_child(_terrain)
	_terrain.configure_terrain(seed_value)
	_terrain.set_process(false)
	var clearings: Dictionary[Vector2, float] = {spawn: 7.0}
	for entry in _sites.values() + _encounters.values():
		var p := _entry_position(entry)
		clearings[p] = maxf(clearings.get(p, 0.0), float(entry["clearance"]))
	_vegetation = OutdoorChunkVegetation.new(_terrain, clearings)
	_nav_maps.append(get_world_3d().navigation_map)
	for _i in range(1, Region.NAV_CLASSES.size()):
		var map := NavigationServer3D.map_create()
		NavigationServer3D.map_set_active(map, true)
		_nav_maps.append(map)
	_collect_navigation_obstacles()
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	# The spawn tile must be solid before control is handed to the player.
	_begin(Vector2i((spawn / TILE_SIZE).floor()))
	while _building != INVALID_TILE:
		_build_row()


func navigation_map(size_class: int) -> RID:
	return _nav_maps[size_class]


func _exit_tree() -> void:
	for i in range(1, _nav_maps.size()):
		NavigationServer3D.free_rid(_nav_maps[i])


func ground(xz: Vector2) -> Vector3:
	return to_global(Vector3(xz.x, _terrain.height_at(xz.x, xz.y), xz.y))


func loaded_tiles() -> Array[Vector2i]:
	return _loaded.keys()


func _process(_delta: float) -> void:
	if _terrain != null and is_instance_valid(observer):
		stream_step(observer.global_position)


func stream_step(world_position: Vector3) -> void:
	var local := to_local(world_position)
	var pos := Vector2(local.x, local.z)
	for key in _loaded.keys():
		if _distance_squared(pos, key) > KEEP_DISTANCE * KEEP_DISTANCE:
			var body := _loaded[key]
			if _retain_encounter(body, world_position):
				continue
			remove_child(body)
			body.queue_free()
			_loaded.erase(key)
	if _building != INVALID_TILE and _distance_squared(pos, _building) > KEEP_DISTANCE * KEEP_DISTANCE:
		_building = INVALID_TILE
		_surface = null
	if _building == INVALID_TILE:
		var nearest := INVALID_TILE
		var best := LOAD_DISTANCE * LOAD_DISTANCE
		for x in WIDTH:
			for z in WIDTH:
				var key := Vector2i(x, z)
				var distance := _distance_squared(pos, key)
				if distance < best and not _loaded.has(key):
					best = distance
					nearest = key
		if nearest == INVALID_TILE:
			return
		_begin(nearest)
	var deadline := Time.get_ticks_usec() + BUILD_SLICE_USEC
	while _building != INVALID_TILE:
		_build_row()
		if Time.get_ticks_usec() >= deadline:
			break


func _distance_squared(pos: Vector2, key: Vector2i) -> float:
	var origin := Vector2(key) * TILE_SIZE
	return pos.distance_squared_to(pos.clamp(origin, origin + Vector2.ONE * TILE_SIZE))


func _begin(key: Vector2i) -> void:
	_building = key
	_row = 0
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func _build_row() -> void:
	var origin := Vector2(_building) * TILE_SIZE
	var x := origin.x + _row * ForestRoute.CELL
	_terrain.append_terrain_row(_surface, x, x + ForestRoute.CELL, origin.y, CELLS, false)
	_row += 1
	if _row < CELLS:
		return
	var mesh := _surface.commit()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var collider := mesh.create_trimesh_shape()
	collider.backface_collision = true
	shape.shape = collider
	body.add_child(shape)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material
	body.add_child(visual)
	var bounds := Rect2(origin, Vector2.ONE * TILE_SIZE)
	_vegetation.populate(body, bounds)
	_add_sites(body, bounds)
	_add_encounters(body, bounds)
	var vertices := OutdoorChunkNavigation.vertices(_terrain, bounds)
	for i in _nav_maps.size():
		var region := OutdoorChunkNavigation.make(vertices, _navigation_obstacles, bounds, float(Region.NAV_CLASSES[i]["r"]))
		region.set_navigation_map(_nav_maps[i])
		body.add_child(region)
	add_child(body)
	_loaded[_building] = body
	_building = INVALID_TILE
	_surface = null


func _collect_navigation_obstacles() -> void:
	# A collider just across a seam still needs clearance before its tile loads.
	for x in WIDTH:
		for z in WIDTH:
			var bounds := Rect2(Vector2(x, z) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
			_navigation_obstacles.append_array(_vegetation.tree_footprints(bounds))
	for id in _sites:
		var site: Dictionary = _sites[id]
		var position := _entry_position(site)
		var prop := OutdoorDiscovery.make_prop(id, site)
		_navigation_obstacles.append(Vector3(position.x, position.y, float(prop.get_meta("radius", 0.5))))
		prop.free()


func _add_sites(tile: Node3D, bounds: Rect2) -> void:
	for id in _sites:
		var site: Dictionary = _sites[id]
		var p := _entry_position(site)
		if not bounds.has_point(p):
			continue
		var discovery := OutdoorDiscovery.new()
		discovery.position = Vector3(p.x, _terrain.height_at(p.x, p.y), p.y)
		discovery.configure(id, site, _world)
		discovery.recorded.connect(func() -> void: state_recorded.emit())
		tile.add_child(discovery)


func _add_encounters(tile: Node3D, bounds: Rect2) -> void:
	for id in _encounters:
		var entry: Dictionary = _encounters[id]
		var p := _entry_position(entry)
		if not bounds.has_point(p):
			continue
		var encounter := OutdoorChunkEncounter.new()
		encounter.position = Vector3(p.x, _terrain.height_at(p.x, p.y), p.y)
		encounter.configure(id, entry, _world)
		encounter.recorded.connect(func() -> void: state_recorded.emit())
		tile.add_child(encounter)


func _retain_encounter(tile: Node3D, world_position: Vector3) -> bool:
	for child in tile.get_children():
		if child is OutdoorChunkEncounter and child.is_near(world_position, KEEP_DISTANCE):
			return true
	return false


static func _entry_position(entry: Dictionary) -> Vector2:
	var point: Array = entry["position"]
	return Vector2(float(point[0]), float(point[1]))
