extends SceneTree
## Kehittäjätyökalu: UAL1/UAL2-animaation pituus ja hetki, jolloin käsi ulottuu pisimmälle eteen (iskun osuma-ajan arvio).
## Käyttö: -- Anim1,Anim2,...
func _initialize() -> void:
	var names := (OS.get_cmdline_user_args()[0] as String).split(",")
	for p in ["res://assets/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb", "res://assets/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb"]:
		var root: Node = (load(p) as PackedScene).instantiate()
		get_root().add_child(root)
		var ap := root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
		for n in names:
			if not ap.has_animation(n):
				continue
			var a := ap.get_animation(n)
			ap.play(n)
			var best_t := 0.0
			var best_d := -1e9
			var steps := int(a.length * 30.0)
			for i in steps + 1:
				var t := minf(float(i) / 30.0, a.length)
				ap.seek(t, true)
				sk.force_update_all_bone_transforms()
				var pel := sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
				for h in ["hand_l", "hand_r"]:
					var hp := sk.get_bone_global_pose(sk.find_bone(h)).origin
					var reach := (hp - pel).z   # eteenpäin (+Z)
					if reach > best_d:
						best_d = reach
						best_t = t
			print("PEAK ", n, " pituus=%.2f huippu=%.2f s (ulottuma %.2f m)" % [a.length, best_t, best_d])
	quit()
