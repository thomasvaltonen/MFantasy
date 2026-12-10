extends GutTest
## A destroyed den: ruin, scouts of a claimant, a new den; killing scouts and leaving bait change who comes.
var w: Node
var player: Player


func before_all() -> void:
	GameState.new_world(321)
	GameState.autosave_enabled = false
	GameState.dry_start = true
	GameState.intro_pending = false
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	var g := 0
	while (w.get("region") == null or not Events.enemy_died.is_connected(w.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.immortal = true


func after_all() -> void:
	w.free()


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _ruined() -> Dictionary:
	var n := {"id": "x", "species": "rattling_skeleton", "destroyed": true, "pop": 0.0, "cap": 6.0}
	Succession.start(n, 100.0, ["marsh_rat", "slag_spider"])
	return n


func test_ruin_then_claim_then_settle() -> void:
	var n := _ruined()
	assert_eq(Succession.advance(n, 107.0), "")
	assert_eq(Succession.advance(n, 108.0), "claim")
	assert_eq(str(n["succ"]["claim"]), "marsh_rat")
	assert_eq(Succession.advance(n, 119.0), "")
	assert_eq(Succession.advance(n, 120.0), "settle")
	assert_eq(str(n["species"]), "marsh_rat")
	assert_false(bool(n["destroyed"]))
	assert_eq(str(n["leader"]), "")


func test_killing_the_scouts_passes_the_claim_on_and_then_leaves_it_empty() -> void:
	var n := _ruined()
	Succession.advance(n, 108.0)
	assert_false(Succession.scout_died(n, 109.0))
	assert_true(Succession.scout_died(n, 109.0))
	assert_eq(Succession.advance(n, 113.0), "claim")
	assert_eq(str(n["succ"]["claim"]), "slag_spider")
	Succession.scout_died(n, 114.0)
	assert_true(Succession.scout_died(n, 114.0))
	assert_eq(Succession.advance(n, 118.0), "empty")
	assert_eq(Succession.advance(n, 999.0), "")


func test_a_body_calls_its_own_kind() -> void:
	var n := _ruined()
	assert_false(Succession.lure(n, "grave_lich", 101.0), "not everything can be lured")
	assert_true(Succession.lure(n, "glow_spider", 101.0))
	assert_eq(Succession.advance(n, 103.0), "claim")
	assert_eq(str(n["succ"]["claim"]), "glow_spider")


func test_destroyed_den_in_the_world_draws_scouts_and_settles() -> void:
	var region: Region = w.region
	var node: Nest = region._nest_nodes["n1"]
	node.hit(10000.0)
	await _frames(5)
	var n := GameState.world.nest("r1", "n1")
	assert_eq(Succession.phase(n), "ruin")
	var site: SuccessionSite = region.get_node("ruin_n1")
	player.global_position = site.global_position + Vector3(60, 5, 60)
	GameState.world.game_hours += 8.5
	site.tick()
	assert_eq(Succession.phase(n), "claim")
	var scouts := get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.has_meta("scout_of"))
	assert_eq(scouts.size(), 2)
	GameState.world.game_hours += 12.5
	site.tick()
	assert_eq(Succession.phase(n), "settled")
	assert_false(bool(n["destroyed"]))
	assert_eq(str(region._nest_nodes["n1"].species), "marsh_rat")
	assert_false(region._nest_nodes["n1"].is_destroyed)


func test_a_dragged_body_left_in_the_ruin_is_taken_as_bait() -> void:
	var region: Region = w.region
	var node: Nest = region._nest_nodes["n3"]
	node.hit(10000.0)
	await _frames(5)
	var n := GameState.world.nest("r1", "n3")
	var site: SuccessionSite = region.get_node("ruin_n3")
	var e := Enemy.new()
	e.monster_id = "slag_spider"
	e.region_id = region.id
	region.add_child(e)
	e.global_position = site.global_position
	e.set_physics_process(false)
	e.set_meta("dragged", true)
	var body := Pickup.spawn_corpse(region, e, "raw_meat")
	await _frames(2)
	body.global_position = site.global_position + Vector3(1.0, 0.0, 0.0)
	site.tick()
	assert_eq(str(n["succ"]["lure"]), "slag_spider")
