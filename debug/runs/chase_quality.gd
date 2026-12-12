extends "res://debug/runs/hunt_run.gd"
## Takaa-ajon laatumittari (11.12.2026): sama paikkamerkkipelaaja kuin hunt_run, lisäksi per jahtaava vihollinen:
## nykäykset (suunnan vaihto >= 70 astetta 0,15 s välein, kun nopeus > 0,6 m/s), törmäily toisiin jahtaajiin, sokea jahti (ei näköyhteyttä), paikallaan mylläys kaukana pelaajasta.
## Käyttö: godot --headless --path . debug/runs/chase_quality.tscn -- [sekunnit] [siemen]

var _prev_head := {}
var _prev_pos := {}
var _acc := 0.0
var _q := {"chase_s": 0.0, "jerks": 0, "bump_s": 0.0, "blind_s": 0.0, "mill_s": 0.0, "search_s": 0.0, "search_still_s": 0.0, "chase_blind_clear_s": 0.0}


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _player == null:
		return
	_acc += delta
	if _acc < 0.15:
		return
	var dt := _acc
	_acc = 0.0
	var all := get_tree().get_nodes_in_group("enemies")
	for n in all:
		var e := n as Enemy
		if e == null or e.is_dead or e.get_parent() == null:
			continue
		var id := e.get_instance_id()
		var pos := e.global_position
		var chasing := e.state == Enemy.S.CHASE
		var searching := e.state == Enemy.S.SEARCH
		var moved: Vector3 = pos - (_prev_pos.get(id, pos) as Vector3)
		moved.y = 0.0
		var speed := moved.length() / dt
		_prev_pos[id] = pos
		if chasing or searching:
			var head := moved.normalized() if speed > 0.6 else Vector3.ZERO
			var ph: Vector3 = _prev_head.get(id, Vector3.ZERO)
			if chasing and head != Vector3.ZERO and ph != Vector3.ZERO and rad_to_deg(head.angle_to(ph)) >= 70.0:
				_q["jerks"] += 1
			_prev_head[id] = head
		else:
			_prev_head.erase(id)
		var dist := pos.distance_to(_player.global_position)
		if searching:
			_q["search_s"] += dt
			if speed < 0.3:
				_q["search_still_s"] += dt
		if not chasing:
			continue
		_q["chase_s"] += dt
		for m in all:
			var o := m as Enemy
			if o == null or o == e or o.is_dead or o.state != Enemy.S.CHASE:
				continue
			if pos.distance_to(o.global_position) < e.body_radius + o.body_radius + 0.25:
				_q["bump_s"] += dt
				break
		var from := pos + Vector3(0, e.body_height * 0.7, 0)
		var to := _player.global_position + Vector3(0, 1.0, 0)
		var blocked := not e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
		if blocked:
			_q["blind_s"] += dt
		elif speed < 0.3 and dist > 6.0:
			_q["mill_s"] += dt


func _report() -> void:
	var c := maxf(float(_q["chase_s"]), 0.001)
	print("QUALITY chase_s=%.0f jerks=%d jerks_per_chase_s=%.3f bump_pct=%.1f blind_pct=%.1f mill_pct=%.1f search_s=%.0f search_still_pct=%.1f" % [
		float(_q["chase_s"]), int(_q["jerks"]), float(_q["jerks"]) / c, 100.0 * float(_q["bump_s"]) / c, 100.0 * float(_q["blind_s"]) / c, 100.0 * float(_q["mill_s"]) / c,
		float(_q["search_s"]), 100.0 * float(_q["search_still_s"]) / maxf(float(_q["search_s"]), 0.001)])
	super._report()
