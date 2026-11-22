extends SceneTree
func _init() -> void:
	var lib := load("res://assets/generated/meshy/mixamo_anims.res") as AnimationLibrary
	for n in lib.get_animation_list():
		var a := lib.get_animation(n)
		print(n, " | ", snappedf(a.length, 0.01), " s | raitoja ", a.get_track_count(), " | loop ", a.loop_mode, " | hips_y ", snappedf(float(a.get_meta("hips_y")), 0.001))
	quit()
