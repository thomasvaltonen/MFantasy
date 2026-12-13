extends GutTest
## Integraatiotestit: oikea luola ajetaan headlessinä.

const FAR := Vector3(500, 0, 500)  # kaukana kartan ulkopuolella (vihollisen fysiikka pois päältä)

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
	player.global_position = room.region.random_spawn(3)   # the start is the bottom of the pool (swimming: no attacks, no rest); fight tests need dry land
	await get_tree().physics_frame
	enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if enemy == null and e.monster_id == "test_enemy":
			enemy = e
		else:
			e.free()
	if enemy != null:
		# taistelutestit: vihollinen ei ole sidottu pesän reviiriin (pesä on kaukana pelaajan huoneesta)
		enemy.nest_id = ""
		enemy.route = []
		enemy.is_guard = false
		enemy.has_anchor = false   # ei reviirin rajaa: testi siirtää vihollisen pesältään
	if enemy == null:
		enemy = Enemy.new()
		enemy.monster_id = "test_enemy"
		room.add_child(enemy)
		enemy.global_position = player.global_position + Vector3(2.5, 0.05, 0)


func after_each() -> void:
	Input.action_release("attack_light")
	Input.action_release("attack_heavy")
	Fx.reset()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Avoin lattiapiste annetulla etäisyydellä pisteestä (kokeilee suuntia).
func _open_spot(from: Vector3, dist: float) -> Vector3:
	for k in 24:
		var a := TAU * k / 24.0
		var p := from + Vector3(cos(a), 0, sin(a)) * dist
		var sdf: CaveSdf = room.region.cave.sdf
		var y := sdf.floor_y(p.x, p.z, from.y + 3.0, from.y - 3.0, 0.1)
		if y != -INF and absf(y - from.y) < 0.3 and sdf.air(Vector3(p.x, y + 1.0, p.z)) < -1.0:
			return Vector3(p.x, y + 0.05, p.z)
	return from + Vector3(dist, 0, 0)


func test_scene_has_actors() -> void:
	assert_not_null(player)
	assert_not_null(enemy)


func test_enemy_notices_and_hurts_idle_player() -> void:
	player.arrival_safe_t = 0.0   # saapumisrauha pois: sen aikana vihollinen ehtii katsella muualle (13.12. vartiokatselu)
	var p := _open_spot(player.global_position, 3.5)
	enemy.global_position = p
	var to := player.global_position - p
	enemy._facing = atan2(-to.x, -to.z)  # katsoo pelaajaa kohti
	await _frames(600)
	assert_lt(player.vitals.hp, player.vitals.max_hp, "vihollisen pitäisi osua paikallaan seisovaan pelaajaan")


func test_player_light_attacks_kill_enemy() -> void:
	enemy.state = Enemy.S.IDLE
	enemy.set_physics_process(false)  # kohde ei liiku
	enemy.global_position = _open_spot(player.global_position, 1.3)
	var to := enemy.global_position - player.global_position
	for i in 12:
		player._yaw = atan2(-to.x, -to.z)   # the blow goes where the camera points (11.12.2026)
		Input.action_press("attack_light")
		await _frames(2)
		Input.action_release("attack_light")
		await _frames(40)
		player.vitals.stamina = player.vitals.max_stamina
	assert_true(enemy.is_dead, "12 kevyttä iskua pitäisi riittää 20 HP:n viholliseen")
	assert_gte(GameState.kills, 1)


func test_dodge_is_locked_until_earned_by_evading_strikes() -> void:
	assert_false(player.dodge_known(), "väistö ei ole käytössä alusta asti")
	var before_locked := player.vitals.stamina
	Input.action_press("dodge")
	await _frames(2)
	Input.action_release("dodge")
	assert_ne(player.state, Player.State.DODGE, "lukittu väistö ei käynnisty")
	assert_eq(player.vitals.stamina, before_locked)
	for _i in int(DataDB.survival["dodge"]["unlock_gte"]):
		Events.counter.emit(str(DataDB.survival["dodge"]["unlock_counter"]), 1.0)
	assert_true(player.dodge_known(), "väistettyjen iskujen jälkeen väistö avautuu")


func test_dodge_costs_stamina_and_grants_iframes() -> void:
	GameState.run.counters[str(DataDB.survival["dodge"]["unlock_counter"])] = 99.0
	var before := player.vitals.stamina
	Input.action_press("dodge")
	await _frames(2)
	Input.action_release("dodge")
	assert_eq(player.state, Player.State.DODGE)
	assert_lt(player.vitals.stamina, before)
	assert_true(player.is_invulnerable())


func test_player_death_emits_event() -> void:
	watch_signals(Events)
	player.take_hit(999.0, player.global_position + Vector3(1, 0, 0), 3.0, "test")
	assert_signal_emitted(Events, "player_died")
	assert_eq(player.state, Player.State.DEAD)


func test_enemy_loses_track_when_player_escapes() -> void:
	Fx.reset()
	# Pelaaja aloitushuoneessa, vihollinen kauimmaisessa huoneessa
	var far_pos: Vector3 = room.region.floor_at(36.0, 2.0) + Vector3(0, 0.1, 0)
	var far_d := far_pos.distance_to(player.global_position)
	enemy.global_position = far_pos
	assert_gt(far_d, float(enemy.cfg["lose_range"]) + 1.0, "huoneet ovat riittävän kaukana toisistaan")
	enemy._notice()
	enemy._chase_t = 5.0
	var frames := 0
	while float(GameState.run.counters.get("escapes", 0.0)) <= 0.0 and frames < 4000:
		await get_tree().physics_frame
		frames += 1
	assert_gt(float(GameState.run.counters.get("escapes", 0.0)), 0.0, "pako pitäisi kirjautua laskuriin (ruutuja %d)" % frames)
	assert_true(enemy.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH], "vihollisen pitäisi luopua jahdista")


func test_tired_enemy_gives_up_unreachable_chase() -> void:
	# väsyminen koskee vain pelaajaa hitaampaa takaa-ajajaa (samannopeuksisesta ei pääse eroon juoksemalla)
	enemy.global_position = _open_spot(player.global_position, 5.5)
	enemy._speed_mult = 0.5
	enemy._notice()
	enemy._chase_t = float(enemy.cfg["chase_time"]) + 5.0
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _frames(30)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	assert_true(enemy.state in [Enemy.S.SEARCH, Enemy.S.IDLE, Enemy.S.WANDER], "hitaampi takaa-ajaja väsyy (tila %d)" % enemy.state)


func _light_swing() -> void:
	Input.action_press("attack_light")
	await _frames(2)
	Input.action_release("attack_light")


func _park_enemy() -> void:
	enemy.set_physics_process(false)
	enemy.global_position = FAR


func test_light_attacks_chain_into_finisher() -> void:
	player.vitals.stamina = player.vitals.max_stamina
	_park_enemy()
	var base: Dictionary = DataDB.balance["player"]["light"]
	await _light_swing()
	assert_eq(player._light_idx, 0)
	assert_false(player._atk_finisher)
	await _frames(int((float(base["windup"]) + float(base["recovery"])) * 60.0) + 3)
	await _light_swing()
	assert_eq(player._light_idx, 1)
	await _frames(int((float(base["windup"]) + float(base["recovery"])) * 60.0) + 3)
	await _light_swing()
	assert_eq(player._light_idx, 2)
	assert_true(player._atk_finisher, "kolmas isku on päätösisku")
	assert_gt(float(player._atk["damage"]), float(base["damage"]))
	assert_gt(float(player._atk["windup"]), float(base["windup"]))


func test_combo_resets_after_window() -> void:
	player.vitals.stamina = player.vitals.max_stamina
	_park_enemy()
	await _light_swing()
	await _frames(60)
	player.vitals.stamina = player.vitals.max_stamina
	await _frames(60)  # yli combo_window
	await _light_swing()
	assert_eq(player._light_idx, 0, "sarja alkaa alusta ikkunan jälkeen")


func test_heavy_windup_is_armored() -> void:
	player.vitals.stamina = player.vitals.max_stamina
	_park_enemy()
	Input.action_press("attack_heavy")
	await _frames(2)
	Input.action_release("attack_heavy")
	assert_eq(player.state, Player.State.ATTACK)
	player.take_hit(3.0, player.global_position + Vector3(0, 0, 1), 4.0, "test")
	assert_eq(player.state, Player.State.ATTACK, "osuma ei keskeytä raskaan iskun latausta")
	assert_lt(player.vitals.hp, player.vitals.max_hp, "vahinko menee silti läpi")


func test_light_attack_is_not_armored() -> void:
	player.vitals.stamina = player.vitals.max_stamina
	_park_enemy()
	await _light_swing()
	player.take_hit(3.0, player.global_position + Vector3(0, 0, 1), 4.0, "test")
	assert_eq(player.state, Player.State.STAGGER)


func test_hitstop_is_disabled_by_default() -> void:
	assert_false(Fx.hitstop_enabled())
	Fx.hitstop(0.2)
	assert_eq(Engine.time_scale, 1.0)


func test_player_starts_on_the_floor_in_a_cave() -> void:
	var sdf: CaveSdf = room.region.cave.sdf
	assert_lt(sdf.air(player.global_position + Vector3(0, 1.0, 0)), 0.0, "pelaajan pää on ilmassa")
	assert_gt(sdf.air(player.global_position - Vector3(0, 1.0, 0)), 0.0, "pelaajan alla on kalliota")


func test_characters_do_not_stand_on_each_other() -> void:
	# vihollinen pudotetaan pelaajan päälle: ei saa jäädä seisomaan, vaan liukuu sivuun
	enemy.global_position = player.global_position + Vector3(0.0, 1.6, 0.0)
	await _frames(150)
	var flat := Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.z - player.global_position.z).length()
	assert_gt(flat, 0.5, "vihollinen ei jää pelaajan päälle (vaakaetäisyys %.2f)" % flat)
	assert_lt(absf(enemy.global_position.y - player.global_position.y), 1.0, "molemmat ovat lattialla")
	# ja toisin päin: pelaaja pudotetaan vihollisen päälle
	player.global_position = enemy.global_position + Vector3(0.0, 1.6, 0.0)
	await _frames(150)
	flat = Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.z - player.global_position.z).length()
	assert_gt(flat, 0.5, "pelaaja ei jää vihollisen päälle (vaakaetäisyys %.2f)" % flat)
