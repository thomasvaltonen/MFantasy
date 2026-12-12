extends GutTest
## Creature against creature (reported 10.12.2026): both sides of a fight must land their bites. The one with the shorter reach used to
## have its wind-up reset by every knockback, so a weaker, longer-armed creature won without being hurt.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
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
	for _i in 30:
		await get_tree().physics_frame


## Both creatures stand on the floor of an open hall, away from the player's start.
func _enemy(species: String, x_offset: float) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = room.region.floor_near(8.0 + x_offset, -8.0, 11.5) + Vector3(0, 0.2, 0)
	e.max_hp = 500.0
	e.hp = 500.0
	return e


func test_both_creatures_land_their_bites() -> void:
	var skeleton := _enemy("rattling_skeleton", -1.2)
	var spider := _enemy("glow_spider", 1.2)
	for _i in 30:
		await get_tree().physics_frame
	skeleton._start_war(spider)   # the longer reach starts the fight, as in the report
	for _i in 60 * 12:
		await get_tree().physics_frame
	var skeleton_lost := 500.0 - skeleton.hp
	var spider_lost := 500.0 - spider.hp
	gut.p("skeleton lost %.1f, spider lost %.1f" % [skeleton_lost, spider_lost])
	assert_gt(spider_lost, 8.0, "the skeleton lands bites")
	assert_gt(skeleton_lost, spider_lost, "the harder-hitting spider does more damage in the same fight")


## Reported 12.12.2026: a skeleton baited into spiders kept after the player while they bit it.
func test_bitten_chaser_turns_on_its_attacker() -> void:
	var skeleton := _enemy("rattling_skeleton", -0.6)
	var spider := _enemy("glow_spider", 0.6)
	for _i in 10:
		await get_tree().physics_frame
	skeleton.provoked = true
	skeleton.state = Enemy.S.CHASE
	skeleton.take_hit_by_enemy(1.0, spider.global_position, 1.0, spider)
	assert_eq(skeleton.state, Enemy.S.HUNT, "it fights the spider")
	assert_eq(skeleton._prey, spider)
	assert_false(skeleton.provoked)


## Reported 12.12.2026: the way back must be set somewhere safe.
func test_no_save_next_to_an_enemy() -> void:
	for _i in 60:
		await get_tree().physics_frame
	assert_true(room.safe_to_save(player), "an empty hall is safe")
	var spider := _enemy("glow_spider", 0.0)
	spider.global_position = player.global_position + Vector3(4, 0, 0)
	assert_false(room.safe_to_save(player))
