extends SceneTree
## Kehittäjätyökalu: tulostaa UAL-luurangon luut (nimi, vanhempi, lepopaikka, lepokiertymä) ja mannekiinin mitat.
func _initialize() -> void:
	var path := "res://assets/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
	var root: Node = (load(path) as PackedScene).instantiate()
	var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
	print("ROOT ", root.name, " skeleton path: ", root.get_path_to(sk))
	var n := root
	while n != null and n != sk:
		if n is Node3D:
			print("ANCESTOR ", n.name, " ", (n as Node3D).transform)
		n = n.get_child(0) if n.get_child_count() > 0 else null
	for mi in sk.find_children("*", "MeshInstance3D", false, false):
		print("MESH ", mi.name, " aabb ", (mi as MeshInstance3D).get_aabb())
	for i in sk.get_bone_count():
		var g := sk.get_bone_global_rest(i)
		var p := sk.get_bone_parent(i)
		print("B %2d %-14s p=%-12s g=(%.3f %.3f %.3f) rot=(%.2f %.2f %.2f %.2f)" % [i, sk.get_bone_name(i), sk.get_bone_name(p) if p >= 0 else "-", g.origin.x, g.origin.y, g.origin.z, g.basis.get_rotation_quaternion().x, g.basis.get_rotation_quaternion().y, g.basis.get_rotation_quaternion().z, g.basis.get_rotation_quaternion().w])
	var u2 := (load("res://assets/_source/universal_animation_2_owner/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb") as PackedScene) if ResourceLoader.exists("res://assets/_source/universal_animation_2_owner/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb") else null
	print("UAL2 ladattavissa: ", u2 != null)
	quit()
