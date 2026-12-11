class_name TribeSquads
extends RefCounted
## Layers of arousal for a den or tribe (data/tribes.json mind.levels, docs/plans/ecology/nest_escalation_2026-12-11.md):
##  1 scouts : one creature at a time goes to look (the old behaviour; easy to pick off alone).
##  2 squads : once the player has killed enough of them while the den is roused, they stop sending singles and go out in squads.
##  3 watcher: with squads out, the queen / a lookout is anxious: if it ever sees the player, even from far away, it shrieks and
##             sends squads from different sides. Every squad has a visible or audible sign of where it comes from.

var watch: TribeWatch
var squads: Array = []            ## [{members: Array[Enemy], at: float, pulse: float}]
var _told := false
var _watch_cd := 0.0
var _flash_t := 0.0
var _seq := 0


func _init(w: TribeWatch) -> void:
	watch = w


static func cfg() -> Dictionary:
	return DataDB.tribes["mind"]["levels"]


func def() -> Dictionary:
	return DataDB.tribes.get("tribes", {}).get(watch.region.id, {}).get(watch.gid, {})


func alliance() -> String:
	return str(def().get("alliance", watch.gid))


func allies() -> Array:
	var out: Array = []
	for n in watch.get_tree().get_nodes_in_group("tribe_watches"):
		var w := n as TribeWatch
		if w != null and w.region == watch.region and w.squads != null and w.squads.alliance() == alliance():
			out.append(w)
	return out


func _state() -> Dictionary:
	var st: Dictionary = GameState.world.region(watch.region.id) if GameState.world != null else {}
	if not st.has("alliances"):
		st["alliances"] = {}
	if not (st["alliances"] as Dictionary).has(alliance()):
		st["alliances"][alliance()] = {"losses": 0, "h": 0.0}
	return st["alliances"][alliance()]


func losses() -> int:
	var s := _state()
	if int(s["losses"]) > 0 and watch._now() - float(s["h"]) > float(cfg()["memory_hours"]):
		s["losses"] = 0
	return int(s["losses"])


func roused() -> bool:
	for w in allies():
		if (w as TribeWatch).mind.is_wary():
			return true
	return false


func squads_out() -> bool:
	return losses() >= int(cfg()["squad_after"]) and roused()


## One of them fell to the player while the den was roused: scouts that do not come back are a lesson.
func lost(e: Enemy) -> void:
	if not e.killed_by_player or e.dies_silently or not roused():
		return
	var s := _state()
	s["losses"] = losses() + 1
	s["h"] = watch._now()
	if int(s["losses"]) == int(cfg()["squad_after"]):
		_say("[The brood has stopped sending scouts alone.]")
		Sfx.play_at("roar", e.global_position, -6.0, 0.4)


func _say(text: String) -> void:
	if watch.region.player != null:
		Events.message.emit(text, "warn")


# --- Squads ---------------------------------------------------------------------

## Instead of one scout: a squad (or, for a "fan" tribe, a front and a flank), from wherever its members are. Returns true when it sent any.
func dispatch(free: Array, spot: Vector3, count := 1) -> bool:
	if free.is_empty() or spot == Vector3.INF:
		return false
	var sent := 0
	var pool := free.duplicate()
	for i in count:
		if pool.is_empty():
			break
		var anchor := pool[GameState.rng.randi() % pool.size()] as Enemy
		pool.erase(anchor)
		pool.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(anchor.global_position) < b.global_position.distance_to(anchor.global_position))
		var team: Array = [anchor]
		while team.size() < int(cfg()["squad_size"]) and not pool.is_empty() and (pool[0] as Enemy).global_position.distance_to(anchor.global_position) < float(cfg()["gather_m"]):
			team.append(pool.pop_front())
		if str(def().get("squad_style", "pack")) == "fan" and team.size() >= 3:
			_send(team.slice(0, 2), [spot], anchor.global_position)
			var away := spot - anchor.global_position
			away.y = 0.0
			var behind := watch.region.floor_near(spot.x + away.normalized().x * float(cfg()["flank_m"]), spot.z + away.normalized().z * float(cfg()["flank_m"]), spot.y + 2.0)
			_send(team.slice(2), [behind if behind.y != -INF else spot, spot], anchor.global_position)
		else:
			_send(team, [spot], anchor.global_position)
		sent += 1
	if sent > 0 and not _told:
		_told = true
		_say("[Squads are coming.]")
	return sent > 0


func _send(team: Array, path: Array, from: Vector3) -> void:
	_seq += 1
	var sid := "sq_%s_%d" % [watch.gid, _seq]
	for m in team:
		var w := m as Enemy
		w.sleeping = false
		w.post = Vector3.INF
		w.group_id = sid   # one notices, all join
		w.group_kind = "pack"
		w.patrol = path.duplicate()
		w.patrol_urgent = true
	squads.append({"members": team, "at": 0.0, "pulse": 0.0, "from": from})
	_point(from)


## Which way the player should look to see it coming (the squad's own spot on the screen edge, an amber wash).
func _point(at: Vector3) -> void:
	var pl := watch.region.player
	if pl != null:
		Fx.incoming.emit(at - pl.global_position)


## "from your left and from behind": the sides the squads come from, as the player's camera sees them.
func _sides(spots: Array) -> String:
	var cam := watch.get_viewport().get_camera_3d()
	var pl := watch.region.player
	if cam == null or pl == null:
		return ""
	var names := {}
	for at in spots:
		var a := HurtEdge.screen_angle(cam.global_transform.basis, (at as Vector3) - pl.global_position)
		names["ahead" if absf(a) < PI * 0.25 else ("behind" if absf(a) > PI * 0.75 else ("the right" if a > 0.0 else "the left"))] = true
	return " and ".join(names.keys().map(func(n: String) -> String: return "from " + n))


# --- Ticking --------------------------------------------------------------------

func tick(delta: float) -> void:
	_watch_cd = maxf(0.0, _watch_cd - delta)
	var out := squads_out()
	if not out:
		_told = _told and not squads.is_empty()
	_squad_signs(delta)
	if out:
		_anxious_watchers(delta)


## Squads on their way make themselves known from a distance: the same amber edge wash and a call from the front one.
func _squad_signs(delta: float) -> void:
	var pl := watch.region.player
	for s in squads:
		var alive: Array = (s["members"] as Array).filter(func(m: Variant) -> bool: return is_instance_valid(m) and not (m as Enemy).is_dead)
		s["members"] = alive
		s["at"] += delta
		if alive.is_empty():
			continue
		var head := alive[0] as Enemy
		var d := head.global_position.distance_to(pl.global_position) if pl != null else INF
		s["pulse"] -= delta
		if head.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH] and d < float(cfg()["sign_m"]) and d > 9.0 and s["pulse"] <= 0.0:
			s["pulse"] = float(cfg()["sign_every_s"])
			_point(head.global_position)
			Sfx.play_at("notice", head.global_position, 0.0, 0.5)
	squads = squads.filter(func(s: Dictionary) -> bool:
		var done: bool = (s["members"] as Array).is_empty() or float(s["at"]) > float(cfg()["squad_life_s"])
		if done:
			for m in s["members"]:
				if is_instance_valid(m):
					(m as Enemy).group_id = ""
		return not done)


## The queen (or a lookout) is anxious while squads are out: it sees you from far, and shrieks.
func _anxious_watchers(delta: float) -> void:
	var spec: Dictionary = def().get("watcher", {})
	var pl := watch.region.player
	if spec.is_empty() or pl == null:
		return
	_flash_t -= delta
	for o in watch._living():
		var w := o as Enemy
		if not _is_watcher(w, spec) or w.dormant:
			continue
		if _flash_t <= 0.0:
			_flash_t = 4.0
			w._flash(Color(1.0, 0.5, 0.2), 0.5)   # restless
		if _watch_cd > 0.0 or w.global_position.distance_to(pl.global_position) > float(spec.get("sight_m", cfg()["watcher_sight_m"])):
			continue
		var eye := w.global_position + Vector3(0, w.body_height * 0.8, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, pl.global_position + Vector3(0, 0.8, 0), 1)
		if not w.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		_spotted(w, pl, spec)
		return


func _is_watcher(w: Enemy, spec: Dictionary) -> bool:
	if spec.get("leader", false):
		return w == watch.leader
	if str(w.get_meta("tribe_role", "")) != str(spec.get("role", "guards")):
		return false
	var sp: Array = spec.get("species", [])
	return sp.is_empty() or sp.has(w.monster_id)


func _spotted(w: Enemy, pl: Node3D, spec: Dictionary) -> void:
	for a in allies():
		(a as TribeWatch).squads._watch_cd = float(cfg()["shriek_cd_s"])
	w.tribe_call(pl.global_position)
	Sfx.play_at("roar", w.global_position, -3.0, 0.9)
	Fx.shake.emit(0.2, 0.5)
	w._flash(Color(1.0, 0.4, 0.15), 0.8, 0.8)
	var spots: Array = []
	for a in allies():
		var tw := a as TribeWatch
		tw.mind.culprit_seen(pl.global_position, tw._now())
		var free: Array = tw._living().filter(func(e: Variant) -> bool:
			var m := e as Enemy
			return m != tw.leader and not m.is_giant and not m.dormant and m.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH])
		var before := tw.squads.squads.size()
		if tw.squads.dispatch(free, pl.global_position, int(cfg()["pincer"])):
			for i in range(before, tw.squads.squads.size()):
				spots.append(tw.squads.squads[i]["from"])
	var where := _sides(spots)
	_say("[%s. Squads are coming%s.]" % [str(spec.get("text", "A shriek rings out")), (" " + where) if where != "" else ""])
