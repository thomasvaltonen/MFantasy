class_name GroundPatch
extends Node3D
## What a web or a handful of embers leaves on the floor (survival.json advantages web, embers). It outlives its maker.
## "firewall" is the player's own row of them (skills.json fire_wall): it burns enemies and leaves the player alone.

const WEB_SPAN := 3.16   ## the web fills this fraction of its cell: side = radius * WEB_SPAN
const FLIGHT := 0.18

var kind := "web"
var radius := 1.8
var hold := 6.0
var slow := 0.35
var tick_s := 0.5
var damage := 0.0
var source := ""
var _target: Node3D
var _t := 0.0
var _next := 0.0
var snare := 3.0
var snared := false
var _from := Vector3.INF
var _landed := false
var _glob: Node3D
var _net_node: Node3D
var _coals: Array[StandardMaterial3D] = []
var _flames: Array[Flipbook] = []
var _flame_scales: Array[Vector3] = []
var _light: OmniLight3D


static func lay(parent: Node, at: Vector3, p_kind: String, a: Dictionary, p_damage: float, p_source: String, target: Node3D) -> GroundPatch:
	var g := GroundPatch.new()
	g.kind = p_kind
	g.radius = float(a["radius"])
	g.hold = float(a["hold_s"])
	g.slow = float(a.get("slow_mult", 1.0))
	g.tick_s = float(a.get("tick_s", 0.5))
	g.damage = p_damage
	g.source = p_source
	g._target = target
	g.snare = float(a.get("snare_s", 3.0))
	g._from = a.get("from", Vector3.INF)
	g.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	parent.add_child(g)
	return g


func _ready() -> void:
	add_to_group("ground_patches")
	if kind == "web":
		if _from == Vector3.INF:
			_land()
		else:
			_throw()
		return
	if kind == "embers":
		_bed()
	Sfx.play_at("burst_fire", global_position, 2.0, 0.1)


## The silk in flight: a pale clot with threads trailing back to where it came from.
func _throw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var silk := _silk()
	_glob = Faceted.instance(Faceted.rock(0.16, rng), silk)
	_glob.top_level = true
	add_child(_glob)
	_glob.global_position = _from
	var st := Faceted.begin()
	for i in 5:
		var off := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2), rng.randf_range(0.5, 1.1))
		Faceted.add_tube(st, PackedVector3Array([Vector3.ZERO, off]), PackedFloat32Array([0.02, 0.004]))
	var tail := Faceted.instance(st.commit(), silk)
	_glob.add_child(tail)
	var to := global_position + Vector3(0, 0.6, 0)
	if _from.distance_to(to) > 0.2:
		_glob.look_at(to, Vector3.UP)
	var tw := _glob.create_tween()
	tw.tween_property(_glob, "global_position", to, FLIGHT)
	tw.tween_callback(_land)


## Whoever the silk reaches is wrapped in it; otherwise it spreads on the floor.
func _land() -> void:
	if _glob != null:
		_glob.queue_free()
		_glob = null
	_landed = true
	_t = 0.0
	var p := _target as Player
	snared = p != null and covers(p) and p.state != Player.State.DODGE
	if snared:
		hold = snare
		global_position = p.global_position
		_net(p.body_radius(), p.body_height())
	else:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var web := Flipbook.spawn(self, "web_patch", 1.0, false, 22.0)   # flung as a clot, unfurls, then stays
		web.hold_last = true
		web.material.albedo_color = Color(0.76, 0.79, 0.85, 0.68)
		web.rotation.y = rng.randf() * TAU
		var turn := web.basis
		web.drape(radius * WEB_SPAN, func(at: Vector3) -> float: return _floor_y(turn * at) + 0.06)
	Sfx.play_at("splash_venom", global_position, 2.0, 0.1)


## A net thrown over the body: threads from above the head down to the floor, tied round with uneven hoops.
func _net(body_radius: float, body_height: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var spokes := 11
	var levels := 7
	var grid: Array = []
	for i in spokes:
		var a := TAU * i / spokes + rng.randf_range(-0.15, 0.15)
		var column := PackedVector3Array()
		var foot := body_radius * rng.randf_range(2.1, 2.9)
		for k in levels:
			var down := float(k) / (levels - 1)
			var r := lerpf(body_radius * 0.25, body_radius * 1.7, sin(down * PI * 0.5)) + (foot - body_radius * 1.7) * pow(down, 4.0)
			var y := lerpf(body_height * 1.12, 0.03, pow(down, 1.1))
			column.append(Vector3(cos(a) * r, y, sin(a) * r))
		grid.append(column)
	var st := Faceted.begin()
	for i in spokes:
		var column: PackedVector3Array = grid[i]
		var thick := PackedFloat32Array()
		thick.resize(levels)
		thick.fill(0.009)
		Faceted.add_tube(st, column, thick)
		var next: PackedVector3Array = grid[(i + 1) % spokes]
		for k in range(1, levels):
			var sag := (column[k] + next[k]) * 0.5 - Vector3(0, rng.randf_range(0.01, 0.05), 0)
			Faceted.add_tube(st, PackedVector3Array([column[k], sag, next[k]]), PackedFloat32Array([0.005, 0.005, 0.005]))
	_net_node = Faceted.instance(st.commit(), _silk())
	add_child(_net_node)
	_net_node.scale = Vector3(1.5, 1.25, 1.5)
	create_tween().tween_property(_net_node, "scale", Vector3.ONE, 0.14)


static func _silk() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.62, 0.65, 0.72)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A bed of live coals packed with small flames and rising sparks.
func _bed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var heats := [Color(0.75, 0.26, 0.04), Color(0.42, 0.07, 0.02), Color(0.09, 0.05, 0.04)]   # live, dull, charred
	var tools: Array = []
	for h in heats:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(st)
	for i in 150:
		var a := rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * radius * sqrt(rng.randf())
		at.y = _floor_y(at) + 0.025
		var lump := Faceted.rock(rng.randf_range(0.03, 0.075), rng, 0.6)
		(tools[i % 3] as SurfaceTool).append_from(lump, 0, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
	for i in 3:
		var mat := Faceted.material(heats[i], 0.9)
		_coals.append(mat)
		add_child(Faceted.instance((tools[i] as SurfaceTool).commit(), mat))
	for i in 56:
		var a := rng.randf() * TAU
		var d := radius * sqrt(rng.randf()) * 0.92
		var size := rng.randf_range(0.4, 1.15) * lerpf(1.1, 0.65, d / radius)
		var flame := Flipbook.spawn(self, "ground_flame", size, true, rng.randf_range(10.0, 17.0)).stand()
		flame._t = rng.randf() * 2.0   # out of step with each other
		var at := Vector3(cos(a), 0, sin(a)) * d
		flame.position = at + Vector3(0, _floor_y(at) - 0.03, 0)
		flame.material.albedo_color = Color(1, 1, 1, 0.85)
		flame.scale = Vector3(rng.randf_range(0.55, 0.9), rng.randf_range(0.9, 1.7), 1.0)   # thin uneven tongues
		_flame_scales.append(flame.scale)
		_flames.append(flame)
	var sparks := CPUParticles3D.new()
	sparks.amount = 30
	sparks.lifetime = 1.1
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(radius * 0.7, 0.05, radius * 0.7)
	sparks.direction = Vector3.UP
	sparks.spread = 20.0
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 1.8
	sparks.gravity = Vector3(0, 0.4, 0)
	var dot := SphereMesh.new()
	dot.radius = 0.007
	dot.height = 0.018
	dot.radial_segments = 4
	dot.rings = 1
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.7, 0.25)
	dot.material = hot
	sparks.mesh = dot
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.46, 0.12)
	_light.light_energy = 1.8
	_light.omni_range = radius * 2.8
	_light.position.y = 0.6
	add_child(_light)


func _flicker() -> void:
	var left := clampf((hold - _t) / 0.8, 0.0, 1.0)
	for i in _coals.size():
		_coals[i].emission_energy_multiplier = (0.8 + 0.35 * sin(_t * (5.0 + i * 2.3) + i * 2.0)) * (0.3 + 0.7 * left)
	for i in _flames.size():
		_flames[i].scale = _flame_scales[i] * left
	if _light != null:
		_light.light_energy = (1.8 + 0.4 * sin(_t * 13.0)) * left


## Floor height under a spot in the patch, relative to its centre (flat where nothing is found).
func _floor_y(local: Vector3) -> float:
	var at := global_position + local
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at + Vector3(0, -2.0, 0), 1))
	return 0.0 if hit.is_empty() else (hit["position"] as Vector3).y - global_position.y


func _burn_enemies(delta: float, owner_player: Player) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = tick_s
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and covers(e):
			e.take_hit(damage, global_position, 0.0, true, false, false, owner_player)
			Events.dealt_damage.emit(damage)


## True while `who` stands in the patch.
func covers(who: Node3D) -> bool:
	var to := who.global_position - global_position
	return Vector2(to.x, to.z).length() <= radius and absf(to.y) < 1.4


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= hold or _target == null or not is_instance_valid(_target):
		queue_free()
		return
	var p := _target as Player
	if kind == "firewall":
		_burn_enemies(delta, p)
		return
	if kind == "embers":
		_flicker()
	if kind == "web":
		if not _landed or p == null:
			return
		if snared:
			if p.state == Player.State.DODGE:   # a dodge tears free
				queue_free()
				return
			global_position = p.global_position
	if p == null or not covers(p):
		return
	if kind == "web":
		p.apply_slow(slow, 0.45)
		return
	_next -= delta
	if _next <= 0.0:
		_next = tick_s
		p.take_hit(damage, p.global_position, 0.0, source, "magic", false)
