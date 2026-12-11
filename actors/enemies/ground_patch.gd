class_name GroundPatch
extends Node3D
## What a web or a handful of embers leaves on the floor (survival.json advantages web, embers). It outlives its maker.
## "firewall" is the player's own row of them (skills.json fire_wall): it burns enemies and leaves the player alone.

const WEB_SPAN := 3.16   ## the web fills this fraction of its cell: side = radius * WEB_SPAN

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
		var web := Flipbook.spawn(self, "web_patch", 1.0, false, 22.0)   # flung as a clot, unfurls, then stays
		web.hold_last = true
		web.material.albedo_color = Color(0.76, 0.79, 0.85, 0.68)
		web.rotation.y = rng.randf() * TAU
		var turn := web.basis
		web.drape(radius * WEB_SPAN, func(at: Vector3) -> float: return _floor_y(turn * at) + 0.06)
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
			var size := rng.randf_range(1.8, 2.6) if tall else rng.randf_range(0.55, 1.1)
			var flame := Flipbook.spawn(self, "ground_flame", size, true, rng.randf_range(11.0, 16.0)).stand()
			var at := Vector3(cos(a), 0, sin(a)) * radius * rng.randf_range(0.15, 0.85)
			flame.position = at + Vector3(0, _floor_y(at), 0)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.15)
		light.light_energy = 1.6
		light.omni_range = radius * 2.6
		light.position.y = 0.6
		add_child(light)
	Sfx.play_at("splash_venom" if kind == "web" else "burst_fire", global_position, 2.0, 0.1)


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
