class_name HoodMesh
extends Node3D
## Näkyvä huppu ja viitta (assets/generated/hood/, käyttäjän Meshy-mallit): huppu seuraa pääluuta, viitta yläselkää ja kallistuu selän mukana.
## Koko lasketaan luurangosta (pään korkeus ja hartioiden leveys), joten sama pari istuu kaikille muodoille; muotokohtaiset säädöt
## models.json `hood` / `cloak`: {"scale": kerroin, "up": m x pituus, "fwd": m x pituus}.

const HOOD := "res://assets/generated/hood/hood.glb"
const CLOAK := "res://assets/generated/hood/cloak.glb"
const HOOD_H := 0.96        # mallien omat mitat
const CLOAK_W := 0.63
const CLOAK_H := 0.96

var player: Player
var _sk: Skeleton3D
var _head := -1
var _neck := -1
var _chest := -1
var _hips := -1
var _arm_l := -1
var _arm_r := -1
var _hood: Node3D
var _cloak: Node3D
var _find_t := 0.0
var _measured: Skeleton3D
var _head_off := Vector3.ZERO   # pään keskikohta pääluusta (luurangon lepoasennon koordinaateissa)
var _head_size := Vector3.ZERO  # pään mitat (sama avaruus)


## Pään koko ja keskikohta verkon pisteistä, jotka seuraavat pääluuta (ihoitus): toimii kaikille malleille päiden koosta riippumatta.
func _measure_head() -> void:
	_measured = _sk
	_head_size = Vector3.ZERO
	var rest_head := _sk.get_bone_global_rest(_head)
	var under := {_head: true}
	for b in _sk.get_bone_count():
		if under.has(_sk.get_bone_parent(b)):
			under[b] = true
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for n in _sk.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin := mi.skin
		var bind_bone := PackedInt32Array()
		for i in skin.get_bind_count():
			var bb := skin.get_bind_bone(i)
			if bb < 0:
				bb = _sk.find_bone(skin.get_bind_name(i))
			bind_bone.append(bb)
		for surf in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(surf)
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(verts.size(), 1)
			for v in verts.size():
				var best := 0
				for q in range(1, per):
					if weights[v * per + q] > weights[v * per + best]:
						best = q
				var bind := bones[v * per + best]
				if bind >= bind_bone.size() or not under.has(bind_bone[bind]) or weights[v * per + best] < 0.5:
					continue
				var at := _sk.get_bone_global_rest(bind_bone[bind]) * (skin.get_bind_pose(bind) * verts[v])
				lo = lo.min(at)
				hi = hi.max(at)
	if lo.x < hi.x:
		_head_off = (lo + hi) * 0.5 - rest_head.origin
		_head_size = hi - lo


func _ready() -> void:
	top_level = true
	_hood = (load(HOOD) as PackedScene).instantiate()
	_cloak = (load(CLOAK) as PackedScene).instantiate()
	for part in [_hood, _cloak]:
		add_child(part)
		for mi in part.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var mat := (m.get_active_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
			mat.albedo_color = Color(0.55, 0.47, 0.42)   # kuluneempi, tummempi villa
			mat.roughness = 1.0
			mat.metallic = 0.0
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.material_override = mat


static func _bone(s: Skeleton3D, names: Array) -> int:
	for n in names:
		var b := s.find_bone(n)
		if b >= 0:
			return b
	return -1


func _find_bones() -> void:
	_sk = null
	# muodon oma malli, jos sillä on; muuten goblin-rigi (sen piilotettu luuranko ei kelpaa mallillisille muodoille)
	var root: Node = player._em.root if player._em != null else player
	for n in root.find_children("*", "Skeleton3D", true, false):
		var s := n as Skeleton3D
		if not s.is_visible_in_tree():
			continue
		var head := _bone(s, ["Head", "mixamorig_Head", "mixamorig:Head", "head"])
		if head < 0:
			continue
		_sk = s
		_head = head
		_neck = _bone(s, ["neck_01", "mixamorig_Neck", "mixamorig:Neck", "neck"])
		_chest = _bone(s, ["spine_03", "mixamorig_Spine2", "mixamorig:Spine2", "spine_02", "chest"])
		_hips = _bone(s, ["pelvis", "mixamorig_Hips", "mixamorig:Hips", "hips"])
		_arm_l = _bone(s, ["upperarm_l", "mixamorig_LeftArm", "mixamorig:LeftArm"])
		_arm_r = _bone(s, ["upperarm_r", "mixamorig_RightArm", "mixamorig:RightArm"])
		return


func _at(bone: int) -> Vector3:
	return _sk.global_transform * _sk.get_bone_global_pose(bone).origin


func _tune(key: String) -> Dictionary:
	if player.run == null or not player.run.forms.has(player.run.form_id):
		return {}
	var mid := str(player.run.forms[player.run.form_id].get("model", ""))
	return (DataDB.models.get(mid, {}) as Dictionary).get(key, {})


func _process(delta: float) -> void:
	if player == null or not visible:
		return
	_find_t -= delta
	if _sk == null or not is_instance_valid(_sk) or not _sk.is_visible_in_tree() or _find_t <= 0.0:
		_find_t = 1.0
		_find_bones()
	if _sk == null:
		return
	var h := player.body_height()
	var fwd := player.forward()
	var yaw := player.facing + PI   # mallit katsovat +Z
	var head := _at(_head)
	var neck := _at(_neck) if _neck >= 0 else head - Vector3(0, h * 0.08, 0)
	var chest := _at(_chest) if _chest >= 0 else neck - Vector3(0, h * 0.12, 0)
	var hips := _at(_hips) if _hips >= 0 else player.global_position + Vector3(0, h * 0.4, 0)
	var shoulders := _at(_arm_l).distance_to(_at(_arm_r)) if _arm_l >= 0 and _arm_r >= 0 else h * 0.28
	# selän kallistus (kumara asento): viitta ja huppu seuraavat
	var spine := neck - hips
	var lean := clampf(atan2(spine.dot(fwd), maxf(spine.y, 0.01)), -0.2, 0.9)
	var t := _tune("hood")
	var hs := h * 0.43 / HOOD_H * float(t.get("scale", 1.0))
	# huppu kääntyy ja nyökkää pään mukana: pääluun poikkeama lepoasennosta
	var sb := _sk.global_basis.orthonormalized()
	var turn := (sb * _sk.get_bone_global_pose(_head).basis.orthonormalized()) * (sb * _sk.get_bone_global_rest(_head).basis.orthonormalized()).inverse()
	var upright := Basis(Vector3.UP, yaw)
	var head_basis := Basis(upright.get_rotation_quaternion().slerp((turn.orthonormalized() * upright).get_rotation_quaternion(), 0.85))
	if _measured != _sk:
		_measure_head()
	var center := head + Vector3(0, h * 0.08, 0)
	var size := h * 0.3
	if _head_size != Vector3.ZERO:
		var pose := _sk.get_bone_global_pose(_head)
		var nod := pose.basis.orthonormalized() * _sk.get_bone_global_rest(_head).basis.orthonormalized().inverse()
		center = _sk.global_transform * (pose.origin + nod * _head_off)
		var scale_world := _sk.global_basis.get_scale().y
		size = maxf(_head_size.y * 0.85, _head_size.z) * scale_world   # korvat leventävät päätä: leveyttä ei käytetä
	hs = size * 1.7 / HOOD_H * float(t.get("scale", 1.0))
	var offset := head_basis * Vector3(0, size * (0.1 + float(t.get("up", 0.0))), size * (-0.1 + float(t.get("fwd", 0.0 if player._em != null else 0.28))))   # perusrigin kasvot ovat pääluun edessä
	_hood.global_transform = Transform3D(head_basis * Basis.from_scale(Vector3.ONE * hs), center + offset)
	var c := _tune("cloak")
	var width := clampf(shoulders * 1.5, h * 0.24, h * 0.6)
	var cs := width / CLOAK_W * float(c.get("scale", 1.0))
	var top := neck + Vector3(0, h * (0.045 + float(c.get("up", 0.0))), 0) - fwd * h * (0.03 - float(c.get("fwd", 0.0)))
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean * 0.8)
	var length := clampf(h * 0.55, 0.0, top.y - player.global_position.y - h * 0.06)   # helma ei maan alle
	var sy := minf(cs, maxf(length, h * 0.25) / CLOAK_H)
	_cloak.global_transform = Transform3D(basis * Basis.from_scale(Vector3(cs, sy, cs * 1.15)), top - basis.y * (CLOAK_H * 0.5 * sy - h * 0.03))
