extends Node3D
## Kehittäjätyökalu: kuvat testisalista. Käyttö: godot --path . debug/views/hall_view.tscn -- <kuvapohja> <x,y,z:tx,ty,tz> ...

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var base: String = args[0]
	var hall := TestHall.new()
	hall.spawn_player = false
	add_child(hall)
	await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var i := 0
	for spec in args.slice(1):
		var parts := (spec as String).split(":")
		var p := parts[0].split(",")
		var t := parts[1].split(",")
		cam.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		cam.look_at(Vector3(float(t[0]), float(t[1]), float(t[2])))
		for _f in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%d.png" % [base, i]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [base, i])
		i += 1
	get_tree().quit()
