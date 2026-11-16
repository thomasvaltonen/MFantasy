class_name Region
extends Node3D
## Yksi ladattu alue: SDF-luola, valot, viholliset, esineet, arkut, vartija ja siirtymät.
## Alueen pysyvä tila elää WorldStatessa; tämä solmu rakennetaan siitä ja vapautetaan, kun pelaaja siirtyy muualle.

signal transition_requested(t: Transition)

var id := ""
var def: Dictionary
var cave: CaveWorld
var env: Environment
var decor_only := false      # aloitusnäyttö/intro: ei vihollisia, esineitä eikä siirtymiä
var ambient_floor := 0.0     # pieni taustavalo (aloitusnäyttö)
var allow_moon := true
var player: Player
var guardian: Enemy
var _enemies: Dictionary = {}  # world_id -> Enemy
var _guardian_pos := Vector3.ZERO
var _final := false
var arrival: Dictionary = {}   # siirtymän id -> saapumispiste (Vector3)


func build(region_id: String, p_decor_only: bool = false) -> void:
	id = region_id
	decor_only = p_decor_only
	def = DataDB.region_def(id)
	cave = CaveWorld.new()
	add_child(cave)
	cave.build(def["cave"], "region_" + id)
	_environment()
	_lights()
	_compute_arrivals()
	if decor_only:
		return
	var world: WorldState = GameState.world
	RegionGen.populate(world, id, def, cave.sdf)
	var st := world.region(id)
	st["visited"] = true
	_spawn_enemies(st)
	_spawn_items(st)
	_spawn_chests(st)
	_spawn_guardian(st)
	_spawn_transitions()
	_bake_navigation()
	Events.enemy_killed.connect(_on_enemy_killed)


func spawn_point() -> Vector3:
	var sp: Array = def["spawn"]
	var y := cave.sdf.floor_y(float(sp[0]), float(sp[1]), _top(), cave.sdf.bounds_min.y)
	return Vector3(float(sp[0]), y + 0.1, float(sp[1]))


func _top() -> float:
	return minf(cave.sdf.bounds_max.y - 1.0, 40.0)


func floor_at(x: float, z: float) -> Vector3:
	return Vector3(x, cave.sdf.floor_y(x, z, _top(), cave.sdf.bounds_min.y), z)


## Saapumispiste siirtymälle: sen paikka siirrettynä sisäänpäin.
func _compute_arrivals() -> void:
	for t in def.get("transitions", []):
		var p := floor_at(float(t["pos"][0]), float(t["pos"][1]))
		var inward := Vector3(float(t["inward"][0]), 0.0, float(t["inward"][1])).normalized()
		var a := floor_at(p.x + inward.x * 5.0, p.z + inward.z * 5.0)
		arrival[str(t["id"])] = Vector3(a.x, a.y + 0.1, a.z)


# --- Ympäristö ------------------------------------------------------------------------

func _environment() -> void:
	var theme: Dictionary = def["theme"]
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.006, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = ambient_floor
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var fg: Array = theme["fog"]
	env.fog_enabled = true
	env.fog_light_color = Color(fg[0], fg[1], fg[2])
	env.fog_density = 0.006
	env.fog_sky_affect = 0.1
	var gfx: Dictionary = DataDB.balance["world"].get("graphics", {})
	if gfx.get("volumetric_fog", true):
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.02
		env.volumetric_fog_albedo = Color(0.7, 0.75, 0.9)
		env.volumetric_fog_length = 70.0
		env.volumetric_fog_anisotropy = 0.5
	if gfx.get("ssao", true):
		env.ssao_enabled = true
		env.ssao_intensity = 2.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	if def.get("moon", false) and allow_moon:
		_moon()


func _moon() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.62, 0.72, 1.0)
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-72, 25, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.04, 0.16)
	sky_mat.sky_horizon_color = Color(0.32, 0.3, 0.42)
	sky_mat.ground_horizon_color = Color(0.1, 0.1, 0.16)
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.04)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky


func _lights() -> void:
	for l in def.get("lights", []):
		var col := Color(l["color"][0], l["color"][1], l["color"][2])
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = float(l["energy"])
		light.omni_range = float(l["range"])
		light.omni_attenuation = 1.4
		light.shadow_enabled = true
		light.light_volumetric_fog_energy = 1.5
		add_child(light)
		var pos := CaveSdf._v(l["pos"])
		light.position = _crystal(pos, col)


## Kristalliryhmä kiinnitetään lähimpään pintaan ja kasvatetaan pinnan normaalia pitkin. Palauttaa valon paikan.
func _crystal(pos: Vector3, col: Color) -> Vector3:
	var p := pos
	for _i in 8:
		p -= _grad(p) * cave.sdf.air(p)
	var n := -_grad(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.0
	var basis := Basis(Quaternion(Vector3.UP, n))
	var t1 := basis.x
	var t2 := basis.z
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 31.0 + pos.y * 17.0 + pos.z * 7.0))
	for i in 5:
		var h := 1.2 + rng.randf() * 1.6
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.22 + rng.randf() * 0.16
		cm.height = h
		cone.mesh = cm
		cone.material_override = mat
		var off := t1 * rng.randf_range(-0.7, 0.7) + t2 * rng.randf_range(-0.7, 0.7)
		var tilt := Quaternion(t1, rng.randf_range(-0.35, 0.35)) * Quaternion(t2, rng.randf_range(-0.35, 0.35))
		var axis := (tilt * n).normalized()
		cone.basis = Basis(Quaternion(Vector3.UP, axis))
		cone.position = p + off + axis * (h * 0.5 - 0.25)
		add_child(cone)
	return p + n * 1.4


func _grad(p: Vector3) -> Vector3:
	var e := 0.3
	var s := cave.sdf
	var g := Vector3(
		s.air(p + Vector3(e, 0, 0)) - s.air(p - Vector3(e, 0, 0)),
		s.air(p + Vector3(0, e, 0)) - s.air(p - Vector3(0, e, 0)),
		s.air(p + Vector3(0, 0, e)) - s.air(p - Vector3(0, 0, e)))
	return g.normalized() if g.length() > 0.0001 else Vector3.UP


# --- Sisältö --------------------------------------------------------------------------

func _spawn_enemies(st: Dictionary) -> void:
	for e in st["enemies"]:
		var en := Enemy.new()
		en.monster_id = str(e["type"])
		en.power = float(def["power"])
		en.rare = bool(e.get("rare", false))
		en.world_id = int(e["id"])
		en.region_id = id
		en.position = Vector3(e["pos"][0], e["pos"][1], e["pos"][2])
		add_child(en)
		_enemies[en.world_id] = en


func _spawn_items(st: Dictionary) -> void:
	for it in st["items"]:
		var p := Pickup.spawn(self, str(it["type"]), Vector3(it["pos"][0], it["pos"][1], it["pos"][2]))
		p.world_id = int(it["id"])
		p.region_id = id


func _spawn_chests(st: Dictionary) -> void:
	if not Props.exists("Chest"):
		return
	for c in st["chests"]:
		var prop := Props.make("Chest", 1.0)
		var w := LootChest.new()
		w.add_child(prop)
		w.set_meta("size", prop.get_meta("size"))
		w.world_id = int(c["id"])
		w.region_id = id
		w.position = Vector3(c["pos"][0], c["pos"][1] - 0.03, c["pos"][2])
		w.rotation.y = float(c["yaw"])
		add_child(w)
		Props.add_box_collider(w)
		if bool(c["opened"]):
			w.show_opened()


func _spawn_guardian(st: Dictionary) -> void:
	if not def.has("guardian") or not bool(st["guardian_alive"]):
		return
	var g: Dictionary = def["guardian"]
	var p := floor_at(float(g["pos"][0]), float(g["pos"][1]))
	_final = bool(g.get("final", false))
	guardian = Enemy.new()
	guardian.monster_id = str(g["type"])
	guardian.power = float(def["power"])
	guardian.dormant = true
	guardian.region_id = id
	guardian.position = p + Vector3(0, 0.1, 0)
	add_child(guardian)
	_guardian_pos = p


func _spawn_transitions() -> void:
	for t in def.get("transitions", []):
		var tr := Transition.new()
		tr.def = t
		tr.region_id = id
		var p := floor_at(float(t["pos"][0]), float(t["pos"][1]))
		tr.position = p
		add_child(tr)
		tr.triggered.connect(func(x: Transition) -> void: transition_requested.emit(x))


func _bake_navigation() -> void:
	var region := NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_slope = 50.0
	nm.cell_size = 0.25
	nm.filter_low_hanging_obstacles = true
	nm.filter_ledge_spans = true
	nm.filter_walkable_low_height_spans = true
	nm.region_min_size = 4.0
	nm.region_merge_size = 20.0
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	add_child(region)
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	region.navigation_mesh = nm
	if nm.get_polygon_count() == 0:
		push_warning("Alueen navigointimeshin leivonta tuotti 0 polygonia, viholliset liikkuvat suoraan.")


# --- Tapahtumat -----------------------------------------------------------------------

func _on_enemy_killed(e: Node) -> void:
	var world: WorldState = GameState.world
	if e == guardian and guardian != null:
		world.region(id)["guardian_alive"] = false
		if _final:
			Events.message.emit("[%s kaatui. Syvyys on valloitettu.]" % str(guardian.cfg["name"]), "highlight")
			GameState.end_run(true)
			Events.run_won.emit()
		else:
			Events.message.emit("[%s kaatui.]" % str(guardian.cfg["name"]), "highlight")
		guardian = null
		return
	if e is Enemy and (e as Enemy).world_id >= 0 and (e as Enemy).region_id == id:
		world.enemy_died(id, (e as Enemy).world_id)
		_enemies.erase((e as Enemy).world_id)


func _process(_delta: float) -> void:
	if decor_only:
		return
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
	if player != null:
		env.ambient_light_energy = maxf(ambient_floor, player.mod("night_vision") - float(DataDB.balance["world"].get("vision_floor", 0.0)))
		if guardian != null and is_instance_valid(guardian) and guardian.dormant and not guardian.is_dead:
			if player.global_position.distance_to(_guardian_pos) < 20.0:
				guardian.wake()
				Events.message.emit("[%s herää.]" % str(guardian.cfg["name"]), "warn")
				Fx.shake.emit(0.2, 0.5)
		Events.activity.emit("dark", _delta)
