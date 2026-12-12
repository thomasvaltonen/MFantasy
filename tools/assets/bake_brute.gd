extends SceneTree
## Brute-goblinin riggi: Meshyn oma luuranko ja ihopainot, paitsi että kyynärpään ja ranteen väli (kyynärsuojat) sidotaan kokonaan
## kyynärvarren luuhun. Meshyn painot vetivät suojat osittain olkavarren mukaan, jolloin ne venyivät levyiksi käden taipuessa.
## Käyttö: tools\godot.cmd --headless --path . -s tools/assets/bake_brute.gd

const SRC := "res://assets/generated/meshy/goblin_strength_1.scn"
const OUT := "res://assets/generated/goblin_sturdy/goblin_brute_rigged.scn"
const REACH := 0.16   # suojan etäisyys kyynärvarren akselista enintään (m, lähdemallin mitoissa)


func _initialize() -> void:
	var root: Node3D = (load(SRC) as PackedScene).instantiate()
	var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
	var changed := 0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var skin := mi.skin
		var binds := {}   # luun nimi -> sidontaindeksi
		for b in skin.get_bind_count():
			var bn := String(skin.get_bind_name(b))
			binds[bn if bn != "" else sk.get_bone_name(skin.get_bind_bone(b))] = b
		var out := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / verts.size()
			for side in ["Left", "Right"]:
				var fore: String = "mixamorig_%sForeArm" % side
				var elbow := sk.get_bone_global_rest(sk.find_bone(fore)).origin
				var wrist := sk.get_bone_global_rest(sk.find_bone("mixamorig_%sHand" % side)).origin
				var bind: int = binds[fore]
				var axis := wrist - elbow
				var to_sk := skin.get_bind_pose(bind)
				var from_mesh := sk.get_bone_global_rest(sk.find_bone(fore)) * to_sk
				for i in verts.size():
					var p := from_mesh * verts[i]
					var t := (p - elbow).dot(axis) / axis.length_squared()
					if t < -0.05 or t > 1.0 or p.distance_to(elbow + axis * clampf(t, 0.0, 1.0)) > REACH:
						continue
					var k := smoothstep(-0.05, 0.1, t) * (1.0 - smoothstep(0.93, 1.0, t))   # liitoksissa alkuperäiset painot sekoittuvat pehmeästi
					if k <= 0.0:
						continue
					var acc := {bind: k}
					for q in per:
						var w := weights[i * per + q]
						if w > 0.0:
							acc[bones[i * per + q]] = float(acc.get(bones[i * per + q], 0.0)) + w * (1.0 - k)
					var keys := acc.keys()
					keys.sort_custom(func(x: int, y: int) -> bool: return acc[x] > acc[y])
					var total := 0.0
					for q in mini(per, keys.size()):
						total += float(acc[keys[q]])
					for q in per:
						bones[i * per + q] = int(keys[q]) if q < keys.size() else 0
						weights[i * per + q] = float(acc[keys[q]]) / total if q < keys.size() else 0.0
					changed += 1
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
			out.surface_set_material(s, mi.mesh.surface_get_material(s))
		mi.mesh = out
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, OUT, ResourceSaver.FLAG_COMPRESS)
	print("bake_brute: %d pistettä sidottu, %s" % [changed, "tallennettu " + OUT if err == OK else "VIRHE %d" % err])
	root.free()
	quit(0 if err == OK else 1)
