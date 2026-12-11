class_name ForestRoute
extends Node3D
## A long forest road (about 1 km) as its own terrain strip: 25 m chunks with a heightfield mesh (path tinted sand), one MultiMesh per tree species per
## chunk (visibility range culls far chunks), and collision streamed around the player (terrain trimesh within STREAM_R, trunk colliders within TRUNK_R).
## Measured in docs/plans/tech/forest_proto.md (about 110-130 fps at ~3900 trees on an integrated GPU). The road winds gently along +x.

const CHUNK := 25.0
const HALF_W := 60.0
const CELL := 2.0
const STREAM_R := 70.0       # terrain collision around the player
const TRUNK_R := 35.0        # trunk colliders around the player
const TERRAIN_VIS_END := 260.0
const VIS_END := 130.0       # tree chunks beyond this are culled
const PATH_HALF := 3.0       # sand path half width
const FREE_HALF := 5.0       # no trees closer than this to the path centre
const EXIT_CLEAR := 3.0
const EXIT_ROOTS := 0.28    # root spread per metre of tree height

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
var start_overlap := 0.0
var ground_material: ShaderMaterial
var seam: Array = []          ## [[z, korkeus], ...] nousevassa z-järjestyksessä (paikalliset koordinaatit)
var end_flat: Dictionary = {}
var road_end := INF           ## tien mutkittelu loppuu tähän x:ään
## Metsän huoneet (docs/plans/world/suunnitelma_metsa_hauska.md): {id, x, off, r, flat?, hall?, path? (oletus true)}. Aukio = puuton, latvuskatossa aukko
## (jättipuut vähintään r + 7 m päässä); sali (hall) = vain isoja jättipuita väljästi; flat = tasoitettu maa (leiri). Jokaiseen johtaa sivupolku tieltä.
var rooms: Array = []
var side_paths: Array = []    ## [[a: Vector2, b: Vector2], ...] paikallisina, laskettu buildissa
var exits: Array = []         ## openworld branches leaving the road: [[x, offset, x, offset], ...]

var _noise := FastNoiseLite.new()
var _path_noise := FastNoiseLite.new()
var _thicket := FastNoiseLite.new()
var _chunk_trees: Dictionary = {}     # chunk index -> Array[[ground, trunk radius, half height, giant, visual transform]]
var _terrain_bodies: Dictionary = {}  # chunk index -> StaticBody3D
var _terrain_visuals: Dictionary[int, MeshInstance3D] = {}
var _vegetation_visuals: Dictionary[int, Node3D] = {}
var _vegetation_layouts: Array[Dictionary] = []
var _terrain_material: Material
var _trunk_bodies: Dictionary = {}    # chunk index -> Node3D holding trunk colliders
var _t := 0.0


func build(p_length: float = 1000.0, p_seed: int = 7) -> void:
	length = p_length
	configure_terrain(p_seed)
	side_paths.clear()
	for rm in rooms:
		if not bool(rm.get("path", true)):
			continue
		var c := room_center(rm)
		var sx := float(rm["x"]) - absf(float(rm["off"])) * 0.45   # polku lähtee tieltä hieman ennen huonetta ja kaartaa sinne vinosti
		side_paths.append([Vector2(sx, path_z(sx)), c])
	for e in exits:
		side_paths.append([Vector2(float(e[0]), path_z(float(e[0])) + float(e[1])), Vector2(float(e[2]), path_z(float(e[2])) + float(e[3]))])
	var chunks := int(ceil(length / CHUNK))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var ids: Array = [Outdoor.FOREST_TREE, "upright_oak"]
	if ground_material != null:
		_terrain_material = ground_material
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1.0
		_terrain_material = mat
	for ci in chunks:
		# Preserve the seed sequence for authored worlds and retain only placement data.
		var layout := _layout_chunk_trees(ci, rng, ids)
		layout["grass"] = _layout_chunk_grass(ci, rng)
		_vegetation_layouts.append(layout)
		if stream_all:
			var surface := _terrain_surface(ci, true)
			_add_ground_collision(ci, surface.commit_to_arrays()[Mesh.ARRAY_VERTEX])
	stats["chunks"] = chunks
	for rm in rooms:   # salin keskelle valoa latvuskaton aukosta (sali on muuten pimeä)
		if bool(rm.get("hall", false)):
			var c := room_center(rm)
			var l := OmniLight3D.new()
			l.light_color = Color(0.85, 0.95, 0.75)
			l.omni_range = float(rm["r"]) * 1.8
			l.light_energy = 1.6
			l.omni_attenuation = 0.6
			l.shadow_enabled = false
			l.position = Vector3(c.x, height_at(c.x, c.y) + 9.0, c.y)
			add_child(l)
	set_process(true)


func configure_terrain(p_seed: int) -> void:
	seed_v = p_seed
	_noise.seed = seed_v
	_noise.frequency = 0.012
	_path_noise.seed = seed_v + 1
	_path_noise.frequency = 0.004
	_thicket.seed = seed_v + 2
	_thicket.frequency = 0.035


## Centre line of the road: x along the route, z a slow wander.
func path_z(x: float) -> float:
	var xc := minf(x, road_end)
	if start_straight <= 0.0:
		return _path_noise.get_noise_1d(xc) * 40.0
	return (_path_noise.get_noise_1d(xc) - _path_noise.get_noise_1d(0.0)) * 40.0 * smoothstep(0.0, start_straight, xc)


func height_at(x: float, z: float) -> float:
	if x < 0.0 and start_overlap > 0.0:
		# Tuck the first row under the existing surface so it covers the gap.
		return _seam_y(z) + x * 0.15
	var dz := absf(z - path_z(x))
	var h := _noise.get_noise_2d(x, z) * 5.0 + minf(dz, 40.0) * 0.03
	if start_blend > 0.0 and x < start_blend:
		h = lerpf(_seam_y(z), h, smoothstep(0.0, start_blend, x))
	if not end_flat.is_empty():
		var c := Vector2(float(end_flat["x"]), path_z(float(end_flat["x"])))
		var hc := _noise.get_noise_2d(c.x, c.y) * 5.0
		var t := smoothstep(float(end_flat["r"]), float(end_flat["r"]) + float(end_flat.get("blend", 12.0)), Vector2(x, z).distance_to(c))
		h = lerpf(hc, h, t)
	for rm in rooms:
		if bool(rm.get("flat", false)):
			var rc := room_center(rm)
			var rh := _noise.get_noise_2d(rc.x, rc.y) * 5.0 + minf(absf(float(rm["off"])), 40.0) * 0.03
			h = lerpf(rh, h, smoothstep(float(rm["r"]), float(rm["r"]) + 8.0, Vector2(x, z).distance_to(rc)))
	var depression := smoothstep(0.0, start_blend, x) if start_blend > 0.0 else 1.0
	return h - 0.4 * (1.0 - smoothstep(0.0, PATH_HALF, dz)) * depression   # the road sits slightly lower


func room_center(rm: Dictionary) -> Vector2:
	var x := float(rm["x"])
	return Vector2(x, path_z(x) + float(rm["off"]))


func room_world(id: String) -> Variant:
	for rm in rooms:
		if str(rm.get("id", "")) == id:
			var c := room_center(rm)
			return Vector3(c.x, height_at(c.x, c.y), c.y) + position
	return null


func side_path_dist(p: Vector2) -> float:
	var best := INF
	for sp in side_paths:
		var a: Vector2 = sp[0]
		var b: Vector2 = sp[1]
		var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	return best


## Distance to the nearest openworld branch (the exits are the last side paths).
func exit_dist(p: Vector2) -> float:
	var best := INF
	for i in range(side_paths.size() - exits.size(), side_paths.size()):
		var a: Vector2 = side_paths[i][0]
		var b: Vector2 = side_paths[i][1]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best


## Missä huoneessa piste on (tyhjä, jos ei missään); marg laajentaa sädettä.
func room_at(p: Vector2, marg := 0.0) -> Dictionary:
	for rm in rooms:
		if p.distance_to(room_center(rm)) < float(rm["r"]) + marg:
			return rm
	return {}


## Tiheikkö: kaistan reunavyö ja kohinan laikut; muualla metsä on avointa jättipuusalia.
func is_thicket(x: float, z: float) -> bool:
	var off := absf(z - path_z(x))
	return off > half_w - 16.0 or (off > FREE_HALF + 6.0 and _thicket.get_noise_2d(x, z) > 0.32)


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
	return _terrain_normal(x - position.x, z - position.z)


func _terrain_normal(x: float, z: float) -> Vector3:
	const OFFSET := 0.5
	return Vector3(
		height_at(x - OFFSET, z) - height_at(x + OFFSET, z),
		2.0 * OFFSET,
		height_at(x, z - OFFSET) - height_at(x, z + OFFSET)).normalized()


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


func _terrain_surface(ci: int, collision_only := false) -> SurfaceTool:
	var x0 := float(ci) * CHUNK
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := ceili(CHUNK / CELL)
	var step := CHUNK / float(nx)
	var nz := int(2.0 * half_w / CELL)
	if ci == 0 and start_overlap > 0.0:
		append_terrain_row(surface, -start_overlap, 0.0, -half_w, nz, true, collision_only)
	for ix in nx:
		var xa := x0 + float(ix) * step
		append_terrain_row(surface, xa, xa + step, -half_w, nz, true, collision_only)
	return surface


func _show_terrain(ci: int) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = _terrain_surface(ci).commit()
	visual.material_override = _terrain_material
	if ground_material != null:
		visual.set_instance_shader_parameter("heightfield_path", true)
	visual.visibility_range_end = TERRAIN_VIS_END
	add_child(visual)
	_terrain_visuals[ci] = visual


func _add_ground_collision(ci: int, faces: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	_terrain_bodies[ci] = body


## Add one row of terrain cells. The strip offsets its rows to follow the road;
## a grid passes fixed world-aligned offsets and samples the same continuous height.
func append_terrain_row(st: SurfaceTool, xa: float, xb: float, first_z: float, cells: int, follow_road: bool, collision_only := false) -> void:
	var za := path_z(xa) if follow_road else 0.0
	var zb := path_z(xb) if follow_road else 0.0
	var mid_x := (xa + xb) * 0.5
	var mid_path := path_z(mid_x)
	var grass := Color(0.2, 0.3, 0.14)
	var sand := Color(0.46, 0.38, 0.26)
	var styled_path := follow_road and ground_material != null and not collision_only
	for iz in cells:
		var off := first_z + float(iz) * CELL
		var p00 := Vector3(xa, 0.0, za + off)
		var p10 := Vector3(xb, 0.0, zb + off)
		var p01 := Vector3(xa, 0.0, za + off + CELL)
		var p11 := Vector3(xb, 0.0, zb + off + CELL)
		p00.y = height_at(p00.x, p00.z)
		p10.y = height_at(p10.x, p10.z)
		p01.y = height_at(p01.x, p01.z)
		p11.y = height_at(p11.x, p11.z)
		var col := grass
		if not styled_path and not collision_only:
			var mid_z := off + CELL * 0.5 + (mid_path if follow_road else 0.0)
			var dz := absf(mid_z - mid_path)
			col = sand.lerp(grass, smoothstep(PATH_HALF - 0.5, PATH_HALF + 1.5, dz))
			var mid := Vector2(mid_x, mid_z)
			if not side_paths.is_empty():
				col = sand.lerp(col, smoothstep(0.9, 2.2, side_path_dist(mid)))
			var rm := room_at(mid)
			if not rm.is_empty() and not bool(rm.get("hall", false)):
				col = col.lerp(Color(0.3, 0.4, 0.18), 1.0 - smoothstep(float(rm["r"]) * 0.6, float(rm["r"]), mid.distance_to(room_center(rm))))
		var points := [p00, p10, p01, p11]
		var terrain_normals: Array[Vector3] = []
		var road_uvs: Array[Vector2] = []
		if styled_path:
			for v: Vector3 in points:
				var zc := za if v.x < mid_x else zb
				road_uvs.append(Vector2(v.z - zc, minf(side_path_dist(Vector2(v.x, v.z)), 1000.0)))
				terrain_normals.append(_terrain_normal(v.x, v.z))
		for tri in [[0, 1, 2], [1, 3, 2]]:
			if not styled_path and not collision_only:
				st.set_normal((points[tri[2]] - points[tri[0]]).cross(points[tri[1]] - points[tri[0]]).normalized())
				st.set_color(col)
			for i in tri:
				if styled_path:
					st.set_uv(road_uvs[i])
					st.set_normal(terrain_normals[i])
				st.add_vertex(points[i])


var _bush_mesh: Mesh = null


func _layout_chunk_trees(ci: int, rng: RandomNumberGenerator, ids: Array) -> Dictionary:
	var x0 := float(ci) * CHUNK
	var per: Dictionary = {}
	var list: Array = []
	var bushes: Array = []
	var count := int(float(trees_per_100m) * CHUNK / 100.0) * 2
	for _i in count:
		var x := x0 + rng.randf() * CHUNK
		var z := path_z(x) + rng.randf_range(-half_w, half_w)
		var p2 := Vector2(x, z)
		var off := absf(z - path_z(x))
		if off < FREE_HALF + 1.5 * _noise.get_noise_1d(x * 0.5):
			continue   # the road stays free of trees
		if not end_flat.is_empty() and Vector2(x - float(end_flat["x"]), z - path_z(float(end_flat["x"]))).length() < float(end_flat["r"]) + 4.0:
			continue   # tien pään aukio (kylä) pysyy puuttomana
		if clearings.any(func(c: Array) -> bool: return Vector2(x - float(c[0]), z - (path_z(float(c[0])) + float(c[1]))).length() < float(c[2])):
			continue
		if not side_paths.is_empty() and side_path_dist(p2) < 3.2:
			continue   # sivupolut pysyvät auki
		var rm := room_at(p2, 7.0)
		var in_hall := not rm.is_empty() and bool(rm.get("hall", false))
		if not rm.is_empty() and not in_hall:
			continue   # aukio ja sen latvusaukko
		if in_hall and p2.distance_to(room_center(rm)) < float(rm["r"]) * 0.6:
			continue   # salin keskusta avoin taivaalle: valo putoaa keskelle, jättipuut kehänä ympärillä
		var thick := not in_hall and is_thicket(x, z)
		var giant := in_hall or (not thick and off > 14.0)
		var gap := 16.0 if in_hall else 12.0
		if giant and list.any(func(t: Array) -> bool: return bool(t[3]) and p2.distance_to(Vector2((t[0] as Vector3).x, (t[0] as Vector3).z)) < gap):
			giant = false
		if not giant and not thick:
			continue   # salissa ei pieniä puita: pylväiden välissä kävelee vapaasti
		if not giant and list.any(func(t: Array) -> bool: return p2.distance_to(Vector2((t[0] as Vector3).x, (t[0] as Vector3).z)) < 3.0):
			continue
		var id: String = ids[rng.randi() % ids.size()]
		var sz := float(Outdoor.asset_defs()[id]["size"]) * (rng.randf_range(3.0, 3.5) if in_hall else rng.randf_range(2.2, 3.0) if giant else rng.randf_range(0.55, 0.9))
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sz)
		if exit_dist(p2) < EXIT_CLEAR + sz * EXIT_ROOTS:
			continue   # openworld branches: even a giant's roots stay off them
		var ground := Vector3(x, height_at(x, z), z)
		var foot := Outdoor.tree_foot(id, sz, ground, func(hx: float, hz: float) -> Variant: return height_at(hx, hz))
		var visual := Transform3D(b, Vector3(x, foot + Outdoor._base_offset(Outdoor.MESHY + id + ".glb") * sz, z))
		if not per.has(id):
			per[id] = []
		(per[id] as Array).append(visual)
		list.append([ground, Outdoor.trunk_radius(id, sz), minf(sz, 24.0) * 0.5, giant, visual])
		stats["trees"] += 1
		if thick:   # tiheikön pensaskerros: rungot katoavat pensaisiin, tiheikkö on näkyvä seinä
			for _k in 2:
				var q := p2 + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, 2.4)
				if absf(q.y - path_z(q.x)) < FREE_HALF + 1.0 or (not side_paths.is_empty() and side_path_dist(q) < 2.5):
					continue
				var bs := rng.randf_range(1.6, 2.4)
				var bb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bs, bs * rng.randf_range(0.7, 1.0), bs))
				bushes.append(Transform3D(bb, Vector3(q.x, height_at(q.x, q.y) - 0.35 * bs, q.y)))
	_chunk_trees[ci] = list
	return {"trees": per, "bushes": bushes}


func _show_vegetation(ci: int) -> void:
	var layout := _vegetation_layouts[ci]
	var holder := Node3D.new()
	for id in layout["trees"]:
		var mesh := Outdoor._mesh_of(Outdoor.MESHY + str(id) + ".glb")
		if mesh != null:
			holder.add_child(vegetation_batch(mesh, layout["trees"][id], VIS_END, true))
	if not layout["bushes"].is_empty():
		if _bush_mesh == null:
			_bush_mesh = Outdoor._green_leaves(Outdoor._mesh_of(Outdoor.NATURE + "Bush_Common.gltf"))
		holder.add_child(vegetation_batch(_bush_mesh, layout["bushes"], 70.0, false))
	for id in layout["grass"]:
		var mesh := Outdoor._mesh_of(Outdoor.NATURE + str(id) + ".gltf")
		if mesh != null:
			holder.add_child(vegetation_batch(mesh, layout["grass"][id], 45.0, false))
	add_child(holder)
	_vegetation_visuals[ci] = holder


static func vegetation_batch(mesh: Mesh, xforms: Array, vis_end: float, shadows: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_end = vis_end
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.4:
		return
	_t = 0.0
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D   # runkojen törmäykset seuraavat pelaajaa
	if player != null and is_instance_valid(player):
		stream_around(player.global_position)


## Updates the resident windows. The extra chunk beyond the render cutoff
## allows time to stream in, and a second chunk prevents boundary thrashing.
func stream_around(pos_w: Vector3) -> void:
	var pos := to_local(pos_w)
	for ci in int(stats["chunks"]):
		var distance := maxf(maxf(ci * CHUNK - pos.x, pos.x - (ci + 1) * CHUNK), 0.0)
		if distance <= TERRAIN_VIS_END + CHUNK and not _terrain_visuals.has(ci):
			_show_terrain(ci)
		elif distance > TERRAIN_VIS_END + 2.0 * CHUNK:
			_drop_chunk(_terrain_visuals, ci)
		if distance <= VIS_END + CHUNK and not _vegetation_visuals.has(ci):
			_show_vegetation(ci)
		elif distance > VIS_END + 2.0 * CHUNK:
			_drop_chunk(_vegetation_visuals, ci)
		if not stream_all:
			if distance <= STREAM_R and not _terrain_bodies.has(ci):
				_add_ground_collision(ci, _terrain_visuals[ci].mesh.get_faces())
			elif distance > STREAM_R:
				_drop_chunk(_terrain_bodies, ci)
		var want_t := distance <= TRUNK_R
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
		elif not want_t:
			_drop_chunk(_trunk_bodies, ci)


func _drop_chunk(chunks: Dictionary, ci: int) -> void:
	var chunk := chunks.get(ci) as Node
	if chunk != null:
		remove_child(chunk)
		chunk.queue_free()
		chunks.erase(ci)


## Ruoho ja saniaiset paloittain (näkyvät vain läheltä).
func _layout_chunk_grass(ci: int, rng: RandomNumberGenerator) -> Dictionary:
	var x0 := float(ci) * CHUNK
	var per: Dictionary = {}
	for _i in int(float(grass_per_100m) * CHUNK / 100.0):
		var x := x0 + rng.randf() * CHUNK
		var off := rng.randf_range(PATH_HALF, minf(half_w, 22.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := path_z(x) + off
		if not end_flat.is_empty() and Vector2(x - float(end_flat["x"]), z - path_z(float(end_flat["x"]))).length() < float(end_flat["r"]):
			continue
		if not side_paths.is_empty() and side_path_dist(Vector2(x, z)) < 1.8:
			continue
		var name_v: String = Outdoor.GRASS[rng.randi() % Outdoor.GRASS.size()]
		if not per.has(name_v):
			per[name_v] = []
		var yaw := rng.randf() * TAU
		var scale_v := rng.randf_range(0.6, 1.0)
		var ground := Vector3(x, height_at(x, z), z)
		(per[name_v] as Array).append(Outdoor.grass_transform(name_v, ground, scale_v, yaw))
	return per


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

