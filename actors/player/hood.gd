class_name HoodMesh
extends Node
## Huppu ja viitta (assets/generated/hood/, käyttäjän Meshy-mallit) ihoitettuina hahmon omaan luurankoon: kangas sovitetaan lepoasennossa
## päähän ja hartioille, työnnetään kehon ulkopuolelle (ettei keho pistä läpi) ja saa painot lähimmistä kehon pisteistä. Näin se liikkuu
## täsmälleen kehon mukana ilman erillistä seuraamista. Viitta ulottuu nilkkojen tuntumaan ja kädet piilotetaan sen alle (ArmHide);
## ne tulevat esiin vain lyödessä, heittäessä, syödessä ja taitoa käyttäessä. Muotokohtaiset säädöt models.json `hood` / `cloak`: {"scale", "up", "fwd"}.

const HOOD := "res://assets/generated/hood/hood.glb"
const CLOAK := "res://assets/generated/hood/cloak.glb"
const HOOD_H := 0.96
const CLOAK_W := 0.63
const CLOAK_H := 0.96
const SECTORS := 24  # kehon ääriviivan jako kulman mukaan

var player: Player
var visible := true:
	set(v):
		visible = v
		for m in _parts:
			if is_instance_valid(m):
				(m as MeshInstance3D).visible = v
		if _arms != null and is_instance_valid(_arms):
			_arms.active = v

var _sk: Skeleton3D
var _parts: Array = []
var _arms: ArmHide
var _check_t := 0.0


func _process(delta: float) -> void:
	if _arms != null and is_instance_valid(_arms) and player != null:
		var out := player.state in [Player.State.ATTACK, Player.State.SKILL, Player.State.EAT, Player.State.DEAD] or player._anim_lock > 0.0 or player.swimming
		_arms.shown = move_toward(_arms.shown, 1.0 if out else 0.0, delta * 10.0)
	_check_t -= delta
	if player == null or not visible or _check_t > 0.0:
		return
	_check_t = 0.5
	var sk := _find_skeleton()
	if sk != null and (sk != _sk or _parts.is_empty() or not is_instance_valid(_parts[0])):
		build(sk)


func _find_skeleton() -> Skeleton3D:
	var root: Node = player._em.root if player._em != null else player._model
	for n in root.find_children("*", "Skeleton3D", true, false):
		var s := n as Skeleton3D
		if s.is_visible_in_tree() and _bone(s, ["Head", "mixamorig_Head", "mixamorig:Head", "head"]) >= 0:
			return s
	return null


static func _bone(s: Skeleton3D, names: Array) -> int:
	for n in names:
		var b := s.find_bone(n)
		if b >= 0:
			return b
	return -1


func _tune(key: String) -> Dictionary:
	if player.run == null or not player.run.forms.has(player.run.form_id):
		return {}
	var mid := str(player.run.forms[player.run.form_id].get("model", ""))
	return (DataDB.models.get(mid, {}) as Dictionary).get(key, {})


func clear() -> void:
	for m in _parts:
		if is_instance_valid(m):
			var parent := (m as Node).get_parent()
			if parent != null:
				parent.remove_child(m)
			(m as Node).queue_free()
	_parts.clear()
	if _arms != null and is_instance_valid(_arms):
		if _arms.get_parent() != null:
			_arms.get_parent().remove_child(_arms)
		_arms.queue_free()
	_arms = null


## Kehon pisteet luurangon lepoasennon koordinaateissa: [paikka, normaali, luut(4), painot(4), pääluu].
func _body_points(sk: Skeleton3D) -> Array:
	var out: Array = []
	for n in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin == null or mi in _parts or mi.has_meta("cloth") or not mi.is_visible_in_tree():
			continue
		var skin := mi.skin
		var bind_bone := PackedInt32Array()
		var bind_xf: Array = []
		for i in skin.get_bind_count():
			var bb := skin.get_bind_bone(i)
			if bb < 0:
				bb = sk.find_bone(skin.get_bind_name(i))
			bind_bone.append(maxi(bb, 0))
			bind_xf.append(sk.get_bone_global_rest(maxi(bb, 0)) * skin.get_bind_pose(i))
		for surf in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(surf)
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(verts.size(), 1)
			for v in verts.size():
				var best := 0
				for q in range(1, per):
					if weights[v * per + q] > weights[v * per + best]:
						best = q
				var xf: Transform3D = bind_xf[bones[v * per + best]]
				var b4 := PackedInt32Array([0, 0, 0, 0])
				var w4 := PackedFloat32Array([0, 0, 0, 0])
				var total := 0.0
				for q in mini(per, 4):
					b4[q] = bind_bone[bones[v * per + q]]
					w4[q] = weights[v * per + q]
					total += w4[q]
				for q in 4:
					w4[q] /= maxf(total, 0.0001)
				out.append([xf * verts[v], (xf.basis * norms[v]).normalized() if norms.size() > v else Vector3.UP, b4, w4, bind_bone[bones[v * per + best]]])
	return out


static func _subtree(sk: Skeleton3D, root: int) -> Dictionary:
	var under := {root: true}
	for b in sk.get_bone_count():
		if under.has(sk.get_bone_parent(b)):
			under[b] = true
	return under


func build(sk: Skeleton3D) -> void:
	clear()
	_sk = sk
	var body := _body_points(sk)
	if body.is_empty():
		return
	var head := _bone(sk, ["Head", "mixamorig_Head", "mixamorig:Head", "head"])
	var neck := _bone(sk, ["neck_01", "mixamorig_Neck", "mixamorig:Neck", "neck"])
	var chest := _bone(sk, ["spine_03", "mixamorig_Spine2", "mixamorig:Spine2", "spine_02", "chest", "Spine2"])
	var arm_l := _bone(sk, ["upperarm_l", "mixamorig_LeftArm", "mixamorig:LeftArm", "UpperArm.L"])
	var arm_r := _bone(sk, ["upperarm_r", "mixamorig_RightArm", "mixamorig:RightArm", "UpperArm.R"])
	if head < 0 or arm_l < 0 or arm_r < 0:
		return
	var up := (sk.global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
	var right := sk.get_bone_global_rest(arm_r).origin - sk.get_bone_global_rest(arm_l).origin
	right = (right - up * right.dot(up))
	var shoulders := right.length()
	var fwd := up.cross(right.normalized()).normalized()
	var frame := Basis(up.cross(fwd).normalized(), up, fwd)   # mallin +X, +Y, +Z luurangon koordinaateissa
	# pään mitat ja koko hahmon korkeus
	var head_under := _subtree(sk, head)
	var to_local := frame.inverse()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var floor_y := INF
	var top_y := -INF
	for p in body:
		var l: Vector3 = to_local * (p[0] as Vector3)
		floor_y = minf(floor_y, l.y)
		top_y = maxf(top_y, l.y)
		if head_under.has(p[4]):
			lo = lo.min(l)
			hi = hi.max(l)
	if lo.x > hi.x:
		return
	var height := top_y - floor_y
	var hsize := hi - lo
	var hcenter := frame * ((lo + hi) * 0.5)
	var size := maxf(hsize.y * 0.85, hsize.z)
	var t := _tune("hood")
	var hs := size * 1.75 / HOOD_H * float(t.get("scale", 1.0))
	var h_xf := Transform3D(frame * Basis.from_scale(Vector3.ONE * hs), hcenter + up * size * (0.08 + float(t.get("up", 0.0))) + fwd * size * (-0.08 + float(t.get("fwd", 0.0))))
	_arms = ArmHide.new()
	_arms.bones = PackedInt32Array([arm_l, arm_r])
	sk.add_child(_arms)
	var c := _tune("cloak")
	var neck_at := sk.get_bone_global_rest(neck if neck >= 0 else head).origin
	var width := clampf(shoulders * 2.3, height * 0.46, height * 0.85) * float(c.get("scale", 1.0))
	var cs := width / CLOAK_W
	var top := neck_at + up * height * (0.12 + float(c.get("up", 0.0))) + fwd * height * float(c.get("fwd", 0.0))
	var length := maxf(top.dot(up) - (floor_y + height * 0.07), height * 0.4)   # helma nilkkojen tuntumaan
	var sy := length / CLOAK_H
	var c_xf := Transform3D(frame * Basis.from_scale(Vector3(cs, sy, cs * 1.4)), top - up * (length * 0.5) - fwd * height * 0.012)
	# painojen lähteet
	var arm_under := _subtree(sk, arm_l)
	arm_under.merge(_subtree(sk, arm_r))
	for nm in ["clavicle_l", "clavicle_r", "mixamorig_LeftShoulder", "mixamorig_RightShoulder", "mixamorig:LeftShoulder", "mixamorig:RightShoulder", "Shoulder.L", "Shoulder.R"]:
		var b := sk.find_bone(nm)
		if b >= 0:
			arm_under.merge(_subtree(sk, b))
	var leg := {}
	for nm in ["thigh_l", "thigh_r", "mixamorig_LeftUpLeg", "mixamorig_RightUpLeg", "mixamorig:LeftUpLeg", "mixamorig:RightUpLeg", "UpperLeg.L", "UpperLeg.R"]:
		var b := sk.find_bone(nm)
		if b >= 0:
			leg.merge(_subtree(sk, b))
	var torso: Array = body.filter(func(p: Array) -> bool: return not head_under.has(p[4]) and not arm_under.has(p[4]) and not leg.has(p[4]))
	var skull: Array = body.filter(func(p: Array) -> bool:
		return head_under.has(p[4]) and absf((to_local * ((p[0] as Vector3) - hcenter)).x) < size * 0.55)   # korvat saavat tulla läpi
	var margin := height * 0.018
	var collar := h_xf * Vector3(0, -0.2, 0)
	var step := height * 0.04
	var inv := frame.inverse()
	var chest_at := sk.get_bone_global_rest(chest if chest >= 0 else head).origin
	var head_hull := {"hull": _hull(skull, inv, hcenter, step, true), "center": hcenter, "ball": true}
	var body_hull := {"hull": _hull(torso, inv, chest_at, step, false), "center": chest_at, "ball": false}
	for h in [head_hull, body_hull]:
		h["frame"] = frame
		h["step"] = step
		h["margin"] = margin
		h["reach"] = height * 0.055
	_parts.append(_make(sk, HOOD, h_xf, [head_hull, body_hull], torso, head, up, collar.dot(up)))
	# viitta ei saa edestä nousta leuan eteen (kyyryssä asennossa se peittäisi kasvot)
	var chin := {"at": neck_at - up * height * 0.05, "fwd": fwd}
	_parts.append(_make(sk, CLOAK, c_xf, [body_hull], torso, -1, up, 0.0, chin, 0.35))


## Kehon ääriviiva akselin ympärillä: suurin etäisyys (sektori, korkeusjako). `ball`: pallokoordinaatit (pää), muuten lieriö (vartalo).
static func _hull(points: Array, inv: Basis, center: Vector3, step: float, ball: bool) -> Dictionary:
	var h := {}
	for p in points:
		var l: Vector3 = inv * ((p[0] as Vector3) - center)
		var k := _bin(l, step, ball)
		var r := l.length() if ball else Vector2(l.x, l.z).length()
		for da in [-1, 0, 1]:
			for dh in [-1, 0, 1]:   # naapurisektorit mukaan: ei reikiä pisteiden väliin
				var kk := Vector2i(posmod(k.x + da, SECTORS), k.y + dh)
				h[kk] = maxf(float(h.get(kk, 0.0)), r)
	return h


static func _bin(l: Vector3, step: float, ball: bool) -> Vector2i:
	var a := posmod(int(floor(atan2(l.x, l.z) / TAU * SECTORS)), SECTORS)
	var second := asin(clampf(l.y / maxf(l.length(), 0.0001), -1.0, 1.0)) / (PI / 10.0) if ball else l.y / step
	return Vector2i(a, int(floor(second)))


## Pisteiden hila lähimmän haun nopeuttamiseen.
static func _grid(points: Array, cell: float) -> Dictionary:
	var g := {}
	for p in points:
		var k := Vector3i(((p[0] as Vector3) / cell).floor())
		if not g.has(k):
			g[k] = []
		g[k].append(p)
	return g


static func _nearest(g: Dictionary, cell: float, at: Vector3, all: Array) -> Array:
	var k := Vector3i((at / cell).floor())
	var best: Array = []
	var best_d := INF
	for r in range(0, 4):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				for z in range(-r, r + 1):
					if maxi(maxi(absi(x), absi(y)), absi(z)) != r:
						continue
					for p in g.get(k + Vector3i(x, y, z), []):
						var d := at.distance_squared_to(p[0])
						if d < best_d:
							best_d = d
							best = p
		if not best.is_empty() and r >= 1:
			return best
	if best.is_empty():
		for p in all:
			var d := at.distance_squared_to(p[0])
			if d < best_d:
				best_d = d
				best = p
	return best


## Yksi kangaskappale: sovitus, työntö kehon ääriviivan ulkopuolelle ja painot. `head_bone` >= 0: kauluksen yläpuolinen osa päähän.
func _make(sk: Skeleton3D, path: String, xf: Transform3D, hulls: Array, weigh: Array, head_bone: int, up: Vector3, collar_h: float, chin: Dictionary = {}, flare: float = 0.0) -> MeshInstance3D:
	var scene := (load(path) as PackedScene).instantiate()
	var src := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var cell := maxf(float(hulls[0]["step"]) * 1.5, 0.001)
	var weigh_grid := _grid(weigh, cell)
	var arr := src.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(verts.size() * 4)
	weights.resize(verts.size() * 4)
	var cache := {}   # sama paikka (saumapisteet) saa saman tuloksen
	for i in verts.size():
		var key := Vector3i((verts[i] * 2000.0).round())
		if not cache.has(key):
			var from := verts[i]
			if flare > 0.0:   # helma levenee alas, jotta jalat mahtuvat liikkumaan
				var down := clampf((0.2 - from.y) / 0.67, 0.0, 1.0)
				from.x *= 1.0 + flare * down
				from.z *= 1.0 + flare * 1.6 * down
			var at: Vector3 = xf * from
			for h in hulls:
				var frame: Basis = h["frame"]
				var l: Vector3 = frame.inverse() * (at - (h["center"] as Vector3))
				var ball: bool = h["ball"]
				var need := float((h["hull"] as Dictionary).get(_bin(l, h["step"], ball), 0.0))
				var r := l.length() if ball else Vector2(l.x, l.z).length()
				var m := float(h["margin"])
				if need > 0.0 and r < need + m * 2.0 and r > 0.0001:
					# järjestys säilyy (kankaan sisä- ja ulkopinta eivät päädy samaan kohtaan), työntö enintään `reach`
					var want := need + m * 0.4 + clampf((r - (need - m * 4.0)) / (m * 6.0), 0.0, 1.0) * m * 1.6
					var f := minf(maxf(want, r), r + float(h["reach"])) / r
					l = l * f if ball else Vector3(l.x * f, l.y, l.z * f)
					at = (h["center"] as Vector3) + frame * l
			if not chin.is_empty():
				var rel: Vector3 = at - (chin["at"] as Vector3)
				if rel.dot(chin["fwd"]) > 0.0 and rel.dot(up) > 0.0:
					at -= up * rel.dot(up)
			var b4: PackedInt32Array
			var w4: PackedFloat32Array
			if head_bone >= 0 and at.dot(up) > collar_h:
				b4 = PackedInt32Array([head_bone, 0, 0, 0])
				w4 = PackedFloat32Array([1, 0, 0, 0])
			else:
				var s := _nearest(weigh_grid, cell, at, weigh)
				b4 = s[2]
				w4 = s[3]
			cache[key] = [at, b4, w4]
		var got: Array = cache[key]
		verts[i] = got[0]
		if norms.size() > i:
			norms[i] = (xf.basis * norms[i]).normalized()
		for q in 4:
			bones[i * 4 + q] = got[1][q]
			weights[i * 4 + q] = got[2][q]
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := (src.get_active_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	mat.albedo_color = Color(0.55, 0.47, 0.42)
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	scene.free()
	var out := MeshInstance3D.new()
	out.set_meta("cloth", true)
	out.mesh = mesh
	sk.add_child(out)
	out.skeleton = NodePath("..")
	var skin := Skin.new()
	for b in sk.get_bone_count():
		skin.add_bind(b, sk.get_bone_global_rest(b).affine_inverse())
	out.skin = skin
	return out
