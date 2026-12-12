extends Node3D
## Kehittäjätyökalu: kätköjen ulkoasu rinnakkain tasaisella lattialla (7.12.2026).
## Käyttö: godot --path . debug/shots/stash_shot.tscn -- <kuva> <kätkö,kätkö,...> [done 0|1] [kameran korkeus]
## Kätkö: tyylin nimi (niche, remains, dig, slab, traces) tai egg:<id> (data/stashes.json eggs).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1920, 900)
	var ids := a[1].split(",")
	var done := a.size() > 2 and a[2] == "1"
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.33, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	e.ambient_light_energy = 0.8
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 40)
	floor_m.mesh = pm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.36, 0.32, 0.28)
	floor_m.material_override = fmat
	add_child(floor_m)
	var gap := 4.5
	var x0 := -gap * float(ids.size() - 1) * 0.5
	for i in ids.size():
		var st := Stash.new()
		var id := String(ids[i])
		if id.begins_with("egg:"):
			st.egg = id.substr(4)
			st.style = "niche"
		else:
			st.style = id
		st.position = Vector3(x0 + gap * i, 0, 0)
		add_child(st)
		if done:
			st.show_opened()
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var h := float(a[3]) if a.size() > 3 else 3.0
	cam.position = Vector3(0, h, float(a[4]) if a.size() > 4 else gap * float(ids.size()) * 0.62 + 2.0)
	cam.look_at(Vector3(0, 0.2, 0))
	cam.current = true
	for _i in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
