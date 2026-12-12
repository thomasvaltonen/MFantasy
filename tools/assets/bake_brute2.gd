extends SceneTree
## Brute-goblinin uusi malli (11.12.2026, käyttäjän riggattu "sturdier goblin"): vain hahmo ja luuranko, mallin omat animaatiot jätetään pois
## (pelin animaatiot tulevat Mixamo-/UAL-kirjastosta). Käyttö: tools\godot.cmd --headless --path . -s tools/assets/bake_brute2.gd
const SRC := "res://assets/generated/goblin_sturdy/brute_src.glb"
const OUT := "res://assets/generated/goblin_sturdy/goblin_brute_rigged.scn"
const OLD := "res://assets/generated/goblin_sturdy/goblin_brute_rigged_old.scn"


func _height(root: Node3D) -> float:
	var top := -INF
	var low := INF
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		top = maxf(top, b.end.y)
		low = minf(low, b.position.y)
	return top - low


func _initialize() -> void:
	var root: Node3D = (load(SRC) as PackedScene).instantiate()
	var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
	print("bake_brute2: luut ", sk.get_bone_count() if sk != null else -1, " korkeus ", _height(root))
	for n in root.find_children("*", "AnimationPlayer", true, false):
		print("  poistetaan animaatiot: ", (n as AnimationPlayer).get_animation_list())
		n.get_parent().remove_child(n)
		n.free()
	if ResourceLoader.exists(OUT):
		var old: Node3D = (load(OUT) as PackedScene).instantiate()
		print("  vanha malli korkeus ", _height(old))
		old.free()
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://assets/generated/goblin_sturdy/goblin_brute_new.scn", ResourceSaver.FLAG_COMPRESS)
	print("bake_brute2: ", "ok" if err == OK else "VIRHE %d" % err)
	root.free()
	quit(0 if err == OK else 1)
