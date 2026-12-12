extends Node3D
## Pelaajan muodon malli ja animaatiot ilman maailmaa (valo, kamera, malli): godot --path . debug/shots/form_pose_shot.tscn -- <kuvan-etuliite> <muodot pilkulla> [animaatiot pilkulla]
## Muodon tunnuksen sijaan "m:<mallin tunnus>" näyttää models.json-mallin (esim. vihollisen). Animaation perään "@n" ottaa n kuvaa 0,1 s välein (ylhäältä ja sivulta).
## Kuvat <etuliite>_<muoto>_<animaatio>_<kulma>.png edestä ja sivulta. (debug/shots/form_shot.tscn lataa maailman, ja pelaaja hukkuu aloituslammikkoon ennen kuvia.)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var anims: PackedStringArray = (a[2] if a.size() > 2 else "idle,jog,telegraph,crouch").split(",")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.33, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.72)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	for fid in a[1].split(","):
		var em: EnemyModel = EnemyModel.create(fid.substr(2), Color.WHITE, 1.0) if fid.begins_with("m:") else EnemyModel.for_form(DataDB.forms[fid])
		add_child(em.root)
		em.root.scale = Vector3.ONE * em.base_scale
		var tag := fid.replace(":", "_")
		for an_full in anims:
			var parts: PackedStringArray = an_full.split("@")
			var an: String = parts[0]
			var burst := int(parts[1]) if parts.size() > 1 else 0
			em.play(an, 1.0, 0.0, true)
			for _i in 30:
				await get_tree().process_frame
			if burst > 0:
				for n in burst:
					for view in [["top", Vector3(0.01, 4.0, 0)], ["side", Vector3(0, 0.6, 3.6)]]:
						cam.position = view[1]
						cam.look_at(Vector3(0, 0.3, 0))
						await get_tree().process_frame
						DirAccess.make_dir_recursive_absolute(str("%s_%s_%s%d_%s.png" % [a[0], tag, an, n, view[0]]).get_base_dir())   # output folders under debug/output are created on demand
						get_viewport().get_texture().get_image().save_png("%s_%s_%s%d_%s.png" % [a[0], tag, an, n, view[0]])
					await get_tree().create_timer(0.1).timeout
				continue
			for view in [["front", Vector3(0, 0.75, 3.6)], ["side", Vector3(3.6, 0.75, 0.6)]]:
				cam.position = view[1]
				cam.look_at(Vector3(0, 0.6, 0))
				await get_tree().process_frame
				await get_tree().process_frame
				DirAccess.make_dir_recursive_absolute(str("%s_%s_%s_%s.png" % [a[0], tag, an, view[0]]).get_base_dir())   # output folders under debug/output are created on demand
				get_viewport().get_texture().get_image().save_png("%s_%s_%s_%s.png" % [a[0], tag, an, view[0]])
		em.root.queue_free()
		await get_tree().process_frame
	get_tree().quit()
