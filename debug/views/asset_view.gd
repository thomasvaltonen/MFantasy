extends Node
## Kehittäjätyökalu: kuva ja tiedot mistä tahansa malliasset-tiedostosta (GLB/FBX/scene): luuranko, animaatiot, korkeus, kolmiot.
## Käyttö: tools\godot.cmd --path . debug/views/asset_view.tscn -- <ulos.png> <res://polku1> <res://polku2> ...   (ikkunallinen; kaikki mallit yhteen kuvaan riviin)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var paths: Array = a.slice(1)
	get_window().size = Vector2i(320 * mini(paths.size(), 5), 380 * ceili(paths.size() / 5.0))
	var vp_root := Node3D.new()
	add_child(vp_root)
	var cols := mini(paths.size(), 5)
	var i := 0
	for p in paths:
		var sv := SubViewportContainer.new()
		sv.position = Vector2((i % cols) * 320, (i / cols) * 380)
		sv.size = Vector2(320, 380)
		sv.stretch = true
		add_child(sv)
		var v := SubViewport.new()
		v.size = Vector2i(320, 380)
		v.own_world_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		sv.add_child(v)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.12, 0.11, 0.13)
		env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		v.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, 30, 0)
		v.add_child(sun)
		var res: Resource = load(p)
		var inst: Node3D = (res as PackedScene).instantiate() as Node3D
		v.add_child(inst)
		var aabb := AABB()
		var first := true
		var tris := 0
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var bb := m.global_transform * m.get_aabb()
			aabb = bb if first else aabb.merge(bb)
			first = false
			for s in m.mesh.get_surface_count():
				tris += m.mesh.surface_get_array_len(s)
		var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		print("%s | korkeus %.2f leveys %.2f syvyys %.2f | kärjet %d | luut %d (%s) | animaatiot %s" % [p.get_file(), aabb.size.y, aabb.size.x, aabb.size.z, tris, sk.get_bone_count() if sk else 0, sk.get_bone_name(1) if sk and sk.get_bone_count() > 1 else "-", str(ap.get_animation_list()) if ap else "-"])
		var cam := Camera3D.new()
		cam.fov = 30
		v.add_child(cam)
		var c := aabb.get_center()
		var d := maxf(aabb.size.y, aabb.size.x) * 2.3
		cam.look_at_from_position(c + Vector3(0, aabb.size.y * 0.05, d), c)
		cam.current = true
		i += 1
	await get_tree().create_timer(1.5).timeout
	DirAccess.make_dir_recursive_absolute(str(out).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
