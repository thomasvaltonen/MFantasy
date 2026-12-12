class_name DeerGait
extends RefCounted
## Procedural animations for an upright four-legged beast (7.12.2026, the stag; skeleton from tools/assets/rig_lizard.py `upright`: Hips, Spine1,
## Spine2, Neck, Head, Tail1.., <LF|RF|LB|RB>_Upper/_Lower/_Foot). The borrowed animal skeleton and animations (tools/assets/rig_beast.py) stretched
## and twisted the legs. Built like LizardGait (same bone names, its baking), but the legs swing fore and aft under the body.
## Walk: lateral sequence (left hind, left fore, right hind, right fore a quarter apart); a leg swings forward while its knee folds and the
## hoof lifts, then plants and pushes back; the back bobs twice a cycle, the head nods with the steps. Run: a bound (fore pair and hind
## pair together, half a cycle apart), longer strides, the spine flexes. Idle: breathing, the head turns and dips to graze, tail flicks.
## Attack: the head drops, the antlers come forward in a short charge-thrust. Hit: the body jerks aside. Death: the legs fold, the head
## sinks to the ground (the corpse is lowered to the floor by Enemy._ground_corpse).

const WALK_T := 1.0
const RUN_T := 0.55
const IDLE_T := 4.0
const ATTACK_T := 0.8
const HIT_T := 0.35
const DEATH_T := 1.3
const WALK_PHASE := {"LB": 0.0, "LF": 0.25, "RB": 0.5, "RF": 0.75}
const RUN_PHASE := {"LF": 0.0, "RF": 0.08, "LB": 0.5, "RB": 0.58}


static func build(sk: Skeleton3D, sk_path: String) -> AnimationLibrary:
	var rig := _rig(sk)
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", LizardGait._bake(sk, sk_path, rig, IDLE_T, 40, _pose_idle, true))
	lib.add_animation("walk", LizardGait._bake(sk, sk_path, rig, WALK_T, 20, func(t: float, r: Dictionary) -> Dictionary: return _pose_step(t, r, WALK_T, WALK_PHASE, 1.0), true))
	lib.add_animation("run", LizardGait._bake(sk, sk_path, rig, RUN_T, 14, func(t: float, r: Dictionary) -> Dictionary: return _pose_step(t, r, RUN_T, RUN_PHASE, 1.5), true))
	lib.add_animation("attack", LizardGait._bake(sk, sk_path, rig, ATTACK_T, 24, _pose_attack, false))
	lib.add_animation("hit", LizardGait._bake(sk, sk_path, rig, HIT_T, 8, _pose_hit, false))
	lib.add_animation("death", LizardGait._bake(sk, sk_path, rig, DEATH_T, 26, _pose_death, false))
	return lib


## LizardGait's frame (F forward, UP, PITCH = F x UP: a turn by +a about it swings a downward leg bone forward and lifts a forward bone).
static func _rig(sk: Skeleton3D) -> Dictionary:
	var r := LizardGait._rig(sk)
	r["SIDE"] = (r["F"] as Vector3).cross(Vector3.UP).normalized()   # a turn about F by +a rolls the body toward -SIDE
	return r


static func _legs(r: Dictionary) -> Array:
	var out: Array = []
	for key in ["LF", "RF", "LB", "RB"]:
		if (r["idx"] as Dictionary).has(key + "_Upper"):
			out.append(key)
	return out


## One leg in its stride: ph 0..0.6 stance (the hoof on the ground moves back under the body), 0.6..1 swing (lifted, carried forward).
static func _leg(p: Dictionary, r: Dictionary, key: String, ph: float, amp: float) -> void:
	var PITCH: Vector3 = r["PITCH"]
	var swing := 0.0
	var fold := 0.0
	if ph < 0.6:
		swing = lerpf(1.0, -1.0, ph / 0.6)
	else:
		var s := (ph - 0.6) / 0.4
		swing = lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, s))
		fold = sin(PI * s)
	var front := key[1] == "F"
	var reach := deg_to_rad(18.0 if front else 15.0) * amp
	LizardGait._add(p, key + "_Upper", PITCH, reach * swing + deg_to_rad(10.0) * fold * (1.0 if front else -0.4))
	# the knee folds while the leg is carried (fore: the lower leg tucks back; hind: the hock lifts the cannon back and up)
	LizardGait._add(p, key + "_Lower", PITCH, -deg_to_rad(42.0 if front else 30.0) * fold * minf(amp, 1.3))
	LizardGait._add(p, key + "_Foot", PITCH, deg_to_rad(28.0) * fold)


static func _pose_step(t: float, r: Dictionary, period: float, phases: Dictionary, amp: float) -> Dictionary:
	var p := {}
	var ph0 := t / period
	for key: String in _legs(r):
		_leg(p, r, key, fposmod(ph0 + float(phases[key]), 1.0), amp)
	var PITCH: Vector3 = r["PITCH"]
	var UP: Vector3 = r["UP"]
	var bob := sin(TAU * ph0 * 2.0)
	if amp > 1.2:   # bound: the spine flexes and extends once a cycle
		var flex := sin(TAU * ph0)
		LizardGait._add(p, "Spine1", PITCH, deg_to_rad(5.0) * flex)
		LizardGait._add(p, "Spine2", PITCH, -deg_to_rad(5.0) * flex)
		LizardGait._add(p, "Neck", PITCH, deg_to_rad(8.0) * flex - deg_to_rad(10.0))   # neck stretched forward at speed
	else:
		LizardGait._add(p, "Spine2", PITCH, deg_to_rad(1.5) * bob)
		LizardGait._add(p, "Neck", PITCH, deg_to_rad(4.0) * bob)
	LizardGait._add(p, "Head", PITCH, -deg_to_rad(3.0) * bob)
	LizardGait._add(p, "Neck", UP, deg_to_rad(2.0) * sin(TAU * ph0))
	var k := 0
	for tn in r["tails"]:
		LizardGait._add(p, tn, PITCH, deg_to_rad(6.0) * amp * sin(TAU * ph0 * 2.0 - 0.7 * float(k + 1)))
		k += 1
	return p


static func _pose_idle(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var w := TAU * t / IDLE_T
	var PITCH: Vector3 = r["PITCH"]
	LizardGait._add(p, "Spine1", PITCH, deg_to_rad(1.0) * sin(2.0 * w))   # breathing
	LizardGait._add(p, "Spine2", PITCH, deg_to_rad(1.0) * sin(2.0 * w))
	# looks about, and once a cycle dips to graze (about 1.1..2.3 s)
	var graze := smoothstep(0.25, 0.35, t / IDLE_T) * (1.0 - smoothstep(0.5, 0.6, t / IDLE_T))
	LizardGait._add(p, "Neck", r["UP"], deg_to_rad(12.0) * sin(w) * (1.0 - graze))
	LizardGait._add(p, "Neck", PITCH, -deg_to_rad(55.0) * graze)
	LizardGait._add(p, "Head", PITCH, -deg_to_rad(28.0) * graze + deg_to_rad(3.0) * sin(w + 1.0))
	var flick := maxf(0.0, sin(w * 3.0)) ** 6
	var k := 0
	for tn in r["tails"]:
		LizardGait._add(p, tn, PITCH, deg_to_rad(18.0) * flick * (1.0 if k < 2 else 0.5))
		k += 1
	return p


## Wind-up (0..0.3 s): the head drops and the weight goes back onto the haunches; thrust (0.3..0.42 s, strike_at 0.35): the antlers drive
## forward and up; then back to standing.
static func _pose_attack(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var low := 0.0
	var thrust := 0.0
	if t < 0.3:
		low = smoothstep(0.0, 0.3, t)
	elif t < 0.42:
		low = 1.0
		thrust = smoothstep(0.3, 0.42, t)
	else:
		var b := 1.0 - smoothstep(0.42, ATTACK_T, t)
		low = b
		thrust = b
	var PITCH: Vector3 = r["PITCH"]
	LizardGait._add(p, "Neck", PITCH, -deg_to_rad(42.0) * low + deg_to_rad(18.0) * thrust)
	LizardGait._add(p, "Head", PITCH, -deg_to_rad(18.0) * low + deg_to_rad(10.0) * thrust)
	LizardGait._add(p, "Spine1", PITCH, deg_to_rad(4.0) * low)
	for key: String in _legs(r):
		var front: bool = key[1] == "F"
		if front:   # fore legs brace forward, then push
			LizardGait._add(p, key + "_Upper", PITCH, deg_to_rad(14.0) * low - deg_to_rad(18.0) * thrust)
		else:       # hind legs bend under the weight, then extend
			LizardGait._add(p, key + "_Upper", PITCH, deg_to_rad(10.0) * low - deg_to_rad(12.0) * thrust)
			LizardGait._add(p, key + "_Lower", PITCH, -deg_to_rad(16.0) * low + deg_to_rad(16.0) * thrust)
	return p


static func _pose_hit(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var k := sin(PI * clampf(t / HIT_T, 0.0, 1.0))
	LizardGait._add(p, "Spine1", r["UP"], deg_to_rad(8.0) * k)
	LizardGait._add(p, "Spine2", r["UP"], deg_to_rad(8.0) * k)
	LizardGait._add(p, "Neck", r["PITCH"], deg_to_rad(12.0) * k)
	LizardGait._add(p, "Neck", r["UP"], -deg_to_rad(10.0) * k)
	return p


static func _pose_death(t: float, r: Dictionary) -> Dictionary:
	var p := {}
	var c := smoothstep(0.0, 0.75, t)
	var tw := sin(clampf((t - 0.85) / 0.35, 0.0, 1.0) * PI)
	var PITCH: Vector3 = r["PITCH"]
	for key: String in _legs(r):
		var front: bool = key[1] == "F"
		# fore legs fold under the chest (knees forward and down), hind legs fold under the belly
		LizardGait._add(p, key + "_Upper", PITCH, (-deg_to_rad(35.0) if front else deg_to_rad(40.0)) * c)
		LizardGait._add(p, key + "_Lower", PITCH, (deg_to_rad(90.0) if front else -deg_to_rad(95.0)) * c)
		LizardGait._add(p, key + "_Foot", PITCH, (deg_to_rad(30.0) if front else -deg_to_rad(20.0)) * c)
	LizardGait._add(p, "Neck", PITCH, -deg_to_rad(45.0) * c)
	LizardGait._add(p, "Neck", r["UP"], deg_to_rad(25.0) * c)
	LizardGait._add(p, "Head", PITCH, -deg_to_rad(15.0) * c)
	var k := 0
	for tn in r["tails"]:
		LizardGait._add(p, tn, PITCH, -deg_to_rad(10.0) * c + deg_to_rad(12.0) * tw)
		k += 1
	return p
