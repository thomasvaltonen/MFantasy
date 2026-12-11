class_name GoblinRig
extends RefCounted
## Riggattu goblin-malli + UAL-animaatiot retargetoituna goblinin luurangolle.
##
## UAL-luuranko (65 luuta) ja goblinin luuranko (31 luuta) poikkeavat toisistaan, joten animaatiot
## siirretään globaalin kiertymäeron kautta: jokaiselle yhdistetylle luulle lasketaan, kuinka paljon
## sen globaali asento poikkeaa lepoasennosta (T-asento), ja sama ero sovelletaan goblinin lepoasentoon.

const GOBLIN_SCENE := "res://assets/goblin/goblin.glb"
## Luurangon yksikkö: osat on mitoitettu metreinä mallin korkeuden ollessa 1 m, ja luuranko on metreissä.
const UNIT := 1.0
const UAL_SCENE := "res://assets/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
const SKEL_PATH := "Armature/Skeleton3D"
const FPS := 30.0
const UAL2_SCENE := "res://assets/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb"

## UAL-luu -> goblinin luu
const BONE_MAP := {
	"pelvis": "Root",
	"spine_01": "Spine1",
	"spine_03": "Spine2",
	"Head": "Head",
	"clavicle_l": "Shoulder.L", "upperarm_l": "UpperArm.L", "lowerarm_l": "LowerArm.L", "hand_l": "Hand.L",
	"clavicle_r": "Shoulder.R", "upperarm_r": "UpperArm.R", "lowerarm_r": "LowerArm.R", "hand_r": "Hand.R",
	"thigh_l": "UpperLeg.L", "calf_l": "LowerLeg.L", "foot_l": "Foot.L",
	"thigh_r": "UpperLeg.R", "calf_r": "LowerLeg.R", "foot_r": "Foot.R",
}

const ANIMS := [
	"Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd",
	"Sword_Attack", "Punch_Jab", "Punch_Cross", "Roll", "Hit_Chest", "Death01", "Interact",
	# lajityylit (monsters.json style): UAL1 ja UAL2
	"Walk_Formal", "Idle_Talking", "Hit_Head", "Spell_Simple_Shoot",
	"Zombie_Idle", "Zombie_Walk_Fwd", "Idle_FoldArms", "Walk_Carry", "Melee_Hook", "Sword_Regular_A", "Sword_Regular_B", "Sword_Dash", "Hit_Knockback", "Slide",
	# evoluution valoesitys (survival.json evolution.show)
	"Fixing_Kneeling", "Sword_Idle",
]

## Mixamo-kirjaston klipit goblinille (nimellä "mx_<klippi>"): hyödynnetään samoja liikkeitä kuin Meshy-hahmoilla.
const MIXAMO_ANIMS := "res://assets/generated/meshy/mixamo_anims.res"
const MIXAMO_CLIPS := ["Idle", "Running", "Left_Hook_from_Guard", "Right_Hand_Sword_Slash", "Goblin_attack", "Goblin_is_alert", "Wary_cry", "Dead", "dying_backwards", "Skill_01"]

static var _library: AnimationLibrary
static var _scene: PackedScene


## Valmis goblin-malli (juuri = Node3D, jonka alla AnimationPlayer "Anim"). Malli katsoo -Z-suuntaan.
static func create(tint: Color = Color.WHITE) -> Node3D:
	if _scene == null:
		_scene = load(GOBLIN_SCENE)
	var root := Node3D.new()
	var inst: Node3D = _scene.instantiate()
	inst.name = "Goblin"
	# Goblin-FBX katsoo +Z-suuntaan; käännetään katsomaan -Z (Godotin eteen).
	root.add_child(inst)
	inst.rotation.y = PI
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	inst.add_child(ap)
	ap.add_animation_library("", library())
	ap.playback_default_blend_time = 0.12
	_prepare_materials(inst, tint)
	var pm := PostureModifier.new()
	pm.name = "Posture"
	skeleton(root).add_child(pm)
	pm.configure(Posture.bone_preset("goblin"), Posture.for_form(""), true)
	return root


static func skeleton(model: Node) -> Skeleton3D:
	return model.find_child("Skeleton3D", true, false) as Skeleton3D


static func anim_player(model: Node) -> AnimationPlayer:
	return model.find_child("Anim", true, false) as AnimationPlayer


## Kopioi materiaalit, jotta väriä/hehkua voi muuttaa mallikohtaisesti.
## Uuden goblinin tekstuuri on tumma: kirkastetaan hieman, jotta hahmo erottuu pimeässä.
const BRIGHTNESS := 1.7


static func _prepare_materials(inst: Node, tint: Color) -> void:
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var c: StandardMaterial3D = mat.duplicate()
				c.roughness = maxf(c.roughness, Stylize.MIN_ROUGHNESS)   # tyyliopas: matta pinta, ei metallisuutta
				c.metallic = 0.0
				c.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED   # mallin tekstuurin alfa (hajautettu läpinäkyvyys) teki päähän pieniä reikiä, joista valo paistoi läpi
				c.cull_mode = BaseMaterial3D.CULL_DISABLED   # mallin pään pinnassa on pieniä reikiä: kaksipuolinen pinta näyttää niistä sisäpinnan (ihon värin) eikä taustaa
				c.set_meta("base_color", c.albedo_color * BRIGHTNESS)
				c.albedo_color = c.albedo_color * tint * BRIGHTNESS
				m.set_surface_override_material(s, c)


static func materials(model: Node) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var mat := m.get_surface_override_material(s)
			if mat is StandardMaterial3D:
				out.append(mat)
	return out


static func library() -> AnimationLibrary:
	if _library == null:
		_library = _build_library()
	return _library


# --- Retargetointi ----------------------------------------------------------

static func _rot(t: Transform3D) -> Quaternion:
	return t.basis.orthonormalized().get_rotation_quaternion()


static func _to_root_rotation(node: Node, root: Node) -> Quaternion:
	var t := Transform3D.IDENTITY
	var n := node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return _rot(t)


static func _build_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var g_root: Node3D = (load(GOBLIN_SCENE) as PackedScene).instantiate()
	var u_root: Node3D = (load(UAL_SCENE) as PackedScene).instantiate()
	var gsk: Skeleton3D = g_root.find_child("Skeleton3D", true, false)
	var usk: Skeleton3D = u_root.find_child("Skeleton3D", true, false)
	var uap: AnimationPlayer = u_root.find_child("AnimationPlayer", true, false)
	var u2_root: Node = (load(UAL2_SCENE) as PackedScene).instantiate()
	var uap2: AnimationPlayer = u2_root.find_child("AnimationPlayer", true, false)

	# Koordinaatistomuunnos UAL-luurankoavaruudesta goblinin luurankoavaruuteen
	var c := _to_root_rotation(gsk, g_root).inverse() * _to_root_rotation(usk, u_root)

	# Lepoasennot
	var g_rest_g: Array[Quaternion] = []
	var g_rest_l: Array[Quaternion] = []
	for i in gsk.get_bone_count():
		g_rest_g.append(_rot(gsk.get_bone_global_rest(i)))
		g_rest_l.append(_rot(gsk.get_bone_rest(i)))
	var u_rest_g: Array[Quaternion] = []
	var u_rest_l: Array[Quaternion] = []
	for i in usk.get_bone_count():
		u_rest_g.append(_rot(usk.get_bone_global_rest(i)))
		u_rest_l.append(_rot(usk.get_bone_rest(i)))

	# Mittakaava vyötärön liikkeelle: jalan pituus goblinissa / UAL:ssa
	var g_leg := gsk.get_bone_global_rest(gsk.find_bone("Root")).origin.distance_to(gsk.get_bone_global_rest(gsk.find_bone("Foot.L")).origin)
	var u_leg := usk.get_bone_global_rest(usk.find_bone("pelvis")).origin.distance_to(usk.get_bone_global_rest(usk.find_bone("foot_l")).origin)
	var pos_ratio := g_leg / maxf(u_leg, 0.0001)
	var g_root_rest_pos := gsk.get_bone_rest(gsk.find_bone("Root")).origin
	var u_pelvis_rest_pos := usk.get_bone_rest(usk.find_bone("pelvis")).origin
	var u_pelvis_parent := _rot(usk.get_bone_global_rest(usk.get_bone_parent(usk.find_bone("pelvis"))))   # UAL:n root-luu on käännetty (Z ylös)

	var g_index := {}  # goblin-luun indeksi per UAL-luun nimi
	for ub in BONE_MAP:
		g_index[ub] = gsk.find_bone(BONE_MAP[ub])

	var mx_lib := load(MIXAMO_ANIMS) as AnimationLibrary
	for anim_name: String in ANIMS + MIXAMO_CLIPS.map(func(n: String) -> String: return "mx_" + n):
		var src: Animation
		if anim_name.begins_with("mx_"):
			# Mixamo-klippi: ensin UAL-luurangolle (MixamoRetarget), sitten sama goblin-retargetointi kuin UAL-klipeille
			var mn: String = anim_name.substr(3)
			if not mx_lib.has_animation(mn):
				push_warning("GoblinRig: Mixamo-animaatiota ei löydy: " + mn)
				continue
			src = MixamoRetarget.retarget(mx_lib.get_animation(mn), usk, "Skeleton3D", "goblinrig/" + mn)
		else:
			var src_player := uap if uap.has_animation(anim_name) else uap2
			if not src_player.has_animation(anim_name):
				push_warning("GoblinRig: UAL-animaatiota ei löydy: " + anim_name)
				continue
			src = src_player.get_animation(anim_name)
		var rot_tracks := {}
		var pos_tracks := {}
		for ti in src.get_track_count():
			var p := String(src.track_get_path(ti))
			var bone := p.get_slice(":", 1)
			if src.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
				rot_tracks[bone] = ti
			elif src.track_get_type(ti) == Animation.TYPE_POSITION_3D:
				pos_tracks[bone] = ti

		var dst := Animation.new()
		dst.length = src.length
		dst.loop_mode = src.loop_mode
		var out_rot := {}  # goblin-luun indeksi -> raita
		for ub in BONE_MAP:
			var tr := dst.add_track(Animation.TYPE_ROTATION_3D)
			dst.track_set_path(tr, NodePath(SKEL_PATH + ":" + BONE_MAP[ub]))
			out_rot[g_index[ub]] = tr
		var pos_track := dst.add_track(Animation.TYPE_POSITION_3D)
		dst.track_set_path(pos_track, NodePath(SKEL_PATH + ":Root"))

		var steps := int(ceil(src.length * FPS))
		for s in steps + 1:
			var t := minf(float(s) / FPS, src.length)
			# UAL:n globaalit kiertymät ajanhetkellä t
			var u_g: Array[Quaternion] = []
			for i in usk.get_bone_count():
				var bname := usk.get_bone_name(i)
				var local := u_rest_l[i]
				if rot_tracks.has(bname):
					local = src.rotation_track_interpolate(rot_tracks[bname], t)
				var par := usk.get_bone_parent(i)
				u_g.append(local if par < 0 else u_g[par] * local)
			# Goblinin kohdekiertymät
			var target_g: Array[Quaternion] = []
			target_g.resize(gsk.get_bone_count())
			var desired := {}
			for ub in BONE_MAP:
				var ui := usk.find_bone(ub)
				var d := u_g[ui] * u_rest_g[ui].inverse()
				var dg := c * d * c.inverse()
				desired[g_index[ub]] = dg * g_rest_g[g_index[ub]]
			for gi in gsk.get_bone_count():
				var par := gsk.get_bone_parent(gi)
				var par_g := Quaternion.IDENTITY if par < 0 else target_g[par]
				if desired.has(gi):
					target_g[gi] = desired[gi]
					dst.rotation_track_insert_key(out_rot[gi], t, (par_g.inverse() * desired[gi]).normalized())
				else:
					target_g[gi] = par_g * g_rest_l[gi]
			# Vyötärön siirtymä
			if pos_tracks.has("pelvis"):
				var up: Vector3 = src.position_track_interpolate(pos_tracks["pelvis"], t)
				var delta := (c * (u_pelvis_parent * (up - u_pelvis_rest_pos))) * pos_ratio
				dst.position_track_insert_key(pos_track, t, g_root_rest_pos + delta)
			else:
				dst.position_track_insert_key(pos_track, t, g_root_rest_pos)
		lib.add_animation(anim_name, dst)

	g_root.free()
	u_root.free()
	u2_root.free()
	return lib


## Hetki (s) alkuperäisessä animaatiossa, jolloin isku osuu.
const STRIKE_AT := {"Punch_Jab": 0.25, "Punch_Cross": 0.25, "Sword_Attack": 0.45}


static func anim_length(anim_name: String) -> float:
	return library().get_animation(anim_name).length


## Nuija kiinni oikean käden luuhun. Luuranko on 100x skaalatun Armaturen alla, joten solmun skaala on 0.01.
static func attach_club(model: Node3D, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var sk := skeleton(model)
	var ba := BoneAttachment3D.new()
	ba.name = "ClubAttach"
	ba.bone_name = "Hand.R"
	sk.add_child(ba)
	var club := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.065
	cm.bottom_radius = 0.032
	cm.height = 0.5
	club.mesh = cm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.35, 0.22, 0.12)
	wood.roughness = 0.9
	club.material_override = wood
	club.scale = Vector3.ONE * UNIT
	# Nuija pystyyn yläviistoon kädestä: lasketaan luun asennosta Idle-animaation ensimmäisessä ruudussa (luun akselit riippuvat rigistä)
	var hand := sk.find_bone("Hand.R")
	var ap := anim_player(model)
	if ap != null and sk.is_inside_tree():
		ap.play("Idle")
		ap.advance(0.0)
	var hand_basis := sk.get_bone_global_pose(hand).basis.orthonormalized()
	var want := Vector3(0.0, sin(deg_to_rad(10.0)), cos(deg_to_rad(10.0)))  # luurangoavaruus: lähes vaakasuoraan eteen (+Z), kädestä katsoen poikittain
	var local_dir := (hand_basis.inverse() * want).normalized()
	club.basis = Basis(Quaternion(Vector3.UP, local_dir))
	club.scale = Vector3.ONE * UNIT
	club.position = (local_dir * 0.20 + Vector3(0, 0.04, 0)) * UNIT  # kahva kämmenen kohdalla
	ba.add_child(club)
	# hiipiessä käsi on alhaalla ja vaakasuora nuija työntyisi jalkojen läpi: nuija nostetaan pystyyn olkaa vasten (set_club_carry)
	var up_dir := (hand_basis.inverse() * Vector3(0.0, 0.95, -0.3)).normalized()
	club.set_meta("normal", {"basis": club.basis, "pos": club.position})
	club.set_meta("sneak", {"basis": Basis(Quaternion(Vector3.UP, up_dir)), "pos": (up_dir * 0.2 + Vector3(0, 0.04, 0)) * UNIT})


## Nuija: hiipiessä kokonaan piilossa, muuten edessä kädessä.
static func set_club_carry(model: Node3D, sneaking: bool) -> void:
	var sk := skeleton(model)
	var ba := sk.get_node_or_null("ClubAttach")
	if ba == null or ba.get_child_count() == 0:
		return
	var club := ba.get_child(0) as MeshInstance3D
	if club == null or not club.has_meta("normal"):
		return
	var d: Dictionary = club.get_meta("sneak" if sneaking else "normal")
	club.basis = d["basis"]
	club.position = d["pos"]
	club.visible = not sneaking   # hiipiessä nuija on kokonaan piilossa (käyttäjän toive 24.11.)


## Soita animaatio. force = aloita alusta (esim. peräkkäiset iskut). speed on toistonopeus.
static func play(ap: AnimationPlayer, anim: String, speed: float = 1.0, blend: float = 0.12, force: bool = false, start: float = 0.0) -> void:
	if ap.current_animation != anim or not ap.is_playing():
		ap.play(anim, blend)
	elif force:
		ap.play(anim, blend)
		ap.seek(0.0, true)
	if force and ap.current_animation == anim:
		ap.seek(0.0, true)
	if force and start > 0.0:
		ap.seek(start, true)
	ap.speed_scale = speed


# --- Muodon ulkoasu ----------------------------------------------------------

const PARTS_NODE := "FormParts"


static func _mat_for(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func _attach(sk: Skeleton3D, bone: String, _holder: Node3D) -> Node3D:
	# BoneAttachment3D:n pitää olla suoraan Skeleton3D:n lapsi
	var ba := BoneAttachment3D.new()
	ba.name = PARTS_NODE + "_" + bone.replace(".", "_")
	ba.bone_name = bone
	sk.add_child(ba)
	return ba


## Lisää osan mallin pituusyksiköissä (m); luuranko on 100x skaalatun Armaturen alla, joten sijainnit ja koot * 0.01.
static func _part_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, size: float = 1.0, squash: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos * UNIT
	mi.rotation_degrees = rot_deg
	mi.scale = squash * size * UNIT
	parent.add_child(mi)


static func _cone(radius: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 8
	return c


static func _sphere(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 10
	s.rings = 6
	return s


## Asettaa mallin muodon ulkoasun: skaala, sävy, hehku ja osat (sarvet, torahampaat ym.).
static func apply_appearance(model: Node3D, ap: Dictionary, base_scale: float) -> void:
	model.scale = Vector3.ONE * base_scale * float(ap.get("scale", 1.0))
	var t: Array = ap.get("tint", [1, 1, 1])
	var tint := Color(t[0], t[1], t[2])
	var glow: Variant = ap.get("glow")
	for m in materials(model):
		var base: Color = m.get_meta("base_color", Color.WHITE)
		m.albedo_color = base * tint
		if glow is Array:
			m.emission_enabled = true
			m.emission = Color(glow[0], glow[1], glow[2])
			m.emission_energy_multiplier = 0.12
		else:
			m.emission_enabled = false
	var sk := skeleton(model)
	for c in sk.get_children():
		if String(c.name).begins_with(PARTS_NODE):
			c.free()
	var holder := Node3D.new()
	holder.name = PARTS_NODE
	sk.add_child(holder)
	for part in ap.get("parts", []):
		_build_part(sk, holder, part)


static func _build_part(sk: Skeleton3D, holder: Node3D, part: Dictionary) -> void:
	var c: Array = part.get("color", [0.8, 0.8, 0.8])
	var color := Color(c[0], c[1], c[2])
	var size := float(part.get("size", 1.0))
	var kind := str(part["kind"])
	match kind:
		"horns":
			var head := _attach(sk, "Head", holder)
			for side in [-1.0, 1.0]:
				_part_mesh(head, _cone(0.05, 0.3), _mat_for(color), Vector3(0.13 * side, 0.36, -0.02), Vector3(0, 0, -22.0 * side), size)
		"tusks":
			var head := _attach(sk, "Head", holder)
			for side in [-1.0, 1.0]:
				_part_mesh(head, _cone(0.035, 0.2), _mat_for(color), Vector3(0.09 * side, 0.08, 0.19), Vector3(70, 0, -10.0 * side), size)
		"pauldrons":
			var chest := _attach(sk, "Head", holder)
			for side in [-1.0, 1.0]:
				_part_mesh(chest, _sphere(0.13), _mat_for(color), Vector3(0.26 * side, -0.05, 0.0), Vector3.ZERO, size, Vector3(1.0, 0.55, 1.0))
		"spikes":
			var back := _attach(sk, "Head", holder)
			for k in 3:
				_part_mesh(back, _cone(0.035, 0.22), _mat_for(color), Vector3(0.0, 0.0 - 0.14 * k, -0.17), Vector3(-80, 0, 0), size)
		"mushrooms":
			var back := _attach(sk, "Head", holder)
			var cap_mat := _mat_for(color, 0.9)
			var stem_mat := _mat_for(color.lerp(Color.WHITE, 0.5))
			for spec in [[0.0, -0.18, -0.2, 1.0], [0.2, 0.0, -0.15, 0.7], [-0.2, -0.3, -0.15, 0.8]]:
				var p := Vector3(spec[0], spec[1], spec[2])
				_part_mesh(back, _cone(0.025, 0.1), stem_mat, p, Vector3(-70, 0, 0), size * spec[3])
				_part_mesh(back, _sphere(0.09), cap_mat, p + Vector3(0, 0.0, -0.08) * size * spec[3], Vector3.ZERO, size * spec[3], Vector3(1.0, 0.5, 1.0))
		"crystals":
			var chest := _attach(sk, "Head", holder)
			var mat := _mat_for(color, 0.8)
			for spec in [[0.26, 0.0, 0.0, 25.0], [-0.26, 0.0, 0.0, -25.0], [0.0, -0.15, -0.2, 0.0], [0.12, -0.3, -0.2, 15.0]]:
				_part_mesh(chest, _cone(0.05, 0.3), mat, Vector3(spec[0], spec[1], spec[2]), Vector3(0, 0, -spec[3]), size)


## Asettaa asentokerroksen arvot (datasta). instant = ei häivytystä.
static func set_posture(model: Node, values: Dictionary, instant: bool = false) -> void:
	var sk := skeleton(model)
	if sk == null:
		return
	var pm := sk.get_node_or_null("Posture") as PostureModifier
	if pm != null:
		pm.set_target(values, instant)
