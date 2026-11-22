extends SceneTree
func _initialize() -> void:
	for p in ["res://assets/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb", "res://assets/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb"]:
		var root: Node = (load(p) as PackedScene).instantiate()
		var ap := root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
		print("== ", p.get_file(), " luut=", sk.get_bone_count(), " pelvis y=", sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y)
		var names := []
		for n in ap.get_animation_list():
			names.append("%s(%.2f%s)" % [n, ap.get_animation(n).length, "L" if ap.get_animation(n).loop_mode != 0 else ""])
		print(", ".join(names))
	quit()
