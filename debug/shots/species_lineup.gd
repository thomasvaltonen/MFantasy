extends Node3D
## Kehittäjätyökalu: lajien mallit rinnakkain (sävy ja koko kuten pelissä), nimilappu jokaisen alla. Lajit vasemmalta oikealle.
## Käyttö: godot --path . debug/shots/species_lineup.tscn -- <kuva> <laji,laji,...> [väli m] [animaatio] [ajat s pilkuin, yksi per laji] [kulma rad]
## Animaatio ja ajat (7.12.2026): jokainen malli pysäytetään annettuun hetkeen (esim. kävelyn vaiheet rinnakkain tai kuoleman loppuasento).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1920, 900)
	var ids := a[1].split(",")
	var gap := float(a[2]) if a.size() > 2 else 2.2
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
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 40)
	floor_m.mesh = pm
	add_child(floor_m)
	var x0 := -gap * float(ids.size() - 1) * 0.5
	var maxh := 1.0
	for i in ids.size():
		var sp: Dictionary = DataDB.monsters[ids[i]]
		var em := EnemyModel.create(str(sp["model"]), EnemyModel.species_tint(sp), float(sp["scale"]), sp.get("style", {}))
		var holder := Node3D.new()
		add_child(holder)
		holder.add_child(em.root)
		holder.position = Vector3(x0 + gap * i, 0, 0)
		holder.rotation.y = float(a[5]) if a.size() > 5 else 0.6
		var anim_l: String = a[3] if a.size() > 3 else ""
		if anim_l != "" and em.has_anim(anim_l):
			em.play(anim_l, 1.0, 0.0, true)
			var times := a[4].split(",") if a.size() > 4 else PackedStringArray()
			var tt := float(times[i]) if i < times.size() else 0.0
			em.ap.seek(tt, true)
			em.ap.pause()
		elif em.ap != null and em.ap.has_animation("idle"):
			em.ap.play("idle")
		maxh = maxf(maxh, float(sp.get("height", 1.0)))
		var lb := Label3D.new()
		lb.text = "%s\n%s" % [ids[i], str(sp["model"])]
		lb.font_size = 40
		lb.pixel_size = 0.004
		lb.position = Vector3(x0 + gap * i, 0.05, 1.3)
		lb.rotation_degrees = Vector3(-60, 0, 0)
		add_child(lb)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var span := gap * float(ids.size())
	cam.position = Vector3(0, maxf(span * 0.35, maxh * 1.6), span * 0.95 + 2.0)
	cam.look_at(Vector3(0, maxh * 0.35, 0))
	cam.current = true
	for _i in 30:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
