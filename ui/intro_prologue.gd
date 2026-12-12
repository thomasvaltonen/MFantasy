class_name IntroPrologue
extends Node3D
## Intron alkuosa (70 s), elokuvamainen: kerrotaan kuvalla ja äänellä, ei selostuksella. Otoslista ja perustelut: docs/archive/intro/intro-shotlist.md.
## Siluetit nuotiota vasten, lähikuvat, varjoteatteri, valo kertojana, rummut ja hiljaisuus. Ruututekstinä vain yksi sana (data/intro.json).
## Kaikki on ajan funktio (`_update(t)`), joten otokset voi kuvata mistä tahansa hetkestä (debug/shots/prologue_shots.tscn).
## Rakennetaan kaukana pelin alueesta; kamerassa oma ympäristö. Päättyy valkoiseen (pinnan murtuminen), josta Intro jatkaa lyhennettyä heräämistä.

const ORIGIN := Vector3(0.0, 3000.0, 0.0)
const WATER_Y := -200.0
const SEABED_Y := -214.6
const FIRE := Vector3(0, 0, 4)
const NEWBORN_REST := Vector3(-0.4, 0, 2.0)
const SHADOW_X := 80.0
const EX := 800.0   ## kuilun reunan kohtauksen x-siirto: oma näyttämö kaukana leiristä (maa ei yllä, oma kalliolaatta)
const NEWBORN_TINT := Color(0.5, 0.6, 1.15)   ## väärä väri: kylmä sinivioletti (muut ovat vihertävän ruskeita)
## Otosten alkuajat (s): 1 hiillos, 2 tanssi, 3 käsi, 4 rinki, 5 varjo, 6 päällikkö, 7 reuna, 8 pudotus, 9 vesi, 10 herääminen, 11 nousu
const SHOTS := [0.0, 4.0, 13.0, 19.0, 24.0, 31.0, 36.0, 42.0, 50.0, 58.0, 63.0]
const T_CHANT_STOP := 17.0
const LIP_Z := -10.2
var _moon: DirectionalLight3D
var _cliff_scenes: Array = []
var _cliff_col: Array = []
const CLIFF_W := 8.0
const CLIFF_H := 7.8
const CLIFF_YAW := 3.14159
var _mound: MeshInstance3D
var _baby_model: Node3D
var _hands_cam_pos := Vector3.ZERO
const BABY_SCN := "res://assets/intro_meshy/intro_swaddled_goblin.glb"
const HANDS_SCN := "res://assets/intro_meshy/intro_gripping_hands.glb"
const BABY_SCALE := 0.55
const BABY_YAW := 3.14159
const HX := 1500.0
const T_HANDS := 16.0
const HANDS_YAW := 0.0
var _hands_light: OmniLight3D
var _baby_light: OmniLight3D
const T_PUSH := 38.6
const T_FALL := 40.4
const T_IMPACT := 50.0
const T_SURFACE := 68.6

signal finished

var length := 70.0
var t := 0.0
var done := false
var muted := false   ## kuvaustyökalu: ei ääniä
var cam: Camera3D
var _lines: Array = []
var _label: Label
var _fade: ColorRect
var _flash: ColorRect
var _line_idx := -1
var _env_camp: Environment
var _env_shadow: Environment
var _env_fall: Environment
var _env_edge: Environment
var _env_water: Environment
var _stage := -1
var _fire_light: OmniLight3D
var _fire_base := Color(1.0, 0.55, 0.22)
var _spark: MeshInstance3D
var _spark_light: OmniLight3D
var _embers: CPUParticles3D
var _flames: CPUParticles3D
var _chief: Node3D
var _dancers: Array = []
var _dancer_base: Array = []
var _ring: Array = []
var _newborn: Node3D
var _parent_gob: Node3D
var _edge_crowd: Array = []
var _staff_push: MeshInstance3D
var _staff_pivot: Node3D
var _staff_light: OmniLight3D
var _shadow_newborn: Node3D
var _shaman_fig: Node3D
var _shadow_light: OmniLight3D
var _bubbles: CPUParticles3D
var _sea_goblin: Node3D
var _fall_light: OmniLight3D
var _sea_light: OmniLight3D
var _face_light: OmniLight3D
var _cues: Array = []
var _cue_idx := 0
var _loops := {}
var _streams := {}

const SKY_SHADER := """
shader_type sky;
uniform vec3 horizon = vec3(0.05, 0.03, 0.03);
uniform vec3 zenith = vec3(0.004, 0.007, 0.02);
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col = mix(horizon, zenith, clamp(d.y * 2.0, 0.0, 1.0));
	vec3 g = floor(d * 260.0);
	float r = h(g);
	float s = step(0.9972, r) * smoothstep(-0.02, 0.35, d.y);
	col += vec3(0.8, 0.85, 1.0) * s * (0.5 + 0.9 * h(g + 3.0));
	COLOR = col;
}
"""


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
	_build_cliff()
	_build_camp()
	_build_edge_set()
	_build_shadow_set()
	_build_seabed()
	_build_hands_set()
	cam = Camera3D.new()
	cam.far = 500.0
	cam.fov = 62.0
	cam.environment = _env_camp
	add_child(cam)
	cam.current = true
	_build_ui()
	_build_cues()
	_update(0.0)


# --- Ympäristöt ----------------------------------------------------------------------------------

func _env(bg_sky: bool, ambient: Color, amb: float, fog_col: Color, fog_dens: float, glow := true) -> Environment:
	var e := Environment.new()
	if bg_sky:
		var sky := Sky.new()
		var sm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SKY_SHADER
		sm.shader = sh
		sky.sky_material = sm
		e.background_mode = Environment.BG_SKY
		e.sky = sky
	else:
		e.background_mode = Environment.BG_COLOR
		e.background_color = fog_col
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = amb
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = fog_dens > 0.0
	e.fog_light_color = fog_col
	e.fog_density = fog_dens
	if glow:
		e.glow_enabled = true
		e.glow_intensity = 0.9
		e.glow_bloom = 0.12
		e.glow_hdr_threshold = 0.85
	return e


func _build_envs() -> void:
	_env_camp = _env(true, Color(0.3, 0.24, 0.26), 0.12, Color(0.04, 0.03, 0.04), 0.008)
	_env_shadow = _env(false, Color(0.1, 0.07, 0.05), 0.15, Color(0.03, 0.02, 0.02), 0.0, false)
	_env_edge = _env(true, Color(0.25, 0.22, 0.3), 0.18, Color(0.01, 0.02, 0.05), 0.0035)
	_env_fall = _env(true, Color(0.16, 0.2, 0.36), 0.25, Color(0.005, 0.01, 0.03), 0.02)
	_env_water = _env(false, Color(0.12, 0.3, 0.38), 0.75, Color(0.02, 0.1, 0.13), 0.08)


# --- Materiaalit ja apuja ------------------------------------------------------------------------

func _mat(c: Color, rough := 0.9, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _noise_tex(freq: float, seed_v: int, tint_a: Color, tint_b: Color, size := 256) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.fractal_octaves = 4
	var img := n.get_image(size, size, false, false)
	for y in size:
		for x in size:
			var v := img.get_pixel(x, y).r
			img.set_pixel(x, y, tint_a.lerp(tint_b, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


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


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _goblin(tint: Color, scale_: float, pos: Vector3, face: Vector3, parent: Node3D = null) -> Node3D:
	var g := GoblinRig.create(tint)
	g.scale = Vector3.ONE * scale_
	g.position = pos
	var dir := face - pos
	g.rotation.y = atan2(-dir.x, -dir.z)
	(parent if parent != null else self).add_child(g)
	var ap := GoblinRig.anim_player(g)
	if ap != null and ap.has_animation("Idle"):
		ap.play("Idle")
		ap.seek(randf() * 1.5, true)
	return g


func _figure(model_id: String, pos: Vector3, face: Vector3, parent: Node3D) -> Node3D:
	var em := EnemyModel.create(model_id, Color.WHITE, 1.0)
	em.root.position = pos
	var dir := face - pos
	em.root.rotation.y = atan2(-dir.x, -dir.z)
	parent.add_child(em.root)
	em.play("idle")
	em.root.set_meta("model", em)
	return em.root


## Skaalaa ja nostaa mallin niin, että pisin mitta on `longest` ja pohja on origossa.
func _fit(node: Node3D, longest: float) -> void:
	var bb := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != node.get_parent() and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	if first:
		return
	var s := longest / maxf(maxf(bb.size.x, bb.size.y), bb.size.z)
	node.scale = Vector3.ONE * s
	node.position.y -= bb.position.y * s


# --- Rakennus: kallio, leiri ---------------------------------------------------------------------

func _build_cliff() -> void:
	# kallion kärki: leiri on tasanteella; kuilun seinä putoaa 200 m
	var rock := _mat(Color.WHITE, 1.0)
	rock.albedo_texture = _noise_tex(0.02, 11, Color(0.03, 0.028, 0.03), Color(0.1, 0.09, 0.09))
	rock.uv1_scale = Vector3(0.12, 0.12, 0.12)
	rock.uv1_triplanar = true
	_mesh(self, _box(Vector3(46, 200, 46)), rock, Vector3(0, -100.0, 12))
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in 0:
		var wy := -2.0 - float(i) * 3.2
		var wx := rng.randf_range(-9.0, 9.0)
		_mesh(self, _box(Vector3(rng.randf_range(0.8, 3.2), rng.randf_range(0.5, 1.6), rng.randf_range(0.6, 1.4))), rock, Vector3(wx, wy, -11.2), Vector3(0, rng.randf_range(-12, 12), 0))
	for i in 12:
		var a := rng.randf() * TAU
		var r := 14.0 + rng.randf() * 6.0
		var rp := Vector3(cos(a) * r, 0.3, 4.0 + sin(a) * r * 0.8)
		if rp.z < -7.0:
			continue
		_mesh(self, _sphere(0.4 + rng.randf() * 0.8), rock, rp)


func _build_camp() -> void:
	var od := FlatOutdoor.new()
	od.cfg = {"route": {"points": [[0.0, 40.0]]}}
	add_child(od)
	od.build_ember_camp(Vector2(0, 4))
	_fire_light = od.ember_light
	_chief = od.ember_figures.get("ember_chief")
	_embers = _first_particles(od)
	_flames = od.find_child("Flames", true, false) as CPUParticles3D
	for pc in od.find_children("*", "CPUParticles3D", true, false):
		if absf((pc as CPUParticles3D).lifetime - 7.0) < 0.01:
			(pc as CPUParticles3D).visible = false   # savu ei kuulu yökuviin
	# alkukipinä (otos 1): pieni hehkuva piste hiillosten kohdalla
	_spark = _mesh(self, _sphere(0.06), _mat(Color(1.0, 0.4, 0.1), 0.5, 8.0), FIRE + Vector3(0.0, 0.14, 0.0))
	_spark_light = OmniLight3D.new()
	_spark_light.light_color = Color(1.0, 0.5, 0.15)
	_spark_light.omni_range = 5.0
	_spark_light.position = FIRE + Vector3(0.0, 0.25, 0.0)
	add_child(_spark_light)
	# tanssijat: nuotion takana, kamera on heidän takanaan (otos 2) ja edessään (otos 4)
	var spots := [Vector2(-1.7, 6.0), Vector2(-3.3, 7.4), Vector2(-5.2, 6.0), Vector2(-2.4, 9.0), Vector2(-6.2, 8.2),
		Vector2(1.7, 6.2), Vector2(3.4, 8.2), Vector2(5.6, 6.6), Vector2(2.6, 10.2), Vector2(6.6, 9.0), Vector2(0.0, 8.6)]
	var tints := [Color(0.62, 0.55, 0.34), Color(0.55, 0.5, 0.34), Color(0.6, 0.5, 0.38), Color(0.5, 0.52, 0.34)]
	for i in spots.size():
		var p := Vector3(spots[i].x, 0, spots[i].y)
		var g := _goblin((tints[i % 4] as Color).darkened(randf() * 0.15), 0.6 + 0.05 * float(i % 3), p, FIRE)
		_dancers.append(g)
		_dancer_base.append([p, g.rotation.y])
		var ang := deg_to_rad(float([40.0, -42.0, 56.0, -58.0, 72.0, -74.0, 90.0, -92.0, 108.0, -110.0, 130.0][i % 11]))
		var rad: float = [2.2, 2.4, 2.9, 2.8, 2.4, 2.6, 2.9, 3.0, 2.6, 2.7, 3.2][i % 11]
		_ring.append(NEWBORN_REST + Vector3(sin(ang) * rad, 0, cos(ang) * rad))
	# vastasyntynyt (vaaleansininen) ja viereinen aikuinen (käsien vertailu otoksessa 3)
	_newborn = Node3D.new()   # kapaloitu vauva (Meshy-malli), pää +y-päässä
	_newborn.position = NEWBORN_REST
	add_child(_newborn)
	_baby_model = (load(BABY_SCN) as PackedScene).instantiate()
	_baby_model.scale = Vector3.ONE * BABY_SCALE
	_baby_model.rotation.y = BABY_YAW
	_newborn.add_child(_baby_model)
	_parent_gob = _goblin(Color(0.5, 0.45, 0.25), 0.66, NEWBORN_REST + Vector3(0.5, 0, 0.0), FIRE)
	# vastasyntyneen alla nahkakääre: näyttää juuri syntyneeltä, ei seisovalta
	var hide := _mat(Color(0.28, 0.19, 0.11), 1.0)
	_mound = _mesh(self, _sphere(0.24), hide, NEWBORN_REST + Vector3(0, 0.0, 0.0))
	_mound.scale = Vector3(1.0, 0.2, 1.0)


## Luun maailmapaikka (prologin paikallisessa koordinaatistossa).
func _bone_pos(g: Node3D, bone: String) -> Vector3:
	var sk := GoblinRig.skeleton(g)
	var i := sk.find_bone(bone)
	if sk == null or i < 0:
		return g.position + Vector3(0, 0.25, 0)
	return (sk.global_transform * sk.get_bone_global_pose(i)).origin - global_position


## Shamaanin oikea käsi (luun nimestä): sauva kiinnitetään tähän, jotta varjossa sauva lähtee kädestä.
func _hand_world(g: Node3D) -> Vector3:
	var sk := GoblinRig.skeleton(g)
	if sk == null:
		sk = _find_skeleton(g)
	if sk == null:
		return Vector3.ZERO
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower()
		if bn.contains("righthand") or bn.contains("hand.r") or bn.contains("hand_r"):
			return (sk.global_transform * sk.get_bone_global_pose(i)).origin - global_position
	return Vector3.ZERO


func _find_skeleton(n: Node) -> Skeleton3D:
	for c in n.find_children("*", "Skeleton3D", true, false):
		return c as Skeleton3D
	return null


func _first_particles(n: Node) -> CPUParticles3D:
	for c in n.find_children("*", "CPUParticles3D", true, false):
		return c as CPUParticles3D
	return null


# --- Rakennus: kuilun reuna (otokset 7 ja 8) -----------------------------------------------------

func _build_edge_set() -> void:
	var xs := [-3.6, -2.5, -1.5, 1.7, 2.7, 3.7]
	for i in xs.size():
		var p := Vector3(EX + float(xs[i]), 0, -8.3 + float(i % 2) * 0.5)
		_edge_crowd.append(_goblin(Color(0.5, 0.45, 0.25), 0.62, p, Vector3(EX + float(xs[i]), 0, -20.0)))
	_staff_push = _mesh(self, _cyl(0.035, 3.0), _mat(Color(0.2, 0.13, 0.08)), Vector3(EX, 0.4, -6.0), Vector3(90, 0, 0))
	# kuilun suulta nouseva lämmin hehku (leirin tuli) ja pölyhiukkaset, jotka vilahtavat ohi putoamisen aikana
	var halo := Sprite3D.new()
	var gt := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.set_color(0, Color(1.0, 0.6, 0.25, 0.7))
	gg.set_color(1, Color(1.0, 0.4, 0.1, 0.0))
	gt.gradient = gg
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 128
	gt.height = 128
	halo.texture = gt
	halo.pixel_size = 0.07
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.transparent = true
	halo.modulate = Color(1, 1, 1, 1)
	halo.position = Vector3(EX, 1.0, 40.0)
	halo.pixel_size = 0.02
	halo.name = "Halo"
	add_child(halo)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _sphere(0.03)
	mm.instance_count = 160
	var r2 := RandomNumberGenerator.new()
	r2.seed = 5
	for i in 160:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(EX + r2.randf_range(-5.0, 5.0), -r2.randf() * 170.0 - 4.0, r2.randf_range(-13.0, -9.5))))
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = mm
	dust.material_override = _mat(Color(0.6, 0.7, 1.0), 0.5, 1.6)
	add_child(dust)
	var lake := _mat(Color(0.45, 0.75, 1.0), 0.2, 2.4)
	var lq := QuadMesh.new()
	lq.size = Vector2(60, 60)
	_mesh(self, lq, lake, Vector3(EX, -150.0, -30.0), Vector3(-90, 0, 0))
	_build_ledge()
	_fall_light = OmniLight3D.new()
	_fall_light.light_color = Color(0.5, 0.6, 1.0)
	_fall_light.omni_range = 16.0
	_fall_light.light_energy = 1.0
	add_child(_fall_light)


func _set_layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = mask
	for c in n.get_children():
		_set_layers(c, mask)


func _cliff_tile(i: int) -> Node3D:
	var n: Node3D = (_cliff_scenes[i % _cliff_scenes.size()] as PackedScene).instantiate()
	n.scale = Vector3.ONE * CLIFF_W
	n.rotation.y = CLIFF_YAW + (PI if i % 2 == 1 else 0.0) * 0.0
	return n


func _rock_mat(tint_a: Color, tint_b: Color, seed_v: int) -> StandardMaterial3D:
	var m := _mat(Color.WHITE, 1.0)
	m.albedo_texture = _noise_tex(0.05, seed_v, tint_a, tint_b)
	m.uv1_scale = Vector3(3, 3, 3)
	m.uv1_triplanar = true
	return m


func _build_ledge() -> void:
	# kalliolaatta, jonka reuna (z = LIP_Z) päättyy kuiluun; vastakkainen seinä kaukana ja kylmä kuunvalo (vain taso 4)
	var rock := _rock_mat(Color(0.04, 0.04, 0.06), Color(0.2, 0.2, 0.27), 11)
	var root := Node3D.new()
	add_child(root)
	_mesh(root, _box(Vector3(60, 60, 40)), rock, Vector3(EX, -30.0, LIP_Z + 20.0))
	# reunan seinä: Meshy-kalliokielekkeet (3 muotoa) riviin lipan alle ja pystysuunnassa toistuva pylväs putoamisen ajaksi
	_cliff_scenes.clear()
	for nm in ["modular", "split", "stepped"]:
		_cliff_scenes.append(load("res://assets/intro_meshy/low_poly_%s_cliff_ledge.glb" % nm))
	for i in 6:
		var tile := _cliff_tile(i)
		tile.position = Vector3(EX + (float(i) - 2.5) * CLIFF_W * 0.92, -CLIFF_H, LIP_Z - 2.0)
		root.add_child(tile)
	for j in 4:
		var tile2 := _cliff_tile(j + 1)
		root.add_child(tile2)
		_cliff_col.append(tile2)
	# vastakkainen kuilunseinä ja sen kapea kallioreuna kaukana
	var far := _rock_mat(Color(0.03, 0.05, 0.1), Color(0.12, 0.17, 0.3), 5)
	far.emission_enabled = true
	far.emission = Color(0.03, 0.05, 0.11)
	far.emission_energy_multiplier = 1.0
	_mesh(root, _box(Vector3(200, 160, 10)), far, Vector3(EX, -50.0, LIP_Z - 55.0))
	_mesh(root, _box(Vector3(12, 5, 6)), far, Vector3(EX - 8.0, 3.5, LIP_Z - 51.0), Vector3(0, 0, 4))
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color(0.5, 0.62, 1.0)
	_moon.light_energy = 0.3
	_moon.light_cull_mask = 4
	_moon.rotation_degrees = Vector3(-35.0, 140.0, 0.0)
	add_child(_moon)
	_baby_light = OmniLight3D.new()
	_baby_light.light_color = Color(0.55, 0.7, 1.0)
	_baby_light.omni_range = 5.0
	_baby_light.light_energy = 1.2
	_baby_light.position = Vector3(EX + 0.9, 1.0, -8.6)
	add_child(_baby_light)
	_set_layers(root, 5)
	for g in _edge_crowd:
		_set_layers(g as Node, 5)
	_set_layers(_newborn, 5)


func _build_hands_set() -> void:
	# otos 3b: pieni käsi aikuisen kädellä (Meshy-malli), lämmin tulen valo
	var h: Node3D = (load(HANDS_SCN) as PackedScene).instantiate()
	h.scale = Vector3.ONE * 0.9
	h.position = Vector3(HX, 0.0, 0.0)
	h.rotation.y = HANDS_YAW
	add_child(h)
	_hands_light = OmniLight3D.new()
	_hands_light.light_color = Color(1.0, 0.55, 0.22)
	_hands_light.omni_range = 4.0
	_hands_light.light_energy = 1.3
	add_child(_hands_light)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.5, 0.6, 1.0)
	fill.omni_range = 4.0
	fill.light_energy = 0.4
	fill.position = Vector3(HX - 0.8, 0.6, -0.4)
	add_child(fill)


# --- Rakennus: varjoteatteri (otos 5) ------------------------------------------------------------

func _layer2(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 2
	for c in n.get_children():
		_layer2(c)


func _build_shadow_set() -> void:
	# varjoteatteri: suuntavalo (vain taso 2) heittää terävän, ortografisen varjon nahkaseinälle; esiintyjät ovat kameran takana
	var root := Node3D.new()
	root.position = Vector3(SHADOW_X, 0, 0)
	add_child(root)
	var wall := _mat(Color.WHITE, 1.0)
	wall.albedo_texture = _noise_tex(0.03, 5, Color(0.34, 0.23, 0.14), Color(0.56, 0.4, 0.24))
	var q := QuadMesh.new()
	q.size = Vector2(16, 9)
	var wall_mi := _mesh(root, q, wall, Vector3(0, 3.0, 0))
	wall_mi.layers = 2
	var dl := DirectionalLight3D.new()
	dl.light_color = Color(1.0, 0.58, 0.26)
	dl.light_energy = 1.5
	dl.light_cull_mask = 2
	dl.shadow_enabled = true
	dl.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	dl.directional_shadow_max_distance = 12.0
	dl.shadow_blur = 1.6
	root.add_child(dl)   # katsoo oletuksena -Z eli seinää kohti
	_shadow_light = OmniLight3D.new()   # pehmeä valon laskeuma seinälle (ei varjoa)
	_shadow_light.light_color = Color(1.0, 0.5, 0.2)
	_shadow_light.light_cull_mask = 2
	_shadow_light.omni_range = 9.0
	_shadow_light.light_energy = 0.9
	_shadow_light.position = Vector3(-0.3, 1.2, 1.2)
	root.add_child(_shadow_light)
	var sh := _figure("goblin_magic_2", Vector3(-0.2, 0, 3.2), Vector3(-9.0, 0, 3.2), root)
	sh.rotation.y = PI / 2.0   # katsoo vasemmalle (-x), profiilisiluetti
	sh.scale *= 1.9
	_shaman_fig = sh
	_staff_pivot = Node3D.new()
	_staff_pivot.position = Vector3(-0.75, 1.45, 3.2)
	_staff_pivot.scale = Vector3.ONE * 1.3
	root.add_child(_staff_pivot)
	_mesh(_staff_pivot, _cyl(0.022, 1.3), _mat(Color(0.2, 0.13, 0.08)), Vector3(0, 0.65, 0))
	_mesh(_staff_pivot, _sphere(0.07), _mat(Color(0.7, 0.45, 1.0), 0.4, 4.0), Vector3(0, 1.33, 0))
	_face_light = OmniLight3D.new()
	_face_light.light_color = Color(0.45, 0.6, 1.0)
	_face_light.omni_range = 1.6
	_face_light.light_energy = 0.0
	add_child(_face_light)
	_staff_light = OmniLight3D.new()
	_staff_light.light_color = Color(0.6, 0.35, 1.0)
	_staff_light.light_cull_mask = 2
	_staff_light.omni_range = 4.0
	_staff_light.light_energy = 0.0
	_staff_light.position = Vector3(0, 1.3, 0)
	_staff_pivot.add_child(_staff_light)
	_shadow_newborn = _goblin(NEWBORN_TINT, 0.8, Vector3(-1.7, 0, 3.2), Vector3(-9.0, 0, 3.2), root)
	_layer2(sh)
	_layer2(_staff_pivot)
	_layer2(_shadow_newborn)


# --- Rakennus: pohja (otokset 9–11) --------------------------------------------------------------

func _build_seabed() -> void:
	var floor_m := _mat(Color.WHITE, 1.0)
	floor_m.albedo_texture = _noise_tex(0.05, 3, Color(0.04, 0.06, 0.06), Color(0.14, 0.17, 0.16))
	floor_m.uv1_scale = Vector3(0.1, 0.1, 0.1)
	floor_m.uv1_triplanar = true
	_mesh(self, _box(Vector3(60, 1, 60)), floor_m, Vector3(0, SEABED_Y - 0.5, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var bone_scenes: Array = []
	for pth in ["res://assets/cemetery/bones_1.glb", "res://assets/cemetery/bones_2.glb", "res://assets/cemetery/bones_group.glb"]:
		if ResourceLoader.exists(pth):
			bone_scenes.append(load(pth))
	var skull: PackedScene = load("res://assets/props/Skull.fbx") if ResourceLoader.exists("res://assets/props/Skull.fbx") else null
	for i in 38:
		var a := rng.randf() * TAU
		var r := 0.9 + rng.randf() * 6.5
		var inst: Node3D = null
		var size := 0.5 + rng.randf() * 0.5
		if skull != null and i % 5 == 0:
			inst = skull.instantiate() as Node3D
			size = 0.34
		elif not bone_scenes.is_empty():
			inst = (bone_scenes[i % bone_scenes.size()] as PackedScene).instantiate() as Node3D
			size = 0.8 + rng.randf() * 0.9
		if inst == null:
			continue
		var holder := Node3D.new()
		holder.position = Vector3(cos(a) * r, SEABED_Y, sin(a) * r)
		holder.rotation.y = rng.randf() * TAU
		add_child(holder)
		holder.add_child(inst)
		_fit(inst, size)
		inst.rotation_degrees.x = rng.randf_range(-8, 8)
	var sun := SpotLight3D.new()
	sun.light_color = Color(0.7, 0.9, 1.0)
	sun.light_energy = 7.0
	sun.spot_range = 45.0
	sun.spot_angle = 26.0
	sun.position = Vector3(0, WATER_Y + 4.0, 0)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.3, 0.6, 0.7)
	fill.omni_range = 9.0
	fill.light_energy = 0.9
	fill.position = Vector3(2.0, SEABED_Y + 1.5, 2.0)
	add_child(fill)
	# vedenpinta alhaalta katsottuna: kirkas taso
	var surf := _mat(Color(0.55, 0.85, 1.0), 0.1, 1.0)
	surf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sq := QuadMesh.new()
	sq.size = Vector2(120, 120)
	_mesh(self, sq, surf, Vector3(0, WATER_Y, 0), Vector3(-90, 0, 0))
	_sea_goblin = _goblin(NEWBORN_TINT, 0.4, Vector3(0.1, WATER_Y - 1.0, 0.2), Vector3(1, WATER_Y, 0))
	_sea_light = OmniLight3D.new()
	_sea_light.light_color = Color(0.5, 0.8, 1.0)
	_sea_light.omni_range = 5.0
	_sea_light.light_energy = 1.4
	add_child(_sea_light)
	_bubbles = CPUParticles3D.new()
	_bubbles.amount = 26
	_bubbles.lifetime = 3.2
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 18.0
	_bubbles.initial_velocity_min = 0.5
	_bubbles.initial_velocity_max = 1.1
	_bubbles.gravity = Vector3.ZERO
	_bubbles.mesh = _sphere(0.008)
	_bubbles.material_override = _mat(Color(0.75, 0.92, 1.0, 0.6), 0.2, 0.6)
	add_child(_bubbles)


# --- UI ------------------------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0.0)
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
	_label = Label.new()
	_label.add_theme_font_override("font", UiStyle.title_font())
	_label.add_theme_font_size_override("font_size", 46)
	_label.add_theme_color_override("font_color", Color(0.93, 0.86, 0.72))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 10)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_bottom = -120
	_label.modulate.a = 0.0
	root.add_child(_label)


# --- Ääni ----------------------------------------------------------------------------------------

func _stream(sname: String) -> AudioStream:
	if not _streams.has(sname):
		var p := "res://assets/audio/intro/%s.wav" % sname
		_streams[sname] = load(p) if ResourceLoader.exists(p) else null
	return _streams[sname]


func _shot_play(sname: String, db := 0.0, pitch := 1.0) -> void:
	var s := _stream(sname)
	if s == null:
		return
	var pl := AudioStreamPlayer.new()
	pl.stream = s
	pl.volume_db = db
	pl.pitch_scale = pitch
	add_child(pl)
	pl.play()
	pl.finished.connect(pl.queue_free)


func _loop_start(sname: String, db: float, looped := true) -> void:
	var s := _stream(sname)
	if s == null:
		return
	var st: AudioStream = s
	if looped:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / 2
		st = w
	var pl := AudioStreamPlayer.new()
	pl.stream = st
	pl.volume_db = db
	add_child(pl)
	pl.play()
	_loops[sname] = pl


func _loop_stop(sname: String) -> void:
	if _loops.has(sname):
		(_loops[sname] as AudioStreamPlayer).queue_free()
		_loops.erase(sname)


func _loop_db(sname: String, db: float) -> void:
	if _loops.has(sname):
		(_loops[sname] as AudioStreamPlayer).volume_db = db


func _build_cues() -> void:
	var c := _cues
	# otos 1: kaukainen syke ja tuuli, kipinä
	c.append([0.0, func() -> void: _loop_start("wind", -34.0)])
	for i in 3:
		c.append([0.6 + 1.6 * float(i), func() -> void: _shot_play("heartbeat", -22.0 + float(i) * 2.0, 0.85)])
	c.append([0.9, func() -> void: _shot_play("newborn_gasp", -12.0)])
	c.append([1.7, func() -> void: _shot_play("newborn_cry", -7.0)])
	c.append([2.6, func() -> void: Sfx.play("fire_loop", 0.0, -16.0, 1.0, 22.0)])
	# otokset 2 ja 3: rummut ja laulu, katkeaa kesken
	c.append([4.1, func() -> void: _loop_start("chant", -60.0, false)])
	var bt := 4.0
	var k := 0
	while bt < T_CHANT_STOP:
		var step := k % 8
		var nm := "drum_low" if step in [0, 3, 4] else ("drum_mid" if step in [2, 6] else "drum_high")
		var db := -9.0 if nm == "drum_low" else (-12.0 if nm == "drum_mid" else -16.0)
		db -= 8.0 * (1.0 - clampf((bt - 4.0) / 3.0, 0.2, 1.0))
		c.append([bt, func() -> void: _shot_play(nm, db)])
		bt += 0.25 if step in [5, 7] else 0.5
		k += 1
	c.append([T_CHANT_STOP, func() -> void: _loop_stop("chant")])
	# otos 4: kuiskaus hiljaisuudessa
	c.append([19.8, func() -> void: _shot_play("whisper_1", -15.0)])
	c.append([21.4, func() -> void: _shot_play("whisper_2", -17.0)])
	# otos 5: shamaanin mutina ja sydän
	c.append([24.3, func() -> void: _shot_play("mutter", -9.0)])
	for i in 8:
		c.append([24.8 + 1.4 * float(i), func() -> void: _shot_play("heartbeat", -16.0 + float(i) * 0.5, 0.9)])
	# otos 6: päällikkö, karjunta
	c.append([32.4, func() -> void: Sfx.play("growl_low", 0.0, -6.0, 0.8)])
	c.append([33.6, func() -> void: Sfx.play("roar", 0.0, -3.0, 0.75)])
	# otos 7: syke nopeutuu, työntö, huuto
	for i in 6:
		c.append([35.6 + 0.8 * float(i), func() -> void: _shot_play("heartbeat", -8.0, 1.1)])
	c.append([T_PUSH, func() -> void: Sfx.play("swing_heavy", 0.0, -8.0, 0.6)])
	c.append([T_FALL, func() -> void: Sfx.play("voice_goblin", 0.0, -4.0, 1.5)])
	# otos 8: pudotus (tuuli), isku ja hiljaisuus
	c.append([T_IMPACT - 0.05, func() -> void: _loop_stop("wind")])
	c.append([T_IMPACT, func() -> void: _shot_play("impact_water", -1.0)])
	# otokset 9–11: veden alla
	c.append([50.6, func() -> void: _loop_start("underwater", -24.0)])
	for i in 8:
		c.append([51.2 + 0.7 * float(i) + 0.13 * float(i % 3), func() -> void: _shot_play("bubble_%d" % (1 + i % 3), -14.0 + float(i % 3) * 2.0, 0.9 + 0.1 * float(i % 4))])
	for i in 14:
		c.append([51.5 + 1.1 * float(i), func() -> void: _shot_play("heartbeat", -13.0 + minf(float(i) * 0.5, 6.0), 0.7)])
	c.append([T_SURFACE - 0.3, func() -> void: _loop_stop("underwater")])
	c.append([T_SURFACE, func() -> void: _shot_play("surface_break", -2.0)])
	c.append([T_SURFACE + 0.5, func() -> void: Sfx.play("breath_heavy", 0.0, -2.0, 0.9)])
	c.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


# --- Kamera --------------------------------------------------------------------------------------

func _shot_index(tt: float) -> int:
	var idx := 0
	for i in SHOTS.size():
		if tt >= float(SHOTS[i]):
			idx = i
	return idx


func _keys(ks: Array, tt: float) -> Array:
	for i in ks.size() - 1:
		var k0: Array = ks[i]
		var k1: Array = ks[i + 1]
		if tt >= float(k0[0]) and tt <= float(k1[0]):
			var k := smoothstep(0.0, 1.0, (tt - float(k0[0])) / maxf(float(k1[0]) - float(k0[0]), 0.001))
			return [(k0[1] as Vector3).lerp(k1[1], k), (k0[2] as Vector3).lerp(k1[2], k), lerpf(float(k0[3]), float(k1[3]), k)]
	var last: Array = ks[ks.size() - 1]
	return [last[1], last[2], last[3]]


func _set_cam(p: Vector3, look: Vector3, fov: float, shake := 0.0) -> void:
	if shake > 0.0:
		p += Vector3(sin(t * 61.0), sin(t * 47.0 + 1.0), sin(t * 53.0 + 2.0)) * shake * Settings.get_value("camera_shake")
	cam.position = p
	cam.fov = fov
	if (look - p).length() > 0.01:
		cam.look_at(position + look, Vector3.UP)


# --- Aika -> kuva --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if done:
		return
	t += delta
	_update(delta)
	if t >= length:
		done = true
		finished.emit()


func _fall_y(tt: float) -> float:
	var s := maxf(tt - T_FALL, 0.0)
	var vt := 28.0
	return -(vt * s - (vt * vt / 9.8) * (1.0 - exp(-9.8 * s / vt)))


func _update(_delta: float) -> void:
	var shot := _shot_index(t)
	var st := 0
	if shot >= 8:
		st = 3
	elif shot == 7:
		st = 2
	elif shot == 4:
		st = 1
	if st != _stage:
		_stage = st
		cam.environment = [_env_camp, _env_shadow, _env_fall, _env_water, _env_edge][st]
	# nuotio ja ympäristö
	_fire_light.light_color = _fire_base * smoothstep(2.4, 4.4, t)
	if _embers != null:
		_embers.emitting = t > 3.2 and t < T_IMPACT
	if _flames != null:
		_flames.emitting = t > 3.6 and t < T_IMPACT
		_flames.visible = t > 3.6
	_spark.visible = t < 5.0
	_spark.scale = Vector3.ONE * (0.4 + 1.8 * smoothstep(0.8, 3.0, t))
	_spark_light.light_energy = 0.0 if t < 0.6 else 1.6 * smoothstep(0.6, 2.4, t) * (1.0 - smoothstep(3.6, 5.0, t))
	_env_camp.ambient_light_energy = lerpf(0.02, 0.13, smoothstep(2.5, 5.0, t))
	_update_actors()
	_face_light.light_energy = 0.0 if shot != 2 else _face_light.light_energy
	_update_camera(shot)
	_update_overlay()
	_update_audio()
	_run_cues()


func _update_actors() -> void:
	# tanssijat: rummun tahtiin keinuva siluetti (otos 2–3), jäätyvät laulun katketessa ja kääntyvät vastasyntynyttä kohti (otos 4)
	var dance := t >= 4.0 and t < T_CHANT_STOP
	var beat := (t - 4.0) / 0.5
	for i in _dancers.size():
		var g: Node3D = _dancers[i]
		var base: Array = _dancer_base[i]
		var bp: Vector3 = base[0]
		var by: float = base[1]
		var ph := float(i) * 0.7
		if dance:
			var amp := smoothstep(4.0, 6.5, t)
			g.position = bp + Vector3(0, absf(sin(beat * PI * 0.5 + ph)) * 0.07 * amp, 0)
			g.rotation = Vector3(0, by + sin(t * 0.8 + ph) * 0.9 * amp, sin(beat * PI * 0.5 + ph) * 0.1 * amp)
		else:
			# laulun katkettua tanssijat seisovat kehässä vastasyntyneen ympärillä ja kääntyvät yksi kerrallaan häntä kohti (leikkaus piilottaa siirron)
			var rp: Vector3 = _ring[i]
			var turn_to := atan2(-(NEWBORN_REST.x - rp.x), -(NEWBORN_REST.z - rp.z))
			var away := turn_to + PI + sin(float(i) * 1.9) * 0.9
			var k := smoothstep(0.0, 1.0, (t - (19.9 + float(i) * 0.3)) / 0.9)
			g.position = rp if t >= SHOTS[3] else bp
			g.rotation = Vector3(0, lerp_angle(away, turn_to, k), 0) if t >= SHOTS[3] else Vector3(0, by, 0)
	# vastasyntynyt: paikallaan (otokset 1–6), reunalla (7), putoaa (7–8), vedessä (9–11, oma hahmo)
	var nb_pos := NEWBORN_REST + Vector3(0, -0.01, 0)
	var nb_rot := Vector3(deg_to_rad(10.0) + 0.05 * sin(t * 4.6), atan2(0.4, -2.0), 0.07 * sin(t * 2.3))
	_mound.visible = false
	if t >= T_PUSH - 6.0:
		nb_pos = Vector3(EX, 0, -9.7)
		nb_rot = Vector3.ZERO
	if t >= T_PUSH:
		var k := smoothstep(0.0, 1.0, (t - T_PUSH - 0.9) / 1.4)
		nb_rot = Vector3(-k * deg_to_rad(105.0), 0, 0)
		nb_pos = Vector3(EX, 0, -9.7 - k * 1.0)
	if t >= T_FALL:
		nb_pos = Vector3(EX, _fall_y(t), -11.6)
		nb_rot = Vector3(-deg_to_rad(105.0) - (t - T_FALL) * 1.4, 0.4 * (t - T_FALL), 0.3 * sin((t - T_FALL) * 2.0))
	_newborn.visible = t < SHOTS[8]
	_newborn.scale = Vector3.ONE * (1.3 if t >= T_FALL else (1.15 if t >= T_PUSH - 6.0 else 1.0 + 0.03 * sin(t * 5.2)))
	_newborn.position = nb_pos
	_newborn.rotation = nb_rot
	_parent_gob.visible = t < 24.0
	# reunan joukko ja työntösauva (otos 7)
	var edge_on := t >= 34.0 and t < SHOTS[8]
	for g in _edge_crowd:
		(g as Node3D).visible = edge_on
	var push := smoothstep(0.0, 1.0, (t - T_PUSH) / 0.7)
	var retract := smoothstep(0.0, 1.0, (t - T_PUSH - 1.0) / 1.0)
	_staff_push.visible = false
	_staff_push.position = Vector3(EX, 0.42, lerpf(-5.5, -8.9, push) + retract * 2.4)
	(get_node("Halo") as Node3D).visible = t >= 34.0 and t < SHOTS[8]
	var fy := _fall_y(t) if t >= T_FALL else 0.0
	var k0 := int(floor(-fy / CLIFF_H))
	for j in _cliff_col.size():
		var lvl := maxi(k0 - 1, 0) + j + 1
		(_cliff_col[j] as Node3D).position = Vector3(EX, -float(lvl + 1) * CLIFF_H, LIP_Z - 2.0)
	_baby_light.position = Vector3(EX + 0.9, _fall_y(t) + 0.9, -10.6) if t >= T_FALL else Vector3(EX + 0.9, 1.0, -8.6)
	_baby_light.light_energy = 5.0 if t >= T_FALL else 1.2
	_fall_light.position = Vector3(EX, _fall_y(t) + 1.0, -8.0) if t >= T_FALL else Vector3(EX, 1.0, -8.0)
	# varjoteatteri: sauva nousee ja osoittaa vastasyntynyttä (otos 5)
	var lt := t - SHOTS[4]
	var up := smoothstep(0.0, 1.0, (lt - 1.6) / 1.6)
	var point := smoothstep(0.0, 1.0, (lt - 3.6) / 1.2)
	_staff_pivot.rotation = Vector3(0, 0, deg_to_rad(lerpf(4.0, 16.0, up) + point * 95.0))
	var hand := _hand_world(_shaman_fig)
	_staff_pivot.position = Vector3(hand.x - SHADOW_X, hand.y, 3.2) if hand != Vector3.ZERO else Vector3(-0.75, lerpf(1.35, 1.5, up), 3.2)
	_staff_light.light_energy = point * 1.6
	_update_sea_goblin()


func _update_sea_goblin() -> void:
	if t < SHOTS[8]:
		_sea_goblin.visible = false
		_bubbles.emitting = false
		return
	_sea_goblin.visible = true
	var s := t - SHOTS[8]
	var top := WATER_Y - 1.2
	var bottom := SEABED_Y + 0.14
	var pos := Vector3(0.1, maxf(top - s * 1.7, bottom), 0.2)
	var settle := smoothstep(0.0, 1.0, (s - 6.5) / 1.5)
	var rot := Vector3(lerpf(deg_to_rad(40.0), deg_to_rad(88.0), settle), 0.6 + s * 0.12, lerpf(0.5, 0.0, settle))
	if t >= SHOTS[9]:
		pos = Vector3(0.1, bottom, 0.2)
		rot = Vector3(deg_to_rad(88.0), 0.6, 0.0)
	if t >= SHOTS[10]:
		var a := t - SHOTS[10]
		var lift := smoothstep(0.0, 1.0, a / 1.2)
		var rise := (WATER_Y - 0.4 - bottom) * pow(clampf(a / (T_SURFACE - SHOTS[10]), 0.0, 1.0), 1.5)
		pos = Vector3(0.1 + sin(a * 1.2) * 0.12, bottom + rise * minf(lift + 0.0, 1.0), 0.2)
		rot = Vector3(lerpf(deg_to_rad(88.0), deg_to_rad(-12.0), smoothstep(0.0, 1.0, a / 2.0)), 0.6 + a * 0.3, sin(a * 1.6) * 0.15)
	_sea_goblin.position = pos
	_sea_goblin.rotation = rot
	_sea_light.position = pos + Vector3(1.4, 1.0, 1.4)
	_bubbles.position = pos + Vector3(0, 0.2, 0)
	_bubbles.emitting = t >= SHOTS[8] + 0.5 and t < T_SURFACE


func _update_camera(shot: int) -> void:
	var tt := t
	match shot:
		0:
			var nbp := NEWBORN_REST + Vector3(0, 0.2, 0)
			var k := _keys([[0.0, nbp + Vector3(0.75, 0.04, 1.05), nbp + Vector3(-0.05, 0.02, 0.0), 44.0], [4.0, nbp + Vector3(0.5, 0.06, 0.8), nbp + Vector3(-0.05, 0.04, 0.0), 38.0]], tt)
			_set_cam(k[0], k[1], k[2])
		1:
			var k := _keys([[4.0, Vector3(0.6, 0.9, 14.0), FIRE + Vector3(0, 0.9, 0), 58.0], [13.0, Vector3(0.2, 0.75, 10.6), FIRE + Vector3(0, 0.95, 0), 52.0]], tt)
			_set_cam(k[0], k[1], k[2])
		2:
			# lähikuva: vastasyntyneen kasvot tulen valossa (väärä, sinertävä sävy), hidas työntö; kamera tulen puolella
			var head := _newborn.to_global(_baby_model.basis * Vector3(0.0, 0.62, -0.2) * BABY_SCALE) - global_position
			var lt := tt - SHOTS[2]
			if tt >= T_HANDS:
				var hk := smoothstep(0.0, 1.0, (tt - T_HANDS) / (SHOTS[3] - T_HANDS))
				_set_cam(Vector3(HX + lerpf(0.55, 0.38, hk), 0.5, lerpf(0.75, 0.55, hk)), Vector3(HX - 0.05, 0.32, 0.0), 40.0)
				_hands_light.position = Vector3(HX + 0.6, 0.9, 0.9)
				_face_light.light_energy = 0.0
				return
			var dist := lerpf(0.75, 0.42, smoothstep(0.0, 1.0, lt / 6.0))
			_set_cam(head + Vector3(0.1, 0.3, dist), head + Vector3(0.0, -0.03, 0.0), 38.0)
			_face_light.position = head + Vector3(-0.25, 0.25, dist * 0.8)
			_face_light.light_energy = 1.3 * smoothstep(0.0, 1.5, lt)
		3:
			var k := _keys([[19.0, Vector3(-0.4, 0.55, 0.5), Vector3(-0.4, 0.5, 3.0), 52.0], [24.0, Vector3(-0.4, 0.5, 0.9), Vector3(-0.4, 0.55, 3.0), 44.0]], tt)
			_set_cam(k[0], k[1], k[2])
		4:
			var k := _keys([[24.0, Vector3(SHADOW_X - 0.4, 1.15, 2.4), Vector3(SHADOW_X - 0.7, 1.15, 0.0), 64.0], [31.0, Vector3(SHADOW_X - 0.6, 1.2, 2.2), Vector3(SHADOW_X - 0.9, 1.2, 0.0), 60.0]], tt)
			_set_cam(k[0], k[1], k[2])
		5:
			var head := _chief.position + Vector3(0, 1.95, 0)
			var to_fire := FIRE - _chief.position
			to_fire.y = 0
			var dirn := to_fire.normalized()
			var side := Vector3(-dirn.z, 0, dirn.x)
			var dist := lerpf(1.55, 0.95, smoothstep(0.0, 1.0, (tt - SHOTS[5]) / 5.0))
			var shake := 0.025 if (tt > 33.5 and tt < 35.2) else 0.0
			_set_cam(head + dirn * dist + side * 0.25 + Vector3(0, -0.1, 0), head + Vector3(0, -0.05, 0), 36.0, shake)
		6:
			var k := _keys([[36.0, Vector3(EX + 3.4, 0.45, -5.4), Vector3(EX - 0.2, 0.55, -10.4), 46.0], [40.0, Vector3(EX + 2.6, 0.35, -6.2), Vector3(EX - 0.1, 0.45, -10.6), 40.0], [42.0, Vector3(EX + 2.4, 0.2, -7.0), Vector3(EX, 0.0, -11.0), 40.0]], tt)
			var look: Vector3 = k[1]
			if tt >= T_FALL - 0.2:
				look = look.lerp(Vector3(EX, _fall_y(tt) + 0.2, -11.6), smoothstep(T_FALL - 0.2, T_FALL + 0.6, tt))
			_set_cam(k[0], look, k[2])
		7:
			var base := Vector3(EX, _fall_y(tt), -11.6)
			_set_cam(base + Vector3(2.2, -2.4, 0.2), base + Vector3(0.0, 0.2, -0.9), 52.0, 0.02 * smoothstep(42.0, 48.0, tt))
		8:
			var s := tt - SHOTS[8]
			var ang := 0.5 + s * 0.16
			var gy := _sea_goblin.position.y
			_set_cam(Vector3(cos(ang) * 2.4, gy + 0.55, sin(ang) * 2.4), Vector3(0.1, gy - 0.1, 0.2), 52.0)
		9:
			var k := smoothstep(0.0, 1.0, (tt - SHOTS[9]) / 5.0)
			var head := _bone_pos(_sea_goblin, "Head")
			_set_cam(head + Vector3(lerpf(0.35, 0.12, k), lerpf(0.55, 0.32, k), lerpf(0.0, 0.0, k)), head, lerpf(46.0, 38.0, k))
		_:
			var gp := _sea_goblin.position
			var a := tt - SHOTS[10]
			_set_cam(gp + Vector3(0.35, -2.0, 0.7), gp + Vector3(0.0, 0.9, 0.0), 56.0)


func _update_overlay() -> void:
	var fa := 1.0 - smoothstep(0.0, 1.2, t)
	# otos 8 loppuu mustaan, isku, hiljaisuus; vesi alkaa mustasta
	if t > T_IMPACT - 1.4 and t < T_IMPACT + 0.9:
		fa = maxf(fa, smoothstep(T_IMPACT - 1.4, T_IMPACT - 0.4, t))
		if t > T_IMPACT:
			fa = minf(fa, 1.0 - smoothstep(T_IMPACT + 0.1, T_IMPACT + 0.9, t))
	# herääminen: silmien aukeaminen ja räpäytys
	if t >= SHOTS[9] - 0.2 and t < SHOTS[9] + 2.6:
		var w := t - SHOTS[9]
		if w < 1.4:
			fa = maxf(fa, 1.0 - smoothstep(0.4, 1.4, w))
		else:
			fa = maxf(fa, 0.55 * (0.5 + 0.5 * sin(w * 8.0)) * (1.0 - smoothstep(1.4, 2.6, w)))
	# leikkaukset siluettien ja varjon välillä: lyhyt pimennys
	for cut in [SHOTS[4], SHOTS[5], SHOTS[7]]:
		var dd := absf(t - float(cut))
		if dd < 0.12:
			fa = maxf(fa, 1.0 - dd / 0.12)
	_fade.color.a = clampf(fa, 0.0, 1.0)
	_flash.color.a = clampf(smoothstep(T_SURFACE - 0.9, T_SURFACE + 0.5, t), 0.0, 1.0)
	# teksti
	var shown := false
	for i in _lines.size():
		var l: Array = _lines[i]
		if t >= float(l[0]) and t <= float(l[1]):
			if _line_idx != i:
				_line_idx = i
				_label.text = UiStyle.no_stops(str(l[2]))
			_label.modulate.a = minf(smoothstep(0.0, 1.0, (t - float(l[0])) / 0.5), smoothstep(0.0, 1.0, (float(l[1]) - t) / 0.6))
			shown = true
	if not shown:
		_label.modulate.a = 0.0


func _update_audio() -> void:
	if muted:
		return
	_loop_db("chant", lerpf(-40.0, -9.0, smoothstep(4.1, 7.0, t)))
	var wdb := -34.0
	if t > 34.0:
		wdb = lerpf(-30.0, -10.0, smoothstep(34.0, 40.0, t))
	if t > T_FALL:
		wdb = lerpf(-10.0, 2.0, smoothstep(T_FALL, T_FALL + 6.0, t))
	_loop_db("wind", wdb)
	_loop_db("underwater", lerpf(-24.0, -8.0, smoothstep(50.6, 53.0, t)) - 14.0 * smoothstep(T_SURFACE - 1.5, T_SURFACE - 0.2, t))


func _run_cues() -> void:
	if muted:
		return
	while _cue_idx < _cues.size() and t >= float((_cues[_cue_idx] as Array)[0]):
		((_cues[_cue_idx] as Array)[1] as Callable).call()
		_cue_idx += 1

