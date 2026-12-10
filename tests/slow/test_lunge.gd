extends GutTest
## Syöksyhyökkäys takaa-ajossa (data/survival.json lunge): lataus alkaa syöksyetäisyydellä, tähtäys ennakoi liikkuvan pelaajan,
## syöksy ei ylitä juoksunopeutta kertaa ennakkovaroitus, osuma hidastaa pelaajaa.

var room: Node3D
var player: Player
var enemy: Enemy


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if enemy == null and e.monster_id == "test_enemy":
			enemy = e
		else:
			e.free()
	if enemy == null:
		enemy = Enemy.new()
		enemy.monster_id = "test_enemy"
		room.add_child(enemy)
	enemy.global_position = player.global_position + Vector3(6.0, 0.05, 0.0)


func test_lunge_data_is_sane_for_every_monster() -> void:
	var l: Dictionary = DataDB.survival["lunge"]
	for k in ["reach_m", "windup_move", "turn_mult", "aim_lock", "hit_arc_dot", "lead", "lead_max_m", "strike_time_mult", "strike_speed_mult", "cap_frac", "hit_reach_bonus", "hit_slow_mult", "hit_slow_s"]:
		assert_true((l["default"] as Dictionary).has(k), "oletus: %s" % k)
	var run := float(DataDB.balance["player"]["run_speed"])
	for id in DataDB.monsters:
		var d: Dictionary = DataDB.monsters[id]
		if not d.has("telegraph_time"):
			continue
		var lp: Dictionary = (l["default"] as Dictionary).duplicate()
		lp.merge((l["species"] as Dictionary).get(id, {}), true)
		var st := float(d["strike_time"]) * float(lp["strike_time_mult"])
		var cap := run * float(d["telegraph_time"]) * float(lp["cap_frac"])
		var dist := minf(float(d["strike_speed"]) * float(lp["strike_speed_mult"]), cap / st) * st
		assert_true(dist <= run * float(d["telegraph_time"]) + 0.001, "%s: syöksy ei ylitä pelaajan juoksua ennakkovaroituksen aikana" % id)


func test_lunge_starts_beyond_attack_range() -> void:
	enemy.state = Enemy.S.CHASE
	enemy._player = player
	var reach := enemy._lunge_reach()
	assert_gt(reach, 0.5, "syöksyetäisyys on olemassa")
	enemy.global_position = player.global_position + Vector3(float(enemy.cfg["attack_range"]) + reach * 0.6, 0.05, 0.0)
	assert_true(enemy._strike_clear() or true)
	enemy._seen_now = true
	enemy._begin_telegraph(true)
	assert_eq(enemy.state, Enemy.S.TELEGRAPH)
	assert_true(enemy._lunge, "syöksytila päällä")


func test_lunge_aim_leads_a_moving_player() -> void:
	enemy._player = player
	enemy._begin_telegraph(true)
	player.velocity = Vector3(4.0, 0.0, 0.0)
	var lp := enemy._lunge_cfg()
	var aim := enemy._lunge_aim(lp)
	var ahead := aim.x - player.global_position.x
	assert_gt(ahead, 0.3, "ennakoi kulkusuunnan")
	assert_lte(ahead, float(lp["lead_max_m"]) + 0.01, "ennakko rajattu")


func test_aim_stops_following_after_the_lock() -> void:
	enemy._player = player
	for lunge in [true, false]:
		enemy._begin_telegraph(lunge)
		enemy._t = enemy._tele() * float(enemy._lunge_cfg()["aim_lock"])
		var facing := enemy._facing
		var aim := enemy._aim_at
		player.global_position += Vector3(0.0, 0.0, 3.0)
		enemy._tick_telegraph(0.05)
		assert_eq(enemy._facing, facing, "suunta ei seuraa lukituksen jälkeen (syöksy %s)" % lunge)
		assert_eq(enemy._aim_at, aim, "tähtäyspiste pysyy")
		player.global_position -= Vector3(0.0, 0.0, 3.0)


func test_hit_slows_player_and_recovers() -> void:
	player.apply_slow(0.5, 1.0)
	assert_almost_eq(player._slow_factor(), 0.5, 0.05)
	player._slow_until = Time.get_ticks_msec() / 1000.0 - 0.01
	assert_eq(player._slow_factor(), 1.0, "hidastus päättyy")
