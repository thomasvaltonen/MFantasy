extends Node
## Developer tool: prints the cave floor height on a grid. godot --headless --path . debug/probes/floor_grid.tscn -- <region> <x0> <x1> <z0> <z1> [step] [hint]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rid: String = a[0]
	var x0 := float(a[1]); var x1 := float(a[2]); var z0 := float(a[3]); var z1 := float(a[4])
	var step := float(a[5]) if a.size() > 5 else 2.0
	var hint := float(a[6]) if a.size() > 6 else 11.0
	GameState.new_world(99)
	GameState.new_run(1)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	for _i in 20:
		await get_tree().physics_frame
	var header := "z\\x  "
	var x := x0
	while x <= x1:
		header += "%5.0f" % x
		x += step
	print(header)
	var z := z0
	while z <= z1:
		var row := "%5.0f" % z
		x = x0
		while x <= x1:
			var f := r.floor_physical(x, z, hint)
			row += "    ." if f.y == -INF else "%5.1f" % f.y
			x += step
		print(row)
		z += step
	get_tree().quit()
