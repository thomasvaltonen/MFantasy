extends SceneTree
func _init() -> void:
	for n in ["gate", "gate-metal-bars", "template-wall", "room-small", "room-small-variation"]:
		var p := load("res://assets/Models/GLB format/%s.glb" % n)
		if p == null:
			print(n, " puuttuu"); continue
		var s: Node3D = p.instantiate()
		var bb := AABB()
		var first := true
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var a: AABB = m.global_transform * m.get_aabb() if m.is_inside_tree() else m.transform * m.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		print(n, " ", bb)
	quit()
