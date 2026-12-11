class_name DrainThread
extends Node3D
## The running part of Life Drain: draws the wisps and moves health from `target` to `player` in small bites.

var player: Player
var target: Enemy
var eff: Dictionary
var damage := 0.0
var _t := 0.0
var _next := 0.0
var _motes: DrainMotes


func _ready() -> void:
	_motes = DrainMotes.new()
	add_child(_motes)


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
	_motes.flow(from, to, delta)
	_next -= delta
	if _next <= 0.0:
		_next = float(eff["tick"])
		target.take_hit(damage, player.global_position, 0.0, true, false, false, player)
		Events.dealt_damage.emit(damage)
		player.vitals.heal(damage * float(eff["heal_mult"]))
