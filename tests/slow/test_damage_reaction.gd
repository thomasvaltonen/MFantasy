extends GutTest
## Vahinko herättää ja aggroaa aina (myös nukkuvan, lepotilaisen ja väijyjän); luonne ratkaisee taistelun tai paon,
## eikä vahingon jälkeen koskaan jäädä välinpitämättömäksi. Taistelun ääni hälyttää lajitoverit kuuloetäisyydellä.

var room: Node3D
var player: Player

const ACTIVE := [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER, Enemy.S.STAGGER, Enemy.S.FLEE]


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 3:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.arrival_safe_t = 0.0   # ei latauksen jälkeistä rauhaa: testi mittaa reagointia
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
	return e


func _hit(e: Enemy) -> void:
	e.take_hit(1.0, player.global_position, 2.0, false)


func test_damage_never_leaves_any_species_indifferent() -> void:
	for sid in DataDB.monsters:
		for mode in ["idle", "sleeping", "dormant"]:
			var e := _enemy(sid, Vector3(0, 0.2, -6.0))
			match mode:
				"sleeping": e.sleeping = true
				"dormant": e.dormant = true
			await get_tree().physics_frame
			_hit(e)
			if e.is_dead:
				e.queue_free()
				continue
			for _i in 20:
				await get_tree().physics_frame
			if not e.is_dead:
				assert_true(e.state in ACTIVE, "%s/%s: vahingon jälkeen ei välinpitämättömyyttä (tila %d)" % [sid, mode, e.state])
				assert_false(e.sleeping or e.dormant, "%s/%s: heräsi" % [sid, mode])
			e.queue_free()
			await get_tree().physics_frame


func test_temper_decides_fight_or_flee() -> void:
	for sid in DataDB.monsters:
		var e := _enemy(sid, Vector3(0, 0.2, -6.0))
		e._player = player
		# A secondary hit bypasses stagger so the first decision is observable.
		e.take_hit(1.0, player.global_position, 0.0, false, false, true)
		var flees := not e.is_giant and e.temper_of() in ["passive", "skittish"]
		var expected := Enemy.S.FLEE if flees else Enemy.S.CHASE
		assert_eq(e.state, expected, "%s responds to the hit according to temperament" % sid)
		e.queue_free()
		await get_tree().physics_frame


func test_combat_noise_alerts_same_species_within_hearing_only() -> void:
	var r := float(DataDB.ecology["nest"]["combat_alert_radius"])
	var hit := _enemy("test_enemy", Vector3(0, 0.2, -5.0))
	var near := _enemy("test_enemy", Vector3(4.0, 0.2, -5.0))
	var far := _enemy("test_enemy", Vector3(r + 6.0, 0.2, -5.0))
	var other := _enemy("skirmisher", Vector3(-4.0, 0.2, -5.0))
	for e in [near, far, other]:
		e.sleeping = true
	await get_tree().physics_frame
	_hit(hit)
	await get_tree().physics_frame
	assert_false(near.sleeping, "lähellä oleva lajitoveri heräsi")
	assert_true(near.state in ACTIVE, "lähellä oleva lajitoveri reagoi")
	assert_true(far.sleeping, "kaukana oleva ei kuule")
	assert_true(other.sleeping, "eri laji ei hälyty")
