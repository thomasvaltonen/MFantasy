extends GutTest
## Pelikamera on lähellä ja matalalla (olkapää, hieman ylöspäin katsova kulma) ja skaalautuu hahmon koon mukaan (arvot datassa).

func test_camera_is_close_low_and_looks_slightly_up() -> void:
	var p := CameraRig.params(1.0)
	assert_lte(float(p["distance"]), 3.0, "kamera on lähellä (aiemmin 4,4 m)")
	assert_lte(float(p["height"]), 1.2, "kamera on matalalla (aiemmin 1,5 m)")
	assert_gt(float(p["pitch"]), 0.0, "katse on hieman ylöspäin")
	assert_lt(float(p["pitch"]), deg_to_rad(15.0))


func test_camera_scales_with_form_size_from_data() -> void:
	var small := CameraRig.params(1.0)
	var big := CameraRig.params(1.6)
	assert_gt(float(big["distance"]), float(small["distance"]))
	assert_gt(float(big["height"]), float(small["height"]))
	var max_scale := 1.0
	for fid in DataDB.forms:
		max_scale = maxf(max_scale, float(DataDB.forms[fid].get("size", DataDB.forms[fid]["appearance"].get("scale", 1.0))))
	assert_gt(max_scale, 1.3, "evoluutiot kasvattavat hahmoa")
	assert_lt(float(CameraRig.params(max_scale)["distance"]), 5.0, "suurimmallakin muodolla kamera pysyy kohtuullisena")


func test_player_camera_uses_the_rig_and_resizes_smoothly() -> void:
	GameState.new_world(1234)
	var room: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 5:
		await get_tree().physics_frame
	var p: Player = get_tree().get_first_node_in_group("player")
	await get_tree().process_frame
	assert_almost_eq(p._cam_dist, float(CameraRig.params(1.0)["distance"]), 0.05)
	assert_lte(p._spring.spring_length, p._cam_dist + 0.001, "jousen pituus on enintään nimellinen (kallio voi lyhentää sitä)")
	assert_lt(p._camera.global_position.y - p.global_position.y, 1.4, "kamera on enintään olkapään korkeudella")
	p.camera_mult = 1.8
	for _i in 300:
		await get_tree().process_frame
	var want := float(CameraRig.params(p._form_scale(), 1.8 * p._form_camera("camera_mult"))["distance"]) + p._cam_extra   # muodon oma kerroin ja ison olennon lisäetäisyys mukana
	assert_almost_eq(p._cam_dist, want, 0.1, "kertoimen vaihto näkyy (nimellinen etäisyys; jousen pituus voi olla seinän rajaama)")
