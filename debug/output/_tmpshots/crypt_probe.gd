extends Node3D
func _ready() -> void:
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build("r1", false)
	for _i in 20:
		await get_tree().process_frame
	var den: DenBarrow = null
	for n in get_tree().get_nodes_in_group("nests"):
		if n is DenBarrow:
			den = n
	print("DEN ", den.global_position, " crypt ", den.leader_home(), " graves ", den._graves.size())
	var c: Array = den.den["crypt"]
	var cv := Vector3(c[0], c[1], c[2])
	print("air at crypt+1 ", r.cave.sdf.air(cv + Vector3(0, 1, 0)), " floor_near ", r.floor_near(cv.x, cv.z, cv.y + 2.0))
	for rp in den.den["ramp"]:
		var v := Vector3(rp[0], rp[1], rp[2])
		print("ramp ", v, " air+1 ", snappedf(r.cave.sdf.air(v + Vector3(0, 1, 0)), 0.01), " floor ", r.floor_near(v.x, v.z, v.y + 2.0))
	for n in den.get_children():
		if n is Node3D and (n as Node3D).global_position.distance_to(den.leader_home()) < 1.0:
			print("crypt holder children ", n.get_child_count())
			for ch in n.get_children():
				print("  ", ch.get_meta("prop_role", ch.get_class()), " ", (ch as Node3D).global_position)
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	var shots := {"side": [cv + Vector3(0, 9, -14), cv], "in": [cv + Vector3(-3, 1.6, 2.5), cv + Vector3(2, 0.6, -2)], "top": [den.global_position + Vector3(0, 30, 6), den.global_position + Vector3(0, 0, 6)]}
	for k in shots:
		cam.global_position = shots[k][0]
		cam.look_at(shots[k][1])
		for _f in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/_tmpshots/crypt_%s.png" % k))
	get_tree().quit()
