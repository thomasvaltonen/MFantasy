class_name EnemyModel
extends RefCounted
## Vihollisen visuaalinen malli. Goblin-rigi retargetoituna tai tavallinen GLB-kohtaus,
## jonka animaatiot kuvataan datassa (data/models.json). Logiikka puhuu vain "loogisia" animaatioita:
## idle, walk, jog, sprint, telegraph, hit, death.

## Toinen animaatiokirjasto (sama 65 luun luuranko): animaatio haetaan ensin UAL1:stä, sitten UAL2:sta.
const UAL2_SCENE := "res://assets/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb"

## Mixamo-luurankoisten Meshy-hahmojen yhteinen animaatiokirjasto (tools/assets/bake_meshy.gd): animaatiot haetaan nimellä, luunimet mixamorig_*.
const MIXAMO_ANIMS := "res://assets/generated/meshy/mixamo_anims.res"
## Unrealin mannekiinin luut, jotka UAL-klipeistä siirretään `ue_axes`-malleille (sama nimi lähteessä ja kohteessa)
const UE_BONES := {"pelvis": "pelvis", "spine_01": "spine_01", "spine_02": "spine_02", "spine_03": "spine_03", "spine_04": "spine_04", "spine_05": "spine_05",
	"neck_01": "neck_01", "neck_02": "neck_02", "head": "head", "Head": "head",
	"clavicle_l": "clavicle_l", "upperarm_l": "upperarm_l", "lowerarm_l": "lowerarm_l", "hand_l": "hand_l",
	"clavicle_r": "clavicle_r", "upperarm_r": "upperarm_r", "lowerarm_r": "lowerarm_r", "hand_r": "hand_r",
	"thigh_l": "thigh_l", "calf_l": "calf_l", "foot_l": "foot_l", "ball_l": "ball_l",
	"thigh_r": "thigh_r", "calf_r": "calf_r", "foot_r": "foot_r", "ball_r": "ball_r"}

const GOBLIN_NAMES := {
	"idle": "mx_Idle", "walk": "Walk", "jog": "mx_Running", "sprint": "mx_Running",
	"telegraph": "Sword_Attack", "hit": "Hit_Chest", "death": "mx_Dead",   # mx_ = Mixamo-kirjaston klippi (GoblinRig.MIXAMO_CLIPS)
}

var def: Dictionary
var root: Node3D
var ap: AnimationPlayer
var mats: Array[StandardMaterial3D] = []
var is_goblin := false
var base_scale := 1.0
var dies_on_back: bool:
	get: return bool(def.get("spider_proc", false))
var style: Dictionary = {}   # lajikohtainen tyyli (monsters.json "style"): anims-korvaukset, strike_at, attack_len, step


static func create(model_id: String, tint: Color, extra_scale: float, species_style: Dictionary = {}) -> EnemyModel:
	var em := EnemyModel.new()
	em.style = species_style
	em.def = DataDB.models[model_id]
	em.is_goblin = em.def["kind"] == "goblin"
	em.base_scale = float(em.def["scale"]) * extra_scale
	if em.is_goblin:
		em.root = GoblinRig.create(tint)
		em.ap = GoblinRig.anim_player(em.root)
		em.mats = GoblinRig.materials(em.root)
	else:
		em._build_scene(tint)
	em.root.scale = Vector3.ONE * em.base_scale
	return em


func _build_scene(tint: Color) -> void:
	root = Node3D.new()
	var inst: Node3D = (load(def["scene"]) as PackedScene).instantiate()
	inst.rotation_degrees.y = float(def.get("yaw", 0.0))
	# Malli lattialle: nostetaan niin, että alin piste on y = 0 (lepoasennon rajojen mukaan)
	var boxes: Array = []
	Props._collect_bounds(inst, Transform3D.IDENTITY, boxes)
	if def.has("lift"):   # skinnattu FBX, jonka solmurajat eivät vastaa näkyvää asentoa: korkeus datasta
		inst.position.y = float(def["lift"])
	elif not boxes.is_empty():
		var bb: AABB = boxes[0]
		for i in range(1, boxes.size()):
			bb = bb.merge(boxes[i])
		inst.position.y = -bb.position.y
	root.add_child(inst)
	if def.has("arm_pad_thin"):
		_thin_arm_pads(inst, float(def["arm_pad_thin"]))
	if def.get("spider_proc", false):
		var ssk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		var lib := SpiderGait.build(ssk, String(inst.get_path_to(ssk)))
		if def.has("own_walk"):   # the walk made with the model, in place of the generated one
			var made := inst.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
			SpiderGait.use_walk(lib, made.get_animation(str(def["own_walk"])), ssk)
		ap = AnimationPlayer.new()
		inst.add_child(ap)
		ap.add_animation_library("", lib)
	elif def.get("deer_proc", false):
		ap = AnimationPlayer.new()
		inst.add_child(ap)
		var dsk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		ap.add_animation_library("", DeerGait.build(dsk, String(inst.get_path_to(dsk))))
	elif def.get("lizard_proc", false):
		ap = AnimationPlayer.new()
		inst.add_child(ap)
		var lsk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		ap.add_animation_library("", LizardGait.build(lsk, String(inst.get_path_to(lsk))))
	elif def.get("mixamo", false):
		ap = AnimationPlayer.new()
		inst.add_child(ap)
		ap.add_animation_library("", _mixamo_library(inst))
	elif def.get("ual", false):
		ap = AnimationPlayer.new()
		inst.add_child(ap)
		ap.add_animation_library("", _ual_library(inst))
	else:
		ap = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var t: Array = def.get("tint", [1, 1, 1])
	var model_tint := Color(t[0], t[1], t[2]) * tint
	var tex: Texture2D = load(def["texture"]) if def.has("texture") else null
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s)
			var c: StandardMaterial3D = src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()
			c.albedo_color = (c.albedo_color * model_tint) if def.get("keep_color", false) else model_tint
			c.roughness = maxf(0.9 if not def.get("ual", false) else c.roughness, Stylize.MIN_ROUGHNESS)   # tyyliopas: matta pinta
			c.metallic = 0.0
			if tex != null:
				c.albedo_texture = tex
			m.set_surface_override_material(s, c)
			mats.append(c)
	# Animaatiot voivat olla erillisissä tiedostoissa (esim. DAE): kopioidaan mallin AnimationPlayeriin
	if def.has("anim_files"):
		if ap == null:
			ap = AnimationPlayer.new()
			inst.add_child(ap)
		var lib := AnimationLibrary.new()
		var files: Dictionary = def["anim_files"]
		for key in files:
			var src_scene: Node = (load(files[key]) as PackedScene).instantiate()
			var src_ap := src_scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if src_ap != null and src_ap.get_animation_list().size() > 0:
				lib.add_animation(key, src_ap.get_animation(src_ap.get_animation_list()[0]).duplicate())
			src_scene.free()
		ap.add_animation_library("", lib)
	if ap != null:
		ap.playback_default_blend_time = 0.12
		for anim_name in def.get("loop", []) + style.get("loop", []):
			if ap.has_animation(anim_name):
				ap.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR


## Lajin sävy `color`-arvosta: kirkkain kanava 1, joten tekstuuri säilyy ja väri vain kallistuu.
static func species_tint(species: Dictionary) -> Color:
	var col: Array = species["color"]
	var m := maxf(maxf(float(col[0]), float(col[1])), float(col[2]))
	return Color(float(col[0]) / m, float(col[1]) / m, float(col[2]) / m)


## Pelaajan muodon malli (evolutions.json `model`). `like_species` antaa saman sävyn, koon ja asennon kuin kyseisen lajin olennoilla on.
static func for_form(form: Dictionary) -> EnemyModel:
	var like := str(form.get("like_species", ""))
	var style_of_player := player_style(str(form["model"]))
	if like == "" or not DataDB.monsters.has(like):
		return create(str(form["model"]), Color.WHITE, 1.0, style_of_player)
	var species: Dictionary = DataDB.monsters[like]
	var em := create(str(form["model"]), species_tint(species), float(species["scale"]), style_of_player)
	em.set_posture(Posture.for_monster(like))
	return em


## Pelaajan muodot tekevät samat perusliikkeet kuin heikko goblin (balance.json player.form_anims, UAL-klippien nimet). Mallin `keep_anims`
## luettelee liikkeet, joissa muoto pitää omansa. Vain pelaajan malliin: samaa mallia käyttävät viholliset ja sivuhahmot pitävät omat animaationsa.
static func player_style(model_id: String) -> Dictionary:
	var model: Dictionary = DataDB.models[model_id]
	var prefix := "ual_" if model.get("mixamo", false) else ""
	var keep: Array = model.get("keep_anims", [])
	var anims := {}
	var loops: Array = []
	var base: Dictionary = DataDB.balance["player"]["form_anims"]
	for logical in base:
		if keep.has(logical):
			continue
		anims[logical] = prefix + str(base[logical])
		if logical in ["idle", "crouch_idle", "crouch", "jog", "sprint"]:
			loops.append(anims[logical])
	return {"anims": anims, "loop": loops}


## Hetki (s) alkuperäisessä hyökkäysanimaatiossa, jolloin isku osuu.
func strike_at() -> float:
	if style.has("strike_at"):
		return float(style["strike_at"])
	if is_goblin:
		return float(GoblinRig.STRIKE_AT["Sword_Attack"])
	return float(def.get("strike_at", 0.4))


func attack_len() -> float:
	if style.has("attack_len"):
		return float(style["attack_len"])
	if is_goblin:
		return GoblinRig.anim_length("Sword_Attack")
	return float(def.get("attack_len", 1.0))


func _resolve(logical: String) -> String:
	var over: Dictionary = style.get("anims", {})
	if over.has(logical):
		return str(over[logical])
	if is_goblin:
		return GOBLIN_NAMES.get(logical, "")
	var anims: Dictionary = def["anims"]
	if anims.has(logical):
		return anims[logical]
	match logical:
		"sprint":
			return _resolve("jog")
		"jog":
			return _resolve("walk")
	return ""


func has_anim(logical: String) -> bool:
	var n := _resolve(logical)
	return ap != null and n != "" and ap.has_animation(n)


## Palauttaa false, jos mallilla ei ole kyseistä animaatiota.
func play(logical: String, speed: float = 1.0, blend: float = 0.12, force: bool = false, start: float = 0.0) -> bool:
	if not has_anim(logical):
		return false
	GoblinRig.play(ap, _resolve(logical), speed, blend * float(def.get("blend_scale", 1.0)), force, start)
	return true


func set_speed(speed: float) -> void:
	if ap != null:
		ap.speed_scale = speed


## Kuolinkierto, jos mallilla ei ole kuolema-animaatiota.
func death_rotation() -> Vector3:
	var r: Array = def.get("death_rot", [-90, 0, 0])
	return Vector3(r[0], r[1], r[2])


## Mixamo-kirjaston animaatiot hahmon omalle luurangolle: raitojen polut korjataan, puuttuvat luut pudotetaan, lantion siirtymä skaalataan korkeussuhteella.
func _mixamo_library(inst: Node3D) -> AnimationLibrary:
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var sk_path := String(inst.get_path_to(sk))
	var src := load(MIXAMO_ANIMS) as AnimationLibrary
	var hips := sk.find_bone("mixamorig_Hips")
	var own_hips: float = sk.get_bone_global_rest(hips).origin.y if hips >= 0 else 1.0
	var lib := AnimationLibrary.new()
	var wanted := {}
	for v in def["anims"].values():
		wanted[v] = true
	for v in (style.get("anims", {}) as Dictionary).values():
		wanted[v] = true
	var ual_root: Node = null
	var ual_ap: AnimationPlayer = null
	var ual_sk: Skeleton3D = null
	for n in wanted:
		if String(n).begins_with("ual_"):
			# UAL-klippi (sama liike kuin normaalilla goblinilla) käännettynä tämän Mixamo-luurangon luille
			if ual_root == null:
				ual_root = (load(GoblinRig.UAL_SCENE) as PackedScene).instantiate()
				ual_ap = ual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
				ual_sk = ual_root.find_child("Skeleton3D", true, false) as Skeleton3D
			var un := String(n).substr(4)
			if ual_ap == null or not ual_ap.has_animation(un):
				push_warning("EnemyModel: UAL-animaatiota ei löydy: " + un)
				continue
			var inv := {}
			for mk in MixamoRetarget.BONE_MAP:
				inv[MixamoRetarget.BONE_MAP[mk]] = mk
			lib.add_animation(n, MixamoRetarget.retarget(ual_ap.get_animation(un), sk, sk_path, String(def["scene"]) + "/ual/" + un, inv, ual_sk, "pelvis", "mixamorig_Hips"))
			continue
		if not src.has_animation(n):
			push_warning("EnemyModel: Mixamo-animaatiota ei löydy: " + str(n))
			continue
		if not (def.get("mixamo_native", []) as Array).has(n):
			# Meshyn mallien lepoasennot eroavat toisistaan (T-asento, käsi alhaalla, kyyry): klippi käännetään maailmanpyörähdyseron kautta (MixamoRetarget)
			lib.add_animation(n, MixamoRetarget.retarget(src.get_animation(n), sk, sk_path, String(def["scene"]) + "/" + n, MixamoRetarget.identity_map()))
			continue
		var a: Animation = src.get_animation(n).duplicate()
		var ratio := own_hips / maxf(float(a.get_meta("hips_y", own_hips)), 0.0001)
		var drop := []
		for ti in a.get_track_count():
			var bone := String(a.track_get_path(ti)).get_slice(":", 1)
			if sk.find_bone(bone) < 0:
				drop.append(ti)
				continue
			a.track_set_path(ti, NodePath(sk_path + ":" + bone))
			if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
				for k in a.track_get_key_count(ti):
					a.track_set_key_value(ti, k, (a.track_get_key_value(ti, k) as Vector3) * ratio)
		drop.reverse()
		for ti in drop:
			a.remove_track(ti)
		lib.add_animation(n, a)
	if ual_root != null:
		ual_root.free()
	if float(def.get("arm_spread", 0.0)) != 0.0:
		_spread_mixamo_arms(lib, sk, sk_path, float(def["arm_spread"]))
	return lib


## Leveä tai pyöreä vartalo: olkavarsia käännetään sivulle (astetta) kaikissa klipeissä (paitsi uinti), jottei käsi mene kävellessä kehon läpi.
## Käännös tehdään luurangon tilassa (eteen osoittavan akselin ympäri, vasen ja oikea vastakkain) ja muunnetaan olkaluun paikalliseksi.
func _spread_mixamo_arms(lib: AnimationLibrary, sk: Skeleton3D, sk_path: String, deg: float) -> void:
	for side in [["mixamorig_LeftArm", 1.0], ["mixamorig_RightArm", -1.0]]:
		var bi := sk.find_bone(side[0])
		if bi < 0:
			continue
		var parent := sk.get_bone_parent(bi)
		var p_basis: Basis = sk.get_bone_global_rest(parent).basis if parent >= 0 else Basis.IDENTITY
		var r := Basis(Vector3(0, 0, 1), deg_to_rad(deg) * float(side[1]))
		var dq := (p_basis.inverse() * r * p_basis).get_rotation_quaternion()
		var path := NodePath(sk_path + ":" + String(side[0]))
		for n in lib.get_animation_list():
			if String(n).begins_with("Swim"):
				continue
			var a := lib.get_animation(n)
			var ti := a.find_track(path, Animation.TYPE_ROTATION_3D)
			if ti < 0:
				continue
			for k in a.track_get_key_count(ti):
				a.track_set_key_value(ti, k, dq * (a.track_get_key_value(ti, k) as Quaternion))


## Sama luunimeäminen kuin UAL:ssa (Unreal-tyyli): animaatioraidat ohjataan mallin omalle luurangolle sellaisenaan.
func _ual_library(inst: Node3D) -> AnimationLibrary:
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var sk_path := String(inst.get_path_to(sk))
	var u_root: Node = (load(GoblinRig.UAL_SCENE) as PackedScene).instantiate()
	var uap := u_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var u2_root: Node = null
	var uap2: AnimationPlayer = null
	# Eri kokoinen hahmo: lantion ym. siirtymät skaalataan korkeussuhteella ja lasketaan hahmon omasta lepopaikasta
	var usk := u_root.find_child("Skeleton3D", true, false) as Skeleton3D
	var ratio := 1.0
	if usk != null and sk.find_bone("pelvis") >= 0 and usk.find_bone("pelvis") >= 0:
		ratio = sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y / maxf(usk.get_bone_global_rest(usk.find_bone("pelvis")).origin.y, 0.0001)
	var lib := AnimationLibrary.new()
	var wanted := {}
	for v in def["anims"].values():
		wanted[v] = true
	for v in (style.get("anims", {}) as Dictionary).values():
		wanted[v] = true   # lajin omat animaatiovalinnat
	var mx_lib: AnimationLibrary = null
	for n in wanted:
		if String(n).begins_with("mx_"):   # Mixamo-kirjaston klippi käännettynä tämän luurangon luille (actors/mixamo_retarget.gd)
			if mx_lib == null:
				mx_lib = load(MIXAMO_ANIMS) as AnimationLibrary
			var mn := String(n).substr(3)
			if not mx_lib.has_animation(mn):
				push_warning("EnemyModel: Mixamo-animaatiota ei löydy: " + mn)
				continue
			lib.add_animation(n, MixamoRetarget.retarget(mx_lib.get_animation(mn), sk, sk_path, String(def["scene"]) + "/" + mn))
			continue
		var src_ap := uap
		if not uap.has_animation(n):
			if (def.get("custom_anims", {}) as Dictionary).has(n):
				continue   # mallin oma animaatio, rakennetaan datasta
			if u2_root == null:
				u2_root = (load(UAL2_SCENE) as PackedScene).instantiate()
				uap2 = u2_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if uap2 == null or not uap2.has_animation(n):
				push_warning("EnemyModel: UAL-animaatiota ei löydy: " + n)
				continue
			src_ap = uap2
		if def.get("ue_axes", false):
			# Unrealin alkuperäiset luuakselit (esim. Unity-/Unreal-paketit): samat luunimet, eri paikalliset akselit -> maailmankierron kautta (MixamoRetarget)
			var src_sk := usk if src_ap == uap else uap2.get_parent().find_child("Skeleton3D", true, false) as Skeleton3D
			if src_sk == null:
				src_sk = u2_root.find_child("Skeleton3D", true, false) as Skeleton3D
			lib.add_animation(n, MixamoRetarget.retarget(src_ap.get_animation(n), sk, sk_path, String(def["scene"]) + "/ue/" + n, UE_BONES, src_sk, "pelvis", "pelvis"))
			continue
		var a: Animation = src_ap.get_animation(n).duplicate()
		var drop := []
		for ti in a.get_track_count():
			var bone := String(a.track_get_path(ti)).get_slice(":", 1)
			if sk.find_bone(bone) < 0:
				drop.append(ti)
			else:
				a.track_set_path(ti, NodePath(sk_path + ":" + bone))
				if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
					var bi := sk.find_bone(bone)
					var ui := usk.find_bone(bone) if usk != null else -1
					if ui >= 0:
						var own: Vector3 = sk.get_bone_rest(bi).origin
						var ref: Vector3 = usk.get_bone_rest(ui).origin
						for k in a.track_get_key_count(ti):
							var v: Vector3 = a.track_get_key_value(ti, k)
							a.track_set_key_value(ti, k, own + (v - ref) * ratio)
		drop.reverse()
		for ti in drop:
			a.remove_track(ti)
		if float(def.get("arm_spread", 0.0)) != 0.0:
			_spread_arms(a, sk, sk_path, float(def["arm_spread"]))
		if def.has("arm_adduct") or def.has("arm_flex") or def.has("hand_roll") or def.has("hand_pitch") or def.has("hand_dev") or def.has("hand_align"):
			_fix_arms(a, sk, sk_path, float(def.get("arm_adduct", 0.0)), float(def.get("arm_flex", 0.0)), float(def.get("hand_roll", 0.0)), float(def.get("hand_pitch", 0.0)), float(def.get("hand_dev", 0.0)), float(def.get("hand_align", 0.0)))
		lib.add_animation(n, a)
	for cname in def.get("custom_anims", {}):
		lib.add_animation(cname, _build_pose_anim(sk, sk_path, def["custom_anims"][cname]))
	u_root.free()
	if u2_root != null:
		u2_root.free()
	return lib


# --- Mallikohtaiset animaatiot (luurangon asennot koodattu datasta) -----------------------------

const SPINE_CHAIN := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r",
	"upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]


static func _axis_quat(axis: String, deg: float) -> Quaternion:
	var a := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[axis] as Vector3
	return Quaternion(a, deg_to_rad(deg))


## Sarja [["z", -90], ["x", 20]] -> yhdistetty kiertymä (ensimmäinen sovelletaan ensin, luurankoavaruudessa).
static func _seq_quat(seq: Array) -> Quaternion:
	var q := Quaternion.IDENTITY
	for step in seq:
		q = _axis_quat(str(step[0]), float(step[1])) * q
	return q


static func _rest_g(sk: Skeleton3D, bone: String) -> Quaternion:
	return sk.get_bone_global_rest(sk.find_bone(bone)).basis.get_rotation_quaternion()


## Rakentaa animaation avainasennoista. spec: {length, keys: [{t, bones: {luu: sarja}}]}.
## Luun globaali asento = sarja * lepoasento (ei peri vanhemman muutosta); määrittelemättömät luut seuraavat vanhempaansa.
func _build_pose_anim(sk: Skeleton3D, sk_path: String, spec: Dictionary) -> Animation:
	var anim := Animation.new()
	anim.length = float(spec["length"])
	anim.loop_mode = Animation.LOOP_LINEAR if spec.get("loop", false) else Animation.LOOP_NONE
	var tracks := {}
	for b in SPINE_CHAIN:
		if sk.find_bone(b) < 0:
			continue
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath(sk_path + ":" + b))
		anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
		tracks[b] = tr
	for key in spec["keys"]:
		var t := float(key["t"])
		var bones: Dictionary = key["bones"]
		var pose_g := {}  # luun globaali asento tällä hetkellä
		for b in SPINE_CHAIN:
			var bi := sk.find_bone(b)
			if bi < 0:
				continue
			var parent_name := sk.get_bone_name(sk.get_bone_parent(bi)) if sk.get_bone_parent(bi) >= 0 else ""
			var parent_g: Quaternion = pose_g.get(parent_name, _rest_g(sk, parent_name) if parent_name != "" else Quaternion.IDENTITY)
			var desired: Quaternion
			if bones.has(b):
				desired = _seq_quat(bones[b]) * _rest_g(sk, b)
			else:
				desired = parent_g * sk.get_bone_rest(bi).basis.get_rotation_quaternion()
			pose_g[b] = desired
			var local := (parent_g.inverse() * desired).normalized()
			anim.rotation_track_insert_key(tracks[b], t, local)
	return anim


## Ylimääräinen sivuttaiskierto olkavarsille kaikkiin UAL-animaatioihin (leveä pää/kapea hartiaseutu: kädet eivät mene vartalon läpi).
func _spread_arms(a: Animation, sk: Skeleton3D, sk_path: String, deg: float) -> void:
	for side in [["upperarm_l", "clavicle_l", 1.0], ["upperarm_r", "clavicle_r", -1.0]]:
		var bone: String = side[0]
		var parent_rest := _rest_g(sk, str(side[1]))
		var d := Quaternion(Vector3.BACK, deg_to_rad(deg * float(side[2])))
		var extra := (parent_rest.inverse() * d * parent_rest).normalized()
		var tp := NodePath(sk_path + ":" + bone)
		for ti in a.get_track_count():
			if a.track_get_path(ti) == tp and a.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
				for k in a.track_get_key_count(ti):
					var q: Quaternion = a.track_get_key_value(ti, k)
					a.track_set_key_value(ti, k, (extra * q).normalized())


## Käsien korjaus vartalon omissa akseleissa (ei oleta luurangon Z:ta eteenpäin):
## adduct = olkavarren kierto vartalon etuakselin ympäri (- = kohti kylkeä), roll = kämmenen kierto käsivarren pituusakselin ympäri,
## flex = olkavarren heilautus sivuakselin ympäri (- = eteen), pitch = ranteen taivutus eteen/taakse, dev = ranteen taivutus sivulle (+ = sormet kohti kylkeä), align = osuus (0..1), jolla verkon taitettu kämmen suoristetaan kyynärvarren linjaan. Asteina, vasen ja oikea peilattuina.
func _fix_arms(a: Animation, sk: Skeleton3D, sk_path: String, adduct: float, flex: float, roll: float, pitch: float, dev: float = 0.0, align: float = 0.0) -> void:
	var g := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(b)).origin
	var lateral: Vector3 = (g.call("upperarm_l") - g.call("upperarm_r")).normalized()   # hahmon vasemmalle
	var up: Vector3 = (g.call("Head") - g.call("pelvis")).normalized()
	var fwd := up.cross(lateral).normalized()
	for side in [["l", 1.0], ["r", -1.0]]:
		var s: float = side[1]
		var pre: Quaternion
		var post: Quaternion
		var bone: String = "upperarm_" + str(side[0])
		if adduct != 0.0 or flex != 0.0:
			var pr := _rest_g(sk, "clavicle_" + str(side[0]))
			pre = (pr.inverse() * Quaternion(lateral, deg_to_rad(flex)) * Quaternion(fwd, deg_to_rad(-adduct * s)) * pr).normalized()
			_rot_track(a, sk_path, bone, pre, Quaternion.IDENTITY)
		if roll != 0.0 or pitch != 0.0 or dev != 0.0 or align != 0.0:
			var hr := _rest_g(sk, "hand_" + str(side[0]))
			var arm_axis: Vector3 = (g.call("hand_" + str(side[0])) - g.call("lowerarm_" + str(side[0]))).normalized()
			var gq := Quaternion(arm_axis, deg_to_rad(roll * s)) * Quaternion(lateral, deg_to_rad(pitch)) * Quaternion(fwd, deg_to_rad(dev * s))
			if align != 0.0:
				# Verkon kämmen voi olla muotoiltu taitetuksi kyynärvarteen nähden: käännetään sormenpäiden suunta kyynärvarren linjaan
				var tip := _hand_tip_dir(sk, "hand_" + str(side[0]))
				if tip != Vector3.ZERO:
					gq = gq * Quaternion.IDENTITY.slerp(Quaternion(tip, arm_axis), align)
			post = (hr.inverse() * gq * hr).normalized()
			_rot_track(a, sk_path, "hand_" + str(side[0]), Quaternion.IDENTITY, post)


## Pisteen hallitseva luu (painopaikat eivät ole järjestyksessä): [sidontaindeksi, paino].
static func _dom_bone(bones: PackedInt32Array, w: PackedFloat32Array, vi: int, stride: int) -> Array:
	var bi := bones[vi * stride]
	var bw := w[vi * stride]
	for k in range(1, stride):
		if w[vi * stride + k] > bw:
			bw = w[vi * stride + k]
			bi = bones[vi * stride + k]
	return [bi, bw]


static func _seg_t(v: Vector3, seg: Array) -> float:
	var s0: Vector3 = seg[0]
	var d: Vector3 = seg[1] - s0
	return clampf((v - s0).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0)


static var _thinned_meshes := {}   # lähdeverkko + kerroin -> ohennettu verkko (jaetaan kaikkien saman mallin olioiden kesken)

## Ohentaa kyynärvarren suojat (Meshy-mallissa suoja on käsivarren omaa pintaa, tunnistetaan tekstuurin ei-vihreästä väristä):
## kyynärvarren pisteet suojan pituusvälillä skaalataan säteittäin kohti luun akselia, päät liukuen. keep = jäljelle jäävä säde (0..1).
func _thin_arm_pads(inst: Node3D, keep: float) -> void:
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin == null or m.mesh.get_surface_count() != 1:
			continue
		var key := "%s|%.3f" % [m.mesh.resource_path + str(m.mesh.get_instance_id()), keep]
		if not _thinned_meshes.has(key):
			_thinned_meshes[key] = _build_thin_mesh(m, keep)
		if _thinned_meshes[key] != null:
			m.mesh = _thinned_meshes[key]


func _build_thin_mesh(m: MeshInstance3D, keep: float) -> Mesh:
	var sk := m.get_node_or_null(m.skeleton) as Skeleton3D
	if sk == null:
		sk = m.get_parent() as Skeleton3D
	var mat := m.mesh.surface_get_material(0) as BaseMaterial3D
	if sk == null or mat == null or mat.albedo_texture == null:
		return null
	var img := mat.albedo_texture.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var skin := m.skin
	var arr := m.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var stride := bones.size() / verts.size()
	# Käsivarren luut ja niiden akselit mesh-avaruudessa (sidonta-asento)
	var segs := {}   # sidontaindeksi -> [alku, loppu]
	var upper_binds := {}
	for b in skin.get_bind_count():
		var bn := skin.get_bind_name(b) if skin.get_bind_name(b) != &"" else StringName(sk.get_bone_name(skin.get_bind_bone(b)))
		var child: String = {"upperarm_l": "lowerarm_l", "upperarm_r": "lowerarm_r", "lowerarm_l": "hand_l", "lowerarm_r": "hand_r"}.get(String(bn), "")
		if child == "":
			continue
		var cb := -1
		for b2 in skin.get_bind_count():
			var bn2 := skin.get_bind_name(b2) if skin.get_bind_name(b2) != &"" else StringName(sk.get_bone_name(skin.get_bind_bone(b2)))
			if String(bn2) == child:
				cb = b2
		var a0 := skin.get_bind_pose(b).affine_inverse().origin
		var a1 := skin.get_bind_pose(cb).affine_inverse().origin if cb >= 0 else a0
		segs[b] = [a0, a1]
		if String(bn).begins_with("upperarm"):
			upper_binds[b] = true
	if segs.is_empty():
		return null
	var w := img.get_width()
	var h := img.get_height()
	var info: Array = []   # [pisteindeksi, sidonta, akselipiste, säde, ruskea]
	var skin_r := {}       # sidonta -> ihon säteet
	var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	for vi in verts.size():
		var b: int = _dom_bone(bones, wts, vi, stride)[0]
		if not segs.has(b):
			continue
		var s0: Vector3 = segs[b][0]
		var s1: Vector3 = segs[b][1]
		var d := s1 - s0
		var t := clampf((verts[vi] - s0).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0)
		var ax := s0 + d * t
		var uv := uvs[vi]
		var c := img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * w), 0, w - 1), clampi(int(fposmod(uv.y, 1.0) * h), 0, h - 1))
		var brown := not (c.g > c.r * 1.08 and c.g > c.b)   # iho on selvästi vihreä
		var r := verts[vi].distance_to(ax)
		info.append([vi, b, ax, r, brown])
		if not brown:
			if not skin_r.has(b):
				skin_r[b] = []
			skin_r[b].append(r)
	for b in skin_r:
		var lst: Array = skin_r[b]
		lst.sort()
		skin_r[b] = lst[lst.size() / 2]
	# Suojan pituusväli kunkin kyynärvarren luulla (ruskeiden pisteiden t-väli)
	var span := {}   # sidonta -> [t_min, t_max]
	for it in info:
		var b: int = it[1]
		if upper_binds.has(b) or not it[4]:
			continue
		var t := _seg_t(verts[it[0]], segs[b])
		if not span.has(b):
			span[b] = [t, t]
		span[b] = [minf(span[b][0], t), maxf(span[b][1], t)]
	var changed := 0
	for it in info:
		var b: int = it[1]
		if not span.has(b):
			continue
		var vi: int = it[0]
		var t := _seg_t(verts[vi], segs[b])
		var t0: float = span[b][0]
		var t1: float = span[b][1]
		var f := smoothstep(t0 - 0.08, t0 + 0.06, t) * (1.0 - smoothstep(t1 - 0.06, t1 + 0.08, t))
		var k := lerpf(1.0, keep, f)
		if k >= 0.999:
			continue
		var ax: Vector3 = it[2]
		verts[vi] = ax + (verts[vi] - ax) * k
		changed += 1
	if changed == 0:
		return null
	arr[Mesh.ARRAY_VERTEX] = verts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride == 8 else 0)
	out.surface_set_material(0, m.mesh.surface_get_material(0))
	return out


## Kämmenen suunta lepoasennossa (luurankoavaruus): ranteesta kauimpaan verkon pisteeseen, jonka pääpaino on kämmenluulla.
func _hand_tip_dir(sk: Skeleton3D, bone: String) -> Vector3:
	var hb := sk.find_bone(bone)
	var rest := sk.get_bone_global_rest(hb)
	var tip := Vector3.ZERO
	var best := -1.0
	for n in sk.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin == null:
			continue
		var skin := m.skin
		var binds := {}
		for b in skin.get_bind_count():
			binds[b] = skin.get_bind_bone(b) if skin.get_bind_bone(b) >= 0 else sk.find_bone(skin.get_bind_name(b))
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if bones.is_empty():
				continue
			var stride := bones.size() / verts.size()
			for vi in verts.size():
				var dom := _dom_bone(bones, w, vi, stride)
				var bind: int = dom[0]
				if binds.get(bind, -1) != hb or float(dom[1]) < 0.6:
					continue
				var pg := rest * (skin.get_bind_pose(bind) * verts[vi])
				var d := pg.distance_to(rest.origin)
				if d > best:
					best = d
					tip = pg
	return (tip - rest.origin).normalized() if best > 0.0 else Vector3.ZERO


func _rot_track(a: Animation, sk_path: String, bone: String, pre: Quaternion, post: Quaternion) -> void:
	var tp := NodePath(sk_path + ":" + bone)
	for ti in a.get_track_count():
		if a.track_get_path(ti) == tp and a.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			for k in a.track_get_key_count(ti):
				a.track_set_key_value(ti, k, (pre * (a.track_get_key_value(ti, k) as Quaternion) * post).normalized())


## Asentokerros vihollislajin datasta (goblin-rigi tai UE-luuranko).
func set_posture(values: Dictionary) -> void:
	if is_goblin:
		GoblinRig.set_posture(root, values, true)
		return
	if not bool(def.get("ual", false)):
		return
	var sk := root.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	var pm := sk.get_node_or_null("Posture") as PostureModifier
	if pm == null:
		pm = PostureModifier.new()
		pm.name = "Posture"
		sk.add_child(pm)
		pm.configure(Posture.bone_preset("ue"), values, true)
	else:
		pm.set_target(values, true)
