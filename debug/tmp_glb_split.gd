extends SceneTree
## Väliaikainen: poimii nimetyt solmut yhdestä GLB-pakettista omiksi GLB-tiedostoikseen (origo mallin pohjan keskelle).
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var src := a[0]
	var outdir := a[1]
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(src, st) != OK:
		print("virhe"); quit(1); return
	var root := doc.generate_scene(st)
	for i in range(2, a.size()):
		var n := root.find_child(a[i], true, false) as Node3D
		if n == null:
			print("puuttuu ", a[i]); continue
		var copy := n.duplicate() as Node3D
		var holder := Node3D.new()
		holder.name = a[i]
		holder.add_child(copy)
		# pohjan keskipiste origoon
		var bb := AABB(); var first := true
		for mi in copy.find_children("*", "MeshInstance3D", true, false) + ([copy] if copy is MeshInstance3D else []):
			var m := mi as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var cur: Node = m
			while cur != holder and cur != null:
				xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			var ab := xf * m.get_aabb()
			bb = ab if first else bb.merge(ab); first = false
		copy.position = Vector3(-(bb.position.x + bb.size.x * 0.5), -bb.position.y, -(bb.position.z + bb.size.z * 0.5))
		copy.rotation = Vector3.ZERO
		var d2 := GLTFDocument.new()
		var s2 := GLTFState.new()
		d2.append_from_scene(holder, s2)
		var err := d2.write_to_filesystem(s2, "%s/%s.glb" % [outdir, a[i]])
		print(a[i], " ", err, " ", bb.size)
	quit()
