class_name AbilityFx
extends Node3D
## Vihollisen kykyjen näkyvät merkit (suojaus, rynnäkkö, avunhuuto). Käyttäjän linja 7.12.2026: itse kyvyn pitää näkyä selvästi, ei vain
## maamerkki; sana pään päällä on vain tuki. Kaikki rakennetaan koodissa ja poistaa itsensä (paitsi suojakilpi, jonka omistaja piilottaa).

const GUARD_COLOR := Color(0.45, 0.75, 1.0)
const CHARGE_COLOR := Color(1.0, 0.35, 0.1)
const CALL_COLOR := Color(0.75, 0.4, 1.0)


static func _flat(color: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	return m


## Kilven muotoinen merkki olennon rinnan eteen (paikallinen -Z): hento täyte, kirkas reuna ja keskiharja. Muoto kertoo suojan; olento näkyy läpi.
static func shield(radius: float, height: float) -> Node3D:
	var root := Node3D.new()
	var w := radius * 0.95
	var top := height * 0.82
	var mid := height * 0.52
	var tip := height * 0.14
	var z := -(radius + 0.3)
	var pts: Array = [Vector3(-w, top, z), Vector3(0, top + 0.08, z), Vector3(w, top, z), Vector3(w * 0.92, mid, z), Vector3(w * 0.5, tip + 0.18, z),
			Vector3(0, tip, z), Vector3(-w * 0.5, tip + 0.18, z), Vector3(-w * 0.92, mid, z)]
	var fill := PackedVector3Array()
	var heart := Vector3(0, mid, z)
	for i in pts.size():
		fill.append_array([heart, pts[i], pts[(i + 1) % pts.size()]])
	root.add_child(_mesh(fill, _flat(GUARD_COLOR, 0.16)))
	var rim := _flat(GUARD_COLOR.lightened(0.45), 0.95)
	for i in pts.size():
		root.add_child(_bar(pts[i], pts[(i + 1) % pts.size()], 0.045, rim))
	root.add_child(_bar(Vector3(0, top + 0.08, z), Vector3(0, tip, z), 0.025, rim))
	return root


static func _mesh(verts: PackedVector3Array, mat: Material) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Litteä palkki kahden XY-tason pisteen välillä.
static func _bar(p: Vector3, q: Vector3, thick: float, mat: Material) -> MeshInstance3D:
	var n := Vector3(-(q.y - p.y), q.x - p.x, 0).normalized() * thick * 0.5
	return _mesh(PackedVector3Array([p - n, q - n, q + n, p - n, q + n, p + n]), mat)


static func _spawn(parent: Node, at: Vector3, life: float) -> AbilityFx:
	var fx := AbilityFx.new()
	parent.add_child(fx)
	fx.global_position = at
	fx.get_tree().create_timer(life, false).timeout.connect(fx.queue_free)
	return fx


## Sirpaleet tai kipinät: kilven torjunta (vähän), kilven murtuminen ja seinään törmäys (paljon).
static func burst(parent: Node, at: Vector3, color: Color, count: int, speed: float, size: float) -> void:
	var fx := _spawn(parent, at, 1.4)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	var m := BoxMesh.new()
	m.size = Vector3(size, size, size * 0.4)
	m.material = _flat(color, 1.0)
	p.mesh = m
	fx.add_child(p)
	p.emitting = true
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.5
	light.omni_range = 3.5
	fx.add_child(light)
	fx.create_tween().tween_property(light, "light_energy", 0.0, 0.3)


## Rynnäkön pölyjälki ja hehku: kiinnitetään olentoon rynnäkön ajaksi (poistaa omistaja).
static func trail() -> Node3D:
	var root := Node3D.new()
	var p := CPUParticles3D.new()
	p.amount = 32
	p.lifetime = 0.58
	p.anim_offset_max = 1.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -1.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.35
	p.angle_min = -15.0
	p.angle_max = 15.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.92, 0.83, 0.72, 0.0))
	fade.add_point(0.17, Color(0.92, 0.83, 0.72, 0.55))
	fade.set_color(fade.get_point_count() - 1, Color(0.75, 0.68, 0.6, 0.0))
	p.color_ramp = fade
	var m := QuadMesh.new()
	m.size = Vector2(0.64, 0.69)
	m.material = preload("res://assets/vfx/stone_dust.tres")
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 0.15
	root.add_child(p)
	var light := OmniLight3D.new()
	light.light_color = CHARGE_COLOR
	light.light_energy = 2.5
	light.omni_range = 3.0
	light.position.y = 1.0
	root.add_child(light)
	return root


## Tainnutus: pään päällä kiertävät keltaiset kipinät.
static func stunned(parent: Node, at: Vector3, secs: float) -> void:
	var fx := _spawn(parent, at, secs)
	for i in 3:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.08
		s.height = 0.16
		mi.mesh = s
		mi.material_override = _flat(Color(1.0, 0.92, 0.3), 1.0)
		var a := TAU * i / 3.0
		mi.position = Vector3(cos(a) * 0.45, 0, sin(a) * 0.45)
		fx.add_child(mi)
	fx.create_tween().tween_property(fx, "rotation:y", TAU * secs * 1.2, secs)


## Huudon aalto: rengas, joka laajenee olennosta (säde metreinä).
static func wave(parent: Node, at: Vector3, radius: float, secs: float) -> void:
	var fx := _spawn(parent, at, secs + 0.1)
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	mi.mesh = torus
	var mat := _flat(CALL_COLOR, 0.9)
	mi.material_override = mat
	mi.scale = Vector3(0.3, 1.0, 0.3)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mi)
	var tw := fx.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 1.0, radius), secs).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, secs).set_ease(Tween.EASE_IN)


## Valopatsas huutajan yllä koko huudon ajan: näkyy kauas ja kivien yli (poistaa omistaja).
static func pillar() -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.12
	c.bottom_radius = 0.35
	c.height = 5.0
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	mi.material_override = _flat(CALL_COLOR, 0.35)
	mi.position.y = 2.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = CALL_COLOR
	light.light_energy = 3.0
	light.omni_range = 7.0
	light.position.y = 1.6
	root.add_child(light)
	return root


## Säde huutajasta kutsuttuun: näyttää, kuka kuuli.
static func link(parent: Node, from: Vector3, to: Vector3) -> void:
	var d := to - from
	if d.length() < 0.1:
		return
	var fx := _spawn(parent, from.lerp(to, 0.5), 1.0)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.06, d.length())
	mi.mesh = box
	var mat := _flat(CALL_COLOR, 0.9)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mi)
	mi.look_at(to, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	fx.create_tween().tween_property(mat, "albedo_color:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
