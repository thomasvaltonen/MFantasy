extends Node
## Leijuvien/uppoavien osien tarkistus pelaajan raportin siemenellä. Käyttö: godot --headless --path . debug/float_probe.tscn -- <siemen> [alue]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var seed_v := int(a[0]) if a.size() > 0 else 1
	var rid := a[1] if a.size() > 1 else "r1"
	GameState.new_world(seed_v)
	GameState.world.current_region = rid
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 8:
		await get_tree().physics_frame
	var reg: Region = (w as World).region
	var space := reg.get_world_3d().direct_space_state
	var bad := 0
	var total := 0
	var stack: Array = [reg]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var nd := n as Node3D
		if nd == null or not nd.is_inside_tree() or not (nd.has_meta("grounded") or str(nd.get_meta("prop_role", "")) in ["bone", "skull", "rib"]):
			continue
		var bb := Placement.bounds_of(nd)
		if bb.size == Vector3.ZERO:
			continue
		total += 1
		var c := bb.get_center()
		var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, bb.position.y + 0.6, c.z), Vector3(c.x, bb.position.y - 6.0, c.z), 1)
		var hit := space.intersect_ray(q)
		var gap := 99.0
		if not hit.is_empty():
			gap = bb.position.y - (hit["position"] as Vector3).y
		if gap > 0.12 or gap < -0.2:
			bad += 1
			if bad <= 25:
				print("RAKO %.2f  %s grounded=%s pos %s  polku %s" % [gap, str(nd.get_meta("prop_role", nd.name)), str(nd.has_meta("grounded")), nd.global_position.snapped(Vector3(0.1, 0.1, 0.1)), str(nd.get_path()).substr(maxi(0, str(nd.get_path()).length() - 70))])
	print("TARKISTETTU ", total, " virheitä ", bad)
	get_tree().quit()
