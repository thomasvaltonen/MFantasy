class_name ForestRoute
extends Node3D
## A long forest road (about 1 km) as its own terrain strip: 25 m chunks with a heightfield mesh (path tinted sand), one MultiMesh per tree species per
## chunk (visibility range culls far chunks), and collision streamed around the player (terrain trimesh within STREAM_R, trunk colliders within TRUNK_R).
## Measured in docs/forest_proto.md (about 110-130 fps at ~3900 trees on an integrated GPU). The road winds gently along +x.

const CHUNK := 25.0
const HALF_W := 60.0
const CELL := 2.0
const STREAM_R := 70.0       # terrain collision around the player
const TRUNK_R := 35.0        # trunk colliders around the player
const VIS_END := 110.0       # tree chunks beyond this are culled
const PATH_HALF := 3.0       # sand path half width
const FREE_HALF := 5.0       # no trees closer than this to the path centre

var length := 1000.0
var seed_v := 7
var trees_per_100m := 390
var stats := {"chunks": 0, "trees": 0}
var player: Node3D = null

var _noise := FastNoiseLite.new()
var _path_noise := FastNoiseLite.new()
var _chunk_trees: Dictionary = {}     # chunk index -> Array[[Vector3 pos, float radius, float height]]
var _terrain_bodies: Dictionary = {}  # chunk index -> StaticBody3D
var _terrain_meshes: Dictionary = {}  # chunk index -> ArrayMesh
var _trunk_bodies: Dictionary = {}    # chunk index -> Node3D holding trunk colliders
var _t := 0.0


func build(p_length: float = 1000.0, p_seed: int = 7) -> void:
	length = p_length
	seed_v = p_seed
	_noise.seed = seed_v
	_noise.frequency = 0.012
	_path_noise.seed = seed_v + 1
	_path_noise.frequency = 0.004
	var chunks := int(ceil(length / CHUNK))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var ids: Array = Outdoor._ids("tree")
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	for ci in chunks:
		_build_chunk_mesh(ci, mat)
		_build_chunk_trees(ci, rng, ids)
	stats["chunks"] = chunks
	set_process(true)


## Centre line of the road: x along the route, z a slow wander.
func path_z(x: float) -> float:
	return _path_noise.get_noise_1d(x) * 40.0


func height_at(x: float, z: float) -> float:
	var dz := absf(z - path_z(x))
	return _noise.get_noise_2d(x, z) * 5.0 + minf(dz, 40.0) * 0.03 - 0.4 * (1.0 - smoothstep(0.0, PATH_HALF, dz))   # the road sits slightly lower


## Ground position (x, z) -> Vector3, or null outside the strip.
func ground_at(x: float, z: float) -> Variant:
	if x < 0.0 or x > length or absf(z - path_z(x)) > HALF_W:
		return null
	return Vector3(x, height_at(x, z), z)


func route_points(step: float = 50.0) -> Array:
	var out: Array = []
	var x := 0.0
	while x <= length:
		out.append(Vector2(x, path_z(x)))
		x += step
	return out


func _build_chunk_mesh(ci: int, mat: Material) -> void:
	var x0 := float(ci) * CHUNK
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int(CHUNK / CELL)
	var nz := int(2.0 * HALF_W / CELL)
	var grass := Color(0.27, 0.4, 0.2)
	var sand := Color(0.62, 0.54, 0.38)
	for ix in nx:
		for iz in nz:
			var xa := x0 + float(ix) * CELL
			var xb := xa + CELL
			var zc := path_z(xa + CELL * 0.5)
			var za := zc - HALF_W + float(iz) * CELL
			var zb := za + CELL
			var p00 := Vector3(xa, height_at(xa, za), za)
			var p10 := Vector3(xb, height_at(xb, za), za)
			var p01 := Vector3(xa, height_at(xa, zb), zb)
			var p11 := Vector3(xb, height_at(xb, zb), zb)
			var dz := absf((za + zb) * 0.5 - zc)
			var col := sand.lerp(grass, smoothstep(PATH_HALF - 0.5, PATH_HALF + 1.5, dz))
			for tri in [[p00, p01, p10], [p10, p01, p11]]:
				var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				for v in tri:
					st.set_normal(n)
					st.set_color(col)
					st.add_vertex(v)
	var mesh := st.commit()
	_terrain_meshes[ci] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.visibility_range_end = 260.0
	add_child(mi)


func _build_chunk_trees(ci: int, rng: RandomNumberGenerator, ids: Array) -> void:
	var x0 := float(ci) * CHUNK
	var per: Dictionary = {}
	var list: Array = []
	var count := int(float(trees_per_100m) * CHUNK / 100.0)
	for _i in count:
		var x := x0 + rng.randf() * CHUNK
		var z := path_z(x) + rng.randf_range(-HALF_W, HALF_W)
		if absf(z - path_z(x)) < FREE_HALF + 1.5 * _noise.get_noise_1d(x * 0.5):
			continue   # the road stays free of trees
		var id: String = ids[rng.randi() % ids.size()]
		var sz := float(Outdoor.asset_defs()[id]["size"]) * rng.randf_range(0.85, 1.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sz)
		var y := height_at(x, z)
		if not per.has(id):
			per[id] = []
		(per[id] as Array).append(Transform3D(b, Vector3(x, y + Outdoor._base_offset(Outdoor.MESHY + id + ".glb") * sz - 0.1, z)))
		list.append([Vector3(x, y, z), clampf(sz * 0.035, 0.25, 0.5), minf(sz, 9.0) * 0.5])
		stats["trees"] += 1
	_chunk_trees[ci] = list
	for id in per:
		var mesh := Outdoor._mesh_of(Outdoor.MESHY + str(id) + ".glb")
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (per[id] as Array).size()
		for i in (per[id] as Array).size():
			mm.set_instance_transform(i, (per[id] as Array)[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = VIS_END
		add_child(mmi)


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.4:
		return
	_t = 0.0
	if player != null and is_instance_valid(player):
		stream_around(player.global_position)


## Keeps terrain and trunk collision only near the given position (called every 0.4 s for the player; directly callable in tests).
func stream_around(pos: Vector3) -> void:
	var c_lo := maxi(0, int(floor((pos.x - STREAM_R) / CHUNK)))
	var c_hi := mini(int(stats["chunks"]) - 1, int(floor((pos.x + STREAM_R) / CHUNK)))
	for ci in _terrain_meshes:
		var want := int(ci) >= c_lo and int(ci) <= c_hi
		if want and not _terrain_bodies.has(ci):
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var cs := CollisionShape3D.new()
			cs.shape = (_terrain_meshes[ci] as ArrayMesh).create_trimesh_shape()
			body.add_child(cs)
			add_child(body)
			_terrain_bodies[ci] = body
		elif not want and _terrain_bodies.has(ci):
			(_terrain_bodies[ci] as Node).queue_free()
			_terrain_bodies.erase(ci)
		var t_lo := maxi(0, int(floor((pos.x - TRUNK_R) / CHUNK)))
		var t_hi := mini(int(stats["chunks"]) - 1, int(floor((pos.x + TRUNK_R) / CHUNK)))
		var want_t := int(ci) >= t_lo and int(ci) <= t_hi
		if want_t and not _trunk_bodies.has(ci):
			var holder := Node3D.new()
			for tr in _chunk_trees[ci]:
				var b := StaticBody3D.new()
				b.collision_layer = 1
				var cs2 := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = float(tr[1])
				cyl.height = float(tr[2]) * 2.0
				cs2.shape = cyl
				cs2.position.y = float(tr[2])
				b.add_child(cs2)
				b.position = tr[0]
				holder.add_child(b)
			add_child(holder)
			_trunk_bodies[ci] = holder
		elif not want_t and _trunk_bodies.has(ci):
			(_trunk_bodies[ci] as Node).queue_free()
			_trunk_bodies.erase(ci)


func streamed_terrain_chunks() -> int:
	return _terrain_bodies.size()


func streamed_trunk_chunks() -> int:
	return _trunk_bodies.size()
