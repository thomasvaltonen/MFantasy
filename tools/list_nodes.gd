extends SceneTree
func _initialize() -> void:
	var n := (load("res://assets/Dungeon-assets.fbx") as PackedScene).instantiate()
	var names: Array = []
	for c in n.get_children():
		names.append(c.name)
	print(names)
	quit()
