extends SceneTree
func _init() -> void:
	for f in ["tomb_1","tomb_2","tomb_3","prop_tomb_1","prop_tomb_3","column_1","column_2","tomb_statue","coffin","coffin_2","lamp_001"]:
		var sc: PackedScene = load("res://assets/cemetery/%s.glb" % f)
		var n := sc.instantiate()
		var bb := AABB()
		var first := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb() if false else _xf(m) * (m as MeshInstance3D).get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		print(f, " ", bb)
		n.free()
	var s2: PackedScene = load("res://assets/props_meshy/dwarf_stone_sarcophagus.glb")
	print("sarc ", s2 != null)
	quit()
func _xf(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c := n
	while c != null and c is Node3D:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t
