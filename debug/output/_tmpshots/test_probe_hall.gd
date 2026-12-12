extends GutTest
func test_probe() -> void:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r4", false)
	for _i in 3:
		await get_tree().physics_frame
	var space := r.get_world_3d().direct_space_state
	for p in [Vector2(-50, 10), Vector2(-54.5, 13.4), Vector2(-45.5, 13), Vector2(-60, 10), Vector2(-40, 10)]:
		var from := Vector3(p.x, 12.0, p.y)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -12, 0), 1)
		var ex: Array[RID] = []
		var s := ""
		for k in 15:
			q.exclude = ex
			var h := space.intersect_ray(q)
			if h.is_empty():
				break
			var n := h["collider"] as Node
			s += "%s(%s)@%.2f | " % [n.name, n.get_parent().name if n.get_parent() else "", (h["position"] as Vector3).y]
			ex.append(h["rid"])
		print("PROBE ", p, " floor_at ", r.floor_at(p.x, p.y), " hits: ", s)
	pass_test("ok")
