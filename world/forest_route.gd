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
const VIS_END := 130.0       # tree chunks beyond this are culled
const PATH_HALF := 3.0       # sand path half width
const FREE_HALF := 5.0       # no trees closer than this to the path centre

var length := 1000.0
var half_w := HALF_W
var grass_per_100m := 0
var clearings: Array = []   ## [x, poikkeama tiestä, säde]: aukiot ilman puita
var stream_all := false   ## maaston törmäys koko matkalle (olennot tarvitsevat lattian myös kaukana pelaajasta)
var seed_v := 7
var trees_per_100m := 390
var stats := {"chunks": 0, "trees": 0}
var player: Node3D = null
## Liitetty kaista (osa ulkoaluetta, ei oma alue): tie lähtee laakson reunasta suoraan (`start_straight` m), alun maasto liukuu laakson reunan korkeuteen
## (`seam`: paikalliset z -> korkeus, `start_blend` m) ja tien päässä on tasainen aukio (`end_flat`: {x, r, blend}), jonka kohdalla tie ei enää mutkittele.
var start_straight := 0.0
var start_blend := 0.0
var seam: Array = []          ## [[z, korkeus], ...] nousevassa z-järjestyksessä (paikalliset koordinaatit)
var end_flat: Dictionary = {}
var road_end := INF           ## tien mutkittelu loppuu tähän x:ään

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
	var ids: Array = [Outdoor.FOREST_TREE]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	for ci in chunks:
		_build_chunk_mesh(ci, mat)
		_build_chunk_trees(ci, rng, ids)
		if grass_per_100m > 0:
			_build_chunk_grass(ci, rng)
	stats["chunks"] = chunks
	set_process(true)


## Centre line of the road: x along the route, z a slow wander.
func path_z(x: float) -> float:
	var xc := minf(x, road_end)
	if start_straight <= 0.0:
		return _path_noise.get_noise_1d(xc) * 40.0
	return (_path_noise.get_noise_1d(xc) - _path_noise.get_noise_1d(0.0)) * 40.0 * smoothstep(0.0, start_straight, xc)


func height_at(x: float, z: float) -> float:
	var dz := absf(z - path_z(x))
	var h := _noise.get_noise_2d(x, z) * 5.0 + minf(dz, 40.0) * 0.03
	if start_blend > 0.0 and x < start_blend:
		h = lerpf(_seam_y(z), h, smoothstep(0.0, start_blend, x))
	if not end_flat.is_empty():
		var c := Vector2(float(end_flat["x"]), path_z(float(end_flat["x"])))
		var hc := _noise.get_noise_2d(c.x, c.y) * 5.0
		var t := smoothstep(float(end_flat["r"]), float(end_flat["r"]) + float(end_flat.get("blend", 12.0)), Vector2(x, z).distance_to(c))
		h = lerpf(hc, h, t)
	return h - 0.4 * (1.0 - smoothstep(0.0, PATH_HALF, dz))   # the road sits slightly lower


func _seam_y(z: float) -> float:
	if seam.is_empty():
		return 0.0
	if z <= float(seam[0][0]):
		return float(seam[0][1])
	for i in seam.size() - 1:
		var a: Array = seam[i]
		var b: Array = seam[i + 1]
		if z <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001))
	return float(seam[seam.size() - 1][1])


## Maailman koordinaatit (kaista voi olla siirretty solmuna; ei kiertoa).
func owns_world(x: float, z: float) -> bool:
	var l := Vector2(x - position.x, z - position.z)
	return l.x >= 0.0 and l.x <= length and absf(l.y - path_z(l.x)) <= half_w


func ground_world(x: float, z: float) -> Variant:
	var g: Variant = ground_at(x - position.x, z - position.z)
	return (g as Vector3) + position if g != null else null


## Paikallinen piste (x tien suunnassa, poikkeama tien keskilinjasta) maailman koordinaatteihin (korkeus mukana).
func road_world(x: float, off: float) -> Vector3:
	return Vector3(x, height_at(x, path_z(x) + off), path_z(x) + off) + position


func normal_world(x: float, z: float) -> Vector3:
	var lx := x - position.x
	var lz := z - position.z
	var e := 0.5
	return Vector3(height_at(lx - e, lz) - height_at(lx + e, lz), 2.0 * e, height_at(lx, lz - e) - height_at(lx, lz + e)).normalized()


## Ground position (x, z) -> Vector3, or null outside the strip.
func ground_at(x: float, z: float) -> Variant:
	if x < 0.0 or x > length or absf(z - path_z(x)) > half_w:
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
	var nx := int(ceil(CHUNK / CELL))
	var step := CHUNK / float(nx)   # tasaväli täyttää palan kokonaan: ei rakoa palojen väliin
	var nz := int(2.0 * half_w / CELL)
	var grass := Color(0.2, 0.3, 0.14)
	var sand := Color(0.46, 0.38, 0.26)
	for ix in nx:
		for iz in nz:
			var xa := x0 + float(ix) * step
			var xb := xa + step
			# rivit seuraavat tietä kummassakin päässä erikseen, joten naapurisolut jakavat täsmälleen samat kärjet
			var off := -half_w + float(iz) * CELL
			var p00 := Vector3(xa, 0.0, path_z(xa) + off)
			var p10 := Vector3(xb, 0.0, path_z(xb) + off)
			var p01 := Vector3(xa, 0.0, path_z(xa) + off + CELL)
			var p11 := Vector3(xb, 0.0, path_z(xb) + off + CELL)
			p00.y = height_at(p00.x, p00.z)
			p10.y = height_at(p10.x, p10.z)
			p01.y = height_at(p01.x, p01.z)
			p11.y = height_at(p11.x, p11.z)
			var dz := absf(off + CELL * 0.5)
			var col := sand.lerp(grass, smoothstep(PATH_HALF - 0.5, PATH_HALF + 1.5, dz))
			for tri in [[p00, p10, p01], [p10, p11, p01]]:   # myötäpäivään ylhäältä katsottuna (Godotin etupinta)
				var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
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
		var z := path_z(x) + rng.randf_range(-half_w, half_w)
		if absf(z - path_z(x)) < FREE_HALF + 1.5 * _noise.get_noise_1d(x * 0.5):
			continue   # the road stays free of trees
		if not end_flat.is_empty() and Vector2(x - float(end_flat["x"]), z - path_z(float(end_flat["x"]))).length() < float(end_flat["r"]) + 4.0:
			continue   # tien pään aukio (kylä) pysyy puuttomana
		if clearings.any(func(c: Array) -> bool: return Vector2(x - float(c[0]), z - (path_z(float(c[0])) + float(c[1]))).length() < float(c[2])):
			continue
		var id: String = ids[rng.randi() % ids.size()]
		var giant := rng.randf() < 0.4 and absf(z - path_z(x)) > 14.0   # jättipuut: rungot kuin salin pylväät, latvukset sulkeutuvat tien yllä (4.12. käyttäjä: "kuin olisi suuressa salissa")
		if giant and list.any(func(t: Array) -> bool: return bool(t[3]) and Vector2(x, z).distance_to(Vector2((t[0] as Vector3).x, (t[0] as Vector3).z)) < 14.0):
			giant = false
		var sz := float(Outdoor.asset_defs()[id]["size"]) * (rng.randf_range(2.2, 3.0) if giant else rng.randf_range(0.7, 1.1))
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sz)
		var y := height_at(x, z)
		if not per.has(id):
			per[id] = []
		(per[id] as Array).append(Transform3D(b, Vector3(x, y + Outdoor._base_offset(Outdoor.MESHY + id + ".glb") * sz - 0.1, z)))
		list.append([Vector3(x, y, z), clampf(sz * 0.035, 0.25, 1.1), minf(sz, 24.0) * 0.5, giant])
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
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D   # runkojen törmäykset seuraavat pelaajaa
	if player != null and is_instance_valid(player):
		stream_around(player.global_position)


## Keeps terrain and trunk collision only near the given position (called every 0.4 s for the player; directly callable in tests).
func stream_around(pos_w: Vector3) -> void:
	var pos := pos_w - position
	var c_lo := maxi(0, int(floor((pos.x - STREAM_R) / CHUNK)))
	var c_hi := mini(int(stats["chunks"]) - 1, int(floor((pos.x + STREAM_R) / CHUNK)))
	for ci in _terrain_meshes:
		var want := stream_all or (int(ci) >= c_lo and int(ci) <= c_hi)
		if want and not _terrain_bodies.has(ci):
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var cs := CollisionShape3D.new()
			cs.shape = (_terrain_meshes[ci] as ArrayMesh).create_trimesh_shape()
			(cs.shape as ConcavePolygonShape3D).backface_collision = true   # kolmioiden kiertosuunnasta riippumatta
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


## Ruoho ja saniaiset paloittain (näkyvät vain läheltä).
func _build_chunk_grass(ci: int, rng: RandomNumberGenerator) -> void:
	var x0 := float(ci) * CHUNK
	var per: Dictionary = {}
	for _i in int(float(grass_per_100m) * CHUNK / 100.0):
		var x := x0 + rng.randf() * CHUNK
		var off := rng.randf_range(PATH_HALF, minf(half_w, 22.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := path_z(x) + off
		if not end_flat.is_empty() and Vector2(x - float(end_flat["x"]), z - path_z(float(end_flat["x"]))).length() < float(end_flat["r"]):
			continue
		var name_v: String = Outdoor.GRASS[rng.randi() % Outdoor.GRASS.size()]
		if not per.has(name_v):
			per[name_v] = []
		(per[name_v] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1)), Vector3(x, height_at(x, z) - 0.03, z)))
	for name_v in per:
		var mesh := Outdoor._mesh_of(Outdoor.NATURE + str(name_v) + ".gltf")
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (per[name_v] as Array).size()
		for i in (per[name_v] as Array).size():
			mm.set_instance_transform(i, (per[name_v] as Array)[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 45.0
		add_child(mmi)


## Näkymättömät reunat kaistan sivuille ja päihin: metsään ei voi eksyä eikä maan reunalta pudota.
func add_edges(open_start := false) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var edge := half_w - 6.0
	var step := 10.0
	var x := 0.0
	while x < length:
		for side in [-1.0, 1.0]:
			var a := Vector3(x, 0.0, path_z(x) + side * edge)
			var b := Vector3(x + step, 0.0, path_z(x + step) + side * edge)
			_wall(body, a, b)
		x += step
	for end_x in ([length - 0.5] if open_start else [0.5, length - 0.5]):
		_wall(body, Vector3(end_x, 0.0, path_z(end_x) - edge), Vector3(end_x, 0.0, path_z(end_x) + edge))


static func _wall(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 30.0, a.distance_to(b) + 0.4)
	cs.shape = box
	var d := b - a
	cs.position = (a + b) * 0.5
	cs.rotation.y = atan2(d.x, d.z)
	body.add_child(cs)


func streamed_terrain_chunks() -> int:
	return _terrain_bodies.size()


func streamed_trunk_chunks() -> int:
	return _trunk_bodies.size()
