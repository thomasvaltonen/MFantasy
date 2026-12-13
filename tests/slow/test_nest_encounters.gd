extends GutTest
## Pesät ovat kohtaamisia: väijytys varoittaa ennen laukeamista, nukkujat huomaavat huonosti, laumapesä hälyttää, tuhottu pesä ei väijytä.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 3:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.arrival_safe_t = 0.0   # these meetings are not right after a load
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()


func _nest(style: String, species: String, offset: Vector3) -> Nest:
	var n := Nest.new()
	n.nest_id = "t_" + style
	n.species = species
	n.style = style
	n.ground = func(x: float, z: float) -> Vector3: return Vector3(x, player.global_position.y, z)
	n.position = player.global_position + offset
	room.region.add_child(n)
	return n


func _resident(nest: Nest, species: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.nest_id = nest.nest_id
	e.nest_pos = nest.global_position
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = at
	nest.configure(e, false)
	return e


func test_ambush_is_hidden_warns_first_then_springs() -> void:
	var nest := _nest("web", "skirmisher", Vector3(12.0, 0, 0))   # pelaaja varoitusalueella, ei vielä laukaisualueella
	var cues: Array = []
	nest.cue_emitted.connect(func(k: String) -> void: cues.append(k))
	var e := _resident(nest, "skirmisher", nest.global_position + Vector3(2, 0.1, 0))
	assert_false(e.visible, "väijyjä on piilossa")
	assert_eq(e.collision_layer, 0, "piilossa oleva väijyjä ei törmää")
	for _i in 30:
		await get_tree().physics_frame
	assert_true("skitter" in cues, "varoitusvihje kuuluu ennen väijytystä")
	assert_false(e.visible, "väijytys ei laukea varoitusalueella")
	# astutaan sisään
	player.global_position = nest.global_position + Vector3(3.0, 0.1, 0)
	for _i in 60:
		await get_tree().physics_frame
	assert_true(nest.triggered)
	assert_true(e.visible, "väijyjä ilmestyy")
	assert_eq(e.collision_layer, 4)


func test_ambush_warns_when_entering_the_trigger_radius_directly() -> void:
	var nest := _nest("web", "skirmisher", Vector3(3.0, 0, 0))
	nest.set_physics_process(false)
	var cues: Array[String] = []
	nest.cue_emitted.connect(func(kind: String) -> void: cues.append(kind))

	nest._physics_process(0.01)
	assert_eq(cues, ["skitter"])
	assert_false(nest.triggered)
	nest._physics_process(0.5)
	assert_false(nest.triggered)
	nest._physics_process(0.35)
	assert_true(nest.triggered)


func test_destroyed_nest_does_not_ambush() -> void:
	var nest := _nest("web", "skirmisher", Vector3(3.0, 0, 0))
	nest.is_destroyed = true
	var e := _resident(nest, "skirmisher", nest.global_position + Vector3(1, 0.1, 0))
	assert_true(e.visible, "tuhotun pesän asukas ei ole piilossa")
	for _i in 30:
		await get_tree().physics_frame
	assert_false(nest.triggered)


func test_sleepers_notice_poorly_and_wake_on_notice() -> void:
	var nest := _nest("bones", "brute", Vector3(20.0, 0, 0))
	var e := _resident(nest, "brute", nest.global_position)
	assert_true(e.sleeping)
	assert_true(e._is_resting(), "nukkuja käyttäytyy lepääjänä (huono näkö ja kuulo)")
	e.take_hit(1.0, player.global_position, 0.0, false)
	assert_false(e.sleeping, "isku herättää")


## Hälytysportaat (docs/plans/ecology/suunnitelma_ekosysteemi.md V2): ytimen ulkopuolella yksi huomio lähettää vain pesäluokan `investigate` verran katsomaan.
func test_notice_outside_core_sends_only_a_few() -> void:
	var nest := _nest("camp", "test_enemy", Vector3(20.0, 0, 0))
	var a := _resident(nest, "test_enemy", nest.global_position + Vector3(1, 0.1, 0))
	var b := _resident(nest, "test_enemy", nest.global_position + Vector3(-1, 0.1, 0))
	var c := _resident(nest, "test_enemy", nest.global_position + Vector3(0, 0.1, 1.5))
	b.state = Enemy.S.IDLE
	c.state = Enemy.S.IDLE
	a._notice()
	var looking := [b, c].filter(func(x: Enemy) -> bool: return x.state == Enemy.S.SEARCH).size()
	assert_eq(looking, int(nest.org["investigate"]), "vain pesäluokan verran tulee katsomaan")
	assert_false(b.state == Enemy.S.CHASE or c.state == Enemy.S.CHASE, "koko pesä ei herää yhdestä huomiosta")


func test_combat_reinforcements_warn_before_joining() -> void:
	var nest := _nest("camp", "test_enemy", Vector3(20.0, 0, 0))
	var src := _resident(nest, "test_enemy", nest.global_position)
	var responder := _resident(nest, "test_enemy", nest.global_position + Vector3.RIGHT)
	src.set_physics_process(false)
	responder.set_physics_process(false)
	responder.state = Enemy.S.IDLE
	var cues: Array[String] = []
	nest.cue_emitted.connect(func(kind: String) -> void: cues.append(kind))
	nest.combat_heard(src)
	nest.combat_heard(src)
	assert_eq(cues, ["reinforcements"])
	await wait_seconds(0.4)
	assert_eq(responder.state, Enemy.S.IDLE)
	await wait_seconds(0.55)
	assert_eq(responder.state, Enemy.S.CHASE)


func test_core_intruder_raises_whole_nest() -> void:
	var nest := _nest("camp", "test_enemy", Vector3(1.5, 0, 0))
	var a := _resident(nest, "test_enemy", nest.global_position + Vector3(1, 0.1, 0))
	var b := _resident(nest, "test_enemy", nest.global_position + Vector3(-1, 0.1, 0))
	var c := _resident(nest, "test_enemy", nest.global_position + Vector3(0, 0.1, 1.5))
	b.state = Enemy.S.IDLE
	c.state = Enemy.S.IDLE
	var cues: Array[String] = []
	nest.cue_emitted.connect(func(kind: String) -> void: cues.append(kind))
	b.set_physics_process(false)
	c.set_physics_process(false)
	a._notice()
	assert_eq(cues, ["alarm"])
	await wait_seconds(0.4)
	assert_eq(b.state, Enemy.S.IDLE)
	assert_eq(c.state, Enemy.S.IDLE)
	await wait_seconds(0.55)
	var fighting := [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER]
	assert_true(b.state in fighting, "ytimessä koko pesä")
	assert_true(c.state in fighting, "ytimessä koko pesä")

