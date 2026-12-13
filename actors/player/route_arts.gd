class_name RouteArts
extends RefCounted
## The player's versions of the cave's own abilities (skills.json: earth_spikes, life_drain, fire_wall, void_step, play_dead).
## Each is learned by living through the enemy version; see EnemyArt.lesson and survival.json -> lessons.


static func earth_spikes(p: Player, eff: Dictionary, scale: float) -> void:
	var aim := p._ground_aim(float(eff["length"]))
	var dir: Vector3 = aim["direction"]
	var from := p.global_position
	var length := float(eff["length"])
	var width := float(eff["width"])
	var damage := (float(eff["damage"]) + p.run.stat("attack") * float(eff["attack_scale"])) * scale
	p.facing = atan2(-dir.x, -dir.z)
	_pose(p, "Punch_Cross", 1.0, float(eff["windup"]))
	Sfx.play_at("hit_stone", from, 2.0, 0.0, 0.6)
	var mark := p._make_signature_zone(from, length, atan(width * 0.5 / length), p.facing, Color(0.55, 0.45, 0.3))
	var tw := mark.create_tween()
	tw.tween_method(mark.set_progress, 0.0, 1.0, float(eff["windup"]))
	tw.tween_callback(func() -> void:
		mark.queue_free()
		if p.state == Player.State.DEAD:
			return
		EnemyArt.erupt_row(p.get_parent(), from, dir, 0.7, length, width, float(eff["hold_s"]))
		Fx.shake.emit(0.15, 0.3)
		for n in p.get_tree().get_nodes_in_group("enemies"):
			var e := n as Enemy
			if e == null or e.is_dead:
				continue
			var to := e.global_position - from
			var along := to.x * dir.x + to.z * dir.z
			var side := absf(to.x * dir.z - to.z * dir.x)
			if along > 0.0 and along <= length + e.body_radius and side <= width * 0.5 + e.body_radius and absf(to.y) < 1.6:
				e.take_hit(damage, from, float(eff["knockback"]), true, false, false, p)
				Events.dealt_damage.emit(damage))
	_loud(p, 1.2)


## A drain on one living creature: it hurts them and mends you until you move out of reach, dodge or are struck down.
static func life_drain(p: Player, eff: Dictionary, scale: float) -> bool:
	var from := p.global_position + Vector3.UP * p.body_height() * 0.7
	var e := p._aim_enemy(float(eff["range"]), from)
	if e == null or not has_blood(e):
		DamageNumber.spawn(p.get_parent(), p.global_position + Vector3(0, 1.9, 0), "No blood there" if e != null else "No target", "avoid")
		return false
	var thread := DrainThread.new()
	thread.player = p
	thread.target = e
	thread.eff = eff
	thread.damage = (float(eff["damage"]) + p.run.stat("magic") * float(eff["magic_scale"])) * scale
	p.get_parent().add_child(thread)
	_pose(p, "Punch_Cross", 0.8, 0.4)
	Sfx.play_at("hit_spirit", from, 2.0, 0.0, 0.6)
	return true


static func has_blood(e: Enemy) -> bool:
	var families: Dictionary = DataDB.survival["impact"]["families"]
	return str(families.get(e.family(), DataDB.survival["impact"]["default"])) in ["flesh", "shell"]


static func fire_wall(p: Player, eff: Dictionary, scale: float) -> void:
	var aim := p._ground_aim(float(eff["range"]))
	var dir: Vector3 = aim["direction"]
	var centre: Vector3 = aim["land"]
	var side := Vector3(-dir.z, 0, dir.x)
	var count := int(eff["patches"])
	var damage := (float(eff["damage"]) + p.run.stat("magic") * float(eff["magic_scale"])) * scale
	var space := p.get_world_3d().direct_space_state
	var a := {"radius": eff["radius"], "hold_s": eff["hold_s"], "tick_s": eff["tick_s"]}
	var first: GroundPatch = null
	for i in count:
		var at := centre + side * (i - (count - 1) * 0.5) * float(eff["spacing"])
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at + Vector3(0, -2.5, 0), 1))
		if not hit.is_empty():
			var patch := GroundPatch.lay(p.get_parent(), hit["position"], "firewall", a, damage, "", p)
			if first == null:
				first = patch
	var line := PackedVector3Array()
	var half := count * float(eff["spacing"]) * 0.5
	var pieces := ceili(half * 2.0 / 0.4)
	for i in pieces + 1:
		var at := centre + side * lerpf(-half, half, float(i) / pieces)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at + Vector3(0, -2.5, 0), 1))
		if not hit.is_empty():
			line.append(hit["position"])
	if first != null and line.size() > 1:
		FireCurtain.raise(first, line, float(eff["hold_s"]))
	p.facing = atan2(-dir.x, -dir.z)
	_pose(p, "Punch_Cross", 1.5, 0.35)
	_loud(p, 1.0)


## A short step through nothing toward the crosshair. Whatever was chasing keeps looking where you were.
static func void_step(p: Player, eff: Dictionary, scale: float) -> bool:
	var aim := p._ground_aim(float(eff["range"]) * minf(scale, 1.5))
	var from := p.global_position
	var to: Vector3 = aim["land"]
	var floor_hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3(0, 0.5, 0), to + Vector3(0, -1.5, 0), 1))
	if floor_hit.is_empty() or from.distance_to(to) < 1.0 or from.y - to.y > 3.0:
		DamageNumber.spawn(p.get_parent(), from + Vector3(0, 1.9, 0), "No footing", "avoid")
		return false
	Flipbook.once(p.get_parent(), "shadow_puff", p.body_height() * 2.2, from + Vector3(0, p.body_height() * 0.5, 0))
	p.global_position = (floor_hit["position"] as Vector3) + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	Flipbook.once(p.get_parent(), "shadow_puff", p.body_height() * 2.2, p.global_position + Vector3(0, p.body_height() * 0.5, 0))
	Sfx.play_at("hit_spirit", p.global_position, 0.0, 0.0, 1.8)
	p.slipped_t = 4.0
	for n in p.get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and not e.is_giant and e.is_aware_of_player():
			e.lose_track(from)
	return true


static func play_dead(p: Player, eff: Dictionary, scale: float) -> void:
	p.feign_death(float(eff["time"]) * scale)
	for n in p.get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and e.is_aware_of_player() and e.can_be_fooled():
			e.forget_player()


static func _pose(p: Player, anim: String, speed: float, lock: float) -> void:
	p.stand_up()
	p._play(anim, speed, 0.05, true)
	p._anim_lock = lock


static func _loud(p: Player, mult: float) -> void:
	p._noise_override = float(DataDB.balance["noise"]["combat"]) * mult
	p._noise_override_t = 0.8
