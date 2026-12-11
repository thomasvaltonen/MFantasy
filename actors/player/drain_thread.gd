class_name DrainThread
extends MeshInstance3D
## The running part of Life Drain: draws the thread and moves health from `target` to `player` in small bites.

var player: Player
var target: Enemy
var eff: Dictionary
var damage := 0.0
var _t := 0.0
var _next := 0.0
var _motes: DrainMotes


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = EnemyArt.BLOOD
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	_motes = DrainMotes.on(self)


func _physics_process(delta: float) -> void:
	_t += delta
	if player == null or not is_instance_valid(player) or target == null or not is_instance_valid(target) or target.is_dead \
			or player.state in [Player.State.DEAD, Player.State.DODGE, Player.State.STAGGER] or _t >= float(eff["time"]):
		queue_free()
		return
	var from := target.global_position + Vector3.UP * target.body_height * 0.6
	var to := player.global_position + Vector3.UP * player.body_height() * 0.6
	var span := to - from
	if span.length() > float(eff["break_range"]):
		queue_free()
		return
	if span.length() > 0.05:
		var up := Vector3.UP if absf(span.normalized().y) < 0.95 else Vector3.RIGHT
		var thick := 0.016 * (1.0 + 0.35 * sin(_t * 18.0))
		global_transform = Transform3D(Basis.looking_at(span, up).scaled_local(Vector3(thick, thick, span.length())), from + span * 0.5)
		visible = true
		_motes.flow(from, to, delta)
	_next -= delta
	if _next <= 0.0:
		_next = float(eff["tick"])
		target.take_hit(damage, player.global_position, 0.0, true, false, false, player)
		Events.dealt_damage.emit(damage)
		player.vitals.heal(damage * float(eff["heal_mult"]))
