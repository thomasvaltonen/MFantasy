class_name MixamoRetarget
extends RefCounted
## Mixamo-kirjaston (assets/generated/meshy/mixamo_anims.res) animaatiot UAL-/Unreal-nimisille luurankoille (goblin, golem, imp, orc ym.).
## Menetelmä: Mixamo-luurangon maailmanpyörähdys lepoasennosta (delta) sovelletaan kohdeluurangon lepoasentoon, joten myös eri lepoasennot toimivat
## (molemmat T-asentoja, sama akselisto: Y ylös, +Z eteen, vasen +X). Luut ilman vastinetta jäävät kohteen lepoasentoon ja seuraavat vanhempaansa.
## Tulos välimuistissa (luurankoon ja animaatioon sidottu avain).

const REF_SCENE := "res://assets/generated/meshy/goblin_strength_1.scn"   # Mixamo-luurangon lepoasento
const FPS := 30.0

const BONE_MAP := {
	"mixamorig_Hips": "pelvis", "mixamorig_Spine": "spine_01", "mixamorig_Spine1": "spine_02", "mixamorig_Spine2": "spine_03",
	"mixamorig_Neck": "neck_01", "mixamorig_Head": "Head",
	"mixamorig_LeftShoulder": "clavicle_l", "mixamorig_LeftArm": "upperarm_l", "mixamorig_LeftForeArm": "lowerarm_l", "mixamorig_LeftHand": "hand_l",
	"mixamorig_RightShoulder": "clavicle_r", "mixamorig_RightArm": "upperarm_r", "mixamorig_RightForeArm": "lowerarm_r", "mixamorig_RightHand": "hand_r",
	"mixamorig_LeftUpLeg": "thigh_l", "mixamorig_LeftLeg": "calf_l", "mixamorig_LeftFoot": "foot_l", "mixamorig_LeftToeBase": "ball_l",
	"mixamorig_RightUpLeg": "thigh_r", "mixamorig_RightLeg": "calf_r", "mixamorig_RightFoot": "foot_r", "mixamorig_RightToeBase": "ball_r",
}

class RigRest extends RefCounted:
	var bones: Dictionary[String, int] = {}
	var parents := PackedInt32Array()
	var positions := PackedVector3Array()
	var rotations: Array[Quaternion] = []
	var global_rotations: Array[Quaternion] = []
	var global_heights := PackedFloat32Array()

	func _init(skeleton: Skeleton3D) -> void:
		for i in skeleton.get_bone_count():
			bones[skeleton.get_bone_name(i)] = i
			var parent := skeleton.get_bone_parent(i)
			var rest := skeleton.get_bone_rest(i)
			var rotation := rest.basis.get_rotation_quaternion()
			parents.append(parent)
			positions.append(rest.origin)
			rotations.append(rotation)
			global_rotations.append(rotation if parent < 0 else global_rotations[parent] * rotation)
			global_heights.append(skeleton.get_bone_global_rest(i).origin.y)


static var _ref: RigRest
static var _cache := {}


## Mixamo-luurankoisten kohteiden (Meshy-mallit) luunimikartta: samat nimet, vain Mixamo-luut jotka UAL-kartassakin ovat.
static func identity_map() -> Dictionary:
	var m := {}
	for k in BONE_MAP:
		m[k] = k
	return m


static func _reference_rest() -> RigRest:
	if _ref == null:
		var root := (load(REF_SCENE) as PackedScene).instantiate()
		var skeleton := root.find_child("Skeleton3D", true, false) as Skeleton3D
		_ref = RigRest.new(skeleton)
		root.free()
	return _ref


static func _global_rests(sk: Skeleton3D) -> Array:
	var g := []
	g.resize(sk.get_bone_count())
	for i in sk.get_bone_count():
		var par := sk.get_bone_parent(i)
		var q := sk.get_bone_rest(i).basis.get_rotation_quaternion()
		g[i] = q if par < 0 else (g[par] as Quaternion) * q   # vanhempi on aina ennen lasta Godotin luujärjestyksessä
	return g


## `src`: Mixamo-animaatio kirjastosta; `dst`: kohdeluuranko; `sk_path`: sen polku AnimationPlayerin suhteen; `key`: välimuistiavain (esim. mallin tunnus + animaation nimi).
static func retarget(src: Animation, dst: Skeleton3D, sk_path: String, key: String, bone_map: Dictionary = BONE_MAP, ref_sk: Skeleton3D = null, ref_hips_name := "mixamorig_Hips", dst_hips_name := "pelvis") -> Animation:
	if _cache.has(key):
		return (_cache[key] as Animation).duplicate()
	var ref := RigRest.new(ref_sk) if ref_sk != null else _reference_rest()
	var dst_g := _global_rests(dst)
	# Mixamo-raidat luuindeksin mukaan
	var rot_tr := {}
	var pos_tr := {}
	for ti in src.get_track_count():
		var b: int = ref.bones.get(String(src.track_get_path(ti)).get_slice(":", 1), -1)
		if b < 0:
			continue
		if src.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			rot_tr[b] = ti
		elif src.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			pos_tr[b] = ti
	var out := Animation.new()
	out.length = src.length
	out.loop_mode = src.loop_mode
	var mapped := {}   # kohdeluu -> Mixamo-luu
	for mname in bone_map:
		var mi: int = ref.bones.get(mname, -1)
		var ui := dst.find_bone(bone_map[mname])
		if mi >= 0 and ui >= 0:
			mapped[ui] = mi
	var tracks := {}
	for ui in mapped:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, NodePath(sk_path + ":" + dst.get_bone_name(ui)))
		tracks[ui] = t
	var hips_u := dst.find_bone(dst_hips_name)
	var hips_m: int = ref.bones.get(ref_hips_name, -1)
	var pos_t := -1
	var ratio := 1.0
	if hips_u >= 0 and hips_m >= 0 and pos_tr.has(hips_m):
		pos_t = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(pos_t, NodePath(sk_path + ":" + dst_hips_name))
		ratio = dst.get_bone_global_rest(hips_u).origin.y / maxf(float(src.get_meta("hips_y", ref.global_heights[hips_m])), 0.0001)
	# Lantion siirtymä luurangon tilassa: lantion vanhempiluu voi olla käännetty (UAL:n root: Z ylös), joten siirtymä muunnetaan molemmissa päissä
	var shift := Quaternion.IDENTITY
	if pos_t >= 0:
		var ref_parent := ref.parents[hips_m]
		var dst_parent := dst.get_bone_parent(hips_u)
		var from_parent: Quaternion = ref.global_rotations[ref_parent] if ref_parent >= 0 else Quaternion.IDENTITY
		var to_parent: Quaternion = (dst_g[dst_parent] as Quaternion) if dst_parent >= 0 else Quaternion.IDENTITY
		shift = to_parent.inverse() * from_parent
	var n := maxi(int(ceil(src.length * FPS)), 1)
	var nb := ref.parents.size()
	var nd := dst.get_bone_count()
	for f in n + 1:
		var tm := minf(float(f) / FPS, src.length)
		var gm := []
		gm.resize(nb)
		for i in nb:
			var loc: Quaternion = ref.rotations[i]
			if rot_tr.has(i):
				loc = src.rotation_track_interpolate(rot_tr[i], tm)
			var par := ref.parents[i]
			gm[i] = loc if par < 0 else (gm[par] as Quaternion) * loc
		var gt := []
		gt.resize(nd)
		for u in nd:
			var par := dst.get_bone_parent(u)
			var g: Quaternion
			if mapped.has(u):
				var m: int = mapped[u]
				g = (gm[m] as Quaternion) * ref.global_rotations[m].inverse() * (dst_g[u] as Quaternion)
			else:
				var rest_loc := dst.get_bone_rest(u).basis.get_rotation_quaternion()
				g = rest_loc if par < 0 else (gt[par] as Quaternion) * rest_loc
			gt[u] = g
			if mapped.has(u):
				var local: Quaternion = g if par < 0 else (gt[par] as Quaternion).inverse() * g
				out.rotation_track_insert_key(tracks[u], tm, local.normalized())
		if pos_t >= 0:
			var p: Vector3 = src.position_track_interpolate(pos_tr[hips_m], tm)
			var p0: Vector3 = ref.positions[hips_m]
			out.position_track_insert_key(pos_t, tm, dst.get_bone_rest(hips_u).origin + shift * (p - p0) * ratio)
	_cache[key] = out
	return out.duplicate()
