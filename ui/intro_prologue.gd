class_name IntroPrologue
extends Node3D
## Intron alkuosa (~42 s): heimon leiri, päällikkö ja shamaani, vastasyntynyt väärän värisenä, kanto kuilun reunalle, heitto, putoaminen,
## veteen iskeytyminen, uppoaminen luiden keskelle ja herääminen pohjalla. Tarina: docs/story.md. Tekstit: data/intro.json.
## Rakennetaan primitiiveistä kaukana pelin alueesta (oma ympäristö kameralla). Päättyy mustaan; sen jälkeen Intro jatkaa tavalliseen heräämiseen.

const ORIGIN := Vector3(0.0, 3000.0, 0.0)
const WATER_Y := -200.0   ## paikallinen vedenpinta (veden alla oleva kohtaus omalla korkeudellaan)
const SEABED_Y := -214.6
const T_CARRY := 18.0
const T_THROW := 24.0
const T_FALL_END := 30.0
const T_SINK_END := 37.0
const T_WAKE := 38.0

signal finished

var length := 42.0
var t := 0.0
var done := false
var cam: Camera3D
var _lines: Array = []
var _label: BandLabel
var _fade: ColorRect
var _flash: ColorRect
var _newborn: Node3D
var _escorts: Array = []
var _shaman: Node3D
var _staff_glow: OmniLight3D
var _fire_light: OmniLight3D
var _bubbles: CPUParticles3D
var _fall_light: OmniLight3D
var _env_land: Environment
var _env_fall: Environment
var _env_water: Environment
var _stage := -1
var _sound_idx := 0
var _line_idx := -1

## Äänet: [aika, tunnus, dB, äänenkorkeus]
const SOUNDS := [
	[0.5, "fire_loop", -16.0, 1.0], [9.0, "voice_goblin", -14.0, 0.8], [19.0, "voice_goblin", -10.0, 0.7],
	[24.3, "voice_goblin", -6.0, 1.3], [24.6, "swing_heavy", -8.0, 0.5], [27.0, "swing_heavy", -12.0, 0.4],
	[30.0, "step_water", -2.0, 0.7], [30.05, "hit", -10.0, 0.6], [30.5, "step_water", -8.0, 0.5], [33.0, "drip", -14.0, 0.6],
	[36.8, "step_gravel", -18.0, 0.8], [38.5, "breath_heavy", -14.0, 1.0],
]


func _ready() -> void:
	position = ORIGIN
	var d: Dictionary = {}
	var f := FileAccess.open("res://data/intro.json", FileAccess.READ)
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			d = parsed
	length = float(d.get("length", length))
	_lines = d.get("lines", []) as Array
	_build_envs()
	_build_camp()
	_build_abyss_and_seabed()
	cam = Camera3D.new()
	cam.far = 400.0
	cam.fov = 62.0
	cam.environment = _env_land
	add_child(cam)
	cam.current = true
	_build_ui()
	_update(0.0)


func _env(bg: Color, ambient: Color, amb_energy: float, fog := false, fog_col := Color.BLACK, fog_dens := 0.0) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = amb_energy
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if fog:
		e.fog_enabled = true
		e.fog_light_color = fog_col
		e.fog_density = fog_dens
	return e


func _build_envs() -> void:
	_env_land = _env(Color(0.02, 0.02, 0.04), Color(0.25, 0.22, 0.3), 0.55, true, Color(0.04, 0.04, 0.07), 0.012)
	_env_fall = _env(Color(0, 0, 0), Color(0.45, 0.45, 0.7), 0.8, true, Color(0.01, 0.01, 0.02), 0.012)
	_env_water = _env(Color(0.01, 0.05, 0.07), Color(0.12, 0.28, 0.34), 0.7, true, Color(0.02, 0.10, 0.13), 0.085)


func _mat(c: Color, rough := 0.9, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _goblin(tint: Color, scale_: float, pos: Vector3, face: Vector3, anim := "Idle") -> Node3D:
	var g := GoblinRig.create(tint)
	g.scale = Vector3.ONE * scale_
	g.position = pos
	var dir := face - pos
	g.rotation.y = atan2(-dir.x, -dir.z)
	add_child(g)
	var ap := GoblinRig.anim_player(g)
	if ap != null and ap.has_animation(anim):
		ap.play(anim)
		ap.seek(randf() * 1.5, true)
	return g


## Heimon hahmo omalla mallillaan (models.json), paikallaan ja katse tuleen.
func _figure(model_id: String, pos: Vector3, face: Vector3) -> Node3D:
	var em := EnemyModel.create(model_id, Color.WHITE, 1.0)
	em.root.position = pos
	var dir := face - pos
	em.root.rotation.y = atan2(-dir.x, -dir.z)
	add_child(em.root)
	em.play("idle")
	em.root.set_meta("model", em)
	return em.root


func _build_camp() -> void:
	var rock := _mat(Color(0.14, 0.12, 0.12), 1.0)
	_mesh(self, _box(Vector3(46, 1, 46)), rock, Vector3(0, -0.5, 12))
	# kallioreunat ja kivet leirin ympärillä
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 14:
		var a := rng.randf() * TAU
		var r := 13.0 + rng.randf() * 7.0
		var s := 0.4 + rng.randf() * 0.9
		var rp := Vector3(cos(a) * r, s * 0.3, 4.0 + sin(a) * r * 0.8)
		if rp.z < -6.0:
			continue   # kuilun reunan edusta ei kiviä kameran tieltä
		_mesh(self, _sphere(s), rock, rp)
	# kuilun reunan kivikehä
	for i in 9:
		var x := -9.0 + i * 2.2
		_mesh(self, _sphere(0.18 + rng.randf() * 0.15), rock, Vector3(x * 1.8, 0.05, -10.0 + rng.randf() * 0.4))
	# nuotio
	var fire_pos := Vector3(0, 0, 4)
	var ember := _mat(Color(1.0, 0.4, 0.1), 0.6, 1.1)
	for i in 3:
		_mesh(self, _cone(0.16 - i * 0.04, 0.45 + i * 0.18), ember, fire_pos + Vector3((i - 1) * 0.12, 0.35 + i * 0.1, 0))
	_mesh(self, _box(Vector3(0.9, 0.12, 0.12)), _mat(Color(0.2, 0.12, 0.07)), fire_pos + Vector3(0, 0.07, 0.25), Vector3(0, 20, 0))
	_mesh(self, _box(Vector3(0.9, 0.12, 0.12)), _mat(Color(0.2, 0.12, 0.07)), fire_pos + Vector3(0, 0.07, -0.25), Vector3(0, -25, 0))
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color(1.0, 0.55, 0.2)
	_fire_light.omni_range = 18.0
	_fire_light.light_energy = 3.2
	_fire_light.shadow_enabled = true
	_fire_light.position = fire_pos + Vector3(0, 1.0, 0)
	add_child(_fire_light)
	var em := CPUParticles3D.new()
	em.position = fire_pos + Vector3(0, 0.8, 0)
	em.amount = 28
	em.lifetime = 2.6
	em.direction = Vector3.UP
	em.spread = 30.0
	em.initial_velocity_min = 0.8
	em.initial_velocity_max = 1.8
	em.gravity = Vector3(0, 0.3, 0)
	em.mesh = _sphere(0.012)
	em.material_override = _mat(Color(1.0, 0.55, 0.2), 0.5, 2.0)
	em.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	em.emission_sphere_radius = 0.3
	add_child(em)
	# heimo: puoliympyrä tulen ympärillä (kasvot tuleen), päällikkö suurena, shamaani sauvalla
	var tribe_tint := Color(0.62, 0.55, 0.34)
	for i in 9:
		var a := lerpf(-1.9, 1.9, float(i) / 8.0)
		var p := fire_pos + Vector3(sin(a) * 4.6, 0.0, cos(a) * 3.6 - 0.2)
		if absf(a) < 0.45:
			continue   # edessä kamerapuolella jätetään tilaa
		_goblin(tribe_tint.darkened(randf() * 0.2), 0.62, p, fire_pos)
	_figure("goblin_strength_3", Vector3(-3.4, 0, 1.4), fire_pos)   # päällikkö (heimon myöhäinen muoto)
	_shaman = _figure("goblin_magic_2", Vector3(3.2, 0, 1.6), fire_pos)   # shamaani (taikahaaran toinen muoto)
	var staff := _mesh(self, _cyl(0.025, 1.7), _mat(Color(0.25, 0.16, 0.1)), Vector3(3.55, 0.85, 1.5))
	_staff_glow = OmniLight3D.new()
	_staff_glow.light_color = Color(0.6, 0.35, 1.0)
	_staff_glow.omni_range = 5.0
	_staff_glow.light_energy = 0.6
	_staff_glow.position = Vector3(3.55, 1.75, 1.5)
	add_child(_staff_glow)
	_mesh(self, _sphere(0.05), _mat(Color(0.7, 0.45, 1.0), 0.4, 4.0), _staff_glow.position)
	staff.name = "Staff"
	# vastasyntynyt: väärän värinen (vaalea, kylmä sävy), pieni
	_newborn = _goblin(Color(0.55, 0.7, 0.95), 0.4, Vector3(-0.4, 0, 2.0), Vector3(-3.4, 0, 1.4))
	# saattajat kantovaiheessa
	for sx in [-0.55, 0.55]:
		var e := _goblin(tribe_tint.darkened(0.15), 0.62, Vector3(sx, 0, 6.5) + Vector3(0, 0, 0), Vector3(0, 0, -10))
		_escorts.append(e)


func _build_abyss_and_seabed() -> void:
	# vedenalainen kohtaus: pohja luineen, valo ylhäältä
	var bone := _mat(Color(0.78, 0.74, 0.64), 0.9)
	var floor_m := _mat(Color(0.08, 0.1, 0.1), 1.0)
	_mesh(self, _box(Vector3(40, 1, 40)), floor_m, Vector3(0, SEABED_Y - 0.5, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in 46:
		var a := rng.randf() * TAU
		var r := rng.randf() * 6.0
		var p := Vector3(cos(a) * r, SEABED_Y + 0.04, sin(a) * r)
		var kind := rng.randi() % 4
		if kind == 0:
			_mesh(self, _sphere(0.11), bone, p + Vector3(0, 0.06, 0))   # kallo
			_mesh(self, _box(Vector3(0.1, 0.06, 0.1)), bone, p + Vector3(0, 0.03, 0.08))
		elif kind == 1:
			var tor := TorusMesh.new()
			tor.inner_radius = 0.06
			tor.outer_radius = 0.075
			_mesh(self, tor, bone, p + Vector3(0, 0.1, 0), Vector3(80, rng.randf() * 360.0, 0))   # kylkiluu
		else:
			_mesh(self, _cyl(0.025, 0.35 + rng.randf() * 0.4), bone, p, Vector3(90, rng.randf() * 360.0, rng.randf() * 30.0))
	var sun := SpotLight3D.new()
	sun.light_color = Color(0.7, 0.9, 1.0)
	sun.light_energy = 6.0
	sun.spot_range = 40.0
	sun.spot_angle = 28.0
	sun.position = Vector3(0, WATER_Y + 4.0, 0)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.shadow_enabled = false
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.3, 0.6, 0.7)
	fill.omni_range = 8.0
	fill.light_energy = 0.8
	fill.position = Vector3(2.0, SEABED_Y + 1.5, 2.0)
	add_child(fill)
	# kuilun seinä putoamisen vauhtivihjeeksi (kalliota, ulokkeita)
	var wall := _mat(Color(0.1, 0.09, 0.09), 1.0)
	_mesh(self, _box(Vector3(60, 200, 1)), wall, Vector3(0, -100.5, -14.0))
	for i in 40:
		var wy := -2.0 - float(i) * 4.9
		var wx := rng.randf_range(-6.0, 6.0)
		_mesh(self, _box(Vector3(rng.randf_range(0.8, 2.6), rng.randf_range(0.4, 1.0), rng.randf_range(0.8, 1.8))), wall, Vector3(wx, wy, -13.0))
	_fall_light = OmniLight3D.new()
	_fall_light.light_color = Color(0.55, 0.6, 0.85)
	_fall_light.omni_range = 28.0
	_fall_light.light_energy = 6.0
	add_child(_fall_light)
	# kuplat nousevat vauvan mukana
	_bubbles = CPUParticles3D.new()
	_bubbles.amount = 20
	_bubbles.lifetime = 3.0
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 20.0
	_bubbles.initial_velocity_min = 0.5
	_bubbles.initial_velocity_max = 1.1
	_bubbles.gravity = Vector3.ZERO
	_bubbles.mesh = _sphere(0.012)
	_bubbles.material_override = _mat(Color(0.7, 0.9, 1.0, 0.6), 0.2, 0.6)
	_bubbles.emitting = false
	add_child(_bubbles)


func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


func _cyl(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 8
	return m


func _cone(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 8
	return m


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(0.85, 0.95, 1.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	var tl := CanvasLayer.new()
	tl.layer = 9
	add_child(tl)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiStyle.make_theme()
	tl.add_child(root)
	_label = BandLabel.new(28, UiStyle.GOLD, 0.6, 900.0)
	_label.hide_when_empty = false
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_bottom = -150
	_label.modulate.a = 0.0
	root.add_child(_label)


## Kameran avainkohdat: [aika, paikka, katsepiste] (paikallisessa tilassa). Välit pehmennetään.
func _keys() -> Array:
	# putoamisvaiheen ja veden kamerat lasketaan erikseen
	return [
		[0.0, Vector3(1.5, 1.1, 13.0), Vector3(0, 0.9, 4.0)],
		[7.0, Vector3(0.9, 0.55, 0.2), Vector3(-0.4, 0.4, 2.0)],
		[10.0, Vector3(0.4, 0.5, 0.9), Vector3(-0.4, 0.4, 2.0)],
		[14.0, Vector3(-1.2, 1.2, 5.5), Vector3(-3.4, 1.5, 1.4)],
		[18.0, Vector3(1.5, 1.1, 5.2), Vector3(3.2, 1.1, 1.6)],
		[20.0, Vector3(-3.5, 1.3, 1.0), Vector3(0, 1.0, -2.0)],
		[24.0, Vector3(4.0, 1.7, -4.0), Vector3(0, 1.1, -9.0)],
		[24.8, Vector3(3.2, 2.0, -7.0), Vector3(0, 0.6, -10.5)],
	]


func _cam_land(tt: float) -> Array:
	var ks := _keys()
	for i in ks.size() - 1:
		var k0: Array = ks[i]
		var k1: Array = ks[i + 1]
		if tt >= float(k0[0]) and tt <= float(k1[0]):
			var k := smoothstep(0.0, 1.0, (tt - float(k0[0])) / maxf(float(k1[0]) - float(k0[0]), 0.001))
			return [(k0[1] as Vector3).lerp(k1[1], k), (k0[2] as Vector3).lerp(k1[2], k)]
	var last: Array = ks[ks.size() - 1]
	return [last[1], last[2]]


## Vastasyntyneen paikka ja asento ajanhetkellä (kanto, heitto ja putoaminen).
func _body_state(tt: float) -> Array:
	var rest := Vector3(-0.4, 0, 2.0)
	if tt < T_CARRY:
		return [rest, 0.0]
	if tt < T_THROW:
		var k := smoothstep(0.0, 1.0, (tt - T_CARRY) / (T_THROW - T_CARRY))
		var p := rest.lerp(Vector3(0, 0, -9.0), k)
		p.y = lerpf(0.0, 1.0, minf(k * 4.0, 1.0))
		return [p, -85.0 * minf(k * 4.0, 1.0)]
	var s := tt - T_THROW
	var fall_t := maxf(s - 0.6, 0.0)
	var arc := minf(s / 0.6, 1.0)
	var y := 1.0 + sin(arc * PI) * 0.6 - 0.5 * 11.0 * fall_t * fall_t
	return [Vector3(0, y, -9.0 - minf(s, 1.6) * 1.2), -85.0 + s * 160.0]


func _process(delta: float) -> void:
	if done:
		return
	t += delta
	_update(delta)
	if t >= length:
		done = true
		finished.emit()


func _update(_delta: float) -> void:
	# vaihevalinta ja ympäristö
	var stage := 0
	if t >= T_FALL_END:
		stage = 2
	elif t >= T_THROW + 1.5:
		stage = 1
	if stage != _stage:
		_stage = stage
		cam.environment = [_env_land, _env_fall, _env_water][stage]
		_fire_light.visible = stage == 0
		_bubbles.emitting = stage == 2
		if stage == 2:
			_flash.color.a = 1.0
			_newborn.rotation = Vector3(deg_to_rad(-60.0), 0.6, 0.0)
	# nuotion lepatus ja sauvan hehku
	_fire_light.light_energy = 3.0 + sin(t * 17.0) * 0.4 + sin(t * 7.3) * 0.3
	_staff_glow.light_energy = 0.5 + 0.4 * (0.5 + 0.5 * sin(t * 3.0)) + (1.5 if t > 18.5 and t < 23.0 else 0.0)
	# kamera ja vastasyntynyt
	if t < T_THROW + 1.5:
		var c := _cam_land(t)
		_set_cam(c[0], c[1])
		var b := _body_state(t)
		_newborn.position = b[0]
		_newborn.rotation.x = deg_to_rad(float(b[1]))
		if t >= T_CARRY and t < T_THROW:
			_newborn.scale = Vector3.ONE * 0.4
			for i in _escorts.size():
				var e: Node3D = _escorts[i]
				var bp: Vector3 = b[0]
				e.position = Vector3(bp.x + (-0.6 if i == 0 else 0.6), 0.0, bp.z + 0.5)
	elif t < T_FALL_END:
		var b := _body_state(t)
		var bp: Vector3 = b[0]
		_newborn.position = bp
		_newborn.rotation.x = deg_to_rad(float(b[1]))
		# kamera ylhäältä takaa-ajaen
		_fall_light.position = bp + Vector3(1.5, 1.0, 3.0)
		_set_cam(bp + Vector3(1.0, 1.0, 3.0), bp + Vector3(0, 0.3, 0))
		cam.fov = 62.0
	elif t < T_WAKE:
		var s := t - T_FALL_END
		var y := WATER_Y - 1.0 - minf(s * 1.9, absf(SEABED_Y - WATER_Y) - 1.0)
		var settle := smoothstep(5.0, 7.0, s)
		_newborn.position = Vector3(0.1, y + 0.0, 0.2)
		_newborn.rotation = Vector3(lerpf(deg_to_rad(-45.0), deg_to_rad(-88.0), settle), 0.6 + s * 0.15, lerpf(0.4, 0.0, settle))
		_bubbles.position = _newborn.position + Vector3(0, 0.2, 0)
		var cy := maxf(y + 0.6, SEABED_Y + 1.0)
		_set_cam(Vector3(1.6 - s * 0.05, cy, 1.9), Vector3(0.1, y + 0.2, 0.2))
		cam.fov = 55.0
	else:
		# herääminen: kamera lähellä kasvoja, silmät aukeavat
		var w := t - T_WAKE
		_newborn.position = Vector3(0.1, SEABED_Y + 0.15, 0.2)
		_newborn.rotation = Vector3(deg_to_rad(-88.0), 0.6, 0.0)
		var k := smoothstep(0.0, 1.0, w / 4.0)
		_set_cam(Vector3(0.35 - k * 0.1, SEABED_Y + 0.9 - k * 0.15, 0.75 - k * 0.1), Vector3(0.1, SEABED_Y + 0.2, 0.2))
		cam.fov = lerpf(58.0, 48.0, k)
	_bubbles.emitting = _stage == 2 and t < T_SINK_END
	_update_overlay()
	_update_sounds()


func _set_cam(p: Vector3, look: Vector3) -> void:
	cam.position = p
	var dir := look - p
	if dir.length() > 0.01:
		cam.look_at(position + look, Vector3.UP)


func _update_overlay() -> void:
	# musta: alussa auki, ennen putoamista kevyt pimeneminen, herääminen silmien avautumisena, loppu mustaan
	var fa := 0.0
	fa = maxf(fa, 1.0 - smoothstep(0.0, 1.6, t))
	if t > T_WAKE - 0.2:
		var w := t - T_WAKE
		fa = 1.0 - smoothstep(0.0, 1.2, w)
		if w > 1.2 and w < 2.2:
			fa = 0.55 * (0.5 + 0.5 * sin(w * 9.0)) * (1.0 - (w - 1.2))   # räpytys
		if t > length - 1.0:
			fa = smoothstep(length - 1.0, length, t)
	elif t > T_FALL_END - 0.4 and t < T_FALL_END:
		fa = 0.0
	_fade.color.a = fa
	if _flash.color.a > 0.0 and t > T_FALL_END:
		_flash.color.a = maxf(0.0, 1.0 - (t - T_FALL_END) / 0.8)
	# tekstit
	var shown := false
	for i in _lines.size():
		var l: Array = _lines[i]
		if t >= float(l[0]) and t <= float(l[1]):
			if _line_idx != i:
				_line_idx = i
				_label.text = UiStyle.no_stops(str(l[2]))
			var fin := smoothstep(0.0, 1.0, (t - float(l[0])) / 0.8)
			var fout := smoothstep(0.0, 1.0, (float(l[1]) - t) / 0.8)
			_label.modulate.a = minf(fin, fout)
			shown = true
	if not shown:
		_label.modulate.a = 0.0


func _update_sounds() -> void:
	while _sound_idx < SOUNDS.size() and t >= float((SOUNDS[_sound_idx] as Array)[0]):
		var s: Array = SOUNDS[_sound_idx]
		Sfx.play(str(s[1]), 0.0, float(s[2]), float(s[3]))
		_sound_idx += 1
