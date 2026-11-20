extends GutTest
## Kiinteät esineet (maamerkit, pesien rakenteet) on leikattu navigointiverkosta: verkossa ei ole kävelypintaa esteen sisällä, joten jahtaaja ei yritä kulkea niiden läpi.

var world: Node3D


func before_all() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child(world)
	for _i in 4:
		await get_tree().physics_frame


func after_all() -> void:
	world.queue_free()


func _in_cave(n: Node) -> bool:
	return (world as World).region.cave.is_ancestor_of(n)


func _solid_bodies() -> Array:
	var out: Array = []
	var stack: Array = [(world as World).region]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is StaticBody3D and (n.collision_layer & 1) != 0 and not _in_cave(n):
			var p := n.get_parent()
			var owned := false
			while p != null and p != world:
				if p is Landmark or p is Nest:
					owned = true
				p = p.get_parent()
			if owned:
				out.append(n)
	return out


func test_solid_props_are_cut_out_of_the_navigation_mesh() -> void:
	var map: RID = (world as World).region.get_world_3d().navigation_map
	var bodies := _solid_bodies()
	assert_gt(bodies.size(), 0, "alueella on kiinteitä esineitä")
	var bad: Array = []
	var tested := 0
	for b in bodies:
		for cs in b.get_children():
			if not (cs is CollisionShape3D) or (cs as CollisionShape3D).shape == null:
				continue
			var box := (cs as CollisionShape3D).shape.get_debug_mesh().get_aabb()
			var centre: Vector3 = (cs as CollisionShape3D).global_transform * box.get_center()
			var top := centre.y + box.size.y * 0.5
			var foot := Vector3(centre.x, top - 0.3, centre.z)   # pisteen alla oleva este-pinta: verkko ei saa olla esteen päällä (korkea este)
			if box.size.y < 0.9:
				continue   # matalat osat (kivet, jäänteet) ylitetään; vain korkeat esteet leikataan
			tested += 1
			var cp := NavigationServer3D.map_get_closest_point(map, foot)
			var horiz := Vector2(cp.x - foot.x, cp.z - foot.z).length()
			if horiz < 0.3 and absf(cp.y - foot.y) < 1.2:
				bad.append("%s %s (verkko %s)" % [b.get_parent().name, foot.snapped(Vector3(0.1, 0.1, 0.1)), cp.snapped(Vector3(0.1, 0.1, 0.1))])
	assert_gt(tested, 0, "korkeita esteitä testattiin")
	gut.p("testattuja korkeita esteitä: %d" % tested)
	assert_eq(bad.size(), 0, "esteen kohdalla on kävelypintaa: %s" % str(bad.slice(0, 8)))
