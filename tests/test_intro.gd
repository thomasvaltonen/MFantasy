extends GutTest
## Intro: herääminen (30–60 s), kamera ei koskaan mene geometrian sisään, päättyy täsmälleen pelikameran asentoon, aistit palaavat vähitellen.

func _build() -> Region:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(str(DataDB.regions["start_region"]), false)
	return r


func test_length_and_senses_return_gradually() -> void:
	assert_gte(Intro.LENGTH, 30.0)
	assert_lte(Intro.LENGTH, 60.0)
	var g := Vector3.ZERO
	var first := Intro.camera_state(0.0, g)
	var mid := Intro.camera_state(20.0, g)
	var last := Intro.camera_state(Intro.LENGTH, g)
	assert_lt(float(first["bright"]), 0.1, "alku on lähes pimeä")
	assert_gt(float(first["blur"]), 4.0, "alku on sumea")
	assert_lt(float(mid["blur"]), float(first["blur"]))
	assert_lt(float(last["blur"]), 0.01, "loppu on terävä")
	assert_almost_eq(float(last["bright"]), 1.0, 0.01)
	assert_lt(float((Intro.SOUNDS[0] as Array)[0]), 3.0, "äänet tulevat ensin")
	assert_gt(float(Intro.camera_state(3.0, g)["blur"]), 4.0, "kuva on vielä sumea, kun äänet alkavat")
	assert_gt(float(last["fill"]), 0.5, "intron oma valo tekee kuvan luettavaksi")


func test_intro_ends_exactly_at_the_game_camera() -> void:
	var r := _build()
	await get_tree().physics_frame
	var ground := r.spawn_point() - Vector3(0, 0.1, 0)
	var last := Intro.camera_state(Intro.LENGTH, ground)
	assert_lt((last["pos"] as Vector3).distance_to(CameraRig.camera_position(ground, 1.0, 0.0)), 0.02, "viimeinen kohta on pelikameran asento")
	# oikea pelaajakamera samasta paikasta (katse suuntaan yaw 0)
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	for _i in 3:
		await get_tree().physics_frame
	var p: Player = get_tree().get_first_node_in_group("player")
	p._yaw = 0.0
	p._pitch = float(CameraRig.params(1.0)["pitch"])
	for _i in 30:
		await get_tree().physics_frame
	var expected := CameraRig.camera_position(p.global_position - Vector3(0, 0.0, 0), 1.0, 0.0)
	assert_lt(p._camera.global_position.distance_to(expected), 0.6, "pelikamera vastaa intron loppua (%s vs %s)" % [str(p._camera.global_position), str(expected)])


func test_camera_never_enters_geometry_along_the_whole_path() -> void:
	var r := _build()
	for _i in 3:
		await get_tree().physics_frame
	var ground := r.spawn_point() - Vector3(0, 0.1, 0)
	var space := r.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = Intro.CAM_RADIUS
	var bad: Array = []
	var t := 0.0
	while t <= Intro.LENGTH:
		var pos: Vector3 = Intro.camera_state(t, ground)["pos"]
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis.IDENTITY, pos)
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			bad.append("t=%.1f törmäys (%s)" % [t, str(pos)])
		if r.cave.sdf.air(pos) > -0.3:
			bad.append("t=%.1f kallion sisällä/rajalla (air %.2f)" % [t, r.cave.sdf.air(pos)])
		t += 0.1
	assert_eq(bad.size(), 0, "kamerareitti: %s" % str(bad.slice(0, 6)))
