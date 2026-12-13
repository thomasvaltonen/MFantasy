class_name HuntingChances
extends Node
## Openings the world makes on its own (data/survival.json "chances"; user request 12.12.2026, after the den scouts):
## each one hands the player a lone or weakened creature, and turns dangerous if the player is greedy or slow.
##  carrion: meat left lying draws eaters one at a time; a heap of it draws something big.
##  errand:  a den sends one of its own out alone (bones, silk, crystal); if it does not come back, more come out.
##  moment:  a creature leaves its group in a weak moment (moult, shed, settle, gorge, fit) and is helpless; then it calls the others.

var region: Node              ## Region (null in tests)
var cfg: Dictionary = {}
var rng := RandomNumberGenerator.new()

var _clock := 0.0
var _t := 0.0

var _bodies: Dictionary = {}   # id -> first seen (clock)
var _carrion_next := 0.0
var _told_carrion := false
var _big_called_at := -1000.0

var gather_phase := ""         ## "", "out", "work", "back", "missing"
var gather_stage := 0          ## 0 one gatherer, 1 a pair is looking, 2 the barrow has emptied
var _gatherer: Enemy = null
var _party: Array = []
var _spot := Vector3.ZERO
var _home := Vector3.ZERO
var _gather_next := 0.0
var _phase_t := 0.0
var _lost_at := 0.0
var _pulse := 0.0

var moment_phase := ""         ## "", "walk", "open"
var kind: Dictionary = {}      ## the running moment's entry in cfg.moments.kinds
var _weak: Enemy = null
var _moment_next := 0.0
var _moment_t := 0.0
var _nook := Vector3.ZERO


static func spawn(r: Region) -> void:
	var all: Dictionary = DataDB.survival.get("chances", {})
	if r.decor_only or not r.id in (all.get("regions", []) as Array):
		return
	var node := HuntingChances.new()
	node.name = "HuntingChances"
	node.region = r
	r.add_child(node)
	node.setup(all, r.id, GameState.rng.randi())


func setup(all: Dictionary, region_id: String, seed_value: int) -> void:
	cfg = all.duplicate()
	var errand: Dictionary = (all["errand"] as Dictionary).duplicate()
	var area: Dictionary = (errand["areas"] as Dictionary).get(region_id, {})
	errand.merge(area, true)
	cfg["gather"] = errand if not area.is_empty() else {}
	rng.seed = seed_value
	_gather_next = float(errand["first_s"])
	_moment_next = _between((cfg["moments"] as Dictionary)["first_s"])


## A wait in seconds picked from [shortest, longest].
func _between(range_s: Array) -> float:
	return rng.randf_range(float(range_s[0]), float(range_s[1]))


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5 or region == null:
		return
	var step := _t
	_t = 0.0
	var pl: Node3D = (region as Region).player
	if pl == null or not pl.is_inside_tree():
		return
	var enemies: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and e.region_id == (region as Region).id:
			enemies.append(e)
	var bodies: Array = []
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk != null and pk.item_id == "raw_meat" and pk.source != null and is_instance_valid(pk.source) and pk != (pl as Player)._carry:
			bodies.append({"id": pk.get_instance_id(), "pos": pk.global_position})
	tick(step, enemies, bodies, pl.global_position)


func tick(delta: float, enemies: Array, bodies: Array, player_pos: Vector3) -> void:
	_clock += delta
	_tick_carrion(enemies, bodies)
	_tick_gather(delta, enemies, player_pos)
	_tick_moment(delta, enemies, player_pos)


func _free(e: Enemy) -> bool:
	return is_instance_valid(e) and not e.is_dead and not e.is_giant and not e.dormant and not e.ambusher and e.exposed_t <= 0.0 \
		and e != _gatherer and e != _weak \
		and e.state in [Enemy.S.IDLE, Enemy.S.WANDER]


func _say(text: String, kind := "info") -> void:
	Events.message.emit(text, kind)


func _ground(x: float, z: float, hint: float) -> Vector3:
	if region == null:
		return Vector3(x, hint, z)
	return (region as Region).floor_near(x, z, hint + 2.0)


# --- Carrion ------------------------------------------------------------------

func _tick_carrion(enemies: Array, bodies: Array) -> void:
	var c: Dictionary = cfg["carrion"]
	var seen := {}
	var ripe: Array = []
	for b: Dictionary in bodies:
		seen[b["id"]] = float(_bodies.get(b["id"], _clock))
		if _clock - float(seen[b["id"]]) >= float(c["ripe_s"]):
			ripe.append(b["pos"])
	_bodies = seen
	if ripe.is_empty():
		return
	# a heap of meat: the big eater comes, however far
	for at: Vector3 in ripe:
		var heap := ripe.filter(func(o: Vector3) -> bool: return o.distance_to(at) <= float(c["feast_m"])).size()
		if heap >= int(c["feast_bodies"]) and _clock - _big_called_at > 120.0:
			var big := _nearest(enemies, at, float(c["big_call_m"]), func(e: Enemy) -> bool: return e.monster_id in (c["big"] as Array))
			if big != null:
				_send(big, at)
				_big_called_at = _clock
				_say(str(c["msg_big"]), "warn")
				return
	if _clock < _carrion_next:
		return
	var eater := _nearest(enemies, ripe[0], float(c["call_m"]), func(e: Enemy) -> bool:
		var diet: Array = Ecology.species(e.monster_id).get("diet", [])
		return not e.monster_id in (c["big"] as Array) and (diet.has("corpse") or diet.has("raw_meat")))
	if eater == null:
		return
	_carrion_next = _clock + float(c["every_s"])
	_send(eater, ripe[0])
	if not _told_carrion:
		_told_carrion = true
		_say(str(c["msg_first"]))


func _nearest(enemies: Array, at: Vector3, within: float, wanted: Callable) -> Enemy:
	var best: Enemy = null
	var best_d := within
	for e: Enemy in enemies:
		if not _free(e) or not wanted.call(e):
			continue
		var d := e.global_position.distance_to(at)
		if d < best_d and d > 3.0:
			best = e
			best_d = d
	return best


## Walk all the way there and look around (the same trip a den's search makes).
func _send(e: Enemy, at: Vector3) -> void:
	e.tribe_search(at)
	e._search_pos = at


# --- Bone gatherers -----------------------------------------------------------

func _members(enemies: Array) -> Array:
	var nid := str((cfg["gather"] as Dictionary).get("nest", ""))
	# a den that still sleeps may send one out too (it wakes alone); statues and ambushers stay where they are
	return enemies.filter(func(e: Enemy) -> bool: return e.nest_id == nid and not e.is_leader and not e.is_guard and is_instance_valid(e) \
		and not e.is_dead and not e.ambusher and not e.has_meta("statue") and e.exposed_t <= 0.0 and e != _weak and e.state in [Enemy.S.IDLE, Enemy.S.WANDER])


func _wake(e: Enemy) -> void:
	e.dormant = false
	e.sleeping = false


func _tick_gather(delta: float, enemies: Array, player_pos: Vector3) -> void:
	var g: Dictionary = cfg["gather"]
	if g.is_empty():
		return
	_phase_t += delta
	if gather_phase in ["out", "work", "back"] and is_instance_valid(_gatherer) and not _gatherer.is_dead \
			and _flat(_gatherer.global_position, player_pos) > float(g["player_max_m"]) + 12.0:
		_gatherer.post = Vector3.INF   # nobody left to see it (and far creatures stand still): the trip is off
		_gatherer.patrol = []
		_gatherer.busy_t = 0.0
		_gatherer = null
		gather_phase = ""
		_gather_next = _clock + 10.0
		return
	if gather_phase in ["out", "work", "back"] and _phase_t > float(g["walk_max_s"]) * 2.0:
		if is_instance_valid(_gatherer) and not _gatherer.is_dead:
			_gatherer.post = Vector3.INF   # it never made it back (a fight, or lost): the trip is over
			_gatherer.busy_t = 0.0
			_gatherer = null
			gather_phase = ""
			_gather_next = _clock + float(g["every_s"])
			return
	if gather_phase in ["out", "work", "back"]:
		if not is_instance_valid(_gatherer) or _gatherer.is_dead:
			_lose_gatherer()
		elif _gatherer.state not in [Enemy.S.IDLE, Enemy.S.WANDER]:
			_gatherer.post = Vector3.INF   # it has other things to deal with now
			_gatherer.busy_t = 0.0
		elif gather_phase == "out":
			_gatherer.post = _spot
			if _flat(_gatherer.global_position, _spot) < 1.8:
				gather_phase = "work"
				_phase_t = 0.0
				_pulse = 0.0
				if _flat(player_pos, _spot) < float(g["near_m"]):
					_say(str(g["msg_work"]))
			elif _phase_t > float(g["walk_max_s"]):
				_go_home()
		elif gather_phase == "work":
			_gatherer.busy_t = 1.0
			_pulse -= delta
			if _pulse <= 0.0 and region != null:
				_pulse = 2.2
				AbilityFx.burst(region, _gatherer.global_position + _gatherer.forward() * 0.7 + Vector3(0, 0.15, 0), Color(0.82, 0.78, 0.66), 10, 1.6, 0.06)
				Sfx.play_at("step_stone", _gatherer.global_position, -2.0, 0.2, 1.7)
			if _phase_t >= float(g["work_s"]):
				_go_home()
		elif _flat(_gatherer.global_position, _home) < 2.5 or _phase_t > float(g["walk_max_s"]):
			_gatherer.post = Vector3.INF
			_gatherer = null
			gather_phase = ""
			_gather_next = _clock + float(g["every_s"])
		return
	if gather_phase == "missing":
		_tick_missing(g, enemies)
		return
	if _clock < _gather_next:
		return
	var reach := float(g["player_max_m"])
	var free := _members(enemies).filter(func(e: Enemy) -> bool: return _flat(e.global_position, player_pos) <= reach)
	if free.is_empty():
		return
	var e: Enemy = free[rng.randi() % free.size()]
	var at := _spot_from(e, g["walk_m"], 8.0, player_pos)
	if at.y == -INF:
		return
	_gatherer = e
	_spot = at
	_home = e.global_position
	_wake(e)
	e._errand = true
	e.patrol = []
	e.post_look = at + (at - _home)
	e.post = at
	e._t = 0.0
	gather_phase = "out"
	_phase_t = 0.0


func _go_home() -> void:
	gather_phase = "back"
	_phase_t = 0.0
	_gatherer.busy_t = 0.0
	_gatherer.post = Vector3.INF
	_gatherer.patrol = [_home]
	_gatherer._t = 0.0


func _lose_gatherer() -> void:
	_gatherer = null
	gather_phase = "missing"
	gather_stage = 0
	_party = []
	_lost_at = _clock


func _tick_missing(g: Dictionary, enemies: Array) -> void:
	_party = _party.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead)
	if _clock - _lost_at > float(g["calm_s"]):
		gather_phase = ""
		gather_stage = 0
		_gather_next = _clock + float(g["every_s"])
		return
	var sizes: Array = g["party"]
	if gather_stage >= sizes.size() or _clock - _lost_at < float(g["missing_s"]):
		return
	# the next, larger party leaves only after blood: the first when the gatherer is missed, the second when one of the pair falls
	if gather_stage == 1 and _party.size() >= int(sizes[0]):
		return
	var free := _members(enemies)
	if free.is_empty():
		return
	_party = free.slice(0, mini(int(sizes[gather_stage]), free.size()))
	for i in _party.size():
		var e: Enemy = _party[i]
		e.group_id = "bones_%d" % gather_stage   # one notices, all join
		e.group_kind = "pack"
		_wake(e)
		_send(e, _spot + Vector3(cos(i * 2.1), 0.0, sin(i * 2.1)) * 1.5)
	_say(str(g["msg_missing"] if gather_stage == 0 else g["msg_empty"]), "warn")
	Sfx.play_at("roar", (_party[0] as Enemy).global_position, -10.0, 0.3, 0.6)
	gather_stage += 1
	_lost_at = _clock


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Weak moments -------------------------------------------------------------

## A reachable bit of floor some way off from the creature (walk = [min, max] metres); y = -INF when none was found.
func _spot_from(e: Enemy, walk: Array, max_dy: float, player_pos: Vector3) -> Vector3:
	for i in 24:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(float(walk[0]), float(walk[1]))
		var at := _ground(e.global_position.x + cos(ang) * r, e.global_position.z + sin(ang) * r, e.global_position.y)
		if at.y == -INF or absf(at.y - e.global_position.y) > max_dy or at.distance_to(player_pos) < 6.0:
			continue
		if region != null and (region as Region)._reachable_goal(e.global_position, at, e.monster_id).distance_to(at) > 1.5:
			continue
		return at
	return Vector3(0, -INF, 0)


func _kind_of(species: String) -> Dictionary:
	for k: Dictionary in cfg["moments"]["kinds"]:
		if species in (k["species"] as Array):
			return k
	return {}


func _tick_moment(delta: float, enemies: Array, player_pos: Vector3) -> void:
	var m: Dictionary = cfg["moments"]
	_moment_t += delta
	if moment_phase != "":
		if not is_instance_valid(_weak) or _weak.is_dead:
			_end_moment(m)
		elif _flat(_weak.global_position, player_pos) > float(m["max_m"]) + 12.0:
			_weak.exposed_t = 0.0   # left behind: nothing to see
			_weak.patrol = []
			_end_moment(m)
		elif moment_phase == "walk":
			if _weak.state not in [Enemy.S.IDLE, Enemy.S.WANDER]:
				_end_moment(m)
			elif _flat(_weak.global_position, _nook) < 1.5 or _moment_t > float(m["walk_max_s"]):
				moment_phase = "open"
				_weak.post = Vector3.INF
				_weak.patrol = []
				_weak.state = Enemy.S.IDLE
				_weak.exposed_mult = float(m["damage_mult"])
				_weak.exposed_t = float(m["open_s"])
				_say(str(kind["msg_start"]))
				Sfx.play_at("dissolve", _weak.global_position, 4.0, 0.1, 1.6)
				_shell(_weak)
		elif _weak.exposed_t <= 0.0:   # it lived: whole again, angry, and calling
			_weak.hp = _weak.max_hp
			_weak.alarmed()
			for e: Enemy in enemies:
				if e != _weak and is_instance_valid(e) and not e.is_dead and not e.is_giant and e.monster_id in (kind["species"] as Array) \
						and e.global_position.distance_to(_weak.global_position) <= float(m["call_m"]):
					_send(e, _weak.global_position)
			_say(str(kind["msg_hard"]), "warn")
			Sfx.play_at("roar", _weak.global_position, -6.0, 0.3, 1.5)
			_end_moment(m)
		return
	if _clock < _moment_next:
		return
	var near := enemies.filter(func(e: Enemy) -> bool:
		if not _free(e) or _kind_of(e.monster_id).is_empty() or e.hp < e.max_hp:
			return false
		var d := e.global_position.distance_to(player_pos)
		return d >= float(m["min_m"]) and d <= float(m["max_m"]))
	if near.is_empty():
		return
	var e: Enemy = near[rng.randi() % near.size()]
	var at := _spot_from(e, m["walk_m"], 2.0, player_pos)
	if at.y == -INF:
		return
	_weak = e
	kind = _kind_of(e.monster_id)
	_nook = at
	moment_phase = "walk"
	_moment_t = 0.0
	e._errand = true
	e.group_leader = null
	e.patrol = [at]
	e._t = 0.0


func _end_moment(m: Dictionary) -> void:
	_weak = null
	moment_phase = ""
	_moment_next = _clock + _between(m["every_s"])


## A cast shell or a shed plate left on the floor marks the spot (kinds with no colour leave nothing).
func _shell(e: Enemy) -> void:
	var rgb: Array = kind.get("shell", [])
	if region == null or rgb.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(rgb[0], rgb[1], rgb[2]) * 0.55
	mat.albedo_color.a = 1.0
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pile := Node3D.new()
	region.add_child(pile)
	pile.global_position = e.global_position + e.forward() * -e.body_radius
	# broken curved pieces, opaque and too low to stand in the way (not one see-through dome: it read as a stone you walk through)
	for k in 5:
		var mesh := SphereMesh.new()
		mesh.radius = e.body_radius * randf_range(0.2, 0.42)
		mesh.height = mesh.radius * randf_range(0.35, 0.55)
		mesh.is_hemisphere = true
		mesh.radial_segments = randi_range(5, 8)
		mesh.rings = 2
		mesh.material = mat
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		pile.add_child(piece)
		var a := TAU * k / 5.0 + randf_range(-0.4, 0.4)
		piece.position = Vector3(cos(a), 0.0, sin(a)) * e.body_radius * randf_range(0.15, 0.8) + Vector3(0, 0.02, 0)
		piece.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
	get_tree().create_timer(90.0).timeout.connect(pile.queue_free)
