extends GutTest
## Tilannetaju: toverin kuolema ja pesän tuho leviävät vain säteen sisälle; reaktio on lajikohtainen ja jäähtyy.

var room: Node3D
var player: Player
var a: Enemy
var b: Enemy
var c: Enemy


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	var list: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if not en.is_giant and not en.is_dead:
			list.append(en)
	assert_gte(list.size(), 3, "alueella on vähintään kolme tavallista vihollista")
	a = list[0]
	b = list[1]
	c = list[2]
	for en in [a, b, c]:
		(en as Enemy).process_mode = Node.PROCESS_MODE_DISABLED   # tekoäly ei muuta tilaa kesken testin
		(en as Enemy).state = Enemy.S.IDLE
		(en as Enemy).dormant = false
		(en as Enemy)._aware_cd_until = 0.0
	b.monster_id = a.monster_id
	b.global_position = a.global_position + Vector3(4, 0, 0)
	c.monster_id = a.monster_id
	c.global_position = a.global_position + Vector3(80, 0, 0)   # säteen ulkopuolella


func test_death_reaches_kin_within_radius_only() -> void:
	var n := Awareness.broadcast(get_tree(), "death", a.global_position, a, a.nest_id)
	assert_gte(n, 1, "lähellä oleva laji reagoi")
	assert_true(b.state in [Enemy.S.SEARCH, Enemy.S.FLEE], "toveri tutkii tai pakenee")
	assert_eq(c.state, Enemy.S.IDLE, "säteen ulkopuolella ei reaktiota")


func test_reaction_has_a_cooldown() -> void:
	Awareness.broadcast(get_tree(), "death", a.global_position, a, a.nest_id)
	assert_true(b.state != Enemy.S.IDLE)
	b.state = Enemy.S.IDLE
	Awareness.broadcast(get_tree(), "death", a.global_position, a, a.nest_id)
	assert_eq(b.state, Enemy.S.IDLE, "uusi ärsyke heti perään ei laukaise reaktiota uudelleen (jäähtyminen)")


func test_nest_destruction_alerts_its_residents() -> void:
	b.nest_id = "testnest"
	a.nest_id = ""
	c.nest_id = "other"
	var n := Awareness.broadcast(get_tree(), "nest_destroyed", b.global_position, null, "testnest")
	assert_gte(n, 1, "pesän asukas reagoi")
	assert_true(b.state != Enemy.S.IDLE, "asukas hälytetty")
	assert_eq(a.state, Enemy.S.IDLE)


func test_dead_and_sleeping_neighbours_are_ignored() -> void:
	b.is_dead = true
	Awareness.broadcast(get_tree(), "death", a.global_position, a, a.nest_id)
	assert_eq(b.state, Enemy.S.IDLE, "kuollut ei reagoi")
	b.is_dead = false
