class_name Player
extends CharacterBody3D
## Pelaajagoblin: kolmannen persoonan liike, hyökkäykset, väistö, taidot.
## Toistaiseksi proseduraalinen placeholder-hahmo, kunnes riggattu malli on saatavilla.

enum State { MOVE, ATTACK, DODGE, STAGGER, SKILL, DEAD }

const GRAVITY := 24.0

var cfg: Dictionary
var combat: Dictionary
var run: RunState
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
var _clock := 0.0

var _atk: Dictionary = {}
var _atk_t := 0.0
var _atk_hit_done := false
var _atk_heavy := false
var _buffered := ""
var _dodge_t := 0.0
var _dodge_dir := Vector3.ZERO
var _last_dodge_clock := -99.0
var _stagger_t := 0.0
var _noise_override := 0.0
var _noise_override_t := 0.0

var _cooldowns: Dictionary = {}  # taito-id -> jäljellä oleva aika
var _buffs: Array = []  # {mods: Dictionary, until: float}
var _skill_def: Dictionary = {}
var _skill_t := 0.0
var _skill_dir := Vector3.ZERO
var _skill_hit := false
var _appraise_cd := 0.0


func _ready() -> void:
	cfg = DataDB.balance["player"]
	combat = DataDB.balance["combat"]
	run = GameState.run
	vitals = Vitals.new(run.stat("max_hp"), run.stat("max_stamina"), cfg["stamina_regen"], cfg["stamina_regen_delay"], run.stat("max_mp"), cfg["mp_regen"])
	run.changed.connect(_refresh_derived)
	run.progression.leveled.connect(_on_leveled)
	_refresh_derived()
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	_build_body()
	_build_camera()
	Fx.shake.connect(_on_shake)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Johdetut arvot ---------------------------------------------------------

## Taitojen ja tilapäisten vahvistusten yhteenlaskettu vaikutus.
func mod(key: String) -> float:
	var total := run.mod(key)
	for b in _buffs:
		total += float(b["mods"].get(key, 0.0))
	return total


func _refresh_derived() -> void:
	vitals.set_maximums(
		run.stat("max_hp") + mod("max_hp_add"),
		run.stat("max_stamina") + mod("max_stamina_add"),
		run.stat("max_mp") + mod("max_mp_add"))


func _on_leveled(_lvl: int) -> void:
	_refresh_derived()
	vitals.heal_fraction(DataDB.balance["progression"]["heal_fraction"])


func _attack_mult() -> float:
	return 1.0 + float(combat["attack_stat_scale"]) * (run.stat("attack") - float(combat["base_attack"]))


func _defense_mult() -> float:
	return 1.0 + float(combat["defense_stat_scale"]) * (run.stat("defense") - float(combat["base_defense"]))


func _low_hp() -> bool:
	return vitals.hp > 0.0 and vitals.hp / vitals.max_hp < float(combat["low_hp_frac"])


func _speed_mult() -> float:
	var m := 1.0 + float(combat["speed_stat_scale"]) * (run.stat("speed") - float(combat["base_speed"])) + mod("speed_mult")
	if _low_hp():
		m += mod("low_hp_speed_mult")
	return maxf(0.3, m)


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
		return float(n["sneak"]) * clampf(1.0 + mod("noise_mult_sneak"), 0.2, 1.5)
	if sprinting:
		return n["sprint"]
	return n["walk"]


func active_slots() -> Array:
	var out := []
	var ids := run.skills.active_ids()
	for i in mini(4, ids.size()):
		var id: String = ids[i]
		var a: Dictionary = run.defs[id]["active"]
		out.append({"id": id, "name": run.name_of(id), "cd": float(_cooldowns.get(id, 0.0)) / float(a["cooldown"]), "key": i + 1})
	return out


# --- Päivitys ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_clock += delta
	vitals.tick(delta, 1.0 + mod("mp_regen_mult"))
	_noise_override_t = maxf(0.0, _noise_override_t - delta)
	_appraise_cd = maxf(0.0, _appraise_cd - delta)
	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
	var expired := _buffs.size()
	_buffs = _buffs.filter(func(b: Dictionary) -> bool: return b["until"] > _clock)
	if _buffs.size() != expired:
		_refresh_derived()
	if state != State.DEAD and _low_hp():
		Events.activity.emit("low_hp", delta)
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
		State.SKILL:
			_tick_skill(delta)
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
		speed = float(cfg["sneak_speed"]) * (1.0 + mod("sneak_speed_mult"))
	elif want_sprint and vitals.stamina > 0.5:
		sprinting = true
		speed = cfg["run_speed"]
		vitals.drain_stamina(float(cfg["sprint_cost_per_s"]) * maxf(0.2, 1.0 + mod("sprint_cost_mult")) * delta)
	speed *= _speed_mult()

	if dir != Vector3.ZERO:
		if sneaking:
			Events.activity.emit("sneak", delta)
		elif sprinting:
			Events.activity.emit("sprint", delta)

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
	elif Input.is_action_just_pressed("appraise"):
		_appraise()
	else:
		for i in 4:
			if Input.is_action_just_pressed("skill_%d" % (i + 1)):
				_use_active(i)
				break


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
	if _clock - _last_dodge_clock < 0.7:
		Events.counter.emit("attacks_after_dodge", 1.0)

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


## Kohteen takaa tai sivulta tuleva isku huomaamattomaan viholliseen.
func _is_sneak_attack(e: Enemy) -> bool:
	if not e.is_unaware():
		return false
	var to_me := global_position - e.global_position
	to_me.y = 0.0
	if to_me.length() < 0.01:
		return true
	return e.forward().dot(to_me.normalized()) < float(combat["sneak_behind_dot"])


func _damage_roll(base: float, heavy: bool) -> float:
	var d := base * _attack_mult() * (1.0 + mod("damage_mult"))
	if heavy:
		d *= 1.0 + mod("heavy_damage_mult")
	if _low_hp():
		d *= 1.0 + mod("low_hp_damage_mult")
	return d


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
		var dmg := _damage_roll(a["damage"], _atk_heavy)
		var sneak := _is_sneak_attack(e)
		if sneak:
			dmg *= float(combat["sneak_attack_mult"]) + mod("sneak_attack_mult")
			Events.sneak_attack.emit()
		var kb := float(a["knockback"]) * (1.0 + mod("knockback_mult"))
		e.take_hit(dmg, global_position, kb, _atk_heavy, sneak)
		Events.dealt_damage.emit(dmg)
		hit_any = true
	if hit_any:
		Fx.hitstop(a["hitstop"])
		Fx.shake.emit(a["shake"] * 2.0, 0.15)


# --- Aktiiviset taidot ------------------------------------------------------

func _use_active(slot: int) -> void:
	var ids := run.skills.active_ids()
	if slot >= ids.size():
		return
	var id: String = ids[slot]
	var a: Dictionary = run.defs[id]["active"]
	if float(_cooldowns.get(id, 0.0)) > 0.0:
		return
	if vitals.mp < float(a["mp"]):
		Events.message.emit("[MP ei riitä.]", "warn")
		return
	if vitals.stamina < float(a["stamina"]):
		return
	if float(a["mp"]) > 0.0:
		vitals.spend_mp(a["mp"])
		Events.counter.emit("mp_spent", a["mp"])
	if float(a["stamina"]) > 0.0:
		vitals.spend_stamina(a["stamina"])
	_cooldowns[id] = a["cooldown"]
	Events.counter.emit("use_" + id, 1.0)
	var scale := 1.0 + float(a["scale_per_level"]) * (run.skills.level(id) - 1)
	var eff: Dictionary = a["effect"]
	match eff["type"]:
		"burst":
			_effect_burst(eff, scale)
		"buff":
			_effect_buff(eff, scale)
		"lunge":
			_effect_lunge(eff, scale)


func _effect_burst(eff: Dictionary, scale: float) -> void:
	var radius: float = eff["radius"]
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var d := global_position.distance_to(e.global_position)
		if d <= radius + e.body_radius:
			var dmg := _damage_roll(float(eff["damage"]) * scale, true)
			e.take_hit(dmg, global_position, float(eff["knockback"]) * scale, true, false)
			Events.dealt_damage.emit(dmg)
			any = true
	_noise_override = DataDB.balance["noise"]["combat"] * 1.3
	_noise_override_t = 0.8
	Fx.shake.emit(0.16, 0.3)
	if any:
		Fx.hitstop(0.08)
	# Näkyvä rengas
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.8, 0.4, 0.7)
	m.emission_enabled = true
	m.emission = Color(1, 0.6, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	get_parent().add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.1, 0)
	ring.scale = Vector3(0.3, 0.3, 0.3)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.3)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(ring.queue_free)


func _effect_buff(eff: Dictionary, scale: float) -> void:
	var mods := {}
	for k in eff["mods"]:
		mods[k] = float(eff["mods"][k]) * scale
	_buffs.append({"mods": mods, "until": _clock + float(eff["time"])})
	_refresh_derived()
	_flash(Color(1.0, 0.7, 0.2))


func _effect_lunge(eff: Dictionary, scale: float) -> void:
	var target := _nearest_enemy(7.0)
	if target != null:
		var to := target.global_position - global_position
		to.y = 0.0
		facing = atan2(-to.x, -to.z)
	else:
		var dir := _input_dir_world()
		if dir != Vector3.ZERO:
			facing = atan2(-dir.x, -dir.z)
	_skill_def = {"speed": eff["speed"], "time": eff["time"], "damage": float(eff["damage"]) * scale, "knockback": float(eff["knockback"]) * scale}
	_skill_dir = forward()
	_skill_t = 0.0
	_skill_hit = false
	state = State.SKILL
	_noise_override = DataDB.balance["noise"]["combat"]
	_noise_override_t = 0.5


func _tick_skill(delta: float) -> void:
	_skill_t += delta
	velocity.x = _skill_dir.x * float(_skill_def["speed"])
	velocity.z = _skill_dir.z * float(_skill_def["speed"])
	if not _skill_hit:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_dead:
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			if to.length() <= 1.1 + e.body_radius:
				_skill_hit = true
				var sneak := _is_sneak_attack(e)
				var dmg := _damage_roll(_skill_def["damage"], true)
				if sneak:
					dmg *= float(combat["sneak_attack_mult"]) + mod("sneak_attack_mult")
					Events.sneak_attack.emit()
				e.take_hit(dmg, global_position, _skill_def["knockback"], true, sneak)
				Events.dealt_damage.emit(dmg)
				Fx.hitstop(0.08)
				Fx.shake.emit(0.1, 0.2)
				break
	if _skill_t >= float(_skill_def["time"]) or _skill_hit:
		state = State.MOVE


# --- Arviointi --------------------------------------------------------------

func _appraise_target() -> Enemy:
	var cam_pos := _camera.global_position
	var cam_fwd := -_camera.global_transform.basis.z
	var best: Enemy = null
	var best_score := -1.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var chest: Vector3 = e.global_position + Vector3(0, 0.9, 0)
		var to := chest - cam_pos
		var dist := to.length()
		if dist > 16.0:
			continue
		var align := cam_fwd.dot(to / dist)
		if align < cos(deg_to_rad(28.0)):
			continue
		var q := PhysicsRayQueryParameters3D.create(cam_pos, chest, 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		if align > best_score:
			best_score = align
			best = e
	return best


func aimed_enemy() -> Enemy:
	return _appraise_target()


func _appraise() -> void:
	if _appraise_cd > 0.0:
		return
	_appraise_cd = 0.6
	var lvl := int(mod("appraisal_level"))
	if lvl <= 0:
		return
	var target := _appraise_target()
	if target != null:
		Events.appraisal_report.emit(target.appraise_lines(lvl))
		Events.appraised.emit(target.monster_id)
	else:
		Events.appraisal_report.emit(_self_lines(lvl))
		Events.counter.emit("appraisals", 1.0)


func _self_lines(lvl: int) -> Array:
	var lines: Array = [str(cfg["form_name"])]
	if lvl >= 2:
		lines.append("Taso %d   ·   HP %d / %d   ·   MP %d / %d   ·   Stamina %d / %d" % [run.progression.level, vitals.hp, vitals.max_hp, vitals.mp, vitals.max_mp, vitals.stamina, vitals.max_stamina])
	if lvl >= 3:
		lines.append("Hyökkäys %.1f   ·   Puolustus %.1f   ·   Nopeus %.1f   ·   Taikavoima %.1f" % [run.stat("attack"), run.stat("defense"), run.stat("speed"), run.stat("magic")])
	if lvl >= 4:
		lines.append("Kokemus %d / %d   ·   Taitopisteet %d   ·   Taitoja %d" % [run.progression.xp, run.progression.xp_needed(), run.progression.skill_points, run.skills.owned.size()])
	return lines


# --- Väistö -----------------------------------------------------------------

func _dodge_cost() -> float:
	return float(cfg["dodge_cost"]) * maxf(0.3, 1.0 + mod("dodge_cost_mult"))


func _start_dodge() -> void:
	if not vitals.spend_stamina(_dodge_cost()):
		return
	var dir := _input_dir_world()
	if dir == Vector3.ZERO:
		dir = -forward()  # askel taaksepäin
	else:
		facing = atan2(-dir.x, -dir.z)
	_dodge_dir = dir
	_dodge_t = 0.0
	_last_dodge_clock = _clock
	state = State.DODGE
	_buffered = ""
	Events.dodged.emit()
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
	return state == State.DEAD or (state == State.DODGE and _dodge_t < float(cfg["dodge_iframes"]) + mod("dodge_iframes_add"))


# --- Vahinko ----------------------------------------------------------------

func take_hit(amount: float, from_pos: Vector3, knockback: float, source: String, type: String = "physical") -> void:
	if is_invulnerable():
		if state == State.DODGE:
			Events.avoided_hit.emit()
			DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.7, 0), "Väistö", "avoid")
		return
	var resist := clampf(mod("resist_" + type), 0.0, 0.8)
	var final := amount * (1.0 - resist) / _defense_mult()
	final = maxf(final, amount * float(combat["min_damage_taken_mult"]))
	vitals.damage(final)
	Events.took_damage.emit(type, final)
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.7, 0), DamageNumber.fmt(final), "taken")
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
