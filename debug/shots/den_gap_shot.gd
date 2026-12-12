extends Node3D
## Developer tool: camera shots. Usage: godot --path . debug/shots/den_gap_shot.tscn -- <png prefix> [region "x,y,z>x,y,z" ...] (default: the closed pool/den passage in r1)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.5
	add_child(r)
	var rid: String = a[1] if a.size() > 1 else "r1"
	r.build(rid, false)
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = 200.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.9, 0.75)
	own.light_energy = 3.0
	own.omni_range = 30.0
	add_child(own)
	for _i in 8:
		await get_tree().process_frame
	var shots := [[Vector3(-27, 8.0, 3.0), Vector3(-27, 8.0, 14.0)], [Vector3(-27, 12.0, -3.0), Vector3(-27, 8.0, 12.0)], [Vector3(-27, 7.0, 20.0), Vector3(-27, 7.0, 8.0)]]
	if a.size() > 2:   # custom: "x,y,z>x,y,z" pairs
		shots = []
		for k in range(2, a.size()):
			var q: PackedStringArray = a[k].split(">")
			var p0 := q[0].split_floats(","); var p1 := q[1].split_floats(",")
			shots.append([Vector3(p0[0], p0[1], p0[2]), Vector3(p1[0], p1[1], p1[2])])
	for i in shots.size():
		cam.global_position = shots[i][0]
		own.global_position = cam.global_position
		cam.look_at(shots[i][1])
		for _f in 6:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%d.png" % [a[0], i]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i])
	get_tree().quit()
