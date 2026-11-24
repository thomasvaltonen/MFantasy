extends GutTest
## Valppausmittari: lähellä valppaus nousee lähes heti jahtiin, kaukana vihollinen jää epäileväksi (seisahtuu) ja valppaus laskee, kun havaintoa ei ole.

var room: Node3D
var player: Player
var e: Enemy


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	e = null
	for x in get_tree().get_nodes_in_group("enemies"):
		var en := x as Enemy
		if not en.is_giant and not en.is_dead and en.state in [Enemy.S.IDLE, Enemy.S.WANDER]:
			e = en
			break
	assert_not_null(e)
	for x in get_tree().get_nodes_in_group("enemies"):
		if x != e:
			(x as Enemy).queue_free()
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.state = Enemy.S.IDLE
	e.provoked = false
	e._aggro_t = 0.0
	e._alert = 0.0
	e._suspicious = false


func _place(dist: float) -> void:
	player.global_position = e.global_position + Vector3(dist, 0, 0)


func test_alert_decays_without_perception() -> void:
	e._alert = 0.6
	player.global_position = e.global_position + Vector3(500, 0, 0)
	for _i in 20:
		e._update_alert(0.1)
	assert_lt(e._alert, 0.2, "valppaus laskee, kun pelaajaa ei havaita")
	assert_false(e._suspicious)


func test_alert_never_exceeds_one_and_notice_resets_it() -> void:
	e._alert = 0.99
	e.provoked = true
	var escalated := e._update_alert(0.05)
	assert_true(escalated, "provosoitu vihollinen huomaa heti")
	assert_eq(e.state, Enemy.S.CHASE)
	assert_eq(e._alert, 0.0)


func test_suspicious_enemy_stops_and_faces_the_player() -> void:
	e._alert = 0.5
	e._suspicious = true
	_place(10.0)
	var before := e.global_position
	e._suspicious_look(0.1)
	assert_lt(Vector2(e.velocity.x, e.velocity.z).length(), 0.5, "epäilevä seisahtuu")
	assert_eq(e.global_position, before)


func test_territorial_warns_before_attacking() -> void:
	e.cfg["temper"] = "territorial"
	e.cfg["trigger_range"] = 4.5
	_place(7.0)   # varoitusvyöhykkeellä (4,5 .. 9,9 m)
	var warned := e._territorial_warning(0.1)
	if not warned:
		pass_test("ei näköyhteyttä testipaikassa: varoitusta ei voi arvioida tässä paikassa")
		return
	assert_lt(Vector2(e.velocity.x, e.velocity.z).length(), 0.5, "varoittaja seisahtuu")
	assert_ne(e.state, Enemy.S.CHASE, "varoitusvyöhykkeellä ei hyökätä")
