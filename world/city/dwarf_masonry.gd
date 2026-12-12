class_name DwarfMasonry
extends Node3D
## Dwarf stonework built from the stone kit (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md). A node of this kind is placed and turned
## where a site stands; its builders work in the node's own space. Where the masonry meets the cave it is broken back around the rock,
## measured from the real cave shape. `world/city/dwarf_city.gd` places these.

const HEIGHT := 0.78   # the buildings are drawn tall and pressed down to this share, footprint unchanged
const SLICES := 20
var _noise := FastNoiseLite.new()
var whole := false     # walls that stand against rock on purpose are not broken back
var _mats := {}
var _meshes := {}
const SHADE := Color(0.84, 0.73, 0.61)   # these pieces are delivered pale blue-grey; brought to the same warm stone as the rest

const STONE := Color(0.47, 0.42, 0.355)

const TRIM := Color(0.56, 0.495, 0.41)

const FLOOR := Color(0.34, 0.31, 0.27)

const ROCK := Color(0.11, 0.105, 0.115)

const DARK := Color(0.02, 0.02, 0.025)

const CARVED := Color(0.541, 0.471, 0.381)   # trim tone that gets the carving

const KIT := "res://assets/props_meshy/dwarf_%s.glb"

const SHADE_OLD := Color(1.12, 1.05, 0.97)

var _queued := []   # hand-cut stones waiting to be drawn together: [transform, shade, material key, variant]
var _lay_rng := RandomNumberGenerator.new()


## A model finer than this stays its own node, so that the engine can thin it with distance.
const OWN_NODE_TRIANGLES := 12000

static var _triangles := {}


## Merges the finished building's pieces into one mesh with one surface per texture, so the graphics card is asked a handful of
## times instead of once per stone. `cell` > 0 splits the result into squares of that size (for pieces scattered over the whole
## area, which would otherwise never be left out of view).
func combine(cell := 0.0) -> void:
	_draw_stones(Transform3D.IDENTITY)
	var tools := {}
	var paving: Array[AABB] = []
	for node in get_children():
		var mi := node as MeshInstance3D
		if mi == null or mi.has_meta("lying") or mi.has_meta("own"):
			continue
		if not _triangles.has(mi.mesh):
			_triangles[mi.mesh] = mi.mesh.get_faces().size() / 3
		if _triangles[mi.mesh] > OWN_NODE_TRIANGLES:
			continue
		if mi.has_meta("paving"):
			paving.append(mi.global_transform * mi.get_aabb())
		var square := Vector2i((Vector2(mi.position.x, mi.position.z) / cell).floor()) if cell > 0.0 else Vector2i.ZERO
		for s in mi.mesh.get_surface_count():
			var format: int = (mi.mesh as ArrayMesh).surface_get_format(s) if mi.mesh is ArrayMesh else -1
			var key := [square, mi.cast_shadow, mi.get_active_material(s), format]
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
			(tools[key] as SurfaceTool).append_from(mi.mesh, s, mi.transform)
		remove_child(mi)
		mi.free()
	var meshes := {}
	for key in tools:
		var group := [key[0], key[1]]
		if not meshes.has(group):
			meshes[group] = ArrayMesh.new()
		var mesh: ArrayMesh = meshes[group]
		(tools[key] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, key[2])
	for group in meshes:
		var whole_mesh := MeshInstance3D.new()
		whole_mesh.mesh = meshes[group]
		whole_mesh.cast_shadow = group[1]
		add_child(whole_mesh)
	set_meta("paving_boxes", paving)


func _mat(tone: Color, joints := true) -> Material:
	if not joints:   # the dark behind openings
		var key := str(tone)
		if not _mats.has(key):
			var plain := StandardMaterial3D.new()
			plain.albedo_color = tone
			plain.roughness = 1.0
			_mats[key] = plain
		return _mats[key]
	return CityStone.block_material(tone, tone == CARVED)


func _shaded(source: Material, tint := SHADE_OLD) -> Material:
	return CityStone.model_material(source, tint)


## One hand-cut stone; drawn with all the others of its kind when the building is finished.
func _hewn(xf: Transform3D, size: Vector3, tone: Color, shade := 1.0) -> void:
	if _queued.is_empty():
		_draw_stones.call_deferred(Transform3D.IDENTITY)
	var v := _lay_rng.randi_range(0, CityStone.VARIANTS - 1)
	_queued.append([xf * Transform3D(Basis.from_scale(size), Vector3.ZERO), shade * _lay_rng.randf_range(0.82, 1.14), tone, v])


## Lays a plain masonry volume as separate stones in courses, none quite the length or set of its neighbour.
func _lay(at: Vector3, size: Vector3, tone: Color, yaw: float) -> void:
	if tone == FLOOR and size.y > 0.4:
		at.y += size.y * 0.5 - 0.09
		size.y = 0.18
	var turn := Basis(Vector3.UP, yaw)
	var along := 0 if size.x >= size.z else 2
	var across := 2 - along
	var courses := maxi(roundi(size.y / 0.78), 1)
	var rows := maxi(roundi(size[across] / 1.5), 1) if size[across] > 2.4 else 1
	var high := size.y / courses
	var deep := size[across] / rows
	for c in courses:
		for r in rows:
			var run := -size[along] * 0.5
			var first := true
			while run < size[along] * 0.5 - 0.01:
				var length := _lay_rng.randf_range(0.75, 1.85)
				if first and (c + r) % 2 == 1:
					length *= 0.55
				first = false
				if size[along] * 0.5 - run - length < 0.55:
					length = size[along] * 0.5 - run
				var local := Vector3(0, -size.y * 0.5 + (c + 0.5) * high, 0)
				local[along] = run + length * 0.5
				local[across] = -size[across] * 0.5 + (r + 0.5) * deep
				var stone := Vector3(0, high, 0)
				stone[along] = length
				stone[across] = deep
				var set_off := Vector3(0, 0, 0)
				set_off[across] = _lay_rng.randf_range(-0.025, 0.025)
				var skew := Basis(Vector3.UP, _lay_rng.randf_range(-0.012, 0.012))
				_hewn(Transform3D(turn * skew, at + turn * (local + set_off)), stone * 1.035 - Vector3.ONE * 0.025, tone)
				run += length


func _draw_stones(squash: Transform3D) -> void:
	var groups := {}
	for q in _queued:
		var key := [q[2] == FLOOR, q[3]]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(q)
	_queued.clear()
	for key in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = CityStone.block(key[1], key[0])
		mm.instance_count = groups[key].size()
		for i in groups[key].size():
			var q: Array = groups[key][i]
			mm.set_instance_transform(i, squash * (q[0] as Transform3D))
			var tone: Color = q[2]
			var shaded := Color(tone.r * q[1], tone.g * q[1], tone.b * q[1]).srgb_to_linear()
			shaded.a = 0.0 if tone == CARVED else 1.0
			mm.set_instance_color(i, shaded)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = CityStone.block_material(Color.WHITE)
		mmi.set_meta("drawn", true)
		add_child(mmi)


## Fallen stone and grit banked along a foot of wall from `from` to `to`, spilling towards `out`. Nothing to trip on.
func _drift(from: Vector3, to: Vector3, out: Vector3, reach := 1.3, thick := 1.0) -> void:
	var length := from.distance_to(to)
	var along := (to - from).normalized()
	var count := int(length * 3.2 * thick)
	for i in count:
		var s := _lay_rng.randf() * length
		var bank := 0.5 + 0.5 * _noise.get_noise_1d((s + from.x * 3.0 + from.z * 7.0) * 9.0) * 2.0   # heaped in places, bare in others
		if _lay_rng.randf() > bank:
			continue
		var off := pow(_lay_rng.randf(), 1.8) * reach
		var size := lerpf(0.42, 0.09, off / reach) * _lay_rng.randf_range(0.5, 1.35)
		var p := from + along * s + out * off
		var y := _foot(p)
		if y == -INF:
			continue
		var tumble := Basis.from_euler(Vector3(_lay_rng.randf_range(-0.5, 0.5), _lay_rng.randf() * TAU, _lay_rng.randf_range(-0.5, 0.5)))
		_hewn(Transform3D(tumble, Vector3(p.x, y + size * 0.18, p.z)), Vector3(size * _lay_rng.randf_range(0.9, 1.7), size * _lay_rng.randf_range(0.45, 0.8), size), STONE, 0.9)


var _ground_seen := {}


## The drawn height of the ground under the drawn point `p`, if it is about level with it.
func _foot(p: Vector3) -> float:
	var world: Vector3 = global_transform * (p * Vector3(1.0, HEIGHT, 1.0))
	# the ground is near level: one look serves every pebble within the same square metre
	var square := Vector3i(floori(world.x), roundi(world.y), floori(world.z))
	if not _ground_seen.has(square):
		_ground_seen[square] = cave.sdf.floor_y(square.x + 0.5, square.z + 0.5, world.y + 0.9, world.y - 0.9)
	var y: float = _ground_seen[square]
	if y == -INF or absf(y - world.y) > 0.3:
		return -INF
	return p.y + (y - world.y) / HEIGHT


## Part of a carved model, broken off or never finished: only what lies between `lo` and `hi` (shares of its height) is there.
## `full` is the height the whole figure would have; the cut's lower edge stands on `at`.
func _fragment(id: String, at: Vector3, full: float, lo: float, hi: float, yaw := 0.0, tilt := Basis.IDENTITY) -> MeshInstance3D:
	var scene := (load(KIT % id) as PackedScene).instantiate()
	var source := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0)
	scene.free()
	var mi := MeshInstance3D.new()
	mi.mesh = _lite(id, "")
	var b: AABB = mi.mesh.get_aabb()
	var low := b.position.y + b.size.y * lo
	var high := b.position.y + b.size.y * hi
	mi.material_override = CityStone.cut_material(source, SHADE_OLD, low if lo > 0.0 else -1000.0, high if hi < 1.0 else 1000.0, b.size.y * 0.018)
	var k := full / b.size.y
	var turned := Basis(Vector3.UP, yaw) * tilt * Basis.from_scale(Vector3(k, k, k))
	mi.transform = Transform3D(turned, at - turned * Vector3(b.get_center().x, low, b.get_center().z))
	mi.set_meta("floor", at.y)
	add_child(mi)
	return mi


## A giant carved head lying where it came down.
func _fallen_head(at: Vector3, full: float, yaw: float, roll: float) -> void:
	var mi := _fragment("guardian_statue", at - Vector3(0, full * 0.045, 0), full, 0.6, 1.0, yaw, Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -0.28))
	mi.set_meta("lying", true)
	var across := full * 0.26
	_collider(at + Vector3(0, full * 0.15, 0), Vector3(across, full * 0.3, across), Vector3(0, yaw, 0))
	_drift(at + Vector3(-across, 0, across * 0.6), at + Vector3(across, 0, across * 0.6), Vector3(0, 0, 1), 1.4, 1.6)


## The third ruler: the face was left as smooth stone. `at` is the foot of the statue, `height` its full height.
func _blank_face(at: Vector3, height: float, yaw: float) -> void:
	var stone := SphereMesh.new()
	stone.radius = 0.5
	stone.height = 1.0
	stone.radial_segments = 14
	stone.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = stone
	mi.material_override = _mat(STONE.darkened(0.15))
	var turn := Basis(Vector3.UP, yaw)
	var size := Vector3(0.17, 0.19, 0.09) * height
	mi.transform = Transform3D(turn * Basis.from_scale(size), at + turn * Vector3(0, height * 0.805, height * 0.11))
	mi.set_meta("own", true)
	add_child(mi)


## A column that has toppled and broken into its drums, lying from `at` along `yaw`.
func _toppled_column(at: Vector3, yaw: float, drums: int, width := 1.1) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var run := 0.0
	for i in drums:
		var length := _lay_rng.randf_range(1.1, 2.0)
		var off := turn * Vector3(_lay_rng.randf_range(-0.3, 0.3), 0, run + length * 0.5)
		var lying := turn * Basis(Vector3.UP, _lay_rng.randf_range(-0.16, 0.16)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, _lay_rng.randf_range(-0.6, 0.6))
		var kit := _kit_mesh("stone_pillar")
		var mi := MeshInstance3D.new()
		mi.mesh = kit[0]
		for m in (kit[1] as Array).size():
			mi.set_surface_override_material(m, kit[1][m])
		var b: AABB = mi.mesh.get_aabb()
		var drum := lying * Basis.from_scale(Vector3(width / b.size.x, length / b.size.y, width / b.size.z))
		mi.transform = Transform3D(drum, at + off + Vector3(0, width * 0.42, 0) - drum * b.get_center())
		mi.set_meta("floor", at.y)
		mi.set_meta("lying", true)
		add_child(mi)
		_collider(at + off + Vector3(0, width * 0.4, 0), Vector3(width * 0.8, width * 0.8, length), Vector3(0, yaw, 0))
		run += length + _lay_rng.randf_range(0.15, 0.7)
	_drift(at, at + turn * Vector3(0, 0, run), turn * Vector3(1, 0, 0), 1.2)


## A kit mesh stretched to `size` (width, height, depth) with its bottom centre on `at`; its front faces local +Z.
func _piece(id: String, part: String, at: Vector3, size: Vector3, yaw := 0.0) -> MeshInstance3D:
	if id.ends_with("floor_tile") or id == "ruined_floor":
		if _into_rock(at + Vector3(0, size.y, 0), true) < 1.15:
			return null
	elif (id == "ruined_wall" or id == "ruined_pillar" or id == "ruined_arch") and _into_rock(at + Vector3(0, size.y * 0.5, 0)) < 1.1:
		return null
	var kit := _kit_mesh(id, part)
	var mi := MeshInstance3D.new()
	mi.mesh = kit[0]
	for i in (kit[1] as Array).size():
		mi.set_surface_override_material(i, kit[1][i])
	var b: AABB = mi.mesh.get_aabb()
	var k := Vector3(size.x / b.size.x, size.y / b.size.y, size.z / b.size.z)
	var turned := Basis(Vector3.UP, yaw) * Basis.from_scale(k)
	mi.transform = Transform3D(turned, at - turned * Vector3(b.get_center().x, b.position.y, b.get_center().z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the plain boxes behind already cast it
	add_child(mi)
	return mi


## The kit's wall pieces are facings, open behind and on top. Where one stands on its own it gets a core and a capstone.
func _filled(at: Vector3, size: Vector3, yaw: float) -> void:
	_whole_box(at + Vector3(0, size.y * 0.45, 0), Vector3(size.x, size.y * 0.9, size.z * 0.55), STONE.darkened(0.35), false, yaw)
	_whole_box(at + Vector3(0, size.y - 0.07, 0), Vector3(size.x, 0.12, size.z * 1.1), STONE, false, yaw)


## Masonry over one wall face, centred on `at` (floor level on the face): plain courses with a carved band on top.
## `gaps` = [offset along the face, width, height] left bare for doorways.
## One face is faced with one kind of stone: the kit's carved panels or, if any panel of it meets the rock, hand-cut stones throughout
## (F8 11.12.2026: panels of both kinds side by side on one face read as two textures pasted together). `loose` forces the hand-cut kind,
## for a building that decides for all its faces at once (`_tower`).
func _clad(at: Vector3, width: float, height: float, yaw := 0.0, gaps := [], loose := false) -> void:
	var courses := maxi(roundi(height / 4.0), 1)
	var rise := height / courses
	if not loose:
		loose = _clad_meets_rock(at, width, height, yaw)
	for r in courses:
		var part := "Band" if r == courses - 1 else "Plain"
		var wide := rise * (0.685 if part == "Band" else 0.93)
		var n := maxi(roundi(width / wide), 1)
		for i in n:
			var x := -width * 0.5 + (i + 0.5) * width / n
			var open := false
			for g in gaps:
				open = open or (absf(x - g[0]) < g[1] * 0.5 + width / n * 0.35 and r * rise < g[2])
			if open:
				continue
			var turn := Basis(Vector3.UP, yaw)
			var foot := at + turn * Vector3(x, r * rise, 0)
			if not loose:
				# the panels' edges are ragged: neighbours overlap by a fifth (every other one a little proud) so the core behind never
				# shows through at the seam as a column of a different stone (F8 11.12.2026, the gate tower)
				_piece("ruined_wall", part, foot + turn * Vector3(0, 0, 0.035 * (i % 2)), Vector3(width / n * 1.22 + 0.04, rise, 0.5), yaw)
				continue
			_loose_facing(foot, width / n, rise, yaw)


## Whether any carved panel of this face would stand against the rock (the same panels as `_clad` lays).
func _clad_meets_rock(at: Vector3, width: float, height: float, yaw: float) -> bool:
	var courses := maxi(roundi(height / 4.0), 1)
	var rise := height / courses
	var turn := Basis(Vector3.UP, yaw)
	for r in courses:
		var wide := rise * (0.685 if r == courses - 1 else 0.93)
		var n := maxi(roundi(width / wide), 1)
		for i in n:
			var foot := at + turn * Vector3(-width * 0.5 + (i + 0.5) * width / n, r * rise, 0)
			if _near_rock(foot + Vector3(0, rise * 0.5, 0), Vector3(width / n, rise, width / n) * 0.5):
				return true
	return false


## Facing next to the rock: single stones of the same size as the kit's, each one either standing, loosened or gone.
func _loose_facing(foot: Vector3, width: float, rise: float, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var courses := maxi(roundi(rise / 0.8), 1)
	var high := rise / courses
	for c in courses:
		var n := maxi(roundi(width / 1.2), 1)
		var wide := width / n
		var shift := wide * 0.4 * (c % 2)
		for i in n:
			var at := foot + turn * Vector3(-width * 0.5 + (i + 0.5) * wide + shift - wide * 0.2, c * high + high * 0.5, 0.05)
			var depth := _into_rock(at)
			if depth < 1.08:
				continue
			var shake := _noise.get_noise_3dv(at * 70.0)
			var loose := depth < 1.45
			_whole_box(at + turn * Vector3(0, 0, shake * (0.5 if loose else 0.12)), Vector3(wide - 0.07, high - 0.07, 0.42), STONE.darkened(0.3) if loose else STONE, false, yaw + (shake * 0.3 if loose else 0.0))


## The carved arch around a doorway `w` wide and `h` high to its crown, on the wall face at `at`.
func _surround(at: Vector3, w: float, h: float, yaw := 0.0) -> void:
	_piece("ruined_arch", "", at, Vector3(w * 2.06, h / 0.74, clampf(w * 0.24, 0.85, 1.7)), yaw)


## A collapsed stretch of wall standing on its own.
func _stub(at: Vector3, height: float, yaw: float) -> void:
	if _piece("ruined_wall", "Broken", at, Vector3(height * 1.07, height, height * 0.18), yaw) != null:
		_whole_box(at + Vector3(0, height * 0.22, 0), Vector3(height * 0.8, height * 0.44, height * 0.11), STONE.darkened(0.35), false, yaw)
	_collider(at + Vector3(0, height * 0.4, 0), Vector3(height * 0.85, height * 0.8, height * 0.16), Vector3(0, yaw, 0))


## Fallen stone from the kit: one heap and a few smaller falls around it (walked through).
func _rubble(at: Vector3, spread: float, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var big := count >= 9
	_piece("stone_rubble", "", at - Vector3(0, 0.08, 0), Vector3(spread * 1.5, spread * (0.75 if big else 0.55), spread * 1.2), rng.randf() * TAU)
	for i in (3 if big else 1):
		var side := rng.randf_range(0.5, 1.1) * minf(spread, 1.6) * 0.6
		var off := Vector3(rng.randf_range(-spread, spread) * 1.2, -0.06, rng.randf_range(-spread, spread) * 0.8)
		_piece("stone_rubble", "", at + off, Vector3(side, side * 0.4, side * 0.8), rng.randf() * TAU)


## Nobody lives here: braziers, torch brackets and bowls are all cold. The extra arguments are unused.
func _fire(at: Vector3, _range_m := 11.0, _energy := 2.4) -> void:
	_model("stone_brazier", at, 1.25)


func _box(at: Vector3, size: Vector3, tone := STONE, solid := true, yaw := 0.0) -> void:
	if (tone == STONE or tone == TRIM or tone == CARVED) and _near_rock(at, Vector3.ONE * maxf(size.x, size.z) * 0.5 + Vector3(0, size.y * 0.5 - maxf(size.x, size.z) * 0.5, 0)):
		_broken_box(at, size, tone, solid, yaw)
		return
	_whole_box(at, size, tone, solid, yaw)


## Splits a piece of masonry into blocks and leaves out those the rock has taken.
func _broken_box(at: Vector3, size: Vector3, tone: Color, solid: bool, yaw: float) -> void:
	var over := Vector3(size.x / 1.4, size.y / 0.95, size.z / 1.4)
	var axis := over.max_axis_index()
	if over[axis] > 1.0:
		var share := 0.5 + _noise.get_noise_3dv(at * 40.0) * 0.2
		var first := size
		var second := size
		first[axis] = size[axis] * share
		second[axis] = size[axis] - first[axis]
		var turn := Basis(Vector3.UP, yaw)
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		a[axis] = (first[axis] - size[axis]) * 0.5
		b[axis] = (size[axis] - second[axis]) * 0.5
		_box(at + turn * a, first, tone, solid, yaw)
		_box(at + turn * b, second, tone, solid, yaw)
		return
	var depth := _into_rock(at)
	if depth < 1.0:
		return
	if depth > 1.4:
		_whole_box(at, size, tone, solid, yaw)
		return
	# the broken edge: darker, worked loose
	var shake := Vector3(_noise.get_noise_3dv(at * 90.0), _noise.get_noise_3dv(at * 90.0 + Vector3.ONE * 7.0) * 0.4, _noise.get_noise_3dv(at * 90.0 + Vector3.ONE * 17.0))
	_whole_box(at + shake * 0.35, size * 0.93, tone.darkened(0.35), solid, yaw + shake.x * 0.25)


func _whole_box(at: Vector3, size: Vector3, tone: Color, solid: bool, yaw: float) -> void:
	if tone != DARK and tone != ROCK:
		_lay(at, size, tone, yaw)
	var core := size if tone == DARK or tone == ROCK else size - Vector3.ONE * 0.14
	if core.x > 0.05 and core.y > 0.05 and core.z > 0.05:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = core
		mi.mesh = bm
		mi.material_override = _mat(DARK.lightened(0.04), false) if tone != DARK and tone != ROCK else _mat(tone, false)
		mi.position = at
		mi.rotation.y = yaw
		add_child(mi)
	if solid:
		_collider(at, size, Vector3(0, yaw, 0))


func _collider(at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = at
	body.rotation = rot
	add_child(body)


## Floor slab whose top surface is at `top`.
func _floor(x0: float, x1: float, z0: float, z1: float, top := 0.0, tone := FLOOR) -> void:
	_box(Vector3((x0 + x1) * 0.5, top - 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, 1.0, z1 - z0), tone)

## Height of an arch above its springing line at offset dx from the middle of a span `w`.
func _rise(dx: float, w: float, pointed: bool) -> float:
	if pointed:
		return sqrt(maxf(w * w - pow(absf(dx) + w * 0.5, 2.0), 0.0))
	return clampf(w * 0.5 - absf(dx), 0.0, w * 0.3)   # dwarven: 45 degree shoulders and a flat head


## The wall above an arched opening, in the local XY plane of `xf`: from the arch curve up to `top`, `depth` thick.
func _arch(xf: Transform3D, w: float, spring: float, top: float, depth: float, pointed := false, tone := STONE) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var h := depth * 0.5
	for i in SLICES:
		var a := -w * 0.5 + w * i / SLICES
		var b := -w * 0.5 + w * (i + 1) / SLICES
		var ya := spring + _rise(a, w, pointed)
		var yb := spring + _rise(b, w, pointed)
		for z in [h, -h]:
			_quad(st, Vector3(a, ya, z), Vector3(b, yb, z), Vector3(b, top, z), Vector3(a, top, z))
		_quad(st, Vector3(a, ya, -h), Vector3(b, yb, -h), Vector3(b, yb, h), Vector3(a, ya, h))
	_quad(st, Vector3(-w * 0.5, top, -h), Vector3(w * 0.5, top, -h), Vector3(w * 0.5, top, h), Vector3(-w * 0.5, top, h))
	_commit(st, xf, tone.darkened(0.12))
	# the ring of shaped stones around the opening, standing a little proud of the wall
	var path: Array[Vector2] = []
	for i in SLICES + 1:
		var a := -w * 0.5 + w * i / SLICES
		path.append(Vector2(a, spring + _rise(a, w, pointed)))
	var gone := 0.0
	var from := path[0]
	for i in range(1, path.size()):
		gone += path[i].distance_to(path[i - 1])
		if gone >= 0.6 or i == path.size() - 1:
			var d := path[i] - from
			var mid := (path[i] + from) * 0.5
			var up := Vector2(-d.y, d.x).normalized()
			var tall := _lay_rng.randf_range(0.5, 0.68)
			_hewn(xf * Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), Vector3(mid.x + up.x * tall * 0.4, mid.y + up.y * tall * 0.4, 0)),
				Vector3(d.length() * 1.04, tall, depth + 0.22), TRIM)
			from = path[i]
			gone = 0.0


## Vaulted ceiling over the span `w` (local X), running `length` along local Z, springing at height `spring`.
func _vault(xf: Transform3D, w: float, spring: float, length: float, pointed := false, ribs := 6) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in SLICES:
		var a := -w * 0.5 + w * i / SLICES
		var b := -w * 0.5 + w * (i + 1) / SLICES
		var pa := Vector3(a, spring + _rise(a, w, pointed), -length * 0.5)
		var pb := Vector3(b, spring + _rise(b, w, pointed), -length * 0.5)
		var l := Vector3(0, 0, length)
		_quad(st, pa, pb, pb + l, pa + l)
	_commit(st, xf, STONE)
	for r in ribs + 1:
		var z := -length * 0.5 + length * r / ribs
		var spot := xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
		for i in SLICES:
			var a := -w * 0.5 + w * (i + 0.5) / SLICES
			var da := w / SLICES
			var y0 := spring + _rise(a - da * 0.5, w, pointed)
			var y1 := spring + _rise(a + da * 0.5, w, pointed)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(Vector2(da, y1 - y0).length() + 0.05, 0.35, 0.5)
			mi.mesh = bm
			mi.material_override = _mat(TRIM)
			mi.transform = spot * Transform3D(Basis(Vector3.BACK, atan2(y1 - y0, da)), Vector3(a, (y0 + y1) * 0.5 - 0.18, 0))
			add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.add_vertex(p)


func _commit(st: SurfaceTool, xf: Transform3D, tone: Color) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(tone)
	mi.transform = xf
	add_child(mi)


## A wall across X (facing +-Z) from x0 to x1 with one arched doorway centred on `door_x`.
func _door_wall_z(z: float, x0: float, x1: float, height: float, door_x: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var left := door_x - w * 0.5
	var right := door_x + w * 0.5
	_box(Vector3((x0 + left) * 0.5, base + height * 0.5, z), Vector3(left - x0, height, depth))
	_box(Vector3((right + x1) * 0.5, base + height * 0.5, z), Vector3(x1 - right, height, depth))
	_arch(Transform3D(Basis.IDENTITY, Vector3(door_x, base, z)), w, spring, height, depth, pointed)
	if pointed:
		for side in [left - 0.35, right + 0.35]:
			_box(Vector3(side, base + spring * 0.5, z), Vector3(0.7, spring, depth + 0.6), TRIM)


## The same across Z (facing +-X).
func _door_wall_x(x: float, z0: float, z1: float, height: float, door_z: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var near := door_z - w * 0.5
	var far := door_z + w * 0.5
	_box(Vector3(x, base + height * 0.5, (z0 + near) * 0.5), Vector3(depth, height, near - z0))
	_box(Vector3(x, base + height * 0.5, (far + z1) * 0.5), Vector3(depth, height, z1 - far))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, base, door_z)), w, spring, height, depth, pointed)
	if pointed:
		for side in [near - 0.35, far + 0.35]:
			_box(Vector3(x, base + spring * 0.5, side), Vector3(depth + 0.6, spring, 0.7), TRIM)


## Massive square pillar: plinth, carved bands, stepped capital.
func _column(at: Vector3, height: float, radius := 0.6) -> void:
	var w := radius * 1.7
	_box(at + Vector3(0, height * 0.5, 0), Vector3(w, height, w))
	if w >= 0.9:   # the heavy pillars are faced with the same masonry as the walls
		var courses := maxi(roundi(height / 2.6), 1)
		for r in courses:
			for q in 4:
				var yaw := q * PI * 0.5
				_piece("ruined_wall", "Plain", at + Vector3(0, r * height / courses, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, w * 0.5), Vector3(w + 0.1, height / courses, 0.2), yaw)
	_box(at + Vector3(0, 0.35, 0), Vector3(w * 1.55, 0.7, w * 1.55), TRIM)
	for q in 4:
		var side := Basis(Vector3.UP, q * PI * 0.5)
		_drift(at + side * Vector3(-w * 0.7, 0, w * 0.8), at + side * Vector3(w * 0.7, 0, w * 0.8), side * Vector3(0, 0, 1), 0.7, 0.8)
	_box(at + Vector3(0, height * 0.3, 0), Vector3(w * 1.12, minf(0.9, height * 0.12), w * 1.12), CARVED, false)
	_box(at + Vector3(0, height - 0.85, 0), Vector3(w * 1.2, 0.5, w * 1.2), CARVED, false)
	_box(at + Vector3(0, height - 0.45, 0), Vector3(w * 1.45, 0.35, w * 1.45), TRIM, false)
	_box(at + Vector3(0, height - 0.13, 0), Vector3(w * 1.7, 0.3, w * 1.7), TRIM, false)


## Low stone parapet with a post every few metres.
func _railing(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(roundi(d.length() / 1.3), 1)
	for i in n:
		var foot := from.lerp(to, (i + 0.5) / n)
		var size := Vector3(d.length() / n + 0.03, 0.95, 0.32)
		if _piece("ruined_wall", "Plain", foot, size, yaw) != null:
			_filled(foot, size, yaw)
	var posts := maxi(roundi(d.length() / 3.9), 1)
	for i in posts + 1:
		_piece("ruined_pillar", "", from.lerp(to, float(i) / posts), Vector3(0.55, 1.35, 0.55), yaw)
	_collider((from + to) * 0.5 + Vector3(0, 0.55, 0), Vector3(d.length(), 1.1, 0.3), Vector3(0, yaw, 0))


## A block of masonry standing on `at`: solid core faced with stone courses on all four sides.
func _stone(at: Vector3, size: Vector3, yaw := 0.0, solid := true) -> void:
	_box(at + Vector3(0, size.y * 0.5, 0), size - Vector3(0.1, 0, 0.1), STONE, solid, yaw)
	var turn := Basis(Vector3.UP, yaw)
	var loose := false   # one facing for all four sides (see _tower)
	for q in 4:
		var face := size.z * 0.5 if q % 2 == 0 else size.x * 0.5
		var side := turn * Basis(Vector3.UP, q * PI * 0.5)
		loose = loose or _clad_meets_rock(at + side * Vector3(0, 0, face - 0.1), size.x if q % 2 == 0 else size.z, size.y, yaw + q * PI * 0.5)
	for q in 4:
		var face := size.z * 0.5 if q % 2 == 0 else size.x * 0.5
		var wide := size.x if q % 2 == 0 else size.z
		var side := turn * Basis(Vector3.UP, q * PI * 0.5)
		_clad(at + side * Vector3(0, 0, face - 0.1), wide, size.y, yaw + q * PI * 0.5, [], loose)


## The square pillar from the kit; tall ones are stacked drums so the stones keep their shape.
func _pillar(at: Vector3, height: float, width := 1.1) -> void:
	var drums := maxi(roundi(height / (width * 3.0)), 1)
	for i in drums:
		_piece("stone_pillar", "", at + Vector3(0, i * height / drums, 0), Vector3(width, height / drums + 0.02, width), PI * 0.5 * (i % 4))
	_collider(at + Vector3(0, height * 0.5, 0), Vector3(width * 0.85, height, width * 0.85))
	for q in 4:
		var side := Basis(Vector3.UP, q * PI * 0.5)
		_drift(at + side * Vector3(-width * 0.5, 0, width * 0.5), at + side * Vector3(width * 0.5, 0, width * 0.5), side * Vector3(0, 0, 1), 0.7, 0.8)


## Wall torch from the kit; `at` is on the wall face, `yaw` points out of the wall.
func _torch(at: Vector3, yaw: float, _range_m := 8.0, _energy := 1.6) -> void:
	var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	_piece("stone_torch_bracket", "", at + out * 0.45, Vector3(0.5, 1.4, 0.6), yaw)


## A guardian that has toppled off its plinth.
func _fallen_statue(at: Vector3, yaw: float, debris := Vector2(2.6, 3.0)) -> void:
	var turn := Basis(Vector3.UP, yaw)
	# the plinth stands taller than the fallen figure is thick: the figure's bare underside must not show above it
	_piece("stone_pedestal", "", at, Vector3(3.3, 2.9, 2.3), yaw)
	_collider(at + Vector3(0, 1.45, 0), Vector3(3.1, 2.9, 2.1), Vector3(0, yaw, 0))
	_drift(at + turn * Vector3(-1.7, 0, -1.2), at + turn * Vector3(1.7, 0, -1.2), turn * Vector3(0, 0, -1), 1.1, 1.4)
	var kit := _kit_mesh("guardian_statue")
	var mi := MeshInstance3D.new()
	mi.mesh = kit[0]
	for i in (kit[1] as Array).size():
		mi.set_surface_override_material(i, kit[1][i])
	var b: AABB = mi.mesh.get_aabb()
	var k := 6.5 / b.size.y
	var lying := turn * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(k, k, k))
	mi.set_meta("lying", true)
	mi.transform = Transform3D(lying, at + turn * Vector3(0, b.size.z * k * 0.45, 1.6) - lying * Vector3(b.get_center().x, b.position.y, b.get_center().z))
	add_child(mi)
	_collider(at + turn * Vector3(0, 0.8, 4.8), Vector3(2.8, 1.6, 6.0), Vector3(0, yaw, 0))
	_piece("fallen_ruins", "", at + turn * Vector3(debris.x, 0, debris.y), Vector3(2.4, 1.2, 2.0), yaw + 1.0)


## A torn banner hanging from `at` (the middle of its rod), facing the way `yaw` points.
func _banner(at: Vector3, yaw: float, width: float, drop: float) -> void:
	var mi := CityBanner.make(width, drop, hash(at))
	mi.position = at
	mi.rotation.y = yaw
	mi.set_meta("own", true)   # kept as its own piece: merged meshes would lose its colours
	add_child(mi)


## A plinth whose guardian is no longer on it.
func _plinth(at: Vector3, width := 2.2) -> void:
	_piece("stone_pedestal", "", at, Vector3(width, _t(1.2), width))
	_collider(at + Vector3(0, _t(0.6), 0), Vector3(width * 0.9, _t(1.2), width * 0.9))


## Arched window slit with a sill, on a wall face.
func _window(at: Vector3, yaw: float, w := 1.2, h := 2.2) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	_box(xf * Vector3(0, h * 0.5, 0.2), Vector3(w, h, 0.2), DARK, false, yaw)
	_arch(xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)), w, h, h + 0.9, 0.3, false, TRIM)
	for x in [-w * 0.5 - 0.2, w * 0.5 + 0.2]:
		_box(xf * Vector3(x, h * 0.5, 0.35), Vector3(0.4, h, 0.35), TRIM, false, yaw)
	_box(xf * Vector3(0, -0.12, 0.4), Vector3(w + 1.0, 0.24, 0.6), TRIM, false, yaw)


func _lower() -> void:
	var squash := Transform3D(Basis.from_scale(Vector3(1, HEIGHT, 1)), Vector3.ZERO)
	_draw_stones(squash)
	for node in get_children():
		if node.has_meta("drawn"):
			continue
		if node is StaticBody3D:
			var shape := node.get_child(0) as CollisionShape3D
			var half: Vector3 = (shape.shape as BoxShape3D).size * 0.5
			var xf: Transform3D = squash * (node as StaticBody3D).transform
			var points := PackedVector3Array()
			for i in 8:
				points.append(xf * Vector3(half.x if i & 1 else -half.x, half.y if i & 2 else -half.y, half.z if i & 4 else -half.z))
			var hull := ConvexPolygonShape3D.new()
			hull.points = points
			shape.shape = hull
			(node as StaticBody3D).transform = Transform3D.IDENTITY
		elif node is OmniLight3D or node is SpotLight3D:
			node.position.y *= HEIGHT
		elif node is Node3D and not node is DirectionalLight3D:
			if node.has_meta("floor"):
				node.position.y += float(node.get_meta("floor")) * (HEIGHT - 1.0)
			else:
				node.transform = squash * node.transform


var cave: CaveWorld

## The kit pieces come with 6 000 to 40 000 triangles and hundreds of them stand in view, so their shapes are taken
## from lighter copies (city_lite/make_lite.py) while the materials stay those of the originals.
const LITE := "res://assets/city_lite/dwarf_%s.glb"

static var _lite_meshes := {}

## The pieces that have a light copy; any other model is used as delivered. The walls and rubble are cut hard (they stand by
## the hundred), the carved pieces only to about a quarter, which keeps their surfaces whole.
const THINNED := ["ruined_wall", "ruined_floor", "ruined_pillar", "ruined_arch", "stone_rubble", "stone_pillar", "guardian_statue",
	"broken_stone_pillar", "fallen_ruins", "open_stone_chest", "stone_altar", "stone_barrel", "stone_bench", "stone_bowl", "stone_brazier",
	"stone_chest", "stone_fire_pit", "stone_jar", "stone_pedestal", "stone_sarcophagus", "stone_torch_bracket", "stone_urn", "stone_wall",
	"stone_workbench_anvil"]


## The shape of one mesh of a kit file, by node name ("" = the first).
static func _lite(id: String, part: String) -> Mesh:
	var key := id + "/" + part
	if not _lite_meshes.has(key):
		var scene := (load((LITE if id in THINNED else KIT) % id) as PackedScene).instantiate()
		for found in scene.find_children("*", "MeshInstance3D", true, false):
			if part == "" or found.name == part:
				_lite_meshes[key] = (found as MeshInstance3D).mesh
				break
		scene.free()
	return _lite_meshes[key]


## The thinned shape of one mesh of a kit file that has a light copy (`LITE`), whether or not the city lists it as thinned; null if the copy
## has no mesh of that name.
static func lite_mesh(id: String, part: String) -> Mesh:
	var key := "lite:" + id + "/" + part
	if not _lite_meshes.has(key):
		var scene := (load(LITE % id) as PackedScene).instantiate()
		var meshes := scene.find_children("*", "MeshInstance3D", true, false)
		var pick: MeshInstance3D = null
		for found in meshes:
			if found.name == part:
				pick = found
		if pick == null and meshes.size() == 1:
			pick = meshes[0]
		_lite_meshes[key] = pick.mesh if pick != null else null
		scene.free()
	return _lite_meshes[key]


## [mesh, tinted materials] of a kit file; `part` picks one mesh by node name. The shape is the light copy, the materials the original's.
func _kit_mesh(id: String, part := "") -> Array:
	var key := id + "/" + part
	if not _meshes.has(key):
		var scene := (load(KIT % id) as PackedScene).instantiate()
		for found in scene.find_children("*", "MeshInstance3D", true, false):
			if part == "" or found.name == part:
				var mesh: Mesh = (found as MeshInstance3D).mesh
				var mats := []
				for i in mesh.get_surface_count():
					mats.append(_shaded(mesh.surface_get_material(i), SHADE if id.begins_with("ruined") or id == "stone_rubble" else SHADE_OLD))
				_meshes[key] = [_lite(id, part), mats]
				break
		scene.free()
	return _meshes[key]


## Open space around a drawn point in metres (negative = inside the rock). Ground level and below is always built on.
func _room_at(p: Vector3) -> float:
	var world: Vector3 = global_transform * (p * Vector3(1.0, HEIGHT, 1.0))
	if world.y < 0.4:
		return 99.0
	return -cave.sdf.air(world)


## Same scale as in the mock-up: below 1 the stone is gone, up to about 1.45 it has come loose.
func _into_rock(p: Vector3, bare := false) -> float:
	if bare or whole:
		return 99.0
	return 1.0 + (_room_at(p) - 0.2) * 0.5 + _noise.get_noise_3dv(p * 14.0) * 0.45


func _near_rock(at: Vector3, half: Vector3) -> bool:
	if whole:
		return false
	if _room_at(at) < 1.4:
		return true
	for i in 8:
		if _room_at(at + half * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)) < 1.4:
			return true
	return false


## The mock-up measured models in world space, which only works at the origin; here the node is moved and turned.
func _model(id: String, at: Vector3, height: float, yaw := 0.0, solid := true) -> void:
	var node := (load(KIT % id) as PackedScene).instantiate() as Node3D
	add_child(node)
	var box := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var full := mesh.mesh
		mesh.mesh = _lite(id, str(mesh.name))
		var b: AABB = (node.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _shaded(full.surface_get_material(mini(i, full.get_surface_count() - 1))))
	var k := height / maxf(box.size.y, 0.01)
	var mid := box.get_center()
	node.scale = Vector3(k, k, k)
	node.rotation.y = yaw
	node.position = at - Basis(Vector3.UP, yaw) * Vector3(mid.x, box.position.y, mid.z) * k
	if height < 3.0:
		node.set_meta("floor", at.y)
	if solid:
		_collider(at + Vector3(0, height * 0.5, 0), Vector3(box.size.x * k * 0.8, height, box.size.z * k * 0.8), Basis(Vector3.UP, yaw).get_euler())


## A bracket is only kept where the wall it carries still stands, so none is left floating.
func _corbels(from: Vector3, to: Vector3, spacing := 2.2) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(int(d.length() / spacing), 1)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		if _room_at(p) < 2.0:
			continue
		_whole_box(p, Vector3(0.45, 0.35, 0.9), TRIM, false, yaw)
		_whole_box(p - Vector3(0, 0.34, 0), Vector3(0.38, 0.34, 0.55), TRIM, false, yaw)


# ---- shapes that break the box: round towers and domes, pitched and stepped roofs, flying arches ----

## One stone of a roof or tower; left out where the rock already is, so the building grows out of the cave.
func _set_stone(xf: Transform3D, size: Vector3, tone: Color) -> void:
	if _room_at(xf.origin) >= 0.35:
		_hewn(xf, size, tone)


func _radius(profile: Array, t: float) -> float:
	for i in profile.size() - 1:
		if t <= profile[i + 1][0]:
			return lerpf(profile[i][1], profile[i + 1][1], inverse_lerp(profile[i][0], profile[i + 1][0], t))
	return profile[-1][1]


## Courses of stone around an upright axis: `profile` = [[share of the height, radius], ...] draws the outline, so the same code
## makes a tower, a spire, a bottle-shaped furnace or a dome. `from`..`to` leaves part of the circle out (a rounded end).
func _round(foot: Vector3, height: float, profile: Array, tone := STONE, from := 0.0, to := TAU, band_every := 0) -> void:
	var courses := maxi(roundi(height / 0.8), 1)
	var high := height / courses
	var full := to - from > TAU - 0.01
	for c in courses:
		var r0 := _radius(profile, float(c) / courses)
		var r1 := _radius(profile, float(c + 1) / courses)
		var r := (r0 + r1) * 0.5
		var lean := atan2(r1 - r0, high)
		var n := maxi(roundi((to - from) * r / 1.3), 6 if full else 3)
		var step := (to - from) / n
		var banded := band_every > 0 and c % band_every == band_every - 1
		for i in n:
			var a := from + step * (i + 0.5 + (0.5 * (c % 2) if full else 0.0))
			var turn := Basis(Vector3.UP, a)
			_set_stone(Transform3D(turn * Basis(Vector3.RIGHT, lean), foot + turn * Vector3(0, 0, r) + Vector3(0, (c + 0.5) * high, 0)),
				Vector3(step * r * 1.07 + (0.12 if banded else 0.0), Vector2(r1 - r0, high).length() * 1.04, 0.7 if banded else 0.55),
				CARVED if banded else tone)
		if full and c % 2 == 0 and r > 0.5 and _room_at(foot + Vector3(0, c * high, 0)) > 0.3:
			var core := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.bottom_radius = maxf(r0 - 0.22, 0.1)
			cyl.top_radius = maxf(_radius(profile, float(c + 2) / courses) - 0.22, 0.05)
			cyl.height = high * 2.0
			cyl.radial_segments = 14
			cyl.rings = 1
			core.mesh = cyl
			core.material_override = _mat(DARK.lightened(0.04), false)
			core.position = foot + Vector3(0, (c + 1) * high, 0)
			add_child(core)


## Solid footing for something round standing on the floor.
func _round_collider(foot: Vector3, radius: float, height: float) -> void:
	for turn in [0.0, PI * 0.25]:
		_collider(foot + Vector3(0, height * 0.5, 0), Vector3(radius * 1.65, height, radius * 1.65), Vector3(0, turn, 0))


## A steep stone roof over x0..x1, z0..z1 with its eaves at `y` and the ridge `rise` higher, running along X or Z.
func _gable(x0: float, x1: float, z0: float, z1: float, y: float, rise: float, along_x := true, window := 0.0) -> void:
	var frame := Transform3D(Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5), Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5))
	var length := (x1 - x0) if along_x else (z1 - z0)
	var half := ((z1 - z0) if along_x else (x1 - x0)) * 0.5 + 0.55
	var slope := Vector2(half, rise).length()
	var pitch := atan2(rise, half)
	var courses := ceili(slope / 0.9)
	for side in [-1.0, 1.0]:
		for c in courses:
			var t := (c + 0.5) / courses
			var run := -length * 0.5 - 0.3
			while run < length * 0.5 + 0.2:
				var wide := _lay_rng.randf_range(0.8, 1.5)
				if _lay_rng.randf() > 0.025:
					_set_stone(frame * Transform3D(Basis(Vector3.RIGHT, side * (pitch - 0.07)), Vector3(run + wide * 0.5, rise * t, side * half * (1.0 - t))),
						Vector3(wide * 1.02, 0.26, slope / courses * 1.28), STONE)
				run += wide
	# the end walls climb in courses to the ridge, each with a coping stone proud of the roof
	var steps := maxi(roundi(rise / 0.8), 2)
	for end in [-length * 0.5, length * 0.5]:
		for i in steps:
			var t := float(i) / steps
			var wide := 2.0 * half * (1.0 - t) - 0.5
			if wide > 0.4:
				_box(frame * Vector3(end, rise * (t + 0.5 / steps), 0), Vector3(0.75, rise / steps, wide), STONE, false, frame.basis.get_euler().y)
			for side in [-1.0, 1.0]:
				_set_stone(frame * Transform3D(Basis(Vector3.RIGHT, side * pitch), Vector3(end, rise * (t + 0.5 / steps) + 0.28, side * half * (1.0 - t - 0.5 / steps))),
					Vector3(1.05, 0.34, slope / steps * 1.05), TRIM)
		_set_stone(frame * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(end, rise + 0.75, 0)), Vector3(0.55, 1.4, 0.55), CARVED)
		if window > 0.0:
			_oculus(frame * Vector3(end + signf(end) * 0.42, rise * 0.36, 0), window, frame.basis.get_euler().y + signf(end) * PI * 0.5)
	var run := -length * 0.5 + 0.8
	while run < length * 0.5 - 0.7:
		_set_stone(frame * Transform3D(Basis.IDENTITY, Vector3(run, rise + 0.12, 0)), Vector3(1.15, 0.4, 0.65), TRIM)
		run += 1.1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for side in [-1.0, 1.0]:
		_quad(st, Vector3(-length * 0.5, -0.1, side * (half - 0.35)), Vector3(length * 0.5, -0.1, side * (half - 0.35)),
			Vector3(length * 0.5, rise - 0.35, 0), Vector3(-length * 0.5, rise - 0.35, 0))
	_commit(st, frame, DARK.lightened(0.04))


## A round window: a ring of shaped stones about the dark, with four spokes. `yaw` points out of the wall.
func _oculus(at: Vector3, radius: float, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	var n := 12
	for i in n:
		var a := TAU * i / n
		_set_stone(Transform3D(out * Basis(Vector3.BACK, a), at + out * (Basis(Vector3.BACK, a) * Vector3(0, radius, 0.12))),
			Vector3(TAU * radius / n * 1.12, radius * 0.36, 0.5), TRIM)
	for a in [0.0, PI * 0.5]:
		_set_stone(Transform3D(out * Basis(Vector3.BACK, a), at + out * Vector3(0, 0, 0.14)), Vector3(radius * 0.18, radius * 2.0, 0.24), TRIM)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.1
	cyl.radial_segments = 16
	disc.mesh = cyl
	disc.material_override = _mat(DARK, false)
	disc.transform = Transform3D(out * Basis(Vector3.RIGHT, PI * 0.5), at + out * Vector3(0, 0, 0.02))
	add_child(disc)


## Stepped tiers of masonry, each set in from the one below: [[height, inset], ...].
func _tiers(x0: float, x1: float, z0: float, z1: float, y: float, steps: Array) -> void:
	for step in steps:
		x0 += step[1]
		x1 -= step[1]
		z0 += step[1]
		z1 -= step[1]
		var h: float = step[0]
		for z in [z0, z1]:
			_box(Vector3((x0 + x1) * 0.5, y + h * 0.5, z), Vector3(x1 - x0, h, 0.9), STONE, false)
			_box(Vector3((x0 + x1) * 0.5, y + h + 0.18, z), Vector3(x1 - x0 + 0.7, 0.36, 1.4), TRIM, false)
		for x in [x0, x1]:
			_box(Vector3(x, y + h * 0.5, (z0 + z1) * 0.5), Vector3(0.9, h, z1 - z0), STONE, false)
			_box(Vector3(x, y + h + 0.18, (z0 + z1) * 0.5), Vector3(1.4, 0.36, z1 - z0 - 0.7), TRIM, false)
		for x in [x0, x1]:
			for z in [z0, z1]:
				_box(Vector3(x, y + h + 0.7, z), Vector3(1.1, 0.9, 1.1), CARVED, false)
		y += h
	_box(Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.4, z1 - z0), STONE, false)


## A massive tower leaning in as it climbs.
func _pylon(at: Vector3, width: float, depth: float, height: float) -> void:
	var n := maxi(roundi(height / 1.7), 3)
	for i in n:
		var t := float(i) / n
		var w := width * (1.0 - 0.34 * t)
		var d := depth * (1.0 - 0.34 * t)
		_box(at + Vector3(0, height * (t + 0.5 / n), 0), Vector3(w, height / n, d), CARVED if i % 3 == 2 else STONE, false)
	_box(at + Vector3(0, height + 0.25, 0), Vector3(width * 0.88, 0.5, depth * 0.88), TRIM, false)
	_box(at + Vector3(0, height + 0.95, 0), Vector3(width * 0.5, 0.9, depth * 0.5), CARVED, false)
	_collider(at + Vector3(0, height * 0.3, 0), Vector3(width * 0.92, height * 0.6, depth * 0.92))


## An arm of shaped stones leaping from `a` to `b`, arching `bulge` upwards.
func _flyer(a: Vector3, b: Vector3, bulge: float, thick := 0.55, gone_from := 2.0) -> void:
	var n := ceili(a.distance_to(b) / 0.75)
	var point := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3(0, sin(t * PI) * bulge, 0)
	for i in n:
		if float(i) / n >= gone_from:
			break
		var from: Vector3 = point.call(float(i) / n)
		var to: Vector3 = point.call(float(i + 1) / n)
		var x := (to - from).normalized()
		var z := x.cross(Vector3.UP).normalized()
		_set_stone(Transform3D(Basis(x, z.cross(x), z), (from + to) * 0.5), Vector3(from.distance_to(to) * 1.08, thick, thick * 1.3), TRIM)


## What is left of a stair that once climbed a wall: the lower flight has fallen. Along local `run`, standing out towards `out`.
func _stair_remains(at: Vector3, run: Vector3, out: Vector3, treads: int) -> void:
	for i in treads:
		var p := at + run * i * 0.55 + Vector3(0, i * 0.36, 0) + out * 0.6
		var yaw := atan2(-run.z, run.x)
		_set_stone(Transform3D(Basis(Vector3.UP, yaw), p), Vector3(0.7, 0.28, 1.3), TRIM)
		if i % 3 == 0:
			_set_stone(Transform3D(Basis(Vector3.UP, yaw), p - Vector3(0, 0.4, 0) - out * 0.25), Vector3(0.35, 0.55, 0.7), STONE)
	_drift(at + out * 0.4 - run * 1.2, at + out * 0.4 + run * 1.6, out, 1.3, 2.0)


## The gate over the chasm. Local +Z points back the way the player comes; the wall stands at z = 7 and the chasm
## spans z = 14 to 26.
func build_gate() -> void:
	_floor(-3.5, 3.5, 8.0, 32.0, 0.03)
	for x in [-3.3, 3.3]:
		_railing(Vector3(x, 0, 31.0), Vector3(x, 0, 9.0))
	for z in [15.0, 25.0]:
		_box(Vector3(0, -11.0, z), Vector3(5.0, 20.0, 1.6))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -6.0, 20.0)), 8.4, 0.0, 5.0, 5.0)
	_pillar(Vector3(-3.2, 0, 31.4), 4.2, 1.0)
	_pillar(Vector3(3.2, 0, 31.4), 1.9, 1.0)
	_rubble(Vector3(3.9, 0, 30.4), 0.9, 9)
	_fire(Vector3(-2.2, 0, 29.8))
	# the gate: a high tower on one side, a broken stump on the other
	_door_wall_z(7.0, -16, 16, 14.0, 0.0, 7.0, 8.0, 0.0, 2.4)
	_box(Vector3(-5.5, 16.5, 7.0), Vector3(12, 5, 2.4))
	_clad(Vector3(-5.5, 14.0, 8.2), 12.0, 5.0)
	_box(Vector3(-5.5, 19.3, 7.0), Vector3(13, 0.7, 3.4), TRIM, false)
	_corbels(Vector3(-11.0, 18.7, 8.5), Vector3(0.0, 18.7, 8.5), 1.8)
	_stone(Vector3(-11.5, 0, 7.8), Vector3(7.0, 22.0, 5.0))
	_box(Vector3(-11.5, 22.4, 7.8), Vector3(8.2, 0.8, 6.2), TRIM, false)
	_corbels(Vector3(-14.5, 21.7, 10.5), Vector3(-8.5, 21.7, 10.5), 1.4)
	for y in [12.0, 17.0]:
		_window(Vector3(-11.5, y, 10.2), 0.0, 1.0, 2.4)
	_stone(Vector3(10.5, 0, 7.6), Vector3(5.0, 9.5, 4.2))
	_stub(Vector3(11.8, 9.5, 8.6), 4.0, 3.0)
	_rubble(Vector3(9.0, 9.4, 8.0), 1.6, 9)
	_stub(Vector3(5.5, 14.0, 7.0), 3.4, 0.0)
	_clad(Vector3(-2.0, 0, 8.2), 15.0, 13.0, 0.0, [[2.0, 7.0, 11.0]])
	_clad(Vector3(10.0, 0, 8.2), 9.0, 13.0)
	_clad(Vector3(0, 0, 5.8), 32.0, 13.0, PI, [[0.0, 7.0, 11.0]])
	_surround(Vector3(0, 0, 8.2), 7.0, 10.1)
	_surround(Vector3(0, 0, 5.8), 7.0, 10.1, PI)
	# the wall is deeper than the carved surrounds: carved pillars line the sides of the way through, so its reveal is not a column of
	# plain cut stone between two carved faces (F8 11.12.2026)
	for x in [-3.85, 3.85]:
		for z in [6.35, 7.65]:
			_pillar(Vector3(x, 0, z), 8.0, 1.3)
	_round(Vector3(-16.2, 0, 8.4), _t(11.5), [[0.0, 4.0], [0.15, 3.4], [0.9, 3.0], [0.93, 3.5], [1.0, 3.4]], STONE, 0.0, TAU, 5)
	_round(Vector3(-16.2, _t(11.5), 8.4), _t(3.4), [[0.0, 3.3], [0.12, 2.7], [1.0, 0.2]], TRIM)
	_round_collider(Vector3(-16.2, 0, 8.4), 3.4, 5.0)
	_round(Vector3(14.6, _t(5.0), 8.4), _t(6.0), [[0.0, 0.5], [0.2, 1.9], [1.0, 1.75]], STONE, 0.0, TAU, 4)
	_oculus(Vector3(0, _t(9.6), 8.4), 1.5, 0.0)
	for x in [-4.7, 4.7]:
		_banner(Vector3(x, _t(9.4), 9.0), 0.0, 2.1, _t(5.4))
	_drift(Vector3(-15.0, 0, 8.6), Vector3(-4.4, 0, 8.6), Vector3(0, 0, 1), 1.8)
	_drift(Vector3(4.4, 0, 8.6), Vector3(14.0, 0, 8.6), Vector3(0, 0, 1), 2.2, 1.5)
	_torch(Vector3(-5.2, 3.0, 8.6), 0.0)
	_torch(Vector3(5.2, 3.0, 8.6), 0.0)
	_model("guardian_statue", Vector3(-6.8, 0, 10.8), 8.5, 0.0)
	_fallen_statue(Vector3(7.4, 0, 11.2), 1.45, Vector2(-2.2, 1.6))   # along the wall: the chasm is just behind it
	_lower()


## A height given as it should end up; the builders draw taller and _lower() presses the result down.
func _t(h: float) -> float:
	return h / HEIGHT


## A roofed building with masonry inside and out. `doors`: {"w"|"e"|"n"|"s": [offset from the middle of that side, width]}.
func _hall(x0: float, x1: float, z0: float, z1: float, height: float, doors: Dictionary, pointed := false, sealed := false) -> void:
	var h := _t(height)
	var head := _t(minf(height * 0.62, 5.6))
	_floor(x0, x1, z0, z1, 0.11)
	# the cave floor must not show between the flags indoors
	_whole_box(Vector3((x0 + x1) * 0.5, 0.04, (z0 + z1) * 0.5), Vector3(x1 - x0 - 1.0, 0.06, z1 - z0 - 1.0), DARK, false, 0.0)
	for side in ["w", "e", "n", "s"]:
		var along_z: bool = side == "w" or side == "e"
		var a := z0 if along_z else x0
		var b := z1 if along_z else x1
		var line: float = {"w": x0, "e": x1, "n": z0, "s": z1}[side]
		var mid := (a + b) * 0.5
		var gaps_out := []
		var gaps_in := []
		whole = sealed   # a sealed hall keeps its walls entire against the rock; only the facing stones give way
		var out_yaw: float = {"s": 0.0, "n": PI, "e": PI * 0.5, "w": -PI * 0.5}[side]
		var flip: float = {"s": 1.0, "n": -1.0, "e": -1.0, "w": 1.0}[side]   # sign of the offset along the outer face
		if doors.has(side):
			var at: float = mid + doors[side][0]
			var w: float = doors[side][1]
			var spring := head - (w * 0.5 if pointed else w * 0.3)
			if along_z:
				_door_wall_x(line, a, b, h, at, w, spring, 0.0, 1.0, pointed)
			else:
				_door_wall_z(line, a, b, h, at, w, spring, 0.0, 1.0, pointed)
			gaps_out = [[(at - mid) * flip, w, head]]
			gaps_in = [[-(at - mid) * flip, w, head]]
			for face in [[0.55, out_yaw], [-0.55, out_yaw + PI]]:
				var o: Vector3 = Basis(Vector3.UP, out_yaw) * Vector3(0, 0, face[0])
				var p := Vector3(line, 0, at) if along_z else Vector3(at, 0, line)
				if not pointed:
					_surround(p + o, w, head, face[1])
		else:
			if along_z:
				_box(Vector3(line, h * 0.5, mid), Vector3(1.0, h, b - a))
			else:
				_box(Vector3(mid, h * 0.5, line), Vector3(b - a, h, 1.0))
		var base := Vector3(line, 0, mid) if along_z else Vector3(mid, 0, line)
		var out := Basis(Vector3.UP, out_yaw) * Vector3(0, 0, 0.5)
		whole = false
		_clad(base + out, b - a, h, out_yaw, gaps_out)
		_clad(base - out, b - a - 1.0, h, out_yaw + PI, gaps_in)
		var run_x := Basis(Vector3.UP, out_yaw) * Vector3(1, 0, 0)
		var normal := Basis(Vector3.UP, out_yaw) * Vector3(0, 0, 1)
		var half := (b - a) * 0.5
		var door_at: float = doors[side][0] * flip if doors.has(side) else 0.0
		var door_half: float = doors[side][1] * 0.5 + 0.6 if doors.has(side) else 0.0
		for stretch in ([[-half, door_at - door_half], [door_at + door_half, half]] if doors.has(side) else [[-half, half]]):
			if stretch[1] - stretch[0] > 0.8:
				_drift(base + normal * 0.8 + run_x * stretch[0], base + normal * 0.8 + run_x * stretch[1], normal, 1.5)
				_drift(base - normal * 0.7 + run_x * stretch[0], base - normal * 0.7 + run_x * stretch[1], -normal, 0.8, 0.45)
		# cornice and brackets outside
		_box(base + out + Vector3(0, h + 0.25, 0), Vector3(b - a + 1.4, 0.6, 1.0), TRIM, false, out_yaw)
		var run := Basis(Vector3.UP, out_yaw) * Vector3((b - a) * 0.5 - 0.6, 0, 0)
		_corbels(base + out * 1.5 - run + Vector3(0, h - 0.3, 0), base + out * 1.5 + run + Vector3(0, h - 0.3, 0), 2.2)
	whole = sealed
	_box(Vector3((x0 + x1) * 0.5, h + 0.55, (z0 + z1) * 0.5), Vector3(x1 - x0 + 1.0, 0.7, z1 - z0 + 1.0), STONE, false)
	whole = false
	var beams := maxi(int((x1 - x0) / 5.0), 1)
	for i in beams:
		var x := x0 + (i + 0.5) * (x1 - x0) / beams
		_box(Vector3(x, h - 0.15, (z0 + z1) * 0.5), Vector3(0.7, 0.7, z1 - z0 - 1.0), TRIM, false)


func build_courtyard() -> void:
	# a dry basin off the middle
	_piece("stone_bowl", "", Vector3(0, 0, 6.0), Vector3(6.0, _t(1.5), 6.0))
	_collider(Vector3(0, _t(0.75), 6.0), Vector3(4.4, _t(1.5), 4.4))
	_pillar(Vector3(0, 0.4, 6.0), _t(3.6), 1.1)
	for p in [[-15, -9, 6.0], [-13, 11, 4.5], [4, -13, 6.0], [9, 13, 6.0]]:
		_pillar(Vector3(p[0], 0, p[1]), _t(p[2]), 1.5)
	for p in [[-12, -2, 2.0], [11, -11, 3.5], [-3, 15, 1.4]]:
		_model("broken_stone_pillar", Vector3(p[0], 0, p[1]), _t(maxf(p[2], 1.8)), p[0] * 0.4)
	var ring := []
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var at := Vector3(sin(a) * 6.8, 0, 6.0 + cos(a) * 6.8)
		var tall: float = [6.4, 6.4, 6.4, 6.4, 2.2, 6.4, 3.4, 6.4][k]
		_pillar(at, _t(tall), 1.0)
		ring.append([at, tall])
	for k in 8:
		var a: Array = ring[k]
		var b: Array = ring[(k + 1) % 8]
		if a[1] > 6.0 and b[1] > 6.0:
			_flyer(a[0] + Vector3(0, _t(6.4), 0), b[0] + Vector3(0, _t(6.4), 0), _t(1.3), 0.65)
		elif a[1] > 6.0:
			_flyer(a[0] + Vector3(0, _t(6.4), 0), b[0] + Vector3(0, _t(6.4), 0), _t(1.3), 0.65, 0.35)
	# what is left of the side buildings
	_stone(Vector3(-10.0, 0, 17.0), Vector3(1.8, _t(4.0), 6.0))
	_stub(Vector3(-14.5, 0, 19.0), _t(3.2), 0.0)
	_stub(Vector3(-10.0, _t(4.0), 15.5), 2.6, PI * 0.5)
	_stone(Vector3(3.0, 0, -18.0), Vector3(9.0, _t(5.0), 1.8))
	_stub(Vector3(-3.0, 0, -18.0), _t(3.0), 0.0)
	_window(Vector3(1.0, _t(2.2), -17.0), 0.0)
	_window(Vector3(5.0, _t(2.2), -17.0), 0.0)
	# three guardians on plinths, one of them down
	for z in [-3.5, 12.0]:
		var x: float = 16.0 + absf(z - 5.5) * 0.25
		_piece("stone_pedestal", "", Vector3(x, 0, z), Vector3(2.2, _t(1.2), 2.2))
		_collider(Vector3(x, _t(0.6), z), Vector3(2.0, _t(1.2), 2.0))
		_model("guardian_statue", Vector3(x, _t(1.2), z), _t(3.6), -PI * 0.5)
		if z > 0.0:
			_blank_face(Vector3(x, _t(1.2), z), _t(3.6), -PI * 0.5)
	_fallen_statue(Vector3(16.0, 0, 5.5), -PI * 0.5)
	_toppled_column(Vector3(-8.0, 0, 0.0), 0.9, 3, 0.9)
	_rubble(Vector3(-5.5, 0, 2.6), 1.1, 7)
	_toppled_column(Vector3(2.5, 0, -8.5), 1.25, 4, 1.4)
	_drift(Vector3(-3.4, 0, 9.4), Vector3(3.4, 0, 9.4), Vector3(0, 0, 1), 1.0)
	_drift(Vector3(-1.5, 0, -17.0), Vector3(7.0, 0, -17.0), Vector3(0, 0, 1), 1.8, 1.3)
	_rubble(Vector3(-9.0, 0, 13.0), 1.6, 9)
	_rubble(Vector3(8.0, 0, -15.0), 1.2, 7)
	_lower()


func build_throne_hall() -> void:
	_hall(43.0, 69.0, -11.0, 11.0, 11.0, {"w": [0.0, 7.0], "e": [6.4, 3.0], "n": [-6.0, 3.0], "s": [6.0, 3.0]})
	for x in [49.0, 56.0, 63.0]:
		for z in [-6.0, 6.0]:
			_column(Vector3(x, 0, z), _t(11.0), 0.85)
	_floor(63.5, 68.5, -3.6, 3.6, _t(0.4), TRIM)
	_floor(64.5, 68.5, -2.6, 2.6, _t(0.8), TRIM)
	for x in [49.0, 56.0]:
		for z in [-5.1, 5.1]:
			_banner(Vector3(x, _t(7.4), z), 0.0 if z < 0.0 else PI, 1.25, _t(4.6 if x < 50.0 or z < 0.0 else 2.4))
	for z in [-3.9, 3.9]:
		_banner(Vector3(68.3, _t(7.6), z), -PI * 0.5, 1.5, _t(5.0))
	for x in [47.0, 54.0, 61.0]:
		_torch(Vector3(x + 3.0, _t(2.6), -10.4), 0.0)
	for z in [-8.6, 8.6]:
		_plinth(Vector3(46.0, 0, z), 2.4)
	_tiers(43.0, 69.0, -11.0, 11.0, _t(11.0) + 0.9, [[_t(2.4), 2.2], [_t(2.2), 2.6], [_t(1.8), 2.6]])
	for z in [-7.2, 7.2]:
		_pylon(Vector3(41.6, 0, z), 4.6, 4.6, _t(14.5))
		_banner(Vector3(39.0, _t(10.0), z), -PI * 0.5, 2.2, _t(6.2))
	_flyer(Vector3(41.6, _t(12.2), -5.6), Vector3(41.6, _t(12.2), 5.6), _t(2.6), 0.9)
	_toppled_column(Vector3(51.0, 0, 3.4), 1.9, 3, 1.5)
	_drift(Vector3(63.5, 0, -2.3), Vector3(68.5, 0, -2.3), Vector3(0, 0, 1), 0.9)
	_rubble(Vector3(52.0, 0, 7.8), 1.0, 7)
	_lower()


func _throne(at: Vector3) -> void:
	_piece("stone_altar", "", at, Vector3(2.8, 1.3, 1.9))
	_collider(at + Vector3(0, 0.65, 0), Vector3(2.8, 1.3, 1.9))
	_piece("stone_wall", "", at + Vector3(0, 0, -0.85), Vector3(3.2, 6.2, 0.6))
	_piece("stone_wall", "", at + Vector3(0, 6.1, -0.85), Vector3(2.0, 1.6, 0.55))
	for x in [-1.9, 1.9]:
		_piece("ruined_pillar", "", at + Vector3(x, 0, 0.1), Vector3(0.9, 2.3, 1.7))
		_piece("ruined_pillar", "", at + Vector3(x, 0, -0.85), Vector3(0.75, 7.0, 0.75))
		_piece("stone_bowl", "", at + Vector3(x, 7.0, -0.85), Vector3(0.9, 0.55, 0.9))


## The seat itself, built along its own axis so that it can face down the hall.
func build_throne() -> void:
	_throne(Vector3(0, _t(0.8), 0))
	_lower()


## The building in front of the vault: its east side opens onto the vault's own front (world/ruin_vault.gd), set against solid rock.
func build_treasure_room() -> void:
	whole = true
	_hall(87.0, 100.0, -6.0, 6.0, 6.0, {"w": [0.0, 3.0], "n": [0.5, 3.0], "e": [0.0, 8.0]})
	_whole_box(Vector3(100.0, _t(3.3), 0.0), Vector3(1.0, _t(1.4), 8.2), STONE, false, 0.0)   # over the vault's front
	var top := _t(6.0) + 0.9
	_round(Vector3(93.5, top, 0), _t(1.8), [[0.0, 6.3], [1.0, 6.0]], STONE, 0.0, TAU, 2)
	_round(Vector3(93.5, top + _t(1.8), 0), _t(5.0), [[0.0, 6.2], [0.25, 5.8], [0.5, 4.9], [0.75, 3.4], [0.92, 1.8], [1.0, 0.5]], TRIM)
	_round(Vector3(93.5, top + _t(6.7), 0), _t(1.2), [[0.0, 0.8], [0.4, 0.45], [1.0, 0.7]], CARVED)
	for k in 6:
		var turn := Basis(Vector3.UP, TAU * k / 6.0 + 0.5)
		_oculus(Vector3(93.5, top + _t(0.9), 0) + turn * Vector3(0, 0, 6.25), 0.55, TAU * k / 6.0 + 0.5)
	_model("stone_pedestal", Vector3(93.0, 0, 4.4), 1.4)
	_model("stone_jar", Vector3(88.4, 0, 4.6), 1.5)
	_model("stone_urn", Vector3(98.6, 0, -5.0), 1.4)
	_torch(Vector3(99.4, _t(2.4), -4.8), -PI * 0.5)
	_lower()


## The one building in the pointed style.
func build_sanctuary() -> void:
	_hall(-11.0, 11.0, -61.0, -43.0, 12.0, {"s": [0.0, 5.0], "w": [0.0, 3.0], "e": [0.0, 3.0]}, true)
	_vault(Transform3D(Basis.IDENTITY, Vector3(0, 0, -52.0)), 20.8, _t(12.0) - 6.4, 17.0, true, 4)
	var eaves := _t(12.0) + 0.9
	_gable(-9.6, 9.6, -61.0, -43.0, eaves, _t(7.0), false, 2.1)
	_round(Vector3(0, 0, -61.4), _t(9.5), [[0.0, 6.4], [0.1, 6.0], [1.0, 5.7]], STONE, PI * 0.5, PI * 1.5, 4)
	_round(Vector3(0, _t(9.5), -61.4), _t(4.0), [[0.0, 6.1], [0.55, 4.4], [1.0, 0.2]], TRIM, PI * 0.5, PI * 1.5)
	# the spire, seen from far off, and its lesser twin
	_round(Vector3(-11.2, 0, -43.0), _t(15.0), [[0.0, 3.0], [0.08, 2.55], [1.0, 2.05]], STONE, 0.0, TAU, 5)
	_round(Vector3(-11.2, _t(15.0), -43.0), _t(7.0), [[0.0, 2.8], [0.07, 2.1], [1.0, 0.1]], TRIM)
	_round_collider(Vector3(-11.2, 0, -43.0), 2.7, 5.0)
	_round(Vector3(11.2, 0, -43.0), _t(11.0), [[0.0, 2.0], [0.1, 1.65], [1.0, 1.45]], STONE, 0.0, TAU, 4)
	_round(Vector3(11.2, _t(11.0), -43.0), _t(3.8), [[0.0, 2.0], [0.1, 1.5], [1.0, 0.1]], TRIM)
	_round_collider(Vector3(11.2, 0, -43.0), 1.8, 5.0)
	for k in 3:
		_window(Vector3(-11.2, _t(4.0 + k * 3.6), -40.9), 0.0, 0.7, 2.0)
	for side in [-1.0, 1.0]:
		for z in [-47.2, -57.0]:
			_pylon(Vector3(side * 15.0, 0, z), 1.5, 1.5, _t(7.6))
			_flyer(Vector3(side * 14.8, _t(7.4), z), Vector3(side * 11.3, _t(10.6), z), _t(1.1), 0.6)
	_oculus(Vector3(0, _t(8.6), -42.4), 1.8, 0.0)
	for x in [-5.5, 5.5]:
		for z in [-48.0, -54.0]:
			_pillar(Vector3(x, 0, z), _t(8.0), 1.1)
	_floor(-2.5, 2.5, -59.5, -56.5, _t(0.5), TRIM)
	_piece("stone_altar", "", Vector3(0, _t(0.5), -58.0), Vector3(2.6, 1.4, 1.6))
	_collider(Vector3(0, _t(0.5) + 0.7, -58.0), Vector3(2.6, 1.4, 1.6))
	for x in [-6.5, 6.5]:
		_piece("stone_sarcophagus", "", Vector3(x, 0, -58.8), Vector3(3.0, 1.8, 1.6))
		_collider(Vector3(x, 0.9, -58.8), Vector3(3.0, 1.8, 1.6))
		_torch(Vector3(x, _t(2.6), -60.4), 0.0)
	for x in [-8.4, 8.4]:
		for z in [-47.0, -55.6]:   # clear of the side doors at the middle of the walls
			_model("stone_sarcophagus", Vector3(x, 0, z), 1.5, PI * 0.5 * signf(x))
			_model("stone_urn" if z < -50.0 else "stone_jar", Vector3(x * 1.08, 0, z + (2.0 if z > -50.0 else -1.9)), 1.0, z)
	_toppled_column(Vector3(2.6, 0, -47.0), -0.5, 2, 1.0)
	for x in [-3.9, 3.9]:
		_plinth(Vector3(x, 0, -41.4), 2.0)
		_banner(Vector3(x * 1.25, _t(8.4), -42.0), 0.0, 1.5, _t(5.2))
	_lower()


## An eight-sided tower in diminishing stages, each with its own cornice. `heights` and `radii` run from the ground up.
func _tower(x: float, z: float, heights: Array, radii: Array, windows := true) -> void:
	# one facing for the whole tower: a tower whose top reaches the rock is all hand-cut stone, from the ground up
	var loose := false
	var y := 0.0
	for stage in heights.size():
		var h0: float = _t(heights[stage])
		var face0 := 2.0 * float(radii[stage]) * tan(PI / 8.0)
		for i in 8:
			loose = loose or _clad_meets_rock(Vector3(x, y, z) + Basis(Vector3.UP, i * PI * 0.25) * Vector3(0, 0, float(radii[stage]) + 0.02), face0, h0, i * PI * 0.25)
		y += h0
	y = 0.0
	for stage in heights.size():
		var r: float = radii[stage]
		var h: float = _t(heights[stage])
		var face := 2.0 * r * tan(PI / 8.0)
		for i in 8:
			var yaw := i * PI * 0.25
			var turn := Basis(Vector3.UP, yaw)
			var mid := Vector3(x, y, z) + turn * Vector3(0, 0, r - 0.4)
			_box(mid + Vector3(0, h * 0.5, 0), Vector3(face + 0.1, h, 0.8), STONE, stage == 0, yaw)
			_clad(Vector3(x, y, z) + turn * Vector3(0, 0, r + 0.02), face, h, yaw, [], loose)
			_box(Vector3(x, y + h, z) + turn * Vector3(0, 0, r), Vector3(face + 0.45, 0.45, 0.7), TRIM, false, yaw)
			if windows and stage > 0 and i % 2 == 0:
				_window(Vector3(x, y + h * 0.3, z) + turn * Vector3(0, 0, r - 0.05), yaw, 0.6, 1.5)
		_whole_box(Vector3(x, y + h - 0.2, z), Vector3(r * 1.7, 0.3, r * 1.7), STONE, false, PI * 0.25)
		y += h


## A buttress stepping back as it climbs; `at` is its foot on the wall face, `yaw` points out of the wall.
func _buttress(at: Vector3, yaw: float, height: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var tiers := [[0.0, 0.45, 1.5, 1.5], [0.45, 0.75, 1.2, 1.0], [0.75, 1.0, 0.95, 0.55]]   # [from, to (share of height), width, depth]
	for t in tiers:
		var h: float = (t[1] - t[0]) * _t(height)
		var foot := at + Vector3(0, t[0] * _t(height), 0) + turn * Vector3(0, 0, t[3] * 0.5)
		_box(foot + Vector3(0, h * 0.5, 0), Vector3(t[2], h, t[3]), STONE, t[0] == 0.0, yaw)
		_clad(foot + turn * Vector3(0, 0, t[3] * 0.5), t[2], h, yaw)
		_box(foot + Vector3(0, h, 0), Vector3(t[2] + 0.3, 0.3, t[3] + 0.25), TRIM, false, yaw)
	var along := turn * Vector3(1, 0, 0)
	var out := turn * Vector3(0, 0, 1)
	_drift(at + out * 1.6 - along, at + out * 1.6 + along, out, 1.0)


## The workshop's front: an arcade of heavy piers, a gallery over it, and a stepped crown above the way in.
func _forge_front() -> void:
	var piers := [-11.6, -7.0, -2.2, 6.2, 10.6]
	var face := 39.6
	for x in piers:
		_column(Vector3(x, 0, face), _t(4.6), 0.62)
	for i in piers.size() - 1:
		var a: float = piers[i]
		var b: float = piers[i + 1]
		var span := b - a - 1.05
		_arch(Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, 0, face)), span, _t(4.6) - minf(span * 0.3, 1.9), _t(4.6), 1.1)
		_box(Vector3((a + b) * 0.5, _t(4.6) + 0.15, face - 0.5), Vector3(b - a, 0.45, 0.5), CARVED, false)
	# the gallery floor and its parapet
	_whole_box(Vector3(-0.5, _t(4.6) + 0.35, 41.0), Vector3(23.6, 0.45, 4.0), STONE, false, 0.0)
	_railing(Vector3(-12.2, _t(4.6) + 0.55, 39.2), Vector3(11.2, _t(4.6) + 0.55, 39.2))
	_corbels(Vector3(-11.6, _t(4.6) - 0.2, 38.9), Vector3(10.6, _t(4.6) - 0.2, 38.9), 2.3)
	# upper storey set back behind the gallery: deep windows between pilasters
	for x in [-10.5, -6.0, -1.5, 7.5]:
		_window(Vector3(x, _t(5.6), 42.45), PI, 1.1, 1.5)
		_pillar(Vector3(x + 2.1, _t(4.6) + 0.55, 42.2), _t(2.5), 0.55)


func build_workshop() -> void:
	_hall(-14.0, 12.0, 43.0, 60.0, 7.5, {"n": [3.0, 6.0], "w": [0.0, 3.0], "e": [0.0, 3.0]}, false, true)
	_forge_front()
	var eaves := _t(7.5) + 0.9
	# one steep roof faces the way in, another runs off sideways, lower
	_gable(-3.5, 9.5, 41.8, 57.0, eaves, _t(5.6), false, 1.5)
	_gable(-14.0, -3.8, 43.6, 59.0, eaves - 0.2, _t(3.4), true, 0.9)
	# the great furnace, swelling like a bottle and drawn up into the cave roof
	_round(Vector3(12.8, 0, 56.6), _t(15.5), [[0.0, 3.2], [0.22, 3.7], [0.48, 2.9], [0.62, 1.7], [0.9, 1.35], [0.93, 1.75], [1.0, 1.5]], STONE, 0.0, TAU, 5)
	_round_collider(Vector3(12.8, 0, 56.6), 3.4, 5.0)
	# a round tower on the other corner under a pointed cap
	_round(Vector3(-14.4, 0, 42.6), _t(10.2), [[0.0, 2.7], [0.12, 2.35], [1.0, 2.1]], STONE, 0.0, TAU, 4)
	_round(Vector3(-14.4, _t(10.2), 42.6), _t(3.6), [[0.0, 2.75], [0.15, 2.2], [1.0, 0.12]], TRIM)
	_round_collider(Vector3(-14.4, 0, 42.6), 2.5, 5.0)
	for k in 3:
		_window(Vector3(-14.4, _t(2.4 + k * 2.5), 42.6) + Basis(Vector3.UP, PI - 0.5 + k * 0.45) * Vector3(0, 0, 2.2), PI - 0.5 + k * 0.45, 0.55, 1.2)
	_flyer(Vector3(-12.6, _t(9.4), 42.2), Vector3(-3.6, _t(9.0), 42.0), _t(2.2))
	_stair_remains(Vector3(-14.6, _t(2.4), 53.6), Vector3(0, 0, -1), Vector3(-1, 0, 0), 11)
	for z in [46.0, 56.0]:
		_buttress(Vector3(12.5, 0, z), PI * 0.5, 6.4)
	for z in [47.4, 55.0]:
		_buttress(Vector3(-14.5, 0, z), -PI * 0.5, 5.6)
	for x in [-9.0, -2.0, 5.0]:
		_buttress(Vector3(x, 0, 60.5), 0.0, 6.8)
	# the forge and its chimney
	_piece("stone_fire_pit", "", Vector3(6.5, 0, 54.5), Vector3(4.6, _t(1.3), 4.6))
	_collider(Vector3(6.5, _t(0.65), 54.5), Vector3(4.0, _t(1.3), 4.0))
	_stone(Vector3(6.5, _t(4.6), 54.5), Vector3(3.0, _t(2.9), 3.0), 0.0, false)
	_model("stone_workbench_anvil", Vector3(1.0, 0, 56.5), 1.6, 0.3)
	_model("stone_workbench_anvil", Vector3(-8.0, 0, 45.8), 1.6, 2.9)
	# half-made figures on their stands
	for x in [-11.0, -7.0, -3.0]:
		_piece("stone_pedestal", "", Vector3(x, 0, 56.8), Vector3(2.4, _t(0.5), 2.4))
		_collider(Vector3(x, _t(0.25), 56.8), Vector3(2.2, _t(0.5), 2.2))
	_model("guardian_statue", Vector3(-7.0, _t(0.5), 56.8), _t(3.0), PI)
	_fragment("guardian_statue", Vector3(-11.0, _t(0.5), 56.8), _t(3.0), 0.0, 0.34, PI)
	_whole_box(Vector3(-11.0, _t(0.5) + _t(1.5), 56.8), Vector3(1.35, _t(1.0), 1.1), STONE.darkened(0.1), false, 0.12)
	_fragment("guardian_statue", Vector3(-3.0, _t(0.5), 56.8), _t(3.0), 0.0, 0.62, PI)
	_whole_box(Vector3(-3.0, _t(0.5) + _t(2.25), 56.8), Vector3(1.0, _t(0.75), 0.9), STONE.darkened(0.1), false, -0.2)
	for t in [[-11.6, 50.2], [-11.2, 53.4]]:
		_model("stone_table", Vector3(t[0], 0, t[1]), 1.15, PI * 0.5)
	_fragment("guardian_statue", Vector3(-11.6, _t(1.15), 50.2), 2.2, 0.66, 1.0, PI * 0.5 + 50.2)
	_whole_box(Vector3(-11.2, _t(1.15) + 0.3, 53.4), Vector3(0.75, 0.6, 0.7), STONE.darkened(0.1), false, 0.4)   # a block not yet begun
	for b in [[-5.6, 49.2, 1.5, 0.3], [-4.4, 50.3, 1.0, -0.5]]:   # stone waiting to be carved
		_whole_box(Vector3(b[0], b[2] * 0.35, b[1]), Vector3(b[2], b[2] * 0.7, b[2] * 0.85), STONE.darkened(0.15), true, b[3])
	for p in [Vector3(10.6, 0, 45.0), Vector3(10.6, 0, 46.6), Vector3(9.2, 0, 44.6)]:
		_model("stone_barrel", p, 1.3, p.x)
	_torch(Vector3(-1.0, _t(2.6), 59.4), PI)
	_rubble(Vector3(-12.0, 0, 45.6), 1.0, 7)
	_lower()


## A bridge `length` long, running along local Z with its middle at the origin.
func build_bridge(length: float) -> void:
	_floor(-2.1, 2.1, -length * 0.5, length * 0.5, 0.05)
	for x in [-1.9, 1.9]:
		_railing(Vector3(x, 0, -length * 0.5 + 0.6), Vector3(x, 0, length * 0.5 - 0.6))
	_box(Vector3(0, -3.4, 0), Vector3(3.4, 5.4, 1.6))
	for z in [-3.0, 3.0]:
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -4.0, z)), 4.4, 1.2, 3.4, 4.0)


## A carved panel in a stone frame, `width` along local X, facing local +Z.
const RELIEF := "res://assets/city_reliefs/%s%s.png"


## A carved panel between two pillars; `relief` names the scene cut into its face (tools/assets/gen_reliefs.py).
func build_panel(width: float, relief: String) -> void:
	_whole_box(Vector3(0, 2.1, 0), Vector3(width, 2.8, 0.35), CARVED, true, 0.0)
	var face := QuadMesh.new()
	face.size = Vector2(width - 0.06, 2.74)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(RELIEF % [relief, ""])
	m.albedo_color = Color(0.82, 0.78, 0.72)
	m.normal_enabled = true
	m.normal_texture = load(RELIEF % [relief, "_n"])
	m.normal_scale = 1.4
	m.roughness = 0.95
	face.material = m
	var slab := MeshInstance3D.new()
	slab.name = "relief_" + relief
	slab.mesh = face
	slab.position = Vector3(0, 2.1, 0.215)
	slab.set_meta("own", true)   # kept as its own piece: it must not be merged into the stonework
	add_child(slab)
	for x in [-width * 0.5 - 0.3, width * 0.5 + 0.3]:
		_piece("ruined_pillar", "", Vector3(x, 0, 0), Vector3(0.7, 3.9, 0.7))
	_whole_box(Vector3(0, 3.9, 0), Vector3(width + 1.4, 0.5, 0.8), TRIM, false, 0.0)
	_whole_box(Vector3(0, 0.35, 0), Vector3(width + 0.4, 0.7, 0.7), TRIM, false, 0.0)


## A rim stone set into the ground with no collision: only a hand's breadth shows, so feet pass over it rather than through it
## (11.12.2026 F8: knee-high kerbs read as solid and were walked through). Tipped by `lean` radians.
const KERB_RISE := 0.14


func kerb(at: Vector3, size: Vector3, yaw: float, lean := 0.0) -> void:
	var rise := minf(size.y, KERB_RISE) if lean < 0.2 else size.y * 0.5
	_hewn(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), at + Vector3(0, rise - size.y * 0.5, 0)), size, TRIM, 0.92)
	if lean < 0.2:
		_kerb_solid(at, size, yaw, rise)


## The part of a kerb that shows is solid (F8 11.12.2026: the slabs were walked through), but as a low ridge with sloped sides that the
## round foot of a walker rides over: the player has no step-up, so a square edge would stop him.
var _kerbs: StaticBody3D


func _kerb_solid(at: Vector3, size: Vector3, yaw: float, rise: float) -> void:
	if _kerbs == null:
		_kerbs = StaticBody3D.new()
		_kerbs.name = "Kerbs"
		add_child(_kerbs)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var foot := 0.22   # how far the slope runs out from the stone on each side
	var pts := PackedVector3Array()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			pts.append(Vector3(sx * hx, -0.12, sz * (hz + foot)))   # under the drawn floor, which lies a little below the measured one
			pts.append(Vector3(sx * hx, rise, sz * hz))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_kerbs.add_child(cs)


## One paving stone lying flat on the ground at height `at.y`. It has no collision, so it must not stand above the cave floor.
func pave(at: Vector3, size: Vector2, yaw: float) -> void:
	if _into_rock(at + Vector3(0, 0.25, 0), true) < 1.15:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var turn := Basis(Vector3.UP, yaw)
	# a few irregular flags, one often missing
	var split := rng.randf_range(0.38, 0.62)
	var parts := [[-0.5, split - 0.5, -0.5, 0.0], [split - 0.5, 0.5, -0.5, rng.randf_range(-0.15, 0.15)], [-0.5, 0.5, 0.0, 0.5]]
	parts[2][2] = maxf(parts[0][3], parts[1][3])
	for p in parts:
		if rng.randf() < 0.16:
			continue
		var flag := Vector3((p[1] - p[0]) * size.x - 0.07, 0.2, (p[3] - p[2]) * size.y - 0.07)
		var mi := MeshInstance3D.new()
		mi.mesh = CityStone.block(rng.randi_range(0, CityStone.VARIANTS - 1), true)
		mi.material_override = _mat(FLOOR)
		# flush with the floor and dead level (a tipped or proud flag looks walked through: F8 11.12.2026); only the worn rim shows
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.006, 0.006)) * Basis(Vector3.BACK, rng.randf_range(-0.006, 0.006))
		mi.transform = Transform3D(turn * lean * Basis.from_scale(flag), at + turn * Vector3((p[0] + p[1]) * 0.5 * size.x, -0.1, (p[2] + p[3]) * 0.5 * size.y) + Vector3(0, -0.02, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("paving", true)
		add_child(mi)


## A low kerb or a loose block of dressed stone.
func block(at: Vector3, size: Vector3, yaw: float) -> void:
	if _piece("ruined_wall", "Plain", at, size, yaw) != null:
		_filled(at, size, yaw)


## A support over a passage: two pillars and a lintel across local X; a broken one has lost a side and the lintel.
func build_support(half: float, broken: bool) -> void:
	_pillar(Vector3(-half, 0, 0), 4.4, 1.0)
	_pillar(Vector3(half, 0, 0), 1.8 if broken else 4.4, 1.0)
	if broken:
		_toppled_column(Vector3(half - 0.2, 0, 1.2), 0.25, 2, 0.9)
	else:
		# a pointed-shouldered arch of shaped stones rather than a flat beam
		_flyer(Vector3(-half, 4.5, 0), Vector3(half, 4.5, 0), 1.3, 0.75)
		for x in [-half, half]:
			_box(Vector3(x, 4.5, 0), Vector3(1.5, 0.4, 1.5), CARVED, false)


func heap(at: Vector3, size: float, yaw: float) -> void:
	_piece("stone_rubble", "", at, Vector3(size, size * 0.45, size * 0.8), yaw)



func _init() -> void:
	_noise.seed = 11
	_noise.frequency = 0.04
