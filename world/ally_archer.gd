class_name AllyArcher
extends Node3D
## An ally who stands at the edge of a great beast's clearing and shoots while the fight is on. Present only once the task about the beast has been
## taken; does not move or follow the player, and never lands the killing blow.

var cfg: Dictionary = {}
var _em: EnemyModel
var _t := 2.0


func _ready() -> void:
	_em = EnemyModel.create(str(cfg["model"]), Color.WHITE, 1.0)
	add_child(_em.root)
	_em.play("idle")
	visible = _present()


func _present() -> bool:
	var id := str(cfg["quest"])
	return Quests.accepted(GameState.world, id) or Quests.claimed(GameState.world, id)


func _target() -> Enemy:
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.monster_id == str(cfg["target"]) and not e.is_dead and e.global_position.distance_to(global_position) <= float(cfg["range"]):
			return e
	return null


func _process(delta: float) -> void:
	visible = _present()
	if not visible:
		return
	var foe := _target()
	if foe == null:
		return
	var to := foe.global_position - global_position
	_em.root.rotation.y = atan2(to.x, to.z) + PI
	var fighting := foe.provoked or foe.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER]
	_t -= delta
	if not fighting or _t > 0.0:
		return
	_t = float(cfg["every_s"])
	_shoot(foe)


func _shoot(foe: Enemy) -> void:
	_em.play("telegraph", 1.4, 0.1, true)
	var arrow := MeshInstance3D.new()
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.04, 0.04, 0.8)
	arrow.mesh = shaft
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.33, 0.2)
	arrow.material_override = mat
	add_child(arrow)
	var from := global_position + Vector3(0, 1.4, 0)
	var at := foe.global_position + Vector3(0, foe.body_height * 0.6, 0)
	arrow.global_position = from
	arrow.look_at(at)
	Sfx.play_at("telegraph", global_position, -6.0, 0.1, 1.8)
	var tw := create_tween()
	tw.tween_property(arrow, "global_position", at, from.distance_to(at) / 38.0)
	tw.tween_callback(func() -> void:
		arrow.queue_free()
		if is_instance_valid(foe) and not foe.is_dead:
			var dmg := minf(float(cfg["damage"]), foe.hp - 1.0)   # viimeinen isku jää pelaajalle
			if dmg > 0.0:
				foe.take_hit(dmg, from, 0.0, false, false, false, self))
