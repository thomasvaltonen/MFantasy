extends SceneTree
## Mallin mitat ja animaatiot: godot --headless --path . -s debug/probes/model_size.gd -- <res://polku> [skaala] ...
var _done := false

func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var path := args[i]
		var sc := float(args[i + 1]) if i + 1 < args.size() and args[i + 1].is_valid_float() else 1.0
		i += 2 if i + 1 < args.size() and args[i + 1].is_valid_float() else 1
		var n: Node3D = (load(path) as PackedScene).instantiate()
		root.add_child(n)
		n.scale = Vector3.ONE * sc
		var box := AABB(); var first := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var b := mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b); first = false
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		var anims := (ap[0] as AnimationPlayer).get_animation_list() if ap.size() > 0 else PackedStringArray()
		print("SIZE ", path, " x", sc, " size=", box.size, " pos=", box.position, " anims=", anims)
	return true
