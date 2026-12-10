extends GutTest
## The route skills learned from enemies: lessons add up, Ground Spikes and Fire Wall hurt what stands in them, Life Drain
## needs blood, Void Step moves the player and Play Dead loses a hunter until the player moves.

var room: Node3D
var player: Player


func before_all() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child(room)
	var g := 0
	while (room.get("region") == null or not Events.enemy_died.is_connected(room.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.immortal = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	await _frames(60)


func after_all() -> void:
	room.free()


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _foe(species: String, at: Vector3, still := true) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = at + Vector3(0, 0.1, 0)
	e.max_hp = 500.0
	e.hp = 500.0
	if still:
		e.set_physics_process(false)
	return e


func test_getting_clear_of_a_trick_teaches_it() -> void:
	assert_false(GameState.run.skills.owns("fire_wall"))
	for _i in 20:
		EnemyArt.lesson("embers", true)
	assert_true(GameState.run.skills.owns("fire_wall"))


func test_ground_spikes_hurt_what_stands_in_the_line() -> void:
	var eff: Dictionary = DataDB.skills["earth_spikes"]["active"]["effect"]
	var dir: Vector3 = player._ground_aim(float(eff["length"]))["direction"]
	var e := _foe("young_golem", player.global_position + dir * 3.0)
	await _frames(3)
	RouteArts.earth_spikes(player, eff, 1.0)
	await _frames(45)
	assert_lt(e.hp, 500.0)
	e.free()
	await _frames(150)


func test_fire_wall_burns_enemies() -> void:
	var eff: Dictionary = DataDB.skills["fire_wall"]["active"]["effect"]
	RouteArts.fire_wall(player, eff, 1.0)
	await _frames(3)
	var patches := get_tree().get_nodes_in_group("ground_patches")
	assert_gt(patches.size(), 0)
	if patches.is_empty():
		return
	var e := _foe("rattling_skeleton", (patches[0] as Node3D).global_position)
	await _frames(60)
	assert_lt(e.hp, 500.0)
	e.free()
	for p in get_tree().get_nodes_in_group("ground_patches"):
		p.free()


func test_life_drain_needs_blood() -> void:
	var bone := _foe("rattling_skeleton", player.global_position + player.forward() * 3.0)
	var beast := _foe("cave_spider", player.global_position + player.forward() * 4.0)
	assert_false(RouteArts.has_blood(bone))
	assert_true(RouteArts.has_blood(beast))
	bone.free()
	beast.free()


func test_void_step_moves_the_player() -> void:
	var from := player.global_position
	var moved := RouteArts.void_step(player, DataDB.skills["void_step"]["active"]["effect"], 1.0)
	assert_true(moved)
	assert_gt(player.global_position.distance_to(from), 0.9)
	player.global_position = from
	await _frames(30)


func test_playing_dead_loses_a_hunter_until_you_move() -> void:
	var e := _foe("cave_spider", player.global_position + player.forward() * 4.0)
	await _frames(3)
	e.state = Enemy.S.CHASE
	e.provoked = true
	RouteArts.play_dead(player, DataDB.skills["play_dead"]["active"]["effect"], 1.0)
	assert_true(player.is_feigning())
	assert_eq(e.state, Enemy.S.IDLE)
	assert_false(e._can_notice_player())
	Input.action_press("move_forward")
	await _frames(3)
	Input.action_release("move_forward")
	assert_false(player.is_feigning())
	e.free()
