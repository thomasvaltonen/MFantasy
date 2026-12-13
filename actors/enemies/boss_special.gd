class_name BossSpecial
extends RefCounted
## Ison pomon omat hyökkäykset (monsters.json "specials"). Jokaisella on näkyvä merkki maassa, joka täyttyy ennakkovaroituksen ajan; osuma-alue on
## täsmälleen merkitty alue. Muodot: "circle" (isku ympärille), "cone" (pyyhkäisy eteen), "pounce" (loikka merkittyyn kohtaan, joka lukitaan alussa).

var e: Enemy
var list: Array
var cur: Dictionary = {}
var _cds: Dictionary = {}
var _gap := 3.0            # ensimmäinen erikoisisku ei tule heti
var _t := 0.0
var _at := Vector3.ZERO    # alueen keskipiste (lattialla)
var _dir := Vector3.FORWARD
var _from := Vector3.ZERO
var _zone: AttackZone
var _hit_done := false
var _minions: Array = []    ## what a "brood" special has hatched and is still alive


func _init(p_enemy: Enemy, p_list: Array) -> void:
	e = p_enemy
	list = p_list


func tick_cooldowns(delta: float) -> void:
	_gap = maxf(0.0, _gap - delta)
	for k in _cds.keys():
		_cds[k] = maxf(0.0, float(_cds[k]) - delta)


## Valitsee etäisyyteen sopivan, valmiin hyökkäyksen ja aloittaa sen.
func try_start(dist: float) -> bool:
	if _gap > 0.0:
		return false
	var ready: Array = list.filter(func(a: Dictionary) -> bool:
		return float(_cds.get(a["id"], 0.0)) <= 0.0 and dist >= float(a["range_min"]) and dist <= float(a["range_max"]) and _fits(a))
	if ready.is_empty():
		return false
	start(ready[GameState.rng.randi() % ready.size()])
	return true


## Whether a summoning or rallying special makes sense now: the widow only hatches her brood once hurt (hp_below) and never beyond max_alive,
## the elder only rallies when there is brood that has not yet joined the fight.
func _fits(a: Dictionary) -> bool:
	var shape := str(a["shape"])
	if shape == "brood":
		_minions = _minions.filter(func(m: Variant) -> bool: return m != null and is_instance_valid(m) and not (m as Enemy).is_dead)
		return e.hp / e.max_hp <= float(a.get("hp_below", 1.0)) and _minions.size() < int(a.get("max_alive", 8))
	if shape == "rally":
		return _rally_targets(float(a["call_radius"])).size() >= 2
	return true


func _rally_targets(radius: float) -> Array:
	var out: Array = []
	for o in e.get_tree().get_nodes_in_group("enemies"):
		var en := o as Enemy
		if en == null or en == e or en.is_dead or en.is_giant or en.region_id != e.region_id or en.family() != "spider":
			continue
		if en.global_position.distance_to(e.global_position) > radius:
			continue
		if en.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH] or en.sleeping:
			out.append(en)
	return out


func start(a: Dictionary) -> void:
	cur = a
	_t = 0.0
	_hit_done = false
	var player: Player = e._player
	var to := player.global_position - e.global_position
	to.y = 0.0
	_dir = to.normalized() if to.length() > 0.01 else e.forward()
	e._facing = atan2(-_dir.x, -_dir.z)
	_at = e.global_position
	if str(a["shape"]) == "pounce":
		_at = player.global_position
		_from = e.global_position
	clear()
	if bool(a.get("zone", true)):
		_zone = AttackZone.create(float(a["radius"]), float(a.get("half_angle", PI)))
		e.get_parent().add_child(_zone)
		_zone.top_level = true
		_zone.global_position = _at
		_zone.rotation.y = e._facing
		_zone.drape(float(a.get("half_angle", PI)), float(a["radius"]))
		_zone.set_strength(1.0)
	if str(a["shape"]) == "rally":
		DamageNumber.spawn(e.get_parent(), e._head(), "RALLIES THE BROOD", "heavy")
	elif str(a["shape"]) == "brood":
		DamageNumber.spawn(e.get_parent(), e._head(), "THE BROOD STIRS", "heavy")
	e._set_glow(Color(1.0, 0.25, 0.05), 0.9)
	e._em.play("telegraph", e._em.strike_at() / tele(), 0.1, true)
	if e.is_giant:
		Sfx.play_at("roar", e.global_position, 4.0, 0.4)
	else:
		Sfx.play_at(e.voice_id(), e.global_position, 0.0, 0.4, 0.85)
	Fx.shake.emit(_near(0.12), 0.35)


func tele() -> float:
	return float(cur["telegraph"]) * e._tele_mult


## Palauttaa true, kun hyökkäys on ohi.
func tick(delta: float) -> bool:
	_t += delta
	var wind := tele()
	if _t < wind:
		e.velocity.x = 0.0
		e.velocity.z = 0.0
		if _zone != null and is_instance_valid(_zone):
			_zone.set_progress(_t / wind)
		# keho nousee takajaloille ennen iskua
		e.special_pitch = lerpf(0.0, float(cur.get("rear_deg", 28.0)), clampf(_t / wind, 0.0, 1.0))
		return false
	e._set_glow(Color.BLACK)
	if str(cur["shape"]) == "pounce":
		var dur := float(cur.get("leap_s", 0.55))
		var k := clampf((_t - wind) / dur, 0.0, 1.0)
		var land := _at + Vector3(0, 0.05, 0)
		e.global_position = _from.lerp(land, k) + Vector3.UP * sin(PI * k) * float(cur.get("leap_height", 3.5))
		e.velocity = Vector3.ZERO
		e.special_pitch = lerpf(float(cur.get("rear_deg", 28.0)), -15.0, k)
		if k >= 1.0:
			_impact()
	else:
		e.special_pitch = -18.0   # keho paiskautuu alas
		_impact()
	if _hit_done and _t >= wind + (float(cur.get("leap_s", 0.55)) if str(cur["shape"]) == "pounce" else 0.0) + 0.1:
		_cds[cur["id"]] = float(cur["cooldown"])
		_gap = float(cur.get("gap", 3.5))
		e.special_pitch = 0.0
		return true
	return false


## Onko piste merkityllä alueella (sama laskenta kuin maahan piirretyssä merkissä).
func inside(pos: Vector3, radius_add: float = 0.0) -> bool:
	var to := Vector3(pos.x - _at.x, 0.0, pos.z - _at.z)
	if to.length() > float(cur["radius"]) + radius_add:
		return false
	var half := float(cur.get("half_angle", PI))
	if half >= PI - 0.01 or to.length() < 0.5:
		return true
	return _dir.angle_to(to.normalized()) <= half


func _impact() -> void:
	if _hit_done:
		return
	_hit_done = true
	clear()
	var parent: Node = e.get_parent()
	if str(cur["shape"]) == "rally":
		_rally(parent)
		return
	if str(cur["shape"]) == "brood":
		_hatch(parent)
	var center := _at if str(cur["shape"]) != "cone" else _at + _dir * float(cur["radius"]) * 0.55
	var size := float(cur["radius"]) if str(cur["shape"]) != "cone" else float(cur["radius"]) * 0.6
	BossFx.impact(parent, center, size)
	Fx.shake.emit(_near(float(cur.get("shake", 0.45))), 0.55)
	Sfx.play_at(str(cur.get("sound", "roar" if e.is_giant else "hit_stone")), center, 6.0 if e.is_giant else 3.0, 0.0, 0.6)
	var player: Player = e._player
	if player == null or not e._player_alive() or not inside(player.global_position, player.body_radius()):
		return
	if not Reach.vertical(_at.y, e.body_height, player.global_position.y, player.body_height()):
		return
	if not Reach.clear(e.get_world_3d().direct_space_state, _at, e.body_height, player.global_position, player.body_height()):
		return   # kiven takana on suojassa
	player.take_hit(e.damage_value() * float(cur["damage_mult"]), _at, float(cur.get("knockback", 10.0)), str(e.cfg["name"]))
	e.landed_blow()


## The elder's cry: every brood spider within call_radius that is not yet in the fight comes for the player, each with a visible thread of sound from the elder.
func _rally(parent: Node) -> void:
	var radius := float(cur["call_radius"])
	AbilityFx.wave(parent, e.global_position + Vector3(0, 0.3, 0), radius, 1.2)
	Fx.shake.emit(_near(float(cur.get("shake", 0.5))), 0.7)
	Sfx.play_at("roar", e.global_position, 8.0, 0.0, 0.5)
	var n := 0
	for en: Enemy in _rally_targets(radius):
		AbilityFx.link(parent, e._head(-0.2), en._head(0.0))
		DamageNumber.spawn(parent, en._head(), "!", "taken")
		en.alarmed()
		n += 1
		if n >= int(cur.get("max_called", 14)):
			break
	if e._player != null and e.global_position.distance_to(e._player.global_position) < 60.0:
		Events.message.emit("[The Elder's cry shakes the nest. The brood answers]", "warn")
	_cds[cur["id"]] = float(cur["cooldown"])
	_gap = float(cur.get("gap", 3.5))
	e.special_pitch = 0.0


## The widow's abdomen splits: hatchlings pour out around her and go for the player.
func _hatch(parent: Node) -> void:
	var region := parent as Region
	if region == null:
		return
	var n := mini(int(cur.get("count", 3)), int(cur.get("max_alive", 8)) - _minions.size())
	for i in n:
		var a := TAU * float(i) / float(maxi(n, 1)) + GameState.rng.randf() * 0.6
		var r := e.body_radius + 1.2
		var at := region.floor_near(e.global_position.x + cos(a) * r, e.global_position.z + sin(a) * r, e.global_position.y + 1.0)
		if at.y == -INF:
			at = e.global_position
		var m := region.spawn_hatchling(str(cur.get("species", "cave_spider")), at)
		_minions.append(m)
		_wake(m)
	Sfx.play_at("roar", e.global_position, 2.0, 0.3, 1.4)


func _wake(m: Enemy) -> void:
	await e.get_tree().process_frame
	if m != null and is_instance_valid(m):
		m.alarmed()


## Tärähdys heikkenee etäisyyden mukaan.
func _near(amount: float) -> float:
	if e._player == null:
		return 0.0
	return amount * clampf(1.2 - e.global_position.distance_to(e._player.global_position) / 30.0, 0.2, 1.0)


func clear() -> void:
	if _zone != null and is_instance_valid(_zone):
		_zone.queue_free()
	_zone = null
