extends Node3D
## Developer tool: does the lava leave a way across, and what stands near a point? godot --headless --path . debug/probes/lava_probe.tscn -- <area> [x y z]

const CROSSINGS := {
	"r1": [[[50.0, 28.0], [57.0, 14.0]], [[50.0, 16.0], [59.0, 13.0]], [[50.0, 8.0], [60.0, 8.0]], [[52.0, 26.0], [52.0, -5.0]]],
	"r2": [[[41.0, -43.0], [46.0, -35.0]], [[33.0, -36.0], [42.0, -28.0]], [[44.0, -40.0], [30.0, -24.0]]],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rid := args[0]
	GameState.new_world(167913)
	var r: Region
	if args.size() > 3:   # as in the game: the whole world, the player at the point (some things only World places)
		GameState.world.current_region = rid
		GameState.autosave_enabled = false
		var w: Node = load("res://world/world.tscn").instantiate()
		add_child(w)
		var done := [false]
		for _i in 6:
			await get_tree().physics_frame
		r = w.get("region")
		var p := get_tree().get_first_node_in_group("player") as Player
		p.immortal = true
		for _i in 1200:
			await get_tree().physics_frame
		p.global_position = Vector3(float(args[1]), float(args[2]), float(args[3]))
	else:
		r = Region.new()
		add_child(r)
		r.build(rid, false)
	for _i in 30:
		await get_tree().physics_frame
	var level := 17.0 if rid == "r2" else 11.0
	if r.lava != null:
		var hit := 0
		var total := 0
		for area: Array in r.lava.areas:
			var q: PackedVector2Array = area[0]
			var mid := Vector2.ZERO
			for v in q:
				mid += v / q.size()
			var f := r.floor_physical(mid.x, mid.y, level)
			total += 1
			if f.y > -INF and r.lava.covers(f + Vector3(0, 0.05, 0)):
				hit += 1
		print("areas %d, a body standing at their middle burns in %d" % [total, hit])
		for c: Array in CROSSINGS.get(rid, []):
			var a := r.floor_physical(c[0][0], c[0][1], level)
			var b := r.floor_physical(c[1][0], c[1][1], level)
			for i in r.nav_maps.size():
				var path := NavigationServer3D.map_get_path(r.nav_maps[i], a, b, true)
				var length := 0.0
				var wet := 0
				for k in path.size() - 1:
					length += path[k].distance_to(path[k + 1])
					for s in 10:
						if r.lava.covers(path[k].lerp(path[k + 1], s / 10.0)):
							wet += 1
				var short_by := path[path.size() - 1].distance_to(b) if path.size() > 0 else -1.0
				print("cross %s->%s class %d: straight %.1f path %.1f ends %.1f short, lava samples %d" % [c[0], c[1], i, a.distance_to(b), length, short_by, wet])
	if args.size() > 3:
		var at := Vector3(float(args[1]), float(args[2]), float(args[3]))
		for n in get_tree().root.find_children("*", "Node3D", true, false):
			var nd := n as Node3D
			if nd.global_position.distance_to(at) < 1.6:
				print("node: ", nd.get_path(), " ", nd.get_class(), " ", nd.global_position, " ", nd.get_groups())
			var mi := nd as MeshInstance3D
			if mi != null and mi.mesh != null:
				var box := mi.global_transform * mi.mesh.get_aabb()
				if box.size.length() < 8.0 and box.grow(0.6).has_point(at):
					print("mesh: ", mi.get_path(), " size ", box.size, " centre ", box.get_center(), " ", mi.mesh.get_class(), " ", mi.mesh.resource_path)
	get_tree().quit()
