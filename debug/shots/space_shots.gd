extends Node3D
## Kehittäjätyökalu: kuva jokaisen aloitusalueen avaintilan sisäänkäynniltä (kamera katsoo pääpiirrettä) kansioon debug/output/spaces/.
## Käyttö: godot --path . debug/shots/space_shots.tscn   (ikkunallinen)

func _ready() -> void:
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	var rid: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "r1"
	r.build(rid, false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 2.2
	own.omni_range = 16.0
	add_child(own)
	for _i in 60:
		await get_tree().process_frame
	var spaces: Dictionary = r.def["spaces"]
	var only := OS.get_environment("SHOT_ONLY")   # yksi tila: SHOT_ONLY=X (otetaan myös kuva salin keskeltä)
	for k in spaces:
		if only != "" and k != only:
			continue
		var s: Dictionary = spaces[k]
		if only != "":
			var h: Array = s["hall"]
			var fc: Array = s["main"]["focus"]
			cam.global_position = Vector3(float(h[0]), float(fc[1]) + 1.0, float(h[2]) + float(h[4]) * 0.5)
			cam.look_at(Vector3(fc[0], fc[1], fc[2]))
			own.global_position = cam.global_position
			for _f in 8:
				await get_tree().process_frame
			DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path("res://debug/output/spaces/%s_%s_center.png" % [rid, k])).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/spaces/%s_%s_center.png" % [rid, k]))
		var e: Array = s["entrance"]["pos"]
		var f: Array = s["main"]["focus"]
		cam.global_position = Vector3(e[0], e[1] + 1.5, e[2])
		cam.look_at(Vector3(f[0], f[1], f[2]))
		own.global_position = cam.global_position
		for _f in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path("res://debug/output/spaces/%s_%s_%s.png" % [rid, k, str(s["main"]["kind"])])).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/spaces/%s_%s_%s.png" % [rid, k, str(s["main"]["kind"])]))
	get_tree().quit()
