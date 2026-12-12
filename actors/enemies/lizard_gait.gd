class_name LizardGait
extends RefCounted
## Procedural animations for a sprawling four-legged lizard (skeleton from tools/assets/rig_lizard.py: Hips, Spine1, Spine2, Neck, Head, Tail1..,
## <LF|RF|LB|RB>_Upper/_Lower/_Foot), built like SpiderGait (6.12.2026; the animal skeleton and its animations did not fit the low body).
## Walk: diagonal pairs (front left with back right), the upper leg swings forward and back around the vertical and lifts while it swings
## forward; the spine bends side to side with the steps and the tail follows as a wave, the head steadies against the bend. Run: the same,
## faster and wider. Idle: breathing, a slow tail sway, the head looks around. Attack: the head rears up and lunges forward and down.
## Hit: a sideways flinch. Death (7.12.2026): the body sags, legs splay out flat, the spine and tail curl to one side, the head drops; a last
## twitch of the tail. The corpse is lowered to the floor by Enemy._ground_corpse.

const WALK_T := 0.9
const RUN_T := 0.5
const IDLE_T := 3.2
const ATTACK_T := 0.8
const HIT_T := 0.35
const DEATH_T := 1.3
const LEGS := ["LF", "RF", "LB", "RB"]
const LEG_PHASE := {"LF": 0.0, "RB": 0.0, "RF": 0.5, "LB": 0.5}


static func build(sk: Skeleton3D, sk_path: String) -> AnimationLibrary:
	var rig := _rig(sk)
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _bake(sk, sk_path, rig, IDLE_T, 32, _pose_idle, true))
	lib.add_animation("walk", _bake(sk, sk_path, rig, WALK_T, 18, func(t: float, r: Dictionary) -> Dictionary: return _pose_walk(t, r, WALK_T, 1.0), true))
	lib.add_animation("run", _bake(sk, sk_path, rig, RUN_T, 12, func(t: float, r: Dictionary) -> Dictionary: return _pose_walk(t, r, RUN_T, 1.35), true))
	lib.add_animation("attack", _bake(sk, sk_path, rig, ATTACK_T, 24, _pose_attack, false))
	lib.add_animation("hit", _bake(sk, sk_path, rig, HIT_T, 8, _pose_hit, false))
	lib.add_animation("death", _bake(sk, sk_path, rig, DEATH_T, 26, _pose_death, false))
	return lib


## Bone indices, rest rotations and the body frame: F forward (hips -> head, level), UP, PITCH (positive raises a forward-pointing bone).
static func _rig(sk: Skeleton3D) -> Dictionary:
	var idx := {}
	for i in sk.get_bone_count():
		idx[sk.get_bone_name(i)] = i
	var hips: Vector3 = sk.get_bone_global_rest(idx["Hips"]).origin
	var head: Vector3 = sk.get_bone_global_rest(idx["Head"]).origin
	var f := head - hips
	f.y = 0.0
	f = f.normalized()
	var tails: Array = []
	var k := 1
	while idx.has("Tail%d" % k):
		tails.append("Tail%d" % k)
		k += 1
	var legs := {}
	for key in LEGS:
		if not idx.has(key + "_Upper"):
			continue
		var a: Vector3 = sk.get_bone_global_rest(idx[key + "_Upper"]).origin
		var b: Vector3 = sk.get_bone_global_rest(idx[key + "_Lower"]).origin
		var out := b - a
		out.y = 0.0
		out = out.normalized()
		# signs: a rotation about UP by +a moves the leg forward; a rotation about F by +a lifts the outward leg
		legs[key] = {"swing": signf(Vector3.UP.cross(out).dot(f)), "lift": signf(f.cross(out).dot(Vector3.UP))}
	return {"idx": idx, "F": f, "UP": Vector3.UP, "PITCH": f.cross(Vector3.UP), "tails": tails, "legs": legs}


## A pose is {bone name: [[world axis, angle], ...]}; each bone turns about its own head, relative to its rest, so turns add up down a chain.
static func _bake(sk: Skeleton3D, sk_path: String, rig: Dictionary, length: float, steps: int, pose: Callable, loop: bool) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var idx: Dictionary = rig["idx"]
	var tracks := {}
	for nm in idx:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(sk_path + ":" + str(nm)))
		tracks[nm] = t
	for s in steps + 1:
		var tm := length * float(s) / float(steps)
		var p: Dictionary = pose.call(tm, rig)
		for nm in idx:
			var b: int = idx[nm]
			var q := sk.get_bone_rest(b).basis.get_rotation_quaternion()
			var g_inv := sk.get_bone_global_rest(b).basis.orthonormalized().inverse()
			for rot in p.get(nm, []):
				var ax: Vector3 = (g_inv * (rot[0] as Vector3)).normalized()
				q = q * Quaternion(ax, float(rot[1]))
			a.rotation_track_insert_key(tracks[nm], tm, q)
	return a


static func _add(p: Dictionary, nm: String, axis: Vector3, ang: float) -> void:
	if not p.has(nm):
		p[nm] = []
	p[nm].append([axis, ang])


static func _pose_walk(t: float, r: Dictionary, period: float, amp: float) -> Dictionary:
	var p := {}
	var ph0 := t / period
	var F: Vector3 = r["F"]
	var UP: Vector3 = r["UP"]
	for key in r["legs"]:
		var lg: Dictionary = r["legs"][key]
		var ph := fposmod(ph0 + float(LEG_PHASE[key]), 1.0)
		var swing := deg_to_rad(24.0) * amp * cos(TAU * ph)                 # forward at ph 0, back at 0.5
		var lift := deg_to_rad(28.0) * amp * maxf(0.0, -sin(TAU * ph))      # lifted while it swings forward
		_add(p, key + "_Upper", UP, swing * float(lg["swing"]))
		_add(p, key + "_Upper", F, lift * float(lg["lift"]))
		_add(p, key + "_Lower", F, 0.5 * lift * float(lg["lift"]))
		_add(p, key + "_Foot", F, -1.2 * lift * float(lg["lift"]))
	var bend := deg_to_rad(9.0) * amp * sin(TAU * ph0)
	_add(p, "Spine1", UP, bend)
	_add(p, "Spine2", UP, bend)
	_add(p, "Neck", UP, -1.2 * bend)
	_add(p, "Head", UP, -0.6 * bend)
	var k := 0
	for tn in r["tails"]:
		_add(p, tn, UP, deg_to_rad(8.0) * amp * sin(TAU * ph0 - 0.8 * float(k + 1)))
		k += 1
	return p


static func _pose_idle(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var w := TAU * t / IDLE_T
	_add(p, "Spine1", r["PITCH"], deg_to_rad(1.5) * sin(2.0 * w))       # breathing
	_add(p, "Spine2", r["PITCH"], deg_to_rad(1.5) * sin(2.0 * w))
	_add(p, "Neck", r["UP"], deg_to_rad(8.0) * sin(w))                  # looks around
	_add(p, "Head", r["PITCH"], deg_to_rad(4.0) * sin(w + 1.0))
	var k := 0
	for tn in r["tails"]:
		_add(p, tn, r["UP"], deg_to_rad(5.0) * sin(w - 0.6 * float(k)))
		k += 1
	return p


## Wind-up (0..0.22 s): the head and neck rear up; lunge (0.22..0.34 s, the hit at strike_at 0.3): forward and down; then back.
static func _pose_attack(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var up := 0.0
	if t < 0.22:
		up = smoothstep(0.0, 0.22, t)
	elif t < 0.34:
		up = 1.0 - 1.8 * smoothstep(0.22, 0.34, t)
	else:
		up = -0.8 * (1.0 - smoothstep(0.34, ATTACK_T, t))
	var PITCH: Vector3 = r["PITCH"]
	_add(p, "Spine2", PITCH, deg_to_rad(10.0) * up)
	_add(p, "Neck", PITCH, deg_to_rad(28.0) * up)
	_add(p, "Head", PITCH, deg_to_rad(16.0) * up)
	for key in ["LF", "RF"]:
		if r["legs"].has(key):
			var lg: Dictionary = r["legs"][key]
			_add(p, key + "_Upper", r["UP"], deg_to_rad(14.0) * maxf(up, 0.0) * float(lg["swing"]))
			_add(p, key + "_Upper", r["F"], deg_to_rad(16.0) * maxf(up, 0.0) * float(lg["lift"]))
	var k := 0
	for tn in r["tails"]:
		_add(p, tn, PITCH, deg_to_rad(6.0) * up * (1.0 if k < 2 else 0.5))
		k += 1
	return p


static func _pose_hit(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var k := sin(PI * clampf(t / HIT_T, 0.0, 1.0))
	_add(p, "Spine1", r["UP"], deg_to_rad(10.0) * k)
	_add(p, "Spine2", r["UP"], deg_to_rad(10.0) * k)
	_add(p, "Neck", r["PITCH"], deg_to_rad(14.0) * k)
	return p


static func _pose_death(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var c := smoothstep(0.0, 0.6, t)                     # collapse
	var tw := sin(clampf((t - 0.75) / 0.4, 0.0, 1.0) * PI) # last twitch
	var UP: Vector3 = r["UP"]
	var F: Vector3 = r["F"]
	var PITCH: Vector3 = r["PITCH"]
	for key in r["legs"]:
		var lg: Dictionary = r["legs"][key]
		_add(p, key + "_Upper", F, deg_to_rad(34.0) * c * float(lg["lift"]))
		_add(p, key + "_Lower", F, deg_to_rad(18.0) * c * float(lg["lift"]))
		_add(p, key + "_Foot", F, deg_to_rad(-12.0) * c * float(lg["lift"]))
	_add(p, "Spine1", UP, deg_to_rad(10.0) * c)
	_add(p, "Spine2", UP, deg_to_rad(12.0) * c)
	_add(p, "Neck", UP, deg_to_rad(16.0) * c)
	_add(p, "Neck", PITCH, deg_to_rad(-18.0) * c)
	_add(p, "Head", PITCH, deg_to_rad(-10.0) * c)
	var k := 0
	for tn in r["tails"]:
		_add(p, tn, UP, deg_to_rad(9.0) * c + deg_to_rad(6.0) * tw * (1.0 if k >= 2 else 0.0))
		k += 1
	return p
