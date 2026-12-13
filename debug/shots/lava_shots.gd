extends Node3D
## Developer tool: shots of the lava valley in r1 into debug/output/lava/. godot --path . debug/shots/lava_shots.tscn   (windowed)

const VIEWS := [
	["A_hilltop", [50.0, 28.0], [54.0, 16.0]],
	["B_slope", [56.0, 22.0], [54.0, 10.0]],
	["C_basin", [57.0, 10.0], [53.0, -3.0]],
	["D_middle", [55.0, 3.0], [55.0, 16.0]],
	["E_pool", [57.0, -9.0], [53.0, 2.0]],
	["F_west_fall", [56.0, 13.0], [46.0, 13.0]],
	["G_north_terrace", [56.0, 18.0], [47.0, 24.0]],
	["H_east_terrace", [52.0, 8.0], [61.0, 3.0]],
	["I_south", [52.0, -5.0], [61.0, -10.0]],
]

const VIEWS_R2 := [
	["r2_A_head", [44.0, -41.0], [37.0, -33.0]],
	["r2_B_mid", [40.0, -40.0], [36.0, -31.0]],
	["r2_C_basin", [35.5, -27.0], [39.0, -37.0]],
	["r2_D_craters", [39.0, -30.0], [31.0, -40.0]],
	["r2_E_fall", [36.0, -34.0], [36.0, -46.0]],
	["r2_F_south", [40.0, -36.0], [29.0, -23.0]],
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
