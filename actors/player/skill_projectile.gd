class_name SkillProjectile
extends Node3D
## The player's thrown power (fireball, venom spit): flies straight, stops at the first wall or enemy and reports where.

signal struck(at: Vector3, enemy: Enemy)

var velocity := Vector3.ZERO
var color := Color.WHITE
var radius := 0.16
var glow_light := false
var _life := 1.6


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
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	m.material_override = mat
	add_child(m)
	if glow_light:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 2.2
		light.omni_range = 9.0
		add_child(light)


func _physics_process(delta: float) -> void:
	_life -= delta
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
