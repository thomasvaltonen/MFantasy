extends Node3D
## Vaiheen 1 testihuone: rakennetaan koodissa, jotta kohtaus pysyy luettavana tekstinä.

const ROOM := 22.0
const WALL_H := 4.5

var _torches: Array[OmniLight3D] = []
var _stone: StandardMaterial3D
var _floor_mat: StandardMaterial3D
var _player: Player
var _respawn_t := 0.0


func _ready() -> void:
	Fx.reset()
	GameState.new_run()
	_make_materials()
	_build_environment()
	_build_room()
	_build_navigation()
	_spawn_actors()
	Events.player_died.connect(_on_player_died, CONNECT_ONE_SHOT)


func _make_materials() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	_stone = StandardMaterial3D.new()
	_stone.albedo_color = Color(0.42, 0.40, 0.38)
	_stone.albedo_texture = tex
	_stone.roughness = 0.95
	_stone.uv1_triplanar = true
	_stone.uv1_scale = Vector3(0.35, 0.35, 0.35)
	_floor_mat = _stone.duplicate()
	_floor_mat.albedo_color = Color(0.3, 0.28, 0.27)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.08)
	env.fog_density = 0.02
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _box(pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	return body


func _build_room() -> void:
	var h := ROOM / 2.0
	_box(Vector3(0, -0.5, 0), Vector3(ROOM, 1.0, ROOM), _floor_mat)
	_box(Vector3(0, WALL_H + 0.5, 0), Vector3(ROOM, 1.0, ROOM), _stone)  # katto
	_box(Vector3(0, WALL_H / 2.0, -h - 0.5), Vector3(ROOM + 2, WALL_H, 1), _stone)
	_box(Vector3(0, WALL_H / 2.0, h + 0.5), Vector3(ROOM + 2, WALL_H, 1), _stone)
	_box(Vector3(-h - 0.5, WALL_H / 2.0, 0), Vector3(1, WALL_H, ROOM), _stone)
	_box(Vector3(h + 0.5, WALL_H / 2.0, 0), Vector3(1, WALL_H, ROOM), _stone)
	# Pilarit ja matala muuri suojaksi
	for p in [Vector2(-4, -2), Vector2(4, 1), Vector2(-5, 5), Vector2(6, -5)]:
		_box(Vector3(p.x, WALL_H / 2.0, p.y), Vector3(1.4, WALL_H, 1.4), _stone)
	_box(Vector3(0, 0.6, 3.5), Vector3(4.0, 1.2, 0.6), _stone)

	# Soihdut
	for p in [Vector3(-h + 0.4, 2.4, -6), Vector3(h - 0.4, 2.4, -6), Vector3(-h + 0.4, 2.4, 6), Vector3(h - 0.4, 2.4, 6), Vector3(0, 2.4, h - 0.4)]:
		_add_torch(p)


func _add_torch(pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)
	var stick := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.05
	cm.height = 0.6
	stick.mesh = cm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.12, 0.07)
	stick.material_override = wood
	holder.add_child(stick)
	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.24
	flame.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 0.6, 0.15)
	fm.emission_enabled = true
	fm.emission = Color(1, 0.5, 0.1)
	fm.emission_energy_multiplier = 3.0
	flame.material_override = fm
	flame.position.y = 0.36
	holder.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 2.4
	light.omni_range = 11.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = true
	light.position.y = 0.5
	holder.add_child(light)
	_torches.append(light)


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


func _spawn_actors() -> void:
	_player = Player.new()
	_player.position = Vector3(0, 0.05, -8)
	add_child(_player)
	var hud := Hud.new()
	hud.player = _player
	add_child(hud)
	for pair in DataDB.balance["spawner"]["initial"]:
		for i in int(pair[1]):
			_spawn_enemy(pair[0])


func _spawn_enemy(type_id: String) -> void:
	var sp: Dictionary = DataDB.balance["spawner"]
	var h := ROOM / 2.0 - 2.0
	for attempt in 20:
		var p := Vector3(GameState.rng.randf_range(-h, h), 0.05, GameState.rng.randf_range(-h, h))
		if p.distance_to(_player.global_position) >= float(sp["min_player_dist"]):
			var e := Enemy.new()
			e.monster_id = type_id
			e.position = p
			add_child(e)
			return


func _alive_enemies() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead:
			n += 1
	return n


func _process(delta: float) -> void:
	_respawn_t += delta
	var sp: Dictionary = DataDB.balance["spawner"]
	if _respawn_t >= float(sp["respawn_s"]):
		_respawn_t = 0.0
		if _alive_enemies() < int(sp["max_alive"]):
			_spawn_enemy(sp["respawn_types"][GameState.rng.randi() % sp["respawn_types"].size()])
	var t := Time.get_ticks_msec() / 1000.0
	for i in _torches.size():
		_torches[i].light_energy = 2.4 + sin(t * 9.0 + i * 1.7) * 0.25 + sin(t * 23.0 + i) * 0.15


func _on_player_died(cause: String) -> void:
	PlaytestLog.record({
		"duration_s": snappedf(GameState.run_seconds(), 0.1),
		"death_cause": cause,
		"kills": GameState.kills,
		"level": GameState.run.progression.level,
		"evolution_path": [],
		"skills": GameState.run.skills.owned.keys(),
		"seed": GameState.seed_value,
	})
