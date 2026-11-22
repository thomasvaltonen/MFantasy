class_name CaveWorld
extends Node3D
## Rakentaa SDF-luolaston palasina: mesh + törmäysmuoto per pala. Tulos tallennetaan levylle (cache).

const CACHE_VERSION := 51

var sdf: CaveSdf
var sdf_data: Dictionary = {}
var cell := 0.7
var chunk_n := 16
var material: ShaderMaterial
var chunk_count := 0
var tri_count := 0
var build_ms := 0
var from_cache := false


## look: alueen tyylitelty ulkoasu (cave.look). Jos annettu, käytetään tyylitellyä shaderia (docs/style.md); muuten vanha tekstuuri-shader.
static func make_material(outdoor: Dictionary = {}, look: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if not look.is_empty():
		m.shader = load("res://world/cave_stylized.gdshader")
		for k in ["floor", "wall", "ceil", "accent"]:
			if look.has(k):
				var a: Array = look[k]
				m.set_shader_parameter(k + "_col", Color(a[0], a[1], a[2]))
		for k in ["pattern_scale", "contrast", "strata", "crack_amount"]:
			if look.has(k):
				m.set_shader_parameter(k, float(look[k]))
		return m
	m.shader = load("res://world/cave_rock.gdshader")
	if not outdoor.is_empty():
		# ulkoalue: lattia on ruohoa ja alavilla mailla hiekkaa, seinät kalliota
		m.set_shader_parameter("floor_color", load("res://assets/rock/aerial_grass_rock_diff.jpg"))
		m.set_shader_parameter("floor_normal", load("res://assets/rock/aerial_grass_rock_nor_gl.jpg"))
		m.set_shader_parameter("sand_color", load("res://assets/rock/coast_sand_01_diff.jpg"))
		m.set_shader_parameter("sand_normal", load("res://assets/rock/coast_sand_01_nor_gl.jpg"))
		m.set_shader_parameter("sand_y", float(outdoor.get("sand_y", -1000.0)))
		m.set_shader_parameter("tex_scale", 0.14)
		m.set_shader_parameter("wall_color", load("res://assets/rock/Rock030_color.jpg"))
		m.set_shader_parameter("wall_normal", load("res://assets/rock/Rock030_normal.jpg"))
		m.set_shader_parameter("ceil_color", load("res://assets/rock/dark_rock_02_diff.jpg"))
		m.set_shader_parameter("ceil_normal", load("res://assets/rock/dark_rock_02_nor_gl.jpg"))
		return m
	m.set_shader_parameter("floor_color", load("res://assets/rock/Gravel021_color.jpg"))
	m.set_shader_parameter("floor_normal", load("res://assets/rock/Gravel021_normal.jpg"))
	m.set_shader_parameter("wall_color", load("res://assets/rock/Rock030_color.jpg"))
	m.set_shader_parameter("wall_normal", load("res://assets/rock/Rock030_normal.jpg"))
	m.set_shader_parameter("ceil_color", load("res://assets/rock/dark_rock_02_diff.jpg"))
	m.set_shader_parameter("ceil_normal", load("res://assets/rock/dark_rock_02_nor_gl.jpg"))
	return m


## Palauttaa true, jos rakennettiin onnistuneesti.
func build(data: Dictionary, cache_name: String = "") -> void:
	var t0 := Time.get_ticks_msec()
	sdf = CaveSdf.new(data)
	sdf_data = data
	cell = float(data.get("cell", 0.7))
	chunk_n = int(data.get("chunk", 16))
	material = make_material(data.get("outdoor", {}), data.get("look", {}))
	var chunks: Array = []
	var voids: Array = []
	var path := ""
	var lock: Mutex = null
	if cache_name != "":
		path = cache_path(data, cache_name)
		lock = _lock_for(path)   # sama luola ei synny kahteen kertaan eikä tiedostoa lueta kesken kirjoituksen (taustalämmitys)
		lock.lock()
		var cached := _load_cache(path)
		chunks = cached.get("chunks", [])
		voids = cached.get("voids", [])
		from_cache = not chunks.is_empty()
	if chunks.is_empty():
		var gen := generate()
		chunks = gen["chunks"]
		voids = gen["voids"]
		if path != "":
			_save_cache(path, gen)
	sdf.voids = voids   # poistetut irralliset palat eivät näy kentässä (sijoittelu, kristallit)
	if lock != null:
		lock.unlock()
	for c in chunks:
		_add_chunk(c)
	build_ms = Time.get_ticks_msec() - t0


## Koko luolan kenttä lasketaan `CaveGen`issä (ei solmuja, taustasäiekelpoinen). `_cull` on jätetty vanhojen kutsujen vuoksi.
## Aarrehuoneiden laatikot: huoneen oma pinta on tarkoituksella erillinen verkon osa, eikä sitä poisteta.
static func _keep_boxes(data: Dictionary) -> Array:
	var out: Array = []
	for r in data.get("rooms", []):
		out.append({"center": CaveSdf._v(r["center"]), "half": CaveSdf._v(r["half"])})
	return out


func generate_chunks(_cull := true) -> Array:
	return generate()["chunks"]


## Luolan palat ja poistettujen irrallisten kallionpalojen laatikot ({chunks, voids}); leijuvat kivet pois verkosta (F8 22.11.).
func generate() -> Dictionary:
	return CaveIslands.strip(CaveGen.generate(sdf, cell, chunk_n), _keep_boxes(sdf_data), sdf.bounds_min, sdf.bounds_max)


func _add_chunk(c: Dictionary) -> void:
	if (c["i"] as PackedInt32Array).is_empty():
		return   # pala, jonka kaikki kolmiot olivat irrallisia paloja (CaveIslands.strip)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = c["v"]
	arrays[Mesh.ARRAY_NORMAL] = c["n"]
	arrays[Mesh.ARRAY_INDEX] = c["i"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	add_child(mi)
	var faces := PackedVector3Array()
	var idx: PackedInt32Array = c["i"]
	var verts: PackedVector3Array = c["v"]
	faces.resize(idx.size())
	for i in idx.size():
		faces[i] = verts[idx[i]]
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)
	chunk_count += 1
	tri_count += idx.size() / 3


## Juurisyy aiempaan jumiin: tiedosto näkyi (is_cached) heti kun kirjoitus alkoi, ja pääsäie luki vajaan tiedoston (taustalämmityksen kirjoittaessa)
## ja jäi jumiin tai sai rikkinäisen luolan. Nyt kirjoitetaan väliaikaiseen tiedostoon ja nimetään valmis tiedosto atomisesti.
static func _save_cache(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := "%s.%d.tmp" % [path, Time.get_ticks_usec()]
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_var(data)
	f.close()
	DirAccess.rename_absolute(tmp, path)


static var _locks: Dictionary = {}
static var _locks_guard := Mutex.new()


static func _lock_for(path: String) -> Mutex:
	_locks_guard.lock()
	if not _locks.has(path):
		_locks[path] = Mutex.new()
	var m: Mutex = _locks[path]
	_locks_guard.unlock()
	return m


func _load_cache(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var v: Variant = f.get_var()
	if v is Dictionary and (v as Dictionary).has("chunks"):
		return v
	DirAccess.remove_absolute(path)   # rikkinäinen välimuisti poistetaan ja luola generoidaan uudelleen
	return {}


static func cache_path(data: Dictionary, cache_name: String) -> String:
	return "user://caves/%s_%d.bin" % [cache_name, hash(JSON.stringify(data)) ^ CACHE_VERSION]


static func is_cached(data: Dictionary, cache_name: String) -> bool:
	return FileAccess.file_exists(cache_path(data, cache_name))


## Generoi ja tallentaa luolan cacheen ilman kohtauspuuta (sopii taustasäikeeseen).
static func warm(data: Dictionary, cache_name: String) -> void:
	var path := cache_path(data, cache_name)
	var lock := _lock_for(path)
	lock.lock()
	if is_cached(data, cache_name):
		lock.unlock()
		return
	var wsdf := CaveSdf.new(data)
	var gen := CaveIslands.strip(CaveGen.generate(wsdf, float(data.get("cell", 0.7)), int(data.get("chunk", 16))), _keep_boxes(data), wsdf.bounds_min, wsdf.bounds_max)   # ei Node-oliota: sopii taustasäikeeseen; irralliset palat pois kuten generate()
	_save_cache(path, gen)
	lock.unlock()
