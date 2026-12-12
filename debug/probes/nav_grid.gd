extends Node
## Navigointiruudukko: tulostaa lattian korkeuden (F) ja navigointiverkon lähimmän pisteen korkeuden (N, ero merkitty) ruudukkona. Käyttö: godot --headless --path . debug/probes/nav_grid.tscn -- <x0> <x1> <z0> <z1> [askel]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var done := [false]
	(w.get("region") as Region).build_finished.connect(func() -> void: done[0] = true)
	var g := 0
	while not done[0] and g < 6000:
		g += 1
		await get_tree().physics_frame
	for _i in 30:
		await get_tree().physics_frame
	var reg := w.get("region") as Region
	var map := reg.get_world_3d().navigation_map
	var st := float(a[4]) if a.size() > 4 else 1.0
	var z := float(a[2])
	while z <= float(a[3]):
		var line := "z=%5.1f " % z
		var x := float(a[0])
		while x <= float(a[1]):
			var f := reg.floor_near(x, z, float(a[5]) if a.size() > 5 else 6.0)
			var cp := NavigationServer3D.map_get_closest_point(map, Vector3(x, f.y + 0.1, z))
			var off := Vector2(cp.x - x, cp.z - z).length()
			line += " %5.1f%s" % [f.y, ("*" if off > 0.6 else ("~" if absf(cp.y - f.y) > 0.4 else " "))]
			x += st
		print(line)
		z += st
	get_tree().quit()
