class_name EnemyProjectile
extends Node3D
## Kaukohyökkäyksen ammus: hidas, väistettävissä liikkumalla ja pysähtyy esteeseen (suoja on vastakeino).

var velocity := Vector3.ZERO
var damage := 5.0
var source := ""
var _life := 3.5
var _target: Node3D


static func launch(parent: Node, from: Vector3, dir: Vector3, speed: float, dmg: float, p_source: String, target: Node3D) -> EnemyProjectile:
	var p := EnemyProjectile.new()
	p.velocity = dir.normalized() * speed
	p.damage = dmg
	p.source = p_source
	p._target = target
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.9, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.9, 0.25)
	mat.emission_energy_multiplier = 2.2
	m.material_override = mat
	add_child(m)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var step := velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		queue_free()   # osui seinään: suoja pysäyttää
		return
	global_position += step
	if _target != null and is_instance_valid(_target) and _target.global_position.distance_to(global_position + Vector3(0, 0.0, 0)) < 0.9 and _target.has_method("take_hit"):
		_target.take_hit(damage, global_position - velocity.normalized(), 3.0, source)
		queue_free()
