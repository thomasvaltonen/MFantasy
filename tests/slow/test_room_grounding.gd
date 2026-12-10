extends GutTest
## Nothing built by RoomFeatures hangs in the air: under the foot of every solid stone there is rock within reach
## (measured against the colliding cave, not the field estimate the builder used).

const GAP := 0.2


func test_built_stones_rest_on_the_floor() -> void:
	for rid in ["r1", "r2", "r3", "r5"]:
		GameState.new_world(4321)
		GameState.warm_neighbors = false
		GameState.world.current_region = rid
		var reg := Region.new()
		add_child(reg)
		var done := [false]
		reg.build_finished.connect(func() -> void: done[0] = true)
		reg.build(rid, false)
		var waited := 0
		while not done[0] and waited < 20000:
			await get_tree().process_frame
			waited += 1
		for _i in 8:
			await get_tree().physics_frame
		var space := reg.get_world_3d().direct_space_state
		var floating: Array[String] = []
		for room in reg.get_children().filter(func(n: Node) -> bool: return n is RoomFeatures):
			for b in room.find_children("*", "StaticBody3D", true, false):
				var rock := b.get_parent() as MeshInstance3D
				if rock == null or rock.global_transform.basis.y.y < 0.0:
					continue
				var foot: Vector3 = rock.global_transform * Vector3.ZERO
				var query := PhysicsRayQueryParameters3D.create(foot + Vector3(0, 2.5, 0), foot + Vector3(0, -6.0, 0), 1)
				query.exclude = [(b as StaticBody3D).get_rid()]   # a stone may rest on another stone
				query.hit_from_inside = true
				var hit := space.intersect_ray(query)
				var gap: float = 99.0 if hit.is_empty() else foot.y - (hit["position"] as Vector3).y
				if gap > 50.0:   # nothing below: sunk under a surface (fine) or hanging over nothing
					var high := PhysicsRayQueryParameters3D.create(foot + Vector3(0, 9.0, 0), foot, 1)
					high.exclude = [(b as StaticBody3D).get_rid()]
					if not space.intersect_ray(high).is_empty():
						gap = 0.0
				if gap > GAP:
					floating.append("%s %s %.1f m" % [rid, room.name, gap])
		assert_eq(floating, [] as Array[String], "%s: stones in the air" % rid)
		reg.free()
		await get_tree().physics_frame
