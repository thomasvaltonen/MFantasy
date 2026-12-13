class_name EnemyProjectile
extends Node3D
## Kaukohyökkäyksen ammus: hidas, väistettävissä liikkumalla ja pysähtyy esteeseen (suoja on vastakeino).

var velocity := Vector3.ZERO
var damage := 5.0
var source := ""
var _life := 3.5
var _target: Node3D
var tint := Color.WHITE
var sheet := "venom_loop"
var fall := 0.0


var shooter: Enemy   ## who fired it, when an enemy did


static func launch(parent: Node, from: Vector3, dir: Vector3, speed: float, dmg: float, p_source: String, target: Node3D, p_tint := Color.WHITE, p_sheet := "venom_loop") -> EnemyProjectile:
	var p := EnemyProjectile.new()
	p.tint = p_tint
	p.sheet = p_sheet
	p.velocity = dir.normalized() * speed
	p.damage = dmg
	p.source = p_source
	p._target = target
	parent.add_child(p)
	p.global_position = from
	return p


## Arcs under `gravity` and still comes down about where the target stood when it left.
func lob(gravity: float) -> void:
	if _target == null:
		return
	var to := _target.global_position + Vector3(0, 0.5, 0) - global_position
	var t := Vector2(to.x, to.z).length() / velocity.length()
	if t <= 0.0:
		return
	fall = gravity
	velocity.y = to.y / t + gravity * t * 0.5


func _ready() -> void:
	Flipbook.spawn(self, sheet, 1.2 if sheet == "crystal_shard" else 0.7).material.albedo_color = tint


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		_end()
		return
	velocity.y -= fall * delta
	var step := velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		_end()   # osui seinään: suoja pysäyttää
		return
	global_position += step
	if _target != null and is_instance_valid(_target) and _target.global_position.distance_to(global_position + Vector3(0, 0.0, 0)) < 0.9 and _target.has_method("take_hit"):
		_target.take_hit(damage, global_position - velocity.normalized(), 3.0, source)
		if is_instance_valid(shooter):
			shooter.landed_blow()
		_end()


func _end() -> void:
	if sheet == "crystal_shard":
		Flipbook.once(get_parent(), "shard_burst", 1.6, global_position, 26.0)
	queue_free()
