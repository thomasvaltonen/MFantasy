extends GutTest
## Myrkytys (jatkuva vahinko): vihollinen menettää terveyttä ajan kuluessa, myrkytys päättyy, ja kaatuminen myrkkyyn toimii.

var room: Node3D
var e: Enemy


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 4:
		await get_tree().physics_frame
	e = null
	for x in get_tree().get_nodes_in_group("enemies"):
		var en := x as Enemy
		if not en.is_giant and not en.is_dead:
			e = en
			break
	assert_not_null(e)
	for x in get_tree().get_nodes_in_group("enemies"):
		if x != e:
			(x as Enemy).queue_free()


func test_poison_drains_health_over_time_and_ends() -> void:
	var hp0 := e.hp
	e.apply_poison(5.0, 1.0)
	assert_true(e.is_poisoned())
	for _i in 90:
		await get_tree().physics_frame
	assert_lt(e.hp, hp0, "myrkky vähentää terveyttä")
	assert_false(e.is_poisoned(), "myrkytys päättyy")
	assert_true(e.is_dead or e.hp > hp0 - 12.0, "vahinko on rajattu dps x kesto")


func test_poison_can_kill() -> void:
	e.hp = 1.0
	e.apply_poison(50.0, 1.0)
	for _i in 30:
		await get_tree().physics_frame
	assert_true(e.is_dead, "myrkky voi kaataa heikon vihollisen")


func test_scare_makes_a_normal_enemy_flee() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	e.scare_from(p, 3.0)
	assert_eq(e.state, Enemy.S.FLEE)
