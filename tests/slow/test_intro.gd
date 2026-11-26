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
	assert_gt(float(Intro.camera_state(30.0, g)["fill"]), 0.5, "intron oma valo tekee kuvan luettavaksi")
	assert_lt(float(last["fill"]), 0.01, "lopussa ei intron omaa valoa: kuva on pelin kuva")
	assert_lt(float(last["vignette"]), 0.01, "lopussa ei vinjettiä")
	assert_lt(float(last["amb"]), 0.01, "lopussa pelin oma ympäristövalo")


func test_intro_ends_exactly_at_the_game_camera() -> void:
	var r := _build()
	await get_tree().physics_frame
	var ground := r.spawn_point() - Vector3(0, 0.1, 0)
	var last := Intro.camera_state(Intro.LENGTH, ground, Player.START_YAW)
	assert_lt((last["pos"] as Vector3).distance_to(CameraRig.camera_position(ground, 1.0, Player.START_YAW)), 0.02, "viimeinen kohta on pelikameran asento")
	# oikea pelaajakamera samasta paikasta (katse suuntaan yaw 0)
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	for _i in 3:
		await get_tree().physics_frame
	var p: Player = get_tree().get_first_node_in_group("player")
	assert_almost_eq(p._yaw, Player.START_YAW, 0.001, "pelaajan alkukatse on intron loppukatse")
	assert_almost_eq(p._model.rotation.y, Player.START_YAW, 0.001, "hahmo katsoo samaan suuntaan kuin kamera")
	p._pitch = float(CameraRig.params(1.0)["pitch"])
	for _i in 30:
		await get_tree().physics_frame
	var expected := CameraRig.camera_position(p.global_position - Vector3(0, 0.0, 0), 1.0, Player.START_YAW)
	assert_lt(p._camera.global_position.distance_to(expected), 0.6, "pelikamera vastaa intron loppua (%s vs %s)" % [str(p._camera.global_position), str(expected)])


func test_camera_never_enters_geometry_along_the_whole_path() -> void:
	if Intro.panels_enabled:
		pending("the wake-up camera route is retired: after the comic the player starts in the pool (kept for the legacy 3D intro)")
		return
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


# --- Intro pelin omassa maailmassa (ei erillistä latausruutua) ---------------------------------------

func _boot_world_with_intro() -> World:
	GameState.new_world(321)
	GameState.intro_pending = true
	var w: World = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	return w


func _wait_for(cond: Callable, max_frames := 1800) -> bool:
	var n := 0
	while not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return cond.call()


func test_intro_plays_in_the_game_world_and_hands_control_over_without_a_scene_change() -> void:
	var w := _boot_world_with_intro()
	var scene_before := get_tree().current_scene
	assert_true(await _wait_for(func() -> bool: return w.intro != null), "intro alkaa maailman luonnin jälkeen")
	assert_false(w.player._model.visible, "pelaajan malli on piilossa intron aikana (kuvassa on intron oma hahmo)")
	assert_eq(w.player.process_mode, Node.PROCESS_MODE_DISABLED, "pelaaja ei toimi intron aikana")
	assert_false(w.hud.visible, "HUD ei näy intron aikana")
	assert_true(w.player.immortal, "asukkaat eivät vahingoita nukkuvaa hahmoa")
	assert_true(w.intro._cam.current or (w.intro._pro != null and w.intro._pro.cam.current), "intron kamera (tai alkuosan kamera) on käytössä")
	# alueen rakennus jatkuu kuvakohtaisesti intron aikana ja valmistuu
	assert_true(await _wait_for(func() -> bool: return w._build_done, 3600), "alue valmistuu intron aikana")
	# ohitus: silmät kiinni, sitten peli
	w.intro._finish(true)
	assert_true(await _wait_for(func() -> bool: return w._handed_over, 600), "ohjaus siirtyy pelaajalle")
	assert_true(await _wait_for(func() -> bool: return w.player._model.visible, 120))
	assert_true(w.hud.visible)
	assert_ne(w.player.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_false(w.player.immortal)
	assert_true(w.player._camera.current, "pelikamera on käytössä")
	assert_null(w.intro, "intro on poistettu")
	assert_eq(get_tree().current_scene, scene_before, "ei vaihdettu kohtausta")
	for _i in 5:
		await get_tree().process_frame
	assert_eq(get_tree().get_nodes_in_group("player").size(), 1, "yksi pelaaja")


func test_unfinished_area_keeps_eyes_closed_without_loading_text() -> void:
	var w := _boot_world_with_intro()
	assert_true(await _wait_for(func() -> bool: return w.intro != null))
	w.intro._finish(false)   # intro päättyy heti, vaikka alue on kesken
	assert_true(w._eyes_closed or w._build_done, "alue kesken: silmät kiinni")
	# mikään ruudulla oleva ei ole latausteksti tai -palkki
	for l in get_tree().get_nodes_in_group("loading"):
		fail_test("latausnäkymä löytyi")
	for n in w.find_children("*", "ProgressBar", true, false):
		assert_false((n as ProgressBar).is_visible_in_tree() and (n as ProgressBar).modulate.a > 0.1, "ei latauspalkkia")
	assert_true(await _wait_for(func() -> bool: return w._handed_over, 3600), "ohjaus siirtyy, kun alue on valmis")


func test_counters_pause_during_intro_and_resume_after() -> void:
	GameState.new_world(321)
	GameState.intro_pending = true
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	for _i in 6:
		await get_tree().physics_frame
	assert_true(GameState.counters_paused, "laskurit odottavat intron aikana")
	Events.activity.emit("dark", 20.0)
	assert_eq(float(GameState.run.counters.get("dark_seconds", 0.0)), 0.0, "pimeänäkö ei kehity intron aikana")
	var guard := 0
	while GameState.counters_paused and guard < 4000:
		guard += 1
		if w.get("intro") != null:
			(w.get("intro") as Intro)._finish(true)   # ohitus
		await get_tree().physics_frame
	assert_false(GameState.counters_paused, "laskurit alkavat intron jälkeen")
	GameState.counters_paused = false


func test_prologue_hands_over_to_the_waking_intro() -> void:
	var w := _boot_world_with_intro()
	assert_true(await _wait_for(func() -> bool: return w.intro != null))
	var intro: Intro = w.intro
	assert_not_null(intro._pro, "alkuosa alkaa ensin")
	assert_false(intro._veil.visible, "alkuosan aikana ei herätyssumennusta")
	var pro = intro._pro   # IntroPanels (oletus) tai IntroPrologue
	assert_gte(pro.length, 50.0)
	assert_lte(pro.length, 75.0)
	if pro is IntroPrologue:
		for l in pro._lines:
			assert_lt(float((l as Array)[1]), pro.length, "teksti mahtuu alkuosaan")
	pro.t = pro.length - 0.1
	if pro is IntroPanels:
		# sarjakuvan jälkeen ei herätyskohtausta: ohjaus siirtyy pelaajalle heti (uintialoitus)
		assert_true(await _wait_for(func() -> bool: return w._handed_over, 3600), "ohjaus siirtyy pelaajalle sarjakuvan jälkeen")
		return
	assert_true(await _wait_for(func() -> bool: return intro._pro == null, 120), "alkuosa päättyy")
	assert_true(intro._cam.current, "tavallinen herääminen jatkuu intron kamerasta")
	assert_true(intro._veil.visible)
	assert_true(intro._goblin.visible)
	var seam := Intro.PANEL_SEAM_T if pro is IntroPanels else Intro.SEAM_T
	assert_gte(intro._t, seam, "herääminen jatkuu lyhennettynä")
	assert_lt(Intro.LENGTH - seam, 36.0, "lyhennetty herätys (allas, uinti ja nousu) on alle 36 s")
	intro._finish(true)
	assert_true(await _wait_for(func() -> bool: return w._handed_over, 3600), "ohjaus siirtyy pelaajalle")
