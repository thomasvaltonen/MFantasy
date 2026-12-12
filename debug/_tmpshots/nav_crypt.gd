extends Node
func _ready() -> void:
	GameState.new_world(1)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 40:
		await get_tree().physics_frame
	var r: Region = w.region
	var den: DenBarrow = null
	for _k in 3000:
		for n in get_tree().get_nodes_in_group("nests"):
			if n is DenBarrow:
				den = n
		if den != null:
			break
		await get_tree().physics_frame
	for _k in 60:
		await get_tree().physics_frame
	var a := den.global_position + Vector3(2, 0, -2)
	var b := den.leader_home()
	for cls in r.nav_maps.size():
		var m: RID = r.nav_maps[cls]
		var pa := NavigationServer3D.map_get_closest_point(m, a)
		var pb := NavigationServer3D.map_get_closest_point(m, b)
		var path := NavigationServer3D.map_get_path(m, pa, pb, true)
		var ln := 0.0
		for i in range(1, path.size()):
			ln += path[i - 1].distance_to(path[i])
		print("luokka ", cls, " a ", pa, " b ", pb, " (kammio ", b, ") polku ", path.size(), " pituus ", snappedf(ln, 0.1), " loppu ", path[path.size() - 1] if path.size() > 0 else "-")
	var m1: RID = r.nav_maps[1]
	var pa1 := NavigationServer3D.map_get_closest_point(m1, a)
	var pts: Array = [den.global_position + Vector3(-1, 0, 4), den.global_position + Vector3(-2, 0, 6)]
	for rp in den.den["ramp"]:
		pts.append(Vector3(rp[0], rp[1], rp[2]))
	for q in pts:
		var cq := NavigationServer3D.map_get_closest_point(m1, q)
		var path := NavigationServer3D.map_get_path(m1, pa1, cq, true)
		print("L1 kohde ", q.snapped(Vector3(0.1,0.1,0.1)), " lähin ", cq.snapped(Vector3(0.1,0.1,0.1)), " loppu ", (path[path.size() - 1] if path.size() > 0 else Vector3.INF).snapped(Vector3(0.1,0.1,0.1)))
	get_tree().quit()
