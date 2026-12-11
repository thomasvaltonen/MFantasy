class_name TribeWatch
extends Node
## Yhden heimopesän valvonta maailmassa: syöttää tapahtumat muistiin (TribeMind), tarkistaa näkyvätkö ruumiit, pitää vartiokierrokset käynnissä
## (myös rauhan aikana, joten saaliin ääreen ei jäädä rauhassa) ja näyttää sekä kuuluttaa epäilyn.

var region: Region
var gid := ""
var mind: TribeMind
var rooms: Array = []        ## kammioiden keskipisteet; ensimmäinen on sisin (johtaja)
var members: Dictionary = {} ## id -> Enemy
var leader: Enemy

var _t := 0.0
var _patrol_t := 8.0
var _next_room := 1
var _carriers: Dictionary = {}   ## Enemy -> ruumiin id (viestinviejät)
var _said := TribeMind.Phase.CALM
var reaction := "patrols"       ## "ring" | "patrols" | "fortify" | "hunt"
var _noise_cd := 0.0
var weakness: Array = []          ## johtajan heikkoudet yksin: "unguarded_sleep" | "forages" | "distracted"
var recovery := "recruit"         ## "recruit" | "seek" | "move"
var roster: Dictionary = {}       ## id -> {"species", "role"}: kenet voidaan korvata
var weak_since := -1.0            ## pelitunti, jolloin johtaja jäi yksin (-1 = ei yksin)
var home := 0                     ## sisimmän kammion indeksi (muutto vaihtaa)
var _weak_t := 0.0
var _awake_t := 0.0
var squads: TribeSquads          ## scouts, then squads, then a watcher (world/tribe_squads.gd)


func setup(p_region: Region, p_gid: String, p_notice: String, p_rooms: Array) -> void:
	add_to_group("tribe_watches")
	region = p_region
	squads = TribeSquads.new(self)
	gid = p_gid
	rooms = p_rooms
	var now := _now()
	mind = TribeMind.new(DataDB.tribes["mind"], p_notice, now)
	var saved: Dictionary = _store().get(gid, {})
	if not saved.is_empty():
		mind.restore(saved)
		mind.check_missing(now)   # poissa ollessa kaatuneet on huomattu
		mind.tick(now)
		var extra: Dictionary = saved.get("watch", {})
		weak_since = float(extra.get("weak_since", -1.0))
		home = clampi(int(extra.get("home", 0)), 0, maxi(rooms.size() - 1, 0))
	_save()


func add_member(id: String, e: Enemy) -> void:
	members[id] = e
	roster[id] = {"species": e.monster_id, "role": str(e.get_meta("tribe_role", "inner"))}
	e.set_meta("tribe_member", id)
	e.tribe_watch = self
	if str(e.get_meta("tribe_role", "")) == "inner" and (leader == null or e.has_meta("tribe_leader")):
		leader = e


func set_leader(e: Enemy) -> void:
	leader = e
	e.tribe_watch = self


func _now() -> float:
	return GameState.world.game_hours if GameState.world != null else 0.0


func _store() -> Dictionary:
	var st: Dictionary = GameState.world.region(region.id)
	if not st.has("tribes"):
		st["tribes"] = {}
	return st["tribes"]


func _save() -> void:
	if GameState.world != null:
		var d := mind.serialize()
		d["watch"] = {"weak_since": weak_since, "home": home}
		_store()[gid] = d


func _living() -> Array:
	return members.values().filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead)


## Kivenä nukkuvat vartijat heräävät, kun jotain tapahtuu vieressä (tai koko pesä on valpas).
const STATUE_HEARS_M := 12.0


func _wake_statues(from: Vector3, reach: float) -> void:
	for o in _living():
		var w := o as Enemy
		if w.dormant and w.has_meta("statue") and (is_inf(reach) or w.global_position.distance_to(from) < reach):
			w.wake()


## Kansalainen kaatui. Jos joku pesäläinen näki tekijän, tekijä on paljastunut; muuten pesä tietää vain mitä myöhemmin löytää.
func member_died(e: Enemy) -> void:
	var id := str(e.get_meta("tribe_member", ""))
	if id == "":
		return
	var heavy := str(e.cfg.get("size_class", "")) in ["large", "giant"]
	var pos := e.global_position
	squads.lost(e)
	mind.member_died(id, pos, _now(), heavy)
	_carriers.erase(e)
	_wake_statues(pos, STATUE_HEARS_M)
	if not e.dies_silently and e.killed_by_player:
		for o in _living():
			var w := o as Enemy
			if w != e and w.saw_player_recently() and w.global_position.distance_to(pos) < float(mind.cfg["witness_m"]):
				mind.culprit_seen(pos, _now())
				break
	_react()


func _physics_process(delta: float) -> void:
	_t += delta
	_patrol_t -= delta
	if _t < 0.7:
		return
	_t = 0.0
	mind.tick(_now())
	_noise_cd = maxf(0.0, _noise_cd - 0.7)
	_look_for_bodies()
	_deliver_news()
	squads.tick(0.7)
	if _patrol_t <= 0.0:
		_patrol_t = float(mind.cfg["patrol_alert_s"] if mind.is_wary() else mind.cfg["patrol_s"])
		if reaction == "patrols" and mind.is_wary():
			_patrol_t *= 0.5
		_send_patrol()
		if reaction == "hunt" and mind.phase == TribeMind.Phase.ALARM:
			_hunt()
	if mind.is_wary():
		for o in _living():
			(o as Enemy).sleeping = false   # valppaana ei nukuta
		_wake_statues(Vector3.ZERO, INF)   # eikä seisota kivenä
	_react()
	_tick_weak(0.7)
	_save()


# --- Heikko hetki ja toipuminen ------------------------------------------------------------

func alone() -> bool:
	return leader != null and is_instance_valid(leader) and not leader.is_dead and _living().filter(func(e: Variant) -> bool: return e != leader).is_empty()


## Yksin jäänyt johtaja elää toisin (ja siihen avautuu tilaisuus); jos se saa olla yksin liian kauan, pesä toipuu.
func _tick_weak(delta: float) -> void:
	if not alone():
		if weak_since >= 0.0:
			weak_since = -1.0
			if leader != null and is_instance_valid(leader):
				leader.weak_sight = 1.0
		return
	if weak_since < 0.0:
		weak_since = _now()
		_weak_t = 0.0
	if _now() - weak_since >= float(mind.cfg["recover_hours"]):
		recover()
		return
	leader.weak_sight = float(mind.cfg["distracted_sight"]) if "distracted" in weakness else 1.0
	if leader.provoked or leader.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.SPECIAL, Enemy.S.SEARCH]:
		return
	_weak_t -= delta
	_awake_t -= delta
	if _weak_t > 0.0:
		return
	_weak_t = float(mind.cfg["weak_cycle_s"])
	if "forages" in weakness and rooms.size() > 1 and _awake_t <= 0.0:
		# hakee ruokansa itse: käy ulommassa kammiossa ja palaa
		_awake_t = _weak_t * 1.5
		leader.sleeping = false
		var out: Vector3 = rooms[(home + 1 + GameState.rng.randi() % (rooms.size() - 1)) % rooms.size()]
		if leader.giant != null:
			leader.giant.investigate(out)
		else:
			leader.patrol = [out, rooms[home]]
	elif "forages" in weakness and rooms.size() <= 1 and _awake_t <= 0.0:
		_awake_t = _weak_t * 1.5
		var away: Vector3 = (rooms[0] as Vector3) + Vector3(9, 0, 0).rotated(Vector3.UP, GameState.rng.randf() * TAU)
		if leader.giant != null:
			leader.giant.investigate(away)
		else:
			leader.patrol = [away, rooms[0]]
	elif "unguarded_sleep" in weakness:
		if leader.giant != null:
			leader.giant.doze(_weak_t)
		else:
			leader.sleeping = true
			leader.patrol = []


## Uutta väkeä: johtaja kerää sen paikalleen, hakee sen muualta tai muuttaa toiseen kammioon. Ei koskaan pelaajan nähden.
func recover() -> bool:
	var player := region.player
	if player != null and player.global_position.distance_to(leader.global_position) < float(mind.cfg["recover_unseen_m"]):
		return false
	var dead_ids: Array = roster.keys().filter(func(id: String) -> bool:
		return members.get(id) != leader and (not is_instance_valid(members.get(id)) or (members.get(id) as Enemy).is_dead))
	if dead_ids.is_empty():
		return false
	if recovery == "move" and rooms.size() > 1:
		home = (home + 1) % rooms.size()
		var to: Vector3 = rooms[home]
		if player == null or player.global_position.distance_to(to) >= float(mind.cfg["recover_unseen_m"]):
			leader.global_position = to + Vector3(0, 0.2, 0)
			leader.relocate(to)
	var count := mini(dead_ids.size(), int(mind.cfg["recover_count"]) + (0 if recovery != "recruit" else 1))
	var at: Vector3 = leader.global_position
	var st: Dictionary = GameState.world.region(region.id)
	var dead_list: Array = st.get("sentinels_dead", [])
	for i in count:
		var id: String = dead_ids[i]
		var p := region.floor_near(at.x + cos(i * 2.2) * 3.0, at.z + sin(i * 2.2) * 3.0, at.y + 2.0)
		if p.y == -INF or absf(p.y - at.y) > 3.0:
			p = at
		var e := region.spawn_tribe_member(gid, id, str(roster[id]["species"]), str(roster[id]["role"]), p)
		add_member(id, e)
		dead_list.erase(id)
		mind.dead.erase(id)
	st["sentinels_dead"] = dead_list
	weak_since = -1.0
	leader.weak_sight = 1.0
	leader.sleeping = false
	return true


## Ruumiin näkee se, joka kulkee tarpeeksi läheltä ja näkee sinne. Piiloon raahattua ei löydä.
func _look_for_bodies() -> void:
	var unknown := mind.unknown_bodies()
	if unknown.is_empty():
		return
	var space := region.get_world_3d().direct_space_state
	var reach := float(mind.cfg["body_sight_m"])
	for id in unknown:
		var body: Variant = members.get(id)
		if body == null or not is_instance_valid(body):
			continue
		var at := (body as Enemy).global_position + Vector3(0, 0.4, 0)
		for o in _living():
			var w := o as Enemy
			if w.dormant or w.sleeping or _carriers.has(w) or w.global_position.distance_to(at) > reach:
				continue
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(w.global_position + Vector3(0, w.body_height * 0.7, 0), at, 1)).is_empty():
				continue
			w.tribe_call(at)
			if mind.notice == "messenger" and w != leader and leader != null and is_instance_valid(leader) and not leader.is_dead:
				_carriers[w] = id   # löytäjä vie viestin: sen voi vielä pysäyttää
				w.patrol = [leader.global_position]
				w.patrol_urgent = true
			else:
				mind.body_found(id, at, _now())
			break


func _deliver_news() -> void:
	for w in _carriers.keys():
		if not is_instance_valid(w) or (w as Enemy).is_dead:
			_carriers.erase(w)
			continue
		var e := w as Enemy
		if leader == null or not is_instance_valid(leader) or leader.is_dead:
			_carriers.erase(w)
		elif e.global_position.distance_to(leader.global_position) < float(mind.cfg["deliver_m"]):
			var id: String = _carriers[w]
			_carriers.erase(w)
			mind.body_found(id, TribeMind._v(mind.dead[id]["pos"]), _now())
			leader.tribe_call(leader.global_position)
		elif e.patrol.is_empty() and e.state == Enemy.S.IDLE:
			e.patrol = [leader.global_position]


## Vartiokierros: valveilla oleva kansalainen (valppaana kaksi yhdessä) kiertää kammiot; epäilyttävä paikka tarkistetaan ensin.
func _send_patrol() -> void:
	if rooms.size() < 1:
		return
	var free: Array = _living().filter(func(e: Variant) -> bool:
		var w := e as Enemy
		return w != leader and not w.is_giant and not w.dormant and not _carriers.has(w) and w.patrol.is_empty() and w.post == Vector3.INF and w.state in [Enemy.S.IDLE, Enemy.S.WANDER])
	if free.is_empty():
		return
	free.shuffle()
	if squads.squads_out() and mind.spot != Vector3.INF:
		# it has learnt: no more scouts alone, a squad goes (two from different sides when the den is fully roused)
		if squads.dispatch(free, mind.spot, 2 if mind.phase == TribeMind.Phase.ALARM else 1):
			return
	var path: Array = []
	if mind.is_wary() and mind.spot != Vector3.INF:
		path.append(mind.spot)
	for i in mini(3, rooms.size()):
		path.append(rooms[(_next_room + i) % rooms.size()])
	_next_room = (_next_room + 1) % rooms.size()
	var count := 2 if mind.is_wary() else 1   # valppaana pareittain
	if reaction == "patrols" and mind.phase == TribeMind.Phase.ALARM:
		count = 4
	for i in mini(count, free.size()):
		var w := free[i] as Enemy
		w.sleeping = false
		w.patrol = path.duplicate()


## Pesän oma reaktio valppauden mukaan: hälytyksessä täytenä, valppaassa jälkitilassa puolikkaana, rauhassa puretaan.
func apply_reaction() -> void:
	for o in _living():
		(o as Enemy).post = Vector3.INF
	if not mind.is_wary() or mind.phase == TribeMind.Phase.SUSPECT or leader == null or not is_instance_valid(leader) or leader.is_dead:
		return
	var free: Array = _living().filter(func(e: Variant) -> bool:
		var w := e as Enemy
		return w != leader and not w.is_giant and not w.dormant and not w.is_wanderer)
	var full := mind.phase == TribeMind.Phase.ALARM
	var center := leader.global_position
	var inner: Vector3 = rooms[home] if home < rooms.size() else center
	match reaction:
		"ring":
			var n := free.size() if full else int(ceil(free.size() * 0.5))
			var r := maxf(3.5, leader.body_radius + 2.5)
			for i in n:
				var a := TAU * float(i) / float(maxi(n, 1))
				_post(free[i], center + Vector3(cos(a), 0, sin(a)) * r, center)
		"fortify":
			var k := 0
			for w in free:
				var role := str((w as Enemy).get_meta("tribe_role", ""))
				if role == "young":
					_post(w, inner + Vector3(cos(k * 1.3), 0, sin(k * 1.3)) * 1.8, inner + Vector3(cos(k * 1.3), 0, sin(k * 1.3)) * 6.0)
				elif rooms.size() > 1 and (full or k % 2 == 0):
					var out: Vector3 = rooms[1 + k % (rooms.size() - 1)]
					var at: Vector3 = inner.lerp(out, 0.4)   # kapein kohta sisimmän ja ulomman kammion välillä
					_post(w, at + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 1.2, out)
				k += 1


## Vartiopaikka: lattialle samalle tasolle, katse annettuun suuntaan.
func _post(w: Enemy, at: Vector3, look: Vector3) -> void:
	var f := region.floor_near(at.x, at.z, at.y + 2.0)
	if f.y == -INF or absf(f.y - at.y) > 3.0:
		return
	w.post = f
	w.post_look = look
	w.sleeping = false


## Johtaja lähtee itse jäljittämään saattajan kanssa.
func _hunt() -> void:
	if leader == null or not is_instance_valid(leader) or leader.is_dead or mind.spot == Vector3.INF:
		return
	var path: Array = [mind.spot]
	for i in 3:
		var a := GameState.rng.randf() * TAU
		var at := mind.spot + Vector3(cos(a), 0, sin(a)) * 7.0
		var f := region.floor_near(at.x, at.z, mind.spot.y + 2.0)
		if f.y != -INF and absf(f.y - mind.spot.y) < 3.0:
			path.append(f)
	if leader.giant != null:
		if not leader.provoked and leader.state != Enemy.S.CHASE:
			leader.giant.investigate(path[GameState.rng.randi() % path.size()])
	elif leader.patrol.is_empty() and leader.state in [Enemy.S.IDLE, Enemy.S.WANDER]:
		leader.patrol = path.duplicate()
	var escorts := 0
	for o in _living():
		var w := o as Enemy
		if w != leader and not w.is_giant and not w.dormant and w.state in [Enemy.S.IDLE, Enemy.S.WANDER] and escorts < 2:
			w.patrol = path.duplicate()
			escorts += 1


## Kolahdus vetää valppaassa pesässä partion (kaksi lähintä, myös vartiopaikalta): muualle jää aukko. Palauttaa, hoitiko valvonta äänen.
func heard(pos: Vector3, who: Enemy) -> bool:
	if not mind.is_wary():
		return false
	if _noise_cd > 0.0:
		return true   # partio on jo matkalla: muut pysyvät paikoillaan
	var near: Array = _living().filter(func(e: Variant) -> bool:
		var w := e as Enemy
		return w != leader and not w.is_giant and not w.dormant and w.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH] and w.global_position.distance_to(pos) < float(mind.cfg["noise_reach_m"]))
	if near.is_empty():
		return false
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(pos) < b.global_position.distance_to(pos))
	_noise_cd = float(mind.cfg["noise_cooldown_s"])
	for i in mini(2, near.size()):
		var w := near[i] as Enemy
		w.post = Vector3.INF
		w.tribe_search(pos)
	(near[0] as Enemy).tribe_call(pos)
	get_tree().create_timer(_noise_cd + 6.0, false).timeout.connect(apply_reaction)   # partio palaa paikoilleen
	return true


## Something disturbed the den (a trip web, a clutch): alertness rises by amount; the reaction follows in the next tick.
func stir(pos: Vector3, amount: float) -> void:
	mind.stir(pos, amount, _now())


## The queen's shriek runs through the brood: the allied dens (same `alliance`) rise as one, and their searchers come to the same spot.
func _answer_allies() -> void:
	var said := false
	for w in squads.allies():
		var o := w as TribeWatch
		if o == self or o.mind.phase == TribeMind.Phase.ALARM:
			continue
		o.mind.culprit_seen(mind.spot, _now())
		said = true
	if said and region.player != null and region.player.global_position.distance_to(mind.spot) < 90.0:
		Events.message.emit("[The queen's shriek runs through the brood]", "warn")
		Sfx.play_at("roar", mind.spot, -2.0, 0.4, 0.6)


## Vaiheen vaihtuminen näkyy ja kuuluu.
func _react() -> void:
	if mind.phase == _said:
		return
	var up := mind.phase > _said and mind.phase != TribeMind.Phase.WARY
	_said = mind.phase
	apply_reaction()
	if not up:
		return
	_patrol_t = 0.5
	var party: Array = []
	for o in _living():
		(o as Enemy).sleeping = false
		if mind.phase == TribeMind.Phase.ALARM and mind.spot != Vector3.INF and reaction in ["patrols", "hunt"] and (o as Enemy).post == Vector3.INF:
			party.append(o)
	# Only the nearest members go (the rest stay home), and they walk all the way to the spot, so the search is visible.
	var spot := mind.spot
	party.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(spot) < b.global_position.distance_to(spot))
	for i in mini(party.size(), int(mind.cfg.get("search_party", 6))):
		(party[i] as Enemy).tribe_search(spot)
	if mind.phase == TribeMind.Phase.ALARM and mind.spot != Vector3.INF and reaction == "fortify":
		_answer_allies()
	if leader != null and is_instance_valid(leader) and not leader.is_dead:
		leader.tribe_call(mind.spot if mind.spot != Vector3.INF else leader.global_position)
		if leader.giant != null and not leader.provoked and mind.phase == TribeMind.Phase.ALARM and mind.spot != Vector3.INF:
			leader.giant.investigate(mind.spot)
	if region.player != null and mind.spot != Vector3.INF and region.player.global_position.distance_to(mind.spot) < 60.0:
		Events.message.emit("[The den has noticed something is wrong]" if mind.phase == TribeMind.Phase.SUSPECT else "[The den is roused. They are searching]", "warn")
