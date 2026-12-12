extends Node3D
## Kehittäjätyökalu: kuvat alueesta. Käyttö: godot --path . debug/views/region_view.tscn -- <kuvapohja> <alue> <x,y,z:tx,ty,tz> ...



func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var r := Region.new()
	r.ambient_floor = 0.25
	add_child(r)
	var full: bool = (args[1] as String).begins_with("+")   # +alue: koko sisältö (pesät, arkut, aarrehuoneet)
	var rid: String = (args[1] as String).trim_prefix("+")
	if full:
		GameState.new_world(7)
	r.build(rid, not full)
	if r.outdoor != null:
		print("OUTDOOR ", r.outdoor.stats)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var i := 0
	for spec in args.slice(2):
		var parts := (spec as String).split(":")
		var p := parts[0].split(",")
		var t := parts[1].split(",")
		cam.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		cam.look_at(Vector3(float(t[0]), float(t[1]), float(t[2])))
		for _f in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%d.png" % [args[0], i]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [args[0], i])
		i += 1
	get_tree().quit()
