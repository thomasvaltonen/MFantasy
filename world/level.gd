extends Node3D
## Kerros: generoidaan CaveGenillä seedistä, rakennetaan seinät, valot, sisustus ja viholliset.

var gen: CaveGen
var _torches: Array[OmniLight3D] = []
var _stone: StandardMaterial3D
var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _claimed_mat: StandardMaterial3D
var _player: Player
var _respawn_t := 0.0
var _wall_h := 4.6
var _torch_spots: Array[Vector3] = []
var _lights := false
var _env: Environment
var _base_ambient := 0.45
var torch_views: Array = []  # {pos, dir} debug-kuvia varten
var _room_enemies: Array = []


var info: Dictionary  # {zone, floor, boss, depth}
var zone: Dictionary
var theme: Dictionary
var is_boss_floor := false
var exit_stairs: ExitStairs
var boss: Enemy
var _tint := Color.WHITE
var _walls_root: Node3D
var _boss_arena: Vector3 = Vector3.ZERO
var _boss_arena_r := 0.0
var secret_claims: Array = []  # {center: Vector3, claimed: bool}
var exit_room := -1


func _ready() -> void:
	Fx.reset()
	GameState.begin_level()
	info = DataDB.zone_info(GameState.depth)
	zone = DataDB.zones["zones"][info["zone"]]
	theme = zone["theme"]
	is_boss_floor = bool(info["boss"])
	var tn: Array = theme["tint"]
	_tint = Color(tn[0], tn[1], tn[2])
	_wall_h = float(DataDB.balance["world"]["wall_height"])
	_lights = bool(DataDB.balance["world"].get("lights", false))
	_base_ambient = float(DataDB.balance["world"].get("base_ambient", 0.45))
	var wcfg: Dictionary = (DataDB.balance["world"] as Dictionary).duplicate()
	wcfg["secrets"] = 0 if is_boss_floor else int(DataDB.zones["secret"]["rooms_per_floor"])
	gen = CaveGen.new()
	if is_boss_floor:
		gen.generate_arena(GameState.floor_seed(), wcfg)
	else:
		gen.generate(GameState.floor_seed(), wcfg)
	_make_materials()
	_build_environment()
	_build_geometry()
	_build_lava()
	_dress_rooms()
	_scatter_items()
	_build_wall_torches()
	_build_secrets()
	_place_exit()
	_build_navigation()
	_spawn_actors()
	Events.player_died.connect(_on_player_died, CONNECT_ONE_SHOT)
	Events.enemy_killed.connect(_on_enemy_killed)


func start_position() -> Vector3:
	return gen.room_center_world(0) + Vector3(0, 0.05, 0)


func room_center(i: int) -> Vector3:
	return gen.room_center_world(i)


# --- Materiaalit ja ympäristö -----------------------------------------------

func _make_materials() -> void:
	_stone = _tex_mat("res://assets/textures/Dirt_darkE.png", "res://assets/textures/Dirt_dark_nor3.png", Color(0.55, 0.52, 0.5), true)
	_floor_mat = _tex_mat("res://assets/textures/Dirt_darkE.png", "res://assets/textures/Dirt_dark_nor3.png", Color(0.95, 0.9, 0.86), true)
	_wall_mat = _tex_mat("res://assets/textures/Dirt_darkE.png", "res://assets/textures/Dirt_dark_nor3.png", Color(0.95, 0.9, 0.86), false)
	_claimed_mat = _tex_mat("res://assets/textures/ClaimedE.png", "res://assets/textures/Claimed_nor2.png", Color(0.42, 0.4, 0.4), false)


## Laattatekstuurit. world_space: tasainen tiheys suurille pinnoille (lattia, katto); muuten mallin oma UV.
func _tex_mat(albedo: String, normal: String, tint: Color, world_space: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint * _tint
	m.albedo_texture = load(albedo)
	m.normal_enabled = true
	m.normal_texture = load(normal)
	m.roughness = 0.95
	m.normal_scale = 0.6
	if world_space:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / Tileset.TILE
	return m


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var ac: Array = theme["ambient_color"]
	env.ambient_light_color = Color(ac[0], ac[1], ac[2])
	env.ambient_light_energy = _base_ambient
	_env = env
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sat := float(DataDB.balance["world"].get("saturation", 1.0))
	if not is_equal_approx(sat, 1.0):
		env.adjustment_enabled = true
		env.adjustment_saturation = sat
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.fog_enabled = true
	var fg: Array = theme["fog"]
	env.fog_light_color = Color(fg[0], fg[1], fg[2])
	env.fog_density = 0.02
	# Kuvanlaatu: ruudun tilan varjostus, epäsuora valo ja kevyt tilavuussumu (säädettävissä balance.json:ssa)
	var gfx: Dictionary = DataDB.balance["world"].get("graphics", {})
	if gfx.get("ssao", true):
		env.ssao_enabled = true
		env.ssao_radius = float(gfx.get("ssao_radius", 1.6))
		env.ssao_intensity = float(gfx.get("ssao_intensity", 2.2))
		env.ssao_power = 1.6
		env.ssao_detail = 0.6
	if gfx.get("ssil", true):
		env.ssil_enabled = true
		env.ssil_intensity = float(gfx.get("ssil_intensity", 1.0))
	if gfx.get("volumetric_fog", true):
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = float(gfx.get("vol_density", 0.018))
		env.volumetric_fog_albedo = Color(fg[0], fg[1], fg[2]).lightened(0.15)
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_length = 40.0
		env.volumetric_fog_emission_energy = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = float(gfx.get("contrast", 1.1))
	env.adjustment_saturation = sat
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


# --- Geometria --------------------------------------------------------------

func _box(pos: Vector3, size: Vector3, mat: Material, collide: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
	add_child(body)
	return body


func _build_geometry() -> void:
	var span := Vector3(gen.w * gen.cell, 1.0, gen.h * gen.cell)
	_box(Vector3(0, -0.53, 0), span, _floor_mat)  # pinta y = -0.03: ei samassa tasossa laattojen pohjien kanssa
	_build_ceiling(span)
	_build_walls()
	_build_claimed_floor()


# --- Luolakatto --------------------------------------------------------------

var _ceil_noise := FastNoiseLite.new()
var _ceil_noise2 := FastNoiseLite.new()


## Etäisyys seinään (ruutuina) pisteessä: lattialla >= 1, seinässä 0. Bilineaarinen, joten korkeus on sileä.
func _wall_dist_at(x: float, z: float) -> float:
	var fx := x / gen.cell + gen.w * 0.5 - 0.5
	var fz := z / gen.cell + gen.h * 0.5 - 0.5
	var x0 := clampi(int(floor(fx)), 0, gen.w - 1)
	var z0 := clampi(int(floor(fz)), 0, gen.h - 1)
	var x1 := mini(x0 + 1, gen.w - 1)
	var z1 := mini(z0 + 1, gen.h - 1)
	var tx := clampf(fx - x0, 0.0, 1.0)
	var tz := clampf(fz - z0, 0.0, 1.0)
	var d00 := maxf(0.0, float(gen.wall_dist[gen.idx(x0, z0)]))
	var d10 := maxf(0.0, float(gen.wall_dist[gen.idx(x1, z0)]))
	var d01 := maxf(0.0, float(gen.wall_dist[gen.idx(x0, z1)]))
	var d11 := maxf(0.0, float(gen.wall_dist[gen.idx(x1, z1)]))
	return lerpf(lerpf(d00, d10, tx), lerpf(d01, d11, tx), tz)


## Katon korkeus (y): seinillä laattojen yläpinnan alla, keskellä holvimaisesti korkeammalla, epätasaisesti.
func ceiling_height(x: float, z: float) -> float:
	var base := _wall_h - 0.1
	var d := _wall_dist_at(x, z)
	var t := clampf((d - 0.4) / 3.2, 0.0, 1.0)
	var s := t * t * (3.0 - 2.0 * t)
	var n := _ceil_noise.get_noise_2d(x, z)
	var n2 := _ceil_noise2.get_noise_2d(x, z)
	return base + s * (2.2 + n * 1.3) + t * n2 * 0.45


func _build_ceiling(span: Vector3) -> void:
	_ceil_noise.seed = GameState.floor_seed() + 5
	_ceil_noise.frequency = 0.09
	_ceil_noise2.seed = GameState.floor_seed() + 6
	_ceil_noise2.frequency = 0.45
	# Näkymätön törmäys kameralle korkealla (kamera ei karkaa katon yli)
	var body := StaticBody3D.new()
	body.name = "Ceiling"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(span.x, 1.0, span.z)
	cs.shape = bs
	cs.position = Vector3(0, 9.2, 0)
	body.add_child(cs)
	add_child(body)

	var step := gen.cell * 0.5
	var nx := int(span.x / step)
	var nz := int(span.z / step)
	var ox := -span.x * 0.5
	var oz := -span.z * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads := 0
	for iz in nz:
		for ix in nx:
			var cx := ox + (ix + 0.5) * step
			var cz := oz + (iz + 0.5) * step
			var cell := gen.to_cell(Vector3(cx, 0, cz))
			# Vain lattian yllä ja seinäkehän (2 ruutua) päällä
			if not gen.is_floor(cell.x, cell.y) and not gen.is_near_wall_cell(cell.x, cell.y, 2):
				continue
			var x0 := ox + ix * step
			var z0 := oz + iz * step
			var a := Vector3(x0, ceiling_height(x0, z0), z0)
			var b := Vector3(x0 + step, ceiling_height(x0 + step, z0), z0)
			var c := Vector3(x0 + step, ceiling_height(x0 + step, z0 + step), z0 + step)
			var d := Vector3(x0, ceiling_height(x0, z0 + step), z0 + step)
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(c)
			quads += 1
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "CeilingMesh"
	mi.mesh = st.commit()
	var mat := _tex_mat("res://assets/textures/Dirt_darkE.png", "res://assets/textures/Dirt_dark_nor3.png", Color(0.7, 0.66, 0.62), true)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	body.add_child(mi)
	_build_stalactites(body)


## Riippuvia kivikärkiä katosta: kartiot, joiden kanta on katossa. Määrä ja koko vaihtelevat, ei törmäystä.
func _build_stalactites(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.floor_seed() + 11
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for y in range(2, gen.h - 2):
		for x in range(2, gen.w - 2):
			if not gen.is_floor(x, y) or gen.dist_to_wall(x, y) < 1:
				continue
			var n := 1 if rng.randf() < 0.55 else 0
			if gen.dist_to_wall(x, y) >= 3 and rng.randf() < 0.25:
				n += 1
			for _k in n:
				var p := gen.to_world(Vector2i(x, y)) + Vector3(rng.randf_range(-1.1, 1.1), 0, rng.randf_range(-1.1, 1.1))
				var h := ceiling_height(p.x, p.z)
				var len := rng.randf_range(0.5, 1.7)
				var rad := rng.randf_range(0.12, 0.32)
				# kärki osoittaa alas: kartion tippu (top_radius = 0) on alhaalla -> käännetään 180 astetta
				var basis := Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(rad, len, rad))
				xfs.append(Transform3D(basis, Vector3(p.x, h - len * 0.5 + 0.05, p.z)))
				var shade := rng.randf_range(0.65, 1.0)
				cols.append(Color(shade, shade * 0.95, shade * 0.9))
	if xfs.is_empty():
		return
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 7
	cone.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cone
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Stalactites"
	mmi.multimesh = mm
	mmi.material_override = _wall_mat
	parent.add_child(mmi)


func _is_wall(x: int, y: int) -> bool:
	return not gen.is_floor(x, y)


## Seinät: Dirt-laatat valitaan naapurimaskin mukaan. Vain lattian viereiset (8-naapurusto) ruudut saavat laatan.
func _build_walls() -> void:
	_walls_root = Node3D.new()
	_walls_root.name = "Walls"
	add_child(_walls_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.floor_seed() + 99
	var yscale := _wall_h / Tileset.TILE_HEIGHT
	var groups := {}  # "maski|variantti" -> {mesh, transforms}
	var cells: Array[Vector2i] = []
	for y in gen.h:
		for x in gen.w:
			if gen.is_floor(x, y):
				continue
			var near := false
			for d in Tileset.DIRS:
				if gen.is_floor(x + d.x, y + d.y):
					near = true
					break
			if not near:
				continue
			cells.append(Vector2i(x, y))
			var mask := Tileset.mask_for(x, y, _is_wall)
			var pick := rng.randi() % 4
			var mesh := Tileset.wall_mesh(mask, pick)
			var key := "%s|%d" % [mask, mesh.get_instance_id()]
			if not groups.has(key):
				groups[key] = {"mesh": mesh, "xf": []}
			var xf := Transform3D(Basis.from_scale(Vector3(1.0, yscale, 1.0)), gen.to_world(Vector2i(x, y)))
			groups[key]["xf"].append(xf)
	for key in groups:
		var g: Dictionary = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g["mesh"]
		mm.instance_count = g["xf"].size()
		for i in g["xf"].size():
			mm.set_instance_transform(i, g["xf"][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _wall_mat
		_walls_root.add_child(mmi)
	_build_wall_backing(cells)
	_build_wall_collision(cells)


## Kiinteä tausta seinäruuduille: laatat ovat kalliopilareita, joiden välistä muuten näkee läpi.
## Lohko täyttää ruudun, mutta on vedetty sisään lattian puolelta, jotta pilarit näkyvät sen edessä.
func _build_wall_backing(cells: Array[Vector2i]) -> void:
	var inset := 1.2
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.floor_seed() + 7
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	mm.mesh = bm
	mm.instance_count = cells.size()
	var mat := _tex_mat("res://assets/textures/Dirt_darkE.png", "res://assets/textures/Dirt_dark_nor3.png", Color(0.7, 0.66, 0.62), true)
	mat.vertex_color_use_as_albedo = true
	var h := _wall_h + 0.3
	for i in cells.size():
		var c := cells[i]
		var x0 := -gen.cell * 0.5
		var x1 := gen.cell * 0.5
		var z0 := -gen.cell * 0.5
		var z1 := gen.cell * 0.5
		if gen.is_floor(c.x - 1, c.y):
			x0 += inset
		if gen.is_floor(c.x + 1, c.y):
			x1 -= inset
		if gen.is_floor(c.x, c.y - 1):
			z0 += inset
		if gen.is_floor(c.x, c.y + 1):
			z1 -= inset
		var size := Vector3(x1 - x0, h, z1 - z0)
		var center := gen.to_world(c) + Vector3((x0 + x1) * 0.5, h * 0.5 - 0.3, (z0 + z1) * 0.5)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(size), center))
		var shade := rng.randf_range(0.75, 1.0)
		mm.set_instance_color(i, Color(shade, shade, shade))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	_walls_root.add_child(mmi)


## Törmäys ruutu kerrallaan: lattian puolelta vedetty sisään, jotta se vastaa näkyvää kalliopintaa (0-0,7 m ruudun reunasta).
func _build_wall_collision(cells: Array[Vector2i]) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	_walls_root.add_child(body)
	var inset := 0.3
	var h := _wall_h + 1.0
	for c in cells:
		var x0 := -gen.cell * 0.5
		var x1 := gen.cell * 0.5
		var z0 := -gen.cell * 0.5
		var z1 := gen.cell * 0.5
		if gen.is_floor(c.x - 1, c.y):
			x0 += inset
		if gen.is_floor(c.x + 1, c.y):
			x1 -= inset
		if gen.is_floor(c.x, c.y - 1):
			z0 += inset
		if gen.is_floor(c.x, c.y + 1):
			z1 -= inset
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(x1 - x0, h, z1 - z0)
		cs.shape = bs
		cs.position = gen.to_world(c) + Vector3((x0 + x1) * 0.5, h * 0.5 - 0.5, (z0 + z1) * 0.5)
		body.add_child(cs)


## Viimeisen huoneen lattia "Claimed"-laatoilla (erottuu muista huoneista).
func _build_claimed_floor() -> void:
	var last := gen.rooms.size() - 1
	var c: Vector2i = gen.rooms[last]["center"]
	var r: float = gen.rooms[last]["radius"]
	var xfs: Array[Transform3D] = []
	for y in range(c.y - int(r) - 3, c.y + int(r) + 4):
		for x in range(c.x - int(r) - 3, c.x + int(r) + 4):
			if gen.is_floor(x, y) and Vector2(x - c.x, y - c.y).length() <= r * 0.95:
				xfs.append(Transform3D(Basis.IDENTITY, gen.to_world(Vector2i(x, y)) + Vector3(0, 0.02, 0)))
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Tileset.floor_mesh("Claimed")
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _claimed_mat
	add_child(mmi)


# --- Laava ------------------------------------------------------------------

var lava_cells: Array[Vector2i] = []
var lava_room := -1
var _lava_light: OmniLight3D
var _lava_energy := 7.0


## Laavalammikko lähimpään huoneeseen aloituspisteestä: ainoa valonlähde pimeässä.
func _build_lava() -> void:
	var cfg: Dictionary = DataDB.balance["world"]["lava"]
	if is_boss_floor or not (bool(theme["lava"]) or bool(cfg.get("enabled", false))):
		return
	var n := gen.rooms.size()
	var limit := n - 1 if n >= 4 else n  # patsashuone (viimeinen) ei ole laavahuone
	var best := -1
	var best_d := INF
	for i in range(1, limit):
		var d := room_center(i).distance_to(room_center(0))
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return
	lava_room = best
	var c: Vector2i = gen.rooms[best]["center"]
	var radius := float(cfg["radius_cells"])
	for y in range(c.y - 5, c.y + 6):
		for x in range(c.x - 5, c.x + 6):
			var wobble := sin(x * 1.7 + y * 0.9) * 0.35
			if Vector2(x - c.x, y - c.y).length() < radius + wobble and gen.is_floor(x, y) and gen.dist_to_wall(x, y) >= 2:
				lava_cells.append(Vector2i(x, y))
	if lava_cells.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/Lava5B6.png")
	mat.emission_enabled = true
	mat.emission_texture = load("res://assets/textures/Lava5B_emit2.png")
	mat.emission_energy_multiplier = float(cfg["emission"])
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/Lava_nor.png")
	mat.roughness = 0.6
	var pm := PlaneMesh.new()
	pm.size = Vector2(gen.cell, gen.cell)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pm
	mm.instance_count = lava_cells.size()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var sum := Vector3.ZERO
	for i in lava_cells.size():
		var p := gen.to_world(lava_cells[i])
		sum += p
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.04, 0)))
		_reserve(p, gen.cell * 0.5)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(gen.cell, 1.4, gen.cell)
		cs.shape = bs
		cs.position = p + Vector3(0, 0.7, 0)
		body.add_child(cs)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	var center := sum / lava_cells.size()
	_lava_energy = float(cfg["light_energy"])
	_lava_light = OmniLight3D.new()
	_lava_light.light_color = Color(1.0, 0.45, 0.14)
	_lava_light.light_energy = _lava_energy
	_lava_light.omni_range = float(cfg["light_range"])
	_lava_light.omni_attenuation = 1.1
	_lava_light.shadow_enabled = false  # valo näkyy seinien pinnoilla myös huoneen ulkopuolella: suunta-vihje pimeässä
	_lava_light.position = center + Vector3(0, 1.4, 0)
	add_child(_lava_light)


# --- Sisustus ---------------------------------------------------------------

## Varatut paikat: rekvisiitat, patsaat, pelaajan aloituspiste ja viholliset eivät saa mennä päällekkäin.
var _occupied: Array = []  # {pos: Vector3, r: float}


func _is_free(p: Vector3, r: float) -> bool:
	for o in _occupied:
		var d := Vector2(o["pos"].x - p.x, o["pos"].z - p.z).length()
		if d < float(o["r"]) + r:
			return false
	return true


func _reserve(p: Vector3, r: float) -> void:
	_occupied.append({"pos": p, "r": r})


func _random_floor(center: Vector2i, radius: float, min_wall: int, ring_min: float = 0.0) -> Variant:
	for _try in 60:
		var a := GameState.rng.randf() * TAU
		var d := radius * sqrt(GameState.rng.randf())
		if d < ring_min:
			continue
		var c := center + Vector2i(int(cos(a) * d), int(sin(a) * d))
		if gen.is_floor(c.x, c.y) and gen.dist_to_wall(c.x, c.y) >= min_wall:
			return c
	return null


## Satunnainen lattiapiste (maailmankoordinaatti), jossa on tilaa säteelle r eikä se osu varattuihin paikkoihin.
func _free_floor_pos(center: Vector2i, radius: float, min_wall: int, r: float, ring_min: float = 0.0) -> Variant:
	for _try in 40:
		var c: Variant = _random_floor(center, radius, min_wall, ring_min)
		if c == null:
			continue
		var p := gen.to_world(c)
		if _is_free(p, r + 0.3):
			return p
	return null


func _prop_radius(p: Node3D) -> float:
	var size: Vector3 = p.get_meta("size")
	return maxf(size.x, size.z) * 0.5 * 0.85


## Asettaa rekvisiitan satunnaiseen vapaaseen paikkaan huoneessa. Isot rekvisiitat pysyvät kauempana seinistä.
func _scatter(prop_name: String, center: Vector2i, radius: float, extra_scale: float = 1.0, collide: bool = true, ring_min: float = 0.0, near_wall: bool = false) -> Node3D:
	if not Props.exists(prop_name):
		return null
	var p := Props.make(prop_name, extra_scale)
	var r := _prop_radius(p)
	var min_wall := 1 if (near_wall or r <= 0.45) else 2
	var pos: Variant = _free_floor_pos(center, radius, min_wall, r, ring_min)
	if pos == null:
		p.free()
		return null
	return _put(p, pos, r, collide, GameState.rng.randf() * TAU)


func _put(p: Node3D, pos: Vector3, r: float, collide: bool, yaw: float) -> Node3D:
	p.position = pos + Vector3(0, -0.03, 0)  # lattian pinta on y = -0.03
	p.rotation.y = yaw
	add_child(p)
	if collide:
		Props.add_box_collider(p)
	_reserve(pos, r)
	return p


func _dress_rooms() -> void:
	var props: Dictionary = DataDB.balance["world"]["props"]
	var last := gen.rooms.size() - 1
	_reserve(start_position(), 1.6)  # pelaajan aloituspiste pidetään vapaana
	_pick_exit_room()
	if theme["setpiece"] == "statues" and int(info["floor"]) == 0 and not is_boss_floor:
		_build_statue_room(exit_room)
	var chest_room := -1
	var ccfg: Dictionary = props["chest"]
	if not is_boss_floor and GameState.rng.randf() < float(ccfg["chance_per_floor"]) and gen.rooms.size() > 2:
		chest_room = GameState.rng.randi_range(1, gen.rooms.size() - 1)
	for i in gen.rooms.size():
		var c: Vector2i = gen.rooms[i]["center"]
		var r: float = gen.rooms[i]["radius"]
		if _lights:
			_place_fire_prop(i, c, r)
		if i == 0 or i == exit_room:
			continue  # aloitushuone ja patsashuone jäävät puhtaiksi
		# Enimmäkseen pelkkää kiveä: korkeintaan muutama järkäle ja satunnaisia luita
		for _k in int(props["boulders_per_room"]):
			_scatter("JunkStone", c, r * 0.8, GameState.rng.randf_range(0.5, 0.9), true, r * 0.35)
		if GameState.rng.randf() < float(props["bones_chance"]):
			_dress_small(c, r, 1)
		if i == chest_room and i != lava_room:
			_place_chest(c, r)
		# Valinnaiset (pois päältä oletuksena): varasto ja pylväät
		if int(props["columns"]) > 0 and r >= 3.4:
			for _k in int(props["columns"]):
				_scatter("DungeonColumn", c, r * 0.7, 1.6, true, r * 0.25)
		for _k in int(props["storage"]):
			_scatter(["Barrel", "Box"][GameState.rng.randi() % 2], c, r * 0.9, 1.0, true, r * 0.55, true)


## Luut ja kallot lattialle (ei törmäystä).
func _dress_small(c: Vector2i, r: float, count: int) -> void:
	for _k in count:
		_scatter(["Skull", "Bone", "Bone", "JunkRock", "JunkRock2"][GameState.rng.randi() % 5], c, r * 0.85, 1.0, false, 0.0, true)


## Viimeisessä huoneessa patsaat takaseinällä, kasvot sisäänkäyntiä (edellistä huonetta) kohti.
func _build_statue_room(last: int) -> void:
	if last < 1 or is_boss_floor:
		return
	var c: Vector2i = gen.rooms[last]["center"]
	var r: float = gen.rooms[last]["radius"]
	var prev: Vector2i = gen.rooms[0]["center"]
	var away := Vector2(c - prev).normalized()
	var base := Vector2(c) + away * r * 0.55
	var cell := Vector2i(int(base.x), int(base.y))
	# Etsi lähin lattiaruutu, jossa on tilaa
	for rad in range(0, 4):
		var found := false
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var t := cell + Vector2i(dx, dy)
				if gen.is_floor(t.x, t.y) and gen.dist_to_wall(t.x, t.y) >= 2:
					cell = t
					found = true
					break
			if found:
				break
		if found:
			break
	var wp := gen.to_world(cell)
	var f := (gen.to_world(c) - wp)
	f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, -1)
	var side := Vector3(-f.z, 0, f.x)
	var demon := Props.make_scene("res://assets/converted/demon_statue.glb", 3.2, Color(0.7, 0.7, 0.7))
	_put(demon, wp, _prop_radius(demon), false, atan2(f.x, f.z))  # demoni katsoo +Z-suuntaan
	Props.add_box_collider(demon, 0.8)
	for sgn in [-1.0, 1.0]:
		var kp: Vector3 = wp + side * sgn * 3.6 + f * 0.8
		var kc := gen.to_cell(kp)
		if not gen.is_floor(kc.x, kc.y) or gen.dist_to_wall(kc.x, kc.y) < 1:
			continue
		var knight := Props.make_scene("res://assets/converted/knightStanding.glb", 1.9, Color(0.8, 0.8, 0.8))
		var kr := _prop_radius(knight)
		if not _is_free(kp, kr):
			knight.free()
			continue
		_put(knight, kp, kr, false, atan2(-f.z, f.x))  # ritari katsoo +X-suuntaan
		Props.add_box_collider(knight, 0.8)


## Valolliset rekvisiitat vain, jos tason valot on päällä (ylimmät tasot lähellä maan pintaa).
func _place_fire_prop(i: int, c: Vector2i, r: float) -> void:
	var kind := "Brazier" if i % 2 == 0 else "LightPost"
	var fp := _scatter(kind, c, r * 0.75, 1.0, true, r * 0.3)
	if fp != null:
		_add_fire(fp.position + Vector3(0, 0.55 if kind == "Brazier" else 1.55, 0), true)


func _add_fire(pos: Vector3, shadows: bool) -> void:
	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.3
	flame.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 0.6, 0.15)
	fm.emission_enabled = true
	fm.emission = Color(1, 0.5, 0.1)
	fm.emission_energy_multiplier = 3.0
	flame.material_override = fm
	flame.position = pos
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 3.0
	light.omni_range = 13.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = shadows
	light.position = pos + Vector3(0, 0.25, 0)
	add_child(light)
	_torches.append(light)


## Seinäsoihdut käytävien ja huoneiden reunoille (ei punaisia verhoja).
func _build_wall_torches() -> void:
	if not _lights:
		return
	var spacing := float(DataDB.balance["world"]["torch_spacing"])
	var max_n := int(DataDB.balance["world"]["max_torches"])
	var made := 0
	var cells: Array[Vector2i] = []
	for y in gen.h:
		for x in gen.w:
			if gen.is_floor(x, y) and gen.dist_to_wall(x, y) == 1:
				cells.append(Vector2i(x, y))
	# Satunnaisjärjestys, mutta seedistä
	for i in range(cells.size() - 1, 0, -1):
		var j := GameState.rng.randi_range(0, i)
		var t := cells[i]
		cells[i] = cells[j]
		cells[j] = t
	for c in cells:
		if made >= max_n:
			break
		var p := gen.to_world(c)
		var ok := true
		for s in _torch_spots:
			if s.distance_to(p) < spacing:
				ok = false
				break
		if not ok:
			continue
		var dir := Vector3.ZERO
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not gen.is_floor(c.x + d.x, c.y + d.y):
				dir = Vector3(d.x, 0, d.y)
		if dir == Vector3.ZERO:
			continue
		_torch_spots.append(p)
		torch_views.append({"pos": p, "dir": dir})
		_add_wall_torch(p + dir * 1.55 + Vector3(0, 2.2, 0), dir)
		made += 1


## Seinäsoihtu: pystysoihtu + vaakasuora teline, joka jatkuu seinän sisään (kalliopinnan syvyys vaihtelee 0-0,7 m).
func _add_wall_torch(pos: Vector3, dir: Vector3) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.12, 0.07)
	var stick := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.05
	cm.height = 0.6
	stick.mesh = cm
	stick.material_override = wood
	stick.position = pos
	add_child(stick)
	# Teline: pitkä lyhyt palkki soihdun alaosasta seinään päin
	var bracket := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.1, 1.1)
	bracket.mesh = bm
	bracket.material_override = wood
	bracket.position = pos + Vector3(0, -0.2, 0) + dir * 0.5
	bracket.rotation.y = atan2(dir.x, dir.z)
	add_child(bracket)
	_add_fire(pos + Vector3(0, 0.36, 0), false)


# --- Navigointi ja hahmot ---------------------------------------------------

func _build_navigation() -> void:
	var region := NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	add_child(region)
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	region.navigation_mesh = nm
	if nm.get_polygon_count() == 0:
		push_warning("Navigointimeshin leivonta tuotti 0 polygonia, viholliset liikkuvat suoraan.")


func _pick_exit_room() -> void:
	exit_room = -1
	if is_boss_floor:
		return
	var best_d := -1.0
	for i in range(1, gen.rooms.size()):
		var d := room_center(i).distance_to(room_center(0))
		if d > best_d:
			best_d = d
			exit_room = i


func _pick_type(list: Array) -> String:
	var total := 0.0
	for e in list:
		total += float(e["weight"])
	var roll := GameState.rng.randf() * total
	for e in list:
		roll -= float(e["weight"])
		if roll <= 0.0:
			return str(e["type"])
	return str(list[-1]["type"])


func _place_exit() -> void:
	if is_boss_floor or exit_room < 0:
		return
	var c: Vector2i = gen.rooms[exit_room]["center"]
	var pos: Variant = _free_floor_pos(c, 1.5, 2, 1.6)
	var p: Vector3 = pos if pos != null else room_center(exit_room)
	_make_stairs(p)


func _make_stairs(p: Vector3) -> void:
	exit_stairs = ExitStairs.new()
	exit_stairs.position = Vector3(p.x, 0.0, p.z)
	add_child(exit_stairs)
	_reserve(p, 2.0)


func _spawn_actors() -> void:
	_player = Player.new()
	_player.position = GameState.player_start_override if GameState.player_start_override != null else start_position()
	add_child(_player)
	var hud := Hud.new()
	hud.player = _player
	add_child(hud)
	if is_boss_floor:
		_spawn_boss()
		return
	var per: Array = zone["per_room"]
	var floor_i := int(info["floor"])
	for i in range(1, gen.rooms.size()):
		var c: Vector2i = gen.rooms[i]["center"]
		var r: float = gen.rooms[i]["radius"]
		var count := GameState.rng.randi_range(int(per[0]), int(per[1]))
		var types: Array[String] = []
		for _k in count:
			types.append(_pick_type(zone["monsters"]))
		# Eliitti: "aluksi liian vahva" vihollinen, todennäköisemmin syvemmällä alueella
		for el in zone["elites"]:
			var chance := float(el["chance"]) * (0.6 + 0.4 * float(floor_i + 1)) * (1.3 if i == exit_room else 1.0)
			if GameState.rng.randf() < chance and types.size() > 0:
				types[0] = str(el["type"])
				break
		for t in types:
			var pos: Variant = _free_floor_pos(c, r * 0.7, 2, _enemy_radius(t))
			if pos != null:
				_reserve(pos, _enemy_radius(t))
				_spawn_enemy_at(t, pos)


func _spawn_boss() -> void:
	var c := room_center(1)
	boss = Enemy.new()
	boss.monster_id = str(zone["boss"])
	boss.dormant = true
	boss.position = c + Vector3(0, 0.05, 0)
	add_child(boss)
	_boss_arena = c
	_boss_arena_r = float(gen.rooms[1]["radius"]) * gen.cell * 0.75


func _enemy_radius(type_id: String) -> float:
	var m: Dictionary = DataDB.monsters[type_id]
	return float(m["radius"]) * float(m["scale"])


func enemy_power() -> float:
	return 1.0 + float(DataDB.zones["power_per_depth"]) * GameState.depth


func _spawn_enemy_at(type_id: String, pos: Vector3) -> void:
	var e := Enemy.new()
	e.monster_id = type_id
	e.power = enemy_power()
	var is_elite := false
	for el in zone["elites"]:
		if el["type"] == type_id:
			is_elite = true
	e.rare = (not is_elite) and GameState.rng.randf() < float(DataDB.zones["secret"]["rare_chance"])
	e.position = pos + Vector3(0, 0.05, 0)
	add_child(e)


func _spawn_enemy_random(type_id: String) -> void:
	var sp: Dictionary = DataDB.balance["spawner"]
	for _try in 30:
		var ri := GameState.rng.randi_range(1, gen.rooms.size() - 1)
		var c: Vector2i = gen.rooms[ri]["center"]
		var pos: Variant = _free_floor_pos(c, float(gen.rooms[ri]["radius"]) * 0.8, 2, _enemy_radius(type_id))
		if pos != null and (pos as Vector3).distance_to(_player.global_position) >= float(sp["min_player_dist"]):
			_spawn_enemy_at(type_id, pos)
			return


# --- Salahuoneet ---------------------------------------------------------------

func _build_secrets() -> void:
	for i in gen.secrets.size():
		var s: Dictionary = gen.secrets[i]
		var d: Vector2i = s["dir"]
		var sw := SecretWall.new()
		sw.index = i
		sw.cell = s["plug"]
		sw.position = gen.to_world(s["plug"])
		add_child(sw)
		sw.broken.connect(_on_secret_broken)
		# näkyvä merkki: halkeillut seinäpaneeli lattian puolella
		if Props.exists("DungeonWallCracked"):
			var to_floor := Vector3(-d.x, 0, -d.y)
			var panel := Props.make("DungeonWallCracked", 1.0)
			panel.position = to_floor * 0.95
			panel.rotation.y = atan2(-to_floor.z, to_floor.x)
			sw.add_child(panel)
		var pc := gen.to_world(s["pocket"])
		secret_claims.append({"center": pc, "claimed": false, "opened": false})
		_reserve(pc, 3.5)


func _on_secret_broken(i: int) -> void:
	gen.open_secret(i)
	secret_claims[i]["opened"] = true
	_walls_root.free()
	_build_walls()
	var pc: Vector3 = secret_claims[i]["center"]
	# Palkinto: syötävää ja kiviaineksia taskun keskelle
	for spec in [["mineral", Vector3(-0.7, 0, 0.2)], ["mineral", Vector3(0.7, 0, -0.2)], ["glow_mushroom", Vector3(0, 0, 0.8)], ["glow_mushroom", Vector3(0.2, 0, -0.8)]]:
		Pickup.spawn(self, spec[0], pc + spec[1])
	Fx.shake.emit(0.25, 0.4)
	Events.message.emit("[Seinä murtui.]", "info")


func _check_secret_claims() -> void:
	if _player == null:
		return
	for c in secret_claims:
		if c["opened"] and not c["claimed"] and _player.global_position.distance_to(c["center"]) < 2.6:
			c["claimed"] = true
			var xp := float(DataDB.zones["secret"]["reward_xp"]) * enemy_power()
			GameState.run.add_xp(xp)
			Events.counter.emit("secrets_found", 1.0)
			Events.message.emit("[Löysit salaisuuden. +%d XP]" % int(xp), "highlight")


# --- Pomo ja kerroksen päättyminen ---------------------------------------------

func _on_enemy_killed(e: Node) -> void:
	if not is_boss_floor or e != boss:
		return
	if DataDB.is_last_depth(GameState.depth):
		Events.message.emit("[%s kaatui. Syvyys on valloitettu.]" % str(boss.cfg["name"]), "highlight")
		GameState.end_run(true)
		Events.run_won.emit()
	else:
		Events.message.emit("[%s kaatui. Tie syvemmälle aukeaa.]" % str(boss.cfg["name"]), "highlight")
		_make_stairs(boss.global_position + Vector3(0, 0, 0))


func _check_boss_wake() -> void:
	if boss != null and is_instance_valid(boss) and boss.dormant and _player != null and not boss.is_dead:
		if _player.global_position.distance_to(_boss_arena) < _boss_arena_r:
			boss.wake()
			Events.message.emit("[%s herää.]" % str(boss.cfg["name"]), "warn")
			Fx.shake.emit(0.2, 0.5)


func _alive_enemies() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead:
			n += 1
	return n


func _process(delta: float) -> void:
	_respawn_t += delta
	_check_boss_wake()
	_check_secret_claims()
	var sp: Dictionary = DataDB.balance["spawner"]
	if _respawn_t >= float(sp["respawn_s"]) and not is_boss_floor:
		_respawn_t = 0.0
		if _alive_enemies() < int(sp["max_alive"]):
			_spawn_enemy_random(_pick_type(zone["monsters"]))
	if not _lights:
		Events.activity.emit("dark", delta)
	if _env != null and _player != null:
		_env.ambient_light_energy = maxf(0.0, _base_ambient + _player.mod("night_vision") - float(DataDB.balance["world"].get("vision_floor", 0.0)))
	var t := Time.get_ticks_msec() / 1000.0
	if _lava_light != null:
		_lava_light.light_energy = _lava_energy * (1.0 + 0.07 * sin(t * 1.9) + 0.04 * sin(t * 4.3 + 1.0))
	for i in _torches.size():
		_torches[i].light_energy = 3.0 + sin(t * 9.0 + i * 1.7) * 0.3 + sin(t * 23.0 + i) * 0.2


func _on_player_died(cause: String) -> void:
	PlaytestLog.record({
		"duration_s": snappedf(GameState.run_seconds(), 0.1),
		"death_cause": cause,
		"kills": GameState.kills,
		"level": GameState.run.progression.level,
		"evolution_path": GameState.run.form_history,
		"skills": GameState.run.skills.owned.keys(),
		"seed": GameState.seed_value,
		"depth": GameState.depth,
		"zone": str(info["zone"]),
		"boss_floor": is_boss_floor,
	})


# --- Syötävät -----------------------------------------------------------------

## Hehkusieniä ja kiviaineksia huoneisiin (määrät datasta). Aloitushuoneessa on sieniä pimeässä löydettäväksi.
func _scatter_items() -> void:
	var cfg: Dictionary = zone["items"]
	for i in (1 if is_boss_floor else gen.rooms.size()):
		var c: Vector2i = gen.rooms[i]["center"]
		var r: float = gen.rooms[i]["radius"]
		for id in cfg:
			var spec: Dictionary = cfg[id]
			var n := float(spec.get("start_room", 0.0)) if i == 0 else float(spec.get("per_room", 0.0))
			var count := int(floor(n)) + (1 if GameState.rng.randf() < n - floorf(n) else 0)
			for _k in count:
				var pos: Variant = _free_floor_pos(c, r * 0.8, 1, 0.4, r * 0.25)
				if pos != null:
					Pickup.spawn(self, id, pos)
					_reserve(pos, 0.4)


## Harvinainen avattava arkku (vähintään yksi tuhannesta kerroksesta ei sellaista saa).
func _place_chest(c: Vector2i, r: float) -> void:
	if not Props.exists("Chest"):
		return
	var p := Props.make("Chest", 1.0)
	var w := LootChest.new()
	w.add_child(p)
	w.set_meta("size", p.get_meta("size"))
	var rad := _prop_radius(p)
	var pos: Variant = _free_floor_pos(c, r * 0.9, 1, rad, r * 0.5)
	if pos == null:
		w.free()
		return
	_put(w, pos, rad, true, GameState.rng.randf() * TAU)
