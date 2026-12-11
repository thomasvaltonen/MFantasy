class_name OpenSurface
extends Node3D
## The open world around the valley and the forest road (data/openworld.json, geography in OpenLayout).
## Detailed tiles (mesh, collision, trees, grass, rocks) stream around the player; their arrays are built on worker
## threads. A coarse far mesh and canopy give the distant view. Water, bridges and large structures are permanent.
## Discoveries and encounters exist only while the player is near, so no actor ever stands on unloaded ground.

const TILE := 64.0
const CELL := 2.0
const CELLS := 32
const LOAD_DIST := 160.0
const KEEP_DIST := 210.0
const TRUNK_DIST := 55.0
const FAR_CELL := 10.0
const FAR_BLOCK := 320.0
const FAR_HOLE := 150.0
const MAX_TASKS := 3
const SITE_IN := 95.0
const SITE_OUT := 135.0
const PINES := ["tall_slender_pine", "bushy_layered_pine"]   ## high ground in the plain meadow country
const ROCKS := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const LOG := "fallen_tree_trunk"

static var active: OpenSurface

var layout: OpenLayout
var player: Node3D
var material: ShaderMaterial
var floor_color := Color(0.24, 0.32, 0.17)
var stats := {"tiles": 0, "loaded": 0, "unloaded": 0, "sync": 0, "structures": 0}

var _seed := 1
var _tiles := {}          ## Vector2i -> Node3D (null: nothing of ours in this tile)
var _tasks := {}          ## Vector2i -> task id
var _results := {}        ## Vector2i -> payload (written by workers)
var _mutex := Mutex.new()
var _far_task := -1
var _far_result: Array = []
var _lo := Vector2i.ZERO
var _hi := Vector2i.ZERO
var _tree_mesh := {}      ## id -> Mesh (loaded on the main thread)
var _tree_info := {}      ## id -> [size, base offset]
var biomes: OpenBiomes
var _flora_mesh := {}     ## "name|tint" -> Mesh
var _flora_offset := {}   ## name -> height of the model origin above its base
var _rock_meshes: Array[Mesh] = []
var _rock_tinted := {}    ## tint -> Array[Mesh]
var _bush_mesh: Mesh
var _log_mesh: Mesh
var _log_offset := 0.0
var _sites_live := {}
var _caches_live := {}    ## container id -> node
var make_container: Callable   ## Region._make_container
var region_id := ""
var navigation: OpenNav
var night_nodes: Array[Node3D] = []
var _lamps_on := false
var _encounters_live := {}
var _folk_live := {}
var _tick := 0.0
var _world: WorldState
var _warm: Array = []     ## encounter model scenes held in memory
var _warm_probes: Array = []
var _warm_queue: Array = []   ## [species, model path]


func build(p_data: Dictionary, seed_v: int, strip: ForestRoute, valley: Rect2, edge_floor: Callable, cave_material: ShaderMaterial) -> void:
	_seed = seed_v
	layout = OpenLayout.new()
	layout.setup(p_data, seed_v, strip, valley, edge_floor)
	_world = GameState.world
	_lo = Vector2i(floori(layout.bounds.position.x / TILE), floori(layout.bounds.position.y / TILE))
	_hi = Vector2i(ceili(layout.bounds.end.x / TILE) - 1, ceili(layout.bounds.end.y / TILE) - 1)
	material = cave_material.duplicate() as ShaderMaterial
	material.set_shader_parameter("sand_y", layout.water_y + 0.45)
	material.set_shader_parameter("rock_y", layout.base + 27.0)
	material.set_shader_parameter("snow_y", layout.base + 40.0)
	var fen: Dictionary = p_data["fen"]
	material.set_shader_parameter("mud_area", Vector3(fen["c"][0], fen["c"][1], fen["r"]))
	material.set_shader_parameter("edge_radius", 0.0)
	material.set_shader_parameter("dark_n", 0)
	material.set_shader_parameter("path_n", 0)
	var fc: Variant = cave_material.get_shader_parameter("floor_col")
	if fc is Color:
		floor_color = fc
	material.set_shader_parameter("biome_ground", 1.0)
	material.set_shader_parameter("strata", 0.05)
	material.set_shader_parameter("crack_amount", 0.08)
	var pc: Variant = cave_material.get_shader_parameter("path_col")
	biomes = OpenBiomes.new()
	biomes.setup(DataDB.openworld_biomes, layout, seed_v, floor_color, pc if pc is Color else Color(0.55, 0.47, 0.33))
	_load_meshes()
	_warm_encounters()
	_water()
	_mist()
	_bounds_walls()
	var sites := OpenSetPieces.new()
	sites.name = "Structures"
	add_child(sites)
	sites.build(layout, p_data, seed_v)
	stats["structures"] = sites.count
	night_nodes = sites.night_nodes
	ambience = AreaAmbience.new()
	ambience.name = "Ambience"
	add_child(ambience)
	_far_task = WorkerThreadPool.add_task(_build_far)
	active = self


var ambience: AreaAmbience


func add_navigation(maps: Array) -> void:
	navigation = OpenNav.new()
	add_child(navigation)
	navigation.setup(self, get_node("Structures"), maps)


func _load_meshes() -> void:
	var trees: Array = PINES.duplicate()
	trees.append(Outdoor.FOREST_TREE)
	for id in biomes.defs:
		for entry in biomes.defs[id]["trees"]["list"]:
			if entry[0] not in trees:
				trees.append(entry[0])
	for id: String in trees:
		var mesh := Outdoor._mesh_of(Outdoor.MESHY + id + ".glb")
		if mesh == null:
			continue
		_tree_mesh[id] = mesh
		_tree_info[id] = [float(Outdoor.asset_defs()[id]["size"]), Outdoor._base_offset(Outdoor.MESHY + id + ".glb")]
	for id in biomes.defs:
		for f: Dictionary in biomes.defs[id].get("flora", []):
			var name := str(f["mesh"])
			var path := Outdoor.NATURE + name + ".gltf"
			var key := name + "|" + str(f.get("tint", ""))
			if not _flora_mesh.has(key):
				_flora_mesh[key] = _tinted(Outdoor._mesh_of(path), str(f.get("tint", "")))
				_flora_offset[name] = Outdoor._base_offset(path)
	_bush_mesh = Outdoor._green_leaves(Outdoor._mesh_of(Outdoor.NATURE + "Bush_Common.gltf"))
	for id in ROCKS:
		var m := Outdoor._mesh_of(Outdoor.NATURE + str(id) + ".gltf")
		if m != null:
			_rock_meshes.append(m)
	for id in biomes.defs:
		var tint := str(biomes.defs[id].get("rocks", {}).get("tint", ""))
		if tint != "" and not _rock_tinted.has(tint):
			_rock_tinted[tint] = _rock_meshes.map(func(m: Mesh) -> Mesh: return _tinted(m, tint))
	_log_mesh = Outdoor._mesh_of(Outdoor.MESHY + LOG + ".glb")
	if _log_mesh != null:
		_log_offset = Outdoor._base_offset(Outdoor.MESHY + LOG + ".glb")


## A copy of a model whose materials are multiplied by `tint` (empty: the model as it is).
func _tinted(mesh: Mesh, tint: String) -> Mesh:
	if mesh == null or tint == "":
		return mesh
	var out := mesh.duplicate() as Mesh
	for i in out.get_surface_count():
		var m := out.surface_get_material(i) as BaseMaterial3D
		if m != null:
			m = m.duplicate() as BaseMaterial3D
			m.albedo_color = m.albedo_color * Color(tint)
			out.surface_set_material(i, m)
	return out


## One hidden member of every encounter species is built early: the first meeting does not stall on model import,
## animation retargeting or material setup. The model files load on a background thread and one probe is built per frame.
func _warm_encounters() -> void:
	if _world == null:
		return
	var seen := {}
	for id in layout.data["encounters"]:
		var species := str(layout.data["encounters"][id]["species"])
		if seen.has(species):
			continue
		seen[species] = true
		var model := str(DataDB.monsters[species]["model"])
		var path := str(DataDB.models.get(model, {}).get("scene", ""))
		if path != "" and ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path)
		else:
			path = ""
		_warm_queue.append([species, path])


func _warm_step() -> void:
	_drop_probes()   # last frame's probe has done its work
	if _warm_queue.is_empty():
		return
	var path: String = _warm_queue[0][1]
	if path != "":
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_warm.append(ResourceLoader.load_threaded_get(path))
	var probe := Enemy.new()
	probe.monster_id = str(_warm_queue.pop_front()[0])
	probe.process_mode = Node.PROCESS_MODE_DISABLED
	probe.visible = false
	probe.position = Vector3(0.0, -500.0, 0.0)
	add_child(probe)
	for group in probe.get_groups():
		probe.remove_from_group(group)   # a prop, not a creature: nothing may count or target it
	probe.collision_layer = 0
	probe.collision_mask = 0
	_warm_probes.append(probe)


func _drop_probes() -> void:
	for probe in _warm_probes:
		if is_instance_valid(probe):
			probe.queue_free()
	_warm_probes.clear()


func _exit_tree() -> void:
	for key in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[key])
	_tasks.clear()
	if _far_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_far_task)
		_far_task = -1
	if active == self:
		active = null


# --- Queries -----------------------------------------------------------------------------

func owns_world(x: float, z: float) -> bool:
	return layout.bounds.has_point(Vector2(x, z)) and not layout.owned_elsewhere(x, z, 0.0)


func ground(x: float, z: float) -> Vector3:
	return Vector3(x, layout.height(x, z), z)


## Water surface height at a point, or -INF on dry ground.
func level_at(p: Vector3) -> float:
	if not owns_world(p.x, p.z):
		return -INF
	var wet := layout.water_dist(p.x, p.z) < 3.0 or p.x > layout.coast_x(p.z) - 8.0 or layout.in_fen(p.x, p.z)
	if not wet or layout.height(p.x, p.z) >= layout.water_y:
		return -INF
	return layout.water_y


func loaded_keys() -> Array:
	return _tiles.keys()


func tile_ready(pos: Vector3) -> bool:
	return _tiles.has(Vector2i(floori(pos.x / TILE), floori(pos.z / TILE)))


# --- Streaming ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if layout == null:
		return
	if not _warm_queue.is_empty() or not _warm_probes.is_empty():
		_warm_step()
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
		if player == null:
			return
	_poll_far()
	stream_around(player.global_position)
	if navigation != null:
		navigation.step(player.global_position)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_update_trunks(player.global_position)
		_update_lamps()
		_update_content(player.global_position)
		_update_folk(Vector2(player.global_position.x, player.global_position.z))
		_update_areas(player.global_position)
		_update_air(player.global_position)


## One streaming step: make sure the ground under `pos` is solid now, publish finished tiles, request the next ones.
func stream_around(pos: Vector3) -> void:
	var p := Vector2(pos.x, pos.z)
	ensure_ground(pos)
	var published := false
	for key in _tasks.keys():
		if published or not WorkerThreadPool.is_task_completed(_tasks[key]):
			continue
		WorkerThreadPool.wait_for_task_completion(_tasks[key])
		_tasks.erase(key)
		published = _publish(key, p)
	for key in _tiles.keys():
		if _tile_distance(p, key) > KEEP_DIST:
			var node: Node3D = _tiles[key]
			if node != null:
				remove_child(node)
				node.queue_free()
				stats["unloaded"] += 1
			_tiles.erase(key)
	while _tasks.size() < MAX_TASKS:
		var next := _next_tile(p)
		if next.x == 1 << 30:
			break
		_tasks[next] = WorkerThreadPool.add_task(_build_task.bind(next))


## Arrival, teleport or a very fast fall: the 2 x 2 tiles nearest to the point are built on the spot.
func ensure_ground(pos: Vector3) -> void:
	var p := Vector2(pos.x, pos.z)
	for dx in [-6.0, 6.0]:
		for dz in [-6.0, 6.0]:
			var key := Vector2i(floori((p.x + dx) / TILE), floori((p.y + dz) / TILE))
			if _tiles.has(key) or not _in_grid(key):
				continue
			if _tasks.has(key):
				WorkerThreadPool.wait_for_task_completion(_tasks[key])
				_tasks.erase(key)
			else:
				_build_task(key)
			stats["sync"] += 1
			_publish(key, p)


func _in_grid(key: Vector2i) -> bool:
	return key.x >= _lo.x and key.x <= _hi.x and key.y >= _lo.y and key.y <= _hi.y


func _tile_distance(p: Vector2, key: Vector2i) -> float:
	var o := Vector2(key) * TILE
	return p.distance_to(p.clamp(o, o + Vector2.ONE * TILE))


func _next_tile(p: Vector2) -> Vector2i:
	var best := Vector2i(1 << 30, 0)
	var best_d := LOAD_DIST
	var r := ceili(LOAD_DIST / TILE)
	var c := Vector2i(floori(p.x / TILE), floori(p.y / TILE))
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var key := c + Vector2i(dx, dz)
			if _tiles.has(key) or _tasks.has(key) or not _in_grid(key):
				continue
			var d := _tile_distance(p, key)
			if d < best_d:
				best_d = d
				best = key
	return best


func _build_task(key: Vector2i) -> void:
	var payload := _tile_payload(key)
	_mutex.lock()
	_results[key] = payload
	_mutex.unlock()


## Pure data for one tile (runs on a worker thread).
func _tile_payload(key: Vector2i) -> Dictionary:
	var origin := Vector2(key) * TILE
	var n := CELLS + 3
	var hs := PackedFloat32Array()
	var road_d := PackedFloat32Array()
	var own := PackedByteArray()
	hs.resize(n * n)
	road_d.resize(n * n)
	own.resize(n * n)
	for i in n:
		var x := origin.x + float(i - 1) * CELL
		for j in n:
			var z := origin.y + float(j - 1) * CELL
			var k := i * n + j
			var tucked := layout.owned_elsewhere(x, z, 0.0)
			hs[k] = layout.height(x, z) - (0.03 if tucked else 0.0)   # overlap sits just under the owning surface (a taller lip stops a small walker)
			road_d[k] = layout.road_at(x, z).x
			own[k] = 1 if layout.owned_elsewhere(x, z, 3.0) else 0
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tone_a := PackedColorArray()
	var tone_b := PackedFloat32Array()
	var tone_path := PackedFloat32Array()
	var faces := PackedVector3Array()
	var index := PackedInt32Array()
	var edge := CELLS + 1
	for i in edge:
		for j in edge:
			var k := (i + 1) * n + (j + 1)
			var x := origin.x + float(i) * CELL
			var z := origin.y + float(j) * CELL
			verts.append(Vector3(x, hs[k], z))
			normals.append(Vector3(hs[k - n] - hs[k + n], 2.0 * CELL, hs[k - 1] - hs[k + 1]).normalized())
			uvs.append(Vector2(road_d[k], 1000.0))
			var g := biomes.ground(x, z)
			tone_a.append(Color(g.a.r, g.a.g, g.a.b, g.weight))
			tone_b.append_array([g.b.r, g.b.g, g.b.b, g.crack])
			tone_path.append_array([g.path.r, g.path.g, g.path.b, g.paved])
	for i in CELLS:
		for j in CELLS:
			var k := (i + 1) * n + (j + 1)
			if own[k] != 0 and own[k + n] != 0 and own[k + 1] != 0 and own[k + n + 1] != 0:
				continue
			var a := i * edge + j
			var quad := [a, a + edge, a + 1, a + edge, a + edge + 1, a + 1]
			for v in quad:
				index.append(v)
				faces.append(verts[v])
	var payload := {"verts": verts, "normals": normals, "uvs": uvs, "index": index, "faces": faces, "tone_a": tone_a, "tone_b": tone_b, "tone_path": tone_path}
	if not index.is_empty():
		_scatter(payload, key, origin)
	return payload


## Deterministic trees, plants and rocks for one tile (worker thread: only math, the layout and the biomes).
func _scatter(payload: Dictionary, key: Vector2i, origin: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%d" % [_seed, key.x, key.y])
	# which biomes does this tile touch, and how much of it
	var share := {}
	for gx in 8:
		for gz in 8:
			var id := biomes.at(origin.x + (gx + 0.5) * TILE / 8.0, origin.y + (gz + 0.5) * TILE / 8.0)
			share[id] = float(share.get(id, 0.0)) + 1.0 / 64.0
	var present: Array = share.keys()
	present.sort()
	payload["trees"] = _scatter_trees(rng, origin)
	payload["flora"] = _scatter_flora(rng, origin, present)
	payload["rocks"] = _scatter_rocks(rng, origin, present, share)
	payload["bushes"] = _scatter_bushes(rng, origin, present)
	payload["logs"] = _scatter_logs(rng, origin, present, share)


func _scatter_trees(rng: RandomNumberGenerator, origin: Vector2) -> Array:
	var trees: Array = []   # [id, ground, size, yaw]
	var spacing := 8.0
	var count := int(TILE / spacing)
	for gx in count:
		for gz in count:
			var q := origin + Vector2(gx, gz) * spacing + Vector2(rng.randf_range(0.8, spacing - 0.8), rng.randf_range(0.8, spacing - 0.8))
			var roll := rng.randf()
			var pick := rng.randf()
			var mix := rng.randf()
			var stretch := rng.randf()
			var yaw := rng.randf() * TAU
			var biome := biomes.at(q.x, q.y, mix)
			var def: Dictionary = biomes.def(biome)["trees"]
			var cover := layout.forest(q.x, q.y)
			var chance := float(def["chance"]) + cover * float(def["forest"])
			if roll > chance or layout.owned_elsewhere(q.x, q.y, -1.0) or not layout.clear_spot(q.x, q.y, 5.5, 4.0):
				continue
			var y := layout.height(q.x, q.y)
			var slope := Vector2(layout.height(q.x + 1.5, q.y) - y, layout.height(q.x, q.y + 1.5) - y).length() / 1.5
			if slope > 0.75 or y > layout.base + 52.0 or (y < layout.water_y + 0.2 and biome != "fen"):
				continue
			var list: Array = def["list"]
			if biome == biomes.default_id and y > layout.base + 16.0:
				list = [[PINES[0], 3.0], [PINES[1], 2.0]]
			var total := 0.0
			for entry in list:
				total += float(entry[1])
			var id := str(list[list.size() - 1][0])
			var at := pick * total
			for entry in list:
				at -= float(entry[1])
				if at <= 0.0:
					id = str(entry[0])
					break
			if not _tree_info.has(id):
				id = Outdoor.FOREST_TREE
			var sc: Array = def["scale"]
			var size := float(_tree_info[id][0]) * lerpf(float(sc[0]), float(sc[1]), stretch) * (1.0 + cover * 0.2)
			if layout.road_at(q.x, q.y).x < 4.0 + size * 0.17:
				continue   # big crowns have big roots: keep them off the way
			var foot := Outdoor.tree_foot(id, size, Vector3(q.x, y, q.y), func(hx: float, hz: float) -> Variant: return layout.height(hx, hz))
			trees.append([id, Vector3(q.x, y, q.y), size, yaw, foot])
	return trees


## Small plants and stones in clumps: {"mesh|tint": [[Transform3D], range]}.
func _scatter_flora(rng: RandomNumberGenerator, origin: Vector2, present: Array) -> Dictionary:
	var out := {}
	var density := float(DataDB.openworld_biomes.get("flora_density", 1.0))
	for biome: String in present:
		for f: Dictionary in biomes.def(biome).get("flora", []):
			var name := str(f["mesh"])
			var key := name + "|" + str(f.get("tint", ""))
			var where := str(f.get("where", "dry"))
			var sizes: Array = f["size"]
			var clump := int(f.get("clump", 4))
			var spread := float(f.get("spread", 1.0))
			var view := float(f.get("range", 75.0))
			var list: Array = out[key][0] if out.has(key) else []
			for _c in int(ceil(float(f["count"]) * density / clump)):
				var centre := origin + Vector2(rng.randf(), rng.randf()) * TILE
				if where == "shore" or where == "shallow":
					centre = _wet_spot(rng, origin, where, centre)
				for _i in clump:
					var q := centre + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * spread * 2.0
					var size := rng.randf_range(float(sizes[0]), float(sizes[1]))
					var yaw := rng.randf() * TAU
					var mix := rng.randf()
					if biomes.at(q.x, q.y, mix) != biome or not _plant_ground(q, where):
						continue
					var y := layout.height(q.x, q.y)
					var at := Vector3(q.x, y + float(_flora_offset[name]) * size - 0.04, q.y)
					list.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))
			if not list.is_empty():
				out[key] = [list, view]
	return out


## For plants that live at the water: try a few places before giving up on this clump.
func _wet_spot(rng: RandomNumberGenerator, origin: Vector2, where: String, first: Vector2) -> Vector2:
	var q := first
	for _try in 12:
		if _plant_ground(q, where):
			return q
		q = origin + Vector2(rng.randf(), rng.randf()) * TILE
	return q


func _plant_ground(q: Vector2, where: String) -> bool:
	if layout.owned_elsewhere(q.x, q.y, 0.0) or layout.trodden(q.x, q.y) or layout.road_at(q.x, q.y).x < 3.2 or q.x > layout.coast_x(q.y) - 6.0:
		return false
	var y := layout.height(q.x, q.y)
	if y > layout.base + 30.0:
		return false
	match where:
		"shore":
			return y > layout.water_y - 0.45 and y < layout.water_y + 0.8
		"shallow":
			return y > layout.water_y - 0.4 and y < layout.water_y + 0.35
	return y > layout.water_y + (-0.1 if layout.in_fen(q.x, q.y) else 0.5)


func _scatter_rocks(rng: RandomNumberGenerator, origin: Vector2, present: Array, share: Dictionary) -> Array:
	var rocks: Array = []   # [ground, size, yaw, tint]
	for biome: String in present:
		var def: Dictionary = biomes.def(biome).get("rocks", {})
		var want := int(round(float(def.get("count", 0)) * float(share[biome])))
		if want <= 0:
			continue
		var sizes: Array = def["size"]
		var placed := 0
		for _i in want * 6:
			if placed >= want:
				break
			var q := origin + Vector2(rng.randf(), rng.randf()) * TILE
			var size := lerpf(float(sizes[0]), float(sizes[1]), pow(rng.randf(), 2.0))
			var yaw := rng.randf() * TAU
			if biomes.at(q.x, q.y) != biome or layout.owned_elsewhere(q.x, q.y, -2.0) or not layout.clear_spot(q.x, q.y, 4.0 + size * 1.8, 1.0):
				continue
			var low := layout.height(q.x, q.y)
			for k in 4:   # a boulder on a slope rests on its downhill edge, not on its middle
				var edge := q + Vector2.from_angle(TAU * k / 4.0) * size * 0.8
				low = minf(low, layout.height(edge.x, edge.y) + size * 0.15)
			rocks.append([Vector3(q.x, low, q.y), size, yaw, str(def.get("tint", ""))])
			placed += 1
	return rocks


func _scatter_bushes(rng: RandomNumberGenerator, origin: Vector2, present: Array) -> Array:
	var bushes: Array = []
	for biome: String in present:
		var want := int(biomes.def(biome).get("bushes", 0))
		for _i in int(ceil(want / 5.0)):
			var centre := origin + Vector2(rng.randf(), rng.randf()) * TILE
			for _k in 5:
				var q := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 4.5
				var size := rng.randf_range(0.8, 1.7)
				var yaw := rng.randf() * TAU
				if biomes.at(q.x, q.y) != biome or layout.owned_elsewhere(q.x, q.y, -1.0) or not layout.clear_spot(q.x, q.y, 5.0, 2.0):
					continue
				var y := layout.height(q.x, q.y)
				if y < layout.water_y + 0.5 or y > layout.base + 20.0:
					continue
				bushes.append([Vector3(q.x, y, q.y), size, yaw])
	return bushes


func _scatter_logs(rng: RandomNumberGenerator, origin: Vector2, present: Array, share: Dictionary) -> Array:
	var logs: Array = []   # [ground, size, yaw]
	for biome: String in present:
		var want := int(round(float(biomes.def(biome).get("logs", 0)) * float(share[biome])))
		var placed := 0
		for _i in want * 8:
			if placed >= want:
				break
			var q := origin + Vector2(rng.randf(), rng.randf()) * TILE
			var size := rng.randf_range(3.5, 6.5)
			var yaw := rng.randf() * TAU
			if biomes.at(q.x, q.y) != biome or layout.owned_elsewhere(q.x, q.y, -4.0) or not layout.clear_spot(q.x, q.y, 8.0, 2.0):
				continue
			var y := layout.height(q.x, q.y)
			if y < layout.water_y or y > layout.base + 24.0:
				continue
			logs.append([Vector3(q.x, y, q.y), size, yaw])
			placed += 1
	return logs


## Turn a finished payload into nodes (main thread). Returns false for stale results.
func _publish(key: Vector2i, p: Vector2) -> bool:
	_mutex.lock()
	var payload: Variant = _results.get(key)
	_results.erase(key)
	_mutex.unlock()
	if payload == null or _tiles.has(key) or _tile_distance(p, key) > KEEP_DIST:
		return false
	var data: Dictionary = payload
	if (data["index"] as PackedInt32Array).is_empty():
		_tiles[key] = null
		return false
	var node := Node3D.new()
	node.name = "Tile_%d_%d" % [key.x, key.y]
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data["verts"]
	arrays[Mesh.ARRAY_NORMAL] = data["normals"]
	arrays[Mesh.ARRAY_TEX_UV] = data["uvs"]
	arrays[Mesh.ARRAY_INDEX] = data["index"]
	arrays[Mesh.ARRAY_COLOR] = data["tone_a"]
	arrays[Mesh.ARRAY_CUSTOM0] = data["tone_b"]
	arrays[Mesh.ARRAY_CUSTOM1] = data["tone_path"]
	var mesh := ArrayMesh.new()
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.set_instance_shader_parameter("heightfield_path", true)
	node.add_child(visual)
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(data["faces"])
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	node.add_child(body)
	var trunks: Array = []
	var per := {}
	for t in data["trees"]:
		var id: String = t[0]
		var size: float = t[2]
		var xf := Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * size), Vector3((t[1] as Vector3).x, float(t[4]) + float(_tree_info[id][1]) * size, (t[1] as Vector3).z))
		if not per.has(id):
			per[id] = []
		(per[id] as Array).append(xf)
		trunks.append([id, t[1], size])
	for id in per:
		node.add_child(ForestRoute.vegetation_batch(_tree_mesh[id], per[id], 215.0, true))
	for flora_key: String in data["flora"]:
		var entry: Array = data["flora"][flora_key]
		if _flora_mesh.get(flora_key) != null:
			node.add_child(ForestRoute.vegetation_batch(_flora_mesh[flora_key], entry[0], entry[1], false))
	if _bush_mesh != null and not (data["bushes"] as Array).is_empty():
		var xfs: Array = []
		for b in data["bushes"]:
			var size: float = b[1]
			xfs.append(Transform3D(Basis(Vector3.UP, b[2]).scaled(Vector3(size, size * 0.8, size)), (b[0] as Vector3) - Vector3.UP * 0.3 * size))
		node.add_child(ForestRoute.vegetation_batch(_bush_mesh, xfs, 150.0, false))
	if _log_mesh != null and not (data["logs"] as Array).is_empty():
		var xfs: Array = []
		var log_body := StaticBody3D.new()
		var box := _log_mesh.get_aabb()
		for l in data["logs"]:
			var size: float = l[1]
			var basis := Basis(Vector3.UP, l[2]).scaled(Vector3.ONE * size)
			var xf := Transform3D(basis, (l[0] as Vector3) + Vector3.UP * (_log_offset * size - box.size.y * size * 0.2))
			xfs.append(xf)
			var cs := CollisionShape3D.new()
			var shape_box := BoxShape3D.new()
			shape_box.size = box.size * size * Vector3(0.9, 0.7, 0.7)
			cs.shape = shape_box
			cs.transform = Transform3D(Basis(Vector3.UP, l[2]), xf * box.get_center())
			log_body.add_child(cs)
		node.add_child(ForestRoute.vegetation_batch(_log_mesh, xfs, 150.0, true))
		node.add_child(log_body)
	if not _rock_meshes.is_empty():
		var per_rock := {}   # Mesh -> Array
		var rock_body := StaticBody3D.new()
		var i := 0
		for r in data["rocks"]:
			var size: float = r[1]
			var meshes: Array = _rock_tinted.get(r[3], _rock_meshes)
			var m: Mesh = meshes[i % meshes.size()]
			if not per_rock.has(m):
				per_rock[m] = []
			(per_rock[m] as Array).append(Transform3D(Basis(Vector3.UP, r[2]).scaled(Vector3.ONE * size), (r[0] as Vector3) - Vector3.UP * 0.25 * size))
			if size > 0.9:
				var cs := CollisionShape3D.new()
				var sph := SphereShape3D.new()
				sph.radius = size * 1.05
				cs.shape = sph
				cs.position = (r[0] as Vector3) + Vector3.UP * size * 0.1
				rock_body.add_child(cs)
			i += 1
		for m: Mesh in per_rock:
			node.add_child(ForestRoute.vegetation_batch(m, per_rock[m], 215.0, true))
		node.add_child(rock_body)
	node.set_meta("trunks", trunks)
	add_child(node)
	_tiles[key] = node
	stats["loaded"] += 1
	stats["tiles"] = _tiles.size()
	if _tile_distance(p, key) < TRUNK_DIST:
		_add_trunks(node)
	return true


func _add_trunks(node: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "Trunks"
	for t in node.get_meta("trunks", []):
		var id: String = t[0]
		var size: float = t[2]
		var b := StaticBody3D.new()
		b.collision_layer = 1
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = Outdoor.trunk_radius(id, size)
		cyl.height = minf(size, 20.0)
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
		b.add_child(cs)
		b.position = t[1]
		holder.add_child(b)
	node.add_child(holder)


func _update_trunks(pos: Vector3) -> void:
	var p := Vector2(pos.x, pos.z)
	for key in _tiles:
		var node: Node3D = _tiles[key]
		if node == null:
			continue
		var holder := node.get_node_or_null("Trunks")
		var d := _tile_distance(p, key)
		if d < TRUNK_DIST and holder == null:
			_add_trunks(node)
		elif d > TRUNK_DIST + 20.0 and holder != null:
			node.remove_child(holder)
			holder.queue_free()


## City and harbour lamps burn from dusk to dawn.
func _update_lamps() -> void:
	if _world == null:
		return
	var hour := Ecology.hour_of(_world.play_seconds)
	var on := hour >= 19.0 or hour < 5.5
	if on != _lamps_on:
		_lamps_on = on
		for n in night_nodes:
			n.visible = on


# --- Sites, encounters, area names ----------------------------------------------------------

func _update_content(pos: Vector3) -> void:
	if _world == null:
		return
	var p := Vector2(pos.x, pos.z)
	for id in layout.data["sites"]:
		var entry: Dictionary = layout.data["sites"][id]
		var at := OpenLayout._v2(entry["position"])
		var d := p.distance_to(at)
		if d < SITE_IN and not _sites_live.has(id):
			var node := OutdoorDiscovery.new()
			node.position = ground(at.x, at.y)
			node.configure(id, entry, _world)
			node.recorded.connect(_reward.bind("Discovery"))
			add_child(node)
			_sites_live[id] = node
		elif d > SITE_OUT and _sites_live.has(id):
			(_sites_live[id] as Node).queue_free()
			_sites_live.erase(id)
	if make_container.is_valid():
		for c in _world.region(region_id)["chests"]:
			if not c.get("streamed", false):
				continue
			var cid := int(c["id"])
			var d := p.distance_to(Vector2(float(c["pos"][0]), float(c["pos"][2])))
			if d < SITE_IN and not _caches_live.has(cid) and tile_ready(Vector3(float(c["pos"][0]), 0.0, float(c["pos"][2]))):
				_caches_live[cid] = make_container.call(c)
			elif d > SITE_OUT and _caches_live.has(cid):
				(_caches_live[cid] as Node).queue_free()
				_caches_live.erase(cid)
	var born := false
	for id in layout.data["encounters"]:
		var entry: Dictionary = layout.data["encounters"][id]
		var at := OpenLayout._v2(entry["position"])
		var d := p.distance_to(at)
		if d < SITE_IN and not _encounters_live.has(id):
			if born:
				_tick = 0.05   # one creature per pass: a whole camp built in one frame stutters
				continue
			born = true
			var node := OutdoorChunkEncounter.new()
			node.position = ground(at.x, at.y)
			node.configure(id, entry, _world)
			add_child(node)
			_encounters_live[id] = node
		elif d > SITE_OUT and _encounters_live.has(id):
			var live: OutdoorChunkEncounter = _encounters_live[id]
			if live.is_near(pos, SITE_OUT):
				continue   # a pursuer keeps its encounter alive
			remove_child(live)
			live.queue_free()
			_encounters_live.erase(id)


## Townsfolk stand at their places while the player is near; at night they go indoors (Villager).
func _update_folk(p: Vector2) -> void:
	var list: Array = layout.data.get("folk", [])
	for i in list.size():
		var at := OpenLayout._v2(list[i]["position"])
		var d := p.distance_to(at)
		var gone := str(list[i].get("gone_story", ""))
		if gone != "" and _world != null and float((_world.flags.get("story", {}) as Dictionary).get(gone, 0.0)) >= 1.0 and d > 40.0:
			if _folk_live.has(i):   # the freed captive leaves once the player has walked on
				(_folk_live[i] as Node).queue_free()
				_folk_live.erase(i)
			continue
		if d < SITE_IN and not _folk_live.has(i):
			var v := Villager.new()
			v.model_id = str(list[i]["model"])
			var face := OpenLayout._v2(list[i]["face"])
			v.home = ground(at.x, at.y)
			v.spots = [[v.home, ground(face.x, face.y), "idle"]]
			v.position = v.home
			add_child(v)
			v.look_at_player(ground(face.x, face.y))
			if list[i].has("dialogue"):
				v.keeper = true   # someone to talk to stays at their post through the night
				v.unafraid = true   # and has decided to hear a goblin out instead of crying for the guard
				var talk := DialogueTrigger.new()
				talk.dialogue_id = str(list[i]["dialogue"])
				talk.speaker = str(list[i]["name"])
				talk.reach = 3.0
				v.add_child(talk)
			_folk_live[i] = v
		elif d > SITE_OUT and _folk_live.has(i):
			(_folk_live[i] as Node).queue_free()
			_folk_live.erase(i)


func _reward(what: String) -> void:
	if GameState.run != null:
		GameState.run.add_xp(float(DataDB.balance["progression"]["discovery_xp_observation"]), what)


var _air_at := Vector2(INF, INF)


## The fog and sunlight of the biome around the player. A jump (arrival, teleport) takes the new air at once.
func _update_air(pos: Vector3) -> void:
	var outdoor: Variant = get_parent().get("outdoor")
	if outdoor == null or not is_instance_valid(outdoor):
		return
	var p := Vector2(pos.x, pos.z)
	(outdoor as Outdoor).set_air(biomes.atmosphere(p.x, p.y), p.distance_to(_air_at) > 60.0)
	_air_at = p
	var hour := Ecology.hour_of(_world.play_seconds) if _world != null else 12.0
	ambience.set_area(str(biomes.def(biomes.at(p.x, p.y))["ambience"]), hour >= 20.0 or hour < 5.5)


func _update_areas(pos: Vector3) -> void:
	if _world == null:
		return
	var p := Vector2(pos.x, pos.z)
	for a in layout.data["areas"]:
		if p.distance_to(OpenLayout._v2(a["c"])) > float(a["r"]):
			continue
		if not _world.flags.has("open_areas"):
			_world.flags["open_areas"] = {}
		if not _world.flags["open_areas"].has(a["id"]):
			_world.flags["open_areas"][a["id"]] = true
			Events.message.emit("[%s]" % a["name"], "highlight")
			_reward("New place")


# --- Far view ----------------------------------------------------------------------------

func _far_color(x: float, z: float, h: float, slope: float) -> Color:
	var col := floor_color
	var g := biomes.ground(x, z)
	col = col.lerp(g.a.lerp(g.b, 0.45), g.weight)
	if h < layout.water_y + 0.5:
		col = Color(0.24, 0.25, 0.16) if layout.in_fen(x, z) else Color(0.55, 0.49, 0.36)
	col = col.lerp(Color(0.16, 0.24, 0.12), layout.forest(x, z) * (0.8 - g.weight * 0.35))
	col = col.lerp(Color(0.34, 0.31, 0.27), layout.rocky(x, z) * 0.7 * (1.0 - g.weight))
	col = col.lerp(Color(0.31, 0.29, 0.28), clampf(maxf((slope - 0.45) * 2.4, (h - layout.base - 25.0) / 8.0), 0.0, 1.0))
	col = col.lerp(Color(0.74, 0.77, 0.83), smoothstep(layout.base + 36.0, layout.base + 52.0, h))
	if layout.road_at(x, z).x < 4.0:
		col = col.lerp(g.path, 0.8)
	return col


## Coarse terrain and canopy, one chunk per block so the frustum can cull them (worker thread).
func _build_far() -> void:
	var blocks: Array = []
	var bx0 := floori(layout.bounds.position.x / FAR_BLOCK)
	var bz0 := floori(layout.bounds.position.y / FAR_BLOCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 5
	for bx in range(bx0, ceili(layout.bounds.end.x / FAR_BLOCK)):
		for bz in range(bz0, ceili(layout.bounds.end.y / FAR_BLOCK)):
			var origin := Vector2(bx, bz) * FAR_BLOCK
			var cells := int(FAR_BLOCK / FAR_CELL)
			var n := cells + 3
			var hs := PackedFloat32Array()
			hs.resize(n * n)
			for i in n:
				for j in n:
					var x := origin.x + float(i - 1) * FAR_CELL
					var z := origin.y + float(j - 1) * FAR_CELL
					var drop := 1.6 if layout.owned_elsewhere(x, z, 0.0) else 0.35
					hs[i * n + j] = layout.height(x, z) - drop
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var colors := PackedColorArray()
			var index := PackedInt32Array()
			var edge := cells + 1
			for i in edge:
				for j in edge:
					var k := (i + 1) * n + (j + 1)
					var x := origin.x + float(i) * FAR_CELL
					var z := origin.y + float(j) * FAR_CELL
					var normal := Vector3(hs[k - n] - hs[k + n], 2.0 * FAR_CELL, hs[k - 1] - hs[k + 1]).normalized()
					verts.append(Vector3(x, hs[k], z))
					normals.append(normal)
					colors.append(_far_color(x, z, hs[k], 1.0 - normal.y))
			for i in cells:
				for j in cells:
					var mid := Vector2(origin.x + (float(i) + 0.5) * FAR_CELL, origin.y + (float(j) + 0.5) * FAR_CELL)
					var inside_valley := layout.valley.grow(-6.0).has_point(mid)
					if inside_valley or not layout.bounds.grow(FAR_CELL).has_point(mid):
						continue
					var a := i * edge + j
					for v in [a, a + edge, a + 1, a + edge, a + edge + 1, a + 1]:
						index.append(v)
			var canopy: Array = []
			var step := 11.0
			var m := int(FAR_BLOCK / step)
			for i in m:
				for j in m:
					var q := origin + Vector2(i, j) * step + Vector2(rng.randf() * step, rng.randf() * step)
					var size := rng.randf_range(0.8, 1.35)
					if not layout.bounds.has_point(q) or layout.valley.has_point(q):
						continue
					var cover := layout.forest(q.x, q.y)
					if layout.strip != null and layout.strip_sample(q.x, q.y).x <= 0.0:
						cover = 1.0 if absf(q.y - layout.strip_pos.z - layout.strip.path_z(clampf(q.x - layout.strip_pos.x, 0.0, layout.strip.length))) > 8.0 else 0.0
					var biome := biomes.at(q.x, q.y, rng.randf())
					var def: Dictionary = biomes.def(biome)
					var woods: Dictionary = def["trees"]
					if biome != biomes.default_id:
						cover = float(woods["chance"]) * 2.0 + cover * float(woods["forest"])
					if str(def["far"]["shape"]) == "none" or rng.randf() > cover or not layout.clear_spot(q.x, q.y, 7.0, 4.0):
						continue
					var y := layout.height(q.x, q.y)
					if y > layout.base + 40.0 or y < layout.water_y:
						continue
					var far_def: Dictionary = def["far"]
					var tones: Array = far_def["canopy"]
					var colour := Color(str(tones[0])).lerp(Color(str(tones[1])), rng.randf())
					canopy.append([Vector3(q.x, y + 5.0 * size, q.y), size, colour, str(far_def["shape"]) == "cone"])
			if not index.is_empty():
				blocks.append({"verts": verts, "normals": normals, "colors": colors, "index": index, "canopy": canopy})
	_far_result = blocks


func _poll_far() -> void:
	if _far_task < 0 or not WorkerThreadPool.is_task_completed(_far_task):
		return
	WorkerThreadPool.wait_for_task_completion(_far_task)
	_far_task = -1
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/open_far.gdshader")
	mat.set_shader_parameter("hole_radius", FAR_HOLE)
	var blob := SphereMesh.new()
	blob.radius = 5.0
	blob.height = 9.0
	blob.radial_segments = 7
	blob.rings = 4
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 3.4
	spire.height = 12.0
	spire.radial_segments = 6
	spire.rings = 1
	var canopy_meshes: Array[ArrayMesh] = [_white_mesh(blob), _white_mesh(spire)]
	var far := Node3D.new()
	far.name = "Far"
	for b in _far_result:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b["verts"]
		a[Mesh.ARRAY_NORMAL] = b["normals"]
		a[Mesh.ARRAY_COLOR] = b["colors"]
		a[Mesh.ARRAY_INDEX] = b["index"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.add_child(mi)
		for shape in 2:
			var canopy: Array = (b["canopy"] as Array).filter(func(c: Array) -> bool: return c[3] == (shape == 1))
			if canopy.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = canopy_meshes[shape]
			mm.instance_count = canopy.size()
			for i in canopy.size():
				var c: Array = canopy[i]
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(c[1])), c[0]))
				mm.set_instance_color(i, c[2])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = mat
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			far.add_child(mmi)
	_far_result = []
	add_child(far)


## A primitive with white vertex colours, so the instance colour alone tints it.
func _white_mesh(primitive: PrimitiveMesh) -> ArrayMesh:
	var arrays := primitive.get_mesh_arrays()
	var white := PackedColorArray()
	white.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	white.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = white
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func far_ready() -> bool:
	return _far_task < 0


# --- Water and edges -----------------------------------------------------------------------

func _water() -> void:
	var holder := OpenWater.new()
	holder.name = "Water"
	holder.surface = self
	add_child(holder)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/water.gdshader")
	mat.set_shader_parameter("deep_color", Color(0.13, 0.31, 0.4, 0.88))
	mat.set_shader_parameter("ripple", 0.03)   # seen from far: a stronger pattern reads as a checkerboard
	mat.set_shader_parameter("wave", 0.025)
	mat.set_shader_parameter("roughness", 0.3)
	var y := layout.water_y
	for r in layout.rivers:
		var pts: PackedVector2Array = r["points"]
		var half := float(r["width"]) + float(r["bank"]) * 0.8
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in pts.size():
			var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var side := Vector2(-dir.y, dir.x) * half
			left.append(pts[i] + side)
			right.append(pts[i] - side)
		for i in pts.size() - 1:
			for v in [left[i], right[i], left[i + 1], right[i], right[i + 1], left[i + 1]]:
				st.add_vertex(Vector3(v.x, y, v.y))
		_water_mesh(holder, st.commit(), mat)
	for l in layout.data["lakes"]:
		_water_mesh(holder, _disc(OpenLayout._v2(l["c"]), float(l["r"]) + 12.0, y), mat)
	var fen: Dictionary = layout.data["fen"]
	var murk := mat.duplicate() as ShaderMaterial   # still, brown-green marsh water
	murk.set_shader_parameter("deep_color", Color(0.09, 0.13, 0.09, 0.92))
	murk.set_shader_parameter("ripple", 0.01)
	murk.set_shader_parameter("wave", 0.008)
	murk.set_shader_parameter("roughness", 0.55)
	murk.set_shader_parameter("specular", 0.2)
	_water_mesh(holder, _disc(OpenLayout._v2(fen["c"]), float(fen["r"]) * 0.85, y), murk)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var z := layout.bounds.position.y
	while z < layout.bounds.end.y:
		var z2 := minf(z + 40.0, layout.bounds.end.y)
		var a := Vector3(layout.coast_x(z) - 10.0, y, z)
		var b := Vector3(layout.bounds.end.x + 600.0, y, z)
		var c := Vector3(layout.coast_x(z2) - 10.0, y, z2)
		var d := Vector3(layout.bounds.end.x + 600.0, y, z2)
		for v in [a, b, c, b, d, c]:
			st.add_vertex(v)
		z = z2
	_water_mesh(holder, st.commit(), mat)


func _disc(c: Vector2, r: float, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 48:
		var a0 := TAU * float(i) / 48.0
		var a1 := TAU * float(i + 1) / 48.0
		st.add_vertex(Vector3(c.x, y, c.y))
		st.add_vertex(Vector3(c.x + cos(a0) * r, y, c.y + sin(a0) * r))
		st.add_vertex(Vector3(c.x + cos(a1) * r, y, c.y + sin(a1) * r))
	return st.commit()


func _water_mesh(parent: Node3D, mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Low drifting-looking haze over the marsh and a few groves: soft upright cards, lit so they dim at night.
func _mist() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	mat.albedo_color = Color(0.86, 0.9, 0.92, 0.55)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 2.0
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 5.0   # never a wall of white in the camera
	mat.distance_fade_max_distance = 18.0
	var card := QuadMesh.new()
	card.size = Vector2(18.0, 4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 91
	for bank in layout.data.get("mist", []):
		var c := OpenLayout._v2(bank["c"])
		var xforms: Array = []
		for _i in int(bank["count"]):
			var q := c + Vector2.from_angle(rng.randf() * TAU) * float(bank["r"]) * sqrt(rng.randf())
			var y := maxf(layout.height(q.x, q.y), layout.water_y)
			xforms.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), Vector3(q.x, y + 1.3, q.y)))
		var batch := ForestRoute.vegetation_batch(card, xforms, 260.0, false)
		batch.material_override = mat
		add_child(batch)


## Invisible limits inside the rim mountains and out at sea.
func _bounds_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Limits"
	body.collision_layer = 1
	add_child(body)
	var b := layout.bounds.grow(-45.0)
	var east := minf(b.end.x, 1085.0)
	var corners := [Vector2(b.position.x, b.position.y), Vector2(east, b.position.y), Vector2(east, b.end.y), Vector2(b.position.x, b.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var c: Vector2 = corners[(i + 1) % 4]
		var steps := int(ceil(a.distance_to(c) / 40.0))
		for k in steps:
			var p := a.lerp(c, float(k) / steps)
			var q := a.lerp(c, float(k + 1) / steps)
			var mid := (p + q) * 0.5
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.8, 260.0, p.distance_to(q) + 1.0)
			cs.shape = box
			cs.position = Vector3(mid.x, layout.base + 60.0, mid.y)
			cs.rotation.y = atan2(q.x - p.x, q.y - p.y)
			body.add_child(cs)
