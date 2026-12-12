extends SceneTree
func _init() -> void:
	var lib: AnimationLibrary = load("res://assets/generated/meshy/mixamo_anims.res")
	for n in lib.get_animation_list():
		print("ANIM ", n, " ", snappedf(lib.get_animation(n).length, 0.01))
	quit()
