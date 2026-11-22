extends GutTest
## Kamera siirtyy kauemmas, kun lähellä on selvästi pelaajaa isompi olento (jotta se ei peitä koko kuvaa); pieni olento ei vaikuta.

var world: Node


func _enter_world() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	await get_tree().physics_frame
	await get_tree().physics_frame


func _spawn(species: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = "r1"
	world.region.add_child(e)
	e.global_position = at
	return e


func test_extra_distance_grows_with_enemy_size_and_nearness() -> void:
	await _enter_world()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	var p: Player = world.player
	var base: Vector3 = world.region.floor_at(p.global_position.x, p.global_position.z)
	assert_eq(p._big_enemy_extra(), 0.0, "ei olentoja: ei lisäetäisyyttä")
	var small := _spawn("test_enemy", base + Vector3(3, 0.3, 0))
	assert_eq(p._big_enemy_extra(), 0.0, "pieni olento ei vaikuta")
	small.free()
	var big := _spawn("hydra_giant", base + Vector3(10, 0.3, 0))
	big.dormant = false
	var near := p._big_enemy_extra()
	assert_gt(near, 1.0, "iso olento lähellä siirtää kameraa kauemmas")
	assert_lte(near, float(DataDB.balance["camera"]["big_enemy"]["max_extra_dist"]) + 0.001, "lisäetäisyys on rajattu")
	big.global_position = base + Vector3(40, 0.3, 0)
	assert_eq(p._big_enemy_extra(), 0.0, "kaukana oleva iso olento ei vaikuta")
