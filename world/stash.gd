class_name Stash
extends LootChest
## Kätkö ilman kassia ja valoa (data/stashes.json): kivenalusta, jäännökset, kaivettava maa, siirrettävä laatta tai pienen raadonkerääjän
## aarreläjä polun päässä (tyyli `traces`: pudonneiden pikkutavaroiden jono näkyy aina; 7.12.2026 käyttäjä: tarkkailulla paljastuvat jalanjäljet
## olivat typerä kätkö). Sisältö kuten arkussa (alueen tila); pienet löydöt käyttävät omaa paikallista sisältöään. Kehote näkyy vain aivan
## läheltä ja kohti katsottaessa. Ainutkertainen kätkö (`egg`, data/stashes.json `eggs`): oma pieni kohtaus osista, omat tekstit (7.12.2026
## käyttäjä: osa kätköistä pääsiäismunien kaltaisia, ei kaikki).

var style := "niche"
var sure_gear := false      # pesän löytö: aina varuste (muissa pienissä löydöissä joskus)
var small_find := ""        # tutkimuspalkinnon tunnus (ei alueen arkkulistassa): sisältö on kiviä ja joskus varuste
var gear_tier := 1
var egg := ""               # ainutkertainen kätkö: data/stashes.json eggs.<id> (osat ja tekstit)
var _look: Node3D


static func cfg() -> Dictionary:
	return DataDB.stashes


static func style_cfg(s: String) -> Dictionary:
	return cfg()["styles"][s]


## Tämän kätkön asetukset: ainutkertaisen kätkön omat tekstit ja ajat tyylin oletusten päällä.
func _scfg() -> Dictionary:
	if egg == "":
		return style_cfg(style)
	var base: Dictionary = style_cfg("niche").duplicate()
	base.merge(cfg()["eggs"][egg], true)
	return base


## Painotettu tyylin valinta; siemen määrää.
static func pick_style(table: String, seed_v: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var w: Dictionary = cfg()[table]
	var total := 0.0
	for k in w:
		total += float(w[k])
	var roll := rng.randf() * total
	for k in w:
		roll -= float(w[k])
		if roll <= 0.0:
			return str(k)
	return str(w.keys()[0])


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("stashes")
	reach = float(cfg()["reach"])
	label = str(_scfg().get("label", label)) if small_find != "" or egg != "" else label
	if small_find != "":
		kind = "cache"
	_settle_flat()
	_look = Node3D.new()
	add_child(_look)
	_build(false)


## Kätkö siirretään lähimpään tasaiseen kohtaan (enintään 1,6 m): rinteessä kasat leijuivat puoliksi. Sama maasto antaa aina saman paikan.
func _settle_flat() -> void:
	var region := get_parent() as Region
	if region == null or not is_inside_tree():
		return
	var base := global_position
	var best := base
	var best_score := _slope_at(region, base)
	if best_score <= 0.12:
		return   # jo tasaisella
	for r in [0.6, 1.1, 1.6]:
		for k in 8:
			var a := TAU * float(k) / 8.0
			var at := base + Vector3(cos(a), 0.0, sin(a)) * float(r)
			var g := _ray_floor(region, at.x, at.z, base.y + 1.0)
			if g.y == -INF or absf(g.y - base.y) > 0.7:
				continue
			var score := _slope_at(region, g) + float(r) * 0.04
			if score < best_score:
				best_score = score
				best = g
	var f := region.floor_physical(best.x, best.z, base.y + 1.0)
	global_position = Vector3(best.x, f.y if f.y != -INF else best.y, best.z)


## Lattia suoraan säteellä `top`-korkeudelta 2 m alas. Kaikki kätkön kyselyt hyväksyvät vain alle 0,8 m:n poikkeaman, joten SDF-lattiahakua
## (Region.floor_physical, noin 1 ms/kutsu) ei tarvita; satoja kyselyjä per kätkö teki alueen latauksesta 3–4 s hitaamman (yötyö 4.12.).
func _ray_floor(region: Region, x: float, z: float, top: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - 2.0, z), 1)
	q.hit_back_faces = false
	var hit := region.get_world_3d().direct_space_state.intersect_ray(q)
	return Vector3(x, -INF, z) if hit.is_empty() else Vector3(x, (hit["position"] as Vector3).y, z)


## Suurin korkeusero 0,7 m säteellä (m).
func _slope_at(region: Region, at: Vector3) -> float:
	var worst := 0.0
	for k in 8:
		var a := TAU * float(k) / 8.0
		var g := _ray_floor(region, at.x + cos(a) * 0.7, at.z + sin(a) * 0.7, at.y + 1.0)
		worst = maxf(worst, 1.5 if g.y == -INF else absf(g.y - at.y))
	return worst


func holds_map() -> bool:
	if small_find != "" or GameState.world == null:
		return false
	return contents().any(func(it: Dictionary) -> bool: return str(it.get("kind", "")) == "key" and str(it.get("id", "")) == "map")


func _is_found() -> bool:
	if small_find == "":
		return opened
	return GameState.world != null and small_find in (GameState.world.region(region_id).get("found", []) as Array)


## Kehote vain, kun pelaaja katsoo kohti (tähtäin suunnilleen kätkössä).
func visible_to(player: Node3D) -> bool:
	var p := player as Player
	if p == null:
		return true
	var to := global_position - p.global_position
	to.y = 0.0
	return to.length() < 0.9 or p.forward().dot(to.normalized()) > 0.45


## Pienen löydön sisältö säilyy alueen tilassa (`finds`), jotta jätetyt tavarat voi hakea myöhemmin.
func contents() -> Array:
	if small_find == "":
		return super.contents()
	if GameState.world == null:
		return _local_contents
	var st: Dictionary = GameState.world.region(region_id)
	var finds: Dictionary = st.get("finds", {})
	return finds.get(small_find, _local_contents)


func prompt() -> String:
	if small_find != "":
		if not _is_found():
			return str(_scfg()["prompt"])
		var left := contents().size()
		return "[E] Search again (%d)" % left if left > 0 else ""
	if not opened:
		return str(_scfg()["prompt"])
	var n := contents().size()
	return "[E] Search again (%d)" % n if n > 0 else ""


## Pito-aika sekunteina (0 = heti). Laatta: pienet muodot hitaammin, suuret nopeammin.
func hold_time(player: Player) -> float:
	var sc := _scfg()
	var t := float(sc["hold_s"])
	if bool(sc.get("by_size", false)):
		t /= clampf(player._form_scale(), 0.66, 2.0)
	return 0.0 if opened or _is_found() else t


func interact(player: Node) -> void:
	var p := player as Player
	var t := hold_time(p) if p != null else 0.0
	if t > 0.0 and not p.holding_done(self):
		p.start_hold(self, t)
		return
	_open(p)


func _open(player: Player) -> void:
	var sc := _scfg()
	var first := not opened and not _is_found()
	if first:
		_noise(interaction_noise(player))
		Events.message.emit(str(sc["found"]), "highlight")
	if small_find != "":
		if first:
			_fill_small()
		opened = true
		_build(true)
		if not contents().is_empty():
			Events.loot_opened.emit(self)   # sama ikkuna kuin arkuilla: pelaaja näkee ja poimii itse
		return
	super.interact(player)


## Pieni löytö: kiviainesta ja joskus varuste. Mitään ei lisätä reppuun ennen kuin pelaaja ottaa sen.
func _fill_small() -> void:
	if GameState.run == null or GameState.world == null:
		return
	var st: Dictionary = GameState.world.region(region_id)
	if not st.has("found"):
		st["found"] = []
	(st["found"] as Array).append(small_find)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(small_find + "loot")
	var list: Array = [{"kind": "item", "id": "mineral", "count": rng.randi_range(2, 3)}]
	if sure_gear or rng.randf() < 0.35:
		list.append({"kind": "equip", "id": RegionGen.pick_equipment(rng, gear_tier)})
	if not st.has("finds"):
		st["finds"] = {}
	(st["finds"] as Dictionary)[small_find] = list
	var run := GameState.run
	run.add_xp(float(DataDB.balance["progression"]["discovery_xp_object"]), "Stash")   # löydetyt tavarat: pienin taso
	run.add_counter("discoveries", 1.0)
	run.add_counter("secrets_found", 1.0)
	Sfx.play("chest_open", 0.2, -8.0)


func interaction_noise(player: Player) -> float:
	var sc := _scfg()
	var radius := float(sc["noise"])
	if player != null and bool(sc.get("noise_by_size", false)):
		radius *= clampf(player._form_scale(), 0.66, 2.0)
	return radius


func work_noise(player: Player) -> void:
	_noise(interaction_noise(player))
	Sfx.play("step_stone", 0.2, -4.0)
	var sc := _scfg()
	if sc.has("shake"):
		Fx.shake.emit(float(sc["shake"]), 0.3)


func _noise(radius: float) -> void:
	GameState.note_noise(global_position)
	Awareness.broadcast(get_tree(), "noise", global_position, self, "", radius)


## LootChest kutsuu tätä avatessa: vaihdetaan avattu ulkoasu.
func show_opened() -> void:
	opened = true
	if _look != null:
		_build(true)


# --- Ulkoasu ----------------------------------------------------------------------------

const EARTH := Color(0.30, 0.21, 0.13)
const EARTH_DARK := Color(0.07, 0.048, 0.033)


## Lattian korkeus paikallisessa pisteessä (m kätkön juuresta): maasto törmäyspinnasta, ilman aluetta 0.
func _ground(local: Vector3) -> float:
	var region := get_parent() as Region
	if region == null or not is_inside_tree():
		return 0.0
	var w := global_transform * local
	var g := _ray_floor(region, w.x, w.z, global_position.y + 0.9)
	if g.y == -INF or absf(g.y - global_position.y) > 0.8:
		return 0.0
	return g.y - global_position.y


## Maastoa myötäilevä multaläikkä: reunat lattiassa, korkeus `profile` (säde 0..1 -> m). Ei leiju eikä leikkaudu rinteessäkään.
func _patch(center: Vector3, radius: float, profile: Callable, color: Color, rng: RandomNumberGenerator, rough := 0.025, name_s := "") -> MeshInstance3D:
	const RINGS := 6
	const SEG := 18
	var pts: Array = []
	var edge: Array[float] = []
	for s_i in SEG:
		edge.append(rng.randf_range(0.82, 1.15))   # epäsäännöllinen reuna
	for r_i in RINGS + 1:
		var ring: Array = []
		var f := float(r_i) / float(RINGS)
		for s_i in SEG:
			var a := TAU * float(s_i) / float(SEG)
			var p := center + Vector3(cos(a), 0.0, sin(a)) * radius * f * edge[s_i]
			var h: float = profile.call(f)
			if r_i > 0 and r_i < RINGS:
				h += rng.randf_range(-rough, rough)
			p.y = _ground(p) + h + (0.004 if r_i == RINGS else 0.012)
			var shade := rng.randf_range(0.72, 1.18)
			# reuna häipyy maahan: ei kovareunaista läiskää
			ring.append([p, Color(color.r * shade, color.g * shade, color.b * shade, color.a * (1.0 - smoothstep(0.55, 1.0, f)))])
		pts.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r_i in RINGS:
		for s_i in SEG:
			var n_i := (s_i + 1) % SEG
			for tri in [[pts[r_i][s_i], pts[r_i + 1][s_i], pts[r_i + 1][n_i]], [pts[r_i][s_i], pts[r_i + 1][n_i], pts[r_i][n_i]]]:
				if (tri[0][0] as Vector3).is_equal_approx(tri[2][0]):
					continue
				for v in tri:
					st.set_color(v[1])
					st.add_vertex(v[0])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	m.material_override = mat
	if name_s != "":
		m.name = name_s
	_look.add_child(m)
	return m


func _prop(role: String, rng: RandomNumberGenerator, size: float, pos: Vector3, yaw := 0.0, stretch := Vector3.ONE) -> Node3D:
	var n := PropKit.make(role, rng, size, "width", stretch)
	_look.add_child(n)
	n.position = pos + Vector3(0, _ground(pos), 0)
	n.rotation.y = yaw
	return n


## Irtonaiset multakokkareet: antavat kummulle muodon ja varjot.
func _clods(rng: RandomNumberGenerator, center: Vector3, radius: float, height: float, count: int, size: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = EARTH
	mat.roughness = 1.0
	for i in count:
		var f := sqrt(rng.randf())
		var a := rng.randf() * TAU
		var at := center + Vector3(cos(a), 0.0, sin(a)) * radius * f
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := size * rng.randf_range(0.55, 1.35)
		sm.radius = r
		sm.height = r * 1.5
		sm.radial_segments = 5
		sm.rings = 2
		m.mesh = sm
		m.material_override = mat
		m.position = at + Vector3(0, _ground(at) + height * (1.0 - f * f) + r * 0.15, 0)
		m.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, rng.randf() * 3.0)
		_look.add_child(m)


## Pikkukivet kehälle (säde r), osa uponneena maahan.
func _rim(rng: RandomNumberGenerator, center: Vector3, r: float, count: int, size: float) -> void:
	for i in count:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(count)
		var at := center + Vector3(cos(a), 0.0, sin(a)) * r * rng.randf_range(0.85, 1.2)
		_prop("pebble", rng, size * rng.randf_range(0.6, 1.3), at + Vector3(0, -0.02, 0), rng.randf() * TAU)


## Pystyyn tökätty kepakko: joku merkitsi paikan.
func _stake(at: Vector3, height: float, lean: float) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.03
	c.height = height
	c.radial_segments = 6
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.13, 0.08)
	mat.roughness = 1.0
	m.material_override = mat
	m.position = at + Vector3(0, _ground(at) + height * 0.4, 0)
	m.rotation = Vector3(lean, 0.4, lean * 0.6)
	_look.add_child(m)


func _build(done: bool) -> void:
	for c in _look.get_children():
		_look.remove_child(c)
		c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d%s" % [region_id, world_id, small_find])
	if egg != "":
		_build_egg(done)
		return
	match style:
		"niche":
			# kallellaan oleva kivi, jonka alta pilkottaa ruukku
			var rock := _prop("rock", rng, 0.95, Vector3(0, 0.0, -0.18) if not done else Vector3(-0.75, 0.0, -0.4), 0.4, Vector3(1.0, 0.55, 0.85))
			rock.rotation.z = 0.28 if not done else -0.08
			if done:
				_patch(Vector3(0, 0, -0.1), 0.42, func(f: float) -> float: return 0.0, EARTH_DARK, rng, 0.0)
				_clods(rng, Vector3(0.1, 0, 0.1), 0.4, 0.0, 8, 0.035)
			else:
				_prop("sack", rng, 0.3, Vector3(0.18, -0.05, 0.2), 0.9)
			_rim(rng, Vector3.ZERO, 0.55, 5, 0.14)
		"remains":
			# kokoon lyyhistyneen kulkijan jäännökset ja hänen kantamuksensa
			_patch(Vector3.ZERO, 0.75, func(f: float) -> float: return 0.0, Color(EARTH_DARK, 0.75), rng, 0.004)
			var heap := Vector3(-0.15, -0.04, -0.12) if not done else Vector3(-0.4, -0.06, -0.2)
			_prop("bone_pile", rng, 0.55, heap, rng.randf() * TAU)
			for i in 4:
				var spread := 1.0 if not done else 1.5
				_prop("bone", rng, rng.randf_range(0.28, 0.4), Vector3(rng.randf_range(-0.4, 0.45), 0.0, rng.randf_range(-0.2, 0.45)) * spread, rng.randf() * TAU)
			if not done:
				_prop("sack", rng, 0.32, Vector3(0.22, -0.04, 0.12), -0.4)
			_rim(rng, Vector3.ZERO, 0.65, 4, 0.1)
		"dig":
			if done:
				# kaivettu kuoppa: tumma pohja, mullasta valli ja nostettu kasa vieressä
				_patch(Vector3.ZERO, 0.75, func(f: float) -> float: return 0.12 * clampf(1.0 - absf(f - 0.62) / 0.3, 0.0, 1.0), EARTH, rng, 0.02)
				_patch(Vector3.ZERO, 0.4, func(f: float) -> float: return 0.02, EARTH_DARK, rng, 0.0)
				_clods(rng, Vector3.ZERO, 0.55, 0.1, 14, 0.045)
				_patch(Vector3(0.85, 0, 0.25), 0.5, func(f: float) -> float: return 0.26 * (1.0 - f * f), EARTH, rng, 0.05)
				_clods(rng, Vector3(0.85, 0, 0.25), 0.4, 0.24, 18, 0.05)
			else:
				# tuore kumpu: pöyhittyä multaa, kiviä reunoilla ja merkkikeppi
				_patch(Vector3.ZERO, 0.8, func(f: float) -> float: return 0.26 * (1.0 - f * f), EARTH, rng, 0.05, "mound")
				_clods(rng, Vector3.ZERO, 0.55, 0.25, 30, 0.055)
				_rim(rng, Vector3.ZERO, 0.68, 8, 0.16)
				_stake(Vector3(-0.3, 0.12, -0.22), 0.65, 0.18)
		"slab":
			var off := Vector3(1.1, 0.0, 0.35) if done else Vector3.ZERO
			var slab := _prop("rock", rng, 1.6, off + Vector3(0, -0.05, 0), 0.3, Vector3(1.0, 0.3, 0.75))
			slab.rotation.z = 0.07
			if done:
				_patch(Vector3.ZERO, 0.7, func(f: float) -> float: return 0.008, EARTH_DARK, rng, 0.0)
				_clods(rng, Vector3.ZERO, 0.6, 0.0, 10, 0.04)
			_rim(rng, Vector3.ZERO, 0.9, 7, 0.18)
		"traces":
			# pienen raadonkerääjän aarreläjä: pudonneiden pikkutavaroiden jono (luunsiruja, kiviä) vie raapaistuun
			# koloon, jossa on kasa kaikenlaista sen raahaamaa; jono näkyy aina, ja tarkkaavainen pelaaja seuraa sitä itse
			var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			var side := dir.cross(Vector3.UP)
			for i in 7:
				var at := dir * (0.8 + i * 0.6) + side * rng.randf_range(-0.25, 0.25)
				var roll := rng.randf()
				var part := _prop("bone" if roll < 0.45 else "pebble", rng, rng.randf_range(0.1, 0.16) if roll >= 0.45 else rng.randf_range(0.16, 0.24), at, rng.randf() * TAU)
				part.set_meta("audit_skip", true)   # pienet pudonneet palat seuraavat maastoa eivätkä kuulu kätkön tilavuuteen
			_patch(Vector3.ZERO, 0.55, func(f: float) -> float: return 0.0, Color(EARTH_DARK, 0.85), rng, 0.0)
			_rim(rng, Vector3.ZERO, 0.6, 5, 0.13)
			if done:
				_clods(rng, Vector3.ZERO, 0.45, 0.0, 10, 0.035)
				_prop("bone", rng, 0.22, Vector3(0.45, 0, 0.3), rng.randf() * TAU)
			else:
				_prop("bone_pile", rng, 0.32, Vector3(0.0, -0.03, -0.05), rng.randf() * TAU)
				_prop("pebble", rng, 0.12, Vector3(0.2, 0.0, 0.18), rng.randf() * TAU)
				_prop("sack", rng, 0.2, Vector3(-0.2, 0.0, 0.18), rng.randf() * TAU)
				var cn := _prop("coin", rng, 0.09, Vector3(0.12, 0.01, -0.22), rng.randf() * TAU)
				cn.rotation.x = PI * 0.5   # kolikko makaa (malli seisoo syrjällään)


## Ainutkertainen kätkö datasta: osat {role, size, at [x,y,z], yaw, stretch, open: "hide"|"show"} kätkön paikallisissa koordinaateissa
## (y maan yläpuolella); "hide"-osat katoavat avattaessa (kansi, peite), "show"-osat näkyvät vasta avattuna.
func _build_egg(done: bool) -> void:
	var def: Dictionary = cfg()["eggs"][egg]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(egg)
	for pd in def.get("parts", []):
		var when := str(pd.get("open", ""))
		if (when == "hide" and done) or (when == "show" and not done):
			continue
		var at: Array = pd.get("at", [0, 0, 0])
		var st: Array = pd.get("stretch", [1, 1, 1])
		var n := _prop(str(pd["role"]), rng, float(pd["size"]), Vector3(float(at[0]), float(at[1]), float(at[2])), deg_to_rad(float(pd.get("yaw", 0.0))), Vector3(float(st[0]), float(st[1]), float(st[2])))
		if pd.has("tilt"):
			var tl: Array = pd["tilt"]
			n.rotation.x = deg_to_rad(float(tl[0]))
			n.rotation.z = deg_to_rad(float(tl[1]))
	if def.has("rim"):
		_rim(rng, Vector3.ZERO, float(def["rim"]), 6, 0.12)
	if def.has("patch"):
		_patch(Vector3.ZERO, float(def["patch"]), func(f: float) -> float: return 0.0, Color(EARTH_DARK, 0.8), rng, 0.0)
