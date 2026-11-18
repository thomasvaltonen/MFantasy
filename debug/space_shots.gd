extends Node3D
## Kehittäjätyökalu: kuva jokaisen aloitusalueen avaintilan sisäänkäynniltä (kamera katsoo pääpiirrettä) kansioon debug/spaces/.
## Käyttö: godot --path . debug/space_shots.tscn   (ikkunallinen)

func _ready() -> void:
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build("r1", false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 0.9
	own.omni_range = 7.0
	add_child(own)
	for _i in 6:
		await get_tree().process_frame
	var spaces: Dictionary = r.def["spaces"]
	for k in spaces:
		var s: Dictionary = spaces[k]
		var e: Array = s["entrance"]["pos"]
		var f: Array = s["main"]["focus"]
		cam.global_position = Vector3(e[0], e[1] + 1.5, e[2])
		cam.look_at(Vector3(f[0], f[1], f[2]))
		own.global_position = cam.global_position
		for _f in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/spaces/%s_%s.png" % [k, str(s["main"]["kind"])]))
	get_tree().quit()
