class_name CaveWorld
extends Node3D
## Rakentaa SDF-luolaston palasina: mesh + törmäysmuoto per pala. Tulos tallennetaan levylle (cache).

const CACHE_VERSION := 43

var sdf: CaveSdf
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
	cell = float(data.get("cell", 0.7))
	chunk_n = int(data.get("chunk", 16))
	material = make_material(data.get("outdoor", {}), data.get("look", {}))
	var chunks: Array = []
	var path := ""
	var lock: Mutex = null
	if cache_name != "":
		path = cache_path(data, cache_name)
		lock = _lock_for(path)   # sama luola ei synny kahteen kertaan eikä tiedostoa lueta kesken kirjoituksen (taustalämmitys)
		lock.lock()
		chunks = _load_cache(path)
		from_cache = not chunks.is_empty()
	if chunks.is_empty():
		chunks = generate_chunks()
		if path != "":
			_save_cache(path, chunks)
	if lock != null:
		lock.unlock()
	for c in chunks:
		_add_chunk(c)
	build_ms = Time.get_ticks_msec() - t0


## Koko luolan kenttä lasketaan kerran yhteiseen ruudukkoon (rinnakkain kerroksittain), pehmennetään kerralla ja leikataan paloiksi, jotka verkotetaan rinnakkain.
## Palakohtainen näytteenotto laski reunakerrokset uudelleen joka palalle. `cull` on jätetty vanhojen kutsujen vuoksi (tyhjät palat karsiutuvat itsestään).
const PADG := 5   # näytekerroksia yli palojen reunan (pehmennys kolmella akselilla ja siivous)


func generate_chunks(_cull := true) -> Array:
	var out: Array = []
	var span := cell * chunk_n
	var bmin := sdf.bounds_min
	var bmax := sdf.bounds_max
	var nx := int(ceil((bmax.x - bmin.x) / span))
	var ny := int(ceil((bmax.y - bmin.y) / span))
	var nz := int(ceil((bmax.z - bmin.z) / span))
	var gx := nx * chunk_n + 2 + 2 * PADG
	var gy := ny * chunk_n + 2 + 2 * PADG
	var gz := nz * chunk_n + 2 + 2 * PADG
	var tp := Time.get_ticks_msec()
	var sampler := Callable(sdf, "air")
	var c_cell := cell
	# Näytteet lohkoittain (BLK^3): jos lohkon keskipisteen etäisyys pintaan on selvästi lohkon kokoa suurempi, koko lohko täytetään sillä (vain merkki ratkaisee);
	# vain pinnan lähellä lasketaan jokainen näyte. Tämä leikkaa laskennan murto-osaan.
	const BLK := 4
	var nzb := int(ceil(float(gz) / float(BLK)))
	var slabs: Array = []
	slabs.resize(nzb)
	var noise_amp := sdf.noise_amp()
	var reach := BLK * c_cell * 0.87 * 1.25 + noise_amp + c_cell * 2.0
	var t1 := WorkerThreadPool.add_group_task(func(bz: int) -> void:
		var z0 := bz * BLK
		var nzl := mini(BLK, gz - z0)
		var blk := PackedFloat32Array()
		blk.resize(gx * gy * nzl)
		for by in range(0, gy, BLK):
			for bx in range(0, gx, BLK):
				var ctr := bmin + Vector3(bx + BLK * 0.5 - PADG - 1, by + BLK * 0.5 - PADG - 1, z0 + nzl * 0.5 - PADG - 1) * c_cell
				var bd := sdf.base(ctr)
				var far := absf(bd) > reach
				for zz in nzl:
					for yy in mini(BLK, gy - by):
						for xx in mini(BLK, gx - bx):
							var v: float
							if far:
								v = bd
							else:
								v = sampler.call(bmin + Vector3(bx + xx - PADG - 1, by + yy - PADG - 1, z0 + zz - PADG - 1) * c_cell)
							blk[(bx + xx) + gx * ((by + yy) + gy * zz)] = v
		slabs[bz] = blk, nzb, -1, true, "cave samples")
	WorkerThreadPool.wait_for_group_task_completion(t1)
	var raw := PackedFloat32Array()
	for sl in slabs:
		raw.append_array(sl)
	slabs.clear()
	var t_sample := Time.get_ticks_msec() - tp
	var field := SurfaceNets.smooth_field(raw, gx, gy, gz)
	var t_smooth := Time.get_ticks_msec() - tp - t_sample
	raw = PackedFloat32Array()
	var c_n := chunk_n
	var total := nx * ny * nz
	var results: Array = []
	results.resize(total)
	var t2 := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var cx := i % nx
		var cy := (i / nx) % ny
		var cz := i / (nx * ny)
		var P := c_n + 2
		var local := PackedFloat32Array()
		local.resize(P * P * P)
		for z in P:
			for y in P:
				var src := (cx * c_n + PADG) + gx * ((cy * c_n + y + PADG) + gy * (cz * c_n + z + PADG))
				var dst := P * (y + P * z)
				for x in P:
					local[dst + x] = field[src + x]
		results[i] = SurfaceNets.mesh_field(local, bmin + Vector3(cx, cy, cz) * span, c_cell, c_n), total, -1, true, "cave chunks")
	WorkerThreadPool.wait_for_group_task_completion(t2)
	if OS.get_environment("CAVE_PROFILE") != "":
		print("luola: näytteet %d ms, pehmennys %d ms, verkotus %d ms (%d x %d x %d näytettä)" % [t_sample, t_smooth, Time.get_ticks_msec() - tp - t_sample - t_smooth, gx, gy, gz])
	for i in total:
		var r: Dictionary = results[i]
		if not r.is_empty():
			r["key"] = Vector3i(i % nx, (i / nx) % ny, i / (nx * ny))
			out.append(r)
	return out


func _add_chunk(c: Dictionary) -> void:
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
func _save_cache(path: String, chunks: Array) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := "%s.%d.tmp" % [path, Time.get_ticks_usec()]
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_var(chunks)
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


func _load_cache(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return []
	var v: Variant = f.get_var()
	if v is Array:
		return v
	DirAccess.remove_absolute(path)   # rikkinäinen välimuisti poistetaan ja luola generoidaan uudelleen
	return []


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
	var w := CaveWorld.new()
	w.sdf = CaveSdf.new(data)
	w.cell = float(data.get("cell", 0.7))
	w.chunk_n = int(data.get("chunk", 16))
	var chunks := w.generate_chunks()
	w._save_cache(path, chunks)
	w.free()
	lock.unlock()
