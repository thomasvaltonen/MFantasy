class_name GroundPatch
extends Node3D
## What a web or a handful of embers leaves on the floor (survival.json advantages web, embers). It outlives its maker.
## "firewall" is the player's own row of them (skills.json fire_wall): it burns enemies and leaves the player alone.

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
	g.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	parent.add_child(g)
	return g


func _ready() -> void:
	add_to_group("ground_patches")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if kind == "web":
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.72, 0.75, 0.8, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for i in 9:   # spokes
			var a := TAU * i / 9.0 + rng.randf_range(-0.12, 0.12)
			_strand(mat, Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * radius * rng.randf_range(0.85, 1.05))
		for ring in [0.35, 0.65, 0.9]:
			for i in 9:
				var a := TAU * i / 9.0
				var b := TAU * (i + 1) / 9.0
				_strand(mat, Vector3(cos(a), 0, sin(a)) * radius * ring, Vector3(cos(b), 0, sin(b)) * radius * ring)
	else:
		var floor_glow := AttackZone.create(radius, PI)   # the same ground mark as the warning, now a dim burning bed
		add_child(floor_glow)
		floor_glow.set_tint(Color(0.85, 0.2, 0.02))
		floor_glow.set_strength(0.5)
		floor_glow.drape(PI, radius, 0.07)
		var tall := kind == "firewall"   # the player's wall stands up; embers only flicker on the floor
		var flames := 8 if tall else 11
		for i in flames:
			var a := TAU * i / float(flames) + rng.randf_range(-0.3, 0.3)
			var size := rng.randf_range(0.8, 1.3) if tall else rng.randf_range(0.22, 0.5)
			var flame := Flipbook.spawn(self, "fireball_loop", size, true, rng.randf_range(10.0, 16.0))
			var at := Vector3(cos(a), 0, sin(a)) * radius * rng.randf_range(0.15, 0.85)
			flame.position = at + Vector3(0, _floor_y(at) + size * 0.35, 0)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.15)
		light.light_energy = 1.6
		light.omni_range = radius * 2.6
		light.position.y = 0.6
		add_child(light)
	Sfx.play_at("splash_venom" if kind == "web" else "burst_fire", global_position, 2.0, 0.1)


## A silk thread in short pieces, each end resting on the floor under it.
func _strand(mat: Material, from: Vector3, to: Vector3) -> void:
	var pieces := 4
	var last := from + Vector3(0, _floor_y(from) + 0.05, 0)
	for i in range(1, pieces + 1):
		var flat := from.lerp(to, float(i) / pieces)
		var next := flat + Vector3(0, _floor_y(flat) + 0.05, 0)
		var span := next - last
		if span.length() > 0.02:
			var box := BoxMesh.new()
			box.size = Vector3(0.016, 0.008, span.length())
			var m := MeshInstance3D.new()
			m.mesh = box
			m.material_override = mat
			m.transform = Transform3D(Basis.looking_at(span, Vector3.UP), last + span * 0.5)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
		last = next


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
	if p == null or not covers(p):
		return
	if kind == "web":
		p.apply_slow(slow, 0.45)
		return
	_next -= delta
	if _next <= 0.0:
		_next = tick_s
		p.take_hit(damage, p.global_position, 0.0, source, "magic", false)
