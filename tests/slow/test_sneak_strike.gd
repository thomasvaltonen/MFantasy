extends GutTest
## Kyyrystä alkava isku: pelaaja pysyy kyyryssä iskun nostovaiheen ajan ja nousee vasta, kun isku on osunut.
## Muuten vihollinen huomaa pelaajan nostovaiheessa ja kääntyy, eikä väijytysisku osu koskaan (regressio 3.12.2026).

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(4321)
	GameState.intro_pending = false
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var frames := 0
	while get_tree().get_first_node_in_group("player") == null and frames < 4000:
		frames += 1
		await get_tree().physics_frame
	var g := 0   # alue rakentuu viipaleina: odota valmiiksi, muuten pesät ja vartijat ilmestyvät kesken testin
	while (room.get("region") == null or not Events.enemy_died.is_connected(room.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	for _i in 20:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func test_crouch_holds_through_the_windup_and_ends_after_the_strike() -> void:
	player._sneak_toggle = true
	player.sneaking = true
	player.vitals.stamina = 999.0
	player._start_attack("light")
	assert_eq(player.state, Player.State.ATTACK)
	assert_true(player.sneaking, "still crouched when the swing starts")
	var windup := float(player._atk["windup"])
	var t := 0.0
	var crouched_until := 0.0
	while t < windup + 0.4:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if player.sneaking:
			crouched_until = t
	assert_gte(crouched_until, windup - 0.05, "crouched through the whole windup")
	assert_false(player.sneaking, "stands up once the strike has landed")
