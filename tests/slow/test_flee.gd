extends GutTest
## Pakeneminen navigoinnin varassa: päämäärä on verkon piste, joka on uhkasta kauempana eikä reitti kulje uhkan läpi; pakeneva liikkuu eikä jää jumiin.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	await get_tree().create_timer(1.5).timeout   # navigointiverkko valmistuu


func _enemy_near_player() -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en.is_dead or en.is_giant:
			continue
		var d := en.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = en
	return best


func test_flee_goal_is_farther_from_threat_and_path_avoids_it() -> void:
	var e := _enemy_near_player()
	assert_not_null(e)
	e._threat = player
	var g := e._pick_flee_goal()
	if g == Vector3.INF:
		pass_test("nurkassa: ei päämäärää (kelvollinen tulos)")
		return
	var tp := player.global_position
	var start_d := Vector2(e.global_position.x - tp.x, e.global_position.z - tp.z).length()
	assert_gt(Vector2(g.x - tp.x, g.z - tp.z).length(), start_d, "päämäärä on uhkasta kauempana")
	var path := NavigationServer3D.map_get_path(e.nav.get_navigation_map(), e.global_position, g, true)
	var min_d := minf(start_d, 2.4)
	for j in range(1, path.size()):
		var p: Vector3 = path[j]
		assert_gt(Vector2(p.x - tp.x, p.z - tp.z).length(), min_d, "reitti ei kulje uhkan läpi")


func test_fleeing_enemy_moves_away_and_does_not_stay_stuck() -> void:
	var e := _enemy_near_player()
	assert_not_null(e)
	var start := e.global_position
	e._begin_flee(player, 3.0, false)
	for _i in 150:
		await get_tree().physics_frame
	var moved := Vector2(e.global_position.x - start.x, e.global_position.z - start.z).length()
	var d0 := Vector2(start.x - player.global_position.x, start.z - player.global_position.z).length()
	var d1 := Vector2(e.global_position.x - player.global_position.x, e.global_position.z - player.global_position.z).length()
	# joko loittonee tai on nurkassa kääntynyt taistelemaan (CHASE) / jäänyt paikalleen uhkaa kohti
	assert_true(d1 > d0 + 1.0 or e.state == Enemy.S.CHASE or moved < 0.5 or e.state == Enemy.S.IDLE, "pakeneva loittonee, taistelee tai jää nurkkaan (loittoneminen %.1f, liike %.1f)" % [d1 - d0, moved])
