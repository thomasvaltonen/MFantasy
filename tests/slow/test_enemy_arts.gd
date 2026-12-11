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


func test_a_web_holds_whoever_stays_on_the_mark() -> void:
	var e := await _caster("cave_spider", "web")
	await _run(e, 1.2)
	var patches := get_tree().get_nodes_in_group("ground_patches")
	assert_eq(patches.size(), 1, "the silk is thrown")
	await _frames(24)   # it has to fly there
	assert_true((patches[0] as GroundPatch).snared, "and nets a player who stayed")
	assert_lt(player._slow_factor(), 0.9, "who is slowed in it")
	(patches[0] as Node).free()
	e.free()
	await _frames(40)


func test_embers_burn_only_those_who_stand_in_them() -> void:
	var e := await _caster("cinder_imp", "embers")
	await _run(e, 1.3)
	var hp := player.vitals.hp
	await _frames(40)
	assert_lt(player.vitals.hp, hp, "standing in the fire hurts")
	player.global_position += player.forward() * -6.0
	await _frames(20)
	hp = player.vitals.hp
	await _frames(40)
	assert_gte(player.vitals.hp, hp, "stepping out ends it")
	for g in get_tree().get_nodes_in_group("ground_patches"):
		g.free()
	e.free()


func test_a_volley_is_three_shards() -> void:
	var e := await _caster("crystal_imp", "volley")
	var before: int = w.region.get_children().filter(func(n: Node) -> bool: return n is EnemyProjectile).size()
	await _run(e, 1.3)
	var after: int = w.region.get_children().filter(func(n: Node) -> bool: return n is EnemyProjectile).size()
	assert_eq(after - before, 3)
	e.free()
	await _frames(60)


func test_a_skeleton_rebuilds_itself_once_unless_the_bones_are_struck() -> void:
	var cfg: Dictionary = DataDB.survival["advantages"]["reknit"]
	var chance: float = cfg["chance"]
	assert_between(chance, 0.05, 0.9, "sometimes, not always")
	cfg["chance"] = 1.0
	var e := await _caster("rattling_skeleton", "reknit")
	e._art.clear()
	e.state = Enemy.S.CHASE
	e.max_hp = 20.0
	e.hp = 5.0
	e.take_hit(50.0, player.global_position, 0.0, false, false, false, player)
	assert_false(e.is_dead, "a light blow only scatters it")
	await _run(e, 4.3)
	assert_gt(e.hp, 1.0, "it stands again")
	e.take_hit(50.0, player.global_position, 0.0, false, false, false, player)
	assert_true(e.is_dead, "only once")
	var other := await _caster("rattling_skeleton", "reknit")
	other._art.clear()
	other.state = Enemy.S.CHASE
	other.hp = 5.0
	other.take_hit(50.0, player.global_position, 0.0, false, false, false, player)
	assert_false(other.is_dead)
	other.take_hit(50.0, player.global_position, 0.0, false, false, false, player)
	assert_true(other.is_dead, "striking the bones ends it")
	var third := await _caster("rattling_skeleton", "reknit")
	third._art.clear()
	third.state = Enemy.S.CHASE
	third.hp = 5.0
	third.take_hit(50.0, player.global_position, 0.0, true, false, false, player)
	assert_true(third.is_dead, "a heavy blow leaves nothing to rebuild")
	cfg["chance"] = chance

