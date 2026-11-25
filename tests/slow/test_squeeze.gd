extends GutTest
## Aloitusalueen aarrehuoneen ahdas ryömintäkäytävä (gen_regions.js squeeze): pieni muoto (koko enintään 1,06) mahtuu läpi, iso (1,19 ja yli) ei.

var _region: Region


func before_each() -> void:
	GameState.new_world(7)
	GameState.new_run()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	_region = Region.new()
	vp.add_child(_region)
	_region.build("r1", false)
	var frames := 0
	var done := [false]
	_region.build_finished.connect(func() -> void: done[0] = true)
	while not done[0] and frames < 3000:
		frames += 1
		await get_tree().physics_frame
	for _i in 3:
		await get_tree().physics_frame


## Palauttaa ensimmäisen esteen etäisyyden ovelta (m) tai -1, jos kapseli mahtuu koko reitin.
func _blocked_at(size: float) -> float:
	var info: Dictionary = (_region.def["sites"]["rooms"] as Array)[0]
	var tr: Dictionary = (_region.def["treasure_rooms"] as Array)[0]
	var hall := Vector2(float(info["hall"][0]), float(info["hall"][1]))
	var door_off := {"+x": Vector2(1, 0), "-x": Vector2(-1, 0), "+z": Vector2(0, 1), "-z": Vector2(0, -1)}[str(tr["door"])] as Vector2
	var half := (float(tr["w"]) if door_off.y == 0.0 else float(tr["d"])) * 0.5
	var door := Vector2(float(tr["pos"][0]), float(tr["pos"][2])) + door_off * (half + 0.2)
	var len := door.distance_to(hall)
	var dir := (hall - door) / len
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3 * size
	cap.height = 1.0 * size
	var space := _region.get_world_3d().direct_space_state
	var d := 2.5   # oviaukon kehyksen ohi
	var fy := float(tr["pos"][1])
	while d < len * 0.9:
		var p := door + dir * d
		var g := _region.floor_physical(p.x, p.y, fy + 3.0)
		if g.y != -INF:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, g.y + 0.5 * size + 0.04, p.y))
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty():
				return d
		d += 0.25
	return -1.0


func test_probe_open_hall_is_free() -> void:
	var info: Dictionary = (_region.def["sites"]["rooms"] as Array)[0]
	var hall := Vector2(float(info["hall"][0]), float(info["hall"][1]))
	var tr: Dictionary = (_region.def["treasure_rooms"] as Array)[0]
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.0
	var g := _region.floor_physical(hall.x, hall.y, float(tr["pos"][1]) + 3.0)
	print("PROBE hall floor ", g)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, Vector3(hall.x, g.y + 0.54, hall.y))
	q.collision_mask = 1
	var hits := _region.get_world_3d().direct_space_state.intersect_shape(q, 4)
	print("PROBE hits ", hits.size())
	assert_true(hits.is_empty(), "avoin sali on vapaa")


func test_only_small_forms_fit_through_the_crawl() -> void:
	var res := {}
	for s in [0.88, 1.0, 1.06, 1.19, 1.53, 1.85]:
		res[s] = _blocked_at(s)
	print("SQUEEZE ", res)
	for s in [0.88, 1.0, 1.06]:
		assert_eq(res[s], -1.0, "koko %.2f mahtuu" % s)
	for s in [1.19, 1.53, 1.85]:
		assert_ne(res[s], -1.0, "koko %.2f ei mahdu" % s)
