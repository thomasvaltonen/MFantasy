class_name SpiderGait
extends RefCounted
## Proseduraaliset animaatiot kahdeksanjalkaisille Meshy-hämähäkeille (luurankot vaihtelevat): jalat tunnistetaan luurangosta (haarautumaton ketju
## maahan päättyen), ja kävely (vuorottelevat jalkaparit), lepo, isku (etujalat nousevat ja iskevät) ja osuma rakennetaan kiertoraidoiksi.
## Kuolema (7.12.2026): jalat nykivät hetken ja käpertyvät vartalon alle; ruumis lasketaan lattiaan (Enemy._ground_corpse).

const WALK_T := 0.8
const ATTACK_T := 0.667
const DEATH_T := 1.2


## Jalat: [{chain: [luuindeksit juuresta kärkeen], dir: Vector3 (vaakasuunta ulos), side: -1/1, fwd: z}] järjestettynä edestä taakse.
static func detect_legs(sk: Skeleton3D) -> Array:
	var n := sk.get_bone_count()
	var kids: Array = []
	for i in n:
		kids.append([])
	for i in n:
		var p := sk.get_bone_parent(i)
		if p >= 0:
			kids[p].append(i)
	var max_y := 0.0
	for i in n:
		max_y = maxf(max_y, sk.get_bone_global_rest(i).origin.y)
	var legs: Array = []
	for leaf in n:
		if not kids[leaf].is_empty():
			continue
		var tip := sk.get_bone_global_rest(leaf).origin
		if tip.y > 0.45 * max_y:
			continue   # leuat, vatsa ym. eivät ulotu maahan
		var chain: Array = [leaf]
		var cur := leaf
		while sk.get_bone_parent(cur) >= 0 and kids[sk.get_bone_parent(cur)].size() == 1:
			cur = sk.get_bone_parent(cur)
			chain.push_front(cur)
		if chain.size() < 3:
			continue
		var root := sk.get_bone_global_rest(chain[0]).origin
		var d := Vector3(tip.x - root.x, 0.0, tip.z - root.z)
		if d.length() < 0.15:
			continue
		legs.append({"chain": chain, "dir": d.normalized(), "side": 1 if tip.x >= root.x else -1, "fwd": root.z})
	legs.sort_custom(func(a, b) -> bool: return a["fwd"] > b["fwd"])
	return legs


static func _gr(sk: Skeleton3D, bone: int) -> Quaternion:
	return sk.get_bone_global_rest(bone).basis.orthonormalized().get_rotation_quaternion()


## Jalan paikalliset kiertymät, kun maailmassa tehdään kierrot [swing (Y-akselin ympäri), lift (vaakasuuntaa vastaan kohtisuoran akselin ympäri)] ketjun luille.
static func _leg_locals(sk: Skeleton3D, leg: Dictionary, swing: float, lift: Array) -> Array:
	var chain: Array = leg["chain"]
	var axis: Vector3 = Vector3.UP.cross(leg["dir"]).normalized()
	var out: Array = []
	var cum := Quaternion.IDENTITY
	var prev_global_rest := _gr(sk, sk.get_bone_parent(chain[0])) if sk.get_bone_parent(chain[0]) >= 0 else Quaternion.IDENTITY
	var prev_cum := Quaternion.IDENTITY
	for k in chain.size():
		var b: int = chain[k]
		var r := Quaternion(axis, -lift[mini(k, lift.size() - 1)])
		if k == 0:
			r = Quaternion(Vector3.UP, swing) * r
		cum = r * cum
		# uusi globaali = cum * lepo_global; paikallinen = (prev_cum * prev_lepo)^-1 * cum * lepo
		var g_rest := _gr(sk, b)
		var local := (prev_cum * prev_global_rest).inverse() * (cum * g_rest)
		out.append(local)
		prev_global_rest = g_rest
		prev_cum = cum
	return out


static func _track(a: Animation, sk_path: String, sk: Skeleton3D, bone: int) -> int:
	var t := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(t, NodePath(sk_path + ":" + sk.get_bone_name(bone)))
	return t


static func build(sk: Skeleton3D, sk_path: String) -> AnimationLibrary:
	var legs := detect_legs(sk)
	var lib := AnimationLibrary.new()
	lib.add_animation("walk", _walk(sk, sk_path, legs))
	lib.add_animation("idle", _idle(sk, sk_path, legs))
	lib.add_animation("attack", _attack(sk, sk_path, legs))
	lib.add_animation("hit", _hit(sk, sk_path, legs))
	lib.add_animation("death", _bake(sk, sk_path, legs, DEATH_T, 24, _pose_death, false))
	return lib


## Jalkojen asennot ajanhetkellä: fn(leg_index, leg) -> [swing, lift-taulukko]; kirjoittaa raidat.
static func _bake(sk: Skeleton3D, sk_path: String, legs: Array, length: float, steps: int, pose: Callable, loop: bool) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for li in legs.size():
		for b in legs[li]["chain"]:
			tracks[b] = _track(a, sk_path, sk, b)
	for s in steps + 1:
		var t := length * float(s) / float(steps)
		for li in legs.size():
			var p: Array = pose.call(t, li, legs[li])
			var locals := _leg_locals(sk, legs[li], float(p[0]), p[1])
			var chain: Array = legs[li]["chain"]
			for k in chain.size():
				a.rotation_track_insert_key(tracks[chain[k]], t, locals[k])
	return a


static func _phase(li: int, leg: Dictionary) -> float:
	return 0.5 * float((li / 2 + (0 if leg["side"] > 0 else 1)) % 2)


static func _walk(sk: Skeleton3D, sk_path: String, legs: Array) -> Animation:
	return _bake(sk, sk_path, legs, WALK_T, 16, _pose_walk, true)


static func _pose_walk(t: float, li: int, leg: Dictionary) -> Array:
	var ph := fposmod(t / WALK_T + _phase(li, leg), 1.0)
	var swing := deg_to_rad(16.0) * cos(TAU * ph)
	var up := maxf(0.0, sin(TAU * ph))
	return [swing, [deg_to_rad(18.0) * up, deg_to_rad(26.0) * up, deg_to_rad(8.0) * up]]


static func _idle(sk: Skeleton3D, sk_path: String, legs: Array) -> Animation:
	return _bake(sk, sk_path, legs, 3.0, 12, _pose_idle, true)


static func _pose_idle(t: float, li: int, _leg: Dictionary) -> Array:
	var ph := t / 3.0 + 0.13 * float(li)
	return [deg_to_rad(1.5) * sin(TAU * ph), [deg_to_rad(2.0) * (0.5 + 0.5 * sin(TAU * ph)), 0.0]]


## Etujalat (kaksi etumaisinta) nousevat (0..0.3 s) ja iskevät (0.3..0.45 s); muut jalat painuvat hieman.
static func _attack(sk: Skeleton3D, sk_path: String, legs: Array) -> Animation:
	return _bake(sk, sk_path, legs, ATTACK_T, 20, _pose_attack, false)


static func _pose_attack(t: float, li: int, _leg: Dictionary) -> Array:
	var k := 0.0   # nousu 0..1, iskussa negatiivinen
	if t < 0.3:
		k = smoothstep(0.0, 0.3, t)
	elif t < 0.45:
		k = 1.0 - smoothstep(0.3, 0.45, t) * 1.25
	else:
		k = -0.25 * (1.0 - smoothstep(0.45, ATTACK_T, t))
	if li < 2:
		return [deg_to_rad(22.0) * (1.0 if t >= 0.3 else k), [deg_to_rad(60.0) * k, deg_to_rad(50.0) * k, deg_to_rad(10.0) * k]]
	return [0.0, [deg_to_rad(-6.0) * clampf(k, 0.0, 1.0), 0.0]]


static func _hit(sk: Skeleton3D, sk_path: String, legs: Array) -> Animation:
	return _bake(sk, sk_path, legs, 0.35, 8, _pose_hit, false)


static func _pose_hit(t: float, li: int, _leg: Dictionary) -> Array:
	var k := sin(PI * clampf(t / 0.35, 0.0, 1.0))
	return [deg_to_rad(-6.0) * k * (1.0 if li % 2 == 0 else -1.0), [deg_to_rad(24.0) * k, deg_to_rad(20.0) * k]]


## Kuolema: ensin lyhyt nykiminen (vuorotellen eri jaloissa, 0..0.35 s), sitten jalat käpertyvät sisään vartalon alle (lift kasautuu ketjussa:
## positiivinen kierto nostaa ulospäin osoittavaa luuta ja kääntää alaspäin osoittavaa kohti vartaloa) ja jäävät siihen.
static func _pose_death(t: float, li: int, leg: Dictionary) -> Array:
	# knees rise a little, then the rest of the leg folds inward under the body (the curl is shared over the remaining bones:
	# the lift array's last value repeats for every further bone, so a fixed per-bone angle would whip long legs over the back)
	var tw := sin(t * 38.0 + float(li) * 1.7) * maxf(0.0, 1.0 - t / 0.35)
	var c := smoothstep(0.15, 1.0, t)
	var n: int = maxi((leg["chain"] as Array).size() - 1, 1)
	var lift: Array = [deg_to_rad(30.0) * c + deg_to_rad(10.0) * tw]
	for k in n:
		lift.append(-deg_to_rad(205.0) / float(n) * c)
	return [deg_to_rad(7.0) * tw, lift]
