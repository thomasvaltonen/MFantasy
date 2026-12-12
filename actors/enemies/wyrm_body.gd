class_name WyrmBody
extends RefCounted
## The crystal wyrm's body, posed from a path every frame (rig: tools/assets/rig_wyrm.py; one chain Snout, Head, B01..Bn from the snout to the
## tail tip). Nothing is baked: whatever the wyrm does (slithers, rises out of the ground and sways, strikes, dives) is a path in the world
## that starts at the snout and runs back along where the body is, and the bones are laid along it, each its own rest length apart.
## Underground stretches of the path are simply under the floor, where the floor hides them.
## Each bone's frame (which side is the back) is carried along the chain from the tail by the smallest turn (parallel transport), in the
## rest pose and in the new pose alike, so the body never twists unless the path does.

var sk: Skeleton3D
var bones: PackedInt32Array = []     # index k: bone between joint k+1 (its origin) and joint k (toward the snout); 0 = Head
var snout_bone := -1
var rest_j: PackedVector3Array = []  # joints in skeleton space, snout first
var lengths: PackedFloat32Array = [] # rest length of bone k (skeleton space)
var rest_basis: Array[Basis] = []    # global rest basis of each bone
var rest_frame: Array[Basis] = []    # transported frame of each bone at rest
var total := 0.0                     # body length (skeleton space)
var joints: PackedVector3Array = []  # current joints, world space
var _head_x := Vector3.ZERO          # the head's side axis last frame (skeleton space)


static func create(skeleton: Skeleton3D) -> WyrmBody:
	var w := WyrmBody.new()
	w.sk = skeleton
	w.snout_bone = skeleton.find_bone("Snout")
	var k := 0
	while true:
		var nm := "Head" if k == 0 else "B%02d" % k
		var bi := skeleton.find_bone(nm)
		if bi < 0:
			break
		w.bones.append(bi)
		k += 1
	w.rest_j.append(skeleton.get_bone_global_rest(w.snout_bone).origin)
	for bi in w.bones:
		w.rest_j.append(skeleton.get_bone_global_rest(bi).origin)
	for i in w.bones.size():
		w.lengths.append(w.rest_j[i].distance_to(w.rest_j[i + 1]))
		w.total += w.lengths[i]
		w.rest_basis.append(skeleton.get_bone_global_rest(w.bones[i]).basis)
	w.rest_frame = w._frames(w.rest_j, Vector3.UP)
	return w


## World length of the body.
func length_world() -> float:
	return total * _scale()


func _scale() -> float:
	return sk.global_transform.basis.get_scale().x


## Frames along a joint chain (snout first), carried from the head toward the tail (the head is about level in every pose; the tail can
## stand straight up out of a hole). The head's side axis is `up` x its direction; while the head points straight up or down it keeps
## `keep_x` (the last frame's), so a diving head does not spin.
func _frames(j: PackedVector3Array, up: Vector3, keep_x := Vector3.ZERO) -> Array[Basis]:
	var n := j.size() - 1
	var out: Array[Basis] = []
	out.resize(n)
	var x := Vector3.ZERO
	for i in n:
		var y := (j[i] - j[i + 1]).normalized()
		if i == 0:
			x = up.cross(y)
			if x.length() < 0.35:
				x = keep_x if keep_x != Vector3.ZERO else (Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD.cross(y))
		x = (x - y * x.dot(y)).normalized()
		out[i] = Basis(x, y, x.cross(y))
	return out


## Lays the body along `path` (world space, snout first). The path should be at least as long as the body; past its end the body goes on
## in its last direction. Joints keep their rest lengths: each is placed toward the path point at its arc length.
func pose_along(path: PackedVector3Array) -> void:
	var s := _scale()
	var want := _sample(path, s)
	joints = PackedVector3Array()
	joints.append(want[0])
	for i in lengths.size():
		var d := want[i + 1] - joints[i]
		if d.length() < 1e-4:
			d = (want[i + 1] - want[i]) if (want[i + 1] - want[i]).length() > 1e-4 else Vector3.DOWN
		joints.append(joints[i] + d.normalized() * lengths[i] * s)
	_apply(joints)


## Path points at each joint's arc length (world).
func _sample(path: PackedVector3Array, s: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var seg := 0
	var seg_start := 0.0
	var target := 0.0
	for i in lengths.size() + 1:
		if i > 0:
			target += lengths[i - 1] * s
		while seg < path.size() - 1 and seg_start + path[seg].distance_to(path[seg + 1]) < target:
			seg_start += path[seg].distance_to(path[seg + 1])
			seg += 1
		if seg >= path.size() - 1:
			var last := path[path.size() - 1]
			var dir := (last - path[path.size() - 2]).normalized() if path.size() > 1 else Vector3.DOWN
			out.append(last + dir * (target - _path_len(path)))
		else:
			var a := path[seg]
			var b := path[seg + 1]
			var t := (target - seg_start) / maxf(a.distance_to(b), 1e-5)
			out.append(a.lerp(b, t))
	return out


static func _path_len(path: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, path.size()):
		l += path[i - 1].distance_to(path[i])
	return l


func _apply(jw: PackedVector3Array) -> void:
	var inv := sk.global_transform.affine_inverse()
	var j := PackedVector3Array()
	for p in jw:
		j.append(inv * p)
	var up := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var frames := _frames(j, up, _head_x)
	_head_x = frames[0].x
	var globals: Array[Transform3D] = []
	globals.resize(bones.size())
	for i in range(bones.size() - 1, -1, -1):   # the root (tail tip) first
		var b := frames[i] * rest_frame[i].inverse() * rest_basis[i]
		globals[i] = Transform3D(b.orthonormalized(), j[i + 1])
		var local := globals[i]
		if i + 1 < bones.size():
			local = globals[i + 1].affine_inverse() * globals[i]
		sk.set_bone_pose_position(bones[i], local.origin)
		sk.set_bone_pose_rotation(bones[i], local.basis.get_rotation_quaternion())
		sk.set_bone_pose_scale(bones[i], Vector3.ONE)


## The point on the body (world) nearest to `p`, and how far along the body it is (0 snout .. 1 tail tip).
func nearest(p: Vector3) -> Array:
	var best := Vector3.ZERO
	var best_d := INF
	var best_u := 0.0
	var acc := 0.0
	for i in range(joints.size() - 1):
		var a := joints[i]
		var b := joints[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var q := a + ab * t
		var d := q.distance_to(p)
		if d < best_d:
			best_d = d
			best = q
			best_u = (acc + ab.length() * t)
		acc += ab.length()
	return [best, best_u / maxf(acc, 1e-4)]


# --- Paths ---------------------------------------------------------------------------------------------------------------------------

## A risen front: from the snout down to `hole` (on the floor), then straight down under it. `fwd` is where the head looks (flat),
## `height` how high the head is held, `reach` how far in front of the hole, `sway` a side-to-side swing of the neck (-1..1),
## `coil` how strongly the neck bends back into an S before it comes forward (0..1).
static func risen_path(hole: Vector3, fwd: Vector3, height: float, reach: float, sway: float, coil: float, total_len: float) -> PackedVector3Array:
	var f := Vector3(fwd.x, 0, fwd.z).normalized()
	if f == Vector3.ZERO:
		f = Vector3.FORWARD
	var side := Vector3.UP.cross(f).normalized()
	var head := hole + f * reach + Vector3.UP * height + side * sway * height * 0.25
	var c1 := hole + Vector3.UP * height * 0.75 - f * height * 0.35 * coil + side * sway * height * 0.15
	var c2 := head - f * height * (0.45 + 0.3 * coil) + Vector3.UP * height * 0.12
	var pts := PackedVector3Array()
	var steps := 28
	for i in steps + 1:
		var t := 1.0 - float(i) / steps   # from the head down to the hole
		var u := 1.0 - t
		pts.append(hole * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + head * t * t * t)
	# the head itself looks along fwd: put a short level stretch in front of the curve's end
	pts.insert(0, head + f * total_len * 0.06 + Vector3.DOWN * total_len * 0.012)
	var down := 1
	while _path_len(pts) < total_len * 1.05 + 2.0:
		pts.append(hole + Vector3.DOWN * 2.0 * down)
		down += 1
	return pts


## A travelling path from a trail of points (newest first): the head at `head`, the body behind it along the trail.
static func trail_path(head: Vector3, trail: PackedVector3Array, total_len: float) -> PackedVector3Array:
	var pts := PackedVector3Array([head])
	pts.append_array(trail)
	if pts.size() < 2:
		pts.append(head + Vector3.BACK)
	var dir := (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
	if dir == Vector3.ZERO:
		dir = Vector3.BACK
	while _path_len(pts) < total_len * 1.05:
		pts.append(pts[pts.size() - 1] + dir * 2.0)
	return pts
