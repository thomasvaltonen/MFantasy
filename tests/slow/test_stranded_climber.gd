extends GutTest
## Kiivennyt olento ei jää kiven päälle: se tulee alas, kun sieltä ei ole kävelyreittiä kotiin.


func test_climber_leaps_down_from_a_rock() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var g := 0   # alue rakentuu viipaleina: odota valmiiksi (pesät ja kulkijat syntyvät vasta lopussa), muuten ne ilmestyvät kesken testin
	while (room.region == null or not Events.enemy_died.is_connected(room.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	for x in get_tree().get_nodes_in_group("enemies"):
		x.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	var floor_at := player.global_position
	var rock := StaticBody3D.new()
	rock.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.8, 2.4)
	shape.shape = box
	rock.add_child(shape)
	room.region.add_child(rock)
	var spot := floor_at + player.forward() * 4.0
	rock.global_position = spot + Vector3(0, 0.9, 0)
	var e := Enemy.new()
	e.monster_id = "ember_goblin"
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = floor_at + player.forward() * 1.5 + Vector3(0, 0.1, 0)
	for _i in 10:
		await get_tree().physics_frame
	var home := e.global_position
	e._home = home
	player.global_position = floor_at + Vector3(0, 0, 0) - player.forward() * 20.0
	player.set_physics_process(false)   # pelaaja pysyy paikallaan (herätyspaikan takana ei välttämättä ole lattiaa: pelaaja putosi ja olento jäätyi kaukaisena)
	e.global_position = spot + Vector3(0, 1.85, 0)
	e._climbed = true
	e.state = Enemy.S.IDLE
	var frames := 0
	while e.global_position.y > floor_at.y + 1.1 or e._climbed or frames < 5:
		frames += 1
		if frames > 600:
			break
		await get_tree().physics_frame
	assert_lt(e.global_position.y, floor_at.y + 1.1, "tuli alas kiveltä (laki +1,8 m; %.1f s)" % (frames / 60.0))
	assert_true(e._walks_home(e.global_position), "pääsee taas kävellen kotiin")
	assert_gt(frames, 100, "ei loikkaa heti, vaan hetken päästä")
