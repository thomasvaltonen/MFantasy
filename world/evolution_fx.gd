class_name EvolutionFx
extends Node3D
## Evoluution valoesitys hahmon ympärillä: lataus (renkaat, valopylväät, sirpaleet, hahmon hehku), purkaus ja hälveneminen.
## Ajoitus tulee pelaajalta (`data/survival.json` evolution.show); tämä solmu vain näyttää sen.

const GOLD := Color(1.0, 0.78, 0.36)
const PALE := Color(1.0, 0.93, 0.72)
const COOL := Color(0.93, 0.98, 0.96)

var _target: Node3D               # hahmon malli, jonka pinta hehkuu
var _size := 1.0
var _charge_s := 4.5
var _t := 0.0
var _level := 0.0                  # 0..1 latauksen voimakkuus
var _burst_t := -1.0               # aika purkauksesta
var _rings: Array = []
var _pillars: Array = []
var _rays: Array = []
var _ring_mat: StandardMaterial3D
var _pillar_mat: StandardMaterial3D
var _overlay: StandardMaterial3D
var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _light: OmniLight3D
var _motes: CPUParticles3D
var _screen: ColorRect


func setup(target: Node3D, size: float, charge_s: float) -> void:
	_target = target
	_size = size
	_charge_s = maxf(charge_s, 0.5)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_ring_mat = _additive(GOLD)
	_ring_mat.vertex_color_use_as_albedo = true
	_pillar_mat = _additive(PALE)
	_pillar_mat.albedo_texture = _beam_texture()
	_pillar_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_pillar_mat.billboard_keep_scale = true
	_overlay = _additive(PALE)
	_overlay.albedo_color.a = 0.0

	# renkaat: kapenevia kaaria eri korkeuksilla ja kallistuksilla; ylin joukko tulee mukaan vasta latauksen edetessä
	for i in 7:
		var mi := MeshInstance3D.new()
		var r := _size * (0.75 + rng.randf() * 0.45)
		mi.mesh = _arc_mesh(r, _size * (0.018 + rng.randf() * 0.03), rng.randf_range(PI * 1.1, PI * 1.8))
		mi.material_override = _ring_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var h := 0.04 if i < 2 else 0.15 + float(i - 2) * 0.22
		mi.position.y = _size * h
		mi.rotation = Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.22, 0.22)) if i >= 2 else Vector3(0, rng.randf() * TAU, 0)
		add_child(mi)
		_rings.append({"node": mi, "speed": rng.randf_range(2.2, 4.0) * (1.0 if i % 2 == 0 else -1.0), "from": float(i) / 9.0})

	for i in 9:
		var q := QuadMesh.new()
		q.size = Vector2(_size * rng.randf_range(0.05, 0.22), _size * rng.randf_range(3.0, 5.0))
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = _pillar_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := rng.randf() * TAU
		var d := _size * rng.randf_range(0.3, 0.9)
		mi.position = Vector3(cos(a) * d, q.size.y * 0.45, sin(a) * d)
		add_child(mi)
		_pillars.append({"node": mi, "phase": rng.randf() * TAU, "from": 0.15 + rng.randf() * 0.45})

	_motes = _shards(36, 1.8, _size * 0.4, _size * 1.3, false)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = _size * 0.9
	add_child(_motes)
	_motes.position.y = _size * 0.35

	_core_mat = _additive(PALE)
	_core_mat.albedo_texture = _glow_texture()
	_core_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_core_mat.billboard_keep_scale = true
	_core_mat.no_depth_test = true
	var cq := QuadMesh.new()
	cq.size = Vector2.ONE
	_core = MeshInstance3D.new()
	_core.mesh = cq
	_core.material_override = _core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.visible = false
	add_child(_core)
	_core.position.y = _size * 0.5

	_light = OmniLight3D.new()
	_light.light_color = GOLD
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	add_child(_light)
	_light.position = Vector3(0, _size * 1.1, -_size * 1.1)   # hahmon etupuolella (-Z = katsesuunta), jotta kasvot näkyvät

	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	_screen = ColorRect.new()
	_screen.color = Color(1.0, 0.96, 0.85, 0.0)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_screen)
	_apply(0.0)


## Hahmon pinnan hehku: kutsutaan uudelleen, kun malli vaihtuu (uuden muodon meshit).
func cover(target: Node3D) -> void:
	_set_overlay(null)
	_target = target
	_set_overlay(_overlay)


## Purkaus: ruutu välähtää, valo räjähtää ulos; muoto vaihdetaan välähdyksen alla.
func burst() -> void:
	_burst_t = 0.0
	_core.visible = true
	_motes.emitting = false
	var out := _shards(70, 1.5, _size * 2.0, _size * 6.0, true)
	add_child(out)
	out.position.y = _size * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 18:
		var q := QuadMesh.new()
		q.size = Vector2(_size * rng.randf_range(0.04, 0.14), _size * rng.randf_range(1.6, 3.4))
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		var m := _additive(PALE)
		m.albedo_texture = _beam_texture()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = _size * 0.45
		mi.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.8, 0.8), TAU * float(i) / 18.0 + rng.randf_range(-0.15, 0.15))
		add_child(mi)
		_rays.append(mi)


## Siivoaa hehkun ja poistuu (esitys päättyi tai keskeytyi).
func finish() -> void:
	_set_overlay(null)
	queue_free()


func _exit_tree() -> void:
	_set_overlay(null)


func _process(delta: float) -> void:
	_t += delta
	if _burst_t >= 0.0:
		_burst_t += delta
	_apply(delta)


func _apply(delta: float) -> void:
	_level = clampf(_t / _charge_s, 0.0, 1.0)
	var after := 0.0 if _burst_t < 0.0 else clampf(_burst_t / 2.6, 0.0, 1.0)   # 0 -> 1 purkauksen jälkeen hälvetessä
	var live := 1.0 - after
	for r in _rings:
		var n := r["node"] as MeshInstance3D
		var on := clampf((_level - float(r["from"])) * 4.0 + 0.1, 0.0, 1.0)
		n.rotate_object_local(Vector3.UP, float(r["speed"]) * (0.5 + _level) * delta)
		n.scale = Vector3.ONE * (1.0 + after * 1.2)
		n.transparency = 1.0 - on * live
	for p in _pillars:
		var n := p["node"] as MeshInstance3D
		var on := clampf((_level - float(p["from"])) * 2.5, 0.0, 1.0)
		var flick := 0.75 + 0.25 * sin(_t * 7.0 + float(p["phase"]))
		n.transparency = 1.0 - on * flick * maxf(0.0, 1.0 - after * 1.3) * 0.8
	var glow := pow(_level, 2.2) * 0.85
	if _burst_t >= 0.0:
		glow = maxf(0.0, 1.0 - _burst_t / 1.8)
	_overlay.albedo_color.a = glow
	_light.light_energy = (0.3 + _level * 1.0) * (live if _burst_t < 0.0 else maxf(live, 0.65)) + (2.5 * maxf(0.0, 1.0 - _burst_t / 0.8) if _burst_t >= 0.0 else 0.0)
	if _burst_t >= 0.0:
		_light.light_color = GOLD.lerp(COOL, clampf(_burst_t / 1.4, 0.0, 1.0))   # paljastus viileässä valossa: uuden ihon väri näkyy omana itsenään
		var k := clampf(_burst_t / 0.7, 0.0, 1.0)
		_core.scale = Vector3.ONE * _size * (1.2 + k * 4.0)
		_core_mat.albedo_color.a = (1.0 - k)
		_core.visible = k < 1.0
		_screen.color.a = 0.85 * maxf(0.0, 1.0 - _burst_t / 0.9)
		for m in _rays:
			var mi := m as MeshInstance3D
			mi.scale = Vector3(1.0, 0.4 + minf(_burst_t * 3.0, 1.1), 1.0)
			mi.transparency = clampf(_burst_t / 0.9, 0.0, 1.0)
	else:
		# juuri ennen purkausta ruutu alkaa vaaleta
		_screen.color.a = clampf((_level - 0.92) / 0.08, 0.0, 1.0) * 0.6


func _set_overlay(mat: Material) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	for mi in _target.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = mat


func _additive(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


## Pehmeäreunainen valopallo (purkauksen ydin).
func _glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## Pystysuuntainen valokeila: kirkas keskeltä, häipyy reunoille ja päihin.
func _beam_texture() -> ImageTexture:
	var img := Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 16:
			var ax := 1.0 - absf((x + 0.5) / 8.0 - 1.0)
			var ay := sin(PI * (y + 0.5) / 64.0)
			img.set_pixel(x, y, Color(1, 1, 1, ax * ax * ay))
	return ImageTexture.create_from_image(img)


## Vaakasuuntainen kapeneva kaari (häntä ohut ja himmeä, kärki leveä ja kirkas).
func _arc_mesh(radius: float, width: float, span: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := 48
	for i in n + 1:
		var f := float(i) / n
		var a := span * f
		var w := width * sin(PI * pow(f, 1.6))
		var dir := Vector3(cos(a), 0, sin(a))
		st.set_color(Color(1, 1, 1, f))
		st.add_vertex(dir * (radius - w) + Vector3(0, -w * 0.6, 0))
		st.set_color(Color(1, 1, 1, f))
		st.add_vertex(dir * (radius + w) + Vector3(0, w * 0.6, 0))
	return st.commit()


## Kulmikkaat valosirpaleet (vinoneliöt): latauksessa nousevat, purkauksessa lentävät ulos.
func _shards(amount: int, life: float, vmin: float, vmax: float, once: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.95 if once else 0.0
	p.direction = Vector3.UP
	p.spread = 180.0 if once else 8.0
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector3(0, -2.0, 0) if once else Vector3(0, 0.4, 0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.0
	p.particle_flag_rotate_y = false
	var d := SphereMesh.new()   # neljä sivua ja yksi rengas = vinoneliösirpale
	d.radial_segments = 4
	d.rings = 1
	d.radius = _size * 0.035
	d.height = _size * 0.16
	p.mesh = d
	var m := _additive(PALE)
	m.albedo_color.a = 0.9
	p.material_override = m
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.emitting = true
	return p
