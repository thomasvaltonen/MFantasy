extends GutTest
## Indifferent giants (data/monsters.json `attention`): they ignore noise and a pupil at warning distance, attack only after something stays too close,
## is hit or struck by a stone, and give up when the player gets away.

var room: Node3D
var player: Player
var g: Enemy


func before_each() -> void:
	GameState.new_world(1234)
	GameState.intro_pending = false
	Intro.prologue_enabled = false
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var frames := 0
	while get_tree().get_first_node_in_group("player") == null and frames < 4000:
		frames += 1
		await get_tree().physics_frame
	for _i in 20:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	for n in get_tree().get_nodes_in_group("enemies"):
		n.free()
	g = Enemy.new()
	g.monster_id = "hydra_giant"
	g.region_id = room.region.id
	g.position = player.global_position + Vector3(0, 0.2, 0)
	g.set_presence("home", player.global_position)
	room.region.add_child(g)
	await get_tree().physics_frame
	g.set_physics_process(false)
	g.giant.phase = "feed"
	g.sleeping = false


func _at(dist: float) -> void:
	player.global_position = g.global_position + Vector3(dist, 0, 0)


## Runs only the giant's own life for `seconds` (player stays put).
func _live(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not g.provoked:
		g.giant._phase_t = 99.0
		g.giant.tick_calm(0.1)
		t += 0.1


func _a() -> Dictionary:
	return g.cfg["attention"]


func test_a_pupil_at_warning_distance_is_warned_but_left_alone() -> void:
	assert_eq(g.temper_of(), "indifferent")
	assert_false(g.dormant, "no longer a sleeper that wakes at a fixed radius")
	_at(float(_a()["warn_m"]) - 1.0)
	_live(20.0)
	assert_false(g.provoked)
	assert_true(g.giant.warned)
	assert_false(g._can_notice_player())
	g.alarmed()
	g.heard_combat()
	assert_false(g.provoked or g.state == Enemy.S.CHASE, "noise alone does not anger it")


func test_staying_too_close_angers_it_after_a_delay_and_retreat_ends_it() -> void:
	_at(float(_a()["anger_m"]) - 1.0)
	_live(float(_a()["anger_hold_s"]) * 0.6)
	assert_false(g.provoked, "there is time to back off")
	_live(float(_a()["anger_hold_s"]))
	assert_true(g.provoked)
	assert_eq(g.state, Enemy.S.CHASE)
	_at(float(_a()["give_up_m"]) + 3.0)
	g.state = Enemy.S.CHASE
	var calmed := false
	for i in 60:
		calmed = calmed or g.giant.tick_angry(0.1)
		if calmed:
			break
	assert_true(calmed, "gives up")
	assert_false(g.provoked)
	assert_eq(g.state, Enemy.S.IDLE)


func test_a_hit_and_a_striking_stone_anger_it() -> void:
	_at(10.0)
	player._stone_strikes(player.global_position + Vector3(0, 1.1, 0), g.global_position + Vector3(-1.0, 1.1, 0), 0.4)
	assert_true(g.provoked, "a stone that meets it")
	g.giant.calm_down()
	player._stone_strikes(player.global_position + Vector3(0, 1.1, 0), player.global_position + Vector3(8, 1.1, 0), 0.4)
	assert_false(g.provoked, "a stone thrown away from it")
	g.take_hit(1.0, player.global_position, 0.0, false)
	assert_true(g.provoked)


func test_eating_from_under_a_feeding_giant_angers_it() -> void:
	_at(float(_a()["warn_m"]) + 2.0)
	g.giant.phase = "walk"
	Events.ate.emit()
	assert_false(g.provoked)
	_at(float(_a()["food_guard_m"]) - 1.0)
	g.giant.phase = "feed"
	Events.ate.emit()
	assert_true(g.provoked)
