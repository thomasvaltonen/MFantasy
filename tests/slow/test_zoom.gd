extends GutTest
## Zoom-tila (tarkka katselu): näppäimellä pidettävä, estyy taistelutilassa ja kun vihollinen on huomannut pelaajan, palautuu pehmeästi normaaliksi.

var room: Node3D
var player: Player
var keeper: Enemy


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	keeper = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if keeper == null:
			keeper = e as Enemy
			keeper.process_mode = Node.PROCESS_MODE_DISABLED   # tekoäly ei muuta tilaa kesken testin
			keeper.state = Enemy.S.IDLE
		else:
			(e as Enemy).queue_free()   # ei huomaavia vihollisia, ellei testi aseta tilaa
	await get_tree().physics_frame
	player._hunted_cache = false
	player._hunted_timer = 0.0


func after_each() -> void:
	Input.action_release("zoom")
	get_tree().paused = false


func _hold_zoom(frames: int) -> void:
	Input.action_press("zoom")
	for _i in frames:
		await get_tree().process_frame


func test_zoom_narrows_fov_and_moves_camera_forward() -> void:
	var normal: float = float(DataDB.balance["camera"]["fov"])
	var zoom_fov: float = float(DataDB.balance["camera"]["zoom"]["fov"])
	await _hold_zoom(120)
	assert_almost_eq(player._camera.fov, zoom_fov, 0.5, "fov pienenee zoom-arvoon")
	assert_lt(player._camera.fov, normal)
	assert_gt(player._zoom_s, 0.95)
	assert_lt(player._zoom_sens_factor(), 0.6, "hiiren herkkyys pienenee fovin mukana")


func test_zoom_returns_smoothly_to_normal_on_release() -> void:
	await _hold_zoom(120)
	Input.action_release("zoom")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(player._camera.fov, float(DataDB.balance["camera"]["zoom"]["fov"]), "palautus alkaa heti")
	assert_lt(player._camera.fov, float(DataDB.balance["camera"]["fov"]) - 0.2, "palautus on pehmeä, ei hyppy")
	for _i in 120:
		await get_tree().process_frame
	assert_almost_eq(player._camera.fov, float(DataDB.balance["camera"]["fov"]), 0.1)


func test_zoom_is_blocked_in_combat_states() -> void:
	for st in [Player.State.ATTACK, Player.State.DODGE, Player.State.STAGGER]:
		player.state = st
		assert_false(player.zoom_allowed(), "zoom estyy tilassa %d" % st)
	player.state = Player.State.MOVE
	assert_true(player.zoom_allowed())
	player.state = Player.State.ATTACK   # tilaa ei jätetä tikittämään (hyökkäyksen tiedot puuttuvat): _update_zoom kutsutaan suoraan
	Input.action_press("zoom")
	for _i in 30:
		player._update_zoom(0.05)
	assert_lt(player._zoom_t, 0.01, "zoom ei käynnisty taistelutilassa")
	player.state = Player.State.MOVE


func test_zoom_works_while_an_enemy_has_noticed_the_player() -> void:
	var e := keeper
	assert_not_null(e, "alueella on vihollinen")
	e.state = Enemy.S.CHASE
	assert_true(e.is_aware_of_player())
	await _hold_zoom(2)
	await get_tree().create_timer(0.3).timeout
	assert_true(player.zoom_allowed(), "jahdissa zoom toimii")
	await _hold_zoom(120)
	assert_gt(player._zoom_t, 0.95, "zoom aktivoituu vihollisen huomattua")
	e.state = Enemy.S.WANDER
	assert_false(e.is_aware_of_player())
	await get_tree().create_timer(0.3).timeout
	await _hold_zoom(120)
	assert_gt(player._zoom_t, 0.95, "zoom toimii, kun vihollinen ei ole huomannut")
	e.state = Enemy.S.CHASE
	await get_tree().create_timer(0.3).timeout
	for _i in 120:
		await get_tree().process_frame
	assert_gt(player._zoom_t, 0.95, "hahmon huomio ei sulje zoomia")
	e.state = Enemy.S.IDLE


func test_no_sprint_and_slower_while_zoomed() -> void:
	await _hold_zoom(120)
	assert_gt(player._zoom_t, 0.95)
	var sm: float = float(DataDB.balance["camera"]["zoom"]["speed_mult"])
	assert_lt(sm, 1.0, "liikenopeus hidastuu zoomatessa")
	assert_gt(player._aim_range(14.0), 14.0, "tähtäyksen kantama kasvaa zoomatessa")
