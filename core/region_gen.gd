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


## Satunnainen pystysuora lattiapiste jonkin salin sisältä. Palauttaa null, jos sopivaa paikkaa ei löydy.
static func pick_floor(sdf: CaveSdf, rng: RandomNumberGenerator, avoid: Array, min_dist: float, taken: Array = [], spacing: float = MIN_SPACING) -> Variant:
	var halls: Array = sdf.halls
	for _try in 60:
		var h: Dictionary = halls[rng.randi() % halls.size()]
		var c: Vector3 = h["c"]
		var r: Vector3 = h["r"]
		var ang := rng.randf() * TAU
		var rad := sqrt(rng.randf()) * 0.85
		var x := c.x + cos(ang) * r.x * rad
		var z := c.z + sin(ang) * r.z * rad
		var top := c.y + r.y
		var y := sdf.floor_y(x, z, minf(top, sdf.bounds_max.y - 1.0), sdf.bounds_min.y)
		if y == -INF or y > c.y + 2.0 or y < c.y - float(h["r_low"]) - 4.0:
			continue
		var p := Vector3(x, y, z)
		if _slope_ok(sdf, p) == false:
			continue
		var ok := true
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
		if ok:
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
	var spawn := Vector3(float(def["spawn"][0]), 0.0, float(def["spawn"][1]))
	var avoid: Array = [spawn]
	for t in def.get("transitions", []):
		avoid.append(Vector3(float(t["pos"][0]), 0.0, float(t["pos"][1])))
	var taken: Array = []
	var nest_pos: Array = []
	var ncfg: Dictionary = DataDB.ecology["nest"]
	for nd in def.get("nests", []):
		var p: Variant = pick_floor(sdf, rng, avoid, MIN_ENEMY_DIST_FROM_SPAWN, nest_pos, 14.0)
		if p == null:
			continue
		nest_pos.append(p)
		taken.append(p)
		(st["nests"] as Array).append({
			"id": str(nd["id"]), "species": str(nd["species"]), "pop": float(nd["start"]), "cap": float(nd["cap"]),
			"destroyed": false, "pos": [p.x, p.y, p.z], "guards": int(nd["guards"]),
			"leader": str(nd.get("leader", "")), "leader_alive": nd.has("leader"),
			"hp": float(ncfg["hp"]), "rewarded": false, "birth_accum": 0.0,
		})
	var items: Dictionary = def.get("items", {})
	for item_type in items:
		for _i in int(items[item_type]):
			var p: Variant = pick_floor(sdf, rng, [], 0.0, taken)
			if p == null:
				continue
			taken.append(p)
			(st["items"] as Array).append({"id": world.new_id(), "type": item_type, "pos": [p.x, p.y + 0.05, p.z]})
	if rng.randf() < float(def.get("chest_chance", 0.0)):
		var cp: Variant = pick_floor(sdf, rng, avoid, 8.0, taken)
		if cp != null:
			(st["chests"] as Array).append({"id": world.new_id(), "pos": [cp.x, cp.y, cp.z], "yaw": rng.randf() * TAU, "opened": false})
	st["guardian_alive"] = def.has("guardian")
	st["last_sim"] = world.game_hours
	st["generated"] = true
