class_name TestHall
extends Node3D
## Vaiheen 4 testisali: yksi iso sali ja käytävä SDF-generaattorilla. Pelaaja voi kävellä, hypätä ja kiivetä.
## Käynnistys: godot --path . world/test_hall.tscn

var data: Dictionary
var cave: CaveWorld
var player: Player
var spawn_pos := Vector3.ZERO
var spawn_player := true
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
	_spots()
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
		_env = (get_node("WorldEnvironment") as WorldEnvironment).environment


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.006, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.09)
	env.fog_density = 0.006
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.7, 0.75, 0.9)
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_anisotropy = 0.5
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.0
	for i in 4:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.35
		cm.height = 1.8 + float(i) * 0.4
		cone.mesh = cm
		cone.material_override = mat
		cone.position = pos + Vector3(float(i) * 0.4 - 0.6, 0.0, float(i % 2) * 0.4)
		cone.rotation_degrees = Vector3(0, 0, float(i) * 12.0 - 18.0)
		add_child(cone)


func _spots() -> void:
	for s in data.get("spots", []):
		var sp := SpotLight3D.new()
		sp.position = CaveSdf._v(s["pos"])
		sp.light_color = Color(s["color"][0], s["color"][1], s["color"][2])
		sp.light_energy = float(s["energy"])
		sp.spot_range = float(s["range"])
		sp.spot_angle = float(s["angle"])
		sp.spot_attenuation = 0.6
		sp.shadow_enabled = true
		sp.light_volumetric_fog_energy = 4.0
		add_child(sp)
		sp.look_at(CaveSdf._v(s["target"]), Vector3.RIGHT)


func _process(_delta: float) -> void:
	# Sama kuin pelin luolissa: näkyvyys tulee Pimeänäöstä (ei taustavaloa)
	if _env != null and player != null:
		_env.ambient_light_energy = maxf(0.0, player.mod("night_vision") - float(DataDB.balance["world"].get("vision_floor", 0.0)))
