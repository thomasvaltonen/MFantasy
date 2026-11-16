class_name PostureModifier
extends SkeletonModifier3D
## Asentokerros: lisää selän kumarruksen, lantion kallistuksen ja pään asennon kaikkien animaatioiden päälle.
## Ajetaan animaation jälkeen joka ruudulla, ja arvot häivytetään pehmeästi (esim. evoluutiossa).

var bones: Dictionary = {}     # {pelvis, spine: [...], head}
var target: Dictionary = {}
var current: Dictionary = {}
var blend_speed := 5.0
var process_count := 0  # montako kertaa asentokerros on ajettu (testit)


func configure(preset: Dictionary, values: Dictionary, instant: bool = true) -> void:
	bones = preset
	target = values.duplicate()
	blend_speed = float(DataDB.posture.get("blend_speed", 5.0))
	if instant or current.is_empty():
		current = values.duplicate()


func set_target(values: Dictionary, instant: bool = false) -> void:
	target = values.duplicate()
	if instant:
		current = values.duplicate()


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or bones.is_empty():
		return
	process_count += 1
	var dt := get_process_delta_time()
	for k in target:
		var c := float(current.get(k, 0.0))
		current[k] = lerpf(c, float(target[k]), clampf(blend_speed * dt, 0.0, 1.0))
	var v := current
	var spine: Array = bones.get("spine", [])
	var n := maxi(spine.size(), 1)
	# lantio: sivukallistus (z) ja eteen/taakse (x)
	_apply(sk, str(bones.get("pelvis", "")), _q(Vector3.BACK, v.get("pelvis_tilt", 0.0)) * _q(Vector3.RIGHT, v.get("pelvis_pitch", 0.0)))
	# selkä: kumarrus, sivukallistus ja kierto jaettuna selkärangan luille
	for b in spine:
		var q := _q(Vector3.RIGHT, float(v.get("hunch", 0.0)) / n) * _q(Vector3.BACK, float(v.get("lean", 0.0)) / n) * _q(Vector3.UP, float(v.get("twist", 0.0)) / n)
		_apply(sk, str(b), q)
	# pää: nyökkäys, kallistus ja kääntö (nyökkäys kompensoi osan kumarruksesta)
	_apply(sk, str(bones.get("head", "")), _q(Vector3.RIGHT, v.get("head_pitch", 0.0)) * _q(Vector3.BACK, v.get("head_tilt", 0.0)) * _q(Vector3.UP, v.get("head_yaw", 0.0)))


static func _q(axis: Vector3, deg: float) -> Quaternion:
	return Quaternion(axis, deg_to_rad(deg))


## Luun globaaliin asentoon lisätään kiertymä q luurankoavaruudessa; lapset seuraavat perässä.
func _apply(sk: Skeleton3D, bone: String, q: Quaternion) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or q.is_equal_approx(Quaternion.IDENTITY):
		return
	var parent := sk.get_bone_parent(i)
	var parent_g := Quaternion.IDENTITY if parent < 0 else sk.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var cur_g := sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	var local := (parent_g.inverse() * q * cur_g).normalized()
	sk.set_bone_pose_rotation(i, local)
