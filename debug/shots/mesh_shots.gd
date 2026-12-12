extends Node3D
## Kehittäjätyökalu: kuvat luolaverkon vikakohdista (mesh_check) pelaajan korkeudelta. Käyttö: godot --path . debug/shots/mesh_shots.tscn -- <etuliite>
## Kuvat: debug/output/mesh/<etuliite>_<n>_<suunta>.png

const TARGETS := [Vector3(-13.5, 10.5, -19.5), Vector3(-28.5, 4.5, 19.5), Vector3(16.5, 5.5, 7.5), Vector3(-9.0, 6.5, 16.0), Vector3(-10.0, 3.5, -40.0)]


func _ready() -> void:
	var prefix := "x"
	if OS.get_cmdline_user_args().size() > 0:
		prefix = OS.get_cmdline_user_args()[0]
	var rid := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "r1"
	var targets: Array = TARGETS
	if OS.get_environment("P") != "":
		targets = []
		for part in OS.get_environment("P").split(";"):
			var c := part.split(",")
			targets.append(Vector3(float(c[0]), float(c[1]), float(c[2])))
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.35
	add_child(r)
	r.build(rid, false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 200.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.9, 0.75)
	own.light_energy = 1.5
	own.omni_range = 14.0
	add_child(own)
	for _i in 30:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/mesh"))
	var n := 0
	for t in targets:
		var fl: Vector3 = r.floor_near(t.x, t.z, t.y + 2.0)
		if fl.y == -INF:
			n += 1
			continue
		for k in 3:
			var ang := TAU * float(k) / 3.0 + 0.5
			var from := Vector3(t.x + cos(ang) * 3.2, fl.y + 1.4, t.z + sin(ang) * 3.2)
			var ff: Vector3 = r.floor_near(from.x, from.z, fl.y + 2.0)
			if ff.y != -INF:
				from.y = ff.y + 1.4
			cam.global_position = from
			cam.look_at(Vector3(t.x, t.y, t.z))
			own.global_position = from
			for _f in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/mesh/%s_%d_%d.png" % [prefix, n, k]))
		n += 1
	get_tree().quit()
