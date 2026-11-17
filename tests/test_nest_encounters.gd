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


func test_camp_alarm_alerts_nest_mates() -> void:
	var nest := _nest("camp", "test_enemy", Vector3(20.0, 0, 0))
	var a := _resident(nest, "test_enemy", nest.global_position + Vector3(1, 0.1, 0))
	var b := _resident(nest, "test_enemy", nest.global_position + Vector3(-1, 0.1, 0))
	b.state = Enemy.S.IDLE
	a._notice()
	assert_eq(b.state, Enemy.S.CHASE, "hälytys kuuluu koko pesälle")
