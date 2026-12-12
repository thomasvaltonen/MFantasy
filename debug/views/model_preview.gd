extends Node
## Kehittäjätyökalu: kuvat mallista kolmesta suunnasta. Käyttö: godot --path . debug/views/model_preview.tscn -- <res://malli.glb> <kuvan etuliite>
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	get_window().size = Vector2i(900, 600)
	var root := Node3D.new()
	add_child(root)
	var m: Node3D = (load(args[0]) as PackedScene).instantiate()
	root.add_child(m)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.27, 0.3)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	e.ambient_light_energy = 0.8
	we.environment = e
	add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-40, 30, 0)
	add_child(dl)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for i in 3:
		var ang := deg_to_rad(float(i) * 120.0 + 20.0)
		cam.position = Vector3(sin(ang) * 1.6, 0.6, cos(ang) * 1.6)
		cam.look_at(Vector3(0, 0.4, 0))
		for _f in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%d.png" % [args[1], i]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [args[1], i])
	get_tree().quit()
