class_name Player
extends CharacterBody3D
## Pelaajagoblin: kolmannen persoonan liike, hyökkäykset, väistö.
## Toistaiseksi proseduraalinen placeholder-hahmo, kunnes riggattu malli on saatavilla.

enum State { MOVE, ATTACK, DODGE, STAGGER, DEAD }

const GRAVITY := 24.0

var cfg: Dictionary
var vitals: Vitals
var state: State = State.MOVE
var sneaking := false
var sprinting := false

var facing := 0.0  # kulma, jossa 0 = -Z
var _yaw := 0.0
var _pitch := -0.25
var _mouse_sens := 0.0028

var _model: Node3D
var _club_pivot: Node3D
var _cam_pivot: Node3D
var _spring: SpringArm3D
var _camera: Camera3D
var _shake_amount := 0.0
var _shake_time := 0.0
var _walk_phase := 0.0

var _atk: Dictionary = {}
var _atk_t := 0.0
var _atk_hit_done := false
var _atk_heavy := false
var _buffered := ""
var _dodge_t := 0.0
var _dodge_dir := Vector3.ZERO
var _stagger_t := 0.0
var _noise_override := 0.0
var _noise_override_t := 0.0


func _ready() -> void:
	cfg = DataDB.balance["player"]
	vitals = Vitals.new(cfg["max_hp"], cfg["max_stamina"], cfg["stamina_regen"], cfg["stamina_regen_delay"])
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	_build_body()
	_build_camera()
	Fx.shake.connect(_on_shake)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Rakennus ---------------------------------------------------------------

func _mat(color: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.0
	shape.shape = cap
	shape.position.y = 0.5
	add_child(shape)

	_model = Node3D.new()
	add_child(_model)
	var skin := _mat(Color(0.36, 0.56, 0.26))

	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.24
	tm.height = 0.75
	torso.mesh = tm
	torso.material_override = skin
	torso.position = Vector3(0, 0.5, 0)
	_model.add_child(torso)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.2
	hm.height = 0.4
	head.mesh = hm
	head.material_override = skin
	head.position = Vector3(0, 1.05, -0.04)
	_model.add_child(head)

	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.28, 0.05, 0.12)
		ear.mesh = em
		ear.material_override = skin
		ear.position = Vector3(0.28 * side, 1.1, 0)
		ear.rotation_degrees.z = 20.0 * side
		_model.add_child(ear)

	var eye_mat := _mat(Color(1.0, 0.85, 0.2), 0.3)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.7, 0.1)
	eye_mat.emission_energy_multiplier = 0.6
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		eye.mesh = sm
		eye.material_override = eye_mat
		eye.position = Vector3(0.08 * side, 1.08, -0.2)
		_model.add_child(eye)

	_club_pivot = Node3D.new()
	_club_pivot.position = Vector3(0.3, 0.7, -0.05)
	_club_pivot.rotation_degrees.x = -20.0
	_model.add_child(_club_pivot)
	var club := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.035
	cm.height = 0.7
	club.mesh = cm
	club.material_override = _mat(Color(0.35, 0.22, 0.12))
	club.position = Vector3(0, 0, -0.35)
	club.rotation_degrees.x = 90.0
	_club_pivot.add_child(club)


func _build_camera() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.top_level = true
	add_child(_cam_pivot)
	_cam_pivot.global_position = global_position + Vector3(0, 1.5, 0)
	_spring = SpringArm3D.new()
	_spring.spring_length = 4.4
	_spring.collision_mask = 1
	_spring.margin = 0.3
	_cam_pivot.add_child(_spring)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.current = true
	_spring.add_child(_camera)
	_yaw = PI  # katsoo aluksi huoneen keskelle (+Z → kamera takana)


# --- Syöte ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * _mouse_sens
		_pitch = clampf(_pitch - event.relative.y * _mouse_sens, deg_to_rad(-60.0), deg_to_rad(25.0))
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input_dir_world() -> Vector3:
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if iv == Vector2.ZERO:
		return Vector3.ZERO
	return (Basis(Vector3.UP, _yaw) * Vector3(iv.x, 0, iv.y)).normalized()


func forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


## Kuinka kauas pelaajan aiheuttama ääni kuuluu juuri nyt.
func noise_radius() -> float:
	var n: Dictionary = DataDB.balance["noise"]
	if _noise_override_t > 0.0:
		return maxf(_noise_override, n["idle"])
	if state == State.DEAD:
		return 0.0
	if Vector2(velocity.x, velocity.z).length() < 0.3:
		return n["idle"]
	if sneaking:
		return n["sneak"]
	if sprinting:
		return n["sprint"]
	return n["walk"]


# --- Päivitys ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	vitals.tick(delta)
	_noise_override_t = maxf(0.0, _noise_override_t - delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	match state:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.STAGGER:
			_tick_stagger(delta)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)

	move_and_slide()
	_update_visuals(delta)


func _tick_move(delta: float) -> void:
	var dir := _input_dir_world()
	sneaking = Input.is_action_pressed("sneak")
	var want_sprint := Input.is_action_pressed("sprint") and dir != Vector3.ZERO and not sneaking
	sprinting = false
	var speed: float = cfg["walk_speed"]
	if sneaking:
		speed = cfg["sneak_speed"]
	elif want_sprint and vitals.stamina > 0.5:
		sprinting = true
		speed = cfg["run_speed"]
		vitals.drain_stamina(cfg["sprint_cost_per_s"] * delta)

	var target := dir * speed
	var accel: float = cfg["accel"]
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if dir != Vector3.ZERO:
		facing = lerp_angle(facing, atan2(-dir.x, -dir.z), minf(1.0, cfg["turn_speed"] * delta))

	if Input.is_action_just_pressed("dodge"):
		_start_dodge()
	elif Input.is_action_just_pressed("attack_light"):
		_start_attack("light")
	elif Input.is_action_just_pressed("attack_heavy"):
		_start_attack("heavy")


# --- Hyökkäys ---------------------------------------------------------------

func _nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _start_attack(kind: String) -> void:
	var a: Dictionary = cfg[kind]
	if not vitals.spend_stamina(a["cost"]):
		return
	_atk = a
	_atk_heavy = kind == "heavy"
	_atk_t = 0.0
	_atk_hit_done = false
	_buffered = ""
	state = State.ATTACK
	_noise_override = DataDB.balance["noise"]["combat"]
	_noise_override_t = 0.6

	# Tähtäysavustus: käänny lähimmän vihollisen suuntaan, jos se on edessä.
	var dir := _input_dir_world()
	var target := _nearest_enemy(a["assist_range"])
	if target != null:
		var to := target.global_position - global_position
		to.y = 0.0
		facing = atan2(-to.x, -to.z)
	elif dir != Vector3.ZERO:
		facing = atan2(-dir.x, -dir.z)

	Events.attacked.emit(_atk_heavy)

	# Heilautus
	var windup: float = a["windup"]
	var recovery: float = a["recovery"]
	var tw := create_tween()
	_club_pivot.rotation_degrees.x = -130.0 if _atk_heavy else -100.0
	tw.tween_property(_club_pivot, "rotation_degrees:x", 55.0, windup * 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(_club_pivot, "rotation_degrees:x", -20.0, recovery).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _tick_attack(delta: float) -> void:
	_atk_t += delta
	var windup: float = _atk["windup"]
	var recovery: float = _atk["recovery"]

	# Etenemisliike iskun aikana
	var lunge: float = _atk["lunge_speed"] if _atk_t < windup + 0.1 else 0.0
	var f := forward()
	velocity.x = move_toward(velocity.x, f.x * lunge, 40.0 * delta)
	velocity.z = move_toward(velocity.z, f.z * lunge, 40.0 * delta)

	if not _atk_hit_done and _atk_t >= windup:
		_atk_hit_done = true
		_do_hit()

	# Puskuroi seuraava hyökkäys / väistö toipumisvaiheessa
	if _atk_t > windup + recovery * 0.4:
		if Input.is_action_just_pressed("attack_light"):
			_buffered = "light"
		elif Input.is_action_just_pressed("attack_heavy"):
			_buffered = "heavy"
		elif Input.is_action_just_pressed("dodge"):
			_buffered = "dodge"

	if _atk_t >= windup + recovery:
		state = State.MOVE
		var b := _buffered
		_buffered = ""
		if b == "dodge":
			_start_dodge()
		elif b != "":
			_start_attack(b)


func _do_hit() -> void:
	var a := _atk
	var f := forward()
	var cos_arc := cos(deg_to_rad(a["half_arc_deg"]))
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist > float(a["range"]) + e.body_radius:
			continue
		if dist > 0.01 and f.dot(to / dist) < cos_arc:
			continue
		e.take_hit(a["damage"], global_position, a["knockback"], a["damage"] >= 8.0)
		Events.dealt_damage.emit(a["damage"])
		hit_any = true
	if hit_any:
		Fx.hitstop(a["hitstop"])
		Fx.shake.emit(a["shake"] * 2.0, 0.15)


# --- Väistö -----------------------------------------------------------------

func _start_dodge() -> void:
	if not vitals.spend_stamina(cfg["dodge_cost"]):
		return
	var dir := _input_dir_world()
	if dir == Vector3.ZERO:
		dir = -forward()  # askel taaksepäin
	else:
		facing = atan2(-dir.x, -dir.z)
	_dodge_dir = dir
	_dodge_t = 0.0
	state = State.DODGE
	_buffered = ""
	_noise_override = DataDB.balance["noise"]["combat"]
	_noise_override_t = 0.4
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3(1.1, 0.65, 1.1), cfg["dodge_time"] * 0.4)
	tw.tween_property(_model, "scale", Vector3.ONE, cfg["dodge_time"] * 0.6)


func _tick_dodge(delta: float) -> void:
	_dodge_t += delta
	var t: float = _dodge_t / float(cfg["dodge_time"])
	var s: float = cfg["dodge_speed"] * (1.0 - t * t)
	velocity.x = _dodge_dir.x * s
	velocity.z = _dodge_dir.z * s
	if _dodge_t >= cfg["dodge_time"]:
		state = State.MOVE


func is_invulnerable() -> bool:
	return state == State.DEAD or (state == State.DODGE and _dodge_t < cfg["dodge_iframes"])


# --- Vahinko ----------------------------------------------------------------

func take_hit(amount: float, from_pos: Vector3, knockback: float, source: String) -> void:
	if is_invulnerable():
		return
	vitals.damage(amount)
	Events.took_damage.emit("physical", amount)
	Fx.shake.emit(0.12, 0.25)
	Fx.hitstop(0.07)
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	velocity.x = away.x * knockback
	velocity.z = away.z * knockback
	_flash(Color(1, 0.2, 0.1))
	if vitals.is_dead():
		_die(source)
		return
	state = State.STAGGER
	_stagger_t = 0.0
	_buffered = ""


func _tick_stagger(delta: float) -> void:
	_stagger_t += delta
	velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
	if _stagger_t >= cfg["stagger_time"]:
		state = State.MOVE


func _die(source: String) -> void:
	state = State.DEAD
	var tw := create_tween()
	tw.tween_property(_model, "rotation_degrees:x", -90.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_model, "position:y", 0.2, 0.5)
	Events.player_died.emit(source)


func _flash(color: Color) -> void:
	for c in _model.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = c.material_override
			m.emission_enabled = true
			m.emission = color
			var tw := create_tween()
			tw.tween_property(m, "emission", Color.BLACK, 0.25)


# --- Visuaalit --------------------------------------------------------------

func _on_shake(amount: float, duration: float) -> void:
	_shake_amount = maxf(_shake_amount, amount)
	_shake_time = maxf(_shake_time, duration)


func _update_visuals(delta: float) -> void:
	if state != State.DEAD:
		_model.rotation.y = lerp_angle(_model.rotation.y, facing, minf(1.0, 18.0 * delta))
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if state == State.MOVE and hspeed > 0.3:
		_walk_phase += delta * hspeed * 2.6
		_model.position.y = absf(sin(_walk_phase)) * 0.06
		_model.rotation.z = sin(_walk_phase) * 0.06
	else:
		_model.position.y = lerpf(_model.position.y, 0.0, minf(1.0, 10.0 * delta)) if state != State.DEAD else _model.position.y
		_model.rotation.z = lerpf(_model.rotation.z, 0.0, minf(1.0, 10.0 * delta))
	if sneaking and state == State.MOVE:
		_model.scale.y = lerpf(_model.scale.y, 0.8, minf(1.0, 10.0 * delta))
	elif state == State.MOVE:
		_model.scale.y = lerpf(_model.scale.y, 1.0, minf(1.0, 10.0 * delta))


func _process(delta: float) -> void:
	# Kamera seuraa pehmeästi
	var target := global_position + Vector3(0, 1.5, 0)
	_cam_pivot.global_position = _cam_pivot.global_position.lerp(target, minf(1.0, 14.0 * delta))
	_cam_pivot.rotation = Vector3(_pitch, _yaw, 0)

	if _shake_time > 0.0:
		_shake_time -= delta
		var a := _shake_amount * clampf(_shake_time / 0.25, 0.0, 1.0)
		_camera.h_offset = randf_range(-a, a)
		_camera.v_offset = randf_range(-a, a)
		if _shake_time <= 0.0:
			_shake_amount = 0.0
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0
