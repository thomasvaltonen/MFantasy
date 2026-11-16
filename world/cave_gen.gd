class_name CaveGen
extends RefCounted
## Luolaston generaattori: epäsäännölliset huoneet + mutkaiset käytävät ruudukkona.
## Ei riipu solmuista. Sama seed + asetukset antaa aina saman luolan.

var w := 72
var h := 72
var cell := 1.0
var floor_cells: PackedByteArray  # 1 = lattia
var rooms: Array = []  # {"center": Vector2i, "radius": float}
var edges: Array = []  # [i, j] huoneindeksit
var secrets: Array = []  # {"plug": Vector2i, "pocket": Vector2i, "dir": Vector2i}
var secret_pocket_cells: Array[Vector2i] = []
var wall_dist: PackedInt32Array  # lattialla: etäisyys lähimpään seinään; seinällä: negatiivinen etäisyys lattiaan
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()


func generate(seed_value: int, cfg: Dictionary) -> void:
	w = int(cfg["grid"])
	h = w
	cell = float(cfg.get("cell", 1.0))
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 1.0
	var attempt := 0
	while true:
		_reset()
		_place_rooms(cfg, attempt)
		_connect_rooms(cfg)
		_roughen(float(cfg.get("roughness", 0.35)))
		_ca_smooth(2)
		_smooth()
		_add_pillars(int(cfg.get("pillars_per_room", 3)))
		_keep_start_component()
		if _all_rooms_reachable() or attempt >= 12:
			break
		attempt += 1
	_add_secrets(int(cfg.get("secrets", 0)))
	_compute_distances()


func _reset() -> void:
	floor_cells = PackedByteArray()
	floor_cells.resize(w * h)
	rooms.clear()
	secrets.clear()
	secret_pocket_cells.clear()
	edges.clear()


func idx(x: int, y: int) -> int:
	return y * w + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 2 and y >= 2 and x < w - 2 and y < h - 2


func is_floor(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= w or y >= h:
		return false
	return floor_cells[idx(x, y)] == 1


## Ruudun keskipiste maailmankoordinaateissa (luolan keskipiste on origossa).
func to_world(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5 - w * 0.5) * cell, 0.0, (c.y + 0.5 - h * 0.5) * cell)


func to_cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / cell + w * 0.5)), int(floor(p.z / cell + h * 0.5)))


func room_center_world(i: int) -> Vector3:
	return to_world(rooms[i]["center"])


# --- Huoneet ----------------------------------------------------------------

func _place_rooms(cfg: Dictionary, attempt: int) -> void:
	var n := int(cfg["rooms"])
	var rmin := float(cfg["room_radius_min"])
	var rmax := float(cfg["room_radius_max"])
	var gap := maxf(1.5, float(cfg.get("room_gap", 3.0)) - attempt * 0.3)
	var tries := 0
	while rooms.size() < n and tries < 600:
		tries += 1
		var r := _rng.randf_range(rmin, rmax)
		var margin := int(r) + 3
		if margin * 2 >= w:
			margin = w / 4
		var c := Vector2i(_rng.randi_range(margin, w - margin), _rng.randi_range(margin, h - margin))
		var ok := true
		for other in rooms:
			var d := Vector2(c - other["center"]).length()
			if d < r + float(other["radius"]) + gap:
				ok = false
				break
		if ok:
			rooms.append({"center": c, "radius": r})
			_carve_blob(c, r, rooms.size())


func _carve_blob(c: Vector2i, r: float, salt: int) -> void:
	var rr := int(r * 1.5) + 2
	for y in range(c.y - rr, c.y + rr + 1):
		for x in range(c.x - rr, c.x + rr + 1):
			if not in_bounds(x, y):
				continue
			var dx := float(x - c.x)
			var dy := float(y - c.y)
			var ang := atan2(dy, dx)
			# Reunan epäsäännöllisyys kulman funktiona + paikallinen kohina
			var shape := _noise.get_noise_2d(cos(ang) * 1.3 + salt * 17.0, sin(ang) * 1.3)
			var local := _noise.get_noise_2d(x * 0.35, y * 0.35 + salt * 31.0)
			var reff := r * (1.0 + 0.4 * shape) + 1.0 * local
			if sqrt(dx * dx + dy * dy) < reff:
				floor_cells[idx(x, y)] = 1


# --- Käytävät ---------------------------------------------------------------

func _connect_rooms(cfg: Dictionary) -> void:
	var n := rooms.size()
	if n < 2:
		return
	# Prim: lähimmät yhteydet
	var connected := [0]
	while connected.size() < n:
		var best_d := INF
		var best := Vector2i(-1, -1)
		for a in connected:
			for b in range(n):
				if b in connected:
					continue
				var d := Vector2(rooms[a]["center"] - rooms[b]["center"]).length()
				if d < best_d:
					best_d = d
					best = Vector2i(a, b)
		connected.append(best.y)
		edges.append([best.x, best.y])
	# Yksi lisäsilmukka, jos mahdollista
	var best_d2 := INF
	var extra := Vector2i(-1, -1)
	for a in range(n):
		for b in range(a + 1, n):
			if [a, b] in edges or [b, a] in edges:
				continue
			var d := Vector2(rooms[a]["center"] - rooms[b]["center"]).length()
			if d < best_d2:
				best_d2 = d
				extra = Vector2i(a, b)
	if extra.x >= 0:
		edges.append([extra.x, extra.y])
	var width := float(cfg["corridor_width"])
	for k in edges.size():
		_carve_corridor(rooms[edges[k][0]]["center"], rooms[edges[k][1]]["center"], width, k)


func _carve_corridor(a: Vector2i, b: Vector2i, width: float, salt: int) -> void:
	var va := Vector2(a)
	var vb := Vector2(b)
	var len := va.distance_to(vb)
	var dir := (vb - va).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var steps := int(len * 2.0)
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var wiggle := _noise.get_noise_2d(t * len * 0.22, salt * 53.0 + 7.0) * 2.2 * sin(PI * t)
		var p := va + dir * (len * t) + perp * wiggle
		var rad := width * 0.5 + _noise.get_noise_2d(t * len * 0.5, salt * 11.0) * 0.3
		_carve_disc(p, rad)


func _carve_disc(p: Vector2, r: float) -> void:
	var ri := int(ceil(r))
	for y in range(int(p.y) - ri, int(p.y) + ri + 1):
		for x in range(int(p.x) - ri, int(p.x) + ri + 1):
			if in_bounds(x, y) and Vector2(x + 0.5, y + 0.5).distance_to(p) <= r:
				floor_cells[idx(x, y)] = 1


# --- Siistiminen ------------------------------------------------------------

func _neighbors8(x: int, y: int) -> int:
	var n := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dy != 0) and is_floor(x + dx, y + dy):
				n += 1
	return n


func _smooth() -> void:
	for _pass in 2:
		var next := floor_cells.duplicate()
		for y in range(2, h - 2):
			for x in range(2, w - 2):
				var n := _neighbors8(x, y)
				if floor_cells[idx(x, y)] == 0 and n >= 6:
					next[idx(x, y)] = 1
				elif floor_cells[idx(x, y)] == 1 and n <= 2:
					next[idx(x, y)] = 0
		floor_cells = next


func _keep_start_component() -> void:
	if rooms.is_empty():
		return
	var start: Vector2i = rooms[0]["center"]
	if not is_floor(start.x, start.y):
		return
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = [start]
	seen[idx(start.x, start.y)] = 1
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = c.x + d.x
			var ny: int = c.y + d.y
			if is_floor(nx, ny) and seen[idx(nx, ny)] == 0:
				seen[idx(nx, ny)] = 1
				stack.append(Vector2i(nx, ny))
	for i in w * h:
		if floor_cells[i] == 1 and seen[i] == 0:
			floor_cells[i] = 0


func _all_rooms_reachable() -> bool:
	for r in rooms:
		var c: Vector2i = r["center"]
		if not is_floor(c.x, c.y):
			return false
	return rooms.size() >= 2


# --- Etäisyyskenttä ---------------------------------------------------------

func _compute_distances() -> void:
	wall_dist = PackedInt32Array()
	wall_dist.resize(w * h)
	var queue: Array[Vector2i] = []
	for y in h:
		for x in w:
			var f := floor_cells[idx(x, y)] == 1
			var edge := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if is_floor(x + d.x, y + d.y) != f:
					edge = true
			if edge:
				wall_dist[idx(x, y)] = 1 if f else -1
				queue.append(Vector2i(x, y))
			else:
				wall_dist[idx(x, y)] = 0
	# Leveys ensin -haku erikseen lattialle ja seinälle
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		var v := wall_dist[idx(c.x, c.y)]
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = c.x + d.x
			var ny: int = c.y + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni := idx(nx, ny)
			if wall_dist[ni] != 0:
				continue
			var same_side := is_floor(nx, ny) == is_floor(c.x, c.y)
			if same_side:
				wall_dist[ni] = v + 1 if v > 0 else v - 1
				queue.append(Vector2i(nx, ny))


func dist_to_wall(x: int, y: int) -> int:
	if not is_floor(x, y):
		return 0
	return wall_dist[idx(x, y)]


## Seinäruutu, joka on korkeintaan `layers` ruudun päässä lattiasta.
func is_near_wall_cell(x: int, y: int, layers: int) -> bool:
	if is_floor(x, y):
		return false
	var v := wall_dist[idx(x, y)] if x >= 0 and y >= 0 and x < w and y < h else 0
	return v < 0 and -v <= layers


func floor_count() -> int:
	var n := 0
	for i in w * h:
		n += floor_cells[i]
	return n


# --- Luolamainen karhennus --------------------------------------------------

## Satunnaistaa reunaruutuja (lattia <-> seinä), jotta ääriviivat eivät seuraa ruudukkoa suorina pätkinä.
func _roughen(prob: float) -> void:
	var flips: Array[int] = []
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var f := floor_cells[idx(x, y)] == 1
			var edge := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if is_floor(x + d.x, y + d.y) != f:
					edge = true
					break
			if edge and _rng.randf() < prob:
				flips.append(idx(x, y))
	for i in flips:
		floor_cells[i] = 1 - floor_cells[i]


## Soluautomaatti: lattia säilyy, jos tarpeeksi lattiaa ympärillä; muuten seinä. Antaa pyöreitä alkoveja ja ulokkeita.
func _ca_smooth(passes: int) -> void:
	for _p in passes:
		var next := floor_cells.duplicate()
		for y in range(3, h - 3):
			for x in range(3, w - 3):
				var n := _neighbors8(x, y)
				if n >= 5:
					next[idx(x, y)] = 1
				elif n <= 3:
					next[idx(x, y)] = 0
		floor_cells = next


## Yhden ruudun kalliopylväät huoneiden sisälle (laattasetissä on niille oma laatta).
## Pylväs ei saa katkaista kulkua: vain ruudut, joiden kaikki 8 naapuria ovat lattiaa, kaukana huoneen keskustasta.
func _add_pillars(per_room: int) -> void:
	for i in rooms.size():
		var c: Vector2i = rooms[i]["center"]
		var r: float = rooms[i]["radius"]
		var count := 1 if i == 0 else per_room
		var placed := 0
		for _try in 80:
			if placed >= count:
				break
			var a := _rng.randf() * TAU
			var d := r * _rng.randf_range(0.35, 0.85)
			var p := c + Vector2i(int(cos(a) * d), int(sin(a) * d))
			if Vector2(p - c).length() < 2.2:
				continue
			if _neighbors8(p.x, p.y) < 8 or not is_floor(p.x, p.y):
				continue
			# ei viereen toista pylvästä
			var near_pillar := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if (dx != 0 or dy != 0) and not is_floor(p.x + dx, p.y + dy) and _is_inner_hole(p.x + dx, p.y + dy):
						near_pillar = true
			if near_pillar:
				continue
			floor_cells[idx(p.x, p.y)] = 0
			placed += 1


## Seinäruutu, jonka kaikki 8 naapuria ovat lattiaa (eristetty pylväs).
func _is_inner_hole(x: int, y: int) -> bool:
	return _neighbors8(x, y) == 8


# --- Pomoareena -------------------------------------------------------------

## Käsin muotoiltu areena: iso pyöreä sali ja lyhyt sisäänkäyntikäytävä. rooms[0] = aloitus, rooms[1] = areena.
func generate_arena(seed_value: int, cfg: Dictionary) -> void:
	w = int(cfg["grid"])
	h = w
	cell = float(cfg.get("cell", 1.0))
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 1.0
	_reset()
	var radius := float(cfg.get("arena_radius", 7.0))
	var arena := Vector2i(w / 2, h / 2 - 3)
	var start := Vector2i(w / 2, int(arena.y + radius + 7))
	start.y = mini(start.y, h - 5)
	rooms.append({"center": start, "radius": 2.4})
	rooms.append({"center": arena, "radius": radius})
	_carve_blob(start, 2.4, 1)
	_carve_blob(arena, radius, 2)
	edges.append([0, 1])
	_carve_corridor(start, arena, float(cfg["corridor_width"]), 1)
	_ca_smooth(1)
	_smooth()
	# pylväät areenan sisälle (suojaa), ei aloitukseen
	var saved: Array = rooms.duplicate()
	rooms = [rooms[1]]
	_add_pillars(4)
	rooms = saved
	_keep_start_component()
	_compute_distances()


# --- Salahuoneet ------------------------------------------------------------

## Eristetty 3x3-tasku, jonka erottaa muusta luolasta yksi seinäruutu (plug). Tasku ei ole yhteydessä mihinkään.
func _add_secrets(count: int) -> void:
	if count <= 0:
		return
	var tries := 0
	while secrets.size() < count and tries < 6000:
		tries += 1
		var fx := _rng.randi_range(4, w - 5)
		var fy := _rng.randi_range(4, h - 5)
		if not is_floor(fx, fy):
			continue
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][_rng.randi() % 4]
		var plug := Vector2i(fx, fy) + d
		var pocket := Vector2i(fx, fy) + d * 3  # tasku 3x3: keskipiste 3 ruudun päässä lattiasta
		if is_floor(plug.x, plug.y):
			continue
		if not in_bounds(pocket.x - 2, pocket.y - 2) or not in_bounds(pocket.x + 2, pocket.y + 2):
			continue
		# koko ympäristö (7x7 taskun ympärillä, plug-ruutu mukaan) on seinää; plugin sivuruudut seinää
		var clear := true
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var c := pocket + Vector2i(dx, dy)
				# lattian puoleinen reuna (plugin vieressä oleva lattiaruutu) saa olla lattiaa
				if is_floor(c.x, c.y) and c != Vector2i(fx, fy):
					clear = false
		var side := Vector2i(d.y, d.x)  # kohtisuora suunta
		if is_floor(plug.x + side.x, plug.y + side.y) or is_floor(plug.x - side.x, plug.y - side.y):
			clear = false
		# plugin takana oleva ruutu (tasku-ruudun ja plugin välissä) pitää olla seinää (ei lattiaa)
		if not clear:
			continue
		# varmista ettei muita salahuoneita ole lähellä
		var close := false
		for s in secrets:
			if Vector2(s["pocket"] - pocket).length() < 8.0:
				close = true
		if close:
			continue
		var carved: Array[Vector2i] = []
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var c2 := pocket + Vector2i(dx, dy)
				floor_cells[idx(c2.x, c2.y)] = 1
				carved.append(c2)
		# yhdistä tasku pluginiin: ruutu plug+d (taskun reunan ja pluginin välissä) kuuluu taskuun
		var bridge := plug + d
		if not is_floor(bridge.x, bridge.y):
			floor_cells[idx(bridge.x, bridge.y)] = 1
			carved.append(bridge)
		secret_pocket_cells.append_array(carved)
		secrets.append({"plug": plug, "pocket": pocket, "dir": d})


## Avaa salaseinän: plug-ruudusta tulee lattiaa.
func open_secret(i: int) -> void:
	var p: Vector2i = secrets[i]["plug"]
	floor_cells[idx(p.x, p.y)] = 1
	_compute_distances()
