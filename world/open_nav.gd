class_name OpenNav
extends Node
## Walking meshes for the open surface, only where creatures live: the surroundings of the authored encounters,
## merged where they overlap (so no two meshes ever share ground and there are no seams to join). Everywhere else
## creatures keep walking straight, like on the forest road. Baked off the main thread as the player approaches.

const MARGIN := 26.0      ## beyond an encounter's defend radius
const REACH := 140.0      ## start baking when the player is this close to the area
const STEP := 2.0

var areas: Array = []     ## {rect, state: 0 waiting / 1 preparing / 2 baking / 3 ready}
var _surface: OpenSurface
var _maps: Array = []
var _solid := NavigationMeshSourceGeometryData3D.new()
var _regions: Array[RID] = []
var _busy := -1
var _task := -1
var _faces := PackedVector3Array()
var _blockers: Array = []   ## [centre, half width]
var _source: NavigationMeshSourceGeometryData3D
var _class := 0
var _baked := false
var _mesh: NavigationMesh


## `structures` holds the static colliders of everything built on the surface; `maps` are the region's size-class maps.
func setup(surface: OpenSurface, structures: Node3D, maps: Array) -> void:
	_surface = surface
	_maps = maps
	var probe := NavigationMesh.new()
	probe.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	probe.geometry_collision_mask = 1
	NavigationServer3D.parse_source_geometry_data(probe, _solid, structures)
	var rects: Array[Rect2] = []
	for id in surface.layout.data["encounters"]:
		var e: Dictionary = surface.layout.data["encounters"][id]
		if not bool(e.get("mesh", true)):
			continue   # grazers on open ground walk straight; their wide ranges would chain every mesh into one
		var half := float(e["defend_radius"]) + MARGIN
		rects.append(Rect2(OpenLayout._v2(e["position"]) - Vector2.ONE * half, Vector2.ONE * half * 2.0))
	for rect in merge(rects):
		areas.append({"rect": rect, "state": 0})


## Joins overlapping rectangles until none touch.
static func merge(rects: Array[Rect2]) -> Array[Rect2]:
	var out := rects.duplicate()
	var changed := true
	while changed:
		changed = false
		for i in out.size():
			for j in range(i + 1, out.size()):
				if out[i].grow(1.0).intersects(out[j]):
					out[i] = out[i].merge(out[j])
					out.remove_at(j)
					changed = true
					break
			if changed:
				break
	return out


func ready_at(p: Vector3) -> bool:
	for a in areas:
		if a["state"] == 3 and (a["rect"] as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false


## One step; call every frame with the player's position.
func step(pos: Vector3) -> void:
	if _busy < 0:
		var p := Vector2(pos.x, pos.z)
		var best := REACH
		for i in areas.size():
			var r: Rect2 = areas[i]["rect"]
			var d := p.distance_to(p.clamp(r.position, r.end))
			if areas[i]["state"] == 0 and d < best:
				best = d
				_busy = i
		if _busy < 0:
			return
		areas[_busy]["state"] = 1
		_task = WorkerThreadPool.add_task(_prepare.bind(areas[_busy]["rect"]))
		return
	var area: Dictionary = areas[_busy]
	if area["state"] == 1:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_source = NavigationMeshSourceGeometryData3D.new()
		_source.merge(_solid)
		_source.add_faces(_faces, Transform3D.IDENTITY)
		for b in _blockers:
			var c: Vector3 = b[0]
			var h: float = b[1]
			_source.add_projected_obstruction(PackedVector3Array([c + Vector3(-h, 0, -h), c + Vector3(h, 0, -h), c + Vector3(h, 0, h), c + Vector3(-h, 0, h)]), c.y - 1.0, 4.0, false)
		area["state"] = 2
		_class = 0
		_bake(area["rect"])
	elif _baked:
		var region := NavigationServer3D.region_create()
		NavigationServer3D.region_set_map(region, _maps[_class])
		NavigationServer3D.region_set_navigation_mesh(region, _mesh)
		_regions.append(region)
		_class += 1
		if _class < _maps.size():
			_bake(area["rect"])
		else:
			area["state"] = 3
			_busy = -1
			_source = null


func _bake(rect: Rect2) -> void:
	_mesh = Region.make_nav_mesh(_class)
	var base := _surface.layout.base
	_mesh.filter_baking_aabb = AABB(Vector3(rect.position.x, base - 20.0, rect.position.y), Vector3(rect.size.x, 100.0, rect.size.y))
	_baked = false
	NavigationServer3D.bake_from_source_geometry_data_async(_mesh, _source, func() -> void: _baked = true)


## Worker thread: terrain triangles (same winding and heights as the tiles) and tree trunks.
func _prepare(rect: Rect2) -> void:
	var layout := _surface.layout
	var from := (rect.position / STEP).floor() * STEP - Vector2.ONE * STEP * 2.0
	var nx := ceili((rect.size.x + STEP * 6.0) / STEP)
	var nz := ceili((rect.size.y + STEP * 6.0) / STEP)
	var verts := PackedVector3Array()
	for i in nx + 1:
		for j in nz + 1:
			var q := from + Vector2(i, j) * STEP
			verts.append(Vector3(q.x, layout.height(q.x, q.y), q.y))
	var faces := PackedVector3Array()
	var edge := nz + 1
	for i in nx:
		for j in nz:
			var a := i * edge + j
			for v: int in [a, a + edge, a + 1, a + edge, a + edge + 1, a + 1]:
				faces.append(verts[v])
	_faces = faces
	var blockers: Array = []
	var tile := OpenSurface.TILE
	for tx in range(floori(rect.position.x / tile), floori(rect.end.x / tile) + 1):
		for tz in range(floori(rect.position.y / tile), floori(rect.end.y / tile) + 1):
			var payload := _surface._tile_payload(Vector2i(tx, tz))
			for t in payload.get("trees", []):
				blockers.append([t[1], clampf(float(t[2]) * 0.09, 0.4, 1.4)])
	_blockers = blockers


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	for region in _regions:
		NavigationServer3D.free_rid(region)
	_regions.clear()
