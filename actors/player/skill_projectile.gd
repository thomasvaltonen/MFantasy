class_name SkillProjectile
extends Node3D
## The player's thrown power (fireball, venom spit): flies straight, stops at the first wall or enemy and reports where.

signal struck(at: Vector3, enemy: Enemy)

var velocity := Vector3.ZERO
var color := Color.WHITE
var radius := 0.16
var glow_light := false
var _life := 1.6
var fall := 0.0            ## downward acceleration; zero flies straight
var hold := 0.0            ## seconds it gathers in the hand before it leaves
var _anchor := Callable()
var _aim := Vector3.ZERO
var _speed := 0.0


static func launch(parent: Node, from: Vector3, to: Vector3, speed: float, p_color: Color, p_light := false) -> SkillProjectile:
	var p := SkillProjectile.new()
	var dir := (to - from).normalized()
	p.velocity = dir * speed
	p.color = p_color
	p.glow_light = p_light
	p.radius = 0.24 if p_light else 0.14
	parent.add_child(p)
	p.global_position = from
	return p


## Arcs under `gravity` so that it still comes down on `to`.
func lob(to: Vector3, gravity: float) -> void:
	fall = gravity
	var t := global_position.distance_to(to) / velocity.length()
	velocity = (to - global_position) / t + Vector3.UP * gravity * t * 0.5


## Forms at `anchor` (the casting hand), then leaves it toward `to`.
func gather(anchor: Callable, seconds: float, to: Vector3) -> void:
	_anchor = anchor
	hold = seconds
	_aim = to
	_speed = velocity.length()
	global_position = anchor.call()
	scale = Vector3.ONE * 0.35


## The short light of a burst.
static func flash(parent: Node, at: Vector3, tint: Color) -> void:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 5.0
	light.omni_range = 11.0
	parent.add_child(light)
	light.global_position = at
	var fade := light.create_tween()
	fade.tween_property(light, "light_energy", 0.0, 0.45)
	fade.tween_callback(light.queue_free)


func _ready() -> void:
	add_to_group("skill_projectiles")
	Flipbook.spawn(self, "fireball_loop" if glow_light else "venom_loop", radius * 4.5)
	if glow_light:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 2.2
		light.omni_range = 9.0
		add_child(light)
		add_child(_trail())


## Embers shed behind the fireball.
func _trail() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.amount = 36
	p.lifetime = 0.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.07
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, 1.0, 0)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var bit := SphereMesh.new()
	bit.radius = 0.022
	bit.height = 0.044
	bit.radial_segments = 4
	bit.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.5, 0.1)
	bit.material = mat
	p.mesh = bit
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _physics_process(delta: float) -> void:
	if hold > 0.0:
		hold -= delta
		global_position = _anchor.call()
		scale = Vector3.ONE * clampf(1.0 - hold * 5.0, 0.35, 1.0)
		if hold <= 0.0:
			scale = Vector3.ONE
			velocity = (_aim - global_position).normalized() * _speed
		return
	_life -= delta
	velocity.y -= fall * delta
	var step := velocity * delta
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1))
	if not wall.is_empty():
		_hit(wall["position"], null)
		return
	global_position += step
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead:
			continue
		var flat := Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z)
		var h := global_position.y - e.global_position.y
		if flat.length() <= e.body_radius + radius and h >= -0.3 and h <= e.body_height + 0.3:
			_hit(global_position, e)
			return
	if _life <= 0.0:
		_hit(global_position, null)


func _hit(at: Vector3, enemy: Enemy) -> void:
	set_physics_process(false)
	struck.emit(at, enemy)
	queue_free()
