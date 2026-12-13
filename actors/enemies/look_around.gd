class_name LookAround
extends SkeletonModifier3D
## A natural look around in place of spinning on the spot (data/survival.json "look_around"): the head turns first, the body follows part of the way,
## it holds still, then checks the other side. The head turn is laid on top of whatever animation is playing, around the world's up axis,
## so it works on any skeleton with a neck or head bone. A body without one (spiders) only turns its body.

var head_yaw := 0.0        ## radians relative to the body, + = same direction as Enemy._facing grows
var _goal_yaw := 0.0
var _base := 0.0
var _target := 0.0
var _side := 1.0
var _hold := 0.0
var _since := 0.0
var _frame := -10
var _bones: Array = []     ## [bone index, share of the head turn], parents first


static func attach(model: Node3D) -> LookAround:
	var look := LookAround.new()
	var sk: Skeleton3D = null
	if model != null:
		sk = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return look   # no skeleton: only the body turns (the node is freed with the enemy by the caller)
	var neck := _bone(sk, "neck")
	var head := _bone(sk, "head")
	if neck >= 0 and head >= 0:
		look._bones = [[neck, 0.4], [head, 0.6]]
	elif head >= 0:
		look._bones = [[head, 0.85]]
	sk.add_child(look)
	return look


static func _bone(sk: Skeleton3D, part: String) -> int:
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).to_lower()
		if n.contains(part) and not n.contains("end") and not n.contains("top") and not n.contains("leaf"):
			return i
	return -1


## One physics step of looking around; returns the body's new facing.
func step(facing: float, delta: float, rng: RandomNumberGenerator) -> float:
	var c: Dictionary = DataDB.survival["look_around"]
	var now := Engine.get_physics_frames()
	if now - _frame > 8:   # (slack for distant creatures that think every third frame) a new stop: start from where it is looking now
		_base = facing
		_side = 1.0 if rng.randf() < 0.5 else -1.0
		_hold = 0.0
	_frame = now
	_hold -= delta
	_since += delta
	if _hold <= 0.0:
		_side = -_side
		_target = _base + _side * deg_to_rad(rng.randf_range(float(c["sweep_deg"][0]), float(c["sweep_deg"][1])))
		_hold = rng.randf_range(float(c["hold_s"][0]), float(c["hold_s"][1]))
		_since = 0.0
	var limit := deg_to_rad(float(c["head_max_deg"]))
	_goal_yaw = clampf(angle_difference(facing, _target), -limit, limit)
	if _since < float(c["body_delay_s"]):
		return facing
	var body_goal := _target - _side * limit * 0.6   # the body stops short, the head covers the rest
	return lerp_angle(facing, body_goal, minf(1.0, float(c["body_rate"]) * delta))


func _process_modification_with_delta(delta: float) -> void:
	if Engine.get_physics_frames() - _frame > 8:
		_goal_yaw = 0.0
	head_yaw = lerpf(head_yaw, _goal_yaw, minf(1.0, float(DataDB.survival["look_around"]["head_rate"]) * delta))
	var sk := get_skeleton()
	if sk == null or absf(head_yaw) < 0.005:
		return
	var up := (sk.global_transform.basis.orthonormalized().inverse() * Vector3.UP).normalized()
	for b in _bones:
		var pose := sk.get_bone_global_pose(b[0])
		pose.basis = Basis(up, head_yaw * float(b[1])) * pose.basis
		sk.set_bone_global_pose(b[0], pose)
