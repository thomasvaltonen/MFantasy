extends GutTest
## Uimaallas aloituskammiossa: pelaaja kelluu pinnalla syvässä vedessä, ei hyökkää uidessaan ja pääsee rannalle.

var room: Node3D
var player: Player


func after_each() -> void:
	GameState.dry_start = true
	RunState.start_form = "goblin_weak"


func before_each() -> void:
	RunState.start_form = "goblin_baby"   # the real game starts as the baby goblin
	GameState.dry_start = false   # these tests need the real start at the bottom of the pool
	Intro.prologue_enabled = false
	GameState.new_world(1234)
	GameState.intro_pending = false
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var frames := 0
	while get_tree().get_first_node_in_group("player") == null and frames < 4000:   # _build_done asettuu vain intron polulla
		frames += 1
		await get_tree().physics_frame
	for _i in 30:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.air = 1.0
	player.air_armed = true


func _pool() -> Dictionary:
	return (DataDB.region_def("r1")["cave"]["water"] as Array).back()


func test_player_floats_at_the_surface_in_deep_water() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 1.5, c.y)
	for _i in 90:
		await get_tree().physics_frame
	assert_true(player.swimming, "uimassa")
	assert_lt(player.global_position.y, float(w["y"]) - Player.SWIM_DEPTH + 0.3, "ei nouse veden yläpuolelle")
	player._start_attack("light")
	assert_ne(player.state, Player.State.ATTACK, "ei hyökkäystä uidessa")


func test_player_can_leave_the_pool_on_foot() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 1.5, c.y)
	for _i in 60:
		await get_tree().physics_frame
	var best_out := false
	# kokeillaan neljää suuntaa: vähintään yhdestä pääsee rannalle (uinti pysähtyy)
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		player.global_position = Vector3(c.x, float(w["y"]) - 0.8, c.y)
		player.velocity = Vector3.ZERO
		for _i in 40:
			await get_tree().physics_frame
		for _i in 420:
			player.velocity.x = dir.x * 2.0
			player.velocity.z = dir.y * 2.0
			await get_tree().physics_frame
		if not player.swimming and Vector2(player.global_position.x - c.x, player.global_position.z - c.y).length() > float(w["radius"]) * 0.9:
			best_out = true
			break
	assert_true(best_out, "rannalle pääsee")


func test_player_controls_depth_while_swimming() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 3.0, c.y)
	for _i in 20:
		await get_tree().physics_frame
	var y0 := player.global_position.y
	for _i in 30:
		await get_tree().physics_frame
	assert_almost_eq(player.global_position.y, y0, 0.3, "ei nouse itsestään")
	Input.action_press("jump")
	for _i in 60:
		await get_tree().physics_frame
	Input.action_release("jump")
	assert_gt(player.global_position.y, y0 + 0.8, "hyppy nostaa")
	var y1 := player.global_position.y
	Input.action_press("sprint")
	for _i in 60:
		await get_tree().physics_frame
	Input.action_release("sprint")
	assert_lt(player.global_position.y, y1 - 0.8, "juoksu painaa alas")


func test_starts_as_baby_with_swim_animations_and_evolves_at_level_two() -> void:
	assert_true(player.is_baby(), "alussa vauvagoblin")
	assert_eq(player._em_id, "goblin_baby")
	assert_true(player._em.has_anim("swim") and player._em.has_anim("swim_idle"), "vauvalla on uinti-animaatiot")
	var weak_hp := Stats.value(DataDB.balance["stats"], "max_hp", 1)
	assert_lt(player.run.stat("max_hp"), weak_hp * 0.7, "vauva on merkittävästi heikompi")
	player.run.add_xp(100000.0)
	assert_true(player.run.can_evolve(), "tasolla 2 evoluutio on mahdollinen")
	assert_true("goblin_weak" in player.run.available_forms())
	player.global_position = Vector3(-28.0, 10.0, 0.0)   # evoluutio vaatii lattian; käytetään suoraa vaihtoa
	player.run.evolve("goblin_weak")
	for _i in 10:
		await get_tree().physics_frame
	assert_eq(player.run.form_id, "goblin_weak")
	assert_ne(player._em_id, "goblin_baby", "kasvanut tavalliseksi gobliniksi")
	assert_gte(player.run.stat("max_hp"), Stats.value(DataDB.balance["stats"], "max_hp", player.run.progression.level), "heikennys poistuu kasvaessa (kertynyt XP nostaa tasoa heti)")


func test_air_runs_out_under_water_and_refills_at_surface() -> void:
	var w := _pool()
	var c := Vector2(float(w["center"][0]), float(w["center"][1]))
	player.global_position = Vector3(c.x, float(w["y"]) - 4.0, c.y)
	player.velocity = Vector3.ZERO
	for _i in 12:
		await get_tree().physics_frame
	assert_true(player.head_submerged(), "pää veden alla pohjalla")
	var a0 := player.air
	for _i in 120:
		player.velocity.y = 0.0
		await get_tree().physics_frame
	assert_lt(player.air, a0, "ilma kuluu veden alla")
	player.global_position = Vector3(c.x, float(w["y"]) - Player.SWIM_DEPTH, c.y)
	for _i in 200:
		await get_tree().physics_frame
	assert_false(player.head_submerged())
	assert_gt(player.air, 0.95, "ilma palautuu pinnalla")
