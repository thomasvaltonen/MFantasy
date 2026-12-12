extends Node
## Kameran toisto raportin 18:29:19 mukaan: pelaaja matalan kallioulokkeen alla, kamera ei saa päätyä kallion sisään.
## Käyttö: godot --headless --path . debug/probes/cam_repro.tscn -- [alue]
func _ready() -> void:
	var rid := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "r1"
	GameState.new_world(105548)
	GameState.world.current_region = rid
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 4:
		await get_tree().physics_frame
	var p: Player = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	var reg: Region = (w as World).region
	var sdf: CaveSdf = reg.cave.sdf
	var spots: Array = []
	var x := sdf.bounds_min.x + 2.0
	while x < sdf.bounds_max.x - 2.0:
		var z := sdf.bounds_min.z + 2.0
		while z < sdf.bounds_max.z - 2.0:
			var fp: Vector3 = reg.floor_at(x, z)
			if fp.y != -INF:
				# matala katto: ilma loppuu 1,4–2,6 m lattian yläpuolella
				var ceil_h := -1.0
				var h := 0.4
				while h < 4.0:
					if sdf.air(fp + Vector3(0, h, 0)) > 0.0:
						ceil_h = h
						break
					h += 0.1
				if ceil_h >= 1.9 and ceil_h < 2.8 and sdf.air(fp + Vector3(0, 0.9, 0)) < -0.3:   # oikea tila, ei hiushalkeama   # pelaajan kapselin (1,6 m) mahtuu alle
					spots.append([fp, ceil_h])
			z += 2.0
		x += 2.0
	print("matalia kattokohtia: ", spots.size())
	var bad := 0
	var worst := -99.0
	var tested := 0
	var step := maxi(1, spots.size() / 40)
	for i in range(0, spots.size(), step):
		var fp: Vector3 = spots[i][0]
		for yaw in [0.0, 1.57, 3.14, 4.71]:
			for pitch in [-0.5, 0.2]:
				p.global_position = fp + Vector3(0, 0.15, 0)
				p.velocity = Vector3.ZERO
				p._yaw = yaw
				p._pitch = pitch
				p._cam_pivot.global_position = p.global_position + Vector3(0, p._cam_h, 0)
				for _k in 3:
					await get_tree().physics_frame
					await get_tree().process_frame
				var cam := p._camera.global_position
				var a := sdf.air(cam)
				tested += 1
				worst = maxf(worst, a)
				if a > -0.05:
					bad += 1
					if bad <= 6:
						print("KALLION SISÄLLÄ kamera ", cam.snapped(Vector3(0.01, 0.01, 0.01)), " ilma ", snappedf(a, 0.01), " lattia ", fp.snapped(Vector3(0.1, 0.1, 0.1)), " katto ", snappedf(spots[i][1], 0.1), " yaw ", yaw, " pitch ", pitch)
	print("testattuja ", tested, " kallion sisällä ", bad, " suurin ilma-arvo ", snappedf(worst, 0.01))
	get_tree().quit()
