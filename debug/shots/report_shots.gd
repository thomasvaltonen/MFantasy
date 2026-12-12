extends Node3D
## Developer tool: re-shoots F8 reports from their saved camera in the current build, into debug/output/reports/.
## godot --path . debug/shots/report_shots.tscn -- <report folder> [<report folder> ...]   (windowed; one region per run)

func _ready() -> void:
	var folders := OS.get_cmdline_user_args()
	var reports: Array = []
	for f in folders:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://bugreports/%s/report.json" % f))
		if d is Dictionary:
			reports.append([f, d])
	if reports.is_empty():
		get_tree().quit(1)
		return
	GameState.new_world(int(reports[0][1].get("seed", 7)))
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build(str(reports[0][1]["region"]), false)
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
	for _i in 120:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/reports"))
	for entry: Array in reports:
		var d: Dictionary = entry[1]
		var cp: Array = d["camera_pos"]
		var cd: Array = d["camera_dir"]
		cam.global_position = Vector3(cp[0], cp[1], cp[2])
		cam.look_at(cam.global_position + Vector3(cd[0], cd[1], cd[2]))
		var pp: Array = d["player_pos"]
		own.global_position = Vector3(pp[0], float(pp[1]) + 1.5, pp[2])
		for _f in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/reports/%s.png" % entry[0]))
	get_tree().quit()
