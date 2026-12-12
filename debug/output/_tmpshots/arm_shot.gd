extends Node3D
## Väliaikainen: lähikuva muodon käsistä. Argumentit: kuva malli [avain=arvo ...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var mid: String = a[1]
	for i in range(2, a.size()):
		var kv := a[i].split("=")
		DataDB.models[mid][kv[0]] = float(kv[1])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.3, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.9)
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); add_child(sun)
	var specs := [["idle", 180.0, 0.5], ["idle", 90.0, 0.5], ["jog", 180.0, 0.3], ["jog", 90.0, 0.3], ["jog", 90.0, 0.65]]
	var x := -3.2
	for s in specs:
		var em := EnemyModel.create(mid, Color.WHITE, 1.0)
		add_child(em.root)
		em.root.position = Vector3(x, 0, 0)
		em.root.rotation_degrees.y = s[1]
		em.play(s[0], 1.0, 0.0, true)
		em.ap.seek(s[2], true)
		em.ap.pause()
		x += 1.6
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(0, 0.6, 4.4); cam.look_at(Vector3(0, 0.45, 0)); cam.fov = 50
	for k in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
