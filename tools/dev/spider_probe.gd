extends SceneTree
func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var inst := (load(p) as PackedScene).instantiate()
		var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		var legs := SpiderGait.detect_legs(sk)
		var sides := [0, 0]
		var lens := []
		for l in legs:
			sides[0 if l["side"] < 0 else 1] += 1
			lens.append(l["chain"].size())
		print(p.get_file(), " | jalkoja ", legs.size(), " vasen/oikea ", sides, " ketjut ", lens)
		inst.free()
	quit()
