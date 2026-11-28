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


func setup(p_region: Region, p_gid: String, p_notice: String, p_rooms: Array) -> void:
	region = p_region
	gid = p_gid
	rooms = p_rooms
	var now := _now()
	mind = TribeMind.new(DataDB.tribes["mind"], p_notice, now)
	var saved: Dictionary = _store().get(gid, {})
	if not saved.is_empty():
		mind.restore(saved)
		mind.check_missing(now)   # poissa ollessa kaatuneet on huomattu
		mind.tick(now)
	_save()


func add_member(id: String, e: Enemy) -> void:
	members[id] = e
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
		_store()[gid] = mind.serialize()


func _living() -> Array:
	return members.values().filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead)


## Kansalainen kaatui. Jos joku pesäläinen näki tekijän, tekijä on paljastunut; muuten pesä tietää vain mitä myöhemmin löytää.
func member_died(e: Enemy) -> void:
	var id := str(e.get_meta("tribe_member", ""))
	if id == "":
		return
	var heavy := str(e.cfg.get("size_class", "")) in ["large", "giant"]
	var pos := e.global_position
	mind.member_died(id, pos, _now(), heavy)
	_carriers.erase(e)
	if not e.dies_silently:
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
	_look_for_bodies()
	_deliver_news()
	if _patrol_t <= 0.0:
		_patrol_t = float(mind.cfg["patrol_alert_s"] if mind.is_wary() else mind.cfg["patrol_s"])
		_send_patrol()
	_react()
	_save()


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
		return w != leader and not w.is_giant and not w.dormant and not _carriers.has(w) and w.patrol.is_empty() and w.state in [Enemy.S.IDLE, Enemy.S.WANDER])
	if free.is_empty():
		return
	free.shuffle()
	var path: Array = []
	if mind.is_wary() and mind.spot != Vector3.INF:
		path.append(mind.spot)
	for i in mini(3, rooms.size()):
		path.append(rooms[(_next_room + i) % rooms.size()])
	_next_room = (_next_room + 1) % rooms.size()
	for i in mini(2 if mind.is_wary() else 1, free.size()):
		var w := free[i] as Enemy
		w.sleeping = false
		w.patrol = path.duplicate()


## Vaiheen vaihtuminen näkyy ja kuuluu.
func _react() -> void:
	if mind.phase == _said:
		return
	var up := mind.phase > _said and mind.phase != TribeMind.Phase.WARY
	_said = mind.phase
	if not up:
		return
	_patrol_t = 0.5
	for o in _living():
		(o as Enemy).sleeping = false
		if mind.phase == TribeMind.Phase.ALARM and mind.spot != Vector3.INF:
			(o as Enemy).tribe_search(mind.spot)
	if leader != null and is_instance_valid(leader) and not leader.is_dead:
		leader.tribe_call(mind.spot if mind.spot != Vector3.INF else leader.global_position)
		if leader.giant != null and not leader.provoked and mind.phase == TribeMind.Phase.ALARM and mind.spot != Vector3.INF:
			leader.giant.investigate(mind.spot)
	if region.player != null and mind.spot != Vector3.INF and region.player.global_position.distance_to(mind.spot) < 60.0:
		Events.message.emit("[The den has noticed something is wrong]" if mind.phase == TribeMind.Phase.SUSPECT else "[The den is roused. They are searching]", "warn")
