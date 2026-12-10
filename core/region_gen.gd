class_name RegionGen
extends RefCounted
## Alueen alkutila: viholliset, esineet ja arkut sijoitetaan kerran siemenluvusta alueen ensimmäisellä käynnillä.
## Sen jälkeen tila elää WorldStatessa. Ei solmuriippuvuuksia, joten testattavissa.

const MIN_ENEMY_DIST_FROM_SPAWN := 12.0
const MIN_SPACING := 3.0


static func region_rng(world_seed: int, region_id: String, salt: int = 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = (world_seed * 1000003 + hash(region_id) + salt * 7919) & 0x7fffffff
	return r


## Circles (x, z, radius) covered by built rock in the area being populated (RoomFeatures): nothing random lands inside them.
static var keep_out: Array[Vector3] = []


## Satunnainen pystysuora lattiapiste jonkin salin sisältä. Palauttaa null, jos sopivaa paikkaa ei löydy.
static func pick_floor(sdf: CaveSdf, rng: RandomNumberGenerator, avoid: Array, min_dist: float, taken: Array = [], spacing: float = MIN_SPACING, flat: bool = false) -> Variant:
	var halls: Array = sdf.areas if not sdf.areas.is_empty() else sdf.halls
	for _try in (160 if flat else 60):   # tasaiselle paikalle (irtotavara) tarvitaan enemmän yrityksiä: tiukka jalanjälkitarkistus hylkää paljon
		var h: Dictionary = halls[rng.randi() % halls.size()]
		var c: Vector3 = h["c"]
		var r: Vector3 = h["r"]
		var ang := rng.randf() * TAU
		var rad := sqrt(rng.randf()) * 0.85
		var x := c.x + cos(ang) * r.x * rad
		var z := c.z + sin(ang) * r.z * rad
		var p := Vector3(x, 0.0, z)
		var ok := true
		for k in keep_out:
			if Vector2(x - k.x, z - k.y).length() < k.z:
				ok = false
				break
		for a in avoid:
			if Vector2(p.x - a.x, p.z - a.z).length() < min_dist:
				ok = false
				break
		if not ok:
			continue
		for t in taken:
			if Vector2(p.x - t.x, p.z - t.z).length() < spacing:
				ok = false
				break
		if not ok:
			continue
		var top := c.y + r.y
		var y := sdf.floor_y(x, z, minf(top, sdf.bounds_max.y - 1.0), sdf.bounds_min.y)
		if y == -INF or y > c.y - float(h["r_low"]) + 3.0 or y < c.y - float(h["r_low"]) - 4.0:   # enintään 3 m salin lattian yläpuolella (pilarin kärki tai korkea kieleke ei ole saavutettava paikka)
			continue
		p.y = y
		var fine := sdf.floor_y_ref(x, z, y + 0.4, y - 0.4, 0.05)   # lattian on löydyttävä myös hienolla askeleella (kentässä voi olla ohuita, alle 5 cm:n kiekkoja, jotka eivät ole lattiaa)
		if fine == -INF or absf(fine - y) > 0.03:
			continue
		if _slope_ok(sdf, p) == false:
			continue
		if flat and not is_flat(sdf, p):
			continue
		return p
	return null


static func _slope_ok(sdf: CaveSdf, p: Vector3) -> bool:
	var e := 0.35
	var q := p + Vector3(0, 0.3, 0)
	var g := Vector3(
		sdf.air(q + Vector3(e, 0, 0)) - sdf.air(q - Vector3(e, 0, 0)),
		sdf.air(q + Vector3(0, e, 0)) - sdf.air(q - Vector3(0, e, 0)),
		sdf.air(q + Vector3(0, 0, e)) - sdf.air(q - Vector3(0, 0, e)))
	if g.length() < 0.0001:
		return false
	return (-g.normalized()).y > 0.8


static func _pick_type(rng: RandomNumberGenerator, list: Array) -> String:
	var total := 0.0
	for e in list:
		total += float(e["weight"])
	var roll := rng.randf() * total
	for e in list:
		roll -= float(e["weight"])
		if roll <= 0.0:
			return str(e["type"])
	return str(list[-1]["type"])


## Täyttää alueen tilan (pesät, esineet, arkut, vartija). Idempotentti: ei tee mitään, jos alue on jo generoitu.
static func populate(world: WorldState, region_id: String, def: Dictionary, sdf: CaveSdf) -> void:
	var st := world.region(region_id)
	if st["generated"]:
		return
	var rng := region_rng(world.world_seed, region_id)
	keep_out = RoomFeatures.solid_circles(region_id, def)
	var spawn := Vector3(float(def["spawn"][0]), 0.0, float(def["spawn"][1]))
	var avoid: Array = [spawn]
	var pool_pts: Array = []
	for bs in (def["cave"] as Dictionary).get("basins", []):   # nothing is placed inside a swim pool: a ring of avoid points covers it (each repels the usual minimum distance)
		if bool(bs.get("swim", false)):
			for k in 8:
				var a := TAU * float(k) / 8.0
				pool_pts.append(Vector3(float(bs["center"][0]) + cos(a) * 8.0, 0.0, float(bs["center"][1]) + sin(a) * 8.0))
	avoid.append_array(pool_pts)
	for t in def.get("transitions", []):
		avoid.append(Vector3(float(t["pos"][0]), 0.0, float(t["pos"][1])))
	var taken: Array = []
	var nest_pos: Array = []
	var ncfg: Dictionary = DataDB.ecology["nest"]
	for nd in def.get("nests", []):
		var p: Variant = null
		if nd.has("pos"):
			p = Vector3(float(nd["pos"][0]), float(nd["pos"][1]), float(nd["pos"][2]))   # kiinteä paikka datassa (tasainen alusta SDF:ssä)
		else:
			p = pick_floor(sdf, rng, avoid, MIN_ENEMY_DIST_FROM_SPAWN, nest_pos, 14.0)
		if p == null:
			continue
		nest_pos.append(p)
		taken.append(p)
		(st["nests"] as Array).append({
			"id": str(nd["id"]), "species": str(nd["species"]), "pop": float(nd["start"]), "cap": float(nd["cap"]),
			"destroyed": false, "pos": [p.x, p.y, p.z], "guards": int(nd["guards"]),
			"leader": str(nd.get("leader", "")), "leader_alive": nd.has("leader") and rng.randf() < float(nd.get("leader_chance", 1.0)),
			"hp": float(ncfg["hp"]), "rewarded": false, "birth_accum": 0.0,
			"route": nd.get("route", []), "night_route": nd.get("night_route", []),
				"status": str(nd.get("status", "established")), "age_h": 0.0, "empty_h": 0.0, "destroyed_h": 0.0,
		})
	var items: Dictionary = def.get("items", {})
	var site_avoid: Array = nest_pos.duplicate()   # rakennetut kokonaisuudet (rauniot) pidetään vapaina irtoesineistä
	site_avoid.append_array(pool_pts)
	for lm in def.get("landmarks", []):
		if str(lm["kind"]) == "ruin" or str(lm["kind"]) == "dwarf_hall":
			var lc := Vector3(float(lm["pos"][0]), 0.0, float(lm["pos"][1]))
			site_avoid.append(lc)
			if str(lm["kind"]) == "dwarf_hall":   # the stone-kin quarter (data/ruins.json) fills ~15 m around the centre: rings of avoid points keep loose items out of its houses
				for ring in [[7.0, 6], [13.0, 10]]:
					for k in int(ring[1]):
						var ang := TAU * float(k) / float(ring[1])
						site_avoid.append(lc + Vector3(cos(ang), 0.0, sin(ang)) * float(ring[0]))
	for cc in def.get("caches", []):   # kätköjen kohdat vapaiksi irtoesineistä (proppitarkistus: esine kätkön päällä)
		taken.append(Vector3(float(cc["pos"][0]), 0.0, float(cc["pos"][1])))
	for item_type in items:
		for _i in int(items[item_type]):
			var p: Variant = pick_floor(sdf, rng, site_avoid, 7.5, taken, MIN_SPACING, true)   # ei pesäalustan reunalla (pinnan meshaus pyöristää jyrkän reunan)
			if p == null:
				continue
			if (p as Vector3).y > float(def.get("item_max_y", INF)):
				continue   # korkeita kerroksia (tornin rampit) ei vielä yhdistetä navigointiin: esineitä vain alatasolle
			taken.append(p)
			(st["items"] as Array).append({"id": world.new_id(), "type": item_type, "pos": [p.x, p.y - Placement.SINK, p.z]})
	for _i in int(def.get("loose_equipment", 1)):
		var ep: Variant = pick_floor(sdf, rng, avoid + site_avoid, 7.5, taken, MIN_SPACING, true)
		if ep != null and (ep as Vector3).y <= float(def.get("item_max_y", INF)):
			taken.append(ep)
			(st["items"] as Array).append({"id": world.new_id(), "type": pick_equipment(rng, int(def.get("equipment_tier", 1))), "pos": [ep.x, ep.y - Placement.SINK, ep.z]})
	# Arkut vain aarrehuoneissa (ei satunnaista sijoittelua): arkku huoneen keskellä, katse ovelle päin
	for tr in def.get("treasure_rooms", []):
		var rw: Dictionary = DataDB.rooms.get("reward", {})
		var rtier := int(def.get("equipment_tier", 1)) + int(rw.get("tier_bonus", 0))   # harvinainen löytö: korkeampi taso kuin alueen muut esineet
		var contents: Array = [{"kind": "equip", "id": pick_equipment(rng, rtier)}]
		var n_equip := maxi(int(rw.get("min_equipment", 1)), 2 if int(tr["w"]) * int(tr["d"]) >= 48 else 1)
		for _e in n_equip - 1:
			contents.append({"kind": "equip", "id": pick_equipment(rng, rtier)})
		if bool(tr.get("map", false)):
			contents.append({"kind": "key", "id": "map"})
		for item_type in ["mineral", "glow_mushroom"]:
			if rng.randf() < 0.3:
				contents.append({"kind": "item", "id": item_type, "count": rng.randi_range(1, 2)})
		var yaw := 0.0
		match str(tr["door"]):
			"+x": yaw = PI * 0.5
			"-x": yaw = -PI * 0.5
			"+z": yaw = 0.0
			"-z": yaw = PI
		var sec: Dictionary = (DataDB.rooms.get("security", {}) as Dictionary).get(region_id, {}).get(str(tr["id"]), {})   # lukitus (data/rooms.json security)
		(st["chests"] as Array).append({"id": world.new_id(), "pos": [tr["pos"][0], tr["pos"][1], tr["pos"][2]], "yaw": yaw, "opened": false, "kind": "chest", "label": "Chest", "contents": contents, "room": str(tr["id"]), "style": "stone" if str(tr["style"]) == "vault" else "", "lock": sec.get("lock", {}), "lock_hint": str(sec.get("hint", ""))})
	# laiduntavien suurten olentojen laidunpaikoilla on kivi-ainesta (palkinto, jonka vuoksi paikoille kannattaa palata)
	for w in def.get("wanderers", []):
		for gs in w.get("grazing", []):
			for _k in 1:
				for _try in 300:   # pilarisalin laidunpaikalla tasaista on vähän: enemmän yrityksiä
					var rad := 3.6 + 2.0 * float(_try) / 300.0   # etsintäalue laajenee, jos tasaista ei löydy
					var mx := float(gs[0]) + rng.randf_range(-rad, rad)
					var mz := float(gs[1]) + rng.randf_range(-rad, rad)
					var my := sdf.floor_y(mx, mz, minf(sdf.bounds_max.y - 1.0, 40.0), sdf.bounds_min.y)
					if my != -INF and is_flat(sdf, Vector3(mx, my, mz)):
						var too_close := false
						for other in st["items"]:
							if Vector2(float(other["pos"][0]) - mx, float(other["pos"][2]) - mz).length() < 1.0:
								too_close = true   # kivi-ainekset eivät leikkaa toisiaan (proppitarkistus)
								break
						for cc in def.get("caches", []):
							if Vector2(float(cc["pos"][0]) - mx, float(cc["pos"][1]) - mz).length() < 1.5:
								too_close = true   # ei kätkön päälle
						if too_close:
							continue
						if too_close:
							continue
						(st["items"] as Array).append({"id": world.new_id(), "type": "mineral", "pos": [mx, my - Placement.SINK, mz]})
						break
	# jättiläisten kätkö: jättiläisen elintilassa on aarre (palkinto, jonka vuoksi sinne kannattaa palata); ei kuoleman pudotusta eikä areenaa
	for g in def.get("giants", []):
		var at: Array = g.get("cache_at", [float(g["pos"][0]) + 3.5, float(g["pos"][1]) + 2.0])   # cache_at: käsin valittu tasainen kohta (oletuskohta voi osua rinteeseen)
		_add_cache(st, sdf, def, rng, g, world, float(at[0]), float(at[1]))
	# vartijan takana olevan kammion kätkö
	for sn in def.get("sentinels", []):
		_add_cache(st, sdf, def, rng, sn, world, float(sn["hoard_pos"][0]), float(sn["hoard_pos"][1]))
	# kätköt (esim. kuopan pohja, seinäkolo): käsin sijoitetut löydöt, joiden vuoksi tutkiminen palkitaan
	for cc in def.get("caches", []):
		_add_cache(st, sdf, def, rng, cc, world, float(cc["pos"][0]), float(cc["pos"][1]))
	st["last_sim"] = world.game_hours
	st["generated"] = true


static func _add_cache(st: Dictionary, sdf: CaveSdf, def: Dictionary, rng: RandomNumberGenerator, g: Dictionary, world: WorldState, gx: float, gz: float) -> void:
	var gy := sdf.floor_y(gx, gz, float(g["y"]) + 2.0 if g.has("y") else minf(sdf.bounds_max.y - 1.0, 40.0), sdf.bounds_min.y)   # `y`: halls on top of each other
	if gy == -INF:
		return
	var loot: Array = []
	for _k in int((g.get("hoard", {}) as Dictionary).get("equipment", 2)):
		loot.append({"kind": "equip", "id": pick_equipment(rng, int(def.get("equipment_tier", 1)) + 1)})
	if bool(g.get("map", false)):
		loot.push_front({"kind": "key", "id": "map"})
	for item_id in g.get("items", {}):
		loot.append({"kind": "item", "id": str(item_id), "count": int((g.get("items", {}) as Dictionary)[item_id])})
	var chest := {"id": world.new_id(), "pos": [gx, gy, gz], "yaw": 0.0, "opened": false, "kind": "cache", "label": "Cache", "contents": loot, "room": ""}
	if g.has("style"):
		chest["style"] = str(g["style"])   # käsin valittu kätkötyyli (muuten arvotaan)
	if g.has("egg"):   # ainutkertainen kätkö (data/stashes.json eggs): oma kohtaus ja tekstit; tyyli vain oletusajoiksi
		chest["egg"] = str(g["egg"])
		chest["style"] = str(g.get("style", "niche"))
		chest["yaw"] = deg_to_rad(float(g.get("yaw_deg", 0.0)))
		for gid in g.get("gear", []):   # kohtaukseen kuuluva tietty varuste (esim. edellisen asukkaan tavarat)
			loot.push_front({"kind": "equip", "id": str(gid)})
	(st["chests"] as Array).append(chest)


## Satunnainen varuste alueen tasolle (tier tai sen alapuolelta); jo omistetut vältetään, jos mahdollista.
static func pick_equipment(rng: RandomNumberGenerator, tier: int, owned: Array = []) -> String:
	var pool: Array = []
	var weights: Array = []
	for id in DataDB.equipment["items"]:
		var t := int(DataDB.equipment["items"][id]["tier"])
		if t <= tier and t >= tier - 1:
			if id in owned:
				continue
			pool.append(id)
			weights.append(2.0 if t == tier else 1.0)
	if pool.is_empty():
		for id in DataDB.equipment["items"]:
			if int(DataDB.equipment["items"][id]["tier"]) <= tier:
				pool.append(id)
				weights.append(1.0)
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := rng.randf() * total
	for i in pool.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return str(pool[i])
	return str(pool[-1])



## Luonnollinen piilo: lattiapiste, jonka vieressä on kallioseinä (kolo tai nurkka), ja suunta avoimeen tilaan päin.
static func pick_nook(sdf: CaveSdf, rng: RandomNumberGenerator, avoid: Array, min_dist: float, taken: Array) -> Dictionary:
	for _try in 120:
		var p: Variant = pick_floor(sdf, rng, avoid, min_dist, taken)
		if p == null:
			continue
		var walls := 0
		var best_dir := Vector3.ZERO
		var best_free := -1.0
		for k in 8:
			var a := TAU * float(k) / 8.0
			var dir := Vector3(cos(a), 0.0, sin(a))
			var free := 0.0
			for step in [0.8, 1.4, 2.0, 3.0]:
				if sdf.air(p + dir * step + Vector3(0, 0.9, 0)) < 0.0:
					free = step
				else:
					break
			if free < 1.6:
				walls += 1
			if free > best_free:
				best_free = free
				best_dir = dir
		if walls >= 3 and best_free >= 2.0:
			return {"pos": p, "yaw": atan2(best_dir.x, best_dir.z)}
	return {}



## Tasainen paikka: pinnan normaali lähes pystysuora ja lattia vaihtelee alle 8 cm 0,45 m säteellä (irtotavaralle).
static func is_flat(sdf: CaveSdf, p: Vector3) -> bool:
	var q := p + Vector3(0, 0.3, 0)
	var e := 0.3
	var g := Vector3(
		sdf.air(q + Vector3(e, 0, 0)) - sdf.air(q - Vector3(e, 0, 0)),
		sdf.air(q + Vector3(0, e, 0)) - sdf.air(q - Vector3(0, e, 0)),
		sdf.air(q + Vector3(0, 0, e)) - sdf.air(q - Vector3(0, 0, e)))
	if g.length() < 0.0001 or (-g.normalized()).y < 0.965:
		return false
	# jalanjälki: keskipiste ja neljä kulmaa (Placement), korkeusero enintään MAX_SPREAD
	var ground := func(x: float, z: float) -> Vector3:
		return Vector3(x, sdf.floor_y(x, z, p.y + 0.6, p.y - 0.6, 0.05), z)
	return Placement.fits(ground, p.x, p.z, 0.65) and absf((ground.call(p.x, p.z) as Vector3).y - p.y) < 0.1
