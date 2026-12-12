extends Node
## Developer tool: the prop audit (core/prop_audit.gd) of one area with one seed, summed by place, prop and kind, with a sample position each.
## godot --headless --path . debug/runs/prop_summary.tscn -- <area> [seed]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rid: String = args[0] if args.size() > 0 else "r6"
	var seed_v := int(args[1]) if args.size() > 1 else 1000
	GameState.warm_neighbors = false
	GameState.new_world(seed_v)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(rid, false)
	while not done[0]:
		await get_tree().physics_frame
	await get_tree().create_timer(0.4).timeout
	var fs := PropAudit.run(r, r.get_world_3d().direct_space_state)
	var sums := {}
	for f in fs:
		var k := "%s | %s | %s" % [str(f.get("group", "")), f["role"], f["kind"]]
		if not sums.has(k):
			sums[k] = [0, f["pos"], f["depth"], f["other"]]
		sums[k][0] += 1
	var keys := sums.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
	print("PROPS %s seed %d: %d findings" % [rid, seed_v, fs.size()])
	for k in keys.slice(0, 40):
		print("  %4d  %s  e.g. %s depth %.2f %s" % [sums[k][0], k, str((sums[k][1] as Vector3).snapped(Vector3.ONE * 0.1)), float(sums[k][2]), sums[k][3]])
	get_tree().quit()
