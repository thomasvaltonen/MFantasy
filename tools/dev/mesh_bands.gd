extends SceneTree
## Kehittäjätyökalu: verkon leveys korkeuskaistoittain (max |x|, ja x-kaistat), käsien ja jalkojen erottamiseen.
func _initialize() -> void:
	for p in ["res://assets/generated/orc_static.glb", "res://assets/generated/ape_monster_static.glb"]:
		var sc: Node3D = (load(p) as PackedScene).instantiate()
		var pts: PackedVector3Array = []
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var n: Node = m
			while n != null and n != sc:
				if n is Node3D:
					xf = (n as Node3D).transform * xf
				n = n.get_parent()
			for s in m.mesh.get_surface_count():
				for v in (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					pts.append(xf * v)
		var lo := 1e9
		var hi := -1e9
		for v in pts:
			lo = minf(lo, v.y)
			hi = maxf(hi, v.y)
		var H := hi - lo
		print("== ", p.get_file(), " H=", H)
		for b in range(19, -1, -1):
			var y0 := lo + float(b) * 0.05 * H
			var y1 := y0 + 0.05 * H
			var xs := []
			for v in pts:
				if v.y >= y0 and v.y < y1 and v.x > 0.0:
					xs.append(v.x)
			xs.sort()
			if xs.is_empty():
				continue
			# x-jakauma: pienin, mediaani-, 90 %, suurin; ja onko aukkoja (>0.06H)
			var gaps := []
			for i in range(1, xs.size()):
				if xs[i] - xs[i - 1] > 0.05 * H:
					gaps.append("%.2f-%.2f" % [xs[i - 1] / H, xs[i] / H])
			print("y %.2f-%.2f  x/H min %.2f med %.2f max %.2f  aukot: %s" % [(y0 - lo) / H, (y1 - lo) / H, xs[0] / H, xs[xs.size() / 2] / H, xs[xs.size() - 1] / H, str(gaps)])
	quit()
