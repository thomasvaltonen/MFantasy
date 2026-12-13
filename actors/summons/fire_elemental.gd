class_name FireElemental
extends Enemy
## The player's summon. It follows the player, attacks what it is pointed at (or what is attacking), and turns the enemies that are
## after the player onto itself. It is an Enemy so that creatures can fight it, but it is not in the "enemies" group: the player's
## strikes and powers pass it by.

const LURE_RADIUS := 12.0
const GUARD_RADIUS := 9.0     ## attacks hostiles this close without being told
const FOLLOW_DIST := 3.2
const TOO_FAR := 18.0         ## left this far behind it reappears beside the player
const FOLLOW_SPEED := 6.0
const WINDUP := 0.7

var summoner: Player
var life := 30.0
var strike_damage := 10.0
var order: Enemy              ## the target the player pointed at
var _wind := 0.0
var _lure_t := 0.0
var _far_t := 0.0


static func summon(host: Node, p_region_id: String, owner_player: Player, at: Vector3, hp_value: float, damage: float, seconds: float) -> FireElemental:
	var e := FireElemental.new()
	e.monster_id = "fire_elemental"
	e.region_id = p_region_id
	e.summoner = owner_player
	e.strike_damage = damage
	e.life = seconds
	host.add_child(e)
	e.global_position = at
	e.max_hp = hp_value
	e.hp = hp_value
	e._burst(2.4)
	return e


func _ready() -> void:
	super()
	remove_from_group("enemies")
	add_to_group("summons")
	collision_mask = 1 | 4
	if summoner != null:
		add_collision_exception_with(summoner)
		summoner.add_collision_exception_with(self)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/summons/lava_texture.png")
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.55
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 1.6
	light.omni_range = 7.0
	light.position = Vector3(0, 1.0, 0)
	add_child(light)


func command(target: Enemy) -> void:
	order = target


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	life -= delta
	if life <= 0.0 or summoner == null or not is_instance_valid(summoner) or summoner.state == Player.State.DEAD:
		vanish()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	_want = Vector3.ZERO
	_lure_t -= delta
	if _lure_t <= 0.0:
		_lure_t = 0.4
		_lure()
	var target := _pick_target()
	if target != null:
		_fight(target, delta)
	else:
		_wind = 0.0
		_follow(delta)
	_step_up()
	move_and_slide()
	if _wind <= 0.0:
		state = S.HUNT if Vector2(velocity.x, velocity.z).length() > 0.3 else S.IDLE
		_check_stall(delta)
		_update_visuals(delta)
	else:
		_model.rotation.y = lerp_angle(_model.rotation.y, _facing, minf(1.0, 14.0 * delta))
	_check_left_behind(delta)


func _pick_target() -> Enemy:
	if order != null and is_instance_valid(order) and not order.is_dead:
		return order
	order = null
	var best: Enemy = null
	var best_d := GUARD_RADIUS
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead or not _hostile(e):
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _hostile(e: Enemy) -> bool:
	return e._prey == self or e.state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.ADV, S.SPECIAL]


func _fight(target: Enemy, delta: float) -> void:
	var to := target.global_position - global_position
	_facing = atan2(-to.x, -to.z)
	var reach := float(cfg["attack_range"]) + target.body_radius
	if to.length() <= reach or (_wind > 0.0 and to.length() <= reach + 0.6):
		_stop(delta)
		if _wind <= 0.0:
			_em.play("telegraph", _em.strike_at() / WINDUP, 0.1, true)
		_wind += delta
		if _wind >= WINDUP:
			_wind = 0.0
			target.take_hit(strike_damage, global_position, 3.0, true, false, false, self)
			Events.dealt_damage.emit(strike_damage)
			Flipbook.spawn(get_parent(), "fire_burst", 1.3, false, 26.0).global_position = target.global_position + Vector3.UP * target.body_height * 0.5
	else:
		_wind = 0.0
		_move_to(target.global_position, FOLLOW_SPEED, delta)


func _follow(delta: float) -> void:
	var to := summoner.global_position - global_position
	if Vector2(to.x, to.z).length() > FOLLOW_DIST:
		_move_to(summoner.global_position, FOLLOW_SPEED, delta)
	else:
		_stop(delta)


## Never makes the player wait: far behind, or stuck out of reach for a while, it reappears at their side.
func _check_left_behind(delta: float) -> void:
	var d := global_position.distance_to(summoner.global_position)
	_far_t = _far_t + delta if d > FOLLOW_DIST * 2.5 else 0.0
	if d > TOO_FAR or _far_t > 3.0:
		_far_t = 0.0
		order = null
		global_position = summoner.global_position - summoner.forward() * 1.2 + Vector3(0, 0.2, 0)
		velocity = Vector3.ZERO
		_burst(1.6)


## Enemies that are after the player turn on the elemental when it is near them. The biggest ignore it.
func _lure() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead or e.is_giant or (e._prey == self and e.state == Enemy.S.HUNT):
			continue
		if not (e.state in [S.CHASE, S.SEARCH, S.TELEGRAPH, S.RECOVER]) or global_position.distance_to(e.global_position) > LURE_RADIUS:
			continue
		e._clear_zone()
		e._set_glow(Color.BLACK)
		e._prey = self
		e._war = false
		e.state = S.HUNT
		e._t = 0.0
		e._bite_t = 0.0


func take_hit_by_enemy(amount: float, _from_pos: Vector3, _knockback: float, _attacker: Enemy = null) -> void:
	if is_dead:
		return
	hp -= amount
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, body_height, 0), DamageNumber.fmt(amount), "hit")
	if hp <= 0.0:
		vanish()


func vanish() -> void:
	if is_dead:
		return
	is_dead = true
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead or e._prey != self:
			continue
		e._prey = null
		e.state = S.IDLE
		e._t = 0.0
		if e._can_notice_player():
			e._notice()
	_burst(2.4)
	queue_free()


func _burst(size: float) -> void:
	Flipbook.spawn(get_parent(), "fire_burst", size, false, 22.0).global_position = global_position + Vector3.UP * 0.8
