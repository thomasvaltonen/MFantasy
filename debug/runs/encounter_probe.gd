extends Node
## Encounter census, one fight per run (docs/plans/ecology/suunnitelma_ekosysteemi.md): load the region, put the player at a spot, let one creature notice it and
## fight back like the profile in balance.json encounter.probe (stands still, swings at the nearest creature in reach). Every creature that joins
## is recorded with the moment it reached the player, through every real path (its group, its nest's response, combat noise, alarms, leaders,
## rising dead), so the roster is the actual encounter, not one creature or one nest on its own. The roster is then judged for every profile
## in balance.json encounter.profiles (core/encounter.gd).
## Use: godot --headless --fixed-fps 60 --path . debug/runs/encounter_probe.tscn -- <region> list|<anchor id> [seed] [open|sneak]
## sneak: the pick-off chain. The player starts unseen behind the target, crouched, and opens with a sneak strike (heavy attack x sneak_attack_mult,
## the probe profile). A target that survives turns it into a fight. A kill is followed by slipping away (GETAWAY_M from the body, away from the
## others) and watching: if anyone comes after the player, the fight starts there with whoever comes; if they only search, the player waits for
## the place to calm down and sneaks on the nearest unaware creature by the body. So the result shows how many fall one by one before a fight
## (`picked`) and the fight that is left, which is what is judged.
## Prints one line "ANCHORS [...]" (list) or "ENCOUNTER {...}" (one fight). tools/reports/encounter_census.js runs them all.

const CHASE_STATES := [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER, Enemy.S.STAGGER, Enemy.S.HUNT, Enemy.S.ADV, Enemy.S.SPECIAL]
const ATTACK_STATES := [Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER]

var _player: Player
var _world: Node
var _cfg: Dictionary
var _form := "goblin_weak"
var _level := 15
var _t := 0.0
var _swing_t := 0.0
var _clear_t := -1.0
var _rec: Dictionary = {}       # instance id -> {species, kind, chase, at, until, dist0, died}
var _damage := 0.0              # damage after the profile's defense (no dodging: the probe stands still)
var _die_at := -1.0
var _peak := 0
var _attack_hist: Dictionary = {}   # attackers at once -> seconds
var _anchor: Dictionary = {}
var _route_m := 999.0
var _sight := 12.0
var _species := ""
var _hit := 0.0
var _max_hp := 0.0
var _rng := RandomNumberGenerator.new()
var _running := false
var _swings := 0
var _landed := 0
var _sneak := false
var _picked: Array = []         # sneak kills before any fight started: [{species, kind, t}]
var _clock := 0.0               # seconds since the first strike (pick-off chain)

const PICK_MAX := 8
const GETAWAY_M := 10.0
const GETAWAY_S := 8.0
const SETTLE_S := 30.0
const NEXT_R := 16.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var region_id: String = args[0] if args.size() > 0 else "r1"
	var anchor_id: String = args[1] if args.size() > 1 else "list"
	var seed_v := int(args[2]) if args.size() > 2 else 1
	_sneak = args.size() > 3 and args[3] == "sneak"
	_cfg = DataDB.balance["encounter"]["probe"]
	_form = str(_cfg["form"])
	_level = int(_cfg["level"])
	_rng.seed = seed_v
	Intro.prologue_enabled = false
	Instinct.enabled = false
	GameState.new_world(seed_v)
	GameState.intro_pending = false
	GameState.autosave_enabled = false
	# Keep entry guards unaware while the probe loads and positions the player.
	GameState.ghost_mode = true
	if region_id != "r1":
		GameState.world.current_region = region_id
	_world = load("res://world/world.tscn").instantiate()
	add_child(_world)
	while _world.get("region") == null:
		await get_tree().physics_frame
	var reg: Region = _world.region
	if not Events.enemy_died.is_connected(reg._on_enemy_died):
		await reg.build_finished
	for _i in 30:
		await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player")
	_player.immortal = true
	_player.run.progression.level = _level
	var me := Matchup.fighter(_form, _level)
	_hit = float(me["hit"])
	_max_hp = float(me["hp"])
	var anchors := _anchors(reg)
	if anchor_id == "list":
		print("ANCHORS ", JSON.stringify(anchors.map(func(a: Dictionary) -> String: return str(a["id"]))))
		get_tree().quit()
		return
	for a in anchors:
		if str(a["id"]) == anchor_id:
			_anchor = a
	if _anchor.is_empty():
		print("ENCOUNTER ", JSON.stringify({"anchor": anchor_id, "error": "no such anchor"}))
		get_tree().quit()
		return
	var target: Enemy = _anchor["target"]
	var at: Vector3 = _anchor["at"]
	_species = target.monster_id
	_sight = float(DataDB.monsters[_species].get("sight_range", 12.0))
	_route_m = snappedf(_route_distance(reg, target), 0.1)
	if _anchor.has("move_to"):
		target.global_position = (_anchor["move_to"] as Vector3) + Vector3(0, 0.3, 0)
		target.velocity = Vector3.ZERO
	var nav := reg.get_world_3d().navigation_map
	Events.took_damage.connect(_on_hurt)
	if _sneak:
		if not target.is_unaware():
			print("ENCOUNTER ", JSON.stringify({"anchor": anchor_id, "error": "target already aware"}))
			get_tree().quit()
			return
		GameState.ghost_mode = false
		_pick_off(target, nav)
		return
	at = NavigationServer3D.map_get_closest_point(nav, at)
	_player.global_position = at + Vector3(0, 0.5, 0)
	_player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	GameState.ghost_mode = false
	target.sleeping = false
	target.dormant = false
	target._find_player()
	target._notice()
	_running = true


## How close the creature (where it stands, its nest and its patrol route) comes to the walk from the arrival point to any way out of the area.
## Under `sight` metres the fight is forced on a player who just walks through; the walk is the navigation path, so other ways around are not counted.
func _route_distance(reg: Region, target: Enemy) -> float:
	var map := reg.get_world_3d().navigation_map
	var start := NavigationServer3D.map_get_closest_point(map, reg.spawn_point())
	var walk: Array[Vector3] = []
	for t in reg.def.get("transitions", []):
		var p: Array = t["pos"]
		var goal := NavigationServer3D.map_get_closest_point(map, Vector3(float(p[0]), 10.0, float(p[1])))
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		for i in path.size() - 1:
			var n := int(ceil(path[i].distance_to(path[i + 1])))
			for k in n:
				walk.append(path[i].lerp(path[i + 1], float(k) / n))
	var spots: Array[Vector3] = [target.global_position]
	for w in reg.def.get("wanderers", []):
		if str(w["id"]) == target.wander_id:
			var prev := target.global_position
			for q in w.get("route", []):
				var next := reg.floor_at(float(q[0]), float(q[1]))
				if next.y == -INF:
					continue
				for k in 10:
					spots.append(prev.lerp(next, float(k + 1) / 10.0))
				prev = next
	var best := INF
	for s in spots:
		for q in walk:
			if absf(q.y - s.y) < 6.0:
				best = minf(best, Vector2(q.x - s.x, q.z - s.z).length())
	return best if best < INF else 999.0


## Spots to fight at: every wanderer and sentinel where it stands, and every nest from its outer edge (one outer resident notices) and from its core.
func _anchors(reg: Region) -> Array:
	var out: Array = []
	var enemies: Array = get_tree().get_nodes_in_group("enemies").filter(func(o: Node) -> bool: return o is Enemy and not (o as Enemy).is_dead)
	for o in enemies:
		var e := o as Enemy
		if e.has_meta("tribe_of"):
			continue   # heimon jäsenet: kammiokohtaiset ankkurit alla
		if e.is_wanderer and e.wander_id != "":
			out.append({"id": "w:" + e.wander_id, "target": e, "at": _beside(e.global_position, e.global_position + Vector3(3, 0, 0))})
		elif e.has_meta("sentinel_id") and e.nest_id == "":
			out.append({"id": "s:" + str(e.get_meta("sentinel_id")), "target": e, "at": _beside(e.global_position, e.global_position + Vector3(4, 0, 0))})
	for n in get_tree().get_nodes_in_group("nests"):
		var nest := n as Nest
		if nest == null or nest.is_destroyed or nest.abandoned:
			continue
		var res: Array = enemies.filter(func(o: Node) -> bool: return (o as Enemy).nest_id == nest.nest_id)
		if res.is_empty():
			continue
		var c := nest.global_position
		var outer: Enemy = null
		for o in res:
			var e := o as Enemy
			if e.is_guard or e.is_leader:
				continue
			if outer == null or Vector2(e.global_position.x - c.x, e.global_position.z - c.z).length() > Vector2(outer.global_position.x - c.x, outer.global_position.z - c.z).length():
				outer = e
		if outer == null:
			outer = res[0]
		var away := Vector3(outer.global_position.x - c.x, 0, outer.global_position.z - c.z)
		away = away.normalized() if away.length() > 0.5 else Vector3(1, 0, 0)
		out.append({"id": "n:%s:outer" % nest.nest_id, "target": outer, "at": _beside(outer.global_position, outer.global_position + away * 5.0)})
		var ndef: Dictionary = {}
		for nd in reg.def.get("nests", []):
			if str(nd["id"]) == nest.nest_id:
				ndef = nd
		var rt: Array = ndef.get("route", [])
		if not rt.is_empty() and outer != null:
			# a resident met out on its foraging route, away from home (the nest's outer population)
			var rp := reg.floor_at(float(rt[0][0]), float(rt[0][1]))
			if rp.y != -INF:
				out.append({"id": "n:%s:route" % nest.nest_id, "target": outer, "move_to": rp, "at": _beside(rp, rp + Vector3(3, 0, 0))})
		var near: Enemy = res[0]
		for o in res:
			if (o as Enemy).global_position.distance_to(c) < near.global_position.distance_to(c):
				near = o
		out.append({"id": "n:%s:core" % nest.nest_id, "target": near, "at": c + Vector3(1.5, 0, 1.5)})
	# tribe chambers: a fight at each chamber, started by the member standing furthest out (the tribe's outer population)
	var rooms := {}
	for o in enemies:
		var e := o as Enemy
		if e.has_meta("tribe_of"):
			var key := "t:%s:%s" % [str(e.get_meta("tribe_of")), _space_of(reg, e.global_position)]
			rooms[key] = rooms.get(key, []) + [e]
	for key in rooms:
		var ms: Array = rooms[key]
		var c := Vector3.ZERO
		for m in ms:
			c += (m as Enemy).global_position
		c /= float(ms.size())
		var far: Enemy = ms[0]
		for m in ms:
			if (m as Enemy).global_position.distance_to(c) > far.global_position.distance_to(c):
				far = m
		var away := far.global_position - c
		away.y = 0.0
		away = away.normalized() if away.length() > 0.5 else Vector3(1, 0, 0)
		out.append({"id": key, "target": far, "at": _beside(far.global_position, far.global_position + away * 4.0)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	return out


## The region space whose hall centre is nearest (tribe chambers are halls).
func _space_of(reg: Region, p: Vector3) -> String:
	var best := ""
	var bd := INF
	var spaces: Dictionary = reg.def.get("spaces", {})
	for k in spaces:
		var h: Array = spaces[k]["hall"]
		var d := Vector3(float(h[0]), float(h[1]), float(h[2])).distance_to(p)
		if d < bd:
			bd = d
			best = str(k)
	return best


## A spot near `want` on the floor the creature stands on (falls back to the creature's own spot).
func _beside(origin: Vector3, want: Vector3) -> Vector3:
	var nav := (_world.region as Region).get_world_3d().navigation_map
	var p := NavigationServer3D.map_get_closest_point(nav, want)
	if absf(p.y - origin.y) > 2.5 or p.distance_to(origin) > 8.0:
		return NavigationServer3D.map_get_closest_point(nav, origin + Vector3(1.5, 0, 0))
	return p


var _hits: Array = []


## The pick-off chain (sneak mode, see the top of the file).
func _pick_off(target: Enemy, nav: RID) -> void:
	var opener := float(Matchup.fighter(_form, _level)["opener"])
	for _i in PICK_MAX:
		_player._sneak_toggle = true
		_player.sneaking = true
		var at := NavigationServer3D.map_get_closest_point(nav, target.global_position - target.forward() * 1.6)   # behind it, in reach of the heavy attack
		_player.global_position = at + Vector3(0, 0.5, 0)
		_player.velocity = Vector3.ZERO
		var rec := {"species": target.monster_id, "kind": _kind(target), "chase": 0.0, "at": 0.0, "until": -1.0, "dist0": 1.6,
			"died": -1.0, "strikes": 0, "near_s": 0.0, "hp": target.max_hp, "last": -1, "opened": true, "who": _who(target)}
		target.take_hit(opener, _player.global_position, 0.0, true, true, false, _player)
		if not target.is_dead:
			_rec[target.get_instance_id()] = rec   # it survived the opener: the fight starts on it
			_swing_t = float(DataDB.balance["player"]["heavy"]["recovery"])
			_running = true
			return
		var body := target.global_position
		_picked.append({"species": target.monster_id, "kind": _kind(target), "t": snappedf(_clock, 0.1)})
		_player._sneak_toggle = true
		_player.sneaking = true
		var away := NavigationServer3D.map_get_closest_point(nav, body + _away_dir(body, at) * GETAWAY_M)
		_player.global_position = away + Vector3(0, 0.5, 0)
		if await _watch(GETAWAY_S, Vector3.INF) or await _watch(SETTLE_S, body):
			_running = true   # someone came after the player: the fight starts with whoever comes
			return
		var gid := target.group_id
		var nid := target.nest_id
		target = _next_target(body, gid, nid)
		var waited := 0
		while target == null and waited < 3 and _kin_left(gid, nid):
			waited += 1   # the rest of its group or nest is busy (hunting, searching further away): wait for it, still hidden
			if await _watch(10.0, Vector3.INF):
				_running = true
				return
			target = _next_target(body, gid, nid)
		if target == null and OS.has_environment("PROBE_TRACE"):
			for o in get_tree().get_nodes_in_group("enemies"):
				var e := o as Enemy
				if e != null and not e.is_dead and (e.group_id == gid or e.global_position.distance_to(body) < 30.0):
					print("TRACE ", e.monster_id, " group=", e.group_id, " state=", e.state, " d=", snappedf(e.global_position.distance_to(body), 0.1), " sleeping=", e.sleeping)
		if target == null:
			break
	_finish()


## Waits up to `secs` with the player crouched and still. True when a creature comes after the player (not one chasing another creature).
## With `calm_at` set, stops early once nothing within 25 m of it is searching or fighting any more.
func _watch(secs: float, calm_at: Vector3) -> bool:
	var w := 0.0
	while w < secs:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		w += dt
		_clock += dt
		_player.velocity = Vector3.ZERO
		_player.run.progression.level = _level
		var busy := false
		for o in get_tree().get_nodes_in_group("enemies"):
			var e := o as Enemy
			if e == null or e.is_dead:
				continue
			if e._prey != null and is_instance_valid(e._prey):
				continue
			if e.state in CHASE_STATES and e.global_position.distance_to(_player.global_position) < 60.0:
				return true
			if calm_at != Vector3.INF and not e.is_unaware() and not e.sleeping and e.global_position.distance_to(calm_at) < 25.0:
				busy = true
		if calm_at != Vector3.INF and not busy and w > 3.0:
			return false
	return false


func _kin_left(group: String, nest: String) -> bool:
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and not e.is_dead and ((group != "" and e.group_id == group) or (nest != "" and e.nest_id == nest)):
			return true
	return false


## Away from the creatures still standing by the body (else back the way the player came).
func _away_dir(body: Vector3, came_from: Vector3) -> Vector3:
	var sum := Vector3.ZERO
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and not e.is_dead and e.global_position.distance_to(body) < NEXT_R:
			sum += e.global_position - body
	var d := -sum if sum.length() > 0.1 else came_from - body
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


## The next one to sneak on: the nearest unaware one of the same group or nest (it may have walked on), else the nearest unaware creature by
## the body. A group member that is not unaware (searching, alarmed) is waited for in _watch, so here it ends the chain only if it never calms.
func _next_target(body: Vector3, group: String, nest: String) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e.is_dead or e.is_giant or not e.is_unaware():
			continue
		var d := Vector2(e.global_position.x - body.x, e.global_position.z - body.z).length()
		var same := (group != "" and e.group_id == group) or (nest != "" and e.nest_id == nest)
		if not same and (d > NEXT_R or absf(e.global_position.y - body.y) > 4.0):
			continue
		var score := d - (1000.0 if same else 0.0)
		if score < bd:
			bd = score
			best = e
	return best


func _on_hurt(type: String, amount: float) -> void:
	_damage += _player.expected_damage(amount)
	if _hits.size() < 40:
		_hits.append([snappedf(_t, 0.01), type, snappedf(amount, 0.1), snappedf(_player.expected_damage(amount), 0.1)])
	if _die_at < 0.0 and _damage >= _max_hp:
		_die_at = _t


func _physics_process(delta: float) -> void:
	if not _running:
		return
	_t += delta
	_player.run.progression.level = _level   # kills give experience: the profile stays the same
	_player.velocity = Vector3.ZERO
	var pp := _player.global_position
	var attacking := 0
	var fighting := 0
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null:
			continue
		var k := e.get_instance_id()
		var r: Dictionary = _rec.get(k, {})
		if e.is_dead:
			if not r.is_empty() and float(r["died"]) < 0.0:
				r["died"] = _t
			continue
		var d := e.global_position.distance_to(pp)
		if e._prey != null and is_instance_valid(e._prey):
			continue   # jahtaa toista olentoa (ryhmittymien sota, saalis), ei pelaajaa
		if e.state in CHASE_STATES and d < 60.0:
			if r.is_empty():
				r = {"species": e.monster_id, "kind": _kind(e), "chase": _t, "at": -1.0, "until": -1.0, "dist0": d, "died": -1.0, "strikes": 0, "near_s": 0.0, "hp": e.max_hp, "last": -1, "who": _who(e)}
				_rec[k] = r
			fighting += 1
		if r.is_empty():
			continue
		if float(r["at"]) < 0.0 and ((e.state == Enemy.S.TELEGRAPH and d < float(_cfg["attack_m"]) + 8.0) or (e.state in CHASE_STATES and d < float(_cfg["reach_m"]) + 0.5)):
			r["at"] = _t
		if float(r["at"]) >= 0.0 and float(r["until"]) < 0.0 and e.state == Enemy.S.FLEE:
			r["until"] = _t
		if e.state in ATTACK_STATES and d < float(_cfg["attack_m"]) + 8.0:
			attacking += 1
		if float(r["at"]) >= 0.0 and float(r["until"]) < 0.0:
			r["near_s"] = float(r["near_s"]) + delta   # time in the fight: strikes / near_s is its real attack rhythm
		if e.state == Enemy.S.STRIKE and int(r["last"]) != Enemy.S.STRIKE:
			r["strikes"] = int(r["strikes"]) + 1
		r["last"] = e.state
	_peak = maxi(_peak, attacking)
	_attack_hist[attacking] = float(_attack_hist.get(attacking, 0.0)) + delta
	if _t >= _swing_t:
		_swing_t = _t + float(DataDB.balance["matchup"]["player_swing_s"])
		var tgt := _nearest_foe(pp)
		if tgt != null:
			_swings += 1
			if _rng.randf() < float(DataDB.balance["matchup"]["player_hit_chance"]):
				_landed += 1
				tgt.take_hit(_hit, pp, 0.0, false, false, false, _player)
	if fighting == 0 and not _rec.is_empty():
		if _clear_t < 0.0:
			_clear_t = _t
		elif _t - _clear_t > float(_cfg["after_clear_s"]):
			_finish()
	else:
		_clear_t = -1.0
	if _t >= float(_cfg["secs"]):
		_finish()


## The same creature has the same name in every run of one seed (it shows up in several spots' rosters).
func _who(e: Enemy) -> String:
	if e.wander_id != "":
		return "w:" + e.wander_id
	if e.has_meta("sentinel_id"):
		return "s:" + str(e.get_meta("sentinel_id"))
	return "%s:%d,%d" % [e.monster_id, roundi(e._home.x), roundi(e._home.z)]


func _kind(e: Enemy) -> String:
	if e.is_leader:
		return "leader"
	if e.is_guard:
		return "guard"
	if e.nest_id != "":
		return "resident"
	if e.has_meta("sentinel_id"):
		return "sentinel"
	if e.has_meta("tribe_leader"):
		return "tribe_leader"
	if e.has_meta("tribe_of"):
		return "tribe"
	if e.is_wanderer:
		return "wanderer"
	return "other"


func _nearest_foe(pp: Vector3) -> Enemy:
	var best: Enemy = null
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e.is_dead or not _rec.has(e.get_instance_id()):
			continue
		var d := e.global_position.distance_to(pp)
		if d <= float(_cfg["reach_m"]) and (best == null or d < best.global_position.distance_to(pp)):
			best = e
	return best


func _finish() -> void:
	_running = false
	var roster: Array = []
	var joined: Array = []
	for k in _rec:
		var r: Dictionary = _rec[k]
		joined.append(r)
		if float(r["at"]) >= 0.0:
			var cyc := float(r["near_s"]) / float(r["strikes"]) if int(r["strikes"]) >= 2 else 0.0
			roster.append({"species": r["species"], "who": r["who"], "at": r["at"], "until": r["until"] if float(r["until"]) >= 0.0 else INF, "cycle": cyc,
				"opened": bool(r.get("opened", false))})
	var judged := {}
	for p in DataDB.balance["encounter"]["profiles"]:
		var ev := Encounter.evaluate(str(p[0]), int(p[1]), roster)
		judged["%s %d" % [p[0], p[1]]] = {"class": ev["class"], "win": snappedf(ev["win"], 0.01), "hp_left": snappedf(ev["hp_left"], 0.01)}
	var hist := {}
	for n in _attack_hist:
		hist[str(n)] = snappedf(float(_attack_hist[n]), 0.1)
	print("ENCOUNTER ", JSON.stringify({"anchor": _anchor["id"], "route_m": _route_m, "sight": _sight, "species": _species, "sneak": _sneak, "picked": _picked, "joined": joined.size(), "engaged": roster.size(), "roster": joined,
		"measured": {"secs": snappedf(_t, 0.1), "damage_share": snappedf(_damage / _max_hp, 0.01), "would_die_s": snappedf(_die_at, 0.1),
			"peak_attacking": _peak, "attacking_s": hist, "max_hp": _max_hp, "player_hit": _hit, "swings": _swings, "landed": _landed, "hits": _hits}, "judged": judged}))
	get_tree().quit()

