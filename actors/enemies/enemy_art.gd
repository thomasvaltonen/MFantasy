class_name EnemyArt
extends RefCounted
## The longer enemy abilities (data/survival.json -> advantages): ground spikes, burrowing, life drain, webbing, burning
## ground, shard volleys and a skeleton that rebuilds itself. Each has a warning
## that shows on the ground or on the creature, and a way out. The Enemy owns the state (S.ADV) and calls begin/tick/clear.

const KINDS := ["spikes", "burrow", "drain", "web", "embers", "volley", "reknit"]
const SILK := Color(0.82, 0.84, 0.86)
const FIRE := Color(1.0, 0.45, 0.08)
const SHARD := Color(0.45, 0.8, 1.0)
const STONE := Color(0.34, 0.31, 0.27)
const SOIL := Color(0.2, 0.14, 0.09)
const BLOOD := Color(0.85, 0.08, 0.1)

var e: Enemy
var kind := ""
var _t := 0.0
var _phase := 0
var _dir := Vector3.ZERO
var _zone: AttackZone
var _node: Node3D          ## mound or thread
var _tick := 0.0
var _layer := 0
var _model_y := 0.0
var _aim := Vector3.ZERO    ## where a web or embers will land


func _init(owner: Enemy) -> void:
	e = owner


func begin(p_kind: String, a: Dictionary) -> void:
	clear()
	kind = p_kind
	_t = 0.0
	_phase = 0
	_dir = Vector3.ZERO
	_model_y = e._model.position.y
	match kind:
		"spikes":
			DamageNumber.spawn(e.get_parent(), e._head(), "GROUND SPIKES", "heavy")
			var length := float(a["length"])
			_zone = _ground_zone(e.global_position, length, atan(float(a["width"]) * 0.5 / length))
			_zone.rotation.y = e._facing
			Sfx.play_at("roar", e.global_position, 0.0, 0.2, 0.8)
		"burrow":
			DamageNumber.spawn(e.get_parent(), e._head(), "BURROWS", "heavy")
			e.create_tween().tween_property(e._model, "position:y", _model_y - e.body_height, float(a["telegraph_s"]))
			AbilityFx.burst(e.get_parent(), e.global_position + Vector3(0, 0.1, 0), SOIL, 22, 3.0, 0.1)
			Sfx.play_at("step_gravel", e.global_position, 6.0, 0.0, 0.7)
		"drain":
			DamageNumber.spawn(e.get_parent(), e._head(), "DRAINS LIFE", "heavy")
			_node = _thread()
			Sfx.play_at("voice_wraith", e.global_position, 4.0, 0.0, 0.8)
		"web", "embers":
			DamageNumber.spawn(e.get_parent(), e._head(), "SPINS A WEB" if kind == "web" else "THROWS EMBERS", "heavy")
			_aim = e._player.global_position
			_zone = _ground_zone(_aim, float(a["radius"]), PI)
			_zone.drape(PI, float(a["radius"]))
			Sfx.play_at("spit_venom" if kind == "web" else "cast_fire", e.global_position, 2.0, 0.1)
		"volley":
			DamageNumber.spawn(e.get_parent(), e._head(), "SHARDS", "heavy")
			Sfx.play_at("hit_spirit", e.global_position, 4.0, 0.0, 1.5)
		"reknit":
			DamageNumber.spawn(e.get_parent(), e._head(), "STRIKE THE BONES", "heavy")
			e._em.play("death", 1.4, 0.08, true)
			AbilityFx.burst(e.get_parent(), e.global_position + Vector3(0, 0.4, 0), SILK, 24, 3.5, 0.09)
			Sfx.play_at("hit_bone", e.global_position, 4.0, 0.0, 0.7)


## Returns after setting the enemy's next state when the ability is over.
func tick(delta: float, a: Dictionary) -> void:
	_t += delta
	match kind:
		"spikes":
			_tick_spikes(delta, a)
		"burrow":
			_tick_burrow(delta, a)
		"drain":
			_tick_drain(delta, a)
		"web", "embers":
			_tick_patch(delta, a)
		"volley":
			_tick_volley(delta, a)
		"reknit":
			_tick_reknit(delta, a)


## Removes everything that belongs to a running ability; safe to call at any time (interrupts, death).
func clear() -> void:
	if _zone != null and is_instance_valid(_zone):
		_zone.queue_free()
	_zone = null
	if _node != null and is_instance_valid(_node):
		_node.queue_free()
	_node = null
	if kind == "burrow" and e.buried:
		_surface()
	elif kind == "burrow":
		e._model.position.y = _model_y
	kind = ""


func _finish(recover_delay := 0.0) -> void:
	clear()
	e._end_adv()
	e._t = -recover_delay


# --- Ground spikes ---------------------------------------------------------------------------------------------------

func _tick_spikes(delta: float, a: Dictionary) -> void:
	var tele := float(a["telegraph_s"])
	var length := float(a["length"])
	e._stop(delta)
	if _t < tele * 0.65:
		e._face_player(delta, 8.0)
		_zone.rotation.y = e._facing
		_zone.set_progress(_t / tele)
		return
	if _dir == Vector3.ZERO:   # the line is fixed: now step aside
		_dir = e.forward()
		_zone.drape(atan(float(a["width"]) * 0.5 / length), length)
		Sfx.play_at("hit_stone", e.global_position, 4.0, 0.0, 0.6)
	_zone.set_progress(_t / tele)
	if _t < tele:
		return
	erupt_row(e.get_parent(), e.global_position, _dir, e.body_radius + 0.4, length, float(a["width"]), float(a["hold_s"]))
	var p := e._player
	var to := p.global_position - e.global_position
	var along := to.x * _dir.x + to.z * _dir.z
	var side := absf(to.x * _dir.z - to.z * _dir.x)
	var caught := along > 0.0 and along <= length and side <= float(a["width"]) * 0.5 + p.body_radius() and absf(to.y) < 1.4 and e._has_los_to_player()
	lesson("spikes", not caught)
	if caught:
		p.take_hit(e.damage_value() * float(a["damage_mult"]), e.global_position, float(e.cfg["knockback"]), str(e.cfg["name"]))
	Fx.shake.emit(0.18, 0.35)
	_finish()


## A row of stone spikes that burst up one after another and sink again after `hold` seconds.
static func erupt_row(host: Node3D, from: Vector3, dir: Vector3, start: float, length: float, width: float, hold: float) -> void:
	var space := host.get_world_3d().direct_space_state
	var mat := StandardMaterial3D.new()
	mat.albedo_color = STONE
	mat.emission_enabled = true
	mat.emission = STONE * 0.35
	var d := start
	var i := 0
	while d < length:
		var at := from + dir * d + Vector3(-dir.z, 0, dir.x) * (width * 0.3 * (1.0 if i % 2 == 0 else -1.0))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at + Vector3(0, -1.8, 0), 1))
		d += 0.55
		i += 1
		if hit.is_empty():
			continue
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.22
		cone.height = 0.8 + 0.35 * (i % 3)
		cone.radial_segments = 5
		cone.rings = 0
		spike.mesh = cone
		spike.material_override = mat
		host.add_child(spike)
		var floor_at: Vector3 = hit["position"]
		spike.global_position = floor_at + Vector3(0, -cone.height, 0)
		spike.rotation = Vector3(dir.z * 0.3, float(i), -dir.x * 0.3)   # leaning away from the caster
		var tw := spike.create_tween()
		tw.tween_interval(0.03 * i)
		tw.tween_property(spike, "global_position", floor_at + Vector3(0, cone.height * 0.42, 0), 0.08)
		tw.tween_interval(hold)
		tw.tween_property(spike, "global_position", floor_at + Vector3(0, -cone.height, 0), 0.4)
		tw.tween_callback(spike.queue_free)


# --- Burrow ----------------------------------------------------------------------------------------------------------

func _tick_burrow(delta: float, a: Dictionary) -> void:
	var p := e._player
	var to := p.global_position - e.global_position
	var flat := Vector3(to.x, 0, to.z)
	if _phase == 0:   # digging in: still open to a blow
		e._stop(delta)
		if _t >= float(a["telegraph_s"]):
			_phase = 1
			_t = 0.0
			e.buried = true
			_layer = e.collision_layer
			e.collision_layer = 0
			e._model.visible = false
			_node = _mound()
	elif _phase == 1:   # the mound hunts
		var dir := flat.normalized()
		e.velocity.x = dir.x * float(a["speed"])
		e.velocity.z = dir.z * float(a["speed"])
		e._facing = atan2(-dir.x, -dir.z)
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.16
			AbilityFx.burst(e.get_parent(), e.global_position + Vector3(0, 0.08, 0), SOIL, 5, 2.0, 0.08)
			Sfx.play_at("step_gravel", e.global_position, 4.0, 0.0, 0.8)
		var ahead := e.global_position + dir * 0.7
		var drop := e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ahead + Vector3(0, 0.6, 0), ahead + Vector3(0, -1.5, 0), 1)).is_empty()
		if flat.length() < 0.7 or drop or _t >= float(a["travel_s"]):
			_phase = 2
			_t = 0.0
			_zone = _ground_zone(e.global_position, float(a["radius"]), PI)
			_zone.drape(PI, float(a["radius"]))
	else:   # the ground bulges: move off the mark
		e.velocity.x = 0.0
		e.velocity.z = 0.0
		_zone.set_progress(_t / float(a["warn_s"]))
		if _t < float(a["warn_s"]):
			return
		_surface()
		AbilityFx.burst(e.get_parent(), e.global_position + Vector3(0, 0.2, 0), SOIL, 34, 6.0, 0.13)
		Sfx.play_at("hit_heavy", e.global_position, 4.0, 0.0)
		Fx.shake.emit(0.15, 0.3)
		if flat.length() <= float(a["radius"]) + p.body_radius() and absf(to.y) < 1.4:
			p.take_hit(e.damage_value() * float(a["damage_mult"]), e.global_position, float(e.cfg["knockback"]) * 1.4, str(e.cfg["name"]))
		_finish(0.7)   # slow to recover: the moment to strike back


func _surface() -> void:
	e.buried = false
	e.collision_layer = _layer
	e._model.visible = true
	e._model.position.y = _model_y


# --- Life drain ------------------------------------------------------------------------------------------------------

func _tick_drain(delta: float, a: Dictionary) -> void:
	var p := e._player
	var tele := float(a["telegraph_s"])
	e._stop(delta)
	e._face_player(delta, 6.0)
	var from := e.global_position + Vector3(0, e.body_height * 0.65, 0) + e.forward() * e.body_radius
	var to := p.global_position + Vector3(0, p.body_height() * 0.6, 0)
	_lay_thread(from, to, 0.02 + 0.05 * float(_t >= tele))
	var broken := from.distance_to(to) > float(a["break_range"]) or not e._has_los_to_player()
	if broken:
		lesson("drain", true)
		DamageNumber.spawn(e.get_parent(), e._head(), "BROKEN", "avoid")
		_finish()
		return
	if _t < tele:
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = float(a["tick_s"])
		var taken := e.damage_value() * float(a["damage_mult"])
		p.take_hit(taken, e.global_position, 0.0, str(e.cfg["name"]), "magic", false)
		e.hp = minf(e.max_hp, e.hp + taken * float(a["heal_mult"]))
		AbilityFx.burst(e.get_parent(), to, BLOOD, 8, 2.0, 0.07)
		Sfx.play_at("hit_spirit", to, 2.0, 0.0, 0.6)
	if _t >= tele + float(a["duration_s"]):
		lesson("drain", false)
		_finish()


# --- Webbing and burning ground ----------------------------------------------------------------------------------

## The mark stays where the player stood when it began: stepping off it is the whole answer.
func _tick_patch(delta: float, a: Dictionary) -> void:
	var tele := float(a["telegraph_s"])
	e._stop(delta)
	e._face_player(delta, 6.0)
	_zone.set_progress(_t / tele)
	if _t < tele:
		return
	if kind == "embers":
		var off := e._player.global_position - _aim
		lesson("embers", Vector2(off.x, off.z).length() > float(a["radius"]))
	GroundPatch.lay(e.get_parent(), _aim, kind, a, e.damage_value() * float(a.get("damage_mult", 0.0)), str(e.cfg["name"]), e._player)
	_finish()


func _tick_volley(delta: float, a: Dictionary) -> void:
	var tele := float(a["telegraph_s"])
	e._stop(delta)
	if _t < tele * 0.7:
		e._face_player(delta, 8.0)
		return
	if _dir == Vector3.ZERO:
		_dir = e._player.global_position - e.global_position
		_dir = Vector3(_dir.x, 0, _dir.z).normalized()
	if _t < tele:
		return
	var from := e.global_position + Vector3(0, 0.9 * float(e.cfg.get("scale", 1.0)), 0)
	for k in [-1, 0, 1]:
		EnemyProjectile.launch(e.get_parent(), from, _dir.rotated(Vector3.UP, deg_to_rad(float(a["spread_deg"]) * k)), float(a["projectile_speed"]), e.damage_value() * float(a["damage_mult"]), str(e.cfg["name"]), e._player, SHARD)
	_finish()


# --- Reknit ------------------------------------------------------------------------------------------------------

func _tick_reknit(delta: float, a: Dictionary) -> void:
	e._stop(delta)
	_tick -= delta
	if _tick <= 0.0:   # the bones stir more as the moment nears
		var near := clampf(_t / float(a["down_s"]), 0.0, 1.0)
		_tick = lerpf(0.9, 0.2, near)
		AbilityFx.burst(e.get_parent(), e.global_position + Vector3(0, 0.15, 0), SILK, 4 + int(near * 8.0), 1.6, 0.06)
		Sfx.play_at("hit_bone", e.global_position, -4.0, 0.0, 1.1 + near * 0.5)
	if _t < float(a["down_s"]):
		return
	e.hp = e.max_hp * float(a["hp_frac"])
	DamageNumber.spawn(e.get_parent(), e._head(), "RISES AGAIN", "heavy")
	e._em.play("idle", 1.0, 0.35, true)
	_finish(0.4)


# --- What the player takes from it -----------------------------------------------------------------------------------

## Living through an ability teaches it (skills.json `learn`): getting clear teaches far more than being caught.
static func lesson(art: String, escaped: bool) -> void:
	var cfg: Dictionary = DataDB.survival["lessons"]
	if cfg["arts"].has(art):
		Events.counter.emit("lesson_" + art, float(cfg["escaped"] if escaped else cfg["caught"]))


## Killing one of the creatures that has an ability teaches a little of it too.
static func lesson_from_kill(species: String) -> void:
	var cfg: Dictionary = DataDB.survival["lessons"]
	for art in cfg["arts"]:
		if species in cfg["arts"][art]:
			Events.counter.emit("lesson_" + art, float(cfg["kill"]))


# --- Shared visuals --------------------------------------------------------------------------------------------------

func _ground_zone(at: Vector3, radius: float, half_angle: float) -> AttackZone:
	var z := AttackZone.create(radius, half_angle)
	e.get_parent().add_child(z)
	z.top_level = true
	z.global_position = at + Vector3(0, 0.06, 0)
	z.set_strength(0.55)
	return z


func _mound() -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.4, 0.24)   # paler than the floor, or the mound is lost in the dark
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.19, 0.09)
	for i in 9:
		var clod := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.5, 0.34 + 0.1 * (i % 3), 0.45)
		clod.mesh = prism
		clod.material_override = mat
		var ang := TAU * i / 9.0
		clod.position = Vector3(cos(ang), 0.0, sin(ang)) * (0.0 if i == 0 else 0.42) + Vector3(0, 0.14, 0)
		clod.rotation.y = ang
		root.add_child(clod)
	e.add_child(root)
	return root


func _thread() -> Node3D:
	var thread := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	thread.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = BLOOD
	thread.material_override = mat
	thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.get_parent().add_child(thread)
	thread.visible = false
	return thread


func _lay_thread(from: Vector3, to: Vector3, thick: float) -> void:
	var span := to - from
	if _node == null or span.length() < 0.05:
		return
	var up := Vector3.UP if absf(span.normalized().y) < 0.95 else Vector3.RIGHT
	var pulse := thick * (1.0 + 0.35 * sin(_t * 18.0))
	_node.visible = true
	_node.global_transform = Transform3D(Basis.looking_at(span, up).scaled_local(Vector3(pulse, pulse, span.length())), from + span * 0.5)
