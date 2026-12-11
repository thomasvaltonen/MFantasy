extends GutTest
## The first abilities in a running world: fireball and venom spit reach a creature, bloodlust ends in exhaustion,
## predator's sight marks creatures the player cannot see.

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
	for _i in 60:
		await get_tree().physics_frame


func after_all() -> void:
	room.free()


## A tough creature standing a few metres ahead of the player, not acting.
func _target(distance: float) -> Enemy:
	var e := Enemy.new()
	e.monster_id = "rattling_skeleton"
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = player.global_position + player.forward() * distance + Vector3(0, 0.1, 0)
	e.max_hp = 500.0
	e.hp = 500.0
	e.set_physics_process(false)
	return e


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


## The shot just cast, turned onto the target (a headless camera does not aim).
func _aim_last_shot(e: Enemy) -> void:
	var shots := get_tree().get_nodes_in_group("skill_projectiles")
	assert_eq(shots.size(), 1, "casting launches one shot")
	if shots.size() == 1:
		var shot := shots[0] as SkillProjectile
		shot.hold = 0.0
		shot.fall = 0.0
		shot.global_position = e.global_position + Vector3(0, e.body_height * 0.5, 1.2)
		shot.velocity = Vector3(0, 0, -12.0)


func test_fireball_hurts_what_it_hits() -> void:
	var e := _target(4.0)
	await _frames(5)
	player._effect_fireball(DataDB.skills["fireball"]["active"]["effect"], 1.0)
	_aim_last_shot(e)
	await _frames(30)
	assert_lt(e.hp, 500.0)
	e.free()
	await _frames(100)


func test_venom_spit_poisons_what_it_hits() -> void:
	var e := _target(4.0)
	await _frames(5)
	player._effect_spit(DataDB.skills["venom_breath"]["active"]["effect"], 1.0)
	_aim_last_shot(e)
	await _frames(30)
	assert_lt(e.hp, 500.0)
	assert_gt(e._poison_left, 0.0)
	e.free()


func test_bloodlust_blocks_sneaking_and_ends_in_exhaustion() -> void:
	var eff: Dictionary = DataDB.skills["blood_rush"]["active"]["effect"]
	var base := player.mod("damage_mult")
	player._effect_bloodlust(eff, 1.0)
	assert_gt(player.mod("damage_mult"), base)
	assert_gt(player.mod("attack_speed_mult"), 0.0)
	player._sneak_toggle = true
	await _frames(3)
	assert_false(player.sneaking)
	player._clock += float(eff["longest"]) + 1.0
	await _frames(3)
	assert_true(player._lust.is_empty())
	assert_lt(player.mod("stamina_regen_mult"), 0.0, "exhausted")


func test_predator_sight_marks_only_creatures_out_of_view() -> void:
	var e := _target(2.5)
	await _frames(5)
	player._effect_prey_sight(DataDB.skills["predator_sight"]["active"]["effect"], 1.0)
	var mists := e.get_children().filter(func(n: Node) -> bool: return n is PreyMist and not n.is_queued_for_deletion())
	assert_eq(mists.size(), 1)
	var mist: PreyMist = mists[0]
	await _frames(5)
	assert_true(mist.in_sight(), "a creature straight ahead is in view")
	assert_false(mist.visible, "never the creature and its mist together")
	var camera := get_viewport().get_camera_3d()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 8, 0.4)
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	var between := camera.global_position.lerp(e.global_position, 0.6)
	wall.look_at_from_position(between, e.global_position)
	await _frames(5)
	assert_true(mist.visible, "behind a wall the mist shows it")
	wall.free()
	await _frames(5)
	assert_false(mist.visible)
	e.free()


func test_a_blow_goes_where_the_player_points_not_to_the_closest() -> void:
	var yaw := player._yaw
	var ahead := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	var side := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
	var pointed := _target(1.7)
	pointed.global_position = player.global_position + ahead * 1.7 + Vector3(0, 0.1, 0)
	var closer := _target(1.0)
	closer.global_position = player.global_position + side * 1.0 + Vector3(0, 0.1, 0)
	await _frames(5)
	for kind in ["light", "heavy"]:
		player.state = Player.State.MOVE
		player.vitals.stamina = player.vitals.max_stamina
		pointed.hp = 500.0
		closer.hp = 500.0
		player._start_attack(kind)
		assert_eq(player._atk_target, pointed, "%s: the pointed creature is chosen" % kind)
		assert_almost_eq(angle_difference(player.facing, yaw), 0.0, 0.1)
		player._do_hit()
		assert_lt(pointed.hp, 500.0, "%s: the pointed creature is struck" % kind)
		assert_eq(closer.hp, 500.0, "%s: the one at the side is not" % kind)
	player.state = Player.State.MOVE
	pointed.free()
	closer.free()


func test_root_holds_a_creature_in_place() -> void:
	var e := _target(4.0)
	e.set_physics_process(true)
	await _frames(30)   # settle onto the floor first
	e.root(3.0)
	assert_gt(e.rooted_t, 2.5)
	var roots := e.get_children().filter(func(c: Node) -> bool: return c is RootFx)
	assert_eq(roots.size(), 1, "the roots are drawn on the held creature")
	e.state = Enemy.S.CHASE
	var from := e.global_position
	await _frames(60)
	assert_lt(Vector2(e.global_position.x - from.x, e.global_position.z - from.z).length(), 0.25)
	e.free()


func test_summon_follows_draws_enemies_and_attacks_the_pointed_target() -> void:
	var e := _target(4.0)
	player._effect_summon(DataDB.skills["summon_elemental"]["active"]["effect"], 1.0)
	var s: FireElemental = player._summon
	assert_not_null(s)
	assert_false(s.is_in_group("enemies"), "the player's blows pass it by")
	s.global_position = player.global_position + Vector3(1.5, 0.2, 0)
	await _frames(10)
	e.set_physics_process(true)
	e.state = Enemy.S.CHASE
	await _frames(40)
	assert_eq(e._prey, s, "an enemy after the player turns on the summon")
	s.command(e)
	var before := e.hp
	await _frames(240)
	assert_lt(e.hp, before, "it strikes the target")
	s.global_position = player.global_position + Vector3(60, 0, 0)
	await _frames(5)
	assert_lt(s.global_position.distance_to(player.global_position), 5.0, "left behind it comes back to the player")
	s.vanish()
	await _frames(3)
	assert_ne(e.state, Enemy.S.HUNT, "released when the summon is gone")
	e.free()


func test_a_blow_throws_off_an_impact_and_shoves_the_body() -> void:
	var e := _target(2.0)
	e.take_hit(1.0, player.global_position, 0.0, false, false, false, player)
	var impacts := e.get_parent().get_children().filter(func(c: Node) -> bool: return c is CombatImpact)
	assert_eq(impacts.size(), 1)
	assert_gt(Vector2(e._model.position.x, e._model.position.z).length(), 0.05, "even a light blow moves it")
	await _frames(20)
	assert_lt(Vector2(e._model.position.x, e._model.position.z).length(), 0.02, "and it settles back")
	e.free()
