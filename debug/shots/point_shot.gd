extends Node3D
## Kehittäjätyökalu: kuva alueen kohdasta. Käyttö: godot --path . debug/shots/point_shot.tscn -- <kuva> <alue> <x> <y> <z> <katse x> <katse y> <katse z> [<kuva> <x> <y> <z> <kx> <ky> <kz> ...]
## SHOT_LAMP="energia,kantama" (oletus 2.2,16; laajat yleiskuvat), SHOT_AMBIENT=0.3 (alueen ambientin alaraja).
## Ympäristömuuttuja SHOT_FLAGS="a,b": maailman liput päälle ennen rakennusta (esim. vault_r4_outer,vault_r4_inner: holvin ovet auki).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	for f in OS.get_environment("SHOT_FLAGS").split(",", false):
		GameState.world.flags[f] = true
	var r := Region.new()
	r.ambient_floor = float(OS.get_environment("SHOT_AMBIENT")) if OS.get_environment("SHOT_AMBIENT") != "" else 0.3
	add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(a[1], false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	var lamp := OS.get_environment("SHOT_LAMP").split(",", false)
	own.light_energy = float(lamp[0]) if lamp.size() > 0 else 2.2
	own.omni_range = float(lamp[1]) if lamp.size() > 1 else 16.0
	add_child(own)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().process_frame
	var shots: Array = [[a[0]] + Array(a.slice(2, 8))]
	var i := 8
	while i + 7 <= a.size():
		shots.append(Array(a.slice(i, i + 7)))
		i += 7
	for s in shots:
		cam.global_position = Vector3(float(s[1]), float(s[2]), float(s[3]))
		own.global_position = cam.global_position
		cam.look_at(Vector3(float(s[4]), float(s[5]), float(s[6])))
		for _k in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str(s[0]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png(s[0])
	get_tree().quit()
