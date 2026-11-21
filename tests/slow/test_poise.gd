extends GutTest
## Taistelun muutokset (pelitestipalaute 21.11.): kevyt isku osuu yhteen kohteeseen, raskas enintään kolmeen kapeassa kaaressa (sivukohteet murto-osan vahinkoa, ei keskeytystä);
## sitkeys: keskeytyksen jälkeen immuniteetti, koko ratkaisee, jatkuva hakkaaminen laukaisee lajikohtaisen reaktion.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 3:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()


func _enemy(species: String, offset: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = player.global_position + offset
	e.max_hp = 200.0
	e.hp = 200.0
	return e


func _swing(kind: String) -> void:
	player._atk = (player.cfg[kind] as Dictionary).duplicate()
	player._atk_heavy = kind == "heavy"
	player._atk_finisher = false
	player.rotation.y = 0.0
	player._do_hit()


func _crowd(n: int) -> Array:
	var out: Array = []
	var f: Vector3 = player.forward()
	for i in n:
		var side := Vector3(-f.z, 0, f.x) * (float(i) - float(n - 1) * 0.5) * 0.35
		out.append(_enemy("test_enemy", f * (1.2 + 0.05 * float(i)) + side + Vector3(0, 0.2, 0)))
	await get_tree().physics_frame
	return out


func _damaged(list: Array) -> int:
	var c := 0
	for e in list:
		if (e as Enemy).hp < (e as Enemy).max_hp - 0.01:
			c += 1
	return c


func test_light_hit_damages_only_one_target() -> void:
	var crowd: Array = await _crowd(5)
	_swing("light")
	assert_eq(_damaged(crowd), 1, "kevyt isku osuu yhteen kohteeseen")


func test_heavy_hit_damages_at_most_three_and_side_targets_take_a_fraction() -> void:
	var crowd: Array = await _crowd(5)
	_swing("heavy")
	assert_lte(_damaged(crowd), int(player.cfg["heavy"]["max_targets"]), "raskas isku osuu enintään kolmeen")
	assert_gte(_damaged(crowd), 2, "raskas isku osuu useaan, kun kohteita on kaaressa")
	var dmg: Array[float] = []
	for e in crowd:
		var d := (e as Enemy).max_hp - (e as Enemy).hp
		if d > 0.01:
			dmg.append(d)
	dmg.sort()
	assert_lt(dmg[0], dmg[dmg.size() - 1] * 0.6, "sivukohde saa selvästi vähemmän vahinkoa")


func test_stagger_grants_immunity_so_hits_cannot_chain_interrupts() -> void:
	var e := _enemy("test_enemy", Vector3(0, 0.2, -2.5))
	await get_tree().physics_frame
	e.take_hit(1.0, player.global_position, 1.0, false)
	assert_eq(e.state, Enemy.S.STAGGER, "ensimmäinen isku horjauttaa")
	e.state = Enemy.S.CHASE
	e.take_hit(1.0, player.global_position, 1.0, false)
	assert_ne(e.state, Enemy.S.STAGGER, "immuniteetin aikana uusi isku ei horjauta")


func test_bigger_enemies_are_not_staggered_by_light_hits() -> void:
	var big := _enemy("brute", Vector3(0, 0.2, -2.5))
	await get_tree().physics_frame
	assert_gt(float(big.cfg["scale"]) / player.size_scale(), float(DataDB.survival["poise"]["light_stagger_max_ratio"]), "koetin on pelaajaa isompi")
	big.take_hit(1.0, player.global_position, 1.0, false)
	assert_ne(big.state, Enemy.S.STAGGER, "pelaajaa isompi ei horju kevyestä iskusta")


func test_continuous_hitting_triggers_the_species_reaction() -> void:
	var pz: Dictionary = DataDB.survival["poise"]
	for sid in pz["reactions"]:
		assert_true(DataDB.monsters.has(sid), "%s: reaktiolla on laji" % sid)
	var e := _enemy("brute", Vector3(0, 0.2, -2.5))
	await get_tree().physics_frame
	e.state = Enemy.S.CHASE
	for i in int(pz["streak_hits"]):
		e._stagger_immune_until = INF   # eristetään reaktio horjahduksesta
		e.take_hit(0.5, player.global_position, 0.0, false)
	assert_eq(e.state, Enemy.S.TELEGRAPH, "vastaisku-laji lataa iskun jatkuvan hakkaamisen jälkeen")
