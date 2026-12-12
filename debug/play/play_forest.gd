extends Node3D
## Developer launcher: walk the 1 km ForestRoute with the real player (no region, no HUD). Usage: godot --path . debug/play/play_forest.tscn
func _ready() -> void:
	GameState.new_world(5)
	GameState.autosave_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var forest := ForestRoute.new()
	add_child(forest)
	forest.build(1000.0, 7)
	var pl := Player.new()
	var g: Vector3 = forest.ground_at(6.0, forest.path_z(6.0))
	pl.position = g + Vector3(0, 0.8, 0)
	add_child(pl)
	forest.player = pl
	forest.stream_around(pl.global_position)
	var cam_hint := Label.new()
	cam_hint.text = "ForestRoute sandbox: walk east along the road (1 km). No HUD."
	add_child(cam_hint)
