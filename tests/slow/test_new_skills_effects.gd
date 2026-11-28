extends GutTest
## Pelitapaa muuttavat taidot: osuman jälkeiset ja kaadon jälkeiset vaikutukset sekä heittokiven osuma toimivat ilman virheitä.


func test_situational_skill_effects_apply() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 30:
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	for x in get_tree().get_nodes_in_group("enemies"):
		x.free()
	var run := GameState.run
	for id in ["raw_might", "spore_blood", "fungal_mind", "warlord_will", "stone_strike", "veil_walk"]:
		run.skills.grant(id, true)
	var e := Enemy.new()
	e.monster_id = "ember_goblin"
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = player.global_position + player.forward() * 1.4 + Vector3(0, 0.1, 0)
	for _i in 5:
		await get_tree().physics_frame
	player.take_hit(1.0, e.global_position, 0.0, "test")
	assert_gt(player._situation_mult(e), 1.05, "kosto ja pimeys näkyvät iskussa")
	var hp := e.hp
	player._stone_hits(e.global_position)
	assert_lt(e.hp, hp, "heittokivi satuttaa")
	assert_eq(e.state, Enemy.S.STAGGER)
	player.vitals.mp = 0.0
	player._on_kill_effects(e)
	assert_gt(player.vitals.mp, 0.0, "kaato palauttaa manaa")
