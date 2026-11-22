extends GutTest
## Tähtäys: kohde valitaan vain, kun säde osuu sen omaan rajalaatikkoon ja näköyhteys on vapaa.

var root: Node3D


func before_each() -> void:
	root = Node3D.new()
	add_child_autofree(root)


func _box_node(pos: Vector3, size := Vector3(1, 1, 1)) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = Vector3(0, size.y * 0.5, 0)
	n.add_child(mi)
	root.add_child(n)
	n.global_position = pos
	return n


func test_ray_must_hit_the_targets_own_box() -> void:
	var t := _box_node(Vector3(0, 0, -10))
	var o := Vector3(0, 0.5, 0)
	assert_gt(Aim.ray_hit_distance(o, Vector3(0, 0, -1), t, 14.0), 8.0, "suoraan kohti osuu")
	var near_miss := Vector3(0.9, 0, -1).normalized()
	assert_lt(Aim.ray_hit_distance(o, near_miss, t, 14.0), 0.0, "läheltä ohi (alle 6 astetta sivussa, mutta laatikon ulkopuolella) ei osu")
	assert_lt(Aim.ray_hit_distance(o, Vector3(0, 0, -1), t, 5.0), 0.0, "liian kaukana ei osu")


func test_pick_chooses_the_nearest_box_in_line() -> void:
	var far := _box_node(Vector3(0, 0, -12))
	var near := _box_node(Vector3(0, 0, -6))
	var space := root.get_world_3d().direct_space_state
	var got := Aim.pick(Vector3(0, 0.5, 0), Vector3(0, 0, -1), [far, near], 14.0, space)
	assert_eq(got, near, "lähin kohde säteellä")
	var none := Aim.pick(Vector3(0, 0.5, 0), Vector3(1, 0, -0.2).normalized(), [far, near], 14.0, space)
	assert_null(none, "sivulle tähdättäessä ei kohdetta")


func test_wall_blocks_line_of_sight() -> void:
	var t := _box_node(Vector3(0, 0, -10))
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(6, 4, 0.5)
	cs.shape = bs
	wall.add_child(cs)
	root.add_child(wall)
	wall.global_position = Vector3(0, 1, -5)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := root.get_world_3d().direct_space_state
	assert_null(Aim.pick(Vector3(0, 0.5, 0), Vector3(0, 0, -1), [t], 14.0, space), "seinän takana oleva kohde ei ole näköyhteydessä")
	wall.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(Aim.pick(Vector3(0, 0.5, 0), Vector3(0, 0, -1), [t], 14.0, space), t, "ilman seinää kohde valitaan")
