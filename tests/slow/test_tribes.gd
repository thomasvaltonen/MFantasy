extends GutTest
## Heimopesät (data/tribes.json): jättiläisen kansa asuu sen ympärillä, ja jättiläisen karjaisu hälyttää koko kansan.

var _region: Region


func before_each() -> void:
	GameState.new_world(7)
	GameState.new_run()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	_region = Region.new()
	vp.add_child(_region)
	var frames := 0
	var done := [false]
	_region.build_finished.connect(func() -> void: done[0] = true)   # ennen rakennusta: tahdistettu rakennus lähettää signaalin heti (muuten odotettiin 3000 ruutua ja naapurit ehtivät tappaa kansalaisia)
	_region.build("r3", false)
	while not done[0] and frames < 3000:
		frames += 1
		await get_tree().physics_frame


func _members(gid: String) -> Array:
	var out: Array = []
	for c in _region.get_children():
		if c is Enemy and (c as Enemy).has_meta("tribe_of") and str((c as Enemy).get_meta("tribe_of")) == gid:
			out.append(c)
	return out


func _giant(gid: String) -> Enemy:
	for c in _region.get_children():
		if c is Enemy and (c as Enemy).has_meta("giant_id") and str((c as Enemy).get_meta("giant_id")) == gid:
			return c
	return null


func _head(key: String) -> Enemy:
	for c in _region.get_children():
		if c is Enemy and (c as Enemy).has_meta("tribe_leader") and str((c as Enemy).get_meta("tribe_leader")) == key:
			return c
	return _giant(key)


func test_each_giant_has_its_tribe_around() -> void:
	for gid in ["g1", "web"]:
		var g := _head(gid)
		assert_not_null(g, "jättiläinen " + gid)
		var m := _members(gid)
		assert_gt(m.size(), 4, "kansaa on jättiläisen ympärillä: " + gid)
		for e in m:
			assert_lt(Vector2(e.global_position.x - g.global_position.x, e.global_position.z - g.global_position.z).length(), 75.0, "kansalainen heimopesän alueella")
			assert_false((e as Enemy).dormant, "kansalainen on hereillä")


func test_tribe_has_chambers_with_roles_and_dressing() -> void:
	for gid in ["g1", "web"]:
		var roles := {}
		for e in _members(gid):
			roles[str((e as Enemy).get_meta("tribe_role"))] = true
		for role in ["inner", "young", "guards", "gatherers"]:
			assert_true(roles.has(role), "%s: kammiotehtävä %s" % [gid, role])
	assert_gt(_region.get_node("TribeDress").get_child_count(), 30, "munat, luut ja seitit")


func test_giant_roar_alarms_the_whole_tribe_once() -> void:
	var g := _head("web")
	var m := _members("web")
	assert_gt(m.size(), 0)
	for e in m:
		assert_ne((e as Enemy).state, Enemy.S.CHASE)
	g.roar()
	for e in m:
		assert_eq((e as Enemy).state, Enemy.S.CHASE, "karjaisu hälyttää kansalaiset")
	for e in _members("g1"):
		assert_ne((e as Enemy).state, Enemy.S.CHASE, "toisen jättiläisen kansa ei kuule")


func test_fallen_tribe_member_is_remembered() -> void:
	var m := _members("g1")
	var n := m.size()
	var victim: Enemy = m[0]
	var sid := str(victim.get_meta("sentinel_id"))
	_region._on_enemy_killed(victim)
	assert_true(sid in (GameState.world.region("r3")["sentinels_dead"] as Array))


func test_giant_is_calm_and_its_tribe_unalarmed_until_it_is_angered() -> void:
	var g := _giant("g1")
	assert_false(g.dormant)
	assert_false(g.provoked)
	var start := g.global_position
	g.giant.phase = "walk"
	g.giant._phase_t = 99.0
	for _i in 240:
		g.giant._phase_t = 99.0
		g.giant.tick_calm(1.0 / 60.0)
		g.move_and_slide()
		await get_tree().physics_frame
	assert_gt(g.global_position.distance_to(start), 0.5, "it moves about its home")
	assert_lt(g.global_position.distance_to(g.presence_anchor), float(g.cfg["attention"]["leash_m"]), "and stays near it")
	for e in _members("g1"):
		assert_ne((e as Enemy).state, Enemy.S.CHASE)
	g.giant.anger()
	for e in _members("g1"):
		assert_eq((e as Enemy).state, Enemy.S.CHASE, "the roar comes with anger")
