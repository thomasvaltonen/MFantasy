extends Node3D
## Kehittäjätyökalu: kuvat jokaisen pesähuoneen kynnykseltä (kaukaa, keskimatkalta, ovelta) ja sisältä kansioon debug/nests/.
## Käyttö: godot --path . debug/nest_shots.tscn -- [alue]   (oletus r1)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rid: String = args[0] if args.size() > 0 else "r1"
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
	own.light_energy = 0.9
	own.omni_range = 7.0
	add_child(own)
	for _i in 30:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/nests"))
	for nr in r.def.get("nest_rooms", []):
		var c := Vector3(nr["pos"][0], nr["pos"][1], nr["pos"][2])
		var out := {"+x": Vector3(1, 0, 0), "-x": Vector3(-1, 0, 0), "+z": Vector3(0, 0, 1), "-z": Vector3(0, 0, -1)}[str(nr["door"])] as Vector3
		var half := float(nr["along"]) * 0.5 + 2.0
		var door_p := c + out * half
		var shots := {
			"far": [door_p + out * float(nr["approach"]) * 0.95, door_p + out * 4.0],
			"mid": [door_p + out * float(nr["approach"]) * 0.5, door_p],
			"door": [door_p + out * 3.5, c],
			"inside_a": [c + out * (half - 3.5), c - out * 3.0],
			"inside_b": [c - out * 2.0, door_p],
		}
		for k in shots:
			var s: Array = shots[k]
			var p: Vector3 = s[0]
			var fl: Vector3 = r.floor_near(p.x, p.z, c.y + 3.0)
			cam.global_position = Vector3(p.x, fl.y + 1.5, p.z)
			var t: Vector3 = s[1]
			cam.look_at(Vector3(t.x, fl.y + 1.4, t.z))
			own.global_position = cam.global_position
			for _f in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/nests/%s_%s_%s.png" % [rid, str(nr["kind"]), k]))
	get_tree().quit()
