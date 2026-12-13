class_name Pursuit
extends RefCounted
## What a chaser does once it has lost you, reached the edge of its ground, or merely glimpsed you (data/survival.json "pursuit",
## docs/plans/combat/smarter_enemies_2026-12-11.md). Every decision has something the player can see or hear.
##  look  : reached the last place it saw you: stops, looks the way you went and calls.
##  sweep : checks a few places, the first one the way you were heading; companions take different ones.
##  hold  : at the edge of its ground: steps back, faces you and threatens; comes again if you step in.
## Afterwards it stays wary for a while: keeps looking back at where you were and reacts much faster.

const FAN := [0.0, 1.75, -1.75, 3.14, 0.9, -0.9]   # search directions around the player's last heading

var e: Enemy
var mode := ""
var wary_t := 0.0
var last_known := Vector3.INF
var heading := Vector3.ZERO     ## the player's last seen direction of travel
var glimpse := Vector3.INF      ## where something suspicious was seen without being sure
var points: Array = []
var _t := 0.0
var _step_t := 0.0
var _pause := 0.0
var _idx := 0
var _lost := 0.0
var _call_t := 0.0
var _glimpse_gone := 0.0
var _glance_t := 0.0
var _glance_left := 0.0
var _anchor := Vector3.INF      ## the _search_pos this routine owns; anyone else changing it takes over
var muster_t := 0.0             ## >0: waiting for the others before closing in together
var _rush_t := 0.0
var _fallen_at := -999.0        ## when an ally last fell nearby
var _noises: Array = []         ## times of recent stray noises
var _body_t := 0.0
var _rank := 0
var _rank_t := 0.0
var _straight_t := 0.0


static func cfg() -> Dictionary:
	return DataDB.survival["pursuit"]


static func active(region: String) -> bool:
	return (cfg()["regions"] as Array).has(region)


func _init(owner: Enemy) -> void:
	e = owner


## The species' own habit (survival.json pursuit.tactics), "" for none.
func tactic() -> String:
	return str((cfg()["tactics"] as Dictionary).get(e.monster_id, ""))


func tick_time(delta: float) -> void:
	wary_t = maxf(0.0, wary_t - delta)
	if muster_t > 0.0:
		muster_t -= delta
		if muster_t <= 0.0:
			_rush_t = float(cfg()["muster_rush_s"])
			_call()
	_rush_t = maxf(0.0, _rush_t - delta)
	_rank_t -= delta
	# a boneguard readies its charge sooner against someone running straight away
	if tactic() == "run_down" and e.state == Enemy.S.CHASE and e._player_alive():
		var away := e._player.global_position - e.global_position
		var v := e._player.velocity
		var flat := Vector2(v.x, v.z)
		var running := flat.length() > float(DataDB.balance["player"]["walk_speed"]) + 0.5 and flat.normalized().dot(Vector2(away.x, away.z).normalized()) > 0.85
		_straight_t = _straight_t + delta if running else 0.0
		if _straight_t > 1.0 and e._adv_cd > 0.0:
			e._adv_cd = maxf(0.0, e._adv_cd - delta * 2.0)


func wary() -> bool:
	return wary_t > 0.0


func alarm(at: Vector3) -> void:
	wary_t = float(cfg()["wary_s"])
	last_known = at


func saw(p: Player) -> void:
	if p == null or not is_instance_valid(p):
		return
	alarm(p.global_position)
	var v := Vector3(p.velocity.x, 0.0, p.velocity.z)
	if v.length() > 0.5:
		heading = v.normalized()


## Sight of something already being followed: only walls, darkness and distance break it (no temper, territory or start-a-fight rules).
func sees(fov_deg: float) -> bool:
	var p := e._player
	if not e._player_alive() or GameState.ghost_mode or e.calm_t > 0.0 or e.dormant or e.is_friendly_to_player():
		return false
	if p.arrival_safe_t > 0.0 and not e.provoked:
		return false
	if p.is_feigning() and e.can_be_fooled():
		return false
	var to := p.global_position - e.global_position
	to.y = 0.0
	var dist := to.length()
	var reach := float(e.cfg["sight_range"]) * float(cfg()["track_sight_mult"])
	var dcfg: Dictionary = DataDB.balance["world"].get("detection", {})
	if not dcfg.is_empty():
		reach *= maxf(Detection.sight_mult(p.light_level, dcfg), float(dcfg.get("min_sight_frac", 0.0)))
	if p.sneaking:
		reach *= 0.5
		fov_deg = minf(fov_deg, float(cfg()["track_sneak_fov_deg"]))
	if dist > reach:
		return false
	if fov_deg < 360.0 and e.forward().dot(to / maxf(dist, 0.01)) < cos(deg_to_rad(fov_deg * 0.5)):
		return false
	return e._cover_fraction() > 0.0


# --- Chasing together -----------------------------------------------------------

## A second ally falling soon after the first: stop trickling in one by one, gather and come at once.
func ally_fell() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _fallen_at < float(cfg()["muster_window_s"]) and muster_t <= 0.0:
		muster_t = float(cfg()["muster_s"])
		_call()
	else:
		e._voice()
	_fallen_at = now


## Where a chaser that sees you should go: {pos, speed (multiplier), wait}.
func approach(dist: float) -> Dictionary:
	var p := e._player.global_position
	var out := {"pos": p, "speed": 1.0 if _rush_t <= 0.0 else float(cfg()["muster_rush_mult"]), "wait": false}
	if muster_t > 0.0 and dist > 3.5:
		out["wait"] = dist < float(cfg()["muster_dist_m"])
		return out
	if tactic() == "bodyguard" and dist > 3.5:
		var ward := _ward()
		if ward != null:
			var to := p - ward.global_position
			to.y = 0.0
			out["pos"] = ward.global_position + to.normalized() * 1.8
			out["wait"] = e.global_position.distance_to(out["pos"]) < 0.8
			return out
	if dist > 4.0:   # each takes its own line in, so a group spreads out instead of piling up
		var side := _side_rank()
		if side != 0:
			var line := p - e.global_position
			line.y = 0.0
			var across := line.normalized().rotated(Vector3.UP, PI * 0.5)
			var want := p + across * float(side) * minf(float(cfg()["flank_m"]), (dist - 4.0) * 0.6)
			var map := e.nav.get_navigation_map()
			if NavigationServer3D.map_get_iteration_id(map) > 0:
				var on := NavigationServer3D.map_get_closest_point(map, want)
				if Vector2(on.x - want.x, on.z - want.z).length() < 1.0:
					out["pos"] = on
	return out


## 0 = straight in, +1 / -1 = from a side; decided by who else is on the same player.
func _side_rank() -> int:
	if _rank_t <= 0.0:
		_rank_t = 1.0
		_rank = 0
		for o in e.get_tree().get_nodes_in_group("enemies"):
			var other := o as Enemy
			if other != null and other != e and not other.is_dead and other.state == Enemy.S.CHASE and other.get_instance_id() < e.get_instance_id() \
					and other.global_position.distance_to(e.global_position) < 16.0:
				_rank += 1
	return [0, 1, -1][_rank % 3]


## Someone worth standing in front of: a caster, or a badly hurt companion.
func _ward() -> Enemy:
	for o in e.get_tree().get_nodes_in_group("enemies"):
		var other := o as Enemy
		if other == null or other == e or other.is_dead or other.region_id != e.region_id or other.global_position.distance_to(e.global_position) > 9.0:
			continue
		if (cfg()["wards"] as Array).has(other.monster_id) or (other.family() == e.family() and other.state == Enemy.S.CHASE and other.hp < other.max_hp * 0.35):
			return other
	return null


# --- Bodies and noises ----------------------------------------------------------

## A calm creature that comes across a companion you killed: it calls, and those near come to look. Returns true when it sets off.
func find_body(delta: float) -> bool:
	_body_t -= delta
	if _body_t > 0.0:
		return false
	_body_t = 0.5
	for o in e.get_tree().get_nodes_in_group("enemies"):
		var body := o as Enemy
		if body == null or body == e or not body.is_dead or not body.killed_by_player or body.has_meta("found") or body.family() != e.family():
			continue
		var to := body.global_position - e.global_position
		to.y = 0.0
		if to.length() > float(cfg()["body_sight_m"]) or e.forward().dot(to.normalized()) < cos(deg_to_rad(float(e.cfg["fov_deg"]) * 0.5)):
			continue
		var q := PhysicsRayQueryParameters3D.create(e.global_position + Vector3(0, 1.0, 0), body.global_position + Vector3(0, 0.3, 0), 1)
		if not e.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		body.set_meta("found", true)
		alarm(body.global_position)
		_call()
		_summon(body.global_position, float(cfg()["body_call_m"]))
		e.investigate(body.global_position)
		return e.state == Enemy.S.SEARCH
	return false


## Calls its own kind over to look at a place.
func _summon(at: Vector3, radius: float) -> void:
	for o in e.get_tree().get_nodes_in_group("enemies"):
		var other := o as Enemy
		if other != null and other != e and not other.is_dead and other.family() == e.family() and other.region_id == e.region_id \
				and other.global_position.distance_to(e.global_position) < radius and other.state in [Enemy.S.IDLE, Enemy.S.WANDER]:
			other.investigate(at)
			if other._mind() != null:
				other.pursuit.alarm(at)


## Stones from the same side again and again stop fooling it: the third one sends it back along their path, toward the thrower.
func noise_target(at: Vector3) -> Vector3:
	var now := Time.get_ticks_msec() / 1000.0
	_noises = _noises.filter(func(t: float) -> bool: return now - t < float(cfg()["noise_memory_s"]))
	_noises.append(now)
	if _noises.size() < 3 or not e._player_alive():
		return at
	var back := at.lerp(e._player.global_position, 0.75)
	e._voice()
	_face(back, 1.0)
	return back


# --- Starting -----------------------------------------------------------------

func start_look() -> void:
	_stay_wary()
	mode = "look"
	_t = 0.0
	_anchor = e._search_pos
	if heading == Vector3.ZERO:
		heading = e.forward()
	_call()


func start_hold() -> void:
	_stay_wary()
	mode = "hold"
	_t = 0.0
	_lost = 0.0
	e._blocked_t = 0.0
	_anchor = e._search_pos
	_call()


func _stay_wary() -> void:
	alarm(e._search_pos if last_known == Vector3.INF else last_known)


func _call() -> void:
	_call_t = float(cfg()["call_every_s"])
	e._voice()
	e._flash(Color(1.0, 0.75, 0.3), 0.25)
	if tactic() == "stamp" and e._player_alive() and e.global_position.distance_to(e._player.global_position) < 18.0:
		Fx.shake.emit(0.18, 0.35)


# --- Running ------------------------------------------------------------------

## Returns false when something else has redirected the search (a noise, a death), so the ordinary search takes over.
func tick(delta: float) -> bool:
	if e._search_pos != _anchor:
		mode = ""
		return false
	_t += delta
	if mode == "hold":
		_tick_hold(delta)
		return true
	if e._can_notice_player() or (e._disengage_t <= 0.0 and sees(float(e.cfg["fov_deg"]))):
		mode = ""
		e._notice()
		return true
	if mode == "look":
		e._stop(delta)
		_face(e.global_position + heading, delta)
		if _t >= float(cfg()["look_s"]):
			if tactic() == "summon":
				AbilityFx.wave(e.get_parent(), e.global_position + Vector3(0, 0.3, 0), float(cfg()["summon_m"]), 0.9)
				_summon(e._search_pos, float(cfg()["summon_m"]))
			_plan()
	else:
		_tick_sweep(delta)
	return true


func _plan() -> void:
	mode = "sweep"
	_t = 0.0
	_idx = 0
	_step_t = 0.0
	_pause = 0.0
	e._blocked_t = 0.0
	var rank := 0   # companions already searching from the same spot: each takes another direction
	for o in e.get_tree().get_nodes_in_group("enemies"):
		var other := o as Enemy
		if other != e and other != null and not other.is_dead and other.pursuit != null and other.pursuit.mode == "sweep" \
				and other._search_pos.distance_to(e._search_pos) < float(cfg()["shared_spot_m"]):
			rank += 1
	points = []
	var map := e.nav.get_navigation_map()
	var has_map := NavigationServer3D.map_get_iteration_id(map) > 0 and not NavigationServer3D.map_get_regions(map).is_empty()
	var reach := float(cfg()["point_reach_m"])
	var ground := _ground()
	var from := e._search_pos
	for i in FAN.size():
		if points.size() >= int(cfg()["points"]):
			break
		var at := from + heading.rotated(Vector3.UP, FAN[(rank + i) % FAN.size()]) * reach
		if has_map:
			var path := NavigationServer3D.map_get_path(map, e.global_position, NavigationServer3D.map_get_closest_point(map, at), true)
			if path.size() < 2:
				continue
			at = path[path.size() - 1]
			if Vector2(at.x - from.x, at.z - from.z).length() < 2.5:
				continue   # a wall that way: nothing to check
		if ground[1] > 0.0 and at.distance_to(ground[0]) > ground[1]:
			continue   # beyond its own ground
		points.append(at)


func _tick_sweep(delta: float) -> void:
	if _idx >= points.size() or _t >= float(cfg()["sweep_s"]) * e._learn_fx("search_mult"):
		_finish()
		return
	if _pause > 0.0:
		_pause -= delta
		e._stop(delta)
		if tactic() == "listen":
			if _listen():
				return
		else:
			e._facing += delta * 2.2 * (1.0 if _pause > float(cfg()["point_pause_s"]) * 0.5 else -1.0)   # looks one way, then the other
		if _pause <= 0.0:
			e._model.rotation.x = 0.0
			_idx += 1
			_step_t = 0.0
			e._blocked_t = 0.0
		return
	var at: Vector3 = points[_idx]
	_step_t += delta
	if Vector2(at.x - e.global_position.x, at.z - e.global_position.z).length() < 1.2 or e._blocked_t > 0.6 or _step_t > 6.0:
		_pause = float(cfg()["listen_s"] if tactic() == "listen" else cfg()["point_pause_s"])
		if tactic() == "listen":
			e._model.rotation.x = float(cfg()["listen_rear"])   # front legs up: it is feeling for you
			e._voice()
		return
	e._move_to(at, e._chase_speed() * float(cfg()["sweep_speed"]), delta)


## Reared up, a spider feels any step near it, seen or not. Standing still is the answer.
func _listen() -> bool:
	if not e._player_alive() or GameState.ghost_mode or _pause > float(cfg()["listen_s"]) - float(cfg()["listen_grace_s"]):
		return false
	var p := e._player
	var moving := Vector2(p.velocity.x, p.velocity.z).length() > 0.5
	var reach := float(cfg()["listen_m"]) * (0.35 if p.sneaking else 1.0)
	if moving and e.global_position.distance_to(p.global_position) < reach:
		e._model.rotation.x = 0.0
		mode = ""
		e._aggro_t = 1.5
		e._notice()
		return true
	return false


## Centre and radius of the ground this creature will not leave (radius 0 = no limit).
func _ground() -> Array:
	if e.defend_radius > 0.0:
		return [e.defend_center, e.defend_radius]
	var leash := float(Survival.chase_params(e.monster_id, e.presence_reason)["leash"])
	if leash > 0.0 and (e.has_anchor or e.nest_id != "") and not e.is_giant:
		return [e._leash_center(), e._leash_limit(leash)]
	return [Vector3.ZERO, 0.0]


func _tick_hold(delta: float) -> void:
	var p := e._player
	var visible := sees(360.0)
	if visible:
		saw(p)
		_lost = 0.0
	else:
		_lost += delta
	var ground := _ground()
	var center: Vector3 = ground[0]
	var limit: float = ground[1]
	var at_its_face := visible and e.global_position.distance_to(p.global_position) < float(cfg()["hold_strike_m"])
	var near_enough := limit <= 0.0 or e.global_position.distance_to(center) < limit + float(DataDB.survival["chase"]["engaged_extra_m"])
	# the same ground rules as the chase, or the two hand it back and forth every frame
	var pressed := near_enough and (at_its_face or e.engaged_with_player()) \
			and not (e.defend_radius > 0.0 and e._past_defence(float(DataDB.survival["chase"]["engaged_extra_m"])))
	var stepped_in := limit > 0.0 and visible and p.global_position.distance_to(center) < limit - 1.0 and e.global_position.distance_to(center) < limit \
			and (e.is_giant or e._fits_where_player_is())
	if pressed or stepped_in:
		if pressed:
			e._face_off_s = e._now_s()
		mode = ""
		e._notice()   # you stepped back in
		return
	if _t >= float(cfg()["hold_s"]) or _lost >= float(cfg()["hold_lost_s"]):
		_finish()
		return
	if limit > 0.0 and e.global_position.distance_to(center) > maxf(limit - float(cfg()["hold_back_m"]), 1.0) and e._blocked_t <= 0.6:
		e._move_to(center, float(e.cfg["walk_speed"]), delta)
	else:
		e._stop(delta)
	_face(last_known, delta)
	_call_t -= delta
	if _call_t <= 0.0:
		_call()


func _finish() -> void:
	mode = ""
	e.state = Enemy.S.IDLE
	e._t = 2.0
	e._lost_the_player()


func _face(at: Vector3, delta: float) -> void:
	if at == Vector3.INF:
		return
	var to := at - e.global_position
	if Vector2(to.x, to.z).length() > 0.1:
		e._facing = lerp_angle(e._facing, atan2(-to.x, -to.z), minf(1.0, e._turn * delta))


# --- Glimpses and wariness ------------------------------------------------------

## Something was seen but not for long enough: once it is out of sight the creature walks over to check. Returns true when it sets off.
func follow_glimpse(perceived: bool, suspicious: bool, delta: float) -> bool:
	if perceived:
		_glimpse_gone = 0.0
		if suspicious:
			glimpse = e._player.global_position
			alarm(glimpse)
		return false
	if glimpse == Vector3.INF:
		return false
	_glimpse_gone += delta
	if _glimpse_gone < float(cfg()["glimpse_wait_s"]):
		return false
	var at := glimpse
	glimpse = Vector3.INF
	var ground := _ground()
	if (ground[1] > 0.0 and at.distance_to(ground[0]) > ground[1] + 3.0) or e._react() == "flee":
		return false
	e._voice()
	e.investigate(at)
	return e.state == Enemy.S.SEARCH


## An idle but wary creature keeps turning back to where you were. Returns true while it is looking.
func tick_idle(delta: float) -> bool:
	if not wary() or last_known == Vector3.INF or e._is_resting():
		return false
	if _glance_left > 0.0:
		_glance_left -= delta
		_face(last_known, delta)
		return true
	_glance_t -= delta
	if _glance_t <= 0.0:
		var every: Array = cfg()["glance_every_s"]
		_glance_t = GameState.rng.randf_range(float(every[0]), float(every[1]))
		_glance_left = float(cfg()["glance_s"])
		if GameState.rng.randf() < float(cfg()["glance_voice_chance"]):
			e._voice()
	return false
