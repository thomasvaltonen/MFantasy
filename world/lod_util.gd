class_name LodUtil
extends RefCounted
## Etäisyyteen perustuva yksityiskohtataso (ulkoalue): lähellä täysi malli, kauempana kevennetty kopio (SurfaceTool.generate_lod), kaukana ei mitään.
## Käyttö: `LodUtil.apply(node, near, far)` (MeshInstance3D-solmut) ja `LodUtil.decimated(mesh, ratio)` (esim. MultiMesh-lohkoille).
## Näkyvyysrajat (visibility_range) hoitavat vaihdon ja häivytyksen; törmäykset eivät muutu.

static var _cache: Dictionary = {}
static var _tri_cache: Dictionary = {}

const FADE_MARGIN := 4.0

## Rekisteri: kaikki etäisyysrajalliset solmut perusrajoineen; `TriangleBudget` skaalaa rajoja (`set_range_scale`), kun kolmiobudjetti ylittyy.
static var _reg: Array = []
static var range_scale := 1.0
## Tätä lähempänä rajoihin ei kosketa: budjetti saa heikentää vain kaukaisia kohteita (`balance.json` world.triangle_budget.near_keep_m).
static var near_keep := 40.0


static func scaled(v: float) -> float:
	return v if v <= near_keep else near_keep + (v - near_keep) * range_scale


static func register(node: GeometryInstance3D, begin: float, end: float) -> void:
	_reg.append([node, begin, end])
	node.visibility_range_begin = scaled(begin)
	node.visibility_range_end = scaled(end)


static func set_range_scale(k: float) -> void:
	range_scale = clampf(k, 0.05, 1.0)
	var keep: Array = []
	for r in _reg:
		if not is_instance_valid(r[0]):
			continue
		var n: GeometryInstance3D = r[0]
		keep.append(r)
		n.visibility_range_begin = scaled(float(r[1]))
		n.visibility_range_end = scaled(float(r[2]))
	_reg = keep


static func tri_count(mesh: Mesh) -> int:
	var id := mesh.get_instance_id()
	if _tri_cache.has(id):
		return _tri_cache[id]
	var t := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	_tri_cache[id] = t
	return t


## Kevennetty kopio meshistä: ImporterMesh.generate_lods tekee tuonnin kaltaiset LOD-tasot (huomioi sauman normaalit ja UV:t), ja niistä valitaan tavoitesuhteeseen
## (ratio = säilytettävä osuus kolmioista) parhaiten osuva taso; sama kopio kaikille saman meshin käyttäjille.
static func decimated(mesh: Mesh, ratio: float) -> Mesh:
	var key := "%d_%d" % [mesh.get_instance_id(), int(ratio * 100.0)]
	if _cache.has(key):
		return _cache[key]
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s), [], {}, mesh.surface_get_material(s))
	im.generate_lods(25.0, 60.0, [])
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var full := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arrays[Mesh.ARRAY_INDEX] != null else 0
		var best: PackedInt32Array = PackedInt32Array()
		var best_err := INF
		for l in im.get_surface_lod_count(s):
			var li := im.get_surface_lod_indices(s, l)
			var err := absf(float(li.size()) - float(full) * ratio)
			if err < best_err:
				best_err = err
				best = li
		if not best.is_empty() and full > 0 and best.size() < full:
			arrays[Mesh.ARRAY_INDEX] = best
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mesh.surface_get_material(s))
	_cache[key] = out
	return out


## Lisää kaikille juuren raskaille MeshInstance3D-solmuille (ei luurankoa) kaksiportainen etäisyystaso: täysi malli 0..near, kevennetty near..far.
static func apply(root: Node, near: float, far: float, ratio := 0.2, min_tris := 700) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.get_parent() is Skeleton3D or mi.get_parent() == null:
			continue
		if tri_count(mi.mesh) < min_tris:
			register(mi, 0.0, far)
			mi.visibility_range_end_margin = FADE_MARGIN
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			continue
		register(mi, 0.0, near)
		mi.visibility_range_end_margin = FADE_MARGIN
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var lo := MeshInstance3D.new()
		lo.name = str(mi.name) + "_far"
		lo.mesh = decimated(mi.mesh, ratio)
		lo.material_override = mi.material_override
		lo.transform = mi.transform
		lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lo.visibility_range_begin_margin = FADE_MARGIN
		lo.visibility_range_end_margin = FADE_MARGIN
		lo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.get_parent().add_child(lo)
		register(lo, near, far)
		lo.set_meta("lod_far", true)


## Tason valinta kappaleen koon mukaan: pienet kappaleet katoavat nopeasti, rakennukset ja vuori näkyvät kauas.
static func ranges_for(extent: float) -> Vector2:
	if extent >= 8.0:
		return Vector2(80.0, 230.0)
	if extent >= 2.5:
		return Vector2(42.0, 120.0)
	return Vector2(24.0, 70.0)
