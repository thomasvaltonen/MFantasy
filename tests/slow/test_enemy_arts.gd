extends GutTest
## Ground spikes, burrowing and life drain: each does its harm if ignored and each has a way out.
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
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	await _frames(60)


func after_all() -> void:
	w.free()


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


## An enemy of this species a few metres ahead, already using the named ability.
func _caster(species: String, kind: String) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = w.region.id
	w.region.add_child(e)
	e.global_position = player.global_position + player.forward() * 5.0 + Vector3(0, 0.1, 0)
	e.cfg = e.cfg.duplicate()
	e.cfg["damage"] = 2   # the test player must live through every case
	e.max_hp = 500.0
	e.hp = 300.0
	e.set_physics_process(false)
	await _frames(5)
	e._player = player
	var to := player.global_position - e.global_position
	e._facing = atan2(-to.x, -to.z)
	e._adv_kind = kind
	e.state = Enemy.S.ADV
	e._adv_t = 0.0
	e._art = EnemyArt.new(e)
	e._art.begin(kind, e._adv_cfg())
	return e


## Runs only the ability, so nothing else the creature might do gets in the way.
func _run(e: Enemy, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if e.state != Enemy.S.ADV:
			return
		e._art.tick(1.0 / 60.0, e._adv_cfg())
		e.move_and_slide()
		await get_tree().physics_frame


func test_data_gives_the_abilities_to_their_creatures() -> void:
	var s: Dictionary = DataDB.survival["species_advantages"]
	assert_eq(s["earth_golem"], "spikes")
	assert_eq(s["marsh_rat"], "burrow")
	assert_true((s["grave_lich"] as Array).has("drain"))
	assert_true((s["grave_lich"] as Array).has("ranged"))


func test_spikes_hit_whoever_stays_on_the_line() -> void:
	player.vitals.hp = player.run.stat("max_hp")
	var e: Enemy = await _caster("earth_golem", "spikes")
	var before := player.vitals.hp
	await _run(e, 2.0)
	assert_lt(player.vitals.hp, before)
	assert_eq(e.state, Enemy.S.RECOVER)
	e.free()


func test_spikes_miss_after_a_sidestep() -> void:
	player.vitals.hp = player.run.stat("max_hp")
	var home := player.global_position
	var e: Enemy = await _caster("earth_golem", "spikes")
	await _run(e, 0.95)   # the line is fixed by now
	var dir := e.forward()
	player.global_position = home + Vector3(-dir.z, 0, dir.x) * 3.5
	var before := player.vitals.hp
	await _run(e, 1.0)
	assert_eq(player.vitals.hp, before)
	player.global_position = home
	e.free()


func test_a_burrowed_creature_cannot_be_struck_and_surfaces_again() -> void:
	player.vitals.hp = player.run.stat("max_hp")
	var e: Enemy = await _caster("marsh_rat", "burrow")
	await _run(e, 1.0)
	assert_true(e.buried)
	var hp := e.hp
	e.take_hit(10.0, player.global_position, 0.0, true, false, false, player)
	assert_eq(e.hp, hp)
	await _run(e, 3.5)
	assert_false(e.buried)
	assert_true(e._model.visible)
	assert_ne(e.collision_layer, 0)
	e.free()


func test_drain_heals_the_caster_and_a_blow_breaks_it() -> void:
	player.vitals.hp = player.run.stat("max_hp")
	var e: Enemy = await _caster("grave_lich", "drain")
	var before := player.vitals.hp
	var hp := e.hp
	await _run(e, 1.7)
	assert_lt(player.vitals.hp, before)
	assert_gt(e.hp, hp)
	e.take_hit(1.0, player.global_position, 0.0, false, false, false, player)
	assert_eq(e.state, Enemy.S.STAGGER, "any strike breaks the thread")
	assert_eq(e._art.kind, "")
	e.free()
