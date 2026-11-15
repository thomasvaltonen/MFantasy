class_name Enemy
extends CharacterBody3D
## Datapohjainen vihollinen: tila-automaatti, aistit (näkö, kuulo) ja NavigationAgent3D.

enum S { IDLE, WANDER, CHASE, SEARCH, TELEGRAPH, STRIKE, RECOVER, STAGGER, FLEE, DEAD }

const GRAVITY := 24.0

var monster_id := "test_enemy"
var cfg: Dictionary
var hp := 1.0
var is_dead := false
var killed_unaware := false
var provoked := false
var _flee_used := false
var body_radius := 0.4
var state: S = S.IDLE

var _model: Node3D
var _arm_pivot: Node3D
var _mat: StandardMaterial3D
var _base_color: Color
var nav: NavigationAgent3D
var _player: Player
var _facing := 0.0
var _t := 0.0
var _home := Vector3.ZERO
var _wander_target := Vector3.ZERO
var _lost_t := 0.0
var _strike_hit_done := false
var _stagger_t := 0.0
var _stagger_len := 0.4
var _walk_phase := 0.0
var _repath_t := 0.0
var _chase_t := 0.0
var _search_pos := Vector3.ZERO
var _disengage_t := 0.0


func _ready() -> void:
	cfg = DataDB.monsters[monster_id]
	hp = cfg["max_hp"]
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_home = global_position
	_facing = GameState.rng.randf() * TAU
	_build_body()
	nav = NavigationAgent3D.new()
	nav.path_desired_distance = 0.5
	nav.target_desired_distance = 0.8
	nav.radius = 0.4
	add_child(nav)
	_t = GameState.rng.randf_range(0.5, 2.0)


func _build_body() -> void:
	var s: float = cfg["scale"]
	var col: Array = cfg["color"]
	_base_color = Color(col[0], col[1], col[2])
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = _base_color
	_mat.roughness = 0.9

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4 * s
	cap.height = 1.3 * s
	shape.shape = cap
	shape.position.y = 0.65 * s
	add_child(shape)
	body_radius = 0.4 * s

	_model = Node3D.new()
	_model.scale = Vector3.ONE * s
	add_child(_model)

	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.38
	bm.height = 1.2
	body.mesh = bm
	body.material_override = _mat
	body.position = Vector3(0, 0.65, 0.05)
	body.rotation_degrees.x = -12.0
	_model.add_child(body)

	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.4, 0.3, 0.45)
	head.mesh = hm
	head.material_override = _mat
	head.position = Vector3(0, 1.2, -0.3)
	_model.add_child(head)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1, 0.15, 0.1)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1, 0.1, 0.05)
	eye_mat.emission_energy_multiplier = 1.5
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.04
		em.height = 0.08
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(0.1 * side, 1.25, -0.52)
		_model.add_child(eye)

	_arm_pivot = Node3D.new()
	_arm_pivot.position = Vector3(0.42, 1.0, -0.1)
	_model.add_child(_arm_pivot)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.18, 0.18, 0.8)
	arm.mesh = am
	arm.material_override = _mat
	arm.position = Vector3(0, 0, -0.35)
	_arm_pivot.add_child(arm)
	_arm_pivot.rotation_degrees.x = -20.0


# --- Aistit -----------------------------------------------------------------

func _find_player() -> void:
	if _player == null or not is_instance_valid(_player):
		var p := get_tree().get_first_node_in_group("player")
		if p is Player:
			_player = p


func _player_alive() -> bool:
	return _player != null and _player.state != Player.State.DEAD


func _eye_pos() -> Vector3:
	return global_position + Vector3(0, 1.1, 0)


func _has_line_of_sight() -> bool:
	var q := PhysicsRayQueryParameters3D.create(_eye_pos(), _player.global_position + Vector3(0, 0.8, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _can_notice_player() -> bool:
	if not _player_alive():
		return false
	if _disengage_t > 0.0:
		return false
	if not bool(cfg["aggressive"]) and not provoked:
		return false
	var to := _player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	# Kuulo: pelaajan melu kantautuu myös seinien läpi.
	if dist < _player.noise_radius():
		return true
	var sight: float = cfg["sight_range"]
	if _player.sneaking:
		sight *= 0.5
	if dist > sight:
		return false
	var fwd := Vector3(-sin(_facing), 0, -cos(_facing))
	var in_fov := dist < float(cfg["close_range"]) or fwd.dot(to / maxf(dist, 0.01)) > cos(deg_to_rad(float(cfg["fov_deg"]) * 0.5))
	return in_fov and _has_line_of_sight()


# --- Päivitys ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_find_player()
	_disengage_t = maxf(0.0, _disengage_t - delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	match state:
		S.IDLE:
			_tick_idle(delta)
		S.WANDER:
			_tick_wander(delta)
		S.CHASE:
			_tick_chase(delta)
		S.TELEGRAPH:
			_tick_telegraph(delta)
		S.STRIKE:
			_tick_strike(delta)
		S.RECOVER:
			_tick_recover(delta)
		S.STAGGER:
			_tick_stagger(delta)
		S.SEARCH:
			_tick_search(delta)
		S.FLEE:
			_tick_flee(delta)

	move_and_slide()
	_update_visuals(delta)


func _stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 25.0 * delta)


func _move_to(p: Vector3, speed: float, delta: float) -> void:
	_repath_t -= delta
	if _repath_t <= 0.0 or p.distance_to(nav.target_position) > 0.5:
		nav.target_position = p
		_repath_t = 0.25
	var next := p
	if not nav.is_navigation_finished():
		var np := nav.get_next_path_position()
		# Tyhjä tai alkupisteeseen jäävä reitti -> kulje suoraan kohti.
		if np.distance_to(global_position) > 0.1:
			next = np
	var d := next - global_position
	d.y = 0.0
	if d.length() < 0.05:
		_stop(delta)
		return
	d = d.normalized()
	velocity.x = move_toward(velocity.x, d.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, d.z * speed, 30.0 * delta)
	_facing = lerp_angle(_facing, atan2(-d.x, -d.z), minf(1.0, 10.0 * delta))


func _face_player(delta: float, rate := 12.0) -> void:
	var to := _player.global_position - global_position
	_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, rate * delta))


func _notice() -> void:
	state = S.CHASE
	_lost_t = 0.0
	_chase_t = 0.0
	_flash(Color(1, 0.9, 0.3), 0.2)


func _tick_idle(delta: float) -> void:
	_stop(delta)
	_t -= delta
	if _can_notice_player():
		_notice()
	elif _t <= 0.0:
		var ang := GameState.rng.randf() * TAU
		_wander_target = _home + Vector3(cos(ang), 0, sin(ang)) * GameState.rng.randf_range(2.0, 5.0)
		state = S.WANDER
		_t = 5.0


func _tick_wander(delta: float) -> void:
	_t -= delta
	_move_to(_wander_target, cfg["walk_speed"], delta)
	if _can_notice_player():
		_notice()
	elif _t <= 0.0 or global_position.distance_to(_wander_target) < 0.9:
		state = S.IDLE
		_t = GameState.rng.randf_range(1.5, 4.0)


func _tick_chase(delta: float) -> void:
	if not _player_alive():
		state = S.IDLE
		_t = 2.0
		return
	var dist := global_position.distance_to(_player.global_position)
	_chase_t += delta
	if _can_notice_player():
		_lost_t = 0.0
		_search_pos = _player.global_position
	else:
		_lost_t += delta
	# Jäljen menetys: liian kaukana tai ei havaintoa pitkään aikaan -> etsintä viimeisestä paikasta.
	if dist > float(cfg["lose_range"]) or _lost_t > float(cfg["lose_time"]):
		_begin_search()
		return
	# Väsyminen: pitkä jahti ilman osumaa kyllästyttää, jos kohde on ulottumattomissa.
	if _chase_t > float(cfg["chase_time"]) and dist > 4.0:
		_disengage_t = 4.0
		_begin_search()
		return
	if dist <= cfg["attack_range"]:
		_begin_telegraph()
		return
	_move_to(_player.global_position, cfg["chase_speed"], delta)


func _begin_search() -> void:
	state = S.SEARCH
	_t = 0.0


func _tick_search(delta: float) -> void:
	_t += delta
	if _can_notice_player():
		_notice()
		return
	var d := _search_pos - global_position
	d.y = 0.0
	if d.length() > 1.2 and _t < 3.0:
		_move_to(_search_pos, float(cfg["chase_speed"]) * 0.55, delta)
	else:
		_stop(delta)
		_facing += delta * 1.6  # katselee ympärilleen
	if _t >= float(cfg["search_time"]):
		state = S.IDLE
		_t = 2.0
		if _chase_t >= 3.0 and _player_alive():
			Events.counter.emit("escapes", 1.0)
			Events.message.emit("[Vihollinen menetti jäljen. Pääsit pakoon.]", "info")
		_chase_t = 0.0


func _begin_telegraph() -> void:
	state = S.TELEGRAPH
	_t = 0.0
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.45, 0.05)
	var tt: float = cfg["telegraph_time"]
	var tw := create_tween()
	tw.tween_property(_arm_pivot, "rotation_degrees:x", -140.0, tt).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _tick_telegraph(delta: float) -> void:
	_stop(delta)
	_t += delta
	if _player_alive():
		_face_player(delta, 6.0)
	_mat.emission_energy_multiplier = 0.5 + 1.5 * (_t / float(cfg["telegraph_time"]))
	if _t >= cfg["telegraph_time"]:
		state = S.STRIKE
		_t = 0.0
		_strike_hit_done = false
		_mat.emission_energy_multiplier = 1.0
		_mat.emission = Color.BLACK
		var tw := create_tween()
		tw.tween_property(_arm_pivot, "rotation_degrees:x", 50.0, float(cfg["strike_time"]) * 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)


func _tick_strike(delta: float) -> void:
	_t += delta
	var fwd := Vector3(-sin(_facing), 0, -cos(_facing))
	velocity.x = fwd.x * float(cfg["strike_speed"])
	velocity.z = fwd.z * float(cfg["strike_speed"])
	if not _strike_hit_done and _t >= float(cfg["strike_time"]) * 0.4 and _player_alive():
		_strike_hit_done = true
		var to := _player.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist <= float(cfg["attack_range"]) + 0.5 and fwd.dot(to / maxf(dist, 0.01)) > 0.3:
			_player.take_hit(cfg["damage"], global_position, cfg["knockback"], cfg["name"])
	if _t >= cfg["strike_time"]:
		state = S.RECOVER
		_t = 0.0
		var tw := create_tween()
		tw.tween_property(_arm_pivot, "rotation_degrees:x", -20.0, float(cfg["recover_time"]))


func _tick_recover(delta: float) -> void:
	_stop(delta)
	_t += delta
	if _t >= cfg["recover_time"]:
		state = S.CHASE
		_lost_t = 0.0


func _tick_stagger(delta: float) -> void:
	_stagger_t += delta
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	if _stagger_t >= _stagger_len:
		state = S.CHASE
		_lost_t = 0.0


# --- Vahinko ----------------------------------------------------------------

func forward() -> Vector3:
	return Vector3(-sin(_facing), 0, -cos(_facing))


## Ei ole huomannut pelaajaa: vaeltaa tai seisoo. Hyökkäys silloin on "huomaamaton".
func is_unaware() -> bool:
	return state == S.IDLE or state == S.WANDER


func take_hit(amount: float, from_pos: Vector3, knockback: float, heavy: bool, sneak: bool = false) -> void:
	if is_dead:
		return
	hp -= amount
	provoked = true
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.5 * float(cfg["scale"]), 0), DamageNumber.fmt(amount), "sneak" if sneak else ("heavy" if heavy else "hit"))
	Events.enemy_hit.emit(self)
	_flash(Color(1, 1, 1), 0.15)
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	velocity.x = away.x * knockback
	velocity.z = away.z * knockback
	_model.scale = Vector3.ONE * float(cfg["scale"]) * Vector3(1.15, 0.85, 1.15)
	create_tween().tween_property(_model, "scale", Vector3.ONE * float(cfg["scale"]), 0.2)
	if hp <= 0.0:
		killed_unaware = sneak
		_die()
		return
	# Pako, kun HP laskee rajan alle (kerran).
	var flee_frac := float(cfg["flee_hp_frac"])
	if flee_frac > 0.0 and not _flee_used and hp / float(cfg["max_hp"]) < flee_frac:
		_flee_used = true
		_mat.emission = Color.BLACK
		state = S.FLEE
		_t = 0.0
		return
	# Horjahdus: raskas isku, jonka voima ylittää kestävyyden, keskeyttää hyökkäyksen.
	var interrupts := heavy and amount >= float(cfg["poise"])
	var attacking := state == S.TELEGRAPH or state == S.STRIKE
	if not attacking or interrupts:
		if attacking:
			_mat.emission = Color.BLACK
		state = S.STAGGER
		_stagger_t = 0.0
		_stagger_len = 0.55 if heavy else 0.3
		create_tween().tween_property(_arm_pivot, "rotation_degrees:x", -20.0, 0.2)


func _tick_flee(delta: float) -> void:
	_t += delta
	if not _player_alive():
		state = S.IDLE
		return
	var away := global_position - _player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var d := away * float(cfg["chase_speed"]) * 0.9
	velocity.x = move_toward(velocity.x, d.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, d.z, 30.0 * delta)
	_facing = lerp_angle(_facing, atan2(-away.x, -away.z), minf(1.0, 10.0 * delta))
	if _t >= 3.5:
		state = S.CHASE
		_lost_t = 0.0


## Arviointitaso määrää, kuinka paljon kohteesta paljastuu.
func appraise_lines(level: int) -> Array:
	var lines: Array = [str(cfg["name"])]
	if level >= 2:
		lines.append("HP  %d / %d" % [maxf(hp, 0.0), cfg["max_hp"]])
	if level >= 3:
		lines.append("Vahinko %d   ·   Vauhti %.1f   ·   Ennakkovaroitus %.2f s" % [cfg["damage"], cfg["chase_speed"], cfg["telegraph_time"]])
	if level >= 4:
		lines.append(str(cfg["appraise_weakness"]))
	if level >= 5:
		lines.append(str(cfg["appraise_secret"]))
	return lines


func _die() -> void:
	is_dead = true
	state = S.DEAD
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	GameState.kills += 1
	Events.enemy_killed.emit(self)
	var tw := create_tween()
	tw.tween_property(_model, "rotation_degrees:x", -90.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_callback(queue_free)


func _flash(color: Color, time: float) -> void:
	_mat.emission_enabled = true
	_mat.emission = color
	_mat.emission_energy_multiplier = 1.5
	var tw := create_tween()
	tw.tween_property(_mat, "emission", Color.BLACK, time)


func _update_visuals(delta: float) -> void:
	if is_dead:
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, _facing, minf(1.0, 16.0 * delta))
	var hs := Vector2(velocity.x, velocity.z).length()
	if hs > 0.3 and (state == S.CHASE or state == S.WANDER):
		_walk_phase += delta * hs * 2.2
		_model.position.y = absf(sin(_walk_phase)) * 0.07
	else:
		_model.position.y = lerpf(_model.position.y, 0.0, minf(1.0, 10.0 * delta))
