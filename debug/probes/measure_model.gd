extends Node
## Kehittäjätyökalu: mittaa mallin luiden alimman pisteen animaatioiden aikana.
## Käyttö: godot --headless --path . debug/probes/measure_model.tscn -- <malli_id>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var model_id: String = args[0] if args.size() > 0 else "dragon"
	var em := EnemyModel.create(model_id, Color.WHITE, 1.0)
	add_child(em.root)
	var inst := em.root.get_child(0) as Node3D
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		for c in inst.find_children("*", "Skeleton3D", true, false):
			sk = c
	print("malli=", model_id, " luita=", sk.get_bone_count(), " inst.position.y=", inst.position.y, " root.scale=", em.root.scale.y)
	var rest_min := 999.0
	for i in sk.get_bone_count():
		rest_min = minf(rest_min, (sk.global_transform * sk.get_bone_global_rest(i).origin).y)
	print("lepo  alin luu y = %.3f (maailma)" % rest_min)
	for logical in ["idle", "walk", "jog", "telegraph", "death"]:
		if not em.has_anim(logical):
			continue
		var an := em.ap.get_animation(em._resolve(logical))
		var mn := 999.0
		var mx := -999.0
		var steps := 24
		em.play(logical, 1.0, 0.0)
		for s in steps + 1:
			em.ap.seek(an.length * s / steps, true)
			em.ap.advance(0.0)
			for i in sk.get_bone_count():
				var y := (sk.global_transform * sk.get_bone_global_pose(i).origin).y
				mn = minf(mn, y)
				mx = maxf(mx, y)
		print("%-9s alin luu y=%.3f  ylin=%.3f  (kesto %.2f s)" % [logical, mn, mx, an.length])
	get_tree().quit()
