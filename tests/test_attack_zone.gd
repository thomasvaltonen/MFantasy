extends GutTest
## Vihollisen iskun vaara-alue näkyy ennakkovaroituksen ajan ja poistuu sen jälkeen.

var room: Node3D
var player: Player
var enemy: Enemy


func before_each() -> void:
	room = load("res://world/level.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if enemy == null and e.monster_id == "test_enemy":
			enemy = e
		else:
			e.free()
	if enemy == null:
		enemy = Enemy.new()
		enemy.monster_id = "test_enemy"
		room.add_child(enemy)
		enemy.global_position = player.global_position + Vector3(2.5, 0.05, 0)


func test_zone_shown_during_telegraph_and_cleared_after() -> void:
	GameState.run.skills.grant("danger_sense", true)
	enemy._begin_telegraph()
	assert_not_null(enemy._zone, "vaara-alue luotu")
	enemy._tick_telegraph(0.1)
	assert_true(is_instance_valid(enemy._zone))
	enemy.state = Enemy.S.RECOVER
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(enemy._zone, "vaara-alue poistettu iskun jälkeen")


func test_all_models_load_and_have_required_animations() -> void:
	for id in DataDB.models:
		var def: Dictionary = DataDB.models[id]
		if def["kind"] == "goblin":
			continue
		var em := EnemyModel.create(id, Color.WHITE, 1.0)
		for logical in ["idle", "walk", "telegraph"]:
			assert_true(em.has_anim(logical), "%s: animaatio %s" % [id, logical])
		em.root.free()


func test_zone_hidden_without_skill_and_shown_with_it() -> void:
	enemy._begin_telegraph()
	assert_null(enemy._zone, "ilman taitoa aluetta ei näytetä")
	enemy.state = Enemy.S.RECOVER
	await get_tree().physics_frame
	GameState.run.skills.grant("danger_sense", true)
	enemy._begin_telegraph()
	assert_not_null(enemy._zone, "taidolla alue näkyy")


func test_strike_spawns_impact_flash() -> void:
	var before := get_tree().get_nodes_in_group("enemies").size()
	var n0 := room.get_child_count()
	enemy._begin_telegraph()
	enemy._t = enemy._tele()
	enemy._tick_telegraph(0.0)
	enemy._tick_strike(float(enemy.cfg["strike_time"]) * 0.5)
	var found := false
	for c in room.get_children():
		if c is AttackZone:
			found = true
	assert_true(found, "osumatehoste välähtää iskun hetkellä")
	assert_eq(before, get_tree().get_nodes_in_group("enemies").size())
	assert_gte(room.get_child_count(), n0)
