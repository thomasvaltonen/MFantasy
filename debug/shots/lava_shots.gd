extends Node3D
## Developer tool: shots of the lava valley in r1 into debug/output/lava/. godot --path . debug/shots/lava_shots.tscn   (windowed)

const VIEWS := [
	["A_hilltop", [49.0, 32.0], [45.5, 29.0]],
	["B_slope", [47.0, 24.0], [52.0, 21.0]],
	["C_basin", [57.0, 24.0], [53.0, 18.0]],
	["D_middle", [52.0, 9.0], [55.0, 14.0]],
	["E_low", [52.0, -2.0], [54.5, 3.5]],
	["F_hollow", [57.0, 10.0], [59.5, 16.0]],
	["G_fall_top", [53.0, 19.0], [48.5, 24.5]],
	["H_east_terrace", [54.0, 5.0], [61.0, 3.0]],
	["I_west_terrace", [53.0, 0.0], [46.5, -3.5]],
	["J_vents", [54.0, 15.5], [58.5, 11.5]],
	["K_low_vents", [54.5, 1.0], [58.0, -3.5]],
]

const VIEWS_R2 := [
	["r2_A_head", [49.0, -46.0], [46.0, -41.0]],
	["r2_B_mid", [44.0, -41.0], [41.0, -37.0]],
	["r2_C_basin", [41.0, -29.0], [38.0, -32.0]],
	["r2_D_golem_hall", [38.0, -24.0], [35.0, -27.5]],
	["r2_E_terrace_head", [40.0, -38.0], [45.5, -43.5]],
	["r2_F_terrace_low", [38.0, -31.0], [31.0, -33.0]],
	["r2_G_vents", [37.0, -36.0], [33.0, -41.5]],
]


func _ready() -> void:
	var rid := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "r1"
	var views: Array = VIEWS_R2 if rid == "r2" else VIEWS
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build(rid, false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 1.4
	own.omni_range = 14.0
	add_child(own)
	for _i in 90:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/lava"))
	for v in views:
		var c: Array = v[1]
		var t: Array = v[2]
		var cf := r.floor_physical(c[0], c[1], 17.0 if rid == "r2" else 11.0)
		var tf := r.floor_physical(t[0], t[1], 17.0 if rid == "r2" else 11.0)
		cam.global_position = Vector3(c[0], cf.y + 2.2, c[1])
		cam.look_at(Vector3(t[0], tf.y + 0.4, t[1]))
		own.global_position = cam.global_position
		for _f in 10:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/lava/%s.png" % v[0]))
	get_tree().quit()
