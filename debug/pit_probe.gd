extends Node
## Montussa seisovien vihollisten tutkimus (F8 13:48:04): missä tilassa ne ovat, ovatko ne omalla navigointiverkollaan ja pääseekö reittiä pelaajalle.
func _ready() -> void:
	GameState.new_world(175176)
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 10:
		await get_tree().physics_frame
	var p: Player = get_tree().get_first_node_in_group("player")
	var spot := Vector3(-10.0, 3.6, -29.2)
	p.global_position = spot
	for _i in 30:
		await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en.global_position.distance_to(spot) > 14.0:
			continue
		var m := en.nav.get_navigation_map()
		var cp := NavigationServer3D.map_get_closest_point(m, en.global_position)
		var path := NavigationServer3D.map_get_path(m, en.global_position, spot, true)
		print("VIHU ", en.monster_id, " luokka ", en._nav_class, " pos ", en.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " tila ", Enemy.S.keys()[en.state], " verkon pisteen etäisyys ", snappedf(en.global_position.distance_to(cp), 0.01), " polku ", path.size(), " loppu ", (path[path.size() - 1] if path.size() > 0 else Vector3.ZERO).snapped(Vector3(0.1, 0.1, 0.1)), " pelaaja ", snappedf(en.global_position.distance_to(spot), 0.1), " dormant ", en.dormant, " nest ", en.nest_id, " wander ", en.wander_id, " is_w ", en.is_wanderer, " syy ", en.presence_reason)
	get_tree().quit()
