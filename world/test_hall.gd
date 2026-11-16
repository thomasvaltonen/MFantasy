class_name TestHall
extends Node3D
## Vaiheen 4 testisali: yksi iso sali ja käytävä SDF-generaattorilla. Pelaaja voi kävellä, hypätä ja kiivetä.
## Käynnistys: godot --path . world/test_hall.tscn

var data: Dictionary
var cave: CaveWorld
var player: Player
var spawn_pos := Vector3.ZERO
var spawn_player := true
var ambient_floor := 0.0
var use_moon := true
var _env: Environment


func _ready() -> void:
	Fx.reset()
	GameState.new_run(7)
	var f := FileAccess.open("res://data/cave_test.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	cave = CaveWorld.new()
	add_child(cave)
	cave.build(data, "test_hall")
	print("[TestHall] palat %d, kolmiot %d, aika %d ms, cache %s" % [cave.chunk_count, cave.tri_count, cave.build_ms, str(cave.from_cache)])
	_environment()
	_lights()
	if use_moon:
		_moon()
	var sp: Array = data["spawn"]
	var y := cave.sdf.floor_y(float(sp[0]), float(sp[1]), 40.0, -6.0)
	spawn_pos = Vector3(float(sp[0]), y + 0.1, float(sp[1]))
	if spawn_player:
		GameState.run.skills.add_mastery("dark_sight", 100000.0)
		player = Player.new()
		player.position = spawn_pos
		add_child(player)
		var hud := Hud.new()
		hud.player = player
		add_child(hud)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.006, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = ambient_floor
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.09)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.1
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.7, 0.75, 0.9)
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_anisotropy = 0.5
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	_env = env
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)


func _lights() -> void:
	for l in data.get("lights", []):
		var pos := CaveSdf._v(l["pos"])
		var col := Color(l["color"][0], l["color"][1], l["color"][2])
		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = col
		light.light_energy = float(l["energy"])
		light.omni_range = float(l["range"])
		light.omni_attenuation = 1.4
		light.shadow_enabled = true
		light.light_volumetric_fog_energy = 1.5
		add_child(light)
		_crystal(pos, col)


## Hehkuva kristalliryhmä valonlähteen kohdalla (kiinnitetään lähimpään pintaan).
func _crystal(pos: Vector3, col: Color) -> void:
	# Projisoi lähimpään pintaan ja kasvata kristallit pinnan normaalia pitkin
	var p := pos
	for _i in 8:
		var d := cave.sdf.air(p)
		p -= _grad(p) * d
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
	# Valo irti pinnasta, jotta se valaisee ympäristöä
	for c in get_children():
		if c is OmniLight3D and (c as OmniLight3D).position.distance_to(pos) < 0.01:
			(c as OmniLight3D).position = p + n * 1.4


func _grad(p: Vector3) -> Vector3:
	var e := 0.3
	var g := Vector3(
		cave.sdf.air(p + Vector3(e, 0, 0)) - cave.sdf.air(p - Vector3(e, 0, 0)),
		cave.sdf.air(p + Vector3(0, e, 0)) - cave.sdf.air(p - Vector3(0, e, 0)),
		cave.sdf.air(p + Vector3(0, 0, e)) - cave.sdf.air(p - Vector3(0, 0, e)))
	return g.normalized() if g.length() > 0.0001 else Vector3.UP


func _process(_delta: float) -> void:
	# Sama kuin pelin luolissa: näkyvyys tulee Pimeänäöstä (ei taustavaloa)
	if _env != null and player != null:
		_env.ambient_light_energy = maxf(0.0, player.mod("night_vision") - float(DataDB.balance["world"].get("vision_floor", 0.0)))


## Kuunvalo ja taivas: näkyvät luolan aukoista (kattoaukko ja ulosmenotunneli) ja maan päältä.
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
	sky_mat.sun_angle_max = 6.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.background_energy_multiplier = 1.0
