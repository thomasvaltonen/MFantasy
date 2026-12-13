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


## Reported 13.12.2026: the one who has hurt it more gets its attention, whatever it was doing.
func test_grudge_decides_who_is_fought() -> void:
	var skeleton := _enemy("rattling_skeleton", -0.6)
	var spider := _enemy("glow_spider", 0.6)
	for _i in 10:
		await get_tree().physics_frame
	skeleton.provoked = true
	skeleton.state = Enemy.S.TELEGRAPH   # mid-swing at a player who never touched it
	skeleton.take_hit_by_enemy(1.0, spider.global_position, 1.0, spider)
	assert_eq(skeleton.state, Enemy.S.HUNT, "drops the swing and fights the spider")
	skeleton.take_hit(0.5, player.global_position, 0.0, false, false, false, player)
	assert_eq(skeleton._prey, spider)
	assert_true(skeleton.provoked_by_war(), "one small hit from the player does not outweigh the spider")
	skeleton.take_hit(20.0, player.global_position, 0.0, false, false, false, player)
	assert_false(skeleton.provoked_by_war(), "hitting it harder than the spider does brings it back")


func test_no_one_notices_a_player_just_loaded() -> void:
	var skeleton := _enemy("rattling_skeleton", 0.0)
	skeleton.global_position = player.global_position + Vector3(2, 0, 0)
	player.arrival_safe_t = 5.0
	assert_false(skeleton._can_notice_player())


func test_a_kill_by_another_creature_still_gives_half_experience() -> void:
	var skeleton := _enemy("rattling_skeleton", -0.6)
	var spider := _enemy("glow_spider", 0.6)
	skeleton.take_hit(1.0, player.global_position, 0.0, false, false, false, player)
	var seen: Array[String] = []
	GameState.run.message.connect(func(text: String, _kind: String) -> void: seen.append(text))
	skeleton.take_hit_by_enemy(9999.0, spider.global_position, 0.0, spider)
	assert_true(skeleton.is_dead)
	assert_true(seen.any(func(t: String) -> bool: return t.begins_with("Assist")), "assist experience: %s" % [seen])


## Reported 13.12.2026: a spider ran after the player past the skeletons without touching them.
func test_chaser_clashes_with_an_enemy_of_its_kind_on_the_way() -> void:
	var skeleton := _enemy("rattling_skeleton", -1.5)
	var spider := _enemy("glow_spider", 1.5)
	spider.roamer_id = "test"
	for _i in 10:
		await get_tree().physics_frame
	spider.provoked = true
	spider.state = Enemy.S.CHASE
	spider._war_ready_t = 0.0
	assert_true(spider._clash_on_the_way())
	assert_eq(spider._prey, skeleton)
	assert_eq(spider.state, Enemy.S.HUNT)
	spider.state = Enemy.S.CHASE
	spider.take_hit(5.0, player.global_position, 0.0, false, false, false, player)
	spider.state = Enemy.S.CHASE
	assert_false(spider._clash_on_the_way(), "a chaser the player has hurt stays on the player")
