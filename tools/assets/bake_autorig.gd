extends SceneTree
## Automaattinen UAL-riggaus: sovittaa UAL-mannekiinin luuranko (65 luuta, samat nimet kuin UAL1/UAL2:ssa) riggaamattomaan humanoidiverkkoon,
## laskee pistekohtaiset luupainot ja tallentaa valmiin kohtauksen (Skeleton3D + ihoitettu MeshInstance3D). Tulos toimii `"ual": true` -malleina
## (EnemyModel) ja kaikki UAL1- ja UAL2-animaatiot toimivat sellaisinaan.
## Käyttö: tools\godot.cmd --headless --path . -s tools/assets/bake_autorig.gd -- <malli_id>   (parametrit: data/autorig.json)
## Menetelmä: (1) mannekiinin korkeus skaalataan verkon korkeuteen, (2) kädet: olkapää -> kämmen mitataan verkosta ja olkavarren lepokiertymä
## käännetään T-asennosta verkon (A-asennon) suuntaan, raajojen pituudet sovitetaan, (3) jalkojen leveys sovitetaan jalkaterien mukaan,
## (4) jokaisen pisteen painot = 4 lähintä luusegmenttiä (käänteinen etäisyys, `w_off`/`w_pow` data/autorig.json:ssa), puolten rajaus vasen/oikea.

const UAL_SCENE := "res://assets/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
const MANNEQUIN_H := 1.828717
## Painotettavat luut: [luu, hännän luu tai "TIP:<osa>"]. Sormet ja varvaslehdet eivät saa omia painoja (hallitaan käsi- ja jalkaluulla).
const SEGMENTS := [
	["pelvis", "spine_01"], ["spine_01", "spine_02"], ["spine_02", "spine_03"], ["spine_03", "neck_01"], ["neck_01", "Head"], ["Head", "TIP:head"],
	["clavicle_l", "upperarm_l"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["hand_l", "TIP:hand_l"],
	["clavicle_r", "upperarm_r"], ["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"], ["hand_r", "TIP:hand_r"],
	["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["foot_l", "ball_l"], ["ball_l", "ball_leaf_l"],
	["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["foot_r", "ball_r"], ["ball_r", "ball_leaf_r"],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0]
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/autorig.json"))[id]
	var ok := _bake(id, cfg)
	quit(0 if ok else 1)


## Verkon pisteet, normaalit, uv:t, indeksit ja materiaalit juurikoordinaatistossa.
func _collect(scene: Node3D) -> Array:
	var out: Array = []
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != scene:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in v.size():
				v[i] = xf * v[i]
				if nr.size() > i:
					nr[i] = (xf.basis * nr[i]).normalized()
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nr
			var src_names: PackedStringArray = PackedStringArray()
			var src_sk: Skeleton3D = null
			if m.skin != null:
				for bi in m.skin.get_bind_count():
					src_names.append(m.skin.get_bind_name(bi))
			var skn := m.get_node_or_null(m.skeleton) if m.skeleton != NodePath() else null
			if skn is Skeleton3D:
				src_sk = skn
				if src_names.is_empty():
					for bi in src_sk.get_bone_count():
						src_names.append(src_sk.get_bone_name(bi))
			out.append({"arrays": arr, "material": m.get_active_material(s), "src_names": src_names, "src_sk": src_sk})
	return out


## Jokaiselle pisteelle sen yhtenäisen kappaleen luu: pisteet hitsataan sijainnin mukaan, kappaleet muodostetaan kolmioista ja kappaleen painopisteen lähin luujana valitaan.
func _rigid_bones(arr: Array, seg_a: Array, seg_b: Array, seg_side: Array, seg_bone: Array, sk: Skeleton3D, h: float, sh_x: float) -> PackedInt32Array:
	var va: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var weld := {}
	var id := PackedInt32Array()
	id.resize(va.size())
	for i in va.size():
		var k := Vector3i(roundi(va[i].x * 2000.0), roundi(va[i].y * 2000.0), roundi(va[i].z * 2000.0))
		if not weld.has(k):
			weld[k] = weld.size()
		id[i] = weld[k]
	var par := PackedInt32Array()
	par.resize(weld.size())
	for i in par.size():
		par[i] = i
	var root := func(x: int) -> int:
		while par[x] != x:
			par[x] = par[par[x]]
			x = par[x]
		return x
	for t in range(0, idx.size(), 3):
		var a: int = root.call(id[idx[t]])
		for q in [1, 2]:
			var b: int = root.call(id[idx[t + q]])
			if a != b:
				par[b] = a
	var sum := {}
	var cnt := {}
	for i in va.size():
		var c: int = root.call(id[i])
		sum[c] = (sum.get(c, Vector3.ZERO) as Vector3) + va[i]
		cnt[c] = int(cnt.get(c, 0)) + 1
	# a piece that spans a good part of the body (a model made of one welded shell) cannot hang from a single bone: its points are
	# weighted smoothly like an ordinary mesh (-1), or the whole body would ride on the pelvis
	var box_lo := {}
	var box_hi := {}
	for i in va.size():
		var c: int = root.call(id[i])
		box_lo[c] = (box_lo.get(c, va[i]) as Vector3).min(va[i])
		box_hi[c] = (box_hi.get(c, va[i]) as Vector3).max(va[i])
	var comp_bone := {}
	var large := 0
	for c in sum:
		if ((box_hi[c] as Vector3) - (box_lo[c] as Vector3)).length() > 0.45 * h:
			comp_bone[c] = -1
			large += 1
			continue
		var p: Vector3 = (sum[c] as Vector3) / float(cnt[c])
		var best := INF
		var bone := sk.find_bone("pelvis")
		for j in seg_a.size():
			if seg_side[j] != 0.0 and seg_side[j] * p.x < -0.03 * h:
				continue
			var bn := sk.get_bone_name(seg_bone[j])
			if (bn.begins_with("upperarm") or bn.begins_with("lowerarm") or bn.begins_with("hand")) and seg_side[j] * p.x < 0.55 * sh_x:
				continue
			var d := _seg_dist(p, seg_a[j], seg_b[j])
			if d < best:
				best = d
				bone = seg_bone[j]
		comp_bone[c] = bone
	print("autorig: erillisiä kappaleita ", comp_bone.size(), ", joista suuria (pehmeät painot) ", large)
	var out := PackedInt32Array()
	out.resize(va.size())
	for i in va.size():
		out[i] = comp_bone[root.call(id[i])]
	return out


func _bake(id: String, cfg: Dictionary) -> bool:
	var scene: Node3D = (load(str(cfg["static"])) as PackedScene).instantiate()
	var surfaces := _collect(scene)
	if surfaces.is_empty():
		push_error("autorig: verkkoa ei löytynyt")
		return false
	# Verkon rajat
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for sf in surfaces:
		for v in (sf["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
			lo = lo.min(v)
			hi = hi.max(v)
	var H := hi.y - lo.y
	# Lattialle (y=0) ja x-keskitys jalkaterien mukaan
	var foot_l := []
	var foot_r := []
	for sf in surfaces:
		for v in (sf["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if v.y < lo.y + 0.05 * H and absf(v.x) < float(cfg.get("foot_max_x", 10.0)) * H:   # foot_max_x: maahan asti roikkuvat kädet eivät ole jalkoja
				(foot_l if v.x > 0.0 else foot_r).append(v)
	var cx := 0.0
	var cz := 0.0
	var cnt := 0
	for v in foot_l + foot_r:
		cx += v.x
		cz += v.z
		cnt += 1
	cx /= maxf(cnt, 1)
	cz /= maxf(cnt, 1)
	for sf in surfaces:
		var va: PackedVector3Array = sf["arrays"][Mesh.ARRAY_VERTEX]
		for i in va.size():
			va[i] = va[i] - Vector3(cx, lo.y, 0.0)
		sf["arrays"][Mesh.ARRAY_VERTEX] = va
	var ual: Node = (load(UAL_SCENE) as PackedScene).instantiate()
	var usk := ual.find_child("Skeleton3D", true, false) as Skeleton3D
	var sk := usk.duplicate() as Skeleton3D
	for c in sk.get_children():
		c.free()   # mannekiinin verkko pois
	# (1) Tasainen skaalaus mannekiinista verkon korkeuteen (kaikki luiden paikalliset siirtymät)
	var bh := float(cfg.get("body_h", 1.0))   # vartalon osuus korkeudesta (esim. pitkä pää kuten metsänvartijalla: luuranko vain pään alle)
	var s := H * bh / MANNEQUIN_H
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		sk.set_bone_rest(i, Transform3D(r.basis, r.origin * s))
	sk.reset_bone_poses()
	# Jalkaterien keskikohta z: sovita jalkaluu verkon jalkaterän keskelle
	# (2) Kädet: erotetaan jaloista sivuttaisen aukon perusteella (korkeuskaista 0,2-0,5 H), olkapää verkosta, kämmen = kauimmainen piste
	var xs: Array = []
	for sf in surfaces:
		for v in (sf["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if v.y > 0.2 * H and v.y < 0.5 * H and v.x > 0.0:
				xs.append(v.x)
	xs.sort()
	var gap_lo := 0.0
	var gap_hi := 0.0
	for i in range(1, xs.size()):
		if xs[i] - xs[i - 1] > gap_hi - gap_lo:
			gap_lo = xs[i - 1]
			gap_hi = xs[i]
	var arm_thr := (gap_lo + gap_hi) * 0.5
	if float(cfg.get("arm_min_x", 0.0)) > 0.0:
		arm_thr = float(cfg["arm_min_x"]) * H   # mallikohtainen käsialueen alaraja (suhteessa H)
	print("autorig ", id, " käsien raja x=", arm_thr / H, " H (aukko ", gap_lo / H, "-", gap_hi / H, ")")
	var sh_band_x := 0.0
	for sf in surfaces:
		for v in (sf["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if v.y > 0.72 * H * bh and v.y < 0.82 * H * bh:
				sh_band_x = maxf(sh_band_x, absf(v.x))
	var sh_x := float(cfg.get("shoulder_x", 0.0)) * H if float(cfg.get("shoulder_x", 0.0)) > 0.0 else 0.72 * sh_band_x
	var sh_y := float(cfg.get("shoulder_y", 0.79)) * H
	var hand_len := float(cfg.get("hand_len", 0.11)) * H
	for side in [["l", 1.0], ["r", -1.0]]:
		var sgn: float = side[1]
		var ub0 := sk.find_bone("upperarm_" + side[0])
		var sh_target := Vector3(sgn * sh_x, sh_y, sk.get_bone_global_rest(ub0).origin.z)
		var pg := sk.get_bone_global_rest(sk.get_bone_parent(ub0))
		var rr0 := sk.get_bone_rest(ub0)
		sk.set_bone_rest(ub0, Transform3D(rr0.basis, pg.affine_inverse() * sh_target))
		var sh := sk.get_bone_global_rest(ub0).origin
		var best := sh
		var bd := 0.0
		var min_y := float(cfg.get("arm_min_y", 0.0)) * H
		var max_y := float(cfg.get("arm_max_y", 0.62)) * H   # T-asennon malleilla kädet ovat olkapään korkeudella (esim. 0,9)
		for sf in surfaces:
			for v in (sf["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if sgn * v.x > arm_thr and v.y < max_y and v.y >= min_y:
					var d := v.distance_to(sh)
					if d > bd:
						bd = d
						best = v
		print("autorig ", id, " käsi ", side[0], ": olkapää ", sh, " -> kärki ", best, " pituus ", bd / H, " H")
		var arm_len := maxf(bd - hand_len, 0.25 * H)
		var dir := (best - sh).normalized()
		var upper_old := sk.get_bone_rest(sk.find_bone("lowerarm_" + side[0])).origin.length()
		var lower_old := sk.get_bone_rest(sk.find_bone("hand_" + side[0])).origin.length()
		var k := arm_len / (upper_old + lower_old)
		for bn in ["lowerarm_", "hand_"]:
			var bi := sk.find_bone(bn + side[0])
			var r := sk.get_bone_rest(bi)
			sk.set_bone_rest(bi, Transform3D(r.basis, r.origin * k))
		var hk := hand_len / maxf(0.2 * s * 1.0, 0.0001) * 0.0 + 1.0
		for bi in sk.get_bone_count():
			var nm := sk.get_bone_name(bi)
			if nm.ends_with("_" + side[0]) and (nm.begins_with("index") or nm.begins_with("middle") or nm.begins_with("ring") or nm.begins_with("pinky") or nm.begins_with("thumb")):
				var r2 := sk.get_bone_rest(bi)
				sk.set_bone_rest(bi, Transform3D(r2.basis, r2.origin * k * hk))
		var t_dir := Vector3(sgn, 0, 0)
		var ub := sk.find_bone("upperarm_" + side[0])
		var g := sk.get_bone_global_rest(ub)
		var rot := Quaternion(t_dir, dir)
		var parent_g := sk.get_bone_global_rest(sk.get_bone_parent(ub))
		var new_g_basis := Basis(rot) * g.basis
		var local_basis := parent_g.basis.inverse() * new_g_basis
		var rr := sk.get_bone_rest(ub)
		sk.set_bone_rest(ub, Transform3D(local_basis.orthonormalized(), rr.origin))
	# Selkä, kaula ja pää: etusuunnan (z) sovitus verkon painopisteisiin (esim. kumara asento)
	sk.reset_bone_poses()
	for sp in [["pelvis", 0.52, 0.58], ["spine_01", 0.58, 0.65], ["spine_02", 0.65, 0.73], ["spine_03", 0.73, 0.80], ["neck_01", 0.82, 0.88], ["Head", 0.88, 0.99]]:
		var zsum := 0.0
		var zn := 0
		var ysum := 0.0
		for sf in surfaces:
			for v in (sf["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if v.y > float(sp[1]) * H * bh and v.y < float(sp[2]) * H * bh and absf(v.x) < 0.15 * H:
					zsum += v.z
					zn += 1
		if zn > 20:
			var bi := sk.find_bone(str(sp[0]))
			var cur := sk.get_bone_global_rest(bi).origin
			var tgt := Vector3(cur.x, cur.y, zsum / zn)
			var pgb := sk.get_bone_global_rest(sk.get_bone_parent(bi))
			var rb := sk.get_bone_rest(bi)
			sk.set_bone_rest(bi, Transform3D(rb.basis, pgb.affine_inverse() * tgt))
			sk.reset_bone_poses()
	# (3) Jalat: lantion sivuttaissiirtymä jalkaterien mukaan
	var fx_l := 0.0
	var fx_r := 0.0
	for v in foot_l:
		fx_l += v.x - cx
	for v in foot_r:
		fx_r += v.x - cx
	fx_l /= maxf(foot_l.size(), 1)
	fx_r /= maxf(foot_r.size(), 1)
	for side in [["l", fx_l], ["r", fx_r]]:
		var ti := sk.find_bone("thigh_" + side[0])
		var rt := sk.get_bone_rest(ti)
		sk.set_bone_rest(ti, Transform3D(rt.basis, Vector3(float(side[1]), rt.origin.y, rt.origin.z)))
	sk.reset_bone_poses()
	# (4) Painot
	var seg_a: Array[Vector3] = []
	var seg_b: Array[Vector3] = []
	var seg_bone: Array[int] = []
	var seg_side: Array[float] = []
	var head_top := Vector3(sk.get_bone_global_rest(sk.find_bone("Head")).origin.x, hi.y - lo.y, sk.get_bone_global_rest(sk.find_bone("Head")).origin.z)
	for sg in SEGMENTS:
		var bi := sk.find_bone(sg[0])
		var a := sk.get_bone_global_rest(bi).origin
		var tail := str(sg[1])
		var b: Vector3
		if tail == "TIP:head":
			b = head_top
		elif tail.begins_with("TIP:"):
			var hb := sk.find_bone(tail.substr(4))
			var pa := sk.get_bone_global_rest(sk.get_bone_parent(hb)).origin
			b = a + (a - pa).normalized() * 0.1 * H
		else:
			b = sk.get_bone_global_rest(sk.find_bone(tail)).origin
		seg_a.append(a)
		seg_b.append(b)
		seg_bone.append(bi)
		var nm := str(sg[0])
		seg_side.append(1.0 if nm.ends_with("_l") else (-1.0 if nm.ends_with("_r") else 0.0))
	var w_off := float(cfg.get("w_off", 0.05))
	var w_pow := float(cfg.get("w_pow", 2.5))
	var mesh := ArrayMesh.new()
	var mats: Array = []
	for sf in surfaces:
		var arr: Array = sf["arrays"]
		var va: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(va.size() * 4)
		weights.resize(va.size() * 4)
		var src_bones: PackedInt32Array = arr[Mesh.ARRAY_BONES] if arr[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var src_w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS] if arr[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var transfer := bool(cfg.get("transfer_weights", false)) and src_bones.size() >= va.size() * 4 and not (sf["src_names"] as PackedStringArray).is_empty()
		var per := src_bones.size() / maxi(va.size(), 1)
		var to_ual := PackedInt32Array()
		if transfer:
			# the source (Mixamo) skeleton's own skin weights, mapped to UAL bones: unmapped bones (fingers, toe tips, head top) climb to their mapped parent
			var names: PackedStringArray = sf["src_names"]
			var ssk: Skeleton3D = sf["src_sk"]
			for ni in names.size():
				var nm := String(names[ni])
				var u := -1
				var guard := 0
				while u < 0 and nm != "" and guard < 12:
					if MixamoRetarget.BONE_MAP.has(nm):
						u = sk.find_bone(String(MixamoRetarget.BONE_MAP[nm]))
					else:
						var bi2 := ssk.find_bone(nm) if ssk != null else -1
						var par2 := ssk.get_bone_parent(bi2) if bi2 >= 0 else -1
						nm = ssk.get_bone_name(par2) if par2 >= 0 else ""
					guard += 1
				to_ual.append(maxi(u, sk.find_bone("pelvis")))
		# "rigid": mallin erilliset kappaleet (kivet) kiinnitetään kukin kokonaan lähimpään luuhun, jottei kivimöhkäle veny (golemit)
		var rigid_bone := PackedInt32Array()
		if bool(cfg.get("rigid", false)):
			rigid_bone = _rigid_bones(sf["arrays"], seg_a, seg_b, seg_side, seg_bone, sk, H, sh_x)
		for i in va.size():
			if not rigid_bone.is_empty() and rigid_bone[i] >= 0:
				bones[i * 4] = rigid_bone[i]
				weights[i * 4] = 1.0
				for q in range(1, 4):
					bones[i * 4 + q] = 0
					weights[i * 4 + q] = 0.0
				continue
			if transfer:
				var acc := {}
				for q in per:
					var wv := src_w[i * per + q]
					if wv <= 0.0:
						continue
					var ub: int = to_ual[src_bones[i * per + q]]
					acc[ub] = float(acc.get(ub, 0.0)) + wv
				var keys := acc.keys()
				keys.sort_custom(func(x, y) -> bool: return acc[x] > acc[y])
				var tot := 0.0
				for q in mini(4, keys.size()):
					tot += float(acc[keys[q]])
				for q in 4:
					bones[i * 4 + q] = int(keys[q]) if q < keys.size() else 0
					weights[i * 4 + q] = (float(acc[keys[q]]) / maxf(tot, 0.000001)) if q < keys.size() else 0.0
				continue
			var p := va[i]
			var cand: Array = []
			for j in seg_a.size():
				if seg_side[j] != 0.0 and seg_side[j] * p.x < -0.03 * H:
					continue
				var bn := sk.get_bone_name(seg_bone[j])
				if (bn.begins_with("upperarm") or bn.begins_with("lowerarm") or bn.begins_with("hand")) and seg_side[j] * p.x < 0.55 * sh_x:
					continue   # käsiluut eivät vaikuta vartalon keskiosaan
				var d := _seg_dist(p, seg_a[j], seg_b[j])
				cand.append([d, j])
			cand.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
			var wsum := 0.0
			for q in 4:
				var w := 0.0
				var bone := 0
				if q < cand.size():
					var d: float = cand[q][0]
					w = 1.0 / pow(d + w_off * H, w_pow)   # larger offset / lower power = softer joint blending (rounder elbows, less pinching under big bends)
					bone = seg_bone[cand[q][1]]
				bones[i * 4 + q] = bone
				weights[i * 4 + q] = w
				wsum += w
			for q in 4:
				weights[i * 4 + q] /= maxf(wsum, 0.000001)
		# "tail_z": häntä (selän taakse ulottuvat matalat pisteet) seuraa lantiota, jottei se veny jalkaluiden mukana
		if cfg.has("tail_z"):
			var pelvis := sk.find_bone("pelvis")
			for i in va.size():
				if va[i].y > 0.6 * H:
					continue
				var t := clampf((float(cfg["tail_z"]) * H - va[i].z) / (0.08 * H), 0.0, 1.0)
				if t <= 0.0:
					continue
				var small := 0   # sekoitetaan lantio pienimmän painon paikalle
				for q in range(1, 4):
					if weights[i * 4 + q] < weights[i * 4 + small]:
						small = q
				var rest := 0.0
				for q in 4:
					if q != small:
						rest += weights[i * 4 + q]
				for q in 4:
					weights[i * 4 + q] *= (1.0 - t) / maxf(rest, 0.000001)
				bones[i * 4 + small] = pelvis
				weights[i * 4 + small] = t if rest > 0.000001 else 1.0
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mats.append(sf["material"])
	for i in mats.size():
		mesh.surface_set_material(i, mats[i])
	# Kohtaus: Rig -> Armature -> Skeleton3D -> Body
	var root := Node3D.new()
	root.name = "Rig"
	var arm := Node3D.new()
	arm.name = "Armature"
	root.add_child(arm)
	arm.owner = root
	arm.add_child(sk)
	sk.owner = root
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh
	sk.add_child(mi)
	mi.owner = root
	mi.skeleton = NodePath("..")
	mi.skin = sk.create_skin_from_rest_transforms()
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, str(cfg["out"]))
	print("autorig ", id, ": ", "tallennettu " + str(cfg["out"]) if err == OK else "VIRHE %d" % err, "  H=", H, " s=", s)
	return err == OK


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)
