class_name OpenSetPieces
extends OpenSites
## What makes each part of the open world a place of its own, on top of OpenSites: laid stonework, the fallen border
## keep, the lakeside shrine, the burrows of the hollows, the pass waystation, the weavers' larder, the drowned hamlet
## and the working life of the mine, fields, harbour, camp and city. Every solid piece stays off the roads and leaves
## the authored discoveries, caches and encounters open.

const MOSS_STONE := Color(0.40, 0.38, 0.33)
const OLD_STONE := Color(0.33, 0.315, 0.30)
const PALE_STONE := Color(0.50, 0.48, 0.43)
const COURSE := 0.46
const NEAR := 150.0     ## laid stones give way to a plain block beyond this

var _stones_laid := {}   ## [variant, tone] -> transforms
var _far_blocks := {}    ## tone -> transforms


func _extra(kind: String, at: Vector2, radius: float) -> void:
	match kind:
		"keep": _keep(at, radius)
		"shrine": _shrine(at, radius)
		"burrows": _burrows(at, radius)
		"waystation": _waystation(at, radius)
		"webs": _webs(at, radius)
		"hamlet": _hamlet(at, radius)


# --- Stonework ---------------------------------------------------------------------------

func _stone(xf: Transform3D, tone: Color) -> void:
	var key := [_rng.randi() % CityStone.VARIANTS, tone]
	if not _stones_laid.has(key):
		_stones_laid[key] = []
	(_stones_laid[key] as Array).append(xf)


func _tone() -> Color:
	var roll := _rng.randf()
	return OLD_STONE if roll < 0.35 else (MOSS_STONE if roll < 0.8 else PALE_STONE)


func _flush() -> void:
	super._flush()
	for key in _stones_laid:
		var batch := ForestRoute.vegetation_batch(CityStone.block(int(key[0])), _stones_laid[key], NEAR + 10.0, true)
		batch.material_override = CityStone.block_material(key[1])
		add_child(batch)
	_stones_laid.clear()
	for tone: Color in _far_blocks:
		var batch := ForestRoute.vegetation_batch(_unit, _far_blocks[tone], 620.0, false)
		batch.visibility_range_begin = NEAR
		batch.material_override = _mat(STONE)
		add_child(batch)
	_far_blocks.clear()


## A standing wall in courses of separate hewn stones, running along local z of `basis`; its top is ragged.
## `slit` > 0 leaves a window gap of that height in the middle of the run.
func _masonry(base: Vector3, width: float, height: float, depth: float, basis: Basis, slit := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(width, maxf(height - 0.25, 0.3), depth)
	cs.shape = s
	cs.transform = Transform3D(basis, base + Vector3(0, s.size.y * 0.5, 0))
	_body.add_child(cs)
	var courses := maxi(1, int(round(height / COURSE)))
	var h := height / courses
	for row in courses:
		var z := -depth * 0.5
		var offset := 0.45 if row % 2 else 0.0
		while z < depth * 0.5 - 0.15:
			var length := minf(_rng.randf_range(0.65, 1.25) - offset, depth * 0.5 - z)
			offset = 0.0
			if depth * 0.5 - z - length < 0.3:
				length = depth * 0.5 - z
			var middle := z + length * 0.5
			z += length
			if row == courses - 1 and _rng.randf() < 0.45:
				continue   # the weather has taken part of the top course
			if slit > 0.0 and absf(middle) < 0.45 and row * h > height * 0.5 - slit * 0.5 and row * h < height * 0.5 + slit * 0.5:
				continue
			var size := Vector3(width * _rng.randf_range(0.9, 1.08), h * _rng.randf_range(0.93, 1.04), length * 0.97)
			var twist := basis * Basis(Vector3.UP, _rng.randf_range(-0.035, 0.035))
			var at := base + Vector3(0, row * h + h * 0.5, 0) + basis * Vector3(_rng.randf_range(-0.05, 0.05), 0.0, middle)
			_stone(Transform3D(twist * Basis.from_scale(size), at), _tone())
	if not _far_blocks.has(STONE):
		_far_blocks[STONE] = []
	(_far_blocks[STONE] as Array).append(Transform3D(basis * Basis.from_scale(Vector3(width, height - 0.2, depth)), base + Vector3(0, (height - 0.2) * 0.5, 0)))


## Fallen blocks spilled around a point (small ones only: nothing to snag on).
func _rubble(c: Vector2, spread: float, count: int, biggest := 0.8) -> void:
	for i in count:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * spread * sqrt(_rng.randf())
		if not _open(p, 3.0):
			continue
		var size := _rng.randf_range(0.25, biggest)
		var basis := Basis(Vector3(_rng.randf() - 0.5, 1.0, _rng.randf() - 0.5).normalized(), _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.5, 0.5))
		_stone(Transform3D(basis * Basis.from_scale(Vector3(size * 1.5, size * 0.8, size)), _g(p) + Vector3(0, size * 0.18, 0)), _tone())


# --- Helpers -------------------------------------------------------------------------------

## Free for something solid: off the ways and clear of what the player must be able to reach.
func _open(p: Vector2, margin := 3.5) -> bool:
	if layout.road_at(p.x, p.y).x < margin:
		return false
	for id in layout.data["sites"]:
		if p.distance_to(OpenLayout._v2(layout.data["sites"][id]["position"])) < 2.6:
			return false
	for c in layout.data.get("caches", []):
		if p.distance_to(OpenLayout._v2(c["at"])) < 2.6:
			return false
	return _clear_of_encounters(p, 3.0)


## A prop from the shared kit standing on the ground.
func _prop(role: String, p: Vector2, size: float, yaw := 0.0, mode := "height", lift := 0.0) -> Node3D:
	var n := PropKit.make(role, _rng, size, mode)
	n.position = _g(p) + Vector3(0, lift, 0)
	n.rotation.y = yaw
	add_child(n)
	return n


## A timber (or stone) member from `a` to `b`.
func _beam(a: Vector3, b: Vector3, thickness: float, c: Color, solid := false, vis_end := 220.0) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.05:
		return
	var z := dir / length
	var x := Vector3.UP.cross(z)
	x = Vector3.RIGHT if x.length() < 0.01 else x.normalized()
	_box((a + b) * 0.5, Vector3(thickness, thickness, length), c, Basis(x, z.cross(x), z), solid, vis_end)


func _banner(at: Vector3, width: float, drop: float, yaw: float) -> void:
	var cloth := CityBanner.make(width, drop, _rng.randi() % 1000)
	cloth.position = at
	cloth.rotation.y = yaw
	cloth.visibility_range_end = 240.0
	add_child(cloth)
	_box(at + Vector3(0, 0.05, 0), Vector3(width + 0.3, 0.1, 0.1), WOOD_DARK, Basis(Vector3.UP, yaw), false, 240.0)


func _ball(at: Vector3, radius: float, color: Color, energy: float, light_range: float, night_only: bool) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.2
	mesh.radial_segments = 6
	mesh.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 300.0
	add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = false
	l.position = at
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	add_child(l)
	if night_only:
		mi.visible = false
		l.visible = false
		night_nodes.append(mi)
		night_nodes.append(l)


## A heap of loose material: a squat faceted mound, solid only when asked.
func _mound(p: Vector2, radius: float, height: float, color: Color, solid := false) -> void:
	var mesh := Faceted.rock(radius, _rng, height / radius)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = _g(p) + Vector3(0, height * 0.12, 0)
	mi.visibility_range_end = 260.0
	add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = radius * 0.75
		cs.shape = s
		cs.position = mi.position - Vector3(0, radius * 0.75 - height * 0.8, 0)
		_body.add_child(cs)


# --- The fallen border keep (crags) --------------------------------------------------------
# Valeria held the southern pass from here until the garrison stopped answering. The same flag still hangs.

func _keep(c: Vector2, radius: float) -> void:
	var half := radius * 0.78
	var corners := [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	for side in 4:
		var a: Vector2 = c + corners[side]
		var b: Vector2 = c + corners[(side + 1) % 4]
		var pieces := int(a.distance_to(b) / 3.0)
		var yaw := atan2(b.x - a.x, b.y - a.y)
		var step := a.distance_to(b) / pieces
		for i in pieces:
			var p := a.lerp(b, (float(i) + 0.5) / pieces)
			var breach := side == 1 and i >= 2 and i <= 4
			if not _open(p, 4.2) or breach:
				_rubble(p, 3.5, 9, 0.7)
				continue
			var h := _rng.randf_range(3.2, 5.4) if _rng.randf() < 0.8 else _rng.randf_range(1.2, 2.4)
			_masonry(_g(p) - Vector3(0, 0.7, 0), 1.3, h + 0.7, step + 0.06, Basis(Vector3.UP, yaw), 1.0 if i % 3 == 1 and h > 3.5 else 0.0)
	for i in 3:   # three corner towers; the fourth has come down whole
		_round_tower(c + corners[i], 2.9, _rng.randf_range(7.5, 11.0), _rng.randf() * TAU)
	_rubble(c + corners[3], 6.0, 40, 1.1)
	_hall(c + Vector2(-half * 0.32, half * 0.18), Vector2(11.0, 9.0))
	# the garrison's dead, in a straight row nobody has disturbed
	for k in 9:
		var p := c + Vector2(half * 0.35 + (k % 5) * 1.9, -half * 0.62 + (k / 5) * 2.6)
		if _open(p, 3.0):
			_prop("gravestone", p, _rng.randf_range(0.85, 1.25), _rng.randf_range(-0.18, 0.18))
	for k in 3:
		var p := c + Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half)) * 0.6
		if _open(p, 3.0):
			_prop("shield", p, 0.35, _rng.randf() * TAU, "width", 0.05)


func _round_tower(c: Vector2, r: float, height: float, broken: float) -> void:
	var g := _g(c)
	var n := 12
	for i in n:
		var a := TAU * float(i) / n
		var d := absf(wrapf(a - broken, -PI, PI)) / PI
		var h := lerpf(height * 0.25, height, smoothstep(0.05, 0.5, d))
		var p := c + Vector2.from_angle(a) * r
		if not _open(p, 3.2):
			continue
		_masonry(Vector3(p.x, g.y - 0.9, p.y), 0.9, h + 0.9, TAU * r / n + 0.1, Basis(Vector3.UP, -a), 1.1 if i % 4 == 0 and h > 5.0 else 0.0)
	_rubble(c + Vector2.from_angle(broken) * (r + 1.5), 3.0, 14, 0.8)


## The roofless great hall: gable walls with window openings, a doorway, the lord's flag.
func _hall(c: Vector2, size: Vector2) -> void:
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	var runs := [[Vector2(-hw, -hd), Vector2(hw, -hd), 8.5], [Vector2(hw, -hd), Vector2(hw, hd), 5.0], [Vector2(hw, hd), Vector2(-hw, hd), 3.6], [Vector2(-hw, hd), Vector2(-hw, -hd), 6.5]]
	var floor_y := _g(c).y
	for run in runs:
		var a: Vector2 = c + run[0]
		var b: Vector2 = c + run[1]
		var pieces := int(ceil(a.distance_to(b) / 2.8))
		var yaw := atan2(b.x - a.x, b.y - a.y)
		for i in pieces:
			var p := a.lerp(b, (float(i) + 0.5) / pieces)
			if (run[2] == 3.6 and i == pieces / 2) or not _open(p, 3.2):
				continue
			var h := float(run[2]) * _rng.randf_range(0.82, 1.1)
			var ground := minf(_g(p).y, floor_y)
			_masonry(Vector3(p.x, ground - 0.6, p.y), 0.85, h + 0.6, a.distance_to(b) / pieces + 0.06, Basis(Vector3.UP, yaw), 1.3 if h > 4.5 else 0.0)
	_banner(Vector3(c.x, floor_y + 6.6, c.y - hd + 0.55), 1.8, 3.2, 0.0)
	_rubble(c, hd * 0.9, 18, 0.6)


# --- The shrine at Still Mere ----------------------------------------------------------------
# Older than the kingdom: a paved ring open to the water, columns, and three lamps that are meant to be lit.

func _shrine(c: Vector2, radius: float) -> void:
	var water := _lake_dir(c)
	var back := water.angle() + PI
	for ring in [[radius * 0.62, 22], [radius * 0.36, 13], [radius * 0.14, 6]]:
		for i in int(ring[1]):
			var a := TAU * float(i) / int(ring[1])
			var p := c + Vector2.from_angle(a) * float(ring[0])
			var size := Vector3(_rng.randf_range(1.1, 1.5), 0.3, _rng.randf_range(0.85, 1.15))
			_stone(Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(size), _g(p) - Vector3(0, 0.07, 0)), _tone())
	for i in 7:
		var a := back + (float(i) - 3.0) * 0.52
		var p := c + Vector2.from_angle(a) * radius * 0.72
		if not _open(p, 2.5):
			continue
		var tall := _rng.randf_range(3.2, 4.2) if i % 3 != 2 else _rng.randf_range(1.0, 2.0)
		var column := _prop("crypt_column", p, tall, _rng.randf() * TAU)
		column.rotation.z = _rng.randf_range(-0.05, 0.05)
		_solid_post(p, 0.45, tall)
	_prop("grave_statue", c + Vector2.from_angle(back) * radius * 0.3, 3.1, atan2(water.x, water.y))
	_solid_post(c + Vector2.from_angle(back) * radius * 0.3, 0.8, 2.6)
	for i in 3:
		var a := water.angle() + (float(i) - 1.0) * 0.8
		var p := c + Vector2.from_angle(a) * radius * 0.82
		var g := _g(p)
		_masonry(g - Vector3(0, 0.4, 0), 0.7, 1.9, 0.7, Basis(Vector3.UP, -a))
		_prop("grave_lamp", p, 0.8, -a, "height", 1.5)


func _lake_dir(c: Vector2) -> Vector2:
	var best := Vector2(0, 1)
	var d := INF
	for l in layout.data["lakes"]:
		var at := OpenLayout._v2(l["c"])
		if c.distance_to(at) < d:
			d = c.distance_to(at)
			best = (at - c).normalized()
	return best


func _solid_post(p: Vector2, radius: float, height: float) -> void:
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	cs.shape = s
	cs.position = _g(p) + Vector3(0, height * 0.5, 0)
	_body.add_child(cs)


# --- The Old Stones ------------------------------------------------------------------------
# A nine-stone ring around a flat table. One stone is not the colour of the others.

func _stones(c: Vector2, radius: float) -> void:
	super._stones(c, radius)
	_stone(Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(2.6, 0.55, 1.7)), _g(c) + Vector3(0, 0.55, 0)), PALE_STONE)
	for s: float in [-0.8, 0.8]:
		_stone(Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(0.6, 0.7, 1.2)), _g(c) + Vector3(s, 0.15, -s * 0.3)), OLD_STONE)
	_solid_post(c, 1.1, 0.8)
	for i in 30:   # a worn ring where something has been walking round and round
		var a := TAU * float(i) / 30.0
		var p := c + Vector2.from_angle(a) * radius * 0.55
		if _open(p, 2.5):
			_stone(Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.7, 0.12, 0.5)), _g(p)), OLD_STONE)


# --- The hollows ---------------------------------------------------------------------------
# Something large died here long ago; what lives under it now has dug the ground to pieces.

func _burrows(c: Vector2, _radius: float) -> void:
	for i in 16:
		var a := TAU * float(i) / 16.0 + _rng.randf_range(-0.2, 0.2)
		var p := c + Vector2.from_angle(a) * _rng.randf_range(10.0, 42.0)
		if not _open(p, 5.0):
			continue
		var r := _rng.randf_range(1.6, 3.0)
		var open_a := _rng.randf() * TAU
		for k in 9:   # a ring of thrown-up earth, lower where the mouth is
			var ka := TAU * float(k) / 9.0
			var low := 0.35 if absf(wrapf(ka - open_a, -PI, PI)) < 0.6 else 1.0
			_mound(p + Vector2.from_angle(ka) * r * 0.75, r * 0.5, r * 0.34 * low, SOIL)
		var hole := CylinderMesh.new()
		hole.top_radius = r * 0.5
		hole.bottom_radius = r * 0.5
		hole.height = 0.1
		hole.radial_segments = 10
		_mesh(hole, Transform3D(Basis(), _g(p) + Vector3(0, 0.06, 0)), VOID, 200.0)
		if i % 3 == 0:
			_prop("bone_pile", p + Vector2.from_angle(open_a) * r * 1.3, _rng.randf_range(0.45, 0.8), _rng.randf() * TAU)
	_ribcage(c + Vector2(-9.0, 6.0), 0.7)
	for k in 26:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4.0, 40.0)
		if _open(p, 3.0):
			_prop("bone" if k % 4 else "skull", p, _rng.randf_range(0.25, 0.9), _rng.randf() * TAU, "width")


## The ribs, spine and skull of a beast longer than a house.
func _ribcage(c: Vector2, yaw: float) -> void:
	var along := Vector2.from_angle(yaw)
	var side := Vector2(-along.y, along.x)
	var st := Faceted.begin()
	var spine := PackedVector3Array()
	var thick := PackedFloat32Array()
	for i in 9:
		var p := c + along * (i * 1.7 - 6.8)
		var rise := 0.5 + sin(PI * i / 8.0) * 0.9
		spine.append(_g(p) + Vector3(0, rise, 0))
		thick.append(0.34 - absf(i - 3.0) * 0.025)
	Faceted.add_tube(st, spine, thick, 5)
	for i in range(1, 7):
		var base := c + along * (i * 1.7 - 6.8)
		var reach := 3.6 * (1.0 - absf(i - 3.5) / 8.0)
		for s: float in [-1.0, 1.0]:
			var broken := _rng.randf() < 0.2
			var rib := PackedVector3Array()
			var radii := PackedFloat32Array()
			var parts := 3 if broken else 6
			for k in parts:
				var t := k / 5.0
				var p := base + side * s * sin(t * PI * 0.62) * reach
				rib.append(_g(p) + Vector3(0, spine[i].y - _g(base).y + sin(t * PI * 0.95) * reach * 0.62 - t * t * 0.9, 0))
				radii.append(0.2 * (1.0 - t * 0.75))
			Faceted.add_tube(st, rib, radii, 5)
			if _open(base + side * s * reach * 0.85, 3.0):
				_solid_post(base + side * s * reach * 0.85, 0.25, 1.6)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(BONE)
	mi.visibility_range_end = 320.0
	add_child(mi)
	var skull := _prop("skull", c + along * 9.2, 2.6, atan2(along.x, along.y))
	skull.rotation.x = 0.12
	_solid_post(c + along * 9.2, 1.1, 2.0)


# --- The waystation on the pass -------------------------------------------------------------
# A stone refuge for travellers, long unroofed; cairns and flags mark the way when the snow comes.

func _waystation(c: Vector2, _radius: float) -> void:
	var hut := c + Vector2(-9.0, -4.0)
	for run in [[Vector2(-3, -2.5), Vector2(3, -2.5), 2.6], [Vector2(3, -2.5), Vector2(3, 2.5), 1.7], [Vector2(-3, 2.5), Vector2(-3, -2.5), 2.2]]:
		var a: Vector2 = hut + run[0]
		var b: Vector2 = hut + run[1]
		var mid := (a + b) * 0.5
		if _open(mid, 3.5):
			_masonry(_g(mid) - Vector3(0, 0.5, 0), 0.7, float(run[2]) + 0.5, a.distance_to(b), Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)))
	_rubble(hut + Vector2(1.0, 3.2), 2.4, 12, 0.6)
	if _open(hut, 4.0):
		_model("common_dwelling_tent_a", hut + Vector2(0, -0.4), 0.0, 0.7)
		_model("wooden_crate", hut + Vector2(2.0, 1.4), 0.7)
		_model("wooden_barrel", hut + Vector2(-2.2, 1.7), 0.2)
	for k in 7:
		var a := TAU * k / 7.0 + 0.4
		var p := c + Vector2.from_angle(a) * _rng.randf_range(6.0, 22.0)
		if _open(p, 4.0):
			_cairn(p, _rng.randf_range(1.2, 2.2))
	var pole_a := c + Vector2(5.0, -6.0)
	var pole_b := c + Vector2(13.0, 1.0)
	if _open(pole_a, 3.0) and _open(pole_b, 3.0):
		var top_a := _g(pole_a) + Vector3(0, 3.4, 0)
		var top_b := _g(pole_b) + Vector3(0, 3.4, 0)
		_beam(_g(pole_a), top_a, 0.16, WOOD_DARK, true)
		_beam(_g(pole_b), top_b, 0.16, WOOD_DARK, true)
		_beam(top_a, top_b, 0.04, WOOD_DARK)
		var yaw := atan2(top_b.x - top_a.x, top_b.z - top_a.z) + PI * 0.5
		for k in range(1, 9):
			_banner(top_a.lerp(top_b, k / 9.0) - Vector3(0, 0.05 + sin(PI * k / 9.0) * 0.3, 0), 0.42, _rng.randf_range(0.5, 0.9), yaw)


func _cairn(p: Vector2, height: float) -> void:
	var y := 0.0
	var width := height * 0.62
	var base := _g(p) - Vector3(0, 0.1, 0)
	while y < height:
		var h := _rng.randf_range(0.2, 0.36)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3(width, h, width * _rng.randf_range(0.7, 1.0)))
		_stone(Transform3D(basis, base + Vector3(_rng.randf_range(-0.06, 0.06), y + h * 0.5, _rng.randf_range(-0.06, 0.06))), _tone())
		y += h * 0.92
		width *= 0.82
	_solid_post(p, height * 0.25, height)


# --- The weavers' larder (deep forest) -------------------------------------------------------

func _webs(c: Vector2, radius: float) -> void:
	for i in 10:
		var a := TAU * float(i) / 10.0 + _rng.randf_range(-0.2, 0.2)
		var p := c + Vector2.from_angle(a) * radius * _rng.randf_range(0.55, 1.0)
		if not _open(p, 3.0):
			continue
		var post := _g(p)
		_beam(post - Vector3(0, 0.3, 0), post + Vector3(_rng.randf_range(-0.5, 0.5), 4.2, _rng.randf_range(-0.5, 0.5)), 0.3, WOOD_DARK, true)
		var sheet := _prop("web_sheet", p + Vector2.from_angle(a + PI * 0.5) * 1.8, _rng.randf_range(2.8, 4.0), -a + PI * 0.5, "height", 0.2)
		sheet.rotation.x = _rng.randf_range(-0.2, 0.2)
		if i % 2 == 0:
			var cocoon := _prop("cocoon", p + Vector2.from_angle(a + 2.0) * 0.8, _rng.randf_range(0.9, 1.5), _rng.randf() * TAU, "height", 1.7)
			_beam(cocoon.position + Vector3(0, 1.2, 0), post + Vector3(0, 4.0, 0), 0.04, BONE)
	for k in 14:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf())
		if not _open(p, 3.0):
			continue
		match k % 3:
			0: _prop("cocoon", p, _rng.randf_range(0.5, 1.0), _rng.randf() * TAU)
			1: _prop("web_mat", p, _rng.randf_range(1.2, 2.6), _rng.randf() * TAU, "width", 0.04)
			_: _prop("bone_pile", p, _rng.randf_range(0.3, 0.6), _rng.randf() * TAU)


# --- The drowned hamlet in the fen ------------------------------------------------------------
# Huts on stilts that the water has been taking one post at a time; their lanterns still come on at dusk.

func _hamlet(c: Vector2, _radius: float) -> void:
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.7
		var p := c + Vector2.from_angle(a) * _rng.randf_range(11.0, 20.0)
		if _open(p, 6.0):
			_stilt_hut(p, atan2(c.x - p.x, c.y - p.y), _rng.randf_range(0.0, 0.14) if i % 2 else 0.0)
	for k in 9:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4.0, 26.0)
		if not _open(p, 3.5):
			continue
		var y := maxf(_g(p).y, layout.water_y)
		var foot := Vector3(p.x, y - 0.5, p.y)
		var top := foot + Vector3(_rng.randf_range(-0.35, 0.35), 2.8, _rng.randf_range(-0.35, 0.35))
		_beam(foot, top, 0.14, WOOD_DARK, true)
		_ball(top + Vector3(0, 0.12, 0), 0.13, Color(0.55, 0.95, 0.72), 1.1, 8.0, true)
	for k in 40:   # what is left of the walkways
		var from := c + Vector2.from_angle(float(k / 8) * 1.3 + 0.2) * 3.0
		var dir := Vector2.from_angle(float(k / 8) * 1.3 + 0.2)
		var p := from + dir * float(k % 8) * 1.1
		if _rng.randf() < 0.25 or not _open(p, 2.5):
			continue
		var y := maxf(_g(p).y, layout.water_y) + 0.05
		_box(Vector3(p.x, y, p.y), Vector3(1.5, 0.09, 0.42), WOOD_DARK, Basis(Vector3.UP, atan2(dir.x, dir.y) + _rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12)), false, 120.0)
	var boat := load("res://assets/village_kit/Prop_Boat_1.obj") as Mesh
	if boat != null:
		var bb := boat.get_aabb()
		var at := c + Vector2(6.0, -9.0)
		var mi := MeshInstance3D.new()
		mi.mesh = boat
		mi.transform = Transform3D(Basis(Vector3.UP, 1.1) * Basis(Vector3.BACK, 0.38) * Basis.from_scale(Vector3.ONE * 5.5 / maxf(bb.size.x, bb.size.z)), Vector3(at.x, layout.water_y - 0.35, at.y))
		mi.visibility_range_end = 220.0
		add_child(mi)


func _stilt_hut(p: Vector2, yaw: float, sag: float) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, sag)
	var floor_y := maxf(_g(p).y, layout.water_y) + 1.5
	var o := Vector3(p.x, floor_y, p.y)
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.4, 1.4]:
			var top := o + basis * Vector3(x, 0, z)
			_beam(Vector3(top.x, layout.water_y - 1.2, top.z), top, 0.22, WOOD_DARK, true)
	_box(o, Vector3(4.2, 0.18, 3.6), WOOD, basis, true, 260.0)
	_box(o + basis * Vector3(0, 1.1, -1.55), Vector3(3.8, 2.0, 0.14), WOOD_DARK, basis, true, 260.0)
	for x: float in [-1.85, 1.85]:
		_box(o + basis * Vector3(x, 1.1, -0.35), Vector3(0.14, 2.0, 2.5), WOOD_DARK, basis, true, 260.0)
	_box(o + basis * Vector3(-1.25, 1.1, 0.9), Vector3(1.2, 2.0, 0.14), WOOD, basis, true, 260.0)
	var roof := PrismMesh.new()
	roof.size = Vector3(4.6, 1.5, 3.4)
	_mesh(roof, Transform3D(basis, o + basis * Vector3(0, 2.85, -0.4)), SOIL, 320.0)


# --- The working places ----------------------------------------------------------------------

func _mine_works(c: Vector2, face: Vector2) -> void:
	super._mine_works(c, face)
	var dir := (face - c).normalized()
	var side := Vector2(-dir.y, dir.x)
	var mouth := c - dir * 9.0
	# the winding frame over the second shaft, with its wheel
	var shaft := c + side * 15.0 + dir * 2.0
	if _open(shaft, 6.0):
		var top := _g(shaft) + Vector3(0, 8.0, 0)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var foot := shaft + side * x * 2.6 + dir * z * 2.2
				_beam(_g(foot) - Vector3(0, 0.3, 0), top + Vector3(side.x * x * 0.5, 0, side.y * x * 0.5), 0.34, WOOD_DARK, true)
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			var across := Vector3(dir.x, 0, dir.y)
			_beam(top + across * cos(a) * 1.3 + Vector3(0, sin(a) * 1.3, 0), top + across * cos(b) * 1.3 + Vector3(0, sin(b) * 1.3, 0), 0.14, WOOD)
			if k % 4 == 0:
				_beam(top, top + across * cos(a) * 1.3 + Vector3(0, sin(a) * 1.3, 0), 0.1, WOOD_DARK)
		_beam(top - Vector3(0, 1.3, 0), _g(shaft) + Vector3(0, 0.9, 0), 0.06, WOOD_DARK)
		for i in 12:
			var a := TAU * i / 12.0
			_masonry(_g(shaft + Vector2.from_angle(a) * 1.5) - Vector3(0, 0.3, 0), 0.5, 1.1, 0.85, Basis(Vector3.UP, -a))
	# the track out of the adit and the carts left on it
	var rail_end := mouth + dir * 22.0
	for s: float in [-0.55, 0.55]:
		for k in 11:
			var a := mouth + dir * (k * 2.0) + side * s
			var b := mouth + dir * ((k + 1) * 2.0) + side * s
			_beam(_g(a) + Vector3(0, 0.18, 0), _g(b) + Vector3(0, 0.18, 0), 0.09, OLD_STONE)
	for at: Vector2 in [mouth + dir * 7.0, rail_end]:
		if _open(at, 3.0):
			_model("handcart", at, atan2(dir.x, dir.y), 1.1)
			_mound(at + side * 0.1, 0.55, 0.45, OLD_STONE)
			(get_child(get_child_count() - 1) as Node3D).position.y += 0.8
	# spoil heaps and the shed the clerk kept the count in
	for k in 7:
		var p := c + side * (-14.0 - (k % 3) * 4.0) + dir * (k * 3.4 - 9.0)
		if _open(p, 7.0):
			var r := _rng.randf_range(2.2, 4.2)
			_mound(p, r, r * 0.6, SOIL if k % 2 else OLD_STONE, true)
	var shed := c + side * -17.0 + dir * 2.0
	if _open(shed, 6.0):
		_house("wooden_timber_barn", shed, atan2(side.x, side.y))
		_model("wooden_signpost", shed + dir * 4.0, atan2(-dir.x, -dir.y))
	for s: float in [-1.0, 1.0]:
		var lantern := mouth + dir * 5.0 + side * s * 3.4
		_lamp(lantern, 2.4)


func _stronghold(c: Vector2, radius: float) -> void:
	super._stronghold(c, radius)
	# drying racks, spits, a cage and the spoils of raids
	for k in 4:
		var p := c + Vector2.from_angle(0.9 + k * 1.5) * radius * 0.52
		if not _open(p, 4.0):
			continue
		var a := _g(p + Vector2(-1.3, 0))
		var b := _g(p + Vector2(1.3, 0))
		_beam(a, a + Vector3(0, 2.0, 0), 0.14, WOOD_DARK, true)
		_beam(b, b + Vector3(0, 2.0, 0), 0.14, WOOD_DARK, true)
		_beam(a + Vector3(0, 1.9, 0), b + Vector3(0, 1.9, 0), 0.12, WOOD)
		for h in 3:
			_box(a.lerp(b, 0.2 + h * 0.3) + Vector3(0, 1.35, 0), Vector3(0.6, 0.95, 0.05), SOIL if h % 2 else Color(0.35, 0.2, 0.13), Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15)), false, 120.0)
	var cage := c + Vector2.from_angle(3.9) * radius * 0.6
	if _open(cage, 4.0):
		var g := _g(cage)
		for i in 16:
			var a := TAU * i / 16.0
			var foot := g + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5)
			_beam(foot, foot + Vector3(0, 2.5, 0), 0.11, BONE if i % 4 == 0 else WOOD_DARK)
			_beam(foot + Vector3(0, 2.4, 0), g + Vector3(cos(a + TAU / 16.0) * 1.5, 2.4, sin(a + TAU / 16.0) * 1.5), 0.14, WOOD)
		_solid_post(cage, 1.55, 2.5)
		_prop("bone_pile", cage, 0.35, _rng.randf() * TAU)
	var spoils := c + Vector2.from_angle(5.4) * radius * 0.55
	if _open(spoils, 4.0):
		for k in 6:
			_model("wooden_crate" if k % 2 else "wooden_barrel", spoils + Vector2.from_angle(k * 1.1) * 1.3, _rng.randf() * TAU)
		_prop("weapon", spoils + Vector2(2.1, 0.4), 1.3, 0.4)
		_prop("shield", spoils + Vector2(-2.0, 0.7), 0.7, 1.8, "width", 0.05)


## Furrowed plots with real standing grain, fences, a scarecrow and the tenant's house.
func _fields(c: Vector2) -> void:
	var grain := Outdoor._mesh_of(Outdoor.NATURE + "Grass_Common_Tall.gltf")
	var greens := Outdoor._mesh_of(Outdoor.NATURE + "Plant_1.gltf")
	var gold := _tinted_copy(grain, Color(2.1, 1.45, 0.45))
	var plots := [Vector2(-28, -20), Vector2(24, -24), Vector2(-26, 24), Vector2(26, 22)]
	for n in plots.size():
		var pc: Vector2 = c + plots[n]
		var ripe: Array = []
		var beds: Array = []
		for row in 12:
			var z := -12.0 + row * 2.2
			for k in 8:
				var p := pc + Vector2(-17.5 + k * 5.0, z)
				if layout.road_at(p.x, p.y).x < 5.0:
					continue
				var along := layout.height(p.x + 2.5, p.y) - layout.height(p.x - 2.5, p.y)
				_box(_g(p) + Vector3(0, 0.02, 0), Vector3(5.05, 0.12, 1.1), SOIL, Basis(Vector3.BACK, atan2(along, 5.0)), false, 380.0)
				if n == 2:
					continue   # one plot lies fallow
				var count := 18 if n % 2 else 9
				for i in count:
					var q := p + Vector2(-2.5 + (i + 0.5) * 5.0 / count, _rng.randf_range(-0.22, 0.22))
					var basis := Basis(Vector3.UP, _rng.randf() * TAU)
					if n % 2:
						ripe.append(Transform3D(basis.scaled(Vector3(0.65, 0.58, 0.65) * _rng.randf_range(0.85, 1.15)), _g(q) + Vector3(0, 0.02, 0)))
					else:
						beds.append(Transform3D(basis.scaled(Vector3.ONE * _rng.randf_range(0.45, 0.65)), _g(q) + Vector3(0, 0.05, 0)))
		if not ripe.is_empty():
			add_child(ForestRoute.vegetation_batch(gold, ripe, 130.0, false))
		if not beds.is_empty():
			add_child(ForestRoute.vegetation_batch(greens, beds, 90.0, false))
		_rail_fence(pc + Vector2(-21, -14), pc + Vector2(21, -14))
		_rail_fence(pc + Vector2(-21, 14), pc + Vector2(21, 14))
	for k in 9:
		var p := c + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-40.0, 40.0))
		if _open(p, 4.0):
			_model("hay_bale", p, _rng.randf() * TAU)
	_house("wooden_timber_barn", c + Vector2(-2, 2), PI * 0.5)
	_house("low_stone_cottage", c + Vector2(-4, -14), 0.0)
	_model("stone_well", c + Vector2(4, -10), 0.0)
	_model("handcart", c + Vector2(6, 4), 2.1)
	_scarecrow(c + Vector2(24, -24))
	_scarecrow(c + Vector2(26, 22))


func _tinted_copy(mesh: Mesh, tint: Color) -> Mesh:
	var out := mesh.duplicate() as Mesh
	for i in out.get_surface_count():
		var m := out.surface_get_material(i) as BaseMaterial3D
		if m != null:
			m = m.duplicate() as BaseMaterial3D
			m.albedo_color = m.albedo_color * tint
			out.surface_set_material(i, m)
	return out


func _rail_fence(a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 2.6)
	var prev := Vector3.INF
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if layout.road_at(p.x, p.y).x < 4.0:
			prev = Vector3.INF
			continue
		var g := _g(p)
		_box(g + Vector3(0, 0.5, 0), Vector3(0.18, 1.1, 0.18), WOOD_DARK, Basis(), true, 150.0)
		if prev != Vector3.INF:
			for h: float in [0.5, 0.88]:
				_beam(prev + Vector3(0, h, 0), g + Vector3(0, h, 0), 0.09, WOOD, h > 0.7, 150.0)
		prev = g


func _scarecrow(p: Vector2) -> void:
	var g := _g(p)
	_beam(g, g + Vector3(0, 2.1, 0), 0.13, WOOD_DARK, true)
	_beam(g + Vector3(-0.85, 1.55, 0), g + Vector3(0.85, 1.6, 0), 0.1, WOOD_DARK)
	_box(g + Vector3(0, 1.3, 0), Vector3(0.75, 0.8, 0.32), Color(0.32, 0.2, 0.17), Basis(Vector3.UP, 0.2), false, 160.0)
	_box(g + Vector3(0, 2.15, 0), Vector3(0.38, 0.4, 0.36), CROP, Basis(Vector3.UP, 0.5), false, 160.0)
	_box(g + Vector3(0, 2.45, 0), Vector3(0.7, 0.1, 0.65), SOIL, Basis(Vector3.BACK, 0.18), false, 160.0)


## A stone quay, a loading crane, nets on racks and boats drawn up on the sand.
func _harbor(c: Vector2) -> void:
	super._harbor(c)
	var water := layout.water_y
	var z := c.y - 40.0
	while z <= c.y + 40.0:
		var x := layout.coast_x(z) - 24.0
		while layout.height(x, z) > water + 0.65 and x < layout.coast_x(z) + 20.0:
			x += 0.5
		var pier := false
		for k in 3:
			pier = pier or absf(z - (c.y - 24.0 + k * 24.0)) < 3.4
		var p := Vector2(x - 0.5, z)
		if not pier and layout.road_at(p.x, p.y).x > 4.0:
			_masonry(Vector3(p.x, water - 0.9, p.y), 1.1, 1.9, 3.05, Basis())
			if int(z) % 9 == 0:
				_cyl(Vector3(p.x - 0.2, water + 1.35, p.y), 0.22, 0.18, 0.7, WOOD_DARK, false, 7)
		z += 3.0
	var crane := Vector2(layout.coast_x(c.y - 12.0) - 17.0, c.y - 12.0)
	if _open(crane, 4.0):
		var g := _g(crane)
		var head := g + Vector3(0.6, 7.0, 0)
		for off: Vector3 in [Vector3(-1.6, 0, -1.4), Vector3(-1.6, 0, 1.4), Vector3(1.4, 0, 0)]:
			_beam(g + off, head, 0.32, WOOD_DARK, true)
		var tip := head + Vector3(5.2, 0.7, 0)
		_beam(head, tip, 0.26, WOOD)
		_beam(head + Vector3(0, 0, 0), g + Vector3(-3.4, 0.2, 0), 0.07, WOOD_DARK)
		_beam(tip, Vector3(tip.x, water + 2.2, tip.z), 0.05, WOOD_DARK)
		_box(Vector3(tip.x, water + 1.85, tip.z), Vector3(0.9, 0.7, 0.9), WOOD, Basis(Vector3.UP, 0.4), false, 160.0)
	for k in 5:
		var p := Vector2(layout.coast_x(c.y) - _rng.randf_range(26.0, 36.0), c.y - 30.0 + k * 15.0)
		if not _open(p, 3.5):
			continue
		var a := _g(p + Vector2(0, -2.0))
		var b := _g(p + Vector2(0, 2.0))
		_beam(a, a + Vector3(0, 2.0, 0), 0.12, WOOD_DARK, true)
		_beam(b, b + Vector3(0, 2.0, 0), 0.12, WOOD_DARK, true)
		_beam(a + Vector3(0, 1.95, 0), b + Vector3(0, 1.95, 0), 0.08, WOOD)
		_prop("web_sheet", p, 1.7, PI * 0.5, "height", 0.25)
	var boat := load("res://assets/village_kit/Prop_Boat_1.obj") as Mesh
	if boat != null:
		var bb := boat.get_aabb()
		for k in 4:
			var bz := c.y + (-46.0 if k < 2 else 38.0) + (k % 2) * 8.0
			var p := Vector2(layout.coast_x(bz) - 14.0, bz)
			if not _open(p, 3.5):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = boat
			mi.transform = Transform3D(Basis(Vector3.UP, 1.4 + k * 0.23) * Basis(Vector3.BACK, 0.16) * Basis.from_scale(Vector3.ONE * 5.0 / maxf(bb.size.x, bb.size.z)), _g(p) + Vector3(0, 0.15, 0))
			mi.visibility_range_end = 260.0
			add_child(mi)
	for k in 6:
		var p := Vector2(layout.coast_x(c.y) - 20.0 - (k % 2) * 4.0, c.y - 20.0 + k * 8.0)
		if _open(p, 3.5):
			for i in 3:
				_model("wooden_crate" if (i + k) % 3 else "wooden_barrel", p + Vector2((i % 2) * 1.0, i * 0.8), _rng.randf() * 0.6)


	_fish_market(Vector2(layout.coast_x(c.y) - 44.0, c.y - 8.0))


## The landward side of the wharf: warehouses around a trodden yard where the catch is sold.
func _fish_market(c: Vector2) -> void:
	var houses := [["wooden_timber_barn", Vector2(-19, -16), 1.1], ["wooden_timber_barn", Vector2(-20, 4), 1.0], ["medium_village_house", Vector2(-17, 22), 1.15],
		["small_village_house", Vector2(-2, -24), 1.1], ["corner_village_house", Vector2(2, 28), 1.1], ["low_stone_cottage", Vector2(-32, -4), 1.2]]
	for h in houses:
		var p: Vector2 = c + h[1]
		if _open(p, 8.0) and layout.height(p.x, p.y) > layout.water_y + 0.8:
			_house(str(h[0]), p, atan2(c.x - p.x, c.y - p.y), float(h[2]))
	for k in 7:
		var p := c + Vector2.from_angle(TAU * k / 7.0 + 0.3) * 8.5
		if not _open(p, 3.5):
			continue
		var yaw := atan2(c.x - p.x, c.y - p.y)
		_model("market_stall", p, yaw)
		_model("wooden_barrel" if k % 2 else "wooden_crate", p + Vector2.from_angle(yaw) * 1.9, _rng.randf() * TAU)
	if _open(c, 3.0):
		_model("stone_well", c, 0.0)
	for k in 6:
		var p := c + Vector2.from_angle(TAU * k / 6.0) * 13.5
		if _open(p, 3.0):
			if k % 2:
				_lamp(p)
			else:
				_model("handcart", p, _rng.randf() * TAU)


## Streets of the capital: the market square's fountain, flags on the gates, stalls and carts along the lanes.
func _capital(c: Vector2, radius: float) -> void:
	super._capital(c, radius)
	var gates: Array = []
	for g in _gate_angles(c, radius) + _ending_gates(c, radius):
		if not _gap(float(g), gates, 0.3):
			gates.append(float(g))
	for g: float in gates:
		var out := Vector2.from_angle(g)
		var across := Vector2(-out.y, out.x)
		for s: float in [-1.0, 1.0]:
			var p := c + out * (radius + 3.7) + across * s * 7.0
			_banner(_g(c + out * radius) + Vector3(out.x * 3.6 + across.x * s * 7.0, 10.5, out.y * 3.6 + across.y * s * 7.0), 1.9, 4.6, atan2(out.x, out.y))
			if layout.road_at(p.x, p.y).x > 3.5:
				_model("wooden_crate", p, _rng.randf())
		# the lane in from this gate: lamps' neighbours, carts and stacked goods against the house fronts
		for k in range(1, 6):
			var at := c + out * (radius - 12.0 - k * 12.0) + across * (6.0 if k % 2 else -6.0)
			if at.distance_to(c) < 20.0 or not _open(at, 3.0):
				continue
			match k % 4:
				0: _model("market_stall", at, atan2(-across.x, -across.y) * (1.0 if k % 2 else -1.0))
				1: _model("handcart", at, _rng.randf() * TAU)
				2:
					for i in 3:
						_model("wooden_barrel" if i % 2 else "wooden_crate", at + out * i * 0.9, _rng.randf() * TAU)
				_: _model("wooden_bench", at, atan2(across.x, across.y))
	var fountain := c + Vector2(0.0, -19.0)
	if _open(fountain, 3.5):
		var g := _g(fountain)
		for i in 18:
			var a := TAU * i / 18.0
			_masonry(Vector3(g.x + cos(a) * 3.2, g.y - 0.3, g.z + sin(a) * 3.2), 0.5, 1.2, 1.15, Basis(Vector3.UP, -a))
		var basin := CylinderMesh.new()
		basin.top_radius = 3.0
		basin.bottom_radius = 3.0
		basin.height = 0.1
		var water := ShaderMaterial.new()
		water.shader = load("res://world/water.gdshader")
		var mi := MeshInstance3D.new()
		mi.mesh = basin
		mi.material_override = water
		mi.position = g + Vector3(0, 0.65, 0)
		mi.visibility_range_end = 200.0
		add_child(mi)
		_masonry(g - Vector3(0, 0.1, 0), 1.2, 2.4, 1.2, Basis())
		_prop("grave_statue", fountain, 2.6, 0.0, "height", 2.2)


## The way down into the abyss: stair blocks that reach the ground, black marker stones and something red far inside.
func _abyss(c: Vector2, face: Vector2) -> void:
	super._abyss(c, face)
	var dir := (face - c).normalized()
	var side := Vector2(-dir.y, dir.x)
	var pts: PackedVector3Array = layout.road("abyss_stair")["points"]
	var since := 0.0
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z)
		var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var along := (b - a).normalized()
		var across := Vector2(-along.y, along.x)
		var n := int(a.distance_to(b) / 1.1)
		for k in n:
			var q := a.lerp(b, float(k) / n)
			since += 1.1
			for s: float in [-1.0, 1.0]:   # curb stones that tie the steps into the slope
				var p := q + across * s * 1.9
				_stone(Transform3D(Basis(Vector3.UP, atan2(along.x, along.y)) * Basis.from_scale(Vector3(0.55, 0.6, 1.15)), _g(p) + Vector3(0, 0.05, 0)), OLD_STONE)
			if since > 12.0:
				since = 0.0
				for s: float in [-1.0, 1.0]:
					var p := q + across * s * 4.4
					if _open(p, 3.6):
						var tall := _rng.randf_range(2.6, 4.4)
						var stone := _prop("necro_obelisk", p, tall, _rng.randf() * TAU)
						stone.rotation.z = _rng.randf_range(-0.08, 0.08)
						_solid_post(p, 0.5, tall)
	var mouth := c - dir * 0.8
	_ball(_g(mouth) + Vector3(0, 0.4, 0), 0.05, Color(1.0, 0.24, 0.08), 3.2, 12.0, false)
	for k in 10:
		var p := c + side * _rng.randf_range(-9.0, 9.0) + dir * _rng.randf_range(2.0, 9.0)
		if _open(p, 2.5):
			_prop("bone" if k % 3 else "skull", p, _rng.randf_range(0.3, 0.8), _rng.randf() * TAU, "width")
