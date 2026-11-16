extends Node3D
## Kehittäjätyökalu: pieni tunnettu ruudukko (lattia 3x3, seinärengas) laattojen suunnan tarkistukseen.
## Käyttö: godot --path . debug/tile_view.tscn -- <kuva> [ylhäältä|sisältä:<kulma_astetta>] [flipz] [flipx]

var grid := {}


func _wall(x: int, y: int) -> bool:
	return not grid.get(Vector2i(x, y), false)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var view: String = args[1] if args.size() > 1 else "ylhäältä"
	var flipz := "flipz" in args
	var flipx := "flipx" in args
	for y in range(2, 5):
		for x in range(2, 5):
			grid[Vector2i(x, y)] = true
	# epäsymmetria: yksi ulkonema +x-suuntaan
	grid[Vector2i(5, 3)] = true
	grid[Vector2i(6, 3)] = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.1, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	add_child(sun)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/Dirt_darkE.png")
	if "doublesided" in args:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	fl.position = Vector3(8, -0.01, 8)
	add_child(fl)
	for y in range(0, 9):
		for x in range(0, 9):
			if grid.get(Vector2i(x, y), false):
				continue
			var near := false
			for d in Tileset.DIRS:
				if grid.get(Vector2i(x + d.x, y + d.y), false):
					near = true
			if not near:
				continue
			var mask := Tileset.mask_for(x, y, _wall)
			var mi := MeshInstance3D.new()
			mi.mesh = Tileset.wall_mesh(mask, 0)
			mi.material_override = mat
			mi.position = Vector3(x * 2.5, 0, y * 2.5)
			mi.scale = Vector3(-1 if flipx else 1, 1, -1 if flipz else 1)
			add_child(mi)
			var lbl := Label3D.new()
			lbl.text = mask
			lbl.font_size = 24
			lbl.position = Vector3(x * 2.5, 3.3, y * 2.5)
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.no_depth_test = true
			add_child(lbl)
	var cam := Camera3D.new()
	add_child(cam)
	var center := Vector3(3.0 * 2.5, 0, 3.0 * 2.5)
	if view == "ylhäältä":
		cam.position = center + Vector3(0, 26, 0.1)
		cam.look_at(center)
	else:
		var ang := deg_to_rad(float(view.split(":")[1]))
		cam.position = center + Vector3(0, 1.4, 0)
		cam.look_at(cam.position + Vector3(sin(ang), -0.05, cos(ang)))
		cam.fov = 80.0
	for k in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
