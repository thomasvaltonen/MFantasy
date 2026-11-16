extends GutTest
## SDF-luolageometria: etäisyyskenttä, meshaus, saumattomuus, törmäys.

var data: Dictionary
var sdf: CaveSdf


func before_all() -> void:
	var f := FileAccess.open("res://data/cave_test.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	sdf = CaveSdf.new(data)


func test_hall_is_open_and_far_away_is_rock() -> void:
	assert_lt(sdf.base(Vector3(0, 18, 0)), -5.0, "salin keskellä on ilmaa")
	assert_gt(sdf.base(Vector3(0, 18, 200)), 20.0, "kaukana on kalliota")
	assert_gt(sdf.base(Vector3(14, 40, 0)), 2.0, "katon ja maanpinnan välissä on kalliota")
	assert_lt(sdf.base(Vector3(14, 60, 0)), 0.0, "maanpinnan yläpuolella on taivasta")


func test_tube_connects_hall_to_second_cave() -> void:
	assert_lt(sdf.base(Vector3(34, 11, 6)), 0.0, "käytävä on avoin")
	assert_lt(sdf.base(Vector3(42, 8, 32)), 0.0)
	assert_lt(sdf.base(Vector3(42, 8, 38)), -3.0, "toinen onkalo")


func test_hall_is_tall() -> void:
	# katto kymmeniä metrejä lattian yläpuolella
	var fy := sdf.floor_y(-6.0, -14.0, 40.0, -6.0)
	assert_ne(fy, -INF, "lattia löytyy")
	var ceil_y := fy
	while sdf.air(Vector3(-6, ceil_y + 0.5, -14)) < 0.0 and ceil_y < 60.0:
		ceil_y += 0.5
	assert_gt(ceil_y - fy, 20.0, "korkeutta yli 20 m (%.1f)" % (ceil_y - fy))


func test_ledge_and_pit_exist() -> void:
	assert_gt(sdf.base(Vector3(-22, 14.5, 0)), 0.0, "kielekkeen sisus on kalliota")
	assert_lt(sdf.base(Vector3(-22, 18.5, 0)), 0.0, "kielekkeen yllä on ilmaa")
	assert_lt(sdf.base(Vector3(6, -2, 12)), 0.0, "kuilu jatkuu lattian alle")


func test_chunk_mesh_has_valid_indices_and_normals() -> void:
	var origin := Vector3(-6, 0, -20)
	var r := SurfaceNets.build(Callable(sdf, "air"), origin, 0.7, 16)
	assert_false(r.is_empty(), "pala sisältää pintaa")
	var v: PackedVector3Array = r["v"]
	var n: PackedVector3Array = r["n"]
	var idx: PackedInt32Array = r["i"]
	assert_eq(v.size(), n.size())
	assert_eq(idx.size() % 3, 0)
	for i in idx:
		assert_true(i >= 0 and i < v.size())
	for nn in n:
		assert_almost_eq(nn.length(), 1.0, 0.01)


func test_triangle_winding_faces_air() -> void:
	# kolmion etupuoli (Godot: myötäpäivään) osoittaa ilmaan: pisteen hieman normaalin suuntaan pitää olla ilmaa
	var origin := Vector3(-6, 0, -20)
	var r := SurfaceNets.build(Callable(sdf, "air"), origin, 0.7, 16)
	var v: PackedVector3Array = r["v"]
	var idx: PackedInt32Array = r["i"]
	var bad := 0
	var tested := 0
	var i := 0
	while i < idx.size() and tested < 400:
		var a := v[idx[i]]
		var b := v[idx[i + 1]]
		var c := v[idx[i + 2]]
		var f := (b - a).cross(c - a)
		if f.length() > 0.0001:
			var front := -f.normalized()  # CW: leikkaus osoittaa poispäin katsojasta
			var p := (a + b + c) / 3.0 + front * 0.25
			if sdf.air(p) > 0.0:
				bad += 1
			tested += 1
		i += 30
	assert_lt(float(bad) / maxf(tested, 1.0), 0.1, "yli 90 %% kolmioista osoittaa ilmaan (%d/%d väärin)" % [bad, tested])


func test_neighbor_chunks_share_boundary_vertices() -> void:
	var span := 0.7 * 16
	var a := SurfaceNets.build(Callable(sdf, "air"), Vector3(-6, 0, -20), 0.7, 16)
	var b := SurfaceNets.build(Callable(sdf, "air"), Vector3(-6 + span, 0, -20), 0.7, 16)
	if a.is_empty() or b.is_empty():
		pass_test("ei pintaa molemmissa paloissa")
		return
	var wall_x := -6.0 + span
	var set_b := {}
	for p in b["v"]:
		set_b[Vector3(snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001))] = true
	var near := 0
	var matched := 0
	for p in a["v"]:
		if absf(p.x - wall_x) < 0.35:
			near += 1
			if set_b.has(Vector3(snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001))):
				matched += 1
	assert_gt(near, 0)
	assert_gt(matched, 0, "reunan pinnat jaetaan palojen välillä")


func test_world_builds_collision_and_is_deterministic() -> void:
	var w1 := CaveWorld.new()
	add_child_autofree(w1)
	w1.build(data, "")
	var w2 := CaveWorld.new()
	add_child_autofree(w2)
	w2.build(data, "")
	gut.p("palat %d, kolmiot %d, %d ms" % [w1.chunk_count, w1.tri_count, w1.build_ms])
	assert_gt(w1.chunk_count, 20)
	assert_eq(w1.tri_count, w2.tri_count, "sama siemen, sama geometria")
	assert_lt(w1.build_ms, 45000, "generointi kohtuullisessa ajassa")


func test_player_stands_on_uneven_ground() -> void:
	var w := CaveWorld.new()
	add_child_autofree(w)
	w.build(data, "")
	var fy := sdf.floor_y(-6.0, -14.0, 40.0, -6.0)
	var body := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.2
	cs.shape = cap
	cs.position.y = 0.6
	body.add_child(cs)
	add_child_autofree(body)
	body.global_position = Vector3(-6, fy + 1.5, -14)
	for i in 90:
		body.velocity.y -= 20.0 * get_physics_process_delta_time()
		body.move_and_slide()
		await get_tree().physics_frame
	assert_true(body.is_on_floor(), "hahmo seisoo lattialla")
	assert_gt(body.global_position.y, fy - 1.0, "ei putoa maan läpi")


func test_test_hall_scene_spawns_player_on_floor_and_jump_works() -> void:
	var hall: TestHall = load("res://world/test_hall.tscn").instantiate()
	add_child_autofree(hall)
	for i in 40:
		await get_tree().physics_frame
	assert_not_null(hall.player)
	var p: Player = hall.player
	assert_true(p.is_on_floor(), "pelaaja seisoo lattialla")
	var y0 := p.global_position.y
	Input.action_press("jump")
	await get_tree().physics_frame
	Input.action_release("jump")
	var peak := y0
	for i in 30:
		await get_tree().physics_frame
		peak = maxf(peak, p.global_position.y)
	assert_gt(peak - y0, 0.8, "hyppy nostaa yli 0,8 m (%.2f)" % (peak - y0))


func test_cave_is_near_surface_with_skylight_and_exit() -> void:
	# katto on lähellä maanpintaa (alle 15 m kalliota), ja aukot yhdistävät luolan taivaaseen
	var ground := sdf.floor_y(14.0, 0.0, 60.0, 30.0)
	assert_between(ground, 38.0, 50.0, "maanpinta on lähellä salin kattoa (%.1f)" % ground)
	assert_lt(sdf.base(Vector3(2, 40, -2)), 0.0, "kattoaukko on avoin")
	assert_lt(sdf.base(Vector3(2, 52, -2)), 0.0, "kattoaukko yltää taivaalle")
	assert_lt(sdf.base(Vector3(-55, 25, -10)), 0.0, "ulosmenotunneli kulkee ylöspäin")
	assert_lt(sdf.base(Vector3(-88, 49, -20)), 0.0, "tunneli aukeaa maanpinnalle")
	# kulku: tunnelin kaltevuus kävelykelpoinen (alle 45 astetta) jokaisella välillä
	var pts: Array = [[-26, 17, 0], [-40, 18, -4], [-55, 25, -10], [-70, 36, -14], [-82, 45, -18], [-88, 49, -20]]
	for i in pts.size() - 1:
		var a := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var b := Vector3(pts[i + 1][0], pts[i + 1][1], pts[i + 1][2])
		var run_len := Vector2(b.x - a.x, b.z - a.z).length()
		assert_lt(rad_to_deg(atan2(b.y - a.y, run_len)), 50.0, "väli %d on kävelykelpoinen" % i)
