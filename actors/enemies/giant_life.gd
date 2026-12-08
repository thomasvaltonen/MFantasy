class_name GiantLife
extends RefCounted
## A giant that does not care about small things (data/monsters.json `attention`, temper "indifferent"; docs/plans/world/suunnitelma_luola.md V1).
## Unprovoked it sleeps, feeds and walks its home. Near it: it turns to look (notice_m), stops, growls and shakes the ground (warn_m), and only something
## inside anger_m for anger_hold_s, a hit, a stone that strikes it or food taken from under it makes it attack. It gives up when the player is far, out of
## sight long enough, or it has strayed too far from home, and then goes back to what it was doing.

var e: Enemy
var cfg: Dictionary
var phase := ""            ## "sleep" | "feed" | "walk"
var anger_t := 0.0         ## time the player has spent inside anger_m
var warned := false
var _routine: Array = []
var _i := 0
var _phase_t := 0.0
var _goal := Vector3.INF
var _sound_t := 0.0
var _lost_t := 0.0
var _angry_t := 0.0
var _stride := 0.0
var _last_pos := Vector3.INF


func _init(enemy: Enemy, routine: Array = []) -> void:
	e = enemy
	cfg = e.cfg["attention"]
	_routine = routine if not routine.is_empty() else (cfg["routine"] as Array)
	_i = GameState.rng.randi_range(0, _routine.size() - 1)
	_start_phase()


func _start_phase() -> void:
	var p: Dictionary = _routine[_i % _routine.size()]
	phase = str(p["do"])
	_phase_t = float(p["s"])
	_goal = Vector3.INF
	e.sleeping = phase == "sleep"


## Flat distance to the player, or INF when the player is on another level or cannot be targeted.
func _player_dist() -> float:
	if GameState.ghost_mode or not e._player_alive():
		return INF
	var to: Vector3 = e._player.global_position - e.global_position
	if absf(to.y) > float(cfg["level_diff_m"]):
		return INF
	return Vector2(to.x, to.z).length()


func tick_calm(delta: float) -> void:
	_phase_t -= delta
	if _phase_t <= 0.0:
		_i += 1
		_start_phase()
	var d := _player_dist()
	var asleep := phase == "sleep"
	var k := float(cfg["sleep_range_mult"]) if asleep else 1.0
	_sound_t -= delta
	if d < float(cfg["anger_m"]) * k:
		anger_t += delta
		if anger_t >= float(cfg["anger_hold_s"]):
			anger()
			return
	else:
		anger_t = maxf(0.0, anger_t - delta)
	if d < float(cfg["warn_m"]) * k:
		# stops what it is doing, faces the intruder and makes its size felt
		if not warned:
			warned = true
			_warn(d)
		elif _sound_t <= 0.0:
			_warn(d)
		_turn_to_player(delta, float(cfg["warn_turn_rate"]))
		e.state = Enemy.S.IDLE
		e._stop(delta)
		return
	warned = false
	if asleep:
		if _sound_t <= 0.0 and d < float(cfg["hear_m"]):
			_sound_t = float(cfg["sleep_sound_s"])
			Sfx.play_at("growl_low", e.global_position, -6.0, 0.05, 0.45)
		e.state = Enemy.S.IDLE
		e._stop(delta)
		return
	if phase == "walk":
		_walk(delta)
	else:
		e.state = Enemy.S.IDLE
		e._stop(delta)
		if _sound_t <= 0.0 and d < float(cfg["hear_m"]):
			_sound_t = float(cfg["feed_sound_s"])
			Sfx.play_at("eat", e.global_position, 6.0, 0.05, 0.45)
	if d < float(cfg["notice_m"]) and phase != "walk":
		_turn_to_player(delta, float(cfg["notice_turn_rate"]))


## Oman väen kohtalo selvittää: lähtee katsomaan paikkaa (ei tiedä, kuka sen teki).
func investigate(pos: Vector3) -> void:
	phase = "walk"
	_phase_t = 40.0
	_goal = pos
	e.sleeping = false
	e.tribe_call(pos)   # ei karjaisu: se hälyttäisi väen jahtaamaan pelaajaa, jota pesä ei tiedä syylliseksi


## Yksin jäänyt nukahtaa vartioimatta.
func doze(secs: float) -> void:
	phase = "sleep"
	_phase_t = secs
	_goal = Vector3.INF
	e.sleeping = true


func _walk(delta: float) -> void:
	if _goal == Vector3.INF or Vector2(e.global_position.x - _goal.x, e.global_position.z - _goal.z).length() < 1.5:
		var a := GameState.rng.randf() * TAU
		var r := GameState.rng.randf_range(0.4, 1.0) * float(cfg["roam_m"])
		var home: Vector3 = e.presence_anchor
		var goal := home + Vector3(cos(a) * r, 0, sin(a) * r)
		var region := e.get_parent() as Region
		if region != null:
			var f := region.floor_near(goal.x, goal.z, home.y + 2.0)
			goal = f if f.y != -INF and absf(f.y - home.y) < 3.0 else home
		_goal = goal
	e.state = Enemy.S.WANDER
	e._move_to(_goal, float(e.cfg["walk_speed"]), delta)
	_footfalls()


## Every stride is heard and shakes the camera, fading with distance.
func _footfalls() -> void:
	if _last_pos != Vector3.INF:
		_stride += Vector2(e.global_position.x - _last_pos.x, e.global_position.z - _last_pos.z).length()
	_last_pos = e.global_position
	if _stride < float(cfg["stride_m"]):
		return
	_stride = 0.0
	Sfx.play_at("step_stone", e.global_position, 8.0, 0.1, 0.4)
	_shake(float(cfg["step_shake"]))


func _shake(strength: float) -> void:
	if not e._player_alive():
		return
	var d := e.global_position.distance_to(e._player.global_position)
	var reach := float(cfg["shake_range_m"])
	if d < reach:
		Fx.shake.emit(strength * (1.0 - d / reach), 0.25)


func _warn(_d: float) -> void:
	_sound_t = float(cfg["warn_repeat_s"])
	e._voice()
	_shake(float(cfg["warn_shake"]))


func _turn_to_player(delta: float, rate: float) -> void:
	if not e._player_alive():
		return
	var to: Vector3 = e._player.global_position - e.global_position
	e._facing = lerp_angle(e._facing, atan2(-to.x, -to.z), minf(1.0, rate * delta))


func anger() -> void:
	if e.is_dead or e.provoked:
		return
	e.provoked = true
	e.sleeping = false
	anger_t = 0.0
	_angry_t = 0.0
	_lost_t = 0.0
	e._find_player()
	e._notice()


## Runs while it is angry; returns true when it has just calmed down.
func tick_angry(delta: float) -> bool:
	_angry_t += delta
	if e.state in [Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER, Enemy.S.STAGGER]:
		return false
	_lost_t = 0.0 if e._player_alive() and e._has_line_of_sight() else _lost_t + delta
	var d := _player_dist()
	var strayed := e.global_position.distance_to(e.presence_anchor) > float(cfg["leash_m"])
	if _angry_t < float(cfg["min_angry_s"]) or not (d > float(cfg["give_up_m"]) or _lost_t > float(cfg["calm_lost_s"]) or strayed):
		return false
	calm_down()
	return true


func calm_down() -> void:
	e.provoked = false
	e._aggro_t = 0.0
	e._roared = false
	e.state = Enemy.S.IDLE
	warned = false
	anger_t = 0.0
	# back home first, then on with the routine
	_i = 0
	phase = "walk"
	e.sleeping = false
	_phase_t = float(cfg["return_s"])
	_goal = e.presence_anchor

