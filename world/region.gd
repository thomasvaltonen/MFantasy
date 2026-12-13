class_name Region
extends Node3D
## Yksi ladattu alue: SDF-luola, valot, viholliset, esineet, arkut, vartija ja siirtymät.
## Alueen pysyvä tila elää WorldStatessa; tämä solmu rakennetaan siitä ja vapautetaan, kun pelaaja siirtyy muualle.

signal transition_requested(t: Transition)
signal core_ready      ## luola, ympäristö ja maailman sisältö (data) valmiit: introa voi alkaa kuvata
signal build_finished  ## kaikki solmut, viholliset ja navigointi valmiit

## Testit asettavat tämän (>= 0): asukkaiden syntypaikat ovat silloin deterministiset (muuten kellonaikaan sidottu satunnaisuus).
static var spawn_seed_override := -1

var id := ""
var def: Dictionary
var cave: CaveWorld
var lava: LavaField   ## the lava of this region (magma rooms), null when it has none
var env: Environment
var decor_only := false      # aloitusnäyttö/intro: ei vihollisia, esineitä eikä siirtymiä
var ambient_floor := 0.0     # pieni taustavalo (aloitusnäyttö)
var allow_moon := true
## Kuvakohtainen rakennus: kun päällä, `build` luovuttaa vuoron kuville (`_slice`), jotta pääsäie ei jäädy intron aikana. Pois päältä `build` on synkroninen kuten ennen
## (await ei keskeytä, jos `_slice` ei odota), joten testit ja siirtymät toimivat ennallaan.
var async_build := false
var _slice_ms := 0
var player: Player
var _hour_t := 0.0
var _nest_nodes: Dictionary = {}  # nest_id -> Nest
var _live: Dictionary = {}        # nest_id -> Array[Enemy] (asukkaat)
var arrival: Dictionary = {}   # siirtymän id -> saapumispiste (Vector3)


## Antaa vuoron kuvalle, kun edellisestä vuorosta on kulunut yli 5 ms (vain kuvakohtaisessa rakennuksessa).
func _slice(label := "") -> void:
	if not async_build:
		return
	var gap := Time.get_ticks_msec() - _slice_ms
	if gap > 40 and OS.get_environment("SLICE_LOG") != "":
		print("SLICE ", gap, " ms ennen kohtaa: ", label)
	if gap < 5:
		return
	await get_tree().process_frame
	_slice_ms = Time.get_ticks_msec()


func build(region_id: String, p_decor_only: bool = false) -> void:
	_slice_ms = Time.get_ticks_msec()
	id = region_id
	decor_only = p_decor_only
	if not p_decor_only:
		add_to_group("regions")   # uudelleenasutus: World kutsuu arrive_wanderers tunnin vaihtuessa
	def = DataDB.region_def(id)
	_make_nav_maps()
	cave = CaveWorld.new()
	add_child(cave)
	cave.build(def["cave"], "region_" + id)
	_environment()
	_lights()
	if def.has("strip"):
		_build_strip()
	_compute_arrivals()
	_spawn_outdoor()
	_build_surface()
	_spawn_space_features()
	RoomFeatures.spawn_all(self)
	DwarfCity.spawn(self)
	TowerWhisper.spawn(self)   # the Mad Tower's madness reaches the player (r5)
	HuntingChances.spawn(self)
	_setup_blends()
	_setup_passage_dark()
	if decor_only:
		return
	var world: WorldState = GameState.world
	_populate_world(world)
	var st := world.region(id)
	Ecosystem.catch_up(world, id)
	st["visited"] = true
	core_ready.emit()
	await _slice("core_ready jälkeen")
	await _spawn_nests(st)
	await _slice("pesät")
	_spawn_traces(st)
	await _slice("jäljet")
	_spawn_room_clues()
	await _slice("huonevihjeet")
	_spawn_room_squeeze()
	await _slice("ahdas rako")
	await _spawn_discoveries(st)
	await _slice("löydöt")
	_spawn_items(st)
	if forest != null:
		_strip_items(st)
		_strip_caches(st)
	if surface != null:
		_surface_caches(st)
	await _slice("esineet")
	_spawn_start_patches(st)
	await _slice("alkusienet")
	await _spawn_treasure_rooms()
	await _slice("aarrehuoneet")
	_spawn_chests(st)
	await _slice("arkut")
	await _spawn_landmarks()
	await _slice("maamerkit")
	_spawn_giants(st)
	await _slice("jättiläiset")
	_spawn_sentinels(st)
	await _slice("vartijat")
	_spawn_tribes(st)
	await _slice("heimot")
	_spawn_room_guards(st)
	_spawn_roamers(st)
	await _slice("kulkijat")
	if forest != null:
		_strip_wanderers()
	await _spawn_wanderers(st)
	_link_groups(true)
	if forest != null:
		_strip_sites()
		_strip_ally()
	await _slice("vaeltajat")
	_spawn_danger_signs(st)
	for nid in _nest_nodes:
		_spawn_nest_find(_nest_nodes[nid])   # viimeisenä: tyhjä kohta valitaan, kun kaikki muu on paikallaan
	await _slice("vaaran merkit")
	_spawn_transitions()
	await _slice("siirtymät")
	await _bake_navigation()
	_spawn_village_guards(st)
	if outdoor != null and not outdoor.guard_posts.is_empty():
		var vw := VillageWatch.new()
		vw.name = "VillageWatch"
		vw.region = self
		add_child(vw)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.rest_visitor_requested.connect(_on_rest_visitor)
	Events.enemy_died.connect(_on_enemy_died)
	build_finished.emit()


func _populate_world(world: WorldState) -> void:
	RegionGen.populate(world, id, def, cave.sdf)


var outdoor: Outdoor
var forest: ForestRoute   ## metsätie (outdoor_life.json patch -> strip): laakson reunasta alkava maastokaista, osa ulkoaluetta
static var open_strip: ForestRoute   ## nykyisen alueen metsätie: sillä ei ole navigointiverkkoa, joten olennot kulkevat siellä suoraan (Enemy._open_ground)


## Metsätie osana ulkoaluetta (docs/plans/world/suunnitelma_metsatie.md): kaista alkaa laakson itäreunan solasta ja kulkee noin 1 km kylään.
## Alun maasto liukuu laakson reunan korkeuteen, ja tien päässä on tasainen aukio kylälle (Outdoor rakentaa kylän sille).
func _build_strip() -> void:
	var f: Dictionary = def["strip"]
	forest = ForestRoute.new()
	forest.name = "ForestRoad"
	forest.half_w = float(f["half_width"])
	forest.trees_per_100m = int(f["trees_per_100m"])
	forest.grass_per_100m = int(f["grass_per_100m"])
	forest.clearings = f.get("clearings", [])
	forest.rooms = f.get("rooms", [])
	forest.stream_all = true   # olennot koko matkalla tarvitsevat lattian, eivät vain pelaajan lähellä
	forest.start_straight = float(f.get("start_straight", 0.0))
	forest.start_blend = float(f.get("start_blend", 0.0))
	forest.road_end = float(f.get("road_end", INF))
	forest.exits = _surface_exits()
	forest.end_flat = {"x": float(f["village_x"]), "r": float(f.get("village_flat", 36.0)), "blend": 12.0}
	var pass_p := Vector2(float(f["pass"][0]), float(f["pass"][1]))
	# luolakentän verkko ulottuu rajan yli kokonaisiin paloihin asti (CaveGen: palan leveys = solu x palan solut): kaista alkaa verkon reunasta
	var span := float(def["cave"].get("cell", 0.7)) * float(def["cave"].get("chunk", 16))
	var mesh_end: float = cave.sdf.bounds_min.x + ceilf((cave.sdf.bounds_max.x - cave.sdf.bounds_min.x) / span) * span
	pass_p.x = maxf(pass_p.x, mesh_end)
	var sx := pass_p.x - 0.5
	var py := cave.sdf.floor_y(sx, pass_p.y, _top(), cave.sdf.bounds_min.y)
	if py == -INF:
		py = cave.sdf.ground_y
	forest.position = Vector3(pass_p.x, py, pass_p.y)
	forest.start_overlap = 2.0 * cave.cell
	forest.ground_material = cave.material
	cave.material.set_shader_parameter("path_join", pass_p)
	cave.material.set_shader_parameter("path_join_length", forest.start_blend)
	cave.material.set_shader_parameter("heightfield_path_w", ForestRoute.PATH_HALF)
	var seam: Array = []
	var zz := -forest.half_w
	while zz <= forest.half_w:
		var y := cave.sdf.floor_y(sx, pass_p.y + zz, _top(), cave.sdf.bounds_min.y)
		if y != -INF:
			seam.append([zz, y - py])
		zz += 2.0
	forest.seam = seam
	add_child(forest)
	forest.build(float(f["length"]), hash(id + "_strip") + (int(GameState.world.world_seed) if GameState.world != null else 0))
	forest.stream_around(forest.position)
	if _surface_data().is_empty():
		forest.add_edges(true)
	if not decor_only:
		open_strip = forest


var surface: OpenSurface   ## the open world around the valley and the road (data/openworld.json)


func _surface_data() -> Dictionary:
	return DataDB.openworld if str(DataDB.openworld.get("region", "")) == id else {}


## Branches that leave the forest road: the strip part of each open world road becomes a side path through the thicket.
func _surface_exits() -> Array:
	var out: Array = []
	for r in _surface_data().get("roads", []):
		var pts: Array = r["points"]
		for i in pts.size() - 1:
			if pts[i] is Dictionary and pts[i + 1] is Dictionary:
				var a: Array = pts[i]["strip"]
				var b: Array = pts[i + 1]["strip"]
				out.append([a[0], a[1], b[0], b[1]])
	return out


func _build_surface() -> void:
	var data := _surface_data()
	if data.is_empty() or forest == null:
		return
	var span := float(def["cave"].get("cell", 0.7)) * float(def["cave"].get("chunk", 16))
	var lo := Vector2(cave.sdf.bounds_min.x, cave.sdf.bounds_min.z)
	var size := Vector2(cave.sdf.bounds_max.x - cave.sdf.bounds_min.x, cave.sdf.bounds_max.z - cave.sdf.bounds_min.z)
	var valley := Rect2(lo, Vector2(ceilf(size.x / span), ceilf(size.y / span)) * span)
	surface = OpenSurface.new()
	surface.name = "OpenSurface"
	add_child(surface)
	var seed_v := hash(id + "_open") + (int(GameState.world.world_seed) if GameState.world != null else 0)
	surface.build(data, seed_v, forest, valley, func(x: float, z: float) -> float:
		return cave.sdf.floor_y(x, z, _top(), cave.sdf.bounds_min.y), cave.material)
	surface.make_container = _make_container
	surface.add_navigation(nav_maps)
	surface.region_id = id
	if env != null:
		env.fog_density = 0.0013   # distant landmarks (city, peaks) stay readable


## Kylän keskipiste tien päässä (maailman koordinaatit).
func strip_village_center() -> Vector2:
	var vx := float(def["strip"]["village_x"])
	var w := forest.road_world(vx, 0.0)
	return Vector2(w.x, w.z)


## Kulkijat tiellä: kaistan koordinaatit (x tien suunnassa, z poikkeama tiestä) maailman koordinaateiksi ja alueen kulkijoiden joukkoon.
func _strip_wanderers() -> void:
	var all: Array = (def.get("wanderers", []) as Array).duplicate()
	for w in def["strip"].get("wanderers", []):
		var spawn: Dictionary = (w as Dictionary).duplicate(true)
		var p := forest.road_world(float(spawn["pos"][0]), float(spawn["pos"][1]))
		spawn["pos"] = [p.x, p.z]
		var route: Array = []
		for r in spawn.get("route", []):
			var q := forest.road_world(float(r[0]), float(r[1]))
			route.append([q.x, q.z])
		spawn["route"] = route
		all.append(spawn)
	def = def.duplicate()
	def["wanderers"] = all


## Kiintopisteet matkan varrella: hylätty leiri, kaatunut kärry ja seisovat kivet.
func _strip_sites() -> void:
	var sites: Dictionary = def["strip"].get("sites", {})
	var pieces := {"camp": [["stone_bench", 0.0, 0.0], ["firewood_stack", 2.2, 1.0], ["wooden_crate", -2.0, 1.4], ["wooden_barrel", -1.4, -2.0]],
		"cart": [["handcart", 0.0, 0.0], ["wooden_crate", 1.8, 0.6], ["clay_pot", 1.2, -1.4]],
		"stones": [["stone_well", 0.0, 0.0], ["stone_bench", 3.0, 0.0]],
		"wreck": [["handcart", 0.0, 0.0], ["wooden_crate", 2.4, -0.8], ["wooden_barrel", -1.8, 1.6]],
		"bones": [["clay_pot", 0.0, 0.0], ["wooden_fence", 1.6, 1.2]],
		"hideout": [["firewood_stack", 0.0, 0.0], ["wooden_crate", 2.6, 1.2], ["wooden_crate", 3.4, -0.6], ["wooden_barrel", -2.4, 1.8], ["handcart", -4.2, -2.6], ["clay_pot", 1.4, -2.4]],
		"lookout": [["wooden_fence", 0.0, 0.0], ["wooden_crate", 1.2, 0.8]]}
	for kind in sites:
		for at in sites[kind]:
			var base := Vector3.INF   # huoneen kohde: [huone, dx, dz] huoneen keskipisteestä (maailman akseleilla)
			if at[0] is String:
				var rc: Variant = forest.room_world(str(at[0]))
				if rc == null:
					continue
				base = (rc as Vector3) + Vector3(float(at[1]), 0.0, float(at[2]))
			for pc in pieces.get(kind, []):
				var n := outdoor._meshy_piece(str(pc[0]))
				var w: Vector3
				if base != Vector3.INF:
					w = floor_at(base.x + float(pc[1]), base.z + float(pc[2]))
				else:
					w = forest.road_world(float(at[0]) + float(pc[1]), float(at[1]) + float(pc[2]))
				n.position = w
				n.rotation.y = float(pc[1]) * 1.7
				add_child(n)


func _strip_ally() -> void:
	var ally: Dictionary = def["strip"].get("ally", {})
	if ally.is_empty():
		return
	var archer := AllyArcher.new()
	archer.cfg = ally
	archer.position = forest.road_world(float(ally["x"]), float(ally["z_off"]))
	add_child(archer)


## Syötävää matkan varrelle: lisätään alueen tilaan kerran (syödyt eivät palaa); myöhemmillä käynneillä ne tulevat alueen tavallisten esineiden mukana.
func _strip_items(st: Dictionary) -> void:
	var changes: Dictionary = st.get("changes", {})
	st["changes"] = changes
	if changes.has("strip_items"):
		return
	changes["strip_items"] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 5
	var counts: Dictionary = def["strip"].get("items", {})
	for kind in counts:
		for i in int(counts[kind]):
			var x := rng.randf_range(30.0, float(def["strip"]["road_end"]) - 30.0)
			var p := forest.road_world(x, rng.randf_range(4.0, 14.0) * (1.0 if rng.randf() < 0.5 else -1.0))
			Pickup.spawn_persistent(self, id, str(kind), p + Vector3(0, 0.1, 0))


## Metsän kätköt ja arkut (strip.caches): kaistan koordinaateissa (`at` [x, poikkeama] tai `room` + `at` suhteessa huoneen keskipisteeseen),
## lisätään alueen tilaan kerran; korkeus metsän maastosta (SDF ei kata kaistaa). `kind` cache (piilotettu) tai chest (näkyvä arkku).
func _strip_caches(st: Dictionary) -> void:
	var changes: Dictionary = st["changes"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 11
	for c in def["strip"].get("caches", []):
		var key := "strip_cache_" + str(c["id"])
		if changes.has(key):
			continue
		changes[key] = true
		var off: Array = c.get("at", [0.0, 0.0])
		var w: Vector3
		if c.has("room"):
			var rc: Variant = forest.room_world(str(c["room"]))
			if rc == null:
				continue
			w = (rc as Vector3) + Vector3(float(off[0]), 0.0, float(off[1]))
		else:
			w = forest.road_world(float(off[0]), float(off[1]))
		var f := floor_at(w.x, w.z)
		if f.y == -INF:
			continue
		var loot: Array = []
		for _k in int(c.get("equipment", 0)):
			loot.append({"kind": "equip", "id": RegionGen.pick_equipment(rng, int(c.get("tier", int(def.get("equipment_tier", 1)) + 1)))})
		for item_id in c.get("items", {}):
			loot.append({"kind": "item", "id": str(item_id), "count": int(c["items"][item_id])})
		var chest := {"id": GameState.world.new_id(), "pos": [f.x, f.y, f.z], "yaw": float(c.get("yaw", 0.0)), "opened": false,
			"kind": str(c.get("kind", "cache")), "label": str(c.get("label", "Cache")), "contents": loot, "room": ""}
		if c.has("style"):
			chest["style"] = str(c["style"])
		(st["chests"] as Array).append(chest)


## Passage darkness (5.12.2026): each way on that turns out of sight past its mouth darkens toward its far end in the rock shader
## (cave_stylized dark_a/dark_b), so it reads as a passage into the dark, not a lit dead end. Not for a way out with daylight round the bend.
func _setup_passage_dark() -> void:
	if cave == null or cave.material == null:
		return
	var aa: Array = []
	var bb: Array = []
	for t in def.get("transitions", []):
		if not t.has("deep") or str(t.get("light", "")) == "far" or aa.size() >= 4:
			continue
		var dp: Array = t["deep"]
		var cp: Array = t.get("corner", dp)
		var deep := Vector3(float(dp[0]), float(dp[1]), float(dp[2]))
		var corner := Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
		var mouth := Vector3(float(t["pos"][0]), corner.y, float(t["pos"][1]))
		var run := Vector3(deep.x - corner.x, 0.0, deep.z - corner.z).normalized()
		var a := mouth.lerp(corner, 0.45)
		var b := deep + run * 2.0
		aa.append(Vector4(a.x, a.y, a.z, 2.8))
		bb.append(Vector4(b.x, b.y, b.z, 3.6))
	while aa.size() < 4:
		aa.append(Vector4.ZERO)
		bb.append(Vector4.ZERO)
	var n := 0
	for v in aa:
		if (v as Vector4) != Vector4.ZERO:
			n += 1
	cave.material.set_shader_parameter("dark_a", PackedVector4Array(aa))
	cave.material.set_shader_parameter("dark_b", PackedVector4Array(bb))
	cave.material.set_shader_parameter("dark_n", n)


var _blends: Array = []   # rajan tuntuma: {pos: Vector2, radius: float, mood: String}


## Alueiden välinen raja tuntuu siirtymältä: lähellä rajaa kallion värit sekoittuvat naapurialueen geologiaan (shader), naapurin tunnelma
## sekoittuu ääneen (`Sfx.set_edge_mood`) ja tunnelin suulla on naapurin valon sävy. Vain jos molemmilla alueilla on tyylitelty `cave.look`.
func _setup_blends() -> void:
	if not def["cave"].has("look"):
		return
	for t in def.get("transitions", []):
		if not t.has("blend"):
			continue
		var nb: Dictionary = DataDB.region_def(str(t["to"]))
		if not nb["cave"].has("look"):
			continue
		var look: Dictionary = nb["cave"]["look"]
		var p := Vector2(float(t["pos"][0]), float(t["pos"][1]))
		if _blends.is_empty() and cave.material != null:
			cave.material.set_shader_parameter("edge_pos", p)
			cave.material.set_shader_parameter("edge_radius", float(t["blend"]))
			for k in ["floor", "wall", "ceil"]:
				var a: Array = look[k]
				cave.material.set_shader_parameter("edge_" + k, Color(a[0], a[1], a[2]))
		_blends.append({"pos": p, "radius": float(t["blend"]), "mood": Audio.mood_for(str(t["to"]))})
		var lights: Array = nb.get("lights", [])
		if not lights.is_empty():
			var c: Array = (lights[0] as Dictionary)["color"]
			var l := OmniLight3D.new()
			l.light_color = Color(c[0], c[1], c[2])
			l.light_energy = 2.2
			l.omni_range = 16.0
			l.omni_attenuation = 1.4
			l.shadow_enabled = false
			var fp := floor_at(p.x, p.y)
			l.position = Vector3(p.x, (fp.y if fp.y != -INF else 8.0) + 2.0, p.y) + Vector3(float((t["inward"] as Array)[0]), 0, float((t["inward"] as Array)[1])) * 4.0
			l.add_to_group("light_sources")
			add_child(l)


func _update_blends() -> void:
	if _blends.is_empty():
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var best := 0.0
	var mood := ""
	for b in _blends:
		var d := Vector2(player.global_position.x, player.global_position.z).distance_to(b["pos"])
		var a := 1.0 - clampf(d / float(b["radius"]), 0.0, 1.0)
		if a > best:
			best = a
			mood = str(b["mood"])
	Sfx.set_edge_mood(mood, best)


## Tilojen valot (hehku pääpiirteen luona) ja vesialtaat (data: regions -> glows, cave.water).
func _spawn_space_features() -> void:
	for g in def.get("glows", []):
		var l := OmniLight3D.new()
		l.light_color = Color(g["color"][0], g["color"][1], g["color"][2])
		l.light_energy = float(g["energy"])
		l.omni_range = float(g["range"])
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.position = Vector3(g["pos"][0], g["pos"][1], g["pos"][2])
		l.add_to_group("light_sources")
		add_child(l)
	for w in def["cave"].get("water", []):
		var wc := Vector2(float(w["center"][0]), float(w["center"][1]))
		var bc := wc
		if w.has("basin") and def["cave"].has("basins"):
			var bs: Dictionary = (def["cave"]["basins"] as Array)[int(w["basin"])]
			bc = Vector2(float(bs["center"][0]), float(bs["center"][1]))
		# uimaaltaan vesipinta seuraa todellista rantaviivaa (säde suunnittain, kunnes kallio tulee vedenpinnan tasolla)
		var edges := PackedFloat32Array()
		if w.has("basin") and bool(((def["cave"]["basins"] as Array)[int(w["basin"])] as Dictionary).get("swim", false)):
			for i in 40:
				var ea := TAU * float(i) / 40.0
				var er := 1.0
				while er < 24.0 and cave.sdf.air(Vector3(wc.x + cos(ea) * er, float(w["y"]) - 0.05, wc.y + sin(ea) * er)) < 0.0:
					er += 0.25
				edges.append(er + 0.15)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 40
		for i in n:
			var a0 := TAU * float(i) / float(n)
			var a1 := TAU * float(i + 1) / float(n)
			var r0 := edges[i] if not edges.is_empty() else float(w["radius"]) * CaveSdf.basin_wobble(bc, a0)
			var r1 := edges[(i + 1) % n] if not edges.is_empty() else float(w["radius"]) * CaveSdf.basin_wobble(bc, a1)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(cos(a1) * r1, 0, sin(a1) * r1))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(cos(a0) * r0, 0, sin(a0) * r0))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://world/water.gdshader")
		m.material_override = mat
		m.position = Vector3(w["center"][0], w["y"], w["center"][1])
		m.set_meta("water_r", float(w["radius"]) * 0.95)
		if not edges.is_empty():
			m.set_meta("water_edges", edges)
		m.add_to_group("water")
		add_child(m)


## Vesipinnan korkeus pisteessä (uimaaltaan vesi), tai -INF jos piste ei ole veden päällä.
static func water_level_at(tree: SceneTree, p: Vector3) -> float:
	for n in tree.get_nodes_in_group("water"):
		var m := n as Node3D
		if m is OpenWater:
			var level := (m as OpenWater).level_at(p)
			if level > -INF:
				return level
			continue
		if m == null or not m.has_meta("water_r"):
			continue
		var off := Vector2(p.x - m.global_position.x, p.z - m.global_position.z)
		var limit := float(m.get_meta("water_r"))
		if m.has_meta("water_edges"):
			var e: PackedFloat32Array = m.get_meta("water_edges")
			var t := fposmod(off.angle(), TAU) / TAU * float(e.size())
			limit = lerpf(e[int(t) % e.size()], e[(int(t) + 1) % e.size()], t - floorf(t))
		if off.length() < limit:
			return m.global_position.y
	return -INF


## Ulkoalueen kasvillisuus ja kylä (vain alueilla, joilla on `outdoor`-data).
func _spawn_outdoor() -> void:
	if not def.has("outdoor"):
		return
	var avoid: Array = [[Vector2(float(def["spawn"][0]), float(def["spawn"][1])), 7.0]]
	for t in def.get("transitions", []):
		avoid.append([Vector2(float(t["pos"][0]), float(t["pos"][1])), 8.0])
	for lm in def.get("landmarks", []):
		avoid.append([Vector2(float(lm["pos"][0]), float(lm["pos"][1])), 3.0])
	outdoor = Outdoor.new()
	add_child(outdoor)
	var ocfg: Dictionary = (def["outdoor"] as Dictionary).duplicate()
	for k in ["barrier", "roads"]:
		if def.has(k):
			ocfg[k] = def[k]
	if forest != null:   # kylä on metsätien päässä
		outdoor.strip = forest
		var v: Dictionary = (ocfg.get("village", {}) as Dictionary).duplicate()
		var vc := strip_village_center()
		v["center"] = [vc.x, vc.y]
		ocfg["village"] = v
		var vx := float(def["strip"]["village_x"])
		var gf := forest.road_world(vx - 40.0, 0.0)
		ocfg["gate_from"] = [gf.x, gf.z]
		var road: Array = []
		var x := 6.0
		while x < vx - float(v.get("radius", 20.0)) - 4.0:
			var q := forest.road_world(x, 0.0)
			road.append([q.x, q.z])
			x += 20.0
		ocfg["strip_route"] = road
		var camp_w: Variant = forest.room_world("ember_camp")
		if camp_w != null:   # goblinien leiri metsän aukiolla (4.12. käyttäjä), sisäänkäynti kohti tietä
			var rm_x := 0.0
			for rm in forest.rooms:
				if str(rm.get("id", "")) == "ember_camp":
					rm_x = float(rm["x"])
			var face := forest.road_world(rm_x - 12.0, 0.0)
			var sites: Array = []
			for st in ocfg.get("sites", []):
				if str(st["kind"]) != "ember_camp":
					sites.append(st)
			sites.append({"kind": "ember_camp", "pos": [(camp_w as Vector3).x, (camp_w as Vector3).z], "clear": 12, "face": [face.x, face.z]})
			ocfg["sites"] = sites
	outdoor.build(cave.sdf, ocfg, hash(id) + (int(GameState.world.world_seed) if GameState.world != null else 0), env, avoid)


func spawn_point() -> Vector3:
	var sp: Array = def["spawn"]
	var top := float(sp[2]) if sp.size() > 2 else _top()   # kolmas arvo: haun alku (aloitussali kallion alla, ulkoalueen luolansuu)
	var y := cave.sdf.floor_y(float(sp[0]), float(sp[1]), top, cave.sdf.bounds_min.y)
	return Vector3(float(sp[0]), y + 0.1, float(sp[1]))


## Satunnainen syntymäpaikka (kuoleman jälkeen): jonkin tilan tasainen lattia kaukana tavallisesta aloituspaikasta (altaasta); siemen määrää paikan.
func random_spawn(seed_v: int) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7919 + 13
	var sp := Vector2(float(def["spawn"][0]), float(def["spawn"][1]))
	var areas: Array = def["cave"].get("areas", [])
	for _t in 60:
		var a: Dictionary = areas[rng.randi() % areas.size()]
		var c: Array = a["center"]
		var x := float(c[0]) + rng.randf_range(-0.5, 0.5) * float(a["radii"][0])
		var z := float(c[2]) + rng.randf_range(-0.5, 0.5) * float(a["radii"][2])
		if Vector2(x, z).distance_to(sp) < 22.0:
			continue
		var y: float = cave.sdf.floor_y(x, z, float(c[1]) + 2.0, float(c[1]) - 9.0)
		if y == -INF:
			continue
		var level := true
		for o in [Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)]:
			var yo: float = cave.sdf.floor_y(x + o.x, z + o.y, float(c[1]) + 2.0, float(c[1]) - 9.0)
			if yo == -INF or absf(yo - y) > 0.3:
				level = false
		if level:
			return Vector3(x, y + 0.1, z)
	return spawn_point()


func _top() -> float:
	if def.has("outdoor"):   # ulkoalue: vuoren huippu on korkealla (4.12.2026), haku alkaa taivaalta
		return cave.sdf.bounds_max.y - 1.0
	return minf(cave.sdf.bounds_max.y - 1.0, 40.0)


## Lattia pisteessä (x, z) annetun korkeusvihjeen kohdalta (hint alkaa ilmasta ja haku etenee alaspäin): oikea kerros myös monikerroksisissa tiloissa.
func floor_near(x: float, z: float, hint: float) -> Vector3:
	if surface != null and surface.owns_world(x, z):
		return surface.ground(x, z)
	if forest != null and forest.owns_world(x, z):
		return floor_at(x, z)
	return Vector3(x, cave.sdf.floor_y(x, z, minf(hint, _top()), cave.sdf.bounds_min.y), z)


## Lattia todellisesta törmäyspinnasta (ajonaikainen sijoittelu): verkko voi poiketa SDF:stä ohuissa piirteissä (pehmennys pyöristää ohuet kärjet).
## Ilman fysiikkamaailmaa (ei puussa) palataan SDF:ään.
func floor_physical(x: float, z: float, hint: float) -> Vector3:
	var sdf_floor := floor_near(x, z, hint)
	if not is_inside_tree() or sdf_floor.y == -INF:
		return sdf_floor
	# SDF kertoo likimääräisen lattian; todellinen pinta tarkistetaan säteellä sen kohdalta alaspäin (ohut kärki voi puuttua verkosta)
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, sdf_floor.y + 0.8, z), Vector3(x, sdf_floor.y - 4.0, z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return sdf_floor
	return Vector3(x, (hit["position"] as Vector3).y, z)


## Looks for a cave floor near the given elevation while ignoring props and structures.
func cave_collision_floor(x: float, z: float, hint: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, hint, z), Vector3(x, hint - 8.0, z), 1)
	var space := get_world_3d().direct_space_state
	var excluded: Array[RID] = []
	var hit := space.intersect_ray(q)
	while not hit.is_empty():
		var body := hit["collider"] as Node
		if body != null and cave.is_ancestor_of(body):
			return hit["position"]
		excluded.append(hit["rid"])
		q.exclude = excluded
		hit = space.intersect_ray(q)
	return Vector3(x, -INF, z)


## Onko kohdan alla oikea törmäyspinta (ei vain SDF:n arvio): kallion sisään jäänyt tasku poistetaan verkosta (CaveIslands), mutta SDF näkee sen lattiana.
func _solid_under(p: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), p + Vector3(0, -1.2, 0), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func floor_at(x: float, z: float) -> Vector3:
	if surface != null and surface.owns_world(x, z):
		return surface.ground(x, z)
	if forest != null and forest.owns_world(x, z):
		var g: Variant = forest.ground_world(x, z)
		return g if g != null else Vector3(x, -INF, z)
	return Vector3(x, cave.sdf.floor_y(x, z, _top(), cave.sdf.bounds_min.y), z)


## Saapumispiste siirtymälle: sen paikka siirrettynä sisäänpäin.
func _compute_arrivals() -> void:
	var sp: Array = def.get("spawn", [])
	var hint := float(sp[2]) if sp.size() > 2 else INF   # tunnelit kallion alla: haku alkaa aloitussalin korkeudelta, ei vuoren pinnalta
	for t in def.get("transitions", []) + def.get("roads", []):
		var p := floor_at(float(t["pos"][0]), float(t["pos"][1])) if hint == INF or not bool(t.get("tunnel", false)) else floor_near(float(t["pos"][0]), float(t["pos"][1]), hint)
		var inward := Vector3(float(t.get("inward", [0, 1])[0]), 0.0, float(t.get("inward", [0, 1])[1])).normalized()
		var ax := p.x + inward.x * float(t.get("arrive", 5.0))
		var az := p.z + inward.z * float(t.get("arrive", 5.0))
		var a := floor_at(ax, az) if hint == INF or not bool(t.get("tunnel", false)) else floor_near(ax, az, hint)
		arrival[str(t["id"])] = Vector3(a.x, a.y + 0.1, a.z)


# --- Ympäristö ------------------------------------------------------------------------

func _environment() -> void:
	var theme: Dictionary = def["theme"]
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.006, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = ambient_floor
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var fg: Array = theme["fog"]
	env.fog_enabled = true
	env.fog_light_color = Color(fg[0], fg[1], fg[2])
	env.fog_density = 0.006
	env.fog_sky_affect = 0.1
	var gfx: Dictionary = DataDB.balance["world"].get("graphics", {})
	if gfx.get("volumetric_fog", true):
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.02
		env.volumetric_fog_albedo = Color(0.7, 0.75, 0.9)
		env.volumetric_fog_length = 70.0
		env.volumetric_fog_anisotropy = 0.5
	if gfx.get("ssao", true):
		env.ssao_enabled = true
		env.ssao_intensity = 2.0
	if def["cave"].has("look"):
		# tyylitelty valaistus (docs/core/style.md): pehmeä sumu (ulkoalueella ohut päiväsumu, Outdoor), selvät kosketusvarjot
		if not def.has("outdoor"):
			env.fog_density = 0.012
		env.ssao_radius = 1.6
		env.ssao_intensity = 2.8
		env.ssao_power = 1.6
		env.ssao_detail = 0.5
		env.glow_intensity = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	if def.get("moon", false) and allow_moon:
		_moon()


func _moon() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.62, 0.72, 1.0)
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-72, 25, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.04, 0.16)
	sky_mat.sky_horizon_color = Color(0.32, 0.3, 0.42)
	sky_mat.ground_horizon_color = Color(0.1, 0.1, 0.16)
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.04)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky


var _shadow_lights: Array[OmniLight3D] = []


## Kaikki alueen pistevalot (myös myöhemmin lisätyt) häipyvät kameran etäisyyden mukaan (`graphics.light_fade`; ei koskaan kantamaansa lähempänä), joten
## kaukaiset valot eivät maksa mitään. Vain piirto: havaitsemisen valolaskenta ei muutu.
func _enter_tree() -> void:
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is OmniLight3D and is_ancestor_of(n):
		_fade_light.call_deferred(n)   # kantama asetetaan joskus vasta lisäyksen jälkeen


func _fade_light(l: Variant) -> void:
	if not is_instance_valid(l):
		return
	var f: Dictionary = DataDB.balance["world"]["graphics"]["light_fade"]
	var light := l as OmniLight3D
	light.distance_fade_enabled = true
	light.distance_fade_begin = maxf(float(f["begin"]), light.omni_range)
	light.distance_fade_length = float(f["length"])
	light.distance_fade_shadow = float(f["shadow"])


## Suorituskyky: omnivalon varjo piirtää kuusi kuvaa, joten varjot ovat päällä vain pelaajaa lähimmillä valoilla (`graphics.shadow_lights`, enintään 0,9 x valon kantama).
func _update_light_shadows() -> void:
	var p: Node3D = player
	if p == null or not is_instance_valid(p):
		return
	var best: Array = []
	for l in _shadow_lights:
		if is_instance_valid(l):
			best.append([l.global_position.distance_to(p.global_position), l])
	best.sort_custom(func(a, b) -> bool: return float(a[0]) < float(b[0]))
	for i in best.size():
		var l := best[i][1] as OmniLight3D
		l.shadow_enabled = i < int(DataDB.balance["world"]["graphics"]["shadow_lights"]) and float(best[i][0]) < l.omni_range * 0.9


func _lights() -> void:
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	tm.timeout.connect(_update_light_shadows)
	add_child(tm)
	for l in def.get("lights", []):
		var col := Color(l["color"][0], l["color"][1], l["color"][2])
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = float(l["energy"])
		light.omni_range = float(l["range"])
		light.omni_attenuation = 1.4
		light.shadow_enabled = false   # varjot vain pelaajaa lähimmille valoille (_update_light_shadows): kuutiovarjo on kallis
		light.light_volumetric_fog_energy = 1.5
		light.add_to_group("light_sources")
		add_child(light)
		_shadow_lights.append(light)
		var pos := CaveSdf._v(l["pos"])
		if l.get("crystal", false):
			light.position = _crystal(pos, col)
		else:
			light.position = pos


## Kristalliryhmä kiinnitetään lähimpään pintaan ja kasvatetaan pinnan normaalia pitkin. Palauttaa valon paikan.
func _crystal(pos: Vector3, col: Color) -> Vector3:
	var p := pos
	for _i in 8:
		p -= _grad(p) * cave.sdf.air(p)
	var n := -_grad(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.0
	var basis := Basis(Quaternion(Vector3.UP, n))
	var t1 := basis.x
	var t2 := basis.z
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 31.0 + pos.y * 17.0 + pos.z * 7.0))
	for i in 5:
		var h := 1.2 + rng.randf() * 1.6
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.22 + rng.randf() * 0.16
		cm.height = h
		cone.mesh = cm
		cone.material_override = mat
		var off := t1 * rng.randf_range(-0.7, 0.7) + t2 * rng.randf_range(-0.7, 0.7)
		var tilt := Quaternion(t1, rng.randf_range(-0.35, 0.35)) * Quaternion(t2, rng.randf_range(-0.35, 0.35))
		var axis := (tilt * n).normalized()
		cone.basis = Basis(Quaternion(Vector3.UP, axis))
		cone.position = p + off + axis * (h * 0.5 - 0.25)
		add_child(cone)
	return p + n * 1.4


func _grad(p: Vector3) -> Vector3:
	var e := 0.3
	var s := cave.sdf
	var g := Vector3(
		s.air(p + Vector3(e, 0, 0)) - s.air(p - Vector3(e, 0, 0)),
		s.air(p + Vector3(0, e, 0)) - s.air(p - Vector3(0, e, 0)),
		s.air(p + Vector3(0, 0, e)) - s.air(p - Vector3(0, 0, e)))
	return g.normalized() if g.length() > 0.0001 else Vector3.UP


# --- Sisältö --------------------------------------------------------------------------

func _spawn_nests(st: Dictionary) -> void:
	for n in st["nests"]:
		await _slice("pesä " + str(n["id"]))
		var ndef := _nest_def(str(n["id"]))
		var den_kind := str(ndef.get("den", {}).get("kind", ""))
		var node: Nest
		match den_kind:   # jokainen pesämuoto on oma luokkansa (ei yhteistä tilapohjaa); vanhat alustapesät käyttävät Nest-oletusta
			"sprawl":
				node = DenSprawl.new()
			"shaft":
				node = DenShaft.new()
			"fissures":
				node = DenFissures.new()
			"adit":
				node = DenAdit.new()
			"lattice":
				node = DenLattice.new()
			"burrow":
				node = DenBurrow.new()
			"ossuary":
				node = DenOssuary.new()
			"barrow":
				node = DenBarrow.new()
			_:
				node = Nest.new()
		node.nest_id = str(n["id"])
		node.species = str(n["species"])
		node.max_hp = float(DataDB.ecology["nest"]["hp"])
		node.hp = float(n["hp"])
		node.style = den_kind if den_kind != "" else str(ndef.get("style", DataDB.ecology["species"].get(node.species, {}).get("nest_style", "camp")))
		node.den_data = ndef.get("den", {})
		node.org = Organization.tier_of(id, node.nest_id, float(ndef.get("cap", n.get("cap", 6.0))))   # hälytysportaat (data/organization.json)
		node.zones = ndef.get("zones", [])
		node.abandoned = str(n.get("status", "")) == "abandoned"
		node.ground = Callable(self, "floor_near").bind(float(n["pos"][1]) + 3.0)   # oikea kerros korkeusvihjeellä
		node.position = Vector3(n["pos"][0], n["pos"][1] - 0.03, n["pos"][2])
		add_child(node)
		node.destroyed.connect(_on_nest_destroyed)
		_nest_nodes[node.nest_id] = node
		if bool(n.get("resettled", false)):
			node.show_destroyed()   # the old den lies in ruins under the newcomers
			if bool(n["destroyed"]):
				_watch_ruin(n)
			else:
				build_settled_nest(n)
			continue
		if bool(n["destroyed"]):
			node.show_destroyed()
			_watch_ruin(n)
			continue
		if bool(n.get("cleared", false)):
			_collapse_nest(node)   # tyhjäksi jäänyt pesä on poissa ollessa romahtanut
			continue
		_live[node.nest_id] = []
		var count := int(floor(float(n["pop"])))
		for i in count:
			_spawn_resident(n, i)
			await _slice("asukas " + str(n["id"]))
		if bool(n["leader_alive"]) and str(n["leader"]) != "":
			_spawn_leader(n)
		await _slice()


func _nest_def(nid: String) -> Dictionary:
	for nd in def.get("nests", []):
		if str(nd["id"]) == nid:
			return nd
	return {}


## Jäljet pesältä reitin varrella (enemmän pesän lähellä) ja reviirin rajan merkit; sijoitus Placementilla.
func _spawn_traces(st: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "Traces"
	add_child(holder)
	var rng := RandomNumberGenerator.new()
	for n in st["nests"]:
		var nd := _nest_def(str(n["id"]))
		if bool(n["destroyed"]):
			continue
		rng.seed = hash(str(n["id"]))
		for t in nd.get("traces", []):
			var x := float(t["pos"][0])
			var z := float(t["pos"][1])
			var g := floor_near(x, z, float(n["pos"][1]) + 8.0)
			if g.y == -INF or absf(g.y - float(n["pos"][1])) > 9.0:
				continue
			var node: Node3D
			if str(t["kind"]) == "marker":
				node = Node3D.new()
				node.add_child(PropKit.make("pebble", rng, 0.35, "width"))
				var bone := PropKit.make("bone", rng, 0.5, "width")
				bone.position = Vector3(0.3, 0.2, 0.1)
				node.add_child(bone)
				node.set_meta("radius", 0.4)
			else:
				node = PropKit.make("footprint", rng, 0.5)
			node.set_meta("trace_s", float(t["s"]))
			node.set_meta("trace_kind", str(t["kind"]))
			node.set_meta("nest_id", str(n["id"]))
			node.add_to_group("traces")
			node.position = g
			node.rotation.y = rng.randf() * TAU
			holder.add_child(node)
			node.set_meta("grounded", true)
			if not Placement.settle_node(node, Callable(self, "floor_near").bind(g.y + 1.2), 0.3, 0.3):
				node.queue_free()


## Aarrehuoneeseen vihjaavat jäljet (data/rooms.json clues): jalanjälkiä salista huoneen oville päin ja viimeisenä merkki (kivi ja luu), jotta tarkkaavainen pelaaja huomaa reitin.
## Löydöt: osassa tiloista pieni kätkö (world/stash.gd), vähintään `min_gap_m` etäisyydellä toisistaan, ei altaassa.
func _spawn_discoveries(st: Dictionary) -> void:
	if def.has("outdoor"):
		return   # tutkimuspalkinnot ovat luolan tiloissa; ulkoalueella on omat kohteensa
	var sc: Dictionary = DataDB.survival["discoveries"]
	var found: Array = st.get("found", [])
	var areas: Array = def["cave"].get("areas", [])
	var sp := Vector2(float(def["spawn"][0]), float(def["spawn"][1]))
	var placed: Array = []
	var holder := Node3D.new()
	holder.name = "Discoveries"
	add_child(holder)
	for ai in areas.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id + "disc" + str(ai))
		if rng.randf() > float(sc["per_area"]):
			continue
		var a: Dictionary = areas[ai]
		var c: Array = a["center"]
		for _t in 40:
			await _slice("löytöyritys")   # lattian haku on hidasta: intro ei saa pysähtyä
			var x := float(c[0]) + rng.randf_range(-0.6, 0.6) * float(a["radii"][0])
			var z := float(c[2]) + rng.randf_range(-0.6, 0.6) * float(a["radii"][2])
			if Vector2(x, z).distance_to(sp) < 12.0:
				continue
			for nd in def.get("nests", []):   # salin täyttävä pesä (hautakumpu): löytö siirretään pesän reunan taakse, ettei tila menetä löytöään
				var cr := float((nd.get("den", {}) as Dictionary).get("core_r", 0.0))
				var off := Vector2(x - float(nd["pos"][0]), z - float(nd["pos"][2]))
				if cr > 0.0 and off.length() < cr:
					var dir := off.normalized() if off.length() > 0.1 else Vector2.from_angle(rng.randf() * TAU)
					var out := Vector2(float(nd["pos"][0]), float(nd["pos"][2])) + dir * (cr + 1.0 + rng.randf() * 2.0)
					x = out.x
					z = out.y
			var g := floor_near(x, z, float(c[1]) + 2.0)
			if g.y == -INF or not (cave.sdf.air(g + Vector3(0, 1.4, 0)) < 0.0):
				continue
			var too_close := false
			for q in placed:
				if Vector2(x, z).distance_to(q) < float(sc["min_gap_m"]):
					too_close = true
					break
			if not too_close:
				too_close = _too_close_to_cache(Vector2(x, z), def)
			if not too_close:
				for nd in def.get("nests", []):   # pesä, joka täyttää koko salin (hautakumpu), ei jaa lattiaansa löydön kanssa
					var dd: Dictionary = nd.get("den", {})
					if dd.has("core_r") and Vector2(x - float(nd["pos"][0]), z - float(nd["pos"][2])).length() < float(dd["core_r"]):
						too_close = true
						break
					if dd.has("crypt") and Vector2(x - float(dd["crypt"][0]), z - float(dd["crypt"][2])).length() < float(dd.get("crypt_r", 5.0)) + 2.0:
						too_close = true   # pesän alakammio (oma kätkö ja kalusteet) ei jaa lattiaansa löydön kanssa
						break
			if not too_close and GameState.world != null:
				for it in GameState.world.region(id)["items"]:   # ei maassa olevan esineen päälle (proppitarkistus)
					if Vector2(float(it["pos"][0]) - x, float(it["pos"][2]) - z).length() < 1.2:
						too_close = true
						break
			if too_close or Region.water_level_at(get_tree(), g) != -INF or not _flat_spot(g, 1.2, 0.22):
				continue   # löytö vaatii tasaisen lattian: muuten kivet ja säkit leijuvat tai uppoavat
			placed.append(Vector2(x, z))
			var did := "%s_d%d" % [id, ai]
			var done: bool = did in found
			if done and ((st.get("finds", {}) as Dictionary).get(did, []) as Array).is_empty():
				break   # tyhjennetty löytö ei palaa
			var sf := Stash.new()
			sf.small_find = did
			sf.region_id = id
			sf.gear_tier = int(def.get("equipment_tier", 1))
			sf.style = Stash.pick_style("find_styles", hash(did + str(GameState.world.world_seed if GameState.world != null else 0)))
			sf.position = floor_physical(g.x, g.z, g.y + 1.0)
			sf.rotation.y = rng.randf() * TAU
			holder.add_child(sf)
			if done:
				sf.show_opened()
			break


## Pieni löytö ei tule käsin sijoitetun kätkön viereen kaksoislöydöksi.
func _too_close_to_cache(at: Vector2, def: Dictionary) -> bool:
	var sc: Dictionary = DataDB.survival["discoveries"]
	var gap := maxf(float(sc["min_gap_m"]), 4.0)
	for cc in def.get("caches", []):
		var p: Array = cc["pos"]
		if at.distance_to(Vector2(float(p[0]), float(p[1]))) < gap:
			return true
	for g in def.get("giants", []):   # jättiläisen kätkö (sama kohta kuin RegionGen: cache_at tai oletussiirtymä)
		var gp: Array = g.get("cache_at", [float(g["pos"][0]) + 3.5, float(g["pos"][1]) + 2.0])
		if at.distance_to(Vector2(float(gp[0]), float(gp[1]))) < gap:
			return true
	for sn in def.get("sentinels", []):
		if at.distance_to(Vector2(float(sn["hoard_pos"][0]), float(sn["hoard_pos"][1]))) < gap:
			return true
	return false


## Onko pisteen ympärillä tasaista lattiaa: kahdeksan suuntaa kahdella säteellä enintään `max_dy` korkeuseroa, ja yläpuolella ilmaa.
func _flat_spot(g: Vector3, radius: float, max_dy: float) -> bool:
	for k in 8:
		var a := TAU * float(k) / 8.0
		for r in [radius * 0.5, radius]:
			var q := floor_physical(g.x + cos(a) * r, g.z + sin(a) * r, g.y + 1.0)
			if q.y == -INF or absf(q.y - g.y) > max_dy:
				return false
	return true


func _spawn_room_clues() -> void:
	var cl: Dictionary = (DataDB.rooms.get("clues", {}) as Dictionary).get(id, {})
	if cl.is_empty():
		return
	var rooms_info: Array = def.get("sites", {}).get("rooms", [])
	var trs: Array = def.get("treasure_rooms", [])
	var holder := Node3D.new()
	holder.name = "RoomClues"
	add_child(holder)
	var rng := RandomNumberGenerator.new()
	for info in rooms_info:
		var ti := int(info["tr"])
		if ti < 0 or ti >= trs.size():
			continue
		var tr: Dictionary = trs[ti]
		var cfg: Dictionary = cl.get(str(tr["id"]), {})
		if cfg.is_empty():
			continue
		rng.seed = hash(id + str(tr["id"]) + "clue")
		var hall := Vector2(float(info["hall"][0]), float(info["hall"][1]))
		var door_off := {"+x": Vector2(1, 0), "-x": Vector2(-1, 0), "+z": Vector2(0, 1), "-z": Vector2(0, -1)}[str(tr["door"])] as Vector2
		var half := (float(tr["w"]) if door_off.y == 0.0 else float(tr["d"])) * 0.5
		var door := Vector2(float(tr["pos"][0]), float(tr["pos"][2])) + door_off * half
		var to_door := door - hall
		var length := to_door.length()
		var dir := to_door / maxf(length, 0.01)
		var side := Vector2(-dir.y, dir.x)
		var n := int(cfg.get("count", 6))
		var start := float(cfg.get("from", 4.0))
		var stop := length * float(cfg.get("to_frac", 0.85))
		for i in n:
			var d := lerpf(start, stop, float(i) / float(maxi(n - 1, 1)))
			var p := hall + dir * d + side * (0.28 if i % 2 == 0 else -0.28)
			var g := floor_near(p.x, p.y, float(tr["pos"][1]) + 6.0)
			if g.y == -INF:
				continue
			var node: Node3D
			if i == n - 1:
				node = Node3D.new()
				node.add_child(PropKit.make("pebble", rng, 0.35, "width"))
				var bone := PropKit.make("bone", rng, 0.5, "width")
				bone.position = Vector3(0.3, 0.2, 0.1)
				node.add_child(bone)
				node.set_meta("radius", 0.4)
			else:
				node = PropKit.make("footprint", rng, 0.5)
			node.position = g
			node.rotation.y = atan2(dir.x, dir.y) + rng.randf_range(-0.2, 0.2)
			holder.add_child(node)
			node.set_meta("grounded", true)
			node.add_to_group("room_clues")
			if not Placement.settle_node(node, Callable(self, "floor_near").bind(g.y + 1.2), 0.3, 0.3):
				node.queue_free()


## The ground tells how dangerous the neighbour is before it is seen (data/survival.json `danger_signs`): remains in a ring around the home of the giants,
## and in the listed areas also around large creatures that live alone. Bigger neighbours leave wider rings and bigger heaps.
func _spawn_danger_signs(st: Dictionary) -> void:
	var cfg: Dictionary = DataDB.survival["danger_signs"]
	var sources: Array = []
	for g in def.get("giants", []):
		if not str(g["id"]) in (st.get("giants_dead", []) as Array):
			sources.append({"key": id + str(g["id"]), "home": _giant_floor(g), "species": str(g["species"])})
	if id in (cfg["large_areas"] as Array):
		for w in def.get("wanderers", []) + def.get("sentinels", []):
			if str(DataDB.monsters[str(w["species"])].get("size_class", "")) == "large" and not str(w["id"]) in (st.get("wanderers_dead", []) as Array):
				sources.append({"key": id + str(w["id"]), "home": floor_at(float(w["pos"][0]), float(w["pos"][1])), "species": str(w["species"])})
	if sources.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "DangerSigns"
	add_child(holder)
	for src in sources:
		var home: Vector3 = src["home"]
		if home.y == -INF:
			continue
		var m: Dictionary = DataDB.monsters[src["species"]]
		var c: Dictionary = cfg["by_class"][str(m["size_class"])]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(src["key"]) + "signs")
		var placed := 0
		for attempt in int(c["clusters"]) * 8:
			if placed >= int(c["clusters"]):
				break
			var a := TAU * float(attempt) * 0.381966 + rng.randf_range(-0.2, 0.2)   # golden angle: spread around the ring
			var d := float(c["ring_m"]) * rng.randf_range(0.8, 1.2)
			var g := floor_near(home.x + cos(a) * d, home.z + sin(a) * d, home.y + 2.5)
			if g.y == -INF or absf(g.y - home.y) > float(cfg["max_height_diff"]) or not _flat_spot(g, 0.8, 0.25) or Region.water_level_at(get_tree(), g) != -INF:
				continue
			var items: Array = c["items"]
			var parts := 0
			for n in items.size():
				var size := float(items[n][1])
				var off := Vector2.ZERO if n == 0 else Vector2.from_angle(TAU * float(n) / float(items.size())) * float(items[0][1]) * 1.1
				var spot := floor_near(g.x + off.x, g.z + off.y, g.y + 1.0)
				if spot.y == -INF or not _flat_spot(spot, size * 0.5, 0.15):
					continue
				# never on top of something that can be picked up, opened or searched
				if get_tree().get_nodes_in_group("interactables").any(func(o: Node) -> bool: return o is Node3D and is_ancestor_of(o) and Vector2((o as Node3D).global_position.x - spot.x, (o as Node3D).global_position.z - spot.z).length() < size * 0.5 + 1.2):
					continue
				var part := PropKit.make(str(items[n][0]), rng, size, "width")
				holder.add_child(part)   # each piece rests on its own spot: a rigid heap floats on one side of uneven rock
				part.global_position = spot
				part.rotation.y = rng.randf() * TAU
				part.set_meta("grounded", true)
				if not Placement.settle_node(part, Callable(self, "floor_near").bind(spot.y + 1.2), 0.15, 0.2):
					part.queue_free()
					continue
				part.set_meta("sign_size", size)
				# settling may slide a piece: two pieces must not end up inside each other
				if holder.get_children().any(func(o: Node) -> bool: return o != part and o.is_in_group("danger_signs") and not o.is_queued_for_deletion() and Vector2((o as Node3D).global_position.x - part.global_position.x, (o as Node3D).global_position.z - part.global_position.z).length() < (float(o.get_meta("sign_size")) + size) * 0.75):
					part.queue_free()
					continue
				part.add_to_group("danger_signs")
				parts += 1
			if parts == 0:
				continue
			placed += 1


## Ahdas kohta huoneen tunnelissa (data/rooms.json squeeze): kivikasa, jonka alareunassa on matala rako. Pelaajan törmäyskapseli seuraa muodon kokoa, joten vain pieni muoto mahtuu läpi.
func _spawn_room_squeeze() -> void:
	var sq: Dictionary = (DataDB.rooms.get("squeeze", {}) as Dictionary).get(id, {})
	if sq.is_empty():
		return
	var trs: Array = def.get("treasure_rooms", [])
	for info in def.get("sites", {}).get("rooms", []):
		var ti := int(info["tr"])
		if ti < 0 or ti >= trs.size():
			continue
		var tr: Dictionary = trs[ti]
		var cfg: Dictionary = sq.get(str(tr["id"]), {})
		if cfg.is_empty():
			continue
		var hall := Vector2(float(info["hall"][0]), float(info["hall"][1]))
		var door_off := {"+x": Vector2(1, 0), "-x": Vector2(-1, 0), "+z": Vector2(0, 1), "-z": Vector2(0, -1)}[str(tr["door"])] as Vector2
		var half := (float(tr["w"]) if door_off.y == 0.0 else float(tr["d"])) * 0.5
		var door := Vector2(float(tr["pos"][0]), float(tr["pos"][2])) + door_off * (half + 0.2)
		var dir := (hall - door).normalized()
		var at := door + dir * door.distance_to(hall) * float(cfg.get("at", 0.45))
		var g := floor_physical(at.x, at.y, float(tr["pos"][1]) + 3.0)
		if g.y == -INF:
			continue
		var gap := float(cfg.get("gap", 1.12))
		var gw := float(cfg.get("gap_w", 1.5))
		var body := StaticBody3D.new()
		body.name = "RoomSqueeze"
		body.collision_layer = 1
		body.position = Vector3(at.x, g.y, at.y)
		body.rotation.y = atan2(dir.x, dir.y)
		add_child(body)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id + str(tr["id"]) + "squeeze")
		var wing := 2.6   # sivusiivet ulottuvat tunnelin seinään asti
		var top := 4.6
		# [keskipiste (x, y), koko (leveys, korkeus)]: vasen ja oikea siipi sekä rakoa peittävä ylälaatta
		var parts := [[Vector2(-(gw * 0.5 + wing * 0.5), top * 0.5), Vector2(wing, top)], [Vector2(gw * 0.5 + wing * 0.5, top * 0.5), Vector2(wing, top)], [Vector2(0.0, (gap + top) * 0.5), Vector2(gw, top - gap)]]
		for p in parts:
			var c: Vector2 = p[0]
			var sz: Vector2 = p[1]
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(sz.x, sz.y, 1.6)
			cs.shape = bx
			cs.position = Vector3(c.x, c.y, 0.0)
			body.add_child(cs)
			var n := int(ceil(sz.x * sz.y / 0.45))
			for _i in n:
				var rs := rng.randf_range(1.2, 2.1)
				var rock := PropKit.make("rock", rng, rs, "width")
				var x0 := c.x - sz.x * 0.5 + rs * 0.4
				var x1 := c.x + sz.x * 0.5 - rs * 0.4
				var y0 := maxf(c.y - sz.y * 0.5 + rs * 0.3, gap + rs * 0.35 if c.x == 0.0 else 0.0)
				var y1 := c.y + sz.y * 0.5 - rs * 0.3
				rock.position = Vector3(rng.randf_range(minf(x0, x1), maxf(x0, x1)), rng.randf_range(minf(y0, y1), maxf(y0, y1)), rng.randf_range(-0.4, 0.4))
				rock.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
				body.add_child(rock)


func _spawn_items(st: Dictionary) -> void:
	for it in st["items"]:
		var p := Pickup.spawn(self, str(it["type"]), Vector3(it["pos"][0], it["pos"][1], it["pos"][2]))
		p.world_id = int(it["id"])
		p.region_id = id


## Hehkusieniryppäät ensimmäisen rannan kohdalla (data `start_mushrooms`): tavallisia syötäviä hehkusieniä isompina ryhminä ja pehmeä valo päällä.
## Sienet lisätään alueen tilaan kerran (pysyvät esineet), joten syödyt eivät palaa latauksessa.
func _spawn_start_patches(st: Dictionary) -> void:
	var spots: Array = def.get("start_mushrooms", [])
	if spots.is_empty():
		return
	var plant := not bool(st.get("start_patches", false))
	st["start_patches"] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + "start_patches")
	for s in spots:
		var g := floor_physical(float(s[0]), float(s[1]), 4.5)
		if g.y == -INF:
			continue
		if plant:
			for k in 4:
				var a := TAU * float(k) / 4.0 + rng.randf_range(-0.25, 0.25)
				var r := rng.randf_range(0.5, 0.85)   # ei toistensa läpi
				var q := floor_physical(g.x + cos(a) * r, g.z + sin(a) * r, g.y + 1.0)
				if q.y != -INF:
					Pickup.spawn_persistent(self, id, GlowSpot.ITEM, q + Vector3(0, 0.05, 0))
		var light := GlowSpot.new()
		add_child(light)
		light.global_position = g + Vector3(0, 0.8, 0)


## Rakennetut aarrehuoneet (rakenne kiinteä datassa; arkut luodaan populate-vaiheessa).
func _spawn_treasure_rooms() -> void:
	for tr in def.get("treasure_rooms", []):
		await _slice("huone " + str(tr["id"]))
		if str(tr["style"]) == "vault":   # kivikansan holvi (6.12.2026): kivikitin kokonaisuus ja mekanismit, world/ruin_vault.gd
			var vault := RuinVault.new()
			vault.region_id = id
			vault.ground = Callable(self, "floor_physical")   # the drawn floor, not the SDF estimate: the thin floor tiles sank under it
			var o: Array = tr["origin"]
			vault.position = Vector3(float(o[0]), float(o[1]), float(o[2]))
			vault.rotation.y = deg_to_rad(float(tr.get("yaw", 0.0)))
			add_child(vault)
			continue
		var room := TreasureRoom.new()
		room.w = float(tr["w"])
		room.d = float(tr["d"])
		room.door = str(tr["door"])
		room.style = str(tr["style"])
		room.pillars = int(tr["pillars"])
		room.torches = int(tr["torches"])
		room.seed_v = hash(id + str(tr["id"]))
		room.ground = Callable(self, "floor_near").bind(float(tr["pos"][1]) + 3.0)
		room.look = def["cave"].get("look", {})
		room.position = Vector3(float(tr["pos"][0]), float(tr["pos"][1]), float(tr["pos"][2]))
		add_child(room)


func _spawn_chests(st: Dictionary) -> void:
	for c in st["chests"]:
		if not c.get("streamed", false):   # open world: OpenSurface shows these while their ground is loaded
			_make_container(c)


## Open world loot (data/openworld.json `caches`): added to the region state once, like the forest caches.
func _surface_caches(st: Dictionary) -> void:
	var changes: Dictionary = st["changes"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 23
	for c in _surface_data().get("caches", []):
		var key := "open_cache_" + str(c["id"])
		if changes.has(key):
			continue
		changes[key] = true
		var at := OpenLayout._v2(c["at"])
		var f := surface.ground(at.x, at.y)
		var loot: Array = []
		for _k in int(c["equipment"]):
			loot.append({"kind": "equip", "id": RegionGen.pick_equipment(rng, int(c["tier"]))})
		for item_id in c["items"]:
			loot.append({"kind": "item", "id": str(item_id), "count": int(c["items"][item_id])})
		var kind := str(c["kind"])
		(st["chests"] as Array).append({"id": GameState.world.new_id(), "pos": [f.x, f.y, f.z], "yaw": rng.randf() * TAU, "opened": false,
			"kind": kind, "label": "Chest" if kind == "chest" else "Cache", "contents": loot, "room": "", "streamed": true})


func _make_container(c: Dictionary) -> LootChest:
	if str(c.get("kind", "chest")) == "cache" and str(c.get("label", "Cache")) == "Cache":   # vain piilotetut kätköt; pesän tai vartijan pudottama aarre näkyy kasana
		return _make_stash(c)
	var box := LootChest.new()
	box.world_id = int(c["id"])
	box.region_id = id
	box.kind = str(c.get("kind", "chest"))
	box.set_meta("grounded", true)
	box.label = str(c.get("label", "Chest"))
	var cy := float(c["pos"][1])
	if is_inside_tree():
		var pf := floor_physical(float(c["pos"][0]), float(c["pos"][2]), cy + 1.0)   # datassa leivottu lattia voi poiketa todellisesta törmäyspinnasta (arkku leijui 0,35 m)
		if pf.y != -INF and absf(pf.y - cy) < 1.0:
			cy = pf.y
	box.position = Vector3(c["pos"][0], cy - 0.03, c["pos"][2])
	box.rotation.y = float(c.get("yaw", 0.0))
	add_child(box)
	if box.kind == "chest":
		# arkku: kitin Chest_Closed (tai Chest_Ingots, kun sisältöä on paljon), avattuna Chest_Open
		var stone := str(c.get("style", "")) == "stone"   # kivikansan holvin arkku (6.12.2026): kivikitin arkku osana kokonaisuutta
		var role := "chest_stone" if stone else "chest_closed"   # suljettu arkku näyttää aina suljetulta (aiempi "ingots"-malli näytti avoimelta)
		if stone:
			box.open_role = "chest_stone_open"
		var prop := PropKit.make(role, RandomNumberGenerator.new(), 0.95, "width")
		prop.set_meta("closed_model", true)
		box.add_child(prop)
		var holder := Node3D.new()
		var r := float(prop.get_meta("radius")) * 2.0
		holder.set_meta("size", Vector3(r, float(prop.get_meta("height")), r))
		box.add_child(holder)
		Props.add_box_collider(holder)
	if bool(c.get("opened", false)):
		box.show_opened()
	return box


## Kätkö (data/stashes.json): ei kassia eikä valoa. Tyyli valitaan siemenestä; alueella enintään yksi laatta eikä vierekkäin samaa tyyliä.
func _make_stash(c: Dictionary) -> Stash:
	var st := Stash.new()
	st.world_id = int(c["id"])
	st.region_id = id
	st.kind = "cache"
	st.label = str(c.get("label", "Cache"))
	if not c.has("style"):
		var style := Stash.pick_style("cache_styles", hash("%s_%d_%d" % [id, int(c["id"]), GameState.world.world_seed if GameState.world != null else 0]))
		var used: Array = get_children().filter(func(n: Node) -> bool: return n is Stash).map(func(n: Node) -> String: return (n as Stash).style)
		if (style == "slab" and "slab" in used) or (not used.is_empty() and style == used.back()):
			style = "dig" if style != "dig" else "traces"
		c["style"] = style
	st.style = str(c["style"])
	st.egg = str(c.get("egg", ""))   # ainutkertainen kätkö (data/stashes.json eggs)
	var cy := float(c["pos"][1])
	if is_inside_tree():
		var pf := floor_physical(float(c["pos"][0]), float(c["pos"][2]), cy + 1.0)
		if pf.y != -INF and absf(pf.y - cy) < 1.0:
			cy = pf.y
	st.position = Vector3(c["pos"][0], cy - 0.02, c["pos"][2])
	st.rotation.y = float(c.get("yaw", 0.0))
	add_child(st)
	if bool(c.get("opened", false)):
		st.show_opened()
	return st


## Pesän tai vartijan aarre: tallennetaan alueen tilaan ja näytetään avattavana kasana.
func spawn_cache(pos: Vector3, contents: Array, label: String) -> void:
	# aarrekasa lepää lattialla (mitataan Placementilla; kuolinpaikka voi olla ilmassa)
	var hs := Placement.heights(Callable(self, "floor_physical").bind(pos.y + 1.0), pos.x, pos.z, 0.4)
	if not hs.is_empty():
		pos.y = Placement.rest_y(hs) + Placement.SINK
	var cid := GameState.world.add_container(id, pos, contents, "cache", label)
	for c in GameState.world.region(id)["chests"]:
		if int(c["id"]) == cid:
			_make_container(c)
	Events.message.emit("[%s waits. Inspect it (E).]" % label, "highlight")


func _equipment_id(extra_tier: int = 0) -> String:
	var owned: Array = GameState.run.equipment.all_ids() if GameState.run != null else []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_usec())
	return RegionGen.pick_equipment(rng, int(def.get("equipment_tier", 1)) + extra_tier, owned)


## Jättiläiset (data: `giants`): vain muutama koko luolassa; elävät maailmassa omassa elintilassaan (ei areenaa, ei pakollista pomoa alueella).
## Ne lepäävät, kunnes pelaaja tulee aivan lähelle, mutta niiden läsnäolo tuntuu jo kaukaa (`monsters.presence`). Kaatuneet muistetaan alueen tilassa.
func _spawn_giants(st: Dictionary) -> void:
	var dead: Array = st.get("giants_dead", [])
	for g in def.get("giants", []):
		if str(g["id"]) in dead:
			continue
		var p := _giant_floor(g)
		if p.y == -INF:
			continue
		var e := Enemy.new()
		e.monster_id = str(g["species"])
		e.dormant = str(DataDB.monsters[e.monster_id].get("temper", "")) != "indifferent"
		e.region_id = id
		e.position = p + Vector3(0, 0.1, 0)
		e.set_presence("home", p)
		e.set_meta("giant_id", str(g["id"]))
		if g.has("routine"):
			e.set_meta("routine", g["routine"])
		add_child(e)


## A giant's home floor; `y` picks the level where halls lie on top of each other.
func _giant_floor(g: Dictionary) -> Vector3:
	var x := float(g["pos"][0])
	var z := float(g["pos"][1])
	return floor_near(x, z, float(g["y"]) + 2.0) if g.has("y") else floor_at(x, z)


## Aarrehuoneen vartija (data/rooms.json `security`): yksi olento seisoo huoneen oven edessä käytävässä ja vartioi (sama esiintymismalli kuin paikallaan seisovilla suurilla:
## ei kierrä, ei jahtaa kauas). Kaatunut vartija muistetaan alueen tilassa (`sentinels_dead`, tunnus `tg_<alue>_<huone>`), eikä palaa.
func _spawn_room_guards(st: Dictionary) -> void:
	var sec: Dictionary = DataDB.rooms.get("security", {}).get(id, {})
	if sec.is_empty():
		return
	var dead: Array = st.get("sentinels_dead", [])
	for tr in def.get("treasure_rooms", []):
		var cfg: Dictionary = sec.get(str(tr["id"]), {}).get("guard", {})
		var gid := "tg_%s_%s" % [id, str(tr["id"])]
		if cfg.is_empty() or gid in dead:
			continue
		# käytävä lähtee oviaukolta kohti salia (kaareva suunta ei ole aina oven akselilla): sijainti käytävän kehyksen alusta tunnelia pitkin
		var site: Dictionary = {}
		for rs in def.get("sites", {}).get("rooms", []):
			if int(rs.get("tr", -1)) == (def["treasure_rooms"] as Array).find(tr):
				site = rs
		if site.is_empty():
			continue
		var pts: Array = def["cave"]["tubes"][int(site["tube"])]["points"]
		var a := Vector3(pts[0][0], pts[0][1], pts[0][2])
		var b := Vector3(pts[1][0], pts[1][1], pts[1][2])
		var out := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		var at := a + out * float(cfg.get("distance", 3.5))
		var p := floor_near(at.x, at.z, a.y + 1.5)
		if p.y == -INF:
			continue
		var e := Enemy.new()
		e.monster_id = str(cfg["species"])
		e.dormant = true
		e.region_id = id
		e.position = p + Vector3(0, 0.1, 0)
		e.rotation.y = atan2(out.x, out.z)   # katse salia kohti, poispäin huoneesta
		e.set_presence("guarding", p)
		e.set_meta("sentinel_id", gid)
		add_child(e)


## Paikallaan seisovat suuret (data: `sentinels`): vartioivat kammion suuta salin seinässä, eivät kierrä eivätkä jahtaa kauas;
## kammiossa on kätkö (syy palata), ohi pääsee muuta reittiä. Kaatuneet muistetaan alueen tilassa.
func _spawn_sentinels(st: Dictionary) -> void:
	var dead: Array = st.get("sentinels_dead", [])
	for sn in def.get("sentinels", []):
		if str(sn["id"]) in dead:
			continue
		# a flat-floored area is searched from its floor level: from the top of the cave the first floor can be a ledge under the roof
		var level: Dictionary = def.get("cave", {}).get("level", {})
		var p := floor_near(float(sn["pos"][0]), float(sn["pos"][1]), float(level["y"]) + 2.0) if level.has("y") else floor_at(float(sn["pos"][0]), float(sn["pos"][1]))
		if p.y == -INF:
			continue
		var e := Enemy.new()
		e.monster_id = str(sn["species"])
		e.dormant = true
		e.region_id = id
		e.position = p + Vector3(0, 0.1, 0)
		e.set_presence("guarding", p)
		e.set_meta("sentinel_id", str(sn["id"]))
		add_child(e)


## Heimopesä (data/tribes.json): jättiläisen kansan iso pesä. Jättiläinen lepää sisimmässä kammiossa (`inner`), ulommissa kammioissa on kansan arkea:
## nuoret, vartijat ja kerääjät (kerääjät kulkevat kammion ja sisimmän väliä). Kammioissa on munat tai seitit (`TribeDress`). Kun jättiläinen herää tai
## huomaa pelaajan, sen karjaisu hälyttää koko kansan (`Enemy.roar`). Kaatunut kansalainen muistetaan (`sentinels_dead`, `tr_<alue>_<jättiläinen>_<n>`);
## kaatuneen jättiläisen kansa hajaantuu (kammioihin jäävät vain jäljet).
var _tribe_watches: Dictionary = {}   ## heimon tunnus -> TribeWatch


## Heimon uusi jäsen toipumisessa (sama tunnus kuin kaatuneella, jonka se korvaa).
func _spawn_village_guards(st: Dictionary) -> void:
	if outdoor == null:
		return
	var dead: Array = st.get("sentinels_dead", [])
	var posts: Array = outdoor.guard_posts
	for i in posts.size():
		var gid := "vg_%s_%d" % [id, i]
		if gid in dead:
			continue
		var p: Vector3 = posts[i][0]
		var e := Enemy.new()
		e.monster_id = "village_guard"
		e.region_id = id
		e.position = p + Vector3(0, 0.1, 0)
		e.set_presence("guarding", p)
		e.set_meta("sentinel_id", gid)
		if (posts[i][2] as Array).is_empty():
			e.post = p
			e.post_look = posts[i][1]
		else:
			e.patrol_loop = posts[i][2]
		add_child(e)
		if i == 0:
			var talk := DialogueTrigger.new()
			talk.dialogue_id = "village_guard"
			talk.speaker = "Gate Guard"
			talk.position = Vector3(0, 1.0, 0)
			e.add_child(talk)


func spawn_tribe_member(gid: String, member_id: String, species: String, role: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = id
	e.position = at + Vector3(0, 0.1, 0)
	e.set_presence("guarding", at)
	e.set_meta("sentinel_id", member_id)
	e.set_meta("tribe_of", gid)
	e.set_meta("tribe_role", role)
	add_child(e)
	return e


## A hatchling or other short-lived brood creature: no sentinel id (it is not part of the den's roster and is not remembered), tied to the den only by its species.
func spawn_hatchling(species: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = id
	e.position = at + Vector3(0, 0.1, 0)
	e.set_presence("guarding", at)
	e.set_meta("brood_hatchling", true)
	add_child(e)
	return e


## Kohta, jossa ei jo seiso toisen lajin olentoa (pesien asukkaat syntyvät ennen heimoja): kierretään kehiä ulospäin samalla tasolla.
func _clear_of_others(at: Vector3, species: String, level_y: float) -> Vector3:
	var others: Array = []
	for c in get_children():
		if c is Enemy and (c as Enemy).monster_id != species:
			others.append((c as Enemy).position)
	var free := func(q: Vector3) -> bool:
		for o in others:
			if absf((o as Vector3).y - q.y) < 3.0 and Vector2(o.x - q.x, o.z - q.z).length() < 2.6:
				return false
		return true
	if free.call(at):
		return at
	for r in [2.5, 3.5, 4.5, 6.0]:
		for k in 12:
			var ang := float(k) * TAU / 12.0
			var f := floor_near(at.x + cos(ang) * r, at.z + sin(ang) * r, level_y + 1.0)
			if f.y != -INF and absf(f.y - level_y) < 1.5 and free.call(f):
				return f
	return at


## Jättiläinen on heimonsa johtaja (syntyy erikseen).
func _link_giant_heads() -> void:
	for n in get_tree().get_nodes_in_group("giants"):
		var g := n as Enemy
		if g != null and g.region_id == id and g.has_meta("giant_id") and _tribe_watches.has(str(g.get_meta("giant_id"))):
			(_tribe_watches[str(g.get_meta("giant_id"))] as TribeWatch).set_leader(g)


func _spawn_tribes(st: Dictionary) -> void:
	var tcfg: Dictionary = DataDB.tribes
	var tribe: Dictionary = (tcfg.get("tribes", {}) as Dictionary).get(id, {})
	if tribe.is_empty():
		return
	var spaces: Dictionary = def.get("spaces", {})
	var dead: Array = st.get("sentinels_dead", [])
	var gdead: Array = st.get("giants_dead", [])
	var holder := Node3D.new()
	holder.name = "TribeDress"
	add_child(holder)
	# heimon päämies on jättiläinen (alueen `giants`) tai pienessä heimopesässä oma johtajalaji (`leader_species`, sisimmässä kammiossa)
	var heads: Array = []
	for g in def.get("giants", []):
		if tribe.has(str(g["id"])):
			heads.append({"id": str(g["id"]), "pos": _giant_floor(g)})
	for key in tribe:
		if (tribe[key] as Dictionary).has("leader_species"):
			var h: Array = spaces[str(tribe[key]["inner"])]["hall"]
			heads.append({"id": str(key), "pos": floor_near(float(h[0]), float(h[2]), float(h[1]) + 1.0)})
	var giant_species: Array = def.get("giants", []).map(func(g: Dictionary) -> String: return str(g["species"]))
	for head in heads:
		var gid := str(head["id"])
		var tr: Dictionary = tribe[gid]
		var inner: Vector3 = head["pos"]
		if inner.y == -INF:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id + gid + "tribe")
		var rooms: Array = [{"role": "inner", "center": inner, "members": tr.get("inner_members", []), "ring": [float(tcfg["ring_min"]), float(tcfg["ring_max"])]}]
		for ch in tr.get("chambers", []):
			var hall: Array = spaces[str(ch["space"])]["hall"]
			var c := floor_near(float(hall[0]), float(hall[2]), float(hall[1]) + 1.0)
			if c.y == -INF:
				continue
			rooms.append({"role": str(ch["role"]), "center": c, "members": ch["members"], "ring": [0.8, minf(float(hall[3]), float(hall[4])) * 0.65]})
		for room in rooms:
			var c: Vector3 = room["center"]
			if str(tr["dress"]) != "none" and (str(room["role"]) != "guards" or str(tr["dress"]) == "stone"):   # munat sisimmässä ja nuorten sekä kerääjien kammiossa; vartiokammio on paljas
				var spot := c + Vector3(rng.randf_range(-1.6, 1.6), 1.0, rng.randf_range(-1.6, 1.6))
				if str(tr["dress"]) == "stone":
					spot = c + Vector3(0, 1.0, 0)   # kivikehä päämiehen tai kammion keskelle
				elif str(room["role"]) == "inner":
					spot = c + Vector3(3.5, 1.0, 2.0)
				TribeDress.cluster(self, holder, str(tr["dress"]), spot, rng)
		if gid in gdead:
			continue
		var watch := TribeWatch.new()
		watch.name = "TribeWatch_" + gid
		add_child(watch)
		watch.setup(self, gid, str(tr.get("notice", "rounds")), rooms.map(func(r: Dictionary) -> Vector3: return r["center"]))
		watch.reaction = str(tr.get("react", "patrols"))
		watch.weakness = tr.get("weak", [])
		watch.recovery = str(tr.get("recover", "recruit"))
		_tribe_watches[gid] = watch
		var leader_id := "tr_%s_%s_leader" % [id, gid]
		if tr.has("leader_species") and not leader_id in dead:
			var boss := Enemy.new()
			boss.monster_id = str(tr["leader_species"])
			boss.region_id = id
			var stand := inner
			for nd in def.get("nests", []):   # toisen lajin pesä samassa kammiossa: päämies seisoo sen vastakkaisella puolella (ei synny pesän asukkaiden päälle)
				var np := Vector2(float(nd["pos"][0]), float(nd["pos"][2]))
				var away := Vector2(inner.x, inner.z) - np
				if away.length() < 9.0 and away.length() > 0.01:
					var q := Vector2(inner.x, inner.z) + away.normalized() * (9.0 - away.length())
					var f := floor_near(q.x, q.y, inner.y + 1.0)
					if f.y != -INF and absf(f.y - inner.y) < 1.5:
						stand = f
			stand = _clear_of_others(stand, str(tr["leader_species"]), inner.y)
			boss.position = stand + Vector3(0, 0.1, 0)
			boss.set_presence("home", inner)
			boss.set_meta("sentinel_id", leader_id)
			boss.set_meta("tribe_of", gid)
			boss.set_meta("tribe_leader", gid)
			boss.set_meta("tribe_role", "inner")
			_watch_meta(boss, tr, inner)
			add_child(boss)
			watch.add_member(leader_id, boss)
			watch.set_leader(boss)
		var n := 0
		var stood: Array[Vector3] = [inner]   # heimon jäsenet eivät synny toistensa (eivätkä päämiehen) päälle
		for room in rooms:
			var c: Vector3 = room["center"]
			var ring: Array = room["ring"]
			for grp in room["members"]:
				for _i in int(grp["count"]):
					n += 1
					var mid := "tr_%s_%s_%d" % [id, gid, n]
					if mid in dead or str(grp["species"]) in giant_species:
						continue   # the giant itself is already here (_spawn_giants); the entry only keeps the member numbering
					var p := Vector3(0, -INF, 0)
					var room_gap := 0.0
					for t in 64:
						var ang := float(n) * 2.4 + float(t) * 0.9
						var r := lerpf(float(ring[0]) * (1.0 if t < 32 else 0.4), float(ring[1]), fposmod(float(n) * 0.37 + float(t) * 0.21, 1.0))
						var q := floor_near(c.x + cos(ang) * r, c.z + sin(ang) * r, c.y + 2.0)
						if q.y == -INF or absf(q.y - c.y) >= 1.8:   # samalla tasolla: ei seinän taakse eikä hyllylle
							continue
						if not _solid_under(q):
							continue   # SDF:n lattia kallion sisäisessä taskussa, jota verkossa ei ole: olento putosi maailman läpi (test_tribes 6.12.)
						var gap := 99.0
						for other in stood:
							gap = minf(gap, q.distance_to(other))
						if gap > room_gap:
							room_gap = gap
							p = q
						if gap >= 2.6:
							break
					if p.y == -INF:
						continue
					stood.append(p)
					var e := Enemy.new()
					e.monster_id = str(grp["species"])
					e.region_id = id
					e.position = p + Vector3(0, 0.1, 0)
					if str(room["role"]) == "gatherers":
						e.is_wanderer = true
						e.wander_id = mid
						e.nest_pos = p
						e.route = [inner]
						e.set_presence("feeding", p)
					else:
						e.set_presence("guarding", p)
					e.set_meta("sentinel_id", mid)
					e.set_meta("tribe_of", gid)
					e.set_meta("tribe_role", str(room["role"]))
					_watch_meta(e, tr, inner)
					if bool(grp.get("dormant", false)):
						_lay_asleep(e)
					add_child(e)
					watch.add_member(mid, e)


## A guardian that stands like a statue until woken (area data `dormant`, tribes.json member `dormant`). Call before add_child.
func _lay_asleep(e: Enemy) -> void:
	e.dormant = true
	e.set_meta("statue", true)
	e.ready.connect(func() -> void: e._set_still.call_deferred(true), CONNECT_ONE_SHOT)
	e.add_child(GuardianHeart.new())   # its word stone can be taken from behind (only the dwarf city's guardians, r4)


## Rajavartion jäsen (data/tribes.json `watch_against`, `watch_radius`): suuttuu, jos pelaaja tuo vartioitavan ryhmän olentoja vartion luo (Enemy._border_breach).
func _watch_meta(e: Enemy, tr: Dictionary, centre: Vector3) -> void:
	if tr.has("watch_against"):
		e.set_meta("watch_against", str(tr["watch_against"]))
		e.set_meta("watch_center", centre)
		e.set_meta("watch_radius", float(tr.get("watch_radius", 16.0)))


func _add_transition(t: Dictionary) -> void:
	var tr := Transition.new()
	tr.def = t
	tr.region_id = id
	tr.requires = t.get("requires", {})
	tr.blocked_msg = str(t.get("blocked", ""))
	tr.position = floor_at(float(t["pos"][0]), float(t["pos"][1]))
	add_child(tr)
	tr.triggered.connect(func(x: Transition) -> void: transition_requested.emit(x))


func _spawn_transitions() -> void:
	for t in def.get("roads", []):
		var road: Dictionary = (t as Dictionary).duplicate()
		road["style"] = str(road.get("style", "road"))
		_add_transition(road)
	for t in def.get("transitions", []) + def.get("shafts", []):   # shafts: yksisuuntaiset oikotiet (V5: kaivos), ei vastaparia kohteessa
		var tr := Transition.new()
		tr.def = t
		tr.region_id = id
		tr.requires = t.get("requires", {})
		tr.blocked_msg = str(t.get("blocked", ""))
		var p := floor_at(float(t["pos"][0]), float(t["pos"][1]))
		if t.has("corner"):   # set-piece opening: the floor of the passage, not the top of a slab above it
			p = floor_near(float(t["pos"][0]), float(t["pos"][1]), float(t["corner"][1]) + 1.0)
		tr.position = p
		add_child(tr)
		tr.triggered.connect(func(x: Transition) -> void: transition_requested.emit(x))


## Navigointiverkon kokoluokat (agentin säde ja korkeus): jokaiselle luokalle leivotaan oma verkko omalle kerrokselle (bitti = luokan indeksi).
## Iso olento ei mahdu pienelle suunnitellulle reitille, vaan tarttuu kulmiin ja kallion reunoihin; leveämmältä verkolta pienet raot jäävät pois.
const NAV_CLASSES := [{"r": 0.5, "h": 1.75}, {"r": 1.0, "h": 3.25, "cell": 0.5, "slope": 35.0}, {"r": 2.0, "h": 4.5, "cell": 1.0, "slope": 35.0}]   # moninkertoja verkon solukoosta (0,25), muuten moottori varoittaa


## Jokaisella kokoluokalla on oma navigointikartta (luokka 0 käyttää maailman oletuskarttaa): päällekkäiset verkot samalla kartalla aiheuttaisivat reunojen yhdistämisvirheitä.
var nav_maps: Array = []


func _make_nav_maps() -> void:
	nav_maps = [get_world_3d().navigation_map]
	for i in range(1, NAV_CLASSES.size()):
		var m := NavigationServer3D.map_create()
		NavigationServer3D.map_set_active(m, true)
		NavigationServer3D.map_set_cell_size(m, float(NAV_CLASSES[i].get("cell", NavigationServer3D.map_get_cell_size(nav_maps[0]))))
		NavigationServer3D.map_set_cell_height(m, NavigationServer3D.map_get_cell_height(nav_maps[0]))
		NavigationServer3D.map_set_up(m, NavigationServer3D.map_get_up(nav_maps[0]))
		nav_maps.append(m)


func _exit_tree() -> void:
	if open_strip == forest:
		open_strip = null
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	for rr in _nav_server_regions:
		NavigationServer3D.free_rid(rr)
	_nav_server_regions = []
	for i in range(1, nav_maps.size()):
		NavigationServer3D.map_set_active(nav_maps[i], false)
		NavigationServer3D.free_rid(nav_maps[i])
	nav_maps = []


## Navigointikartta olennolle, jolla on annettu kokoluokka: etsii solmun alueen; ilman aluetta (testimaailma) oletuskartta.
static func nav_map_for(node: Node, cls: int) -> RID:
	var n := node.get_parent()
	while n != null:
		if n is Region:
			if cls < n.nav_maps.size():
				return n.nav_maps[cls]
			break
		n = n.get_parent()
	return node.get_world_3d().navigation_map


static func nav_class(radius: float, height: float) -> int:
	for i in NAV_CLASSES.size():
		if radius <= float(NAV_CLASSES[i]["r"]) + 0.05 and height <= float(NAV_CLASSES[i]["h"]) + 0.05:
			return i
	return NAV_CLASSES.size() - 1


## Bake settings of one size class (also used by OpenNav).
static func make_nav_mesh(i: int) -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.agent_radius = float(NAV_CLASSES[i]["r"])
	nm.agent_height = float(NAV_CLASSES[i]["h"])
	nm.agent_max_slope = float(NAV_CLASSES[i].get("slope", 50.0))   # karkea 1 m ruudukko ei esitä jyrkkää rinnettä: matalampi rinneraja
	# Askelkorkeus 0,75 kaikille luokille: sen laskeminen olennon nousukorkeuteen (0,5) katkaisi r3:n yhteyksiä (testi test_connectivity: pesiä ja esineitä jäi saavuttamattomiin),
	# eli verkon pitää sallia pidemmät nousut kuin askelnosto; rinteet ja nousut hoitaa lattian kaltevuus (floor_max_angle) ja jatkuva liike.
	nm.agent_max_climb = 0.75
	nm.cell_size = float(NAV_CLASSES[i].get("cell", 0.25))   # leveät verkot karkeammalla ruudukolla (vähemmän päällekkäisiä reunoja)
	nm.filter_low_hanging_obstacles = false
	nm.filter_ledge_spans = false
	nm.filter_walkable_low_height_spans = true
	nm.region_min_size = 4.0
	nm.region_merge_size = 20.0
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	return nm


func _bake_navigation() -> void:
	var src := NavigationMeshSourceGeometryData3D.new()
	var probe := NavigationMesh.new()
	probe.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	probe.geometry_collision_mask = 1
	NavigationServer3D.parse_source_geometry_data(probe, src, self)   # geometria jäsennetään kerran, kaikki luokat leivotaan samasta
	var open_src := src   # giants stride over a lava stream; everyone smaller goes round it
	if lava != null:
		open_src = src.duplicate()
		lava.carve(src)
	await _slice("navigointi: jäsennys")
	# leivontarajat: luolakenttä; metsätien alueella vain kylän aukio (muu tie ilman verkkoa, olennot kulkevat siellä suoraan)
	var zones: Array = [AABB()]
	if forest != null:
		var zmax := cave.sdf.bounds_max
		zmax.x = forest.position.x   # luolakentän verkko ulottuu rajan yli metsätien alkuun asti
		zones[0] = AABB(cave.sdf.bounds_min, zmax - cave.sdf.bounds_min)
		var vc := strip_village_center()
		var vy := forest.road_world(float(def["strip"]["village_x"]), 0.0).y
		var vr := float(def["strip"].get("village_flat", 36.0)) + 8.0
		zones.append(AABB(Vector3(vc.x - vr, vy - 10.0, vc.y - vr), Vector3(vr * 2.0, 30.0, vr * 2.0)))
	for zi in zones.size():
		for i in NAV_CLASSES.size():
			await _slice("navigointi: luokka " + str(i))
			var nm := make_nav_mesh(i)
			var from := open_src if i == NAV_CLASSES.size() - 1 else src
			if (zones[zi] as AABB).has_volume():
				nm.filter_baking_aabb = zones[zi]
			if async_build:
				# leivonta palvelimen omassa säikeessä (tulos vain tähän nm:ään); verkko otetaan käyttöön pääsäikeessä, kun leivonta on valmis. Luokat leivotaan peräkkäin (sama lähdedata).
				_bake_done = false
				NavigationServer3D.bake_from_source_geometry_data_async(nm, from, func() -> void: _bake_done = true)
				while not _bake_done:
					await get_tree().process_frame
				_slice_ms = Time.get_ticks_msec()
			else:
				NavigationServer3D.bake_from_source_geometry_data(nm, from)
			if i == 0:
				var region := NavigationRegion3D.new()
				add_child(region)
				region.navigation_mesh = nm
				if nm.get_polygon_count() == 0:
					push_warning("Alueen navigointimeshin leivonta tuotti 0 polygonia, viholliset liikkuvat suoraan.")
			else:
				# isommat luokat: palvelimen alue omalla kartallaan (ei solmua, jotta alue ei liity oletuskarttaan)
				var rr := NavigationServer3D.region_create()
				NavigationServer3D.region_set_map(rr, nav_maps[i])
				NavigationServer3D.region_set_navigation_mesh(rr, nm)
				NavigationServer3D.region_set_transform(rr, Transform3D.IDENTITY)
				NavigationServer3D.region_set_enabled(rr, true)
				_nav_server_regions.append(rr)


var _nav_server_regions: Array = []
var _bake_done := false


# --- Pesien asukkaat -------------------------------------------------------------------

func _spawn_resident(n: Dictionary, index: int) -> Enemy:
	var nest_p := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
	var ncfg: Dictionary = DataDB.ecology["nest"]
	var guard := index < int(n["guards"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(n["id"]) + str(index) + (str(Time.get_ticks_usec()) if spawn_seed_override < 0 else str(spawn_seed_override)))   # testit kiinnittävät siemenen (deterministinen)
	var spot := nest_p
	for _t in 14:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(2.0, float(ncfg["guard_radius"]) if guard else float(ncfg["territory"]) * 0.8)
		var x := nest_p.x + cos(ang) * r
		var z := nest_p.z + sin(ang) * r
		var y := cave.sdf.floor_y(x, z, nest_p.y + 6.0, nest_p.y - 6.0, 0.15)
		if y != -INF and absf(y - nest_p.y) < 4.0 and cave.sdf.air(Vector3(x, y + 0.7, z)) < -0.4:   # tilaa pään päällä: ei kallion reunaan (kapea katto)
			spot = Vector3(x, y, z)
			break
	var zd: Array = _nest_def(str(n["id"])).get("zones", [])
	var matching: Array = []
	for z0 in zd:
		if str(z0["kind"]) == ("guard" if guard else "lying"):
			matching.append(z0)
	if not matching.is_empty():
		var z: Dictionary = matching[rng.randi() % matching.size()]   # useita vyöhykkeitä (hajautettu pesä): asukas valitsee yhden
		if true:
			var zx := nest_p.x + float(z["off"][0]) + rng.randf_range(-0.8, 0.8)
			var zz := nest_p.z + float(z["off"][1]) + rng.randf_range(-0.8, 0.8)
			var zy := cave.sdf.floor_y(zx, zz, nest_p.y + 4.0, nest_p.y - 4.0, 0.15)
			if zy != -INF and absf(zy - nest_p.y) < 4.5 and cave.sdf.air(Vector3(zx, zy + 0.7, zz)) < -0.4:
				spot = Vector3(zx, zy, zz)   # vartija sisäänkäynnillä, muut makuualueella
	var e := Enemy.new()
	e.monster_id = str(n["species"])
	var ndef := _nest_def(str(n["id"]))
	var cast: Dictionary = ndef.get("cast", {}) if str(ndef.get("species", n["species"])) == str(n["species"]) else {}   # heimon kasti: vain alkuperäisillä asukkailla
	if guard and cast.has("guard"):
		e.monster_id = str(cast["guard"])
	elif not guard and cast.has("hearth") and rng.randf() < float(cast.get("hearth_share", 0.25)):
		e.monster_id = str(cast["hearth"])
	elif not guard and cast.has("variant") and rng.randf() < float(cast.get("variant_share", 0.3)):
		e.monster_id = str(cast["variant"])   # saman joukon muunnelma (vaihtelua tavallisiin asukkaisiin)
	e.rare = (not guard) and rng.randf() < float(DataDB.balance["world"]["rare_chance"])   # harvinainen yksilö (erottuu ulkonäöltä)
	e.nest_id = str(n["id"])
	e.nest_pos = nest_p
	e.is_guard = guard
	e.region_id = id
	if not guard:
		e.route = _route_points(n).map(func(g: Vector3) -> Vector3: return _reachable_goal(nest_p, g, e.monster_id))
		e.night_route = _route_points(n, "night_route").map(func(g: Vector3) -> Vector3: return _reachable_goal(nest_p, g, e.monster_id))
	e.position = spot + Vector3(0, 0.1, 0)
	var predator := not (Ecology.species(e.monster_id).get("prey", []) as Array).is_empty()
	e.set_presence(Presence.resident_reason(guard, false, not e.route.is_empty(), predator), (e.route[0] as Vector3) if not e.route.is_empty() else nest_p)
	add_child(e)
	(_live[str(n["id"])] as Array).append(e)
	var nn: Nest = null
	var raw: Variant = _nest_nodes.get(str(n["id"]))
	if raw != null and is_instance_valid(raw):
		nn = raw
	if nn != null:
		nn.configure(e, guard)
	return e


## Reitin päämäärä, jonka lajin kokoluokan navigointiverkko tavoittaa: jos polku päättyy yli 1,5 m päähän, käytetään polun loppupistettä.
## Ilman tätä iso laji jäi seisomaan reitin päähän kohti saavuttamatonta pistettä (hunt_run: yksittäiset olennot pyörivät minuutteja).
func _reachable_goal(start: Vector3, goal: Vector3, species: String) -> Vector3:
	var cfg: Dictionary = DataDB.monsters.get(species, {})
	var sc := float(cfg.get("scale", 1.0))
	var r := float(cfg.get("radius", 0.5)) * sc
	var h := maxf(float(cfg.get("height", 1.75)) * sc, r * 2.0 + 0.01)
	var cls := Region.nav_class(r, h)
	if cls >= nav_maps.size() or (forest != null and forest.owns_world(goal.x, goal.z)):
		return goal   # metsätiellä ei ole verkkoa: olento kulkee suoraan
	var m: RID = nav_maps[cls]
	var path := NavigationServer3D.map_get_path(m, start, goal, true)
	if path.size() < 2:
		return goal
	var end: Vector3 = path[path.size() - 1]
	return goal if end.distance_to(goal) <= 1.5 else end


## Pesän kiinteä reitti (ruokapaikka) lattiapisteinä.
func _route_points(n: Dictionary, key: String = "route") -> Array:
	var out: Array = []
	for p in n.get(key, []):
		var g := floor_at(float(p[0]), float(p[1]))
		if g.y != -INF:
			out.append(g)
	return out


func _spawn_leader(n: Dictionary) -> void:
	var nest_p := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
	var e := Enemy.new()
	e.monster_id = str(n["leader"])
	e.nest_id = str(n["id"])
	e.nest_pos = nest_p
	e.is_leader = true
	e.region_id = id
	var nn: Nest = null
	var raw: Variant = _nest_nodes.get(str(n["id"]))
	if raw != null and is_instance_valid(raw):
		nn = raw
	# kuilupesän johtaja vartioi kuilun juurella lattialla näkyvissä (varoitus pelaajalle); vain muut asukkaat väijyvät katossa
	var on_floor := nn is DenShaft
	if on_floor:
		var den: Dictionary = (nn as DenShaft).den
		var base: Array = den.get("base", [nest_p.x, nest_p.z])
		nest_p = Vector3(float(base[0]), float(den.get("base_y", nest_p.y)), float(base[1]))
		nest_p = _leader_spot(nest_p, str(n["leader"]))
		e.nest_pos = nest_p
		e.position = nest_p + Vector3(0, 0.1, 0)
	elif nn is DenBarrow and (nn as DenBarrow).leader_home() != Vector3.INF:
		nest_p = _leader_spot((nn as DenBarrow).leader_home(), str(n["leader"]))   # hautakummun johtaja lepää hautakammiossa rampin alla
		e.nest_pos = nest_p
		e.position = nest_p + Vector3(0, 0.1, 0)
	else:
		e.position = _leader_spot(nest_p, str(n["leader"]), 1.0 if nn != null else 0.0) + Vector3(0, 0.1, 0)
	e.set_presence("guarding", nest_p)
	add_child(e)
	if nn != null and not on_floor:
		nn.configure(e, false)


## Johtajan paikka pesän vierestä: törmäyskapseli pudotetaan useaan lähikohtaan ja valitaan se, jossa se asettuu alimmas
## (leveä johtaja jäi muuten seinän kielekkeen varaan ilmaan tai osin kallion sisään). Lähempi voittaa tasatilanteessa.
## `keep_out`: pesän oman törmäyslieriön säde (Nest, 1 m). Samassa kuvassa lisätty kappale ei näy vielä kyselyille, joten johtaja syntyi
## lieriön sisään ja herätessään irtosi siitä seinän sisään (test_spawns, siemen 153746); lieriön ala ohitetaan siksi suoraan.
func _leader_spot(nest_p: Vector3, species: String, keep_out := 0.0) -> Vector3:
	var cfg: Dictionary = DataDB.monsters.get(species, {})
	var sc := float(cfg.get("scale", 1.0))
	var r := float(cfg.get("radius", 0.5)) * sc
	var h := maxf(float(cfg.get("height", 1.75)) * sc, r * 2.0 + 0.01)
	var shape := CapsuleShape3D.new()
	shape.radius = r
	shape.height = h
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	var best := nest_p
	var best_score := INF
	for dist in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		if keep_out > 0.0 and dist < keep_out + r + 0.1:
			continue
		for k in (1 if dist == 0.0 else 12):
			var a := TAU * float(k) / 12.0
			var from := Vector3(nest_p.x + cos(a) * dist, nest_p.y + 3.0 + h * 0.5, nest_p.z + sin(a) * dist)
			q.transform = Transform3D(Basis(), from)
			q.motion = Vector3.ZERO
			if not space.intersect_shape(q, 1).is_empty():
				continue   # aloituskohta jo kiven sisällä
			q.motion = Vector3(0, -9.0, 0)
			var frac: float = space.cast_motion(q)[0]
			if frac >= 1.0:
				continue
			var foot: float = from.y - 9.0 * frac - h * 0.5
			var score: float = foot + dist * 0.05
			if score < best_score and foot > nest_p.y - 3.0:
				best_score = score
				best = Vector3(from.x, foot, from.z)
	return best


func _live_count(nest_id: String) -> int:
	var n := 0
	for e in _live.get(nest_id, []):
		if is_instance_valid(e) and not (e as Enemy).is_dead:
			n += 1
	return n


## Pesää ei voi hajottaa lyömällä: kun kaikki asukkaat on tapettu ja pelaaja on poistunut huoneesta, palatessa pesä on romahtanut.
var _collapse_t := 0.0
var _heads_linked := false


## A destroyed den that somebody may move into gets a watcher (signs, scouts, bait, the new den).
func _watch_ruin(n: Dictionary) -> void:
	var nid := str(n["id"])
	if Succession.candidates(id, nid).is_empty():
		return
	if not n.has("succ"):
		Succession.start(n, GameState.world.game_hours, Succession.candidates(id, nid))
	if has_node("ruin_" + nid):
		return
	var site := SuccessionSite.new()
	site.name = "ruin_" + nid
	site.region = self
	site.nest_id = nid
	add_child(site)
	site.global_position = _ruin_floor(n)


## Where newcomers live: the foot of a shaft den, otherwise the old anchor.
func _ruin_floor(n: Dictionary) -> Vector3:
	var den: Dictionary = _nest_def(str(n["id"])).get("den", {})
	if str(den.get("kind", "")) == "shaft":
		var base: Array = den["base"]
		return Vector3(float(base[0]), float(den["base_y"]), float(base[1]))
	return Vector3(float(n["pos"][0]), float(n["pos"][1]), float(n["pos"][2]))


## The claimant has moved in: a small plain den of its own kind on the floor of the ruin.
func build_settled_nest(n: Dictionary) -> void:
	var at := _ruin_floor(n)
	n["pos"] = [at.x, at.y, at.z]
	var node := Nest.new()
	node.nest_id = str(n["id"])
	node.species = str(n["species"])
	node.max_hp = float(DataDB.ecology["nest"]["hp"])
	node.hp = float(n["hp"])
	node.style = str(DataDB.ecology["species"].get(node.species, {}).get("nest_style", "camp"))
	node.org = Organization.tier_of(id, node.nest_id, float(n["cap"]))
	node.ground = Callable(self, "floor_near").bind(at.y + 3.0)
	node.position = at - Vector3(0, 0.03, 0)
	add_child(node)
	node.destroyed.connect(_on_nest_destroyed)
	_nest_nodes[node.nest_id] = node
	_live[node.nest_id] = []
	for i in int(floor(float(n["pop"]))):
		_spawn_resident(n, i)


func _scout_died(nest_id: String) -> void:
	var n := GameState.world.nest(id, nest_id)
	if n.is_empty() or not Succession.scout_died(n, GameState.world.game_hours):
		return
	var msgs: Dictionary = Succession.cfg()["messages"]
	var nobody := (n["succ"]["queue"] as Array).is_empty()
	Events.message.emit(str(msgs["empty" if nobody else "driven_off"]), "highlight" if nobody else "info")


func _check_cleared(nest_id: String) -> void:
	var n := GameState.world.nest(id, nest_id)
	if n.is_empty() or bool(n["destroyed"]):
		return
	if float(n["pop"]) < 1.0 and not bool(n["leader_alive"]) and _live_count(nest_id) == 0:
		n["cleared"] = true


func _tick_collapse(delta: float) -> void:
	_collapse_t += delta
	if _collapse_t < 0.5 or player == null:
		return
	_collapse_t = 0.0
	var leave := float(DataDB.ecology["nest"]["collapse_leave_m"])
	for nid in _nest_nodes:
		if not is_instance_valid(_nest_nodes[nid]):
			continue
		var node: Nest = _nest_nodes[nid]
		var n := GameState.world.nest(id, str(nid))
		if n.is_empty() or bool(n["destroyed"]) or not bool(n.get("cleared", false)):
			continue
		if player.global_position.distance_to(node.global_position) > leave:
			_collapse_nest(node)


func _collapse_nest(node: Nest) -> void:
	node.show_destroyed()
	_on_nest_destroyed(node)


## Kaikkien pienten esineiden rajalaatikot (isot pinnat, kuten luola itse, eivät lasketa).
func _prop_boxes() -> Array:
	var out: Array = []
	for n in find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var b := m.global_transform * m.get_aabb()
		if maxf(b.size.x, b.size.z) < 5.0:
			out.append(b)
	return out


## Osassa pesistä on jotain arvokasta (`ecology.json` nest.find_chance): kätkö pesän laidalla, löydettävissä jo asukkaiden eläessä.
func _spawn_nest_find(node: Nest) -> void:
	var find_id := "nest_%s_%s" % [id, node.nest_id]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(find_id) ^ (GameState.world.world_seed if GameState.world != null else 0)
	if rng.randf() >= float(DataDB.ecology["nest"]["find_chance"]):
		return
	if node.has_method("find_spot"):   # pesä valitsee löydön paikan itse (hautakumpu: johtajan kammio, ei täysi keskusta)
		var fp: Vector3 = node.call("find_spot")
		if fp.x != INF:
			var fst := Stash.new()
			fst.small_find = find_id
			fst.sure_gear = true
			fst.region_id = id
			fst.gear_tier = int(def.get("equipment_tier", 1)) + 1
			fst.style = Stash.pick_style("find_styles", hash(find_id))
			fst.position = fp
			fst.set_meta("nest_find", node.nest_id)
			add_child(fst)
			if find_id in (GameState.world.region(id).get("found", []) as Array):
				fst.show_opened()
		return
	var start := rng.randf() * TAU
	var taken := _prop_boxes()
	for r in [3.4, 4.6, 2.6, 6.0, 7.2]:
		for i in 16:
			var at := node.position + Vector3(float(r), 0, 0).rotated(Vector3.UP, start + TAU * i / 16.0)
			var g := floor_near(at.x, at.z, node.position.y + 2.0)
			if g.y == -INF or absf(g.y - node.position.y) > 0.8:
				continue
			var flat := true   # myös fyysinen lattia (reunat ja hyllyt pyöristyvät): koko jalanjäljen alla tasaista
			for off in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
				var probe := Vector3(g.x + off.x, g.y, g.z + off.y)
				var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(probe + Vector3(0, 0.8, 0), probe + Vector3(0, -0.8, 0), 1))
				if hit.is_empty() or absf((hit["position"] as Vector3).y - g.y) > 0.2:
					flat = false
					break
			if not flat:
				continue
			var room := AABB(g + Vector3(-0.75, -0.1, -0.75), Vector3(1.5, 1.0, 1.5))   # löydölle oma tyhjä kohta, ei pesän tavaroiden päälle
			if taken.any(func(b: AABB) -> bool: return b.intersects(room)):
				continue
			var st := Stash.new()
			st.small_find = find_id
			st.sure_gear = true
			st.region_id = id
			st.gear_tier = int(def.get("equipment_tier", 1)) + 1
			st.style = Stash.pick_style("find_styles", hash(find_id))
			st.position = g
			st.set_meta("nest_find", node.nest_id)
			add_child(st)
			if find_id in (GameState.world.region(id).get("found", []) as Array):
				st.show_opened()
			return


## Pesä romahti: palkinto ja seuraukset.
func _on_nest_destroyed(node: Nest) -> void:
	var world: WorldState = GameState.world
	var n := world.nest(id, node.nest_id)
	if n.is_empty() or bool(n["destroyed"]):
		return
	n["destroyed"] = true
	var left: Array = (n["succ"]["queue"] as Array) if n.has("succ") else Succession.candidates(id, node.nest_id)
	if not Succession.candidates(id, node.nest_id).is_empty():
		Succession.start(n, world.game_hours, left)
		_watch_ruin(n)
	Awareness.broadcast(get_tree(), "nest_destroyed", node.global_position, null, node.nest_id)   # asukkaat huomaavat pesän tuhon
	var ncfg: Dictionary = DataDB.ecology["nest"]
	Factions.on_nest_destroyed(world, str(n["species"]))
	if not bool(n["rewarded"]):
		n["rewarded"] = true
		var share := float(Succession.cfg()["reward_mult"]) if bool(n.get("resettled", false)) else 1.0
		GameState.run.add_xp(float(ncfg["reward_xp"]) * share, "Nest destroyed")
		GameState.run.add_skill_points(int(float(ncfg.get("reward_skill_points", 0)) * share))
		var loot: Array = []
		var reward: Dictionary = def.get("nest_reward", {}).get("items", {}) if share >= 1.0 else {}
		for item_type in reward:
			loot.append({"kind": "item", "id": str(item_type), "count": int(reward[item_type])})
		if not loot.is_empty():
			spawn_cache(node.reward_point(), loot, "Den hoard")
	Events.counter.emit("nests_destroyed", 1.0)
	Events.nest_destroyed.emit(id, node.nest_id)
	Events.message.emit("[An empty den has caved in. Nothing will breed there now.]", "info")
	for e in _live.get(node.nest_id, []):
		if is_instance_valid(e) and not (e as Enemy).is_dead:
			(e as Enemy).provoked = true
	_live[node.nest_id] = []


# --- Tapahtumat -----------------------------------------------------------------------

func _on_enemy_killed(e: Node) -> void:
	var world: WorldState = GameState.world
	var en := e as Enemy
	_record_death(en)
	if en != null and en.is_giant and en.has_meta("giant_id"):
		var gl: Array = world.region(id).get("giants_dead", [])
		gl.append(str(en.get_meta("giant_id")))
		world.region(id)["giants_dead"] = gl
		Events.message.emit("[%s fell.]" % str(en.cfg["name"]), "highlight")
		for g in def.get("giants", []):   # toinen jättiläinen kostaa (esim. kuningattaren kuolema herättää emon)
			if str(g.get("avenges", "")) == str(en.get_meta("giant_id")):
				for n in get_tree().get_nodes_in_group("giants"):
					var av := n as Enemy
					if av != null and not av.is_dead and av.region_id == id and str(av.get_meta("giant_id", "")) == str(g["id"]):
						av.avenge()
		if _all_giants_dead(world):
			Events.message.emit("[The cave's giants have fallen. The depths are conquered.]", "highlight")
			GameState.end_run(true)
			Events.run_won.emit()


## Loppukaaren tavoite: kaikki luolan jättiläiset (kaikilla alueilla) on kaadettu.
static func _all_giants_dead(world: WorldState) -> bool:
	for rid in DataDB.regions["regions"]:
		for g in DataDB.region_def(rid).get("giants", []):
			if not str(g["id"]) in (world.region(rid).get("giants_dead", []) as Array):
				return false
	return true


## Kaikki kuolemat (myös saalistajien tappamat): pesän populaatio pienenee.
## What is remembered about a fallen creature, whoever killed it (_on_enemy_killed is not sent for a creature's kill).
func _record_death(en: Enemy) -> void:
	if en == null:
		return
	if en.tribe_watch != null and is_instance_valid(en.tribe_watch) and en.tribe_watch.region == self:
		en.tribe_watch.member_died(en)
	if en.has_meta("sentinel_id"):
		var world: WorldState = GameState.world
		var sl: Array = world.region(id).get("sentinels_dead", [])
		sl.append(str(en.get_meta("sentinel_id")))
		world.region(id)["sentinels_dead"] = sl


func _on_enemy_died(e: Node) -> void:
	var en := e as Enemy
	if en != null and en.killed_by_enemy:
		_record_death(en)
	if en != null and en.is_wanderer and en.region_id == id:
		var wst: Dictionary = GameState.world.region(id)
		var dl: Array = wst.get("wanderers_dead", [])
		dl.append(en.wander_id)
		wst["wanderers_dead"] = dl
		var dat: Dictionary = wst.get("wanderers_dead_at", {})
		dat[en.wander_id] = GameState.world.game_hours   # uudelleenasutus (Ecosystem.resettle_hour)
		wst["wanderers_dead_at"] = dat
		return
	if en == null or en.region_id != id or en.nest_id == "":
		return
	var world: WorldState = GameState.world
	if en.has_meta("scout_of"):
		_scout_died(str(en.get_meta("scout_of")))
		return
	if en.roamer_id != "":
		Presence.remove_roamer(world, id, en.roamer_id)   # pesän populaatio pieneni jo lähtiessä
		return
	if en.is_leader:
		var n := world.nest(id, en.nest_id)
		if not n.is_empty():
			n["leader_alive"] = false
			_check_cleared.call_deferred(en.nest_id)
		return
	world.nest_member_died(id, en.nest_id)
	_check_cleared.call_deferred(en.nest_id)


var presence_cues := 0
var _presence_t := 0.0


## Pomon läsnäolo tuntuu jo kaukaa (ennen kontaktia): matala hengitys ja kallion värinä, voimakkaampana mitä lähempänä pelaaja on. Pomo ei näy eikä herää.
const PRESENCE_CUES := 3   ## per approach; after that the player knows it is there


## Only the large, the giants and those marked `presence.announce` are felt from afar, only while unaware (a fight has its own sounds) and not for ever.
func _announces(en: Enemy, pres: Dictionary, dist: float) -> bool:
	return not pres.is_empty() and dist <= float(pres["cue_radius"]) and (str(en.cfg.get("size_class", "")) in ["large", "giant"] or bool(pres.get("announce", false))) \
		and not en.is_aware_of_player() and int(en.get_meta("cues_given", 0)) < PRESENCE_CUES


func _boss_presence(from: Enemy, dist: float, radius: float, interval: float, delta: float) -> void:
	_presence_t -= delta
	if _presence_t > 0.0:
		return
	var closeness := 1.0 - clampf(dist / radius, 0.0, 1.0)
	_presence_t = interval * lerpf(1.3, 0.6, closeness)
	presence_cues += 1
	from.set_meta("cues_given", int(from.get_meta("cues_given", 0)) + 1)
	Sfx.play("breath_heavy", 0.3, lerpf(-16.0, -4.0, closeness))
	Fx.shake.emit(lerpf(0.01, 0.05, closeness), 0.6)


## Paikallaan seisovan vartijan heräämisetäisyyden kerroin pelaajan liikkumisen mukaan.
func _wake_factor() -> float:
	var g: Dictionary = DataDB.survival["territory"]
	if player.sneaking:
		return float(g.get("sneak_wake_mult", 0.55))
	var walk := float(DataDB.balance["player"]["walk_speed"])
	var run := float(DataDB.balance["player"]["run_speed"])
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	return 1.0 + float(g.get("runner_mult", 0.8)) * clampf((speed - walk) / maxf(run - walk, 0.1), 0.0, 1.0)


## Onko pelaaja pimeässä (pimeässä kehittyvät taidot kertyvät): ei lähellä valonlähdettä eikä ulkona päivänvalossa (kello 6–20).
func _is_dark_for(p: Player) -> bool:
	if p.near_light:
		return false
	if def.has("outdoor") and GameState.world != null:
		var h := Ecology.hour_of(GameState.world.play_seconds)
		return h < 6.0 or h >= 20.0
	return true


## A creature whose body sits inside the rock (a spider wandering under a half-metre overhang, a lizard in a crack) is lifted to the nearest open spot after three checks in a row; the player saw slag spiders "inside the walls" in r2.
var _embed_t := 0.0
var _embed_n: Dictionary = {}


func _tick_embedded(delta: float) -> void:
	if cave == null or cave.sdf == null:
		return
	_embed_t += delta
	if _embed_t < 1.5:
		return
	_embed_t = 0.0
	var live := {}
	for n in get_tree().get_nodes_in_group("enemies"):
		var en := n as Enemy
		if en == null or en.is_dead or en.dormant or not is_ancestor_of(en) or en._climb_t > 0.0:
			continue
		var id := en.get_instance_id()
		var at := en.global_position
		if en.body_radius > 0.8:
			continue
		var n_prev := int(_embed_n.get(id, 0))
		if cave.sdf.air(at + Vector3(0, 0.5, 0)) <= 0.35:
			if n_prev > 1:
				live[id] = n_prev - 1
			continue
		live[id] = n_prev + 1
		if int(live[id]) < 3:
			continue
		live.erase(id)
		var best := Vector3.INF
		var bd := INF
		for dx in range(-6, 7):
			for dz in range(-6, 7):
				for dy in range(-3, 5):
					var q := at + Vector3(dx, dy, dz) * 0.5
					var d := q.distance_to(at)
					if d < bd and cave.sdf.air(q) < -0.25 and cave.sdf.air(q + Vector3(0, 0.9, 0)) < -0.1:
						bd = d
						best = q
		if best != Vector3.INF:
			en.global_position = best
			if en._home.distance_to(at) < 5.0 and cave.sdf.air(en._home + Vector3(0, 0.5, 0)) > 0.0:
				en._home = best   # its home was in the rock too: otherwise it walks straight back
			en.velocity = Vector3.ZERO
	_embed_n = live



func _process(delta: float) -> void:
	if decor_only:
		return
	_update_blends()
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
	var world: WorldState = GameState.world
	_tick_collapse(delta)
	_tick_embedded(delta)
	if not _heads_linked and not _tribe_watches.is_empty():
		_heads_linked = true
		_link_giant_heads.call_deferred()
	if player != null:
		env.ambient_light_energy = maxf(ambient_floor, player.mod("night_vision") - float(DataDB.balance["world"].get("vision_floor", 0.0)))
		if _is_dark_for(player):
			Events.activity.emit("dark", delta)
	if player != null:
		# vahvojen yksilöiden läsnäolo tuntuu jo kaukaa (hengitys, värinä); lepäävä jättiläinen herää vasta aivan läheltä
		var nearest := INF
		var cue_from: Enemy = null
		var cue_r := 0.0
		var cue_i := 7.0
		for o in get_tree().get_nodes_in_group("enemies"):
			var en := o as Enemy
			if en == null or en.is_dead or not is_ancestor_of(en) or not (en.cfg.has("presence") or en.has_meta("statue")):
				continue
			var pres: Dictionary = en.cfg.get("presence", {})
			var d := en.global_position.distance_to(player.global_position)
			var wake := float(pres.get("wake_radius", 9.0))
			if en.has_meta("sentinel_id"):
				wake *= _wake_factor()   # vartijan ohi ei juosta: juokseminen herättää kauempaa, hiipimällä pääsee lähemmäs
			if en.has_meta("statue"):
				if en.guard_mode and HeirTrials.is_heir():
					continue   # the heir passes: the sleeping guardians stay kneeling (world/city/heir_trials.gd)
				var t: Dictionary = DataDB.survival["territory"]
				wake = float(t["statue_wake_m"]) * _wake_factor()
				if GameState.run != null and GameState.run.discovered.has("city_history"):
					wake *= float(t["statue_history_mult"])   # having read the whole history, the player knows how they listen
				if en.guard_mode:
					if GuardianHeart.behind(en, player.global_position):
						wake *= float(t.get("statue_behind_mult", 0.3))   # the guardians listen ahead of them: from behind one can creep close
					wake *= maxf(0.2, 1.0 - player.mod("guardian_hush"))   # a carried word stone: they take you for one of their own
			if en.dormant and d < wake and player.arrival_safe_t <= 0.0:
				en.wake()
				if en.is_giant:
					en.roar()
				Events.message.emit("[%s awakens.]" % str(en.cfg["name"]), "warn")
				Fx.shake.emit(0.2, 0.5)
				continue
			if not pres.is_empty() and d > float(pres["cue_radius"]) * 1.15:
				en.remove_meta("cues_given")   # left its ground: the next approach is announced again
			if d < nearest and _announces(en, pres, d):
				nearest = d
				cue_from = en
				cue_r = float(pres["cue_radius"])
				cue_i = float(pres["cue_interval_s"])
		if nearest < INF:
			_boss_presence(cue_from, nearest, cue_r, cue_i, delta)
	_live_population(world, delta)
	_hour_t += delta
	var sph := float(DataDB.ecology["clock"]["seconds_per_hour"])
	if _hour_t >= sph:
		_hour_t -= sph
		for r in Presence.roam_hour(world, id):
			_start_roamer(r, true)


## Kulkijat: pesän ulkopuoliset yksilöt, joilla on simulaation tapahtumasta syntynyt syy ja ankkuri.
## Pesättömät yksilöt (data: `wanderers`): ei pesää; kulkevat kotipisteestä reitin päähän ja takaisin. Kaatuneet muistetaan alueen tilassa.
## Laidunpaikka: seinässä kasvava kivi-aines (hohtava kristalliryhmä), purtuja kiven murusia ja pöly. Olento ruokailee täällä (läsnäolon syy), ja paikka kertoo sen jo ennen kuin sen näkee.
## Onko pisteen ympärillä (säde r, neljä kulmaa ja keskipiste) törmäyspinta alle 0,6 m päässä: pieni osa ei saa jäädä reunan yli ilmaan.
func _supported(f: Vector3, r: float) -> bool:
	var space := get_world_3d().direct_space_state
	for o in [Vector2.ZERO, Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)]:
		var q := PhysicsRayQueryParameters3D.create(f + Vector3(o.x, 0.3, o.y), f + Vector3(o.x, -0.6, o.y), 1)
		if space.intersect_ray(q).is_empty():
			return false
	return true


func _grazing_site(pos: Vector3) -> void:
	var lp := _crystal(pos, Color(0.45, 0.65, 1.0))
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.7, 1.0)
	l.light_energy = 1.2
	l.omni_range = 7.0
	l.shadow_enabled = false
	l.position = lp
	l.add_to_group("light_sources")
	add_child(l)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 13.0 + pos.z * 7.0))
	for i in 7:
		var f := floor_physical(pos.x + rng.randf_range(-2.8, 2.8), pos.z + rng.randf_range(-2.8, 2.8), pos.y + 1.5)   # laidunpaikan korkeuden vihje: floor_at löysi ylemmän kerroksen (kivet leijuivat)
		if f.y == -INF or absf(f.y - pos.y) > 3.0:
			continue
		if not _supported(f, 0.4):
			continue   # reunalla tai ilman törmäyspintaa (SDF ja verkko eroavat ohuessa piirteessä): kivi jäisi osin ilmaan
		var m := PropKit.make("pebble", rng, rng.randf_range(0.25, 0.7), "width")
		add_child(m)
		m.position = f + Vector3(0, 0.02, 0)
		m.rotation.y = rng.randf() * TAU


var _wander_taken: Array = []


## Kulkijan kotipiste: tilan oikea lattia (ei kuoppa tai syvempi taso): lattia saa poiketa tilan lattiakorkeudesta enintään 1,3 m, muuten kokeillaan viereisiä pisteitä.
## (F8 13:48:04: kaksi kulkijaa syntyi kuoppaan eivätkä päässeet sieltä pois.)
## Varattu kulkijan kohta lähellä (vaakasuunnassa alle 2 m ja samassa kerroksessa: tornin kerrokset ovat päällekkäin, 6.12.2026).
func _taken_near(x: float, y: float, z: float) -> bool:
	return _wander_taken.any(func(t: Vector3) -> bool: return Vector2(t.x, t.z).distance_to(Vector2(x, z)) < 2.0 and (is_inf(y) or is_inf(t.y) or absf(t.y - y) < 3.0))


## The spot itself, or the nearest free floor around it when another traveller already stands there.
func _free_near(at: Vector3) -> Vector3:
	if not _taken_near(at.x, at.y, at.z):
		return at
	for r in [2.2, 3.5]:
		for k in 8:
			var a := TAU * k / 8.0
			var f := floor_physical(at.x + cos(a) * r, at.z + sin(a) * r, at.y + 1.5)
			if f.y != -INF and absf(f.y - at.y) < 1.0 and _solid_under(f) and not _taken_near(f.x, f.y, f.z) and not _near_arrival(f, ARRIVAL_CLEAR):
				return f
	return at


## Kulkijan tilan odotettu lattiakorkeus (salin keskipiste - 3,2), tai INF, jos tilaa ei ole.
func _space_floor_y(w: Dictionary) -> float:
	var spaces: Dictionary = def.get("spaces", {})
	if spaces.has(str(w.get("space", ""))):
		return float(spaces[str(w["space"])]["hall"][1]) - 3.2
	return INF


func _wander_floor(w: Dictionary, x: float, z: float) -> Vector3:
	if forest != null and forest.owns_world(x, z):
		return floor_at(x, z) + Vector3(0, 0.6, 0)   # kahden metrin ruudukko voi olla korkeusfunktiota ylempänä
	var spaces: Dictionary = def.get("spaces", {})
	if spaces.has(str(w.get("space", ""))):
		var hall: Array = spaces[str(w["space"])]["hall"]
		var expected := float(hall[1]) - 3.2
		for centre in [Vector2(x, z), Vector2(float(hall[0]), float(hall[2]))]:   # jos oman kohdan ympäristössä ei ole kelvollista lattiaa, haetaan salin keskeltä
			for flat in [true, false]:   # ensin tasainen kohta: jyrkällä rinteellä seinän vieressä seisova olento painui kallion pintaan (test_spawns 5.12.)
				for o in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(3, 3), Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5), Vector2(7, 0), Vector2(-7, 0), Vector2(0, 7), Vector2(0, -7)]:
					var f := floor_physical(centre.x + o.x, centre.y + o.y, expected + 3.0)   # törmäyspinta: SDF näkee ohuen kielekkeen, jota verkossa ei ole (10.12.: kulkija jäi ilmaan 2 m lattian yläpuolelle)
					if f.y != -INF and absf(f.y - expected) < 1.3 and _solid_under(f) and not _taken_near(f.x, f.y, f.z) and (not flat or _flat_spot(f, 0.6, 0.25)):
						return f   # ei toisen kulkijan valmiiksi varaamaan kohtaan (kapeassa tilassa kaksi kulkijaa päätyi samaan lattiapisteeseen)
	return floor_at(x, z)


const ARRIVAL_CLEAR := 8.0   ## kulkija ei aloita tätä lähempänä siirtymän saapumispistettä


func _near_arrival(p: Vector3, r: float) -> bool:
	for tid in arrival:
		if Vector2(p.x, p.z).distance_to(Vector2((arrival[tid] as Vector3).x, (arrival[tid] as Vector3).z)) < r and absf(p.y - (arrival[tid] as Vector3).y) < 4.0:
			return true
	return false


func _spawn_wanderers(st: Dictionary) -> void:
	# Reserve the places of residents that were spawned before wanderers.
	_wander_taken.clear()
	for child in get_children():
		if child is Enemy and not child.is_dead:
			_wander_taken.append(child.global_position)
	var dead: Array = st.get("wanderers_dead", [])
	var arriving: Array = st.get("wanderers_arriving", [])
	for w in def.get("wanderers", []):
		await _slice("kulkija")
		if str(w["id"]) in dead or str(w["id"]) in arriving:
			continue   # kuollut tai vasta saapumassa (tulee siirtymän kautta, ks. arrive_wanderers)
		if not wanderer_present(w):
			continue
		var wx := float(w["pos"][0])
		var wz := float(w["pos"][1])
		var spread_n := 0
		var sp_y := _space_floor_y(w)
		while spread_n < 8 and _taken_near(wx, sp_y, wz):
			spread_n += 1   # kaksi kulkijaa ei saa syntyä päällekkäin: päällekkäiset kapselit työnsivät pienemmän lattian läpi (F8 13:48:04)
			wx = float(w["pos"][0]) + cos(float(spread_n) * 2.4) * 2.2 * float(spread_n)
			wz = float(w["pos"][1]) + sin(float(spread_n) * 2.4) * 2.2 * float(spread_n)
		if Community.keeps_away(GameState.world, str(w["species"]), str(w["id"]), Vector2(wx, wz)):
			continue   # oman leirin metsästys on harventanut riistan tältä seudulta
		var home := _wander_floor(w, wx, wz)
		var goal := floor_at(float(w["route"][0][0]), float(w["route"][0][1]))
		if home.y == -INF or goal.y == -INF:
			_wander_taken.append(home if home.y != -INF else Vector3(wx, sp_y, wz))
			continue
		goal = _reachable_goal(home, goal, str(w["species"]))   # reittipiste, johon lajin kokoluokan verkko oikeasti vie (muuten olento jää seisomaan reitin päähän)
		var legs: Array = [goal]   # lisäpisteet (`route` on useampi piste): kulkija käy ne järjestyksessä
		for ri in range(1, (w["route"] as Array).size()):
			var gx := floor_at(float(w["route"][ri][0]), float(w["route"][ri][1]))
			if gx.y != -INF:
				legs.append(_reachable_goal(home, gx, str(w["species"])))
		var e := Enemy.new()
		e.monster_id = str(w["species"])
		e.region_id = id
		e.is_wanderer = true
		e.rare = float(absi(hash(str(w["id"]) + id + str(GameState.world.world_seed if GameState.world != null else 0))) % 1000) / 1000.0 < float(DataDB.balance["world"]["rare_chance"])
		e.wander_id = str(w["id"])
		e.nest_pos = home
		e.route = legs
		e.set_presence(str(w.get("reason", "patrol")), home)
		if w.has("temper"):
			e.set_meta("temper", str(w["temper"]))
		for tw in w.get("tempers", []):   # luonne tarinan mukaan: ensimmäinen voimassa oleva [{when, temper}]
			if GameState.run != null and Conditions.evaluate(tw["when"], GameState.run.ctx()):
				e.set_meta("temper", str(tw["temper"]))
				break
		if bool(w.get("stay", false)):   # pysyy kotipaikallaan (puhuvat hahmot, vartiopaikat): ei reittiä
			e.route = []
			e.post = home
			var hall: Array = (def.get("spaces", {}) as Dictionary).get(str(w.get("space", "")), {}).get("hall", [])
			e.post_look = Vector3(float(hall[0]), home.y, float(hall[2])) if hall.size() >= 3 else home + Vector3(0, 0, 1)
		if bool(w.get("dormant", false)):   # stands like a statue until someone comes near
			_lay_asleep(e)
		if w.has("madness"):
			e.set_meta("madness", float(w["madness"]))   # selkeys kerroksittain (core/madness.gd)
		if w.has("kill_counter"):
			e.set_meta("kill_counter", str(w["kill_counter"]))   # GameState: tappo kasvattaa laskuria (dialogin ehdot)
		if w.has("kill_story"):
			e.set_meta("kill_story", w["kill_story"])   # what this one carries: {story, message}, gained when the player kills it
		var start := home
		if not bool(w.get("stay", false)) and _near_arrival(home, ARRIVAL_CLEAR):
			start = _free_near(goal)   # kulkija aloittaa reittinsä toisesta päästä: saapuva pelaaja ei laskeudu sen viereen (yötyö 4.12.: isku 1,6 s saapumisesta)
		_wander_taken.append(start)   # where it really starts, so that later travellers keep clear of it
		e.position = start + Vector3(0, 0.1, 0)
		add_child(e)
		if w.has("talk"):   # puhuttava hahmo (data/dialogue.json)
			var talk := DialogueTrigger.new()
			talk.dialogue_id = str(w["talk"]["dialogue"])
			talk.speaker = str(w["talk"]["name"])
			talk.position = Vector3(0, 0.9, 0)
			e.add_child(talk)
		for gs in w.get("grazing", []):
			_grazing_site(Vector3(float(gs[0]), home.y + 1.2, float(gs[1])))


## Kulkijan läsnäolon ehdot (ulkomaailman tapahtumat): `when` (ehtokieli, esim. tarinan merkit), `hours` [alku, loppu] vuorokauden tunteina
## (yli puolenyön, jos alku > loppu) ja `chance` (maailman siemenen mukaan pysyvä arvonta: sama maailma, sama tie).
static func wanderer_present(w: Dictionary) -> bool:
	if w.has("when") and GameState.run != null and not Conditions.evaluate(w["when"], GameState.run.ctx()):
		return false
	if w.has("hours") and GameState.world != null:
		var h := fmod(float(GameState.world.game_hours), 24.0)
		var a := float(w["hours"][0])
		var b := float(w["hours"][1])
		if (a <= b and (h < a or h >= b)) or (a > b and h < a and h >= b):
			return false
	if w.has("chance"):
		var sd := int(GameState.world.world_seed) if GameState.world != null else 0
		if float(absi(hash(str(w.get("chance_key", w["id"])) + "|" + str(sd))) % 1000) / 1000.0 >= float(w["chance"]):   # chance_key: ryhmä arpoo yhdessä (tien tapahtuma)
			return false
	return true


## Uudelleenasutus: odottavat tulijat astuvat alueelle siirtymän kautta, kun pelaaja on kaukana eikä näe paikkaa. Jos sopivaa hetkeä ei ole, tulija odottaa seuraavaan tuntiin.
func arrive_wanderers() -> void:
	var st: Dictionary = GameState.world.region(id)
	var arr: Array = st.get("wanderers_arriving", [])
	if arr.is_empty() or arrival.is_empty():
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var min_d := float(DataDB.ecology["resettle"]["min_dist_from_player"])
	for wid in arr.duplicate():
		var w := {}
		for x in def.get("wanderers", []):
			if str(x["id"]) == str(wid):
				w = x
		if w.is_empty():
			arr.erase(wid)
			continue
		var best := Vector3.INF
		var best_d := -1.0
		for tid in arrival:
			var p: Vector3 = arrival[tid]
			var d := p.distance_to(pl.global_position) if pl != null else 999.0
			if d > best_d:
				best_d = d
				best = p
		if best == Vector3.INF or best_d < min_d:
			continue   # pelaaja liian lähellä: ei ilmesty näkökenttään
		var goal := floor_at(float(w["route"][0][0]), float(w["route"][0][1]))
		if goal.y == -INF:
			arr.erase(wid)
			continue
		var e := Enemy.new()
		e.monster_id = str(w["species"])
		e.region_id = id
		e.is_wanderer = true
		e.wander_id = str(w["id"])
		e.nest_pos = best
		e.route = [goal]
		e.set_presence("migration", best)
		e.position = best + Vector3(0, 0.1, 0)
		add_child(e)
		arr.erase(wid)
	st["wanderers_arriving"] = arr
	_link_groups(false)


## Kohtaamisryhmät (data/organization.json regions.<id>.groups): kulkijat liitetään johtajaansa. Alussa seuraaja aloittaa paikaltaan
## johtajan vierestä; myöhemmin saapuva liittyy vain, jos johtaja elää (muuten kulkee omaa reittiään yksin).
func _link_groups(place: bool) -> void:
	var by_id := {}
	for o in get_children():
		var e := o as Enemy
		if e != null and not e.is_dead and e.wander_id != "":
			by_id[e.wander_id] = e
	for g in Organization.groups_of(id):
		var head: Enemy = by_id.get(str(g["leader"]), null)
		var kind := str(g.get("behavior", "patrol"))
		if head != null:
			head.group_id = str(g["id"])
			head.group_kind = kind
			head.group_head = true
		var idx := 0
		for mid in g.get("members", []):
			var m: Enemy = by_id.get(str(mid), null)
			if m == null:
				continue
			m.group_id = str(g["id"])
			m.group_kind = kind
			m.group_slot = Organization.slot(kind, idx)
			idx += 1
			if head == null or m.group_leader == head:
				continue
			m.group_leader = head
			if place and m.is_inside_tree() and head.is_inside_tree():
				var p := m._group_slot_pos()
				var f := floor_physical(p.x, p.z, head.global_position.y + 1.5)
				if f.y != -INF and absf(f.y - head.global_position.y) < 1.5 and _solid_under(f):
					m.global_position = f + Vector3(0, 0.1, 0)
					m.nest_pos = f


func _spawn_roamers(st: Dictionary) -> void:
	for r in st.get("roamers", []):
		if not bool(r.get("away", false)):
			_start_roamer(r, false)


func _start_roamer(r: Dictionary, convert_resident: bool, at: Variant = null) -> Enemy:
	var src := GameState.world.nest(id, str(r["source"]))
	if src.is_empty():
		return null
	var nest_p := Vector3(src["pos"][0], src["pos"][1], src["pos"][2])
	var e: Enemy = null
	if convert_resident:
		for c in _live.get(str(r["source"]), []):
			if not is_instance_valid(c):
				continue
			var ce := c as Enemy
			if ce != null and not ce.is_dead and not ce.is_guard and not ce.is_leader:
				e = ce
				(_live[str(r["source"])] as Array).erase(c)
				break
	if e == null:
		e = Enemy.new()
		e.monster_id = str(r["species"])
		e.region_id = id
		e.position = ((at as Vector3) if at != null else nest_p + Vector3(1.5, 0.0, 0.0)) + Vector3(0, 0.1, 0.0)
		add_child(e)
	e.nest_id = ""
	e.route = []
	e.roamer_id = str(r["id"])
	e._home = e.global_position
	var anchor := Vector3(r["anchor"][0], r["anchor"][1], r["anchor"][2])
	# a roamer's anchor can be a nest that cannot be walked to (the top of a shaft): shaft nests are approached at the shaft base, anything else at the nearest point the species' nav mesh reaches (7.12.2026: skeletons stood at the shaft mouth)
	for dn in DataDB.region_def(id).get("nests", []):
		var dd: Dictionary = dn.get("den", {})
		if str(dd.get("kind", "")) == "shaft" and Vector2(float(dn["pos"][0]) - anchor.x, float(dn["pos"][2]) - anchor.z).length() < 1.0:
			var bs: Array = dd["base"]
			var bf := floor_near(float(bs[0]), float(bs[1]), float(dd.get("base_y", anchor.y)) + 1.5)
			if bf.y != -INF:
				anchor = bf
	anchor = _reachable_goal(e.global_position if e.is_inside_tree() else e.position, anchor, e.monster_id)
	e.set_presence(str(r["reason"]), anchor)
	e.state = Enemy.S.IDLE
	e._t = 0.1
	e.presence_done.connect(_on_roamer_done)
	return e


func _on_roamer_done(e: Enemy) -> void:
	for r in GameState.world.region(id).get("roamers", []):
		if str(r["id"]) == e.roamer_id:
			r["away"] = true
	if is_instance_valid(e):
		e.queue_free()


## Pesien populaatio elää tässä alueessa: syntymät ja uusien asukkaiden ilmestyminen pesille (kun pelaaja ei katso).
func _live_population(world: WorldState, delta: float) -> void:
	var cfg: Dictionary = DataDB.ecology
	var sph := float(cfg["clock"]["seconds_per_hour"])
	for n in world.region(id)["nests"]:
		if bool(n["destroyed"]) or str(n.get("status", "")) == "abandoned":
			continue
		var info := Ecology.species(str(n["species"]))
		var bph := float(n.get("birth_rate", info.get("birth_per_hour", 0.0)))
		var pop := float(n["pop"])
		var cap := float(n["cap"])
		if bph > 0.0:
			var rate := bph * maxf(pop, 1.0) * maxf(0.0, 1.0 - pop / cap)
			n["birth_accum"] = float(n["birth_accum"]) + rate * delta / sph
			if float(n["birth_accum"]) >= 1.0:
				n["birth_accum"] = float(n["birth_accum"]) - 1.0
				n["pop"] = minf(cap, pop + 1.0)
		# Näkymättömiin syntyvät asukkaat ilmestyvät pesälle vain, kun pelaaja on kaukana
		var nid := str(n["id"])
		if int(floor(float(n["pop"]))) > _live_count(nid) and player != null:
			var np := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
			if player.global_position.distance_to(np) >= float(cfg["nest"]["spawn_min_player_dist"]):
				if not _live.has(nid):
					_live[nid] = []
				_spawn_resident(n, _live_count(nid) + int(n["guards"]))



func _spawn_landmarks() -> void:
	var i := 0
	for lm in def.get("landmarks", []):
		await _slice("maamerkki")
		var node := Landmark.new()
		node.kind = str(lm["kind"])
		node.inspect_id = str(lm.get("discovery", ""))
		node.glow = lm.get("glow", {})
		if node.inspect_id != "":
			node.discovery_id = id + ":" + node.inspect_id
		node.seed_v = hash(id) + i
		node.ground_hint = Callable(self, "floor_near")
		var p := floor_at(float(lm["pos"][0]), float(lm["pos"][1]))
		if lm.has("y"):
			p = floor_near(float(lm["pos"][0]), float(lm["pos"][1]), float(lm["y"]) + 3.0)
			node.ground = Callable(self, "floor_near").bind(float(lm["y"]) + 3.0)
		else:
			node.ground = Callable(self, "floor_at")
		if p.y == -INF:
			continue
		node.position = p - Vector3(0, 0.03, 0)
		add_child(node)
		i += 1


## Lepääjän luo saapuu vieras: lähtöpesän populaatio pienenee, vieraalla on läsnäolon syy ja ankkuri (pelaajan paikka).
func _on_rest_visitor(pos: Vector3, source: Dictionary, close: bool) -> void:
	if decor_only or GameState.world == null:
		return
	var world: WorldState = GameState.world
	var nest := world.nest(id, str(source.get("nest_id", "")))
	if nest.is_empty() or bool(nest["destroyed"]) or float(nest["pop"]) < 1.0 or not Presence.reasons().has(str(source.get("reason", ""))):
		return
	var rcfg: Dictionary = DataDB.survival["rest"]
	var dist := float(rcfg["visitor_distance"]) * (0.5 if close else 1.0)
	var spot: Variant = null
	for k in 12:
		var a := TAU * float(k) / 12.0 + GameState.rng.randf() * 0.4
		var g := floor_near(pos.x + cos(a) * dist, pos.z + sin(a) * dist, pos.y + 2.0)
		if g.y != -INF and absf(g.y - pos.y) < 2.5:
			spot = g
			break
	if spot == null:
		return
	nest["pop"] = float(nest["pop"]) - 1.0
	var r := {"id": world.new_id(), "species": str(nest["species"]), "reason": str(source["reason"]), "event": "rest",
		"anchor": [pos.x, pos.y, pos.z], "source": str(nest["id"]), "ttl": float(rcfg["ttl_hours"]), "away": false}
	var roamers: Array = world.region(id).get("roamers", [])
	roamers.append(r)
	world.region(id)["roamers"] = roamers
	var e := _start_roamer(r, false, spot)
	if e != null:
		e.hunt_player()

