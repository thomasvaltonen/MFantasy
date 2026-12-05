class_name Transition
extends Node3D
## Alueiden välinen siirtymä: pimeä aukko (kolo, tunnelin pää tai rako lohkareiden keskellä; raunioihin johtava vanha portti). Siirtyminen tapahtuu painamalla E aukon edessä.
## Jos ehto ei täyty, aukon tukkii sortunut kivikasa.

signal triggered(transition: Transition)

var def: Dictionary
var region_id := ""
var requires: Dictionary = {}
var blocked_msg := ""
var enabled_at := 0.0
var reach := 3.4  # kuinka läheltä E toimii

var _veil: MeshInstance3D
var _veil_mat: Material
var _rubble: Node3D


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("transitions")
	add_to_group("inspectables")
	# tunnelin pää: +z osoittaa sisäänpäin (kohti aluetta), pimeä aukko on tunnelin takaseinässä
	var iw: Array = def.get("inward", [0, 1])
	var inward := Vector2(float(iw[0]), float(iw[1]))
	rotation.y = atan2(inward.x, inward.y)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.17, 0.155, 0.14)
	rock.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(def.get("id", "")) + region_id)
	if str(def.get("style", "")) == "road":   # tie jatkuu: ei aukkoa eikä kivikasaa
		_veil = MeshInstance3D.new()
		_rubble = Node3D.new()
		add_child(_veil)
		add_child(_rubble)
		_refresh_look()
		return
	# The way on is a dark opening; its surroundings decide the rest (decisions.md 5.12.2026: light, frames and gates only where the place gives a reason).
	# Natural looks: "hollow" (a black niche sunk into the wall), "tunnel" (the end of a short walkable tunnel) and "gap" (a low crack between fallen rocks);
	# all of them framed by big faceted boulders. "ruin": an old masonry gate where the way leads into ruined halls.
	var style := _style()
	var disc_r := 1.4
	var disc_y := 1.3
	var squash := 1.0
	match style:
		"hollow":
			disc_r = 1.3
			disc_y = 1.2
			squash = 0.9
		"gap":
			disc_r = 1.5
			disc_y = 0.8
			squash = 0.5
		"ruin":
			disc_r = 1.25
			disc_y = 1.45
			squash = 0.85
	var far := str(def.get("light", "")) == "far"
	# Darkness fading to nothing at its edge (no hard black cut-out): the opening reads as depth, not as a sticker on the rock.
	# "far": the far end is open, so a cold light shows through the middle of the dark.
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform float seed = 0.0;\nuniform float arch = 0.0;\nuniform vec3 far_col = vec3(0.0);\nvoid fragment() {\n\tvec2 p = UV * 2.0 - 1.0;\n\tfloat a = atan(p.y, p.x);\n\tfloat jag = (0.10 * sin(a * 5.0 + seed) + 0.06 * sin(a * 11.0 + seed * 2.3) + 0.03 * sin(a * 23.0 + seed * 4.1)) * (1.0 - arch);\n\tfloat d = length(vec2(p.x * 1.5, p.y));\n\tfloat box = max(abs(p.x), abs(p.y)) * 0.9;\n\td = mix(d, box, arch);\n\tfloat glow = (1.0 - smoothstep(0.0, 0.95, length(vec2(p.x * 1.5, p.y * 0.8)))) * 0.55;\n\tALBEDO = far_col * glow;\n\tALPHA = 1.0 - smoothstep(0.82 + jag, 0.88 + jag, d);\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = sh
	vm.set_shader_parameter("seed", float(rng.randi() % 100))
	vm.set_shader_parameter("arch", 1.0 if style == "ruin" else 0.0)
	if far:
		vm.set_shader_parameter("far_col", Vector3(0.42, 0.54, 0.74))
	_veil_mat = vm
	_veil = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(disc_r * 1.9, disc_r * 3.0 * squash)   # a tall, irregular crack rather than a round hole
	_veil.mesh = qm
	_veil.material_override = _veil_mat
	_veil.position = Vector3(0, disc_y, -0.35)
	add_child(_veil)
	if far:
		# cold light spilling from the open far end into the last metres of the tunnel
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.62, 0.74, 0.95)
		fl.light_energy = 2.2
		fl.omni_range = 7.0
		fl.omni_attenuation = 1.6
		fl.shadow_enabled = false
		fl.position = Vector3(0, disc_y + 0.3, 0.4)
		add_child(fl)
	var sdf: CaveSdf = _sdf()
	if sdf != null:
		if style == "ruin":
			_build_ruin_gate(sdf, rng)
		else:
			_build_boulders(sdf, rng, style)
	# sortunut kivikasa sulkee tien, kun ehto ei täyty
	_rubble = Node3D.new()
	for i in 14:
		var rb2 := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var rr := rng.randf_range(0.35, 0.7)
		sm.radius = rr
		sm.height = rr * 1.6
		rb2.mesh = sm
		rb2.material_override = rock
		rb2.position = Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(0.3, 2.3), rng.randf_range(0.0, 0.7))
		rb2.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0)
		_rubble.add_child(rb2)
	add_child(_rubble)
	_refresh_look()


## Cave field of the region this opening belongs to (null outdoors or in tests without a cave).
func _sdf() -> CaveSdf:
	var reg := get_parent()
	if reg == null or not ("cave" in reg) or reg.cave == null or not ("sdf" in reg.cave):
		return null
	return reg.cave.sdf


## Region-space point of a local offset (x right, y up, z inward towards the region).
func _w(l: Vector3) -> Vector3:
	return position + Basis(Vector3.UP, rotation.y) * l


## Free distance from the tunnel's centre line sideways (side -1/1) or up (side 0) before rock; `cap` when none found.
func _reach(sdf: CaveSdf, from: Vector3, dir: Vector3, cap: float) -> float:
	var t := 0.0
	while t < cap:
		if sdf.air(_w(from + dir * t)) >= 0.0:
			return t
		t += 0.1
	return cap


func _wall_tone() -> Color:
	var look: Dictionary = (DataDB.region_def(region_id).get("cave", {}) as Dictionary).get("look", {}) if DataDB.has_region(region_id) else {}
	var w: Array = look.get("wall", [0.36, 0.33, 0.32])
	return Color(float(w[0]), float(w[1]), float(w[2]))


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## Low-poly boulder: a coarse sphere pushed out of shape, every face flat-shaded (the faceted rock of the reference sheet).
func _rock_mesh(rng: RandomNumberGenerator, size: Vector3) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radial_segments = 7
	sm.rings = 4
	sm.radius = 0.5
	sm.height = 1.0
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bumps := {}
	for i in verts.size():
		var k := Vector3i((verts[i] * 100.0).round())
		if not bumps.has(k):
			bumps[k] = rng.randf_range(0.78, 1.15)
		var v: Vector3 = verts[i] * float(bumps[k])
		verts[i] = Vector3(v.x * size.x, v.y * size.y, v.z * size.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for t in range(0, idx.size(), 3):   # one normal per face: flat facets
		var a: Vector3 = verts[idx[t]]
		var b: Vector3 = verts[idx[t + 1]]
		var c: Vector3 = verts[idx[t + 2]]
		var n := (c - a).cross(b - a).normalized()
		if n.dot(a + b + c) < 0.0:
			n = -n
		st.set_normal(n)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
	return st.commit()


func _add_rock(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


## Big faceted boulders half sunk into the tunnel walls around the opening, rubble at their feet. Placed where the cave wall actually is
## (sampled from the field), so nothing floats; a 0.9 m lane up the middle stays clear for walking to the opening.
func _build_boulders(sdf: CaveSdf, rng: RandomNumberGenerator, style: String) -> void:
	var root := Node3D.new()
	root.name = "Boulders"
	add_child(root)
	var tone := _wall_tone()
	var mats: Array = [_flat_mat(tone * 0.85), _flat_mat(tone * 0.7), _flat_mat(tone.lerp(Color(0.5, 0.42, 0.36), 0.25) * 0.8)]
	var lane := 0.9
	for side: float in [-1.0, 1.0]:
		for zi in 3:
			for hi in 2:
				if hi == 1 and zi == 2:
					continue
				var z := -0.1 + zi * 1.15 + rng.randf_range(-0.2, 0.2)
				var h := (0.55 if hi == 0 else 1.75) + rng.randf_range(-0.15, 0.15)
				if style == "gap" and hi == 1:
					h = 1.35
				var w := _reach(sdf, Vector3(0, h, z), Vector3(side, 0, 0), 3.5)
				if w >= 3.5:
					continue
				var r := rng.randf_range(0.55, 0.95) * (1.0 if hi == 0 else 0.85)
				var inner := maxf(w - r * 0.6, lane)   # sunk into the wall; inner face never closer to the centre line than the lane
				var cx := side * (inner + r * 0.75)
				var size := Vector3(r * rng.randf_range(0.9, 1.3), r * rng.randf_range(1.1, 1.6), r * rng.randf_range(0.9, 1.3)) * 2.0
				_add_rock(root, _rock_mesh(rng, size), mats[rng.randi() % mats.size()], Vector3(cx, h, z), Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
		# rubble along the foot of the wall
		for i in 4:
			var z2 := rng.randf_range(-0.2, 2.6)
			var w2 := _reach(sdf, Vector3(0, 0.25, z2), Vector3(side, 0, 0), 3.0)
			if w2 >= 3.0 or w2 < lane + 0.2:
				continue
			var r2 := rng.randf_range(0.14, 0.3)
			var fy := sdf.floor_y(_w(Vector3(side * (w2 - r2), 0, z2)).x, _w(Vector3(side * (w2 - r2), 0, z2)).z, position.y + 1.2, position.y - 1.2)
			if fy == -INF:
				continue
			_add_rock(root, _rock_mesh(rng, Vector3.ONE * r2 * 2.0), mats[1], Vector3(side * (w2 - r2 * 0.8), fy - position.y + r2 * 0.6, z2), Vector3(0, rng.randf() * TAU, 0))


## Old masonry gate: two pillars of dressed blocks, a lintel, a broken top on one side and fallen blocks on the floor. No fire, no banners:
## nobody keeps this gate (decisions.md 5.12.2026, ruins reference sheet `assets/_source/Meshy_AI/Environment/Ruins`).
func _build_ruin_gate(sdf: CaveSdf, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "RuinGate"
	add_child(root)
	var tone := _wall_tone().lerp(Color(0.55, 0.5, 0.45), 0.45)
	var mats: Array = [_flat_mat(tone), _flat_mat(tone * 0.88), _flat_mat(tone * 0.76)]
	var z := 0.35
	var roof := 1.0 + _reach(sdf, Vector3(0, 1.0, z), Vector3.UP, 4.0)
	var top := clampf(roof - 0.45, 2.6, 3.6)   # lintel top meets the roof
	var broken := -1.0 if rng.randf() < 0.5 else 1.0
	# symmetric pillars, set by the narrower side and half sunk into the rock, so the gate is built into the passage rather than standing in it
	var half := clampf(minf(_reach(sdf, Vector3(0, 1.2, z), Vector3.LEFT, 3.0), _reach(sdf, Vector3(0, 1.2, z), Vector3.RIGHT, 3.0)) - 0.05, 1.1, 2.0)
	# the darkness fills the doorway between the pillars and under the lintel
	var qm := QuadMesh.new()
	qm.size = Vector2(half * 2.0 - 0.5, top + 0.2)
	_veil.mesh = qm
	_veil.position = Vector3(0, (top + 0.2) * 0.5 - 0.1, z - 0.45)
	for side: float in [-1.0, 1.0]:
		var px := side * half
		var y := 0.0
		var n := 0
		while y < top - 0.6:
			var bh := rng.randf_range(0.42, 0.55)
			if side == broken and y > top * 0.55:
				break
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var bw := 0.72 if n % 2 == 0 else 0.64
			bm.size = Vector3(bw, bh - 0.03, bw + 0.04)
			b.mesh = bm
			b.material_override = mats[rng.randi() % mats.size()]
			b.position = Vector3(px + rng.randf_range(-0.04, 0.04), y + bh * 0.5 - 0.06, z + rng.randf_range(-0.04, 0.04))
			b.rotation.y = rng.randf_range(-0.06, 0.06)
			root.add_child(b)
			y += bh
			n += 1
		# capital block
		if side != broken:
			var c := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.9, 0.28, 0.9)
			c.mesh = cm
			c.material_override = mats[0]
			c.position = Vector3(px, y + 0.08, z)
			root.add_child(c)
	# lintel: rests on the whole pillar, dips and cracks towards the broken one
	# lintel: the half over the intact pillar still lies in place, wedged into the roof; the other half has fallen by the broken pillar
	var span := half * 2.0 + 0.9
	var l := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(span * 0.5 + 0.35, 0.5, 0.78)
	l.mesh = lm
	l.material_override = mats[1]
	l.position = Vector3(-broken * (span * 0.25 - 0.15), top + 0.12, z)
	root.add_child(l)
	var fp := _w(Vector3(broken * (half - 0.6), 0, z + 1.3))
	var lfy := sdf.floor_y(fp.x, fp.z, position.y + 1.2, position.y - 1.2)
	if lfy != -INF:
		var lf := MeshInstance3D.new()
		var lfm := BoxMesh.new()
		lfm.size = Vector3(span * 0.5 - 0.2, 0.5, 0.74)
		lf.mesh = lfm
		lf.material_override = mats[2]
		lf.position = Vector3(broken * (half - 0.6), lfy - position.y + 0.2, z + 1.3)
		lf.rotation = Vector3(0.0, broken * 0.9, broken * 0.12)
		root.add_child(lf)
	# fallen blocks at the foot of the broken pillar, clear of the walking lane
	for i in 3:
		var f := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.68, 0.48, 0.7)
		f.mesh = fm
		f.material_override = mats[2]
		var fx := broken * (half + rng.randf_range(-0.25, 0.25))
		var fz := z + 2.3 + i * 0.7
		var p := _w(Vector3(fx, 0, fz))
		var fy := sdf.floor_y(p.x, p.z, position.y + 1.2, position.y - 1.2)
		if fy == -INF:
			continue
		f.position = Vector3(fx, fy - position.y + 0.18, fz)
		f.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		root.add_child(f)
	# worn threshold stone under the gate
	var th := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(half * 2.0 - 0.2, 0.12, 0.9)
	th.mesh = tm
	th.material_override = mats[1]
	th.position = Vector3(0, 0.0, z)
	root.add_child(th)


## Look of the opening: from data (`style`), otherwise picked per transition id so neighbouring openings differ.
func _style() -> String:
	var st := str(def.get("style", ""))
	if st in ["hollow", "tunnel", "gap", "ruin"]:
		return st
	return ["hollow", "tunnel", "gap"][absi(hash(str(def.get("id", "")) + region_id)) % 3]


func is_open() -> bool:
	return requires.is_empty() or (GameState.run != null and Conditions.evaluate(requires, GameState.run.ctx()))


func _refresh_look() -> void:
	var open := is_open()
	_rubble.visible = not open


func _process(_delta: float) -> void:
	_refresh_look()


func prompt() -> String:
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.has_region(str(def["to"])) else "?"
	if is_open():
		return "[E] Travel: %s" % target
	return "Closed: %s" % target


func interact(_player: Node) -> void:
	if Time.get_ticks_msec() / 1000.0 < enabled_at:
		return
	if not is_open():
		Events.message.emit(blocked_msg if blocked_msg != "" else "[The way will not open.]", "warn")
		return
	triggered.emit(self)


const inspect_kind := "gate"


func appraise_lines(level: int) -> Array:
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.has_region(str(def["to"])) else "?"
	if str(def.get("style", "")) == "road":
		return ["The road goes on", "Leads to: %s" % target]
	var lines: Array = [{"hollow": "Dark hollow", "tunnel": "Tunnel end", "gap": "Low gap", "ruin": "Old gate"}.get(_style(), "Dark opening")]
	if level >= 2:
		lines.append("Leads to: %s" % target)
	if level >= 3:
		lines.append("State: " + ("open" if is_open() else "closed"))
	if level >= 4 and not is_open():
		var q := ""
		if requires.has("stat"):
			q = "a more evolved form"
		elif requires.has("skill"):
			q = "a stronger skill"
		elif requires.has("counter"):
			q = "an achievement"
		lines.append("To open the way you need: %s" % q)
	return lines
