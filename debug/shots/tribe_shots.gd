extends Node3D
## Kehittäjätyökalu: kuvat tiloista asukkaineen (heimopesät, siirtokunnat) -> debug/output/tribes/<alue>_<tila>.png.
## Käyttö (ikkunallinen): godot --path . debug/shots/tribe_shots.tscn -- r2 L,X,H

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rid: String = a[0] if a.size() > 0 else "r2"
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	GameState.new_world(7)
	GameState.warm_neighbors = false
	GameState.world.current_region = rid
	var r := Region.new()
	r.ambient_floor = 0.35
	add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(rid)
	while not done[0]:
		await get_tree().process_frame
	r.process_mode = Node.PROCESS_MODE_DISABLED   # asukkaat pysyvät syntypaikoillaan
	for n in get_tree().get_nodes_in_group("giants"):
		print("GIANT ", (n as Enemy).monster_id, " ", (n as Node3D).global_position.snappedf(0.1))
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.9, 0.75)
	own.light_energy = 3.0
	own.omni_range = 30.0
	add_child(own)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/tribes"))
	var spaces: Dictionary = r.def["spaces"]
	var ids: Array = Array(a[1].split(",")) if a.size() > 1 else spaces.keys()
	for k in ids:
		var h: Array = spaces[k]["hall"]
		var e: Array = spaces[k]["entrance"]["pos"]
		var c := r.floor_near(float(h[0]), float(h[2]), float(h[1]) + 1.0)
		var from := Vector3(e[0], e[1] + 3.0, e[2])
		from = from + (from - c).normalized() * 2.0
		cam.global_position = from
		cam.look_at(c + Vector3(0, 0.8, 0))
		own.global_position = (from + c) * 0.5 + Vector3(0, 2.0, 0)
		for _f in 10:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/tribes/%s_%s.png" % [rid, k]))
		print("SHOT ", k)
	get_tree().quit()
