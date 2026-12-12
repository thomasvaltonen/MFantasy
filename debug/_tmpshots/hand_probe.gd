extends Node3D
## Väliaikainen: mittaa kämmenen (verkon sormenpäät) suunnan kyynärvarteen nähden. Argumentit: malli [avain=arvo ...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var mid: String = a[0]
	for i in range(1, a.size()):
		var kv := a[i].split("=")
		DataDB.models[mid][kv[0]] = float(kv[1])
	for spec in [["-", 0.0], ["idle", 0.5], ["idle", 1.5], ["jog", 0.1], ["jog", 0.3], ["jog", 0.5]]:
		var em := EnemyModel.create(mid, Color.WHITE, 1.0)
		add_child(em.root)
		if spec[0] != "-":
			em.play(spec[0], 1.0, 0.0, true)
			em.ap.seek(spec[1], true)
		em.ap.advance(0)
		await get_tree().process_frame
		await get_tree().process_frame
		var sk := em.root.find_child("Skeleton3D", true, false) as Skeleton3D
		var mi := sk.find_children("*", "MeshInstance3D", true, false)
		if mi.is_empty():
			mi = em.root.find_children("*", "MeshInstance3D", true, false)
		var m := mi[0] as MeshInstance3D
		var line := "%s@%.2f" % spec
		for side in ["l", "r"]:
			var hb := sk.find_bone("hand_" + side)
			var lb := sk.find_bone("lowerarm_" + side)
			var hp := sk.get_bone_global_pose(hb)
			var lp := sk.get_bone_global_pose(lb)
			var fore := (hp.origin - lp.origin).normalized()
			# verkon pisteet, joiden suurin paino on kämmenluulla -> kauimmainen piste = sormenpää (skinnattuna)
			var arr := m.mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var skin := m.skin
			var bi_to_skin := {}
			for b in skin.get_bind_count():
				bi_to_skin[b] = skin.get_bind_bone(b) if skin.get_bind_bone(b) >= 0 else sk.find_bone(skin.get_bind_name(b))
			var tip := Vector3.ZERO
			var best := -1.0
			var rest_h := sk.get_bone_global_rest(hb)
			for vi in verts.size():
				var bind := bones[vi * 4]
				if bi_to_skin[bind] != hb or w[vi * 4] < 0.6:
					continue
				var pr := skin.get_bind_pose(bind) * verts[vi]   # luun paikallinen
				var pg := hp * pr
				var d := pg.distance_to(hp.origin)
				if d > best:
					best = d
					tip = pg
			var hand_dir := (tip - hp.origin).normalized()
			var ang := rad_to_deg(fore.angle_to(hand_dir))
			line += "  %s: kulma %.0f° kyynärvarsi y=%.2f käsi y=%.2f" % [side, ang, fore.y, hand_dir.y]
		print(line)
		em.root.queue_free()
	get_tree().quit()
