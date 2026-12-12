class_name Outdoor
extends Node3D
## Ulkoalueen ympäristö: päivänvalo, metsä (puut), ruoho ja kylä. Rakennetaan alueen datasta (`outdoor`-kenttä)
## ja alueen siemenluvusta, joten tulos on joka kerta sama. Maasto itse tulee luolageneraattorin SDF:stä (maanpinta),
## tämä luokka lisää sen päälle kasvillisuuden (MultiMesh) ja rakennukset.

const NATURE := "res://assets/glTF/"
const MESHY := "res://assets/outdoor_meshy/"   # Meshy-mallit (data/outdoor_assets.json: koko, rooli, törmäys)
const GRASS := ["Grass_Wispy_Short", "Grass_Common_Short"]   ## vain matala ruoho (4.12.: korkeat tupsut ja saniaiset näyttivät pensasmatolta)
const FOREST_TREE := "ancient_broad_oak"   ## the old forest's own oak; the straight-trunked upright_oak grows among them
const SMALL := ["Bush_Common", "Bush_Common_Flowers", "Flower_3_Group", "Flower_4_Group", "Rock_Medium_1", "Rock_Medium_2", "Mushroom_Common"]

var sdf: CaveSdf
var cfg: Dictionary = {}
var rng := RandomNumberGenerator.new()
var ground_y := 14.0
var village_center := Vector2(1e6, 1e6)
var strip: ForestRoute   ## metsätie (Region._build_strip): kaistan maa korvaa luolakentän maan sen alueella; kylä on tien päässä
var village_radius := 0.0
var avoid: Array = []          # Vector2-pisteet, joiden ympäriltä kasvillisuus pidetään pois: [pos, säde]
var tree_points: Array = []    # puiden paikat (Vector2), testit ja reittitarkistus
var houses: Array = []         # kylän talojen jalanjäljet: {pos: Vector3, w: float, d: float, yaw: float}
var stats := {"trees": 0, "grass": 0, "small": 0, "houses": 0, "ms": 0}
var night_lights: Array = []    # kylän ovilyhdyt: syttyvät illalla (vuorokausi, _apply_hour)
var _sun_node: DirectionalLight3D
var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _sun_base := 1.5
var _sun_yaw := 38.0
var _clock_wait := 0.0
var camp_sites := {}            ## oman leirin ehdokaspaikat: id -> Vector2 (data: outdoor.sites kind camp_site)
var own_camp: OwnCamp
static var _mesh_cache: Dictionary = {}
static var _asset_defs: Dictionary = {}
static var _aabb_cache: Dictionary = {}
static var _foot_cache: Dictionary = {}


## Rakentaa ulkoalueen. `sdf`: alueen SDF, `cfg`: alueen outdoor-data, `seed_v`: siemen, `avoid_pts`: väistettävät pisteet.
func build(sdf_in: CaveSdf, cfg_in: Dictionary, seed_v: int, env: Environment, avoid_pts: Array = []) -> void:
	var t0 := Time.get_ticks_msec()
	sdf = sdf_in
	cfg = cfg_in
	rng.seed = seed_v
	ground_y = sdf.ground_y
	avoid = avoid_pts.duplicate()
	for b in cfg.get("bare", []):   # paljas kallio (vuori ja luolansuun olkapää): ei puita eikä ruohoa
		avoid.append([Vector2(float(b[0]), float(b[1])), float(b[2])])
	_sun(env)
	var t_sun := Time.get_ticks_msec() - t0
	var v: Dictionary = cfg.get("village", {})
	if not v.is_empty():
		village_center = Vector2(float(v["center"][0]), float(v["center"][1]))
		village_radius = float(v.get("radius", 16.0))
		_village(v)
	var parts := {"sun": t_sun, "village": Time.get_ticks_msec() - t0}
	_sites()
	_barrier()
	parts["sites"] = Time.get_ticks_msec() - t0
	_forest()
	parts["forest"] = Time.get_ticks_msec() - t0
	_grass()
	stats["ms"] = Time.get_ticks_msec() - t0
	stats["ms_parts"] = parts   # kertymä vaiheittain (rakennusajan seuranta)


# --- Valo ------------------------------------------------------------------------------

func _sun(e: Environment) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = float(cfg.get("sun_energy", 1.5))
	var sun_yaw := 38.0
	var rp: Array = cfg.get("route", {}).get("points", [])
	if rp.size() >= 2:
		# aurinko paistaa reitin suuntaan (valo pelaajan takaa): reitti on valoisa ja puiden varjot lankeavat eteen (suunnitelma O4)
		var dx := float(rp[rp.size() - 1][0]) - float(rp[0][0])
		var dz := float(rp[rp.size() - 1][1]) - float(rp[0][1])
		sun_yaw = rad_to_deg(atan2(-dx, -dz)) + 12.0
	sun.rotation_degrees = Vector3(-50, sun_yaw, 0)
	_sun_node = sun
	_sun_base = sun.light_energy
	_sun_yaw = sun_yaw
	_env = e
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.4, 0.72)
	sky_mat.sky_horizon_color = Color(0.7, 0.78, 0.86)
	sky_mat.ground_horizon_color = Color(0.55, 0.58, 0.55)
	sky_mat.ground_bottom_color = Color(0.2, 0.24, 0.2)
	sky_mat.sun_angle_max = 25.0
	_sky_mat = sky_mat
	var sky := Sky.new()
	sky.sky_material = sky_mat
	if e != null:
		e.background_mode = Environment.BG_SKY
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		e.ambient_light_energy = 0.9
		e.fog_light_color = Color(0.62, 0.7, 0.8)
		e.fog_density = 0.0025
		e.volumetric_fog_enabled = false


# --- Vuorokausi ------------------------------------------------------------------------
# Aurinko kiertää pelikellon mukaan (Ecology.hour_of; yö 21-5, data ecology.json clock): korkeus, väri ja voimakkuus, taivaan ja sumun sävy.
# Ympäristövalo tulee taivaasta (ambient_light_source = SKY), joten tumma taivas pimentää myös varjot. Kylän ovilyhdyt syttyvät hämärissä.

const SKY_DAY := [Color(0.22, 0.4, 0.72), Color(0.7, 0.78, 0.86)]       # [yläosa, horisontti]
const SKY_DUSK := [Color(0.2, 0.22, 0.42), Color(0.86, 0.58, 0.42)]
const SKY_NIGHT := [Color(0.025, 0.035, 0.08), Color(0.07, 0.09, 0.15)]
const SUN_DAY := Color(1.0, 0.93, 0.8)
const SUN_LOW := Color(1.0, 0.66, 0.42)
const MOON := Color(0.55, 0.64, 0.95)


## Air of the place the player is in (OpenBiomes.atmosphere): fog colour and density, sun tint. Eased so borders never snap.
var _air := {"fog": Color(0.62, 0.7, 0.8), "density": 0.0013, "sun": SUN_DAY}
var _air_target := {}
var _daylight_k := 1.0


func set_air(target: Dictionary, at_once := false) -> void:
	_air_target = target
	if at_once:
		_air = target.duplicate()
		_apply_air()


func _apply_air() -> void:
	if _env == null:
		return
	var fog: Color = _air["fog"]
	_env.fog_density = float(_air["density"])
	_env.fog_sky_affect = 0.45
	_env.fog_light_color = Color(0.06, 0.08, 0.13).lerp(fog, _daylight_k)


func _ease_air(delta: float) -> void:
	if _air_target.is_empty():
		return
	var k := 1.0 - exp(-delta * 0.9)
	_air["fog"] = (_air["fog"] as Color).lerp(_air_target["fog"], k)
	_air["sun"] = (_air["sun"] as Color).lerp(_air_target["sun"], k)
	_air["density"] = lerpf(float(_air["density"]), float(_air_target["density"]), k)
	_apply_air()


func _process(delta: float) -> void:
	_ease_air(delta)
	_clock_wait -= delta
	if _clock_wait > 0.0 or _sun_node == null or GameState.world == null:
		return
	_clock_wait = 0.5
	apply_hour(Ecology.hour_of(GameState.world.play_seconds))


## Päivänvalon määrä tunnilla h: 0 yöllä, 1 keskipäivällä (aurinko nousee 5 ja laskee 21).
static func daylight(h: float) -> float:
	if h < 5.0 or h >= 21.0:
		return 0.0
	return sin(PI * (h - 5.0) / 16.0)


func apply_hour(h: float) -> void:
	var el := daylight(h)
	var k := smoothstep(0.0, 0.35, el)          # 0 yö .. 1 täysi päivä
	var low := 1.0 - smoothstep(0.1, 0.45, el)  # matala aurinko: lämmin sävy
	if el > 0.0:
		var arc := (h - 5.0) / 16.0
		_sun_node.rotation_degrees = Vector3(-lerpf(8.0, 62.0, el), _sun_yaw + (arc - 0.5) * 90.0, 0.0)
		_sun_node.light_color = (_air["sun"] as Color).lerp(SUN_LOW, low)
		_sun_node.light_energy = lerpf(0.18, _sun_base, k)
	else:
		_sun_node.rotation_degrees = Vector3(-42.0, _sun_yaw + 150.0, 0.0)   # kuu: korkealla, eri suunnasta
		_sun_node.light_color = MOON
		_sun_node.light_energy = 0.18
	if _sky_mat != null:
		var dusk := (1.0 - k) * (1.0 if el > 0.0 else 0.0)
		var top: Color = (SKY_NIGHT[0] as Color).lerp(SKY_DAY[0], k).lerp(SKY_DUSK[0], dusk * 0.6)
		var hor: Color = (SKY_NIGHT[1] as Color).lerp(SKY_DAY[1], k).lerp(SKY_DUSK[1], dusk * 0.8)
		_sky_mat.sky_top_color = top
		_sky_mat.sky_horizon_color = hor
		_sky_mat.ground_horizon_color = hor.darkened(0.2)
		_sky_mat.ground_bottom_color = Color(0.2, 0.24, 0.2).lerp(Color(0.02, 0.03, 0.04), 1.0 - k)
	_daylight_k = k
	if not _air_target.is_empty():
		_apply_air()
	elif _env != null:
		_env.fog_light_color = Color(0.06, 0.08, 0.13).lerp(Color(0.62, 0.7, 0.8), k)
	var lit := k < 0.4
	for l in night_lights:
		if is_instance_valid(l):
			(l as OmniLight3D).visible = lit


# --- Apurit ----------------------------------------------------------------------------

## Lattiapiste (x, z) ulkoalueen maanpinnalta tai null, jos kohta ei ole avointa maata (kuilu, kallio, luolansuu).
func ground_at(x: float, z: float) -> Variant:
	if strip != null and strip.owns_world(x, z):
		return strip.ground_world(x, z)
	var top := ground_y + 14.0 + (sdf.hill_height(x, z) if not sdf.hills.is_empty() else 0.0)   # haku alkaa paikallisen kumpareen yläpuolelta (koko alueen korkein kumpare hidasti jokaista hakua)
	var y := sdf.floor_y(x, z, top, ground_y - 9.0, 0.5)
	if y == -INF or y < ground_y - 3.0:
		return null
	if sdf.air(Vector3(x, y + 9.0, z)) > 0.0:
		return null   # katto tai kalliotorni päällä
	return Vector3(x, y, z)


## Piste reitin varrella: t (0..1) reitin pituuden suhteen, side = sivuttaissiirtymä (m, + vasen/ - oikea).
func _route_point(t: float, side: float) -> Vector2:
	var pts: Array = cfg["route"]["points"]
	var total := 0.0
	for i in pts.size() - 1:
		total += Vector2(float(pts[i + 1][0]) - float(pts[i][0]), float(pts[i + 1][1]) - float(pts[i][1])).length()
	var d := t * total
	for i in pts.size() - 1:
		var a := Vector2(float(pts[i][0]), float(pts[i][1]))
		var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
		var l := a.distance_to(b)
		if d <= l or i == pts.size() - 2:
			var dir := (b - a).normalized()
			return a + dir * minf(d, l) + Vector2(-dir.y, dir.x) * side
		d -= l
	return Vector2.ZERO


## Etäisyys ulkoalueen reitin keskilinjaan (data: outdoor.route.points, suunnitelma O1); INF, jos reittiä ei ole.
func _route_dist(x: float, z: float) -> float:
	var pts: Array = cfg.get("route", {}).get("points", [])
	if pts.size() < 2:
		return INF
	var p := Vector2(x, z)
	var best := INF
	for i in pts.size() - 1:
		var a := Vector2(float(pts[i][0]), float(pts[i][1]))
		var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best


func _gentle(p: Vector3, min_up: float = 0.93) -> bool:
	if strip != null and strip.owns_world(p.x, p.z):
		return strip.normal_world(p.x, p.z).y >= min_up
	var e := 0.5
	var q := p + Vector3(0, 0.3, 0)
	var g := Vector3(
		sdf.air(q + Vector3(e, 0, 0)) - sdf.air(q - Vector3(e, 0, 0)),
		sdf.air(q + Vector3(0, e, 0)) - sdf.air(q - Vector3(0, e, 0)),
		sdf.air(q + Vector3(0, 0, e)) - sdf.air(q - Vector3(0, 0, e)))
	if g.length() < 0.0001:
		return false
	return (-g.normalized()).y >= min_up


func _blocked(x: float, z: float, extra: float = 0.0) -> bool:
	var p2 := Vector2(x, z)
	if village_radius > 0.0 and p2.distance_to(village_center) < village_radius + extra:
		return true
	for a in avoid:
		if p2.distance_to(a[0]) < float(a[1]) + extra:
			return true
	return false


## Mallin pohjan korjaus: nostaa mallia niin, että sen alin piste on origossa (origo ei aina ole pohjassa).
static func _base_offset(path: String) -> float:
	var m := _mesh_of(path)
	return -m.get_aabb().position.y if m != null else 0.0


## Collision radius of a tree's trunk, which is also how far its base spreads
## (data/outdoor_assets.json "trunk": radius per metre of height; the root fans are cut off by tools/assets/trim_tree_roots.py).
static func trunk_radius(id: String, size: float) -> float:
	return clampf(size * float(asset_defs()[id].get("trunk", 0.035)), 0.22, 3.8)


## The height to stand a tree at: the lowest ground under its trunk, so that no side of it hangs in the air on a slope.
## `height` takes (x, z) and returns the ground height, or null where there is none.
static func tree_foot(id: String, size: float, at: Vector3, height: Callable) -> float:
	var r := trunk_radius(id, size)
	var low := at.y
	for k in 6:
		var a := TAU * k / 6.0
		var h: Variant = height.call(at.x + cos(a) * r, at.z + sin(a) * r)
		if h != null:
			low = minf(low, float(h))
	return maxf(low, at.y - r - 0.5) - 0.2


static func _mesh_of(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var res := load(path) as PackedScene
	var out: Mesh = null
	if res != null:
		var inst := res.instantiate()
		var mi := inst.find_children("*", "MeshInstance3D", true, false)
		if not mi.is_empty():
			out = (mi[0] as MeshInstance3D).mesh
		inst.free()
	_mesh_cache[path] = out
	return out


## MultiMesh jaetaan ruudukon lohkoihin (näkyvyysraja toimii lohkoittain) ja jokaiselle lohkolle tehdään täysi (0..near) ja kevennetty (near..vis_end) kopio.
func _multimesh(mesh: Mesh, xforms: Array, shadows: bool, vis_end: float, near := 0.0, cell := 20.0) -> void:
	if mesh == null or xforms.is_empty():
		return
	var chunks: Dictionary = {}
	for xf in xforms:
		var o := (xf as Transform3D).origin
		var key := Vector2i(int(floor(o.x / cell)), int(floor(o.z / cell)))
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(xf)
	var lo_mesh: Mesh = LodUtil.decimated(mesh, 0.2) if near > 0.0 else null
	var slack := cell * 0.5   # etäisyys mitataan lohkon keskestä
	for key in chunks:
		var arr: Array = chunks[key]
		_add_mmi(mesh, arr, shadows, 0.0, (near + slack) if near > 0.0 else vis_end + slack)
		if near > 0.0:
			_add_mmi(lo_mesh, arr, false, near - slack * 0.5, vis_end + slack)


func _add_mmi(mesh: Mesh, xforms: Array, shadows: bool, vis_begin: float, vis_end: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	LodUtil.register(mmi, vis_begin, vis_end)
	mmi.visibility_range_begin_margin = 3.0
	mmi.visibility_range_end_margin = 3.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


func _trunk(pos: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	cs.shape = cyl
	cs.position.y = height * 0.5
	body.add_child(cs)
	body.position = pos
	add_child(body)


# --- Metsä -----------------------------------------------------------------------------

var groves: Array = []   ## puuryhmät [keskus Vector2, säde]: metsä massoina (4.12. käyttäjä: puut eivät saa seistä yksin nurmella)


## Metsä puuryhminä: latvukset limittyvät ryhmän sisällä (väli 2,6-3,6 m, isoja ja pieniä sekaisin), ryhmän alla tumma metsänpohja
## (heijaste, Decal) ja reunalla matala aluskasvivyö, joka peittää runkojen tyvet. Reitin varsilla ryhmät tiheämmin (metsän seinä).
func _forest() -> void:
	var want := int(cfg.get("trees", 70))
	var noise := FastNoiseLite.new()
	noise.seed = rng.seed
	noise.frequency = 0.03
	var per: Dictionary = {}
	var placed: Array = []
	var trees := [FOREST_TREE, "upright_oak"]
	var has_route := (cfg.get("route", {}).get("points", []) as Array).size() >= 2
	var half_route := float(cfg.get("route", {}).get("width", 9.0)) * 0.5
	var b0 := sdf.bounds_min
	var b1 := sdf.bounds_max
	for _g in 400:
		if stats["trees"] >= want:
			break
		var c := Vector2(rng.randf_range(b0.x + 8.0, b1.x - 8.0), rng.randf_range(b0.z + 8.0, b1.z - 8.0))
		if has_route and rng.randf() < 0.6:
			c = _route_point(rng.randf(), rng.randf_range(half_route + 6.0, 18.0) * (1.0 if rng.randf() < 0.5 else -1.0))
		elif noise.get_noise_2d(c.x, c.y) < 0.0:
			continue
		var r := rng.randf_range(4.5, 9.0)
		if _blocked(c.x, c.y, r * 0.6):
			continue
		var crowded := false
		for gv in groves:
			if c.distance_to(gv[0]) < (r + float(gv[1])) * 0.85:
				crowded = true
				break
		if crowded:
			continue
		var n_here := 0
		for _t in int(r * r * 0.5):
			var q := c + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf())
			if _route_dist(q.x, q.y) < half_route + 1.0 or _blocked(q.x, q.y, 1.5):
				continue
			var ok := true
			for pq in placed:
				if q.distance_to(pq) < 3.6:
					ok = false
					break
			if not ok:
				continue
			var g: Variant = ground_at(q.x, q.y)
			if g == null or not _gentle(g, 0.82) or g.y < float(cfg.get("sand_y", -1000.0)) + 1.0:
				continue
			placed.append(q)
			tree_points.append(q)
			var name_v: String = trees[rng.randi() % trees.size()]
			var edge := q.distance_to(c) / r   # reunalla pienempiä, keskellä isoja: ryhmä kohoaa keskeltä
			var size_v := float(asset_defs()[name_v]["size"]) * lerpf(rng.randf_range(1.7, 2.3), rng.randf_range(0.7, 1.0), edge)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size_v)
			if not per.has(name_v):
				per[name_v] = []
			var foot := tree_foot(name_v, size_v, g, func(x: float, z: float) -> Variant:
				var under: Variant = ground_at(x, z)
				return null if under == null else (under as Vector3).y)
			var visual := Transform3D(basis, Vector3(g.x, foot + _base_offset(MESHY + name_v + ".glb") * size_v, g.z))
			(per[name_v] as Array).append(visual)
			_trunk(g, trunk_radius(name_v, size_v), minf(size_v, 20.0) * 0.5)
			stats["trees"] += 1
			n_here += 1
		if n_here >= 2:
			groves.append([c, r])
	for n in per:
		_multimesh(_mesh_of(MESHY + str(n) + ".glb"), per[n], true, 150.0, 55.0, 24.0)
	_grove_floor()
	_grove_undergrowth()


## Tumma metsänpohja jokaisen ryhmän alle: pehmeäreunainen heijaste maahan (varjo + multa), jolloin ryhmä istuu maassa.
func _grove_floor() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.16, 0.14, 0.08, 0.85))
	grad.set_color(1, Color(0.16, 0.14, 0.08, 0.0))
	grad.add_point(0.55, Color(0.16, 0.14, 0.08, 0.7))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	for gv in groves:
		var c: Vector2 = gv[0]
		var r: float = gv[1]
		var g: Variant = ground_at(c.x, c.y)
		if g == null:
			continue
		var d := Decal.new()
		d.texture_albedo = tex
		d.size = Vector3(r * 2.0 + 7.0, 8.0, r * 2.0 + 7.0)
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.cull_mask = 1
		d.distance_fade_enabled = true
		d.distance_fade_begin = 140.0
		d.distance_fade_length = 20.0
		add_child(d)
		d.position = to_local(g) if is_inside_tree() else g
		d.rotation.y = rng.randf() * TAU


## Aluskasvivyö ryhmän reunalle (isot, osin maahan upotetut pensaat ja lehtikasvit) ja varjokasvit ryhmän sisälle runkojen juurille.
const UNDERGROWTH := ["Bush_Common", "Bush_Common", "Bush_Common", "Fern_1"]


func _grove_undergrowth() -> void:
	var per: Dictionary = {}
	var half_route := float(cfg.get("route", {}).get("width", 9.0)) * 0.5
	for gv in groves:
		var c: Vector2 = gv[0]
		var r: float = gv[1]
		var n := int(TAU * r / 1.3)
		for i in n:
			var ang := TAU * float(i) / float(n) + rng.randf_range(-0.2, 0.2)
			var q := c + Vector2.from_angle(ang) * (r + rng.randf_range(-1.2, 0.8))
			_undergrowth_at(per, q, half_route, rng.randf_range(1.3, 2.1))
		for tp in tree_points:
			if (tp as Vector2).distance_to(c) < r + 0.5 and rng.randf() < 0.7:
				_undergrowth_at(per, tp + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.6, 1.4), half_route, rng.randf_range(0.9, 1.4))
	for name_v in per:
		var mesh := _mesh_of(NATURE + str(name_v) + ".gltf")
		if name_v == "Bush_Common":
			mesh = _green_leaves(mesh)
		_multimesh(mesh, per[name_v], true, 90.0, 35.0, 20.0)


## Pensasmallin lehtitekstuuri on punertava (kierrepuun lehdet); vihreä kopio puiden lehtitekstuurilla, jotta aluskasvit ovat samaa metsää.
static func _green_leaves(mesh: Mesh) -> Mesh:
	if mesh == null:
		return null
	var out := mesh.duplicate() as Mesh
	var tex := load(NATURE + "Leaves_GiantPine_C.png") as Texture2D
	for i in out.get_surface_count():
		var m := out.surface_get_material(i) as BaseMaterial3D
		if m != null and m.albedo_texture != null and m.albedo_texture.resource_path.contains("Leaves"):
			m = m.duplicate() as BaseMaterial3D
			m.albedo_texture = tex
			m.albedo_color = Color(0.85, 0.95, 0.8)
			out.surface_set_material(i, m)
	return out


func _undergrowth_at(per: Dictionary, q: Vector2, half_route: float, sc: float) -> void:
	if _route_dist(q.x, q.y) < half_route + 0.5 or _blocked(q.x, q.y, 0.5):
		return
	var g: Variant = ground_at(q.x, q.y)
	if g == null or not _gentle(g, 0.7):
		return
	var name_v: String = UNDERGROWTH[rng.randi() % UNDERGROWTH.size()]
	if name_v == "Fern_1":
		sc *= 0.7
	var up := Vector3.UP.lerp(_ground_normal(g), 0.7).normalized()
	var right := up.cross(Vector3.FORWARD).normalized()
	var basis := (Basis(right, up, right.cross(up)).orthonormalized() * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.7, 1.0), sc))
	var h := _aabb_height(NATURE + name_v + ".gltf") * sc
	var at: Vector3 = (g as Vector3) + up * (_base_offset(NATURE + name_v + ".gltf") * sc) - Vector3(0, h * 0.3, 0)   # kolmannes maan sisään: ei liimattua pohjaa
	if not per.has(name_v):
		per[name_v] = []
	(per[name_v] as Array).append(Transform3D(basis, at))
	stats["small"] += 1


# --- Ruoho ja pienkasvillisuus -----------------------------------------------------------

static func grass_transform(id: String, ground: Vector3, size: float, yaw: float) -> Transform3D:
	var scale_v := size * (0.4 if id == "Fern_1" else 1.0)
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_v)
	var offset := _base_offset(NATURE + id + ".gltf") * scale_v - 0.04
	return Transform3D(basis, ground + Vector3.UP * offset)


func _grass() -> void:
	var want := int(float(cfg.get("grass", 1800)) * 0.35)   # harva: maa näkyy tupsujen välistä
	var sand_y := float(cfg.get("sand_y", -1000.0))
	var per: Dictionary = {}
	var b0 := sdf.bounds_min
	var b1 := sdf.bounds_max
	for _try in want * 8:
		if stats["grass"] >= want:
			break
		var x := rng.randf_range(b0.x + 3.0, b1.x - 3.0)
		var z := rng.randf_range(b0.z + 3.0, b1.z - 3.0)
		if _blocked(x, z, 1.0):
			continue
		var g: Variant = ground_at(x, z)
		if g == null or g.y < sand_y + 0.8 or not _gentle(g, 0.8):
			continue
		if not _near_grove(Vector2(x, z), 4.0):
			continue   # avoin nurmi pysyy puhtaana: ruoho vain metsän reunoilla
		var small := false   # pensaat, kukat, kivet ja sienet ryhminä (_clumps), eivät tasaisesti siroteltuina
		var pool: Array = GRASS
		var name_v: String = pool[rng.randi() % pool.size()]
		var s := rng.randf_range(0.6, 1.0) if not small else rng.randf_range(0.7, 1.1)
		var yaw := rng.randf() * TAU
		if not per.has(name_v):
			per[name_v] = []
		(per[name_v] as Array).append(grass_transform(name_v, g, s, yaw))
		stats["small" if small else "grass"] += 1
	var tc := Time.get_ticks_msec()
	_clumps(per, int(want * 0.12))
	stats["clumps_ms"] = Time.get_ticks_msec() - tc
	for n in per:
		var is_small := SMALL.has(n)
		_multimesh(_mesh_of(NATURE + str(n) + ".gltf"), per[n], is_small, 56.0, 20.0, 14.0)


## Pienet kasvit ja kivet ryhminä luonteville paikoille (4.12.2026, käyttäjä: tasaisesti siroteltuina ne näyttivät päälle liimatuilta):
## pensaat ja saniaiset puiden juurelle, sienet varjoon puiden viereen, kukat avoimille niityille laikkuina, kivet rinteisiin ja kalliopaljastumien juurelle.
## Jokainen kallistuu maan mukaan ja painuu osittain maahan (kivet syvemmälle), koko vaihtelee ryhmän sisällä.
func _near_grove(p: Vector2, extra: float) -> bool:
	for gv in groves:
		if p.distance_to(gv[0]) < float(gv[1]) + extra:
			return true
	return false


func _clumps(per: Dictionary, want: int) -> void:
	var b0 := sdf.bounds_min
	var b1 := sdf.bounds_max
	var placed := 0
	var outcrop_pts: Array = []
	for o in cfg.get("outcrops", []):
		outcrop_pts.append([Vector2(float(o[0]), float(o[1])), 7.0 * float(o[2])])
	for _c in want:
		if placed >= want:
			break
		var kind := rng.randf()
		var center := Vector2.ZERO
		var pool: Array
		var sink := 0.06
		var tilt := 0.6
		var spread := 1.6
		# 4.12.2026 (käyttäjä): pensas- ja kukkamallit näyttivät päälle liimatuilta, joten niitä ei käytetä; saniaiset puiden juurella ja kivet jäävät, ryhmiä harvemmin
		if kind < 0.35 and not tree_points.is_empty():   # saniaiset puun juurella
			var tp: Vector2 = tree_points[rng.randi() % tree_points.size()]
			center = tp + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.5, 3.5)
			pool = ["Fern_1"]
		elif kind < 0.5 and not tree_points.is_empty():   # sienet varjossa
			var tp2: Vector2 = tree_points[rng.randi() % tree_points.size()]
			center = tp2 + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, 1.8)
			pool = ["Mushroom_Common"]
			spread = 0.7
		else:   # kivet rinteessä tai kallion juurella
			if not outcrop_pts.is_empty() and rng.randf() < 0.6:
				var op: Array = outcrop_pts[rng.randi() % outcrop_pts.size()]
				center = (op[0] as Vector2) + Vector2.from_angle(rng.randf() * TAU) * (float(op[1]) * 0.6 + rng.randf_range(0.5, 2.5))
			else:
				center = Vector2(rng.randf_range(b0.x + 6.0, b1.x - 6.0), rng.randf_range(b0.z + 6.0, b1.z - 6.0))
			pool = ["Rock_Medium_1", "Rock_Medium_2"]
			sink = 0.3
			tilt = 1.0
			spread = 1.2
		var n := rng.randi_range(2, 5)
		var base_s := rng.randf_range(0.8, 1.1)
		for _k in n:
			var q := center + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread))
			if _blocked(q.x, q.y, 0.5) or _route_dist(q.x, q.y) < float(cfg.get("route", {}).get("width", 9.0)) * 0.5:
				continue
			var g: Variant = ground_at(q.x, q.y)
			if g == null or not _gentle(g, 0.72):
				continue
			var name_v: String = pool[rng.randi() % pool.size()]
			var sc := base_s * rng.randf_range(0.6, 1.25)
			if name_v == "Fern_1":
				sc *= 0.45
			var up := Vector3.UP.lerp(_ground_normal(g), tilt).normalized()   # kallistus maan mukaan (kivet täysin, kasvit osittain)
			var right := up.cross(Vector3.FORWARD).normalized()
			var basis := Basis(right, up, right.cross(up)).orthonormalized() * Basis(Vector3.UP, rng.randf() * TAU)
			if pool[0] == "Rock_Medium_1":
				basis = basis * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
			basis = basis.scaled(Vector3.ONE * sc)
			var h := _aabb_height(NATURE + name_v + ".gltf") * sc
			var at: Vector3 = (g as Vector3) + up * (_base_offset(NATURE + name_v + ".gltf") * sc) - Vector3(0, maxf(0.04, h * sink), 0)
			if not per.has(name_v):
				per[name_v] = []
			(per[name_v] as Array).append(Transform3D(basis, at))
			stats["small"] += 1
			placed += 1


func _ground_normal(p: Vector3) -> Vector3:
	if strip != null and strip.owns_world(p.x, p.z):
		return strip.normal_world(p.x, p.z)
	var e := 0.5
	var q := p + Vector3(0, 0.3, 0)
	var g := Vector3(sdf.air(q + Vector3(e, 0, 0)) - sdf.air(q - Vector3(e, 0, 0)), sdf.air(q + Vector3(0, e, 0)) - sdf.air(q - Vector3(0, e, 0)), sdf.air(q + Vector3(0, 0, e)) - sdf.air(q - Vector3(0, 0, e)))
	return Vector3.UP if g.length() < 0.0001 else -g.normalized()


static func _aabb_height(path: String) -> float:
	var m := _mesh_of(path)
	return m.get_aabb().size.y if m != null else 0.5


# --- Meshy-mallit -----------------------------------------------------------------------

## Mallien tiedot (data/outdoor_assets.json): koko, rooli, törmäys.
static func asset_defs() -> Dictionary:
	if _asset_defs.is_empty():
		var f := FileAccess.open("res://data/outdoor_assets.json", FileAccess.READ)
		_asset_defs = (JSON.parse_string(f.get_as_text()) as Dictionary)["assets"]
	return _asset_defs


## Käytössä olevat mallit rooleittain (järjestetty, joten tulos on joka kerta sama); flag: vain mallit, joilla kyseinen lippu (esim. ring, edge).
static func _ids(kind: String, flag: String = "") -> Array:
	var out: Array = []
	for id in asset_defs():
		var d: Dictionary = asset_defs()[id]
		if str(d["kind"]) == kind and bool(d.get("enabled", true)) and (flag == "" or bool(d.get(flag, false))):
			out.append(id)
	out.sort()
	return out


## Mallin rajalaatikko normalisoituna (pisin mitta 1 m, origo pohjassa).
static func _asset_path(id: String) -> String:
	return str(asset_defs()[id].get("path", MESHY + id + ".glb"))


static func _aabb_of(id: String) -> AABB:
	if _aabb_cache.has(id):
		return _aabb_cache[id]
	var res := load(_asset_path(id)) as PackedScene
	var out := AABB()
	if res != null:
		var inst := res.instantiate() as Node3D
		var first := true
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var n: Node = m
			while n != null and n is Node3D:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			var bb := xf * m.get_aabb()
			out = bb if first else out.merge(bb)
			first = false
		inst.free()
	_aabb_cache[id] = out
	return out


## Mallin lattiatason jalanjälki (alle 1,3 m korkeudella olevat kärkipisteet, normalisoitu): räystäät ja katon ulkonemat eivät kuulu siihen.
static func _foot_of(id: String) -> Rect2:
	if _foot_cache.has(id):
		return _foot_cache[id]
	var sz := float(asset_defs()[id]["size"])
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var res := load(_asset_path(id)) as PackedScene
	if res != null:
		var inst := res.instantiate() as Node3D
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			for si in m.mesh.get_surface_count():
				var arr := m.mesh.surface_get_arrays(si)
				for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					if v.y * sz < 1.3:
						lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.z))
						hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.z))
		inst.free()
	var out := Rect2(lo, hi - lo) if hi.x > lo.x else Rect2(_aabb_of(id).position.x, _aabb_of(id).position.z, _aabb_of(id).size.x, _aabb_of(id).size.z)
	_foot_cache[id] = out
	return out


## Jalanjäljen säde (m) pelin mittakaavassa.
static func _foot_radius(id: String, mult: float = 1.0) -> float:
	var bb := _aabb_of(id)
	return maxf(bb.size.x, bb.size.z) * 0.5 * float(asset_defs()[id]["size"]) * mult


## Meshy-malli skaalattuna (pisin mitta = data.size x mult), törmäys mallin rajalaatikosta (data.collider; talot: laatikko).
func _meshy_piece(id: String, mult: float = 1.0, role: String = "") -> Node3D:
	var d: Dictionary = asset_defs()[id]
	var sz := float(d["size"]) * mult
	var st: Array = d.get("stretch", [1.0, 1.0, 1.0])   # luonnonkivi pystykiveksi tai istuinkiveksi (akselikohtainen venytys)
	var sv := Vector3(float(st[0]), float(st[1]), float(st[2]))
	var holder: Node3D = PropHolder.new() if role != "" else Node3D.new()   # rooli = tutkittava (F), tekstit props.json inspect
	if role != "":
		holder.set_meta("prop_role", role)
	var inst := (load(_asset_path(id)) as PackedScene).instantiate() as Node3D
	inst.scale = sv * sz
	holder.add_child(inst)
	if d.has("lite") or not bool(d.get("shadow", true)):   # pienet toistuvat esineet kevyempinä (kylässä satoja tuhansia kolmioita aidoista)
		for n in inst.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if d.has("lite") and mi.mesh != null and mi.skin == null:
				mi.mesh = LodUtil.decimated(mi.mesh, float(d["lite"]))
			if not bool(d.get("shadow", true)):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bb := _aabb_of(id)
	var lod := LodUtil.ranges_for(maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) * sz)
	LodUtil.apply(inst, lod.x, lod.y)   # lähellä täysi malli, kauempana kevennetty, kaukana ei mitään
	var kind := str(d.get("collider", "box" if str(d["kind"]) == "house" else "none"))
	if kind != "none":
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		if kind == "cylinder":
			var cyl := CylinderShape3D.new()
			cyl.radius = (bb.size.x * sv.x + bb.size.z * sv.z) * 0.25 * sz
			cyl.height = bb.size.y * sv.y * sz
			cs.shape = cyl
		elif str(d["kind"]) == "house":
			# talo: törmäys seinien lattiatason jalanjäljen kokoinen (räystäs ei estä lähestymistä), korkeus koko mallin
			var foot := _foot_of(id)
			var bx := BoxShape3D.new()
			bx.size = Vector3(foot.size.x * sz, bb.size.y * sz, foot.size.y * sz)
			cs.shape = bx
			cs.position = Vector3((foot.position.x + foot.size.x * 0.5) * sz, (bb.position.y + bb.size.y * 0.5) * sz, (foot.position.y + foot.size.y * 0.5) * sz)
			body.add_child(cs)
			holder.add_child(body)
			return holder
		else:
			var bx := BoxShape3D.new()
			bx.size = bb.size * sv * sz
			cs.shape = bx
		cs.position = (bb.position + bb.size * 0.5) * sv * sz
		body.add_child(cs)
		holder.add_child(body)
	return holder


## Rakennelma, esine tai aita lattiaan Placement-mittauksella (jalanjäljen viisi pistettä), ei yhden pisteen korkeudella.
func _settle(node: Node3D, max_rad: float) -> void:
	node.set_meta("grounded", true)
	Placement.settle_node(node, func(x: float, z: float) -> Vector3:
		var g: Variant = ground_at(x, z)
		return (g as Vector3) if g != null else Vector3(x, -INF, z), max_rad)


# --- Kohteet (suunnitelma O5, O6): luolansuun kerronta ja sivupoukamat ----------------------

## Asettaa esineen maahan (xz), yaw ja kallistus (roll); rooli = tutkittava (props.json inspect). Palauttaa null, jos kohdassa ei ole maata.
func _place(id: String, xz: Vector2, yaw: float, mult: float = 1.0, role: String = "", roll: float = 0.0) -> Node3D:
	var g: Variant = ground_at(xz.x, xz.y)
	if g == null:
		return null
	var n := _meshy_piece(id, mult, role)
	n.position = g
	n.rotation = Vector3(0, yaw, roll)
	add_child(n)
	_settle(n, 1.2)
	return n


func _sites() -> void:
	for st in cfg.get("sites", []):
		var c := Vector2(float(st["pos"][0]), float(st["pos"][1]))
		avoid.append([c, float(st.get("clear", 7.0))])   # metsä ja ruoho väistävät kohdetta
		match str(st["kind"]):
			"mine_mouth":
				_site_mine(c, st.get("mouth", []), st.get("inward", []))
			"camp":
				_site_camp(c)
			"ember_camp":
				_site_ember_camp(c, Vector2(float(st["face"][0]), float(st["face"][1])) if st.has("face") else Vector2.INF)
				camp_sites["ember_camp"] = c   # yhteisö = liittyminen tähän leiriin (decisions.md 4.12.)
			"view":
				_site_view(c)
			"scorched_trail":
				_site_scorched(c, st.get("path", []))
			"camp_site":
				pass   # vanha oman leirin ehdokaspaikka: jää aukioksi
	if not camp_sites.is_empty():
		own_camp = OwnCamp.new()
		own_camp.name = "OwnCamp"
		add_child(own_camp)
		own_camp.setup(self, camp_sites)


## Laudoitettu vanha kaivoksen suu: kivikehys, ristiin naulatut laudat, kaatunut kärry, varoituskivet ja tarjoukset (tarina: kaivos suljettiin).
func _site_mine(c: Vector2, site_mouth: Array = [], site_inward: Array = []) -> void:
	var spawn := Vector2(float(cfg["route"]["points"][0][0]), float(cfg["route"]["points"][0][1]))
	var yaw := atan2(spawn.x - c.x, spawn.y - c.y)   # kehyksen etupuoli kohti luolansuuta
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(cos(yaw), -sin(yaw))
	avoid.append([c - fwd * 18.0, 26.0])   # metsä ja ruoho väistävät vuorta (vuori on maastoa; aukon pimeys on siirtymän oma, `shafts`)
	var bar := GameState.world != null and float((GameState.world.flags.get("story", {}) as Dictionary).get("mine_bar", 0.0)) >= 1.0
	if not bar:   # V5: laudat irti, kun pelaajalla on rautakanki (oikotie syvälle luolaan, `shafts`)
		# 7.12.2026: laudat ristiin kallion halkeaman suulla (`mouth`, `inward` gen_regions.js), ei aukealla pihalla
		var mouth := Vector2(float(site_mouth[0]), float(site_mouth[1])) if site_mouth.size() == 2 else c + fwd * 2.2
		var mi := Vector2(float(site_inward[0]), float(site_inward[1])) if site_inward.size() == 2 else fwd
		var myaw := atan2(mi.x, mi.y)
		var mside := Vector2(cos(myaw), -sin(myaw))
		_place("wooden_fence", mouth + mi * 1.6 + mside * 0.55, myaw, 0.9, "mine_mouth", 0.08)   # kallion ulkoneman alta laudat jäisivät kallion päälle (maan haku ylhäältä)
		_place("wooden_fence", mouth + mi * 1.6 - mside * 0.55, myaw, 0.9, "mine_mouth", -0.08)
	var cart := _place("handcart", c + fwd * 2.2 - side * 4.5, yaw + 0.7, 1.0, "mine_cart")
	if cart != null:
		cart.position.y -= 0.55   # pyörät painuneet multaan (vuoren rinne nousee kärryn takana; 0,25 jätti raon)   # aukon sivulla pihan tasaisimmassa kohdassa (takana maa nousee vuoreksi; debug/probes/slope_probe.gd)
	_place("stone_pillar", c + side * 3.4 + fwd * 1.0, yaw + 0.3, 1.0, "warning_stone")   # pihan puolella: takana nousee kallio
	_place("stone_pillar", c - side * 3.4 + fwd * 1.0, yaw - 0.4, 1.0, "warning_stone")
	_place("clay_pot", c + fwd * 2.4 - side * 0.8, 0.0, 1.0, "offering")


## Hylätty leiri (sivupoukama): nuotion paikka, heinäpaaleja ja polttopuita.
func _site_camp(c: Vector2) -> void:
	_place("firewood_stack", c, 0.4, 1.0, "old_camp")
	_place("hay_bale", c + Vector2(2.4, 1.3), 1.2)
	_place("hay_bale", c + Vector2(-2.1, 1.9), -0.5)
	_place("clay_pot", c + Vector2(0.6, -2.2), 0.0)


## Kekäleen heimon leiri (tarina: docs/core/story.md): nuotio kivikehällä, teltat ja liput, penkit ja tarvikkeet, portti reitin puolella sekä asukkaat:
## päällikkö (heimon myöhäinen voimahaaran muoto), shamaani (taikahaaran toinen muoto) ja heimolaisia. Hahmot ovat paikallaan seisovia ja tutkittavia (F), ei vihollisia.
## Tekstit: props.json inspect (ember_*). Hahmot ja niiden roolit: `data/outdoor_assets.json` ei tarvita, mallit ovat `models.json`issa.
const EMBER_CHIEF_MODEL := "goblin_strength_3"
const EMBER_SHAMAN_MODEL := "goblin_magic_2"

var ember_light: OmniLight3D   ## leirin nuotion valo (intro käyttää)
var ember_figures := {}        ## rooli -> hahmo (päällikkö, shamaani)
var ember_face := Vector2.ZERO  ## piste, jota kohti leirin sisäänkäynti avautuu (tie tai luolansuu)


func _site_ember_camp(c: Vector2, face := Vector2.INF) -> void:
	var spawn := Vector2(float(cfg["route"]["points"][0][0]), float(cfg["route"]["points"][0][1])) if face == Vector2.INF else face
	ember_face = spawn
	var yaw := atan2(spawn.x - c.x, spawn.y - c.y)   # sisäänkäynti kohti luolansuuta tai tietä
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(cos(yaw), -sin(yaw))
	var gy: Variant = ground_at(c.x, c.y)
	if gy == null:
		return
	var fire_pos: Vector3 = gy
	# nuotio: kivikehä, hehkuvat liekit, valo, savu ja kipinät
	var fire := PropHolder.new()
	fire.set_meta("prop_role", "ember_fire")
	add_child(fire)
	fire.position = to_local(fire_pos) if is_inside_tree() else fire_pos
	fire.add_child(_meshy_piece("orc_campfire", 1.0))   # kivikehä, puut ja hiillos (Meshy)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.45, 0.12)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.4, 0.1)
	glow.emission_energy_multiplier = 1.6
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.2
	cyl.height = 0.6
	cs.shape = cyl
	cs.position = Vector3(0, 0.3, 0)
	body.add_child(cs)
	fire.add_child(body)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.omni_range = 16.0
	light.light_energy = 3.0
	light.shadow_enabled = false
	light.position = Vector3(0, 1.3, 0)
	fire.add_child(light)
	ember_light = light
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", 3.6, 0.23)
	tw.tween_property(light, "light_energy", 2.6, 0.31)
	tw.tween_property(light, "light_energy", 3.3, 0.19)
	_smoke(fire, Vector3(0, 1.6, 0))
	_flames(fire)
	var em := CPUParticles3D.new()
	em.position = Vector3(0, 0.9, 0)
	em.amount = 18
	em.lifetime = 2.4
	em.direction = Vector3.UP
	em.spread = 28.0
	em.initial_velocity_min = 0.7
	em.initial_velocity_max = 1.6
	em.gravity = Vector3(0.2, 0.3, 0)
	var dot := SphereMesh.new()
	dot.radius = 0.015
	dot.height = 0.03
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = glow
	em.mesh = dot
	em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.add_child(em)
	# teltat (Meshy): päällikön paviljonki takana, valtaistuin, pieni päällikön teltta ja kaksi asumustelttaa; liput portilla ja paviljongin vierellä.
	# Kaikki käännetään tulta kohti; EMBER_FACE korjaa mallin oman aukon suunnan (rad).
	_ember_piece("low_poly_horned_grand_pavilion", c - fwd * 11.0 - side * 1.0, c, "ember_tent")
	_ember_piece("low_poly_chieftains_throne", c - fwd * 4.4 + side * 4.4, c, "ember_throne")
	_ember_piece("small_chieftains_tent", c - fwd * 7.0 - side * 9.8, c, "ember_tent")
	_ember_piece("common_dwelling_tent_a", c - fwd * 1.0 - side * 10.2, c, "ember_tent")
	_ember_piece("common_dwelling_tent_b", c + fwd * 4.2 - side * 9.8, c, "ember_tent")
	_ember_piece("low_poly_tribal_banner", c + fwd * 9.0 + side * 4.6, c, "ember_banner")
	_ember_piece("low_poly_tribal_banner", c + fwd * 9.0 - side * 4.6, c, "ember_banner")
	_ember_piece("low_poly_tribal_banner", c - fwd * 8.5 + side * 5.0, c, "ember_banner")
	# portti: kaksi kivipilaria reitin puolella
	_place("stone_pillar", c + fwd * 9.5 + side * 2.6, 0.2, 1.0, "ember_gate")
	_place("stone_pillar", c + fwd * 9.5 - side * 2.6, -0.3, 1.0, "ember_gate")
	# istuimet tulen ympärillä, tarvikkeet ja päällikön pöytä
	_place("wooden_bench", c + side * 2.6 + fwd * 0.6, yaw + PI / 2.0 + 0.1, 1.0)
	_place("wooden_bench", c - side * 2.6 - fwd * 0.4, yaw - PI / 2.0 - 0.1, 1.0)
	_place("firewood_stack", c - fwd * 4.2 - side * 3.6, 0.5, 1.0)
	_place("wooden_barrel", c + fwd * 3.8 + side * 6.0, 0.0, 1.0)
	_place("wooden_barrel", c + fwd * 4.5 + side * 6.8, 0.0, 1.0)
	_place("wooden_crate", c - fwd * 3.0 + side * 7.2, 0.6, 1.0)
	_place("hay_bale", c + fwd * 5.5 - side * 5.5, 1.1, 1.0)
	_place("clay_pot", c + side * 1.8 - fwd * 2.4, 0.0, 1.0)
	# asukkaat: päällikkö ja shamaani omin mallein, muut tavallisia goblineja; kaikki katsovat tuleen
	ember_figures["ember_chief"] = _ember_figure(EMBER_CHIEF_MODEL, c - fwd * 4.0 + side * 3.0, fire_pos, "ember_chief", 1.0)
	ember_figures["ember_shaman"] = _ember_figure(EMBER_SHAMAN_MODEL, c + fwd * 1.0 + side * 3.6, fire_pos, "ember_shaman", 1.0)
	var kin: Array = [[-fwd * 2.0 - side * 3.2], [fwd * 3.2 - side * 2.0], [fwd * 2.4 + side * 4.4], [-fwd * 1.0 + side * 3.8]]
	for i in kin.size():
		var kin_fig := _ember_figure("", c + (kin[i][0] as Vector2), fire_pos, "ember_goblin", 0.62, i)
		if i == 0 and kin_fig != null:   # the first camp member keeps watch on the road and can be talked to
			var talk := DialogueTrigger.new()
			talk.dialogue_id = "ember_scout"
			talk.speaker = "Ember Scout"
			talk.position = Vector3(0, 0.8, 0)
			kin_fig.add_child(talk)
	var shaman: Node3D = ember_figures.get("ember_shaman")
	if shaman != null:
		var st := DialogueTrigger.new()
		st.dialogue_id = "ember_shaman"
		st.speaker = "Ember Shaman"
		st.position = Vector3(0, 1.0, 0)
		shaman.add_child(st)


## Leirin hahmo: paikallaan seisova, katsoo tuleen, tutkittava (F) ja kiinteä. model_id "" = tavallinen goblin-rigi (heimolainen).
const EMBER_FACE := {}   ## mallin oma aukon suunta: id -> kierto (rad) tulta kohti käännön päälle

## Tulisijan teksturoidut liekit nousevat hiilloksesta ja haihtuvat ilmassa.
func _flames(parent: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 2
	m.particles_anim_v_frames = 2
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = preload("res://assets/vfx/fire_particle.png")
	m.disable_receive_shadows = true
	var q := QuadMesh.new()
	q.size = Vector2(0.85, 0.9)
	q.material = m
	var p := CPUParticles3D.new()
	p.name = "Flames"
	p.anim_offset_max = 1.0  # Select a silhouette once per particle.
	p.position = Vector3(0, 0.36, 0)
	p.amount = 22
	p.lifetime = 0.65
	p.preprocess = 1.0
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = 1.1
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 0.6, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.23
	p.angle_min = -9.0
	p.angle_max = 9.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.15
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.8))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.4))
	p.scale_amount_curve = sc
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	ramp.add_point(0.13, Color(1.0, 1.0, 1.0, 0.88))
	ramp.add_point(0.42, Color(1.0, 0.87, 0.72, 0.56))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.75, 0.50, 0.35, 0.0))
	p.color_ramp = ramp
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)


## Leirin Meshy-rakennelma, käännettynä tulta kohti. Jos paikka on epätasainen (rinne, kuopan reuna), etsitään lähin tasainen paikka kiertämällä leirin keskipisteen ympäri;
## ellei sellaista löydy, rakennelmaa ei aseteta (ei leijuvia teltteja).
var _ember_taken: Array = []


func _ember_piece(id: String, xz: Vector2, look: Vector2, role: String) -> Node3D:
	var base: Variant = ground_at(look.x, look.y)
	if base == null:
		return null
	var r := _foot_radius(id, 1.0) * 0.8
	var off := xz - look
	var best := Vector2.ZERO
	var best_spread := INF
	for da in [0.0, 0.1, -0.1, 0.2, -0.2, 0.3, -0.3, 0.45, -0.45, 0.6, -0.6]:
		for dr in [1.0, 0.92, 1.08, 0.85, 1.15, 0.75, 1.25]:
			var p: Vector2 = look + off.rotated(float(da)) * float(dr)
			var spread := _ember_spread(p, r) + absf(float(da)) * 0.15 + absf(float(dr) - 1.0) * 0.4   # tasaisin kohta, mieluiten lähellä suunniteltua
			for t in _ember_taken:
				spread += maxf(0.0, r + float(t[1]) - p.distance_to(t[0])) * 2.0   # ei toisen teltan tai lipun päälle
			if spread < best_spread:
				best_spread = spread
				best = p
	if best_spread == INF:
		return null
	_ember_taken.append([best, r])
	var yaw := atan2(look.x - best.x, look.y - best.y) + float(EMBER_FACE.get(id, 0.0))
	return _place(id, best, yaw, 1.0, role)


## Maaston korkeusvaihtelu teltan jalanjäljen alla (m); INF, jos kohdassa ei ole maata.
func _ember_spread(p: Vector2, r: float) -> float:
	var lo := INF
	var hi := -INF
	for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r) * 0.7, Vector2(-r, -r) * 0.7]:
		var g: Variant = ground_at(p.x + o.x, p.y + o.y)
		if g == null:
			return INF
		lo = minf(lo, (g as Vector3).y)
		hi = maxf(hi, (g as Vector3).y)
	return hi - lo


func _ember_figure(model_id: String, xz: Vector2, look_at_pos: Vector3, role: String, kin_scale: float, variant: int = 0) -> Node3D:
	var g: Variant = ground_at(xz.x, xz.y)
	if g == null:
		return null
	var holder := PropHolder.new()
	holder.set_meta("prop_role", role)
	holder.position = g
	var dir := look_at_pos - (g as Vector3)
	holder.rotation.y = atan2(-dir.x, -dir.z)
	add_child(holder)
	var radius := 0.4
	if model_id == "":
		var tints := [Color(0.62, 0.55, 0.34), Color(0.55, 0.5, 0.34), Color(0.6, 0.5, 0.38), Color(0.5, 0.52, 0.34)]
		var rig := GoblinRig.create(tints[variant % tints.size()])
		rig.scale = Vector3.ONE * kin_scale
		holder.add_child(rig)
		var ap := GoblinRig.anim_player(rig)
		if ap != null and ap.has_animation("Idle"):
			ap.play("Idle")
			ap.seek(float(variant) * 0.37, true)
	else:
		var em := EnemyModel.create(model_id, Color.WHITE, 1.0)
		holder.add_child(em.root)
		em.play("idle")
		holder.set_meta("model", em)   # pitää mallin elossa
		radius = 0.55
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = 1.5
	cs.shape = cap
	cs.position = Vector3(0, 0.8, 0)
	sb.add_child(cs)
	holder.add_child(sb)
	_settle(holder, 1.2)
	return holder



## Näköalapaikka (sivupoukama): kivipenkki käännettynä kylään päin.
func _site_view(c: Vector2) -> void:
	var vc := village_center
	_place("stone_bench", c, atan2(vc.x - c.x, vc.y - c.y), 1.0, "view_stone")
	_place("hay_bale", c + Vector2(2.6, -1.0), 0.3)


## Päällikön lähtöjälki (tarina: hän kulki heimon edellä, ja maa savusi hänen jalkojensa alla): palaneet askeleet maastoon heijastettuina
## (Decal myötäilee rinnettä), harvat kuolleet puut polun varrella ja solan päässä palanut kivikko, jossa hiillos vielä hehkuu.
func _site_scorched(end: Vector2, path: Array) -> void:
	var pts: Array[Vector2] = []
	for q in path:
		pts.append(Vector2(float(q[0]), float(q[1])))
	if pts.is_empty() or pts.back() != end:
		pts.append(end)
	var tex := _scorch_texture()
	var step := 2.6   # suuren olennon askelväli
	var side := 1.0
	var walked := 0.0
	var dead_at := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var seg := a.distance_to(b)
		var d := fposmod(-walked, step)
		while d < seg:
			var at := a + dir * d + perp * side * 0.75
			avoid.append([at, 1.4])   # ruoho ei kasva askeleissa
			var g: Variant = ground_at(at.x, at.y)
			if g != null:
				var dc := Decal.new()
				dc.texture_albedo = tex
				dc.size = Vector3(1.3, 1.2, 2.1)
				dc.modulate = Color(1, 1, 1, 0.9)
				dc.position = (g as Vector3) + Vector3(0, 0.4, 0)
				dc.rotation.y = atan2(dir.x, dir.y) + side * 0.12
				dc.set_meta("prop_role", "scorched_print")
				add_child(dc)
			side = -side
			d += step
		walked += seg
		while dead_at < walked:   # kuollut puu polun vierellä noin 9 m välein, vuorotellen puolin
			var t := clampf((dead_at - (walked - seg)) / maxf(seg, 0.01), 0.0, 1.0)
			var tp := a.lerp(b, t) + perp * (3.4 if int(dead_at / 9.0) % 2 == 0 else -3.6)
			var tg: Variant = ground_at(tp.x, tp.y)
			if dead_at > 4.0 and tg != null and _gentle(tg as Vector3, 0.9):   # vain loivalle maalle (rinteessä puun juuri jäisi ilmaan)
				_place("dead_leafless_tree", tp, rng.randf() * TAU, rng.randf_range(0.7, 1.0), "scorched_tree")
			dead_at += 9.0
	# solan pää: palanut kivikko ja hehkuva hiillos
	for pl in [[Vector2(1.8, 0.6), 0.6, 1.1], [Vector2(-1.6, -0.4), -0.5, 0.9]]:
		var pn := _place("stone_pillar", end + (pl[0] as Vector2), float(pl[1]), float(pl[2]), "scorched_end")
		if pn != null:
			pn.position.y -= 0.33   # rinteessä: murtunut pylväs on painunut maahan (alamäen puoli ei jää ilmaan)
	var g_end: Variant = ground_at(end.x, end.y)
	if g_end != null:
		var big := Decal.new()
		big.texture_albedo = tex
		big.size = Vector3(4.5, 1.4, 4.5)   # matala projektio: ei leviä taustan rinteeseen
		big.position = (g_end as Vector3) + Vector3(0, 0.3, 0)
		big.set_meta("prop_role", "scorched_end")
		add_child(big)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.35, 0.12)
		glow.omni_range = 4.5
		glow.light_energy = 0.9
		glow.shadow_enabled = false
		glow.position = (g_end as Vector3) + Vector3(0, 0.3, 0)
		glow.add_to_group("light_sources")
		add_child(glow)
		avoid.append([end, 3.0])
		var tw := glow.create_tween().set_loops()
		tw.tween_property(glow, "light_energy", 1.3, 1.4)
		tw.tween_property(glow, "light_energy", 0.7, 1.9)


static var _scorch_tex: Texture2D
static func _scorch_texture() -> Texture2D:
	if _scorch_tex != null:
		return _scorch_tex
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.015, 0.012, 1.0), Color(0.07, 0.04, 0.025, 0.95), Color(0.1, 0.08, 0.06, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.72, 1.0])   # selvä reuna: askel erottuu ruohosta
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_scorch_tex = t
	return t


# --- Tien tukko: kylään kuljetaan vain metsätien kautta ----------------------------------

## Puolella kylän puoleisella sivulla (barrier.normal osoittaa kylään päin) olevat pisteet.
func village_side(p: Vector2) -> bool:
	var b: Dictionary = cfg.get("barrier", {})
	if b.is_empty():
		return true
	return (p - Vector2(float(b["point"][0]), float(b["point"][1]))).dot(Vector2(float(b["normal"][0]), float(b["normal"][1]))) > 0.0


## Läpitunkematon tiheikkö koko alueen poikki ja viitat tien päihin. Törmäys on näkymätön seinä puiden sisällä.
func _barrier() -> void:
	for t in cfg.get("roads", []):
		var at := Vector2(float(t["pos"][0]), float(t["pos"][1]))
		avoid.append([at, 3.5])
		if not t.get("requires", {}).is_empty():
			continue   # suljettu reitti (vanha kaivos) ei saa viittaa
		var inward := Vector2(float(t["inward"][0]), float(t["inward"][1])).normalized()
		_place("wooden_signpost", at + Vector2(-inward.y, inward.x) * 2.6, atan2(inward.x, inward.y))
	var b: Dictionary = cfg.get("barrier", {})
	if b.is_empty():
		return
	var origin := Vector2(float(b["point"][0]), float(b["point"][1]))
	var n := Vector2(float(b["normal"][0]), float(b["normal"][1])).normalized()
	var dir := Vector2(-n.y, n.x)
	var trees := _ids("tree")
	var per: Dictionary = {}
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var span := (sdf.bounds_max - sdf.bounds_min).length() * 0.6
	var s := -span
	while s < span:
		var p := origin + dir * s
		var g: Variant = ground_at(p.x, p.y)
		ForestRoute._wall(body, Vector3(p.x - dir.x, g.y if g != null else ground_y, p.y - dir.y), Vector3(p.x + dir.x, g.y if g != null else ground_y, p.y + dir.y))
		for row in [-1.3, 1.3]:
			var q: Vector2 = p + n * (float(row) + rng.randf_range(-0.5, 0.5)) + dir * rng.randf_range(-0.6, 0.6)
			var gq: Variant = ground_at(q.x, q.y)
			if gq == null or houses.any(func(h: Dictionary) -> bool: return Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z).distance_to(q) < 7.0):
				continue
			if (cfg.get("sites", []) as Array).any(func(st: Dictionary) -> bool: return Vector2(float(st["pos"][0]), float(st["pos"][1])).distance_to(q) < float(st.get("clear", 7.0))):
				continue   # kohteiden aukiot pysyvät puuttomina (seinä pitää silti)
			var name_v: String = trees[rng.randi() % trees.size()]
			var size_v := float(asset_defs()[name_v]["size"]) * rng.randf_range(0.7, 1.0)
			if not per.has(name_v):
				per[name_v] = []
			(per[name_v] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size_v), gq + Vector3(0, _base_offset(MESHY + name_v + ".glb") * size_v - 0.1, 0)))
			tree_points.append(q)   # ei lasketa stats["trees"]:iin: se rajaa metsän määrää
		s += 2.0
	for name_v in per:
		_multimesh(_mesh_of(MESHY + str(name_v) + ".glb"), per[name_v], true, 150.0, 55.0, 24.0)


# --- Kylä --------------------------------------------------------------------------------

## Savu piipusta: hidas hajoava pilvi (elämän merkki; ei opaste).
func _smoke(parent: Node3D, local_pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = local_pos
	p.amount = 22
	p.lifetime = 5.5
	p.anim_offset_max = 1.0
	p.direction = Vector3(0.25, 1.0, 0.1)
	p.spread = 9.0
	p.initial_velocity_min = 0.65
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0.18, 0.04, 0.0)
	p.angle_min = -12.0
	p.angle_max = 22.0
	p.scale_amount_min = 0.68
	p.scale_amount_max = 1.18
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.55))
	curve.add_point(Vector2(1.0, 1.7))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.83, 0.8, 0.77, 0.0))
	grad.add_point(0.17, Color(0.83, 0.8, 0.77, 0.22))
	grad.set_color(grad.get_point_count() - 1, Color(0.74, 0.74, 0.77, 0.0))
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.8)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = preload("res://assets/vfx/smoke_particle.png")
	mat.particles_anim_h_frames = 2
	mat.particles_anim_v_frames = 2
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)


func _add_house(id: String, pos: Vector2, yaw: float, smoke: bool = false, boarded: bool = false) -> bool:
	var g: Variant = ground_at(pos.x, pos.y)
	if g == null:
		return false
	var h := _meshy_piece(id)
	h.position = Vector3(pos.x, (g as Vector3).y + 0.02, pos.y)
	h.rotation.y = yaw   # ovi (mallin +z) kohti keskustaa
	add_child(h)
	_settle(h, 3.0)
	var bb := _aabb_of(id)
	var sz := float(asset_defs()[id]["size"])
	if smoke:
		_smoke(h, Vector3(0, bb.size.y * sz * 0.98, 0))
	if boarded:
		# hylätty talo: ovi laudoitettu ristiin (O7)
		var foot := _foot_of(id)
		for sgn in [-1.0, 1.0]:
			var bd := _meshy_piece("wooden_fence", 0.8, "abandoned_door")
			bd.position = Vector3((foot.position.x + foot.size.x * 0.5) * sz, 0.9, (foot.position.y + foot.size.y) * sz + 0.2)
			bd.rotation = Vector3(0, 0, sgn * 0.6)
			h.add_child(bd)
	houses.append({"pos": h.position, "w": bb.size.x * sz, "d": bb.size.z * sz, "yaw": yaw, "smoke": smoke, "boarded": boarded})
	stats["houses"] += 1
	return true


var inn: Inn


## Majatalo (world/inn.gd): lattia jalanjäljen korkeimman maan tasolle, sokkeli peittää rinteen. Jalanjälki `houses`-listaan (koristeet ja kasvit väistävät).
func _add_inn(pos: Vector2, yaw: float) -> bool:
	var top := -INF
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.0, 0.0, 1.0]:
			var l := Vector2(sx * Inn.W * 0.5, sz * Inn.D * 0.5).rotated(-yaw)
			var g: Variant = ground_at(pos.x + l.x, pos.y + l.y)
			if g == null:
				return false
			top = maxf(top, (g as Vector3).y)
	inn = Inn.new()
	inn.name = "Inn"
	inn.position = Vector3(pos.x, top + 0.05, pos.y)
	inn.rotation.y = yaw
	add_child(inn)
	_smoke(inn, Vector3(2.3, Inn.WALL_H + 4.89 - 1.376 * 2.3 + 2.9, -Inn.D * 0.5 + 1.2))
	houses.append({"pos": inn.position, "w": Inn.W + 0.6, "d": Inn.D + 0.6, "yaw": yaw, "smoke": true, "boarded": false, "inn": true})
	avoid.append([pos, Inn.D * 0.5 + 2.0])
	stats["houses"] += 1
	return true


## Rakennuksen jalanjälki (kulmat ja reunojen keskipisteet) on tasainen: maan korkeusero enintään tol (rinteessä rakennus leijuisi).
func _footprint_flat(id: String, pos: Vector2, yaw: float, tol: float) -> bool:
	var bb := _aabb_of(id)
	var sz := float(asset_defs()[id]["size"])
	var hw := bb.size.x * sz * 0.5
	var hd := bb.size.z * sz * 0.5
	var lo := INF
	var hi := -INF
	for sx in [-1.0, 0.0, 1.0]:
		for sz2 in [-1.0, 0.0, 1.0]:
			var l := Vector2(sx * hw, sz2 * hd).rotated(-yaw)   # mallin +z = (sin yaw, cos yaw)
			var g: Variant = ground_at(pos.x + l.x, pos.y + l.y)
			if g == null:
				return false
			lo = minf(lo, (g as Vector3).y)
			hi = maxf(hi, (g as Vector3).y)
	return hi - lo <= tol


func _village(v: Dictionary) -> void:
	var tv := Time.get_ticks_msec()
	var vp := {}   # rakennusajan seuranta vaiheittain (stats.village_parts, test_outdoor tulostaa)
	var n := int(v.get("houses", 5))
	var c := village_center
	var ring := _ids("house", "ring")
	var start := rng.randi() % ring.size()   # naapuritalot ovat eri malleja
	var inner := mini(n, 5)
	for i in inner:
		var ang := TAU * (float(i) + rng.randf_range(-0.15, 0.15)) / float(inner)
		var rad := village_radius * rng.randf_range(0.44, 0.52) if n > 5 else village_radius * rng.randf_range(0.55, 0.72)
		var pos := Vector2(c.x + cos(ang) * rad, c.y + sin(ang) * rad)
		var yaw := atan2(c.x - pos.x, c.y - pos.y)   # ovi kohti keskustaa
		if i == 0 and inn == null and _add_inn(pos, yaw):
			continue   # ensimmäisen talon paikalla majatalo (V3: sisätila)
		_add_house(str(ring[(start + i) % ring.size()]), pos, yaw, i % 2 == 0, i % 2 == 1)   # parilliset talot asuttuja: savu piipusta (O4); parittomat hylättyjä: ovi laudoitettu (O7)
	vp["inner"] = Time.get_ticks_msec() - tv
	# ulkokehä: sisäkehän talojen väliin, portin suunta ja tien tukko vapaina, tasaiselle maalle
	var gp: Variant = _gate_point()
	var gate_ang := atan2((gp as Vector2).y - c.y, (gp as Vector2).x - c.x) if gp != null else 0.0
	var placed := 0
	for i in 24:
		if placed >= n - inner:
			break
		var ang := TAU * (float(i % 12) + 0.5) / 12.0 + (0.13 if i >= 12 else 0.0)
		if absf(wrapf(ang - gate_ang, -PI, PI)) < 0.45:
			continue
		var pos := c + Vector2(cos(ang), sin(ang)) * village_radius * (0.77 if i < 12 else 0.72)
		var id := str(ring[(start + i) % ring.size()])
		var yaw := atan2(c.x - pos.x, c.y - pos.y)
		if not village_side(pos) or not _footprint_flat(id, pos, yaw, 0.35):
			continue
		if houses.any(func(h: Dictionary) -> bool: return Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z).distance_to(pos) < 9.0):
			continue
		if _add_house(id, pos, yaw, placed % 2 == 0, placed % 3 == 2):
			placed += 1
	vp["outer"] = Time.get_ticks_msec() - tv
	# reunarakennukset (aita ja kasvillisuus väistävät): yksi kutakin, ensimmäinen vapaa ja loiva paikka
	var edge := _ids("house", "edge")
	for k in edge.size():
		var id: String = edge[k]
		var half := _foot_radius(id)
		for t in 8:
			var ang := TAU * (0.125 + 0.25 * float(k) + 0.125 * float(t)) + 0.3
			var rad := village_radius * 0.95 + half + 2.5
			var pos := Vector2(c.x + cos(ang) * rad, c.y + sin(ang) * rad)
			var g: Variant = ground_at(pos.x, pos.y)
			if g == null or not village_side(pos) or not _gentle(g, 0.92) or not _footprint_flat(id, pos, atan2(c.x - pos.x, c.y - pos.y), 0.5):
				continue
			if _add_house(id, pos, atan2(c.x - pos.x, c.y - pos.y)):
				avoid.append([pos, half + 3.0])
				break
	vp["edge"] = Time.get_ticks_msec() - tv
	# keskusaukion rekvisiitta
	var g0: Variant = ground_at(c.x, c.y)
	if g0 != null:
		var wagon := _meshy_piece("handcart")
		wagon.position = (g0 as Vector3) + Vector3(2.0, 0.0, -1.5)
		wagon.rotation.y = rng.randf() * TAU
		add_child(wagon)
		_settle(wagon, 1.4)
		for k in 4:
			var cr := _meshy_piece("wooden_crate")
			var ca := rng.randf() * TAU
			var cp := Vector2(c.x + cos(ca) * 4.0, c.y + sin(ca) * 4.0)
			var cg: Variant = ground_at(cp.x, cp.y)
			if cg != null:
				cr.position = cg
				cr.rotation.y = rng.randf() * TAU
				add_child(cr)
				_settle(cr, 0.5)
	vp["square"] = Time.get_ticks_msec() - tv
	_village_dressing(c)
	vp["dressing"] = Time.get_ticks_msec() - tv
	_fence(c, village_radius * 0.95)
	vp["fence"] = Time.get_ticks_msec() - tv
	_villagers(c)
	vp["villagers"] = Time.get_ticks_msec() - tv
	_caravan()
	vp["caravan"] = Time.get_ticks_msec() - tv
	stats["village_parts"] = vp


## Travellers with a handcart walking the road between the cave mouth and the village (Caravan: route follower, yields to the player).
func _caravan() -> void:
	var pts: Array = (cfg.get("route", {}) as Dictionary).get("points", [])
	if strip != null and cfg.has("strip_route"):
		pts = cfg["strip_route"]   # metsätien liikenne: tie solasta kylän portille
	if pts.size() < 2:
		return
	var route: Array = []
	for p in pts:
		var g: Variant = ground_at(float(p[0]), float(p[1]))
		if g != null and village_side(Vector2(float(p[0]), float(p[1]))):
			route.append((g as Vector3) + Vector3(1.6, 0.0, 0.0))   # walks beside the road centre line
	if route.size() < 2:
		return
	var van := Caravan.new()
	van.route = route
	van.name = "Caravan"
	var cart_holder := Node3D.new()   # kallistus kääntämättömän akselin ympäri; malli itse käännetään kulkusuuntaan
	van.add_child(cart_holder)
	var cart := _meshy_piece("handcart")
	cart.rotation.y = PI * 0.5   # mallin pitkä akseli on x: aisat edelle kulkusuuntaan (-z)
	cart_holder.add_child(cart)
	van.cart = cart_holder
	van.ground = ground_at
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var box := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 1.2, 2.2)
	box.shape = bs
	box.position = Vector3(0, 0.6, 0)
	body.add_child(box)
	van.add_child(body)
	for k in 2:
		var rig := GoblinRig.create([Color(0.6, 0.5, 0.42), Color(0.42, 0.5, 0.58)][k])
		rig.scale = Vector3.ONE * 1.05
		rig.position = Vector3(-1.1 + 2.2 * float(k), 0, 1.6 - 0.8 * float(k))
		van.add_child(rig)
		van.walkers.append(rig)
		var ap := GoblinRig.anim_player(rig)
		if ap != null:
			van._anims.append(ap)
	add_child(van)


## Asukkaat (world/villager.gd): kulkevat kaivon, kojun, penkin ja talojen ovien väliä; yöksi asuttuihin taloihin. Vartiopaikat portille (`guard_posts`).
var guard_posts: Array = []      ## [paikka, katseen kohde, kierroksen pisteet]


## Kohta, josta tie tulee kylään (portin suunta): metsätien kylää edeltävä kohta tai ulkoalueen reitin pää.
func _gate_point() -> Variant:
	if cfg.has("gate_from"):
		return Vector2(float(cfg["gate_from"][0]), float(cfg["gate_from"][1]))
	var road: Array = cfg.get("route", {}).get("points", [])
	if road.size() >= 2:
		return Vector2(float(road[road.size() - 1][0]), float(road[road.size() - 1][1]))
	return null


func _ground_point(xz: Vector2) -> Variant:
	return ground_at(xz.x, xz.y)


func _villagers(c: Vector2) -> void:
	var spots: Array = []
	for it in [[Vector2(-1.5, 4.6), Vector2(-1.5, 5.8), "interact"], [Vector2(6.5, 1.8), Vector2(6.5, 3.0), "work"], [Vector2(0.0, -5.6), Vector2(0.0, -7.0), "interact"],
			[Vector2(-5.5, 4.9), Vector2(-5.5, 6.0), "idle"], [Vector2(2.0, 1.0), Vector2(0.0, 0.0), "idle"], [Vector2(-5.2, -3.0), Vector2(-6.5, -3.0), "work"]]:
		var at: Variant = ground_at((c + (it[0] as Vector2)).x, (c + (it[0] as Vector2)).y)
		var look: Variant = ground_at((c + (it[1] as Vector2)).x, (c + (it[1] as Vector2)).y)
		if at != null and look != null:
			spots.append([at, look, it[2]])
	var doors: Array = []
	for h in houses:
		if bool(h.get("boarded", false)) or bool(h.get("inn", false)):
			continue
		var pos: Vector3 = h["pos"]
		var yaw: float = h["yaw"]
		var xz := Vector2(pos.x, pos.z) + Vector2(sin(yaw), cos(yaw)) * (float(h["d"]) * 0.5 + 1.0)
		var d: Variant = ground_at(xz.x, xz.y)
		if d != null:
			doors.append(d)
			spots.append([d, Vector3(pos.x, (d as Vector3).y, pos.z), "idle"])
			var lamp := OmniLight3D.new()   # oven lyhty / ikkunan kajo: syttyy hämärissä (apply_hour); valonlähde näkee hiiviskelijän
			lamp.light_color = Color(1.0, 0.62, 0.3)
			lamp.omni_range = 7.0
			lamp.light_energy = 1.6
			lamp.shadow_enabled = false
			lamp.visible = false
			lamp.add_to_group("light_sources")
			add_child(lamp)
			var lp := (d as Vector3) + Vector3(0, 2.2, 0) - Vector3(sin(yaw), 0, cos(yaw)) * 0.6
			lamp.position = to_local(lp) if is_inside_tree() else lp
			night_lights.append(lamp)
	if spots.is_empty():
		return
	var who := ["vil_villager_man", "vil_villager_woman", "vil_elder", "vil_blacksmith", "vil_hunter", "vil_boy", "vil_monk", "vil_merchant",
		"vil_villager_man", "vil_villager_woman", "vil_villager_woman", "vil_boy"]   # jälkimmäiset eri sävyisinä
	var tints := [Color(0.72, 0.82, 1.0), Color(1.0, 0.8, 0.72), Color(0.8, 1.0, 0.78), Color(1.0, 0.92, 0.7)]
	for i in who.size():
		var v := Villager.new()
		v.model_id = who[i]
		if i >= 8:
			v.tint = tints[i - 8]
		v.region = get_parent() as Region
		v.spots = spots
		v.home = doors[i % doors.size()] if not doors.is_empty() else (spots[0][0] as Vector3)
		v.position = (spots[i % spots.size()][0] as Vector3) + Vector3(0.4 * float(i % 3), 0.0, 0.3 * float(i % 2))
		if inn != null and i % 2 == 0:
			v.evening = _inn_spots()   # joka toinen asukas viettää illan majatalossa
		add_child(v)
		for entry in (DataDB.dialogue.get("speakers", {}) as Dictionary).get("village", []):   # puhuttavat asukkaat datasta
			if (entry.has("index") and int(entry["index"]) == i) or (not entry.has("index") and str(entry["model"]) == who[i] and i < 8):   # index: tietty asukas (sävytetyt toistot)
				var talk := DialogueTrigger.new()
				talk.dialogue_id = str(entry["dialogue"])
				talk.speaker = str(entry["name"])
				talk.position = Vector3(0, 0.9, 0)
				v.add_child(talk)
	_inn_keeper()
	# vartiopaikat: portti (reitin suunnasta) ja kierros kylän läpi
	var gate_dir := Vector2(1, 0)
	var gp: Variant = _gate_point()
	if gp != null:
		gate_dir = ((gp as Vector2) - c).normalized()   # sama suunta kuin aidan aukolla
	var gate: Variant = ground_at((c + gate_dir * village_radius * 0.9).x, (c + gate_dir * village_radius * 0.9).y)
	var outside: Variant = ground_at((c + gate_dir * village_radius * 1.6).x, (c + gate_dir * village_radius * 1.6).y)
	if gate != null and outside != null:
		guard_posts.append([gate, outside, []])
		guard_posts.append([spots[2 % spots.size()][0], gate, [spots[2 % spots.size()][0], spots[0][0], spots[1 % spots.size()][0]]])


## Majatalon iltapaikat maailmassa [paikka, katseen kohde, animaatio].
func _inn_spots() -> Array:
	var out: Array = []
	for sp in inn.inside_spots:
		out.append([inn.world_of(sp[0]), inn.world_of(sp[1]), sp[2]])
	return out


## Majatalon isäntä tiskin takana (puhuja `speakers.inn`); kylän valppaus ei aja häntä sisään.
func _inn_keeper() -> void:
	if inn == null:
		return
	var at := inn.world_of(inn.keeper_spot)
	var look := inn.world_of(inn.keeper_spot + Vector3(0, 0, 2.0))
	var v := Villager.new()
	v.model_id = "vil_villager_man"
	v.tint = Color(0.95, 0.85, 0.7)
	v.region = get_parent() as Region
	v.keeper = true
	v.spots = [[at, look, "idle"]]
	v.home = at
	v.position = at
	add_child(v)
	for entry in (DataDB.dialogue.get("speakers", {}) as Dictionary).get("inn", []):
		var talk := DialogueTrigger.new()
		talk.dialogue_id = str(entry["dialogue"])
		talk.speaker = str(entry["name"])
		talk.position = Vector3(0, 0.9, 0)
		v.add_child(talk)


## Kylän koristeet: kaivo, kärryt, pöytä ja kyltti keskustan lähellä sekä tynnyreitä, laatikoita, polttopuita ja lyhtyjä talojen ovien vieressä. Oma satunnaislukugeneraattori (ei siirrä kasvillisuutta).
func _village_dressing(c: Vector2) -> void:
	var drng := RandomNumberGenerator.new()
	drng.seed = hash([int(c.x), int(c.y)])
	var items: Array = []   # [tunnus, paikka xz]
	items.append(["stone_well", c + Vector2(-1.5, 5.8)])
	items.append(["handcart", c + Vector2(6.5, 3.0)])
	items.append(["hay_bale", c + Vector2(-6.5, -3.0)])
	items.append(["market_stall", c + Vector2(0.0, -7.0)])
	items.append(["wooden_bench", c + Vector2(-5.5, 6.0)])
	items.append(["wooden_signpost", c + Vector2(village_radius * 0.8, 0.0)])
	var goods := ["wooden_barrel", "wooden_crate", "firewood_stack", "clay_pot"]
	var hi := 0
	for h in houses:
		var pos: Vector3 = h["pos"]
		var yaw: float = h["yaw"]
		var fwd := Vector3(sin(yaw), 0, cos(yaw))   # talon etupuoli (ovi)
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		var front := Vector2(pos.x, pos.z) + Vector2(fwd.x, fwd.z) * (float(h["d"]) * 0.5 + 1.4)
		var sx := (1.0 if drng.randf() < 0.5 else -1.0) * (float(h["w"]) * 0.5 - 0.4)
		if bool(h.get("boarded", false)):
			hi += 1
			continue   # hylätyn talon edessä ei tavaroita
		items.append([goods[drng.randi() % goods.size()], front + Vector2(side.x, side.z) * sx])
		if hi % 2 == 0:
			items.append(["hanging_lantern", front - Vector2(side.x, side.z) * sx])   # lyhty oven toisella puolella
		hi += 1
	var placed: Array[Vector2] = []
	for it in items:
		var id: String = it[0]
		var xz: Vector2 = it[1]
		var r := _foot_radius(id)
		var g: Variant = ground_at(xz.x, xz.y)
		if g == null:
			continue
		var blocked := false
		var cd := xz.distance_to(c)
		var gc0: Variant = ground_at(c.x, c.y)
		if gc0 != null and absf((g as Vector3).y - (gc0 as Vector3).y) > 1.0:
			blocked = true   # kylän reunan kuoppa: maasto ja fysiikkalattia eroavat (audit: upotus)
		if absf(cd - 4.0) < r + 0.9 or xz.distance_to(c + Vector2(2.0, -1.5)) < r + 2.2:
			blocked = true   # keskusaukion laatikkorengas (säde 4 m) ja kärry (c + (2, -1,5)) ovat jo paikoillaan
		var half := maxf(r, 0.4)   # jalanjäljen puolikas
		for dx in [-1.0, 1.0]:
			for dz in [-1.0, 1.0]:
				var gc: Variant = ground_at(xz.x + dx * half, xz.y + dz * half)
				if gc == null or absf((gc as Vector3).y - (g as Vector3).y) > 0.2:
					blocked = true   # rinne: esine upottaisi tai leijuisi
		for q in placed:
			if q.distance_to(xz) < r * 2.0 + 1.0:
				blocked = true   # ei päällekkäin toisen esineen kanssa
		for h in houses:
			var hp: Vector3 = h["pos"]
			var hy: float = h["yaw"]
			var rel := xz - Vector2(hp.x, hp.z)
			var lx := rel.x * cos(hy) - rel.y * sin(hy)   # talon oma koordinaatisto (ovi +z)
			var lz := rel.x * sin(hy) + rel.y * cos(hy)
			if absf(lx) < float(h["w"]) * 0.5 + r + 0.6 and absf(lz) < float(h["d"]) * 0.5 + r + 0.6:   # +0,6 m: katon ulkonema
				blocked = true   # ei talon sisään
		if blocked:
			continue
		placed.append(xz)
		var node := _meshy_piece(id)
		node.position = g
		node.rotation.y = drng.randf() * TAU
		add_child(node)
		_settle(node, 1.2)


func _fence(c: Vector2, radius: float) -> void:
	var seg := float(asset_defs()["wooden_fence"]["size"])
	var n := int(radius * TAU / seg)
	var gate_ang := NAN
	var gp: Variant = _gate_point()
	if gp != null:
		var ge: Vector2 = gp
		gate_ang = atan2(ge.y - c.y, ge.x - c.x)   # portti aidassa reitin päässä (O7)
		var gdir := Vector2(cos(gate_ang), sin(gate_ang))
		_place("wooden_signpost", c + gdir * (radius + 1.3) + Vector2(-gdir.y, gdir.x) * 3.2, atan2(gdir.x, gdir.y), 1.0, "gate_sign")
	for i in n:
		var a := TAU * float(i) / float(n)
		if not is_nan(gate_ang) and absf(wrapf(a - gate_ang, -PI, PI)) < 2.8 / radius:
			continue   # portti: reitin kohdalla aita on auki
		if i % 3 == 0:
			continue   # aukkoja kulkuväyliksi
		var p := Vector2(c.x + cos(a) * radius, c.y + sin(a) * radius)
		var g: Variant = ground_at(p.x, p.y)
		if g == null:
			continue
		var f := _meshy_piece("wooden_fence")
		f.position = g
		f.rotation.y = -a + PI * 0.5
		add_child(f)
		_settle(f, 1.0)
