extends GutTest
## First encounter (ui/instinct.gd): the first ordinary creature turns away and stays busy, lines appear only for what has not been done, and a loud approach ends the calm.

var room: Node3D
var player: Player
var lesson: Instinct


func before_each() -> void:
	Instinct.enabled = true
	Intro.prologue_enabled = false
	GameState.new_world(1234)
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
	for _i in 40:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	lesson = room.find_children("*", "Instinct", true, false)[0]


func after_each() -> void:
	Instinct.enabled = false


## Stands the player `dist` m from an ordinary creature with a clear view of it.
func _stand_near(dist: float) -> Enemy:
	var region: Region = room.get("region")
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or not lesson._ordinary(e, DataDB.hints["first_encounter"]):
			continue
		for i in 16:
			var a := TAU * i / 16.0
			var p := region.floor_near(e.global_position.x + cos(a) * dist, e.global_position.z + sin(a) * dist, e.global_position.y + 1.0)
			if p.y == -INF or absf(p.y - e.global_position.y) > 1.5:
				continue
			player.global_position = p + Vector3(0, 0.1, 0)
			if lesson._clear_view(player, e):
				return e
	return null


## Lets the lesson drop whatever it picked before the player was moved, then waits (slow machines need more frames) until it has a creature.
func _picked() -> Enemy:
	lesson.creature = null
	for _i in 240:
		if lesson.creature != null:
			break
		await get_tree().physics_frame
	return lesson.creature


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func test_first_creature_stays_calm_and_the_lines_follow_what_is_missing() -> void:
	assert_not_null(_stand_near(9.0), "an ordinary creature with a clear view exists")
	var e: Enemy = await _picked()
	assert_not_null(e, "the lesson picked a creature")
	if e == null:
		return
	assert_gt(e.calm_t, 0.0, "it is calm")
	assert_false(e._can_notice_player(), "a calm creature does not notice a still player")
	var to_player := (player.global_position - e.global_position)
	to_player.y = 0.0
	assert_lt(e.forward().dot(to_player.normalized()), 0.0, "it looks away")
	lesson._seen = true   # the headless camera does not aim at the creature by itself
	await _frames(150)
	assert_eq(lesson.line, "sneak", "first the sneak line")
	player._sneak_toggle = true
	await _frames(10)
	assert_ne(lesson.line, "sneak", "gone once the player sneaks")
	Events.appraised.emit(e.monster_id)
	await _frames(10)
	assert_eq(lesson.line, "", "nothing left to say from afar")
	var behind := e.global_position - e.forward() * 1.9
	player.global_position = behind + Vector3(0, 0.1, 0)
	await _frames(10)
	assert_eq(lesson.line, "", "behind an unaware creature: only the HUD ambush prompt speaks")
	assert_gt(e.calm_t, 0.0, "sneaking up does not disturb it")
	e.take_hit(1.0, player.global_position, 0.0, false)
	await _frames(20)
	assert_eq(e.calm_t, 0.0, "a hit ends the calm")
	assert_true(GameState.run.discovered.has(Instinct.DONE_KEY), "done once per game")
	assert_eq(lesson.line, "")


func test_a_loud_approach_ends_the_calm() -> void:
	assert_not_null(_stand_near(9.0))
	var e: Enemy = await _picked()
	assert_not_null(e)
	if e == null:
		return
	player.global_position = e.global_position - e.forward() * 3.0 + Vector3(0, 0.1, 0)
	player.sneaking = false
	player.velocity = Vector3(3.0, 0, 0)
	e._tick_calm(0.05)
	assert_eq(e.calm_t, 0.0)
