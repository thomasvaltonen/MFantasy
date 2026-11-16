extends GutTest
## Integraatiotestit: oikea testihuone ajetaan headlessinä.

var room: Node3D
var player: Player
var enemy: Enemy


func before_each() -> void:
	room = load("res://world/test_room.tscn").instantiate()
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


func after_each() -> void:
	Input.action_release("attack_light")
	Input.action_release("attack_heavy")
	Fx.reset()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_scene_has_actors() -> void:
	assert_not_null(player)
	assert_not_null(enemy)


func test_enemy_notices_and_hurts_idle_player() -> void:
	enemy.global_position = player.global_position + Vector3(0, 0, 4)
	enemy._facing = 0.0  # katsoo kohti pelaajaa (-Z)
	await _frames(600)
	assert_lt(player.vitals.hp, player.vitals.max_hp, "vihollisen pitäisi osua paikallaan seisovaan pelaajaan")


func test_player_light_attacks_kill_enemy() -> void:
	enemy.state = Enemy.S.IDLE
	enemy.set_physics_process(false)  # kohde ei liiku
	enemy.global_position = player.global_position + Vector3(0, 0, 1.3)
	for i in 12:
		Input.action_press("attack_light")
		await _frames(2)
		Input.action_release("attack_light")
		await _frames(40)
		player.vitals.stamina = player.vitals.max_stamina
	assert_eq(GameState.kills, 1, "12 kevyttä iskua pitäisi riittää 20 HP:n viholliseen")


func test_dodge_costs_stamina_and_grants_iframes() -> void:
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
	enemy.global_position = Vector3(0, 0.05, 9.5)
	player.global_position = Vector3(0, 0.05, -9.5)
	enemy._notice()
	enemy._chase_t = 5.0
	var frames := 0
	while float(GameState.run.counters.get("escapes", 0.0)) <= 0.0 and frames < 4000:
		await get_tree().physics_frame
		frames += 1
	assert_gt(float(GameState.run.counters.get("escapes", 0.0)), 0.0, "pako pitäisi kirjautua laskuriin (ruutuja %d)" % frames)
	assert_true(enemy.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH], "vihollisen pitäisi luopua jahdista")


func test_tired_enemy_gives_up_unreachable_chase() -> void:
	enemy.global_position = Vector3(0, 0.05, 2.0)
	player.global_position = Vector3(0, 0.05, -8.0)
	enemy._notice()
	enemy._chase_t = float(enemy.cfg["chase_time"]) + 1.0
	await _frames(10)
	assert_eq(enemy.state, Enemy.S.SEARCH)
