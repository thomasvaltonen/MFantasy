class_name Presence
extends RefCounted
## Läsnäolon syy: jokaisella viholliselle on syy ja ankkuri (data/presence.json). Ketään ei synny ilman syytä.
## Pesän ulkopuoliset yksilöt syntyvät simulaation tapahtumista (ylikansoitus, nälkä, sota, raadot).
## Ehdot kirjoitetaan ehtokielellä (stat-lähde: pressure, hunger, at_war, ruined). Solmuriippumaton, testattava.


static func cfg() -> Dictionary:
	return DataDB.presence


static func reasons() -> Dictionary:
	return cfg()["reasons"]


static func is_valid(reason: String, has_anchor: bool) -> bool:
	return has_anchor and reasons().has(reason)


static func text(reason: String) -> String:
	return str(reasons().get(reason, {}).get("text", ""))


## Havainto, ei suora tieto: miltä olennon käytös näyttää ulkopuolisen silmin (Arviointi).
static func hint(reason: String) -> String:
	return str(reasons().get(reason, {}).get("hint", ""))


static func behavior(reason: String) -> String:
	return str(reasons().get(reason, {}).get("behavior", ""))


## Pesän asukkaan syy: vartija/johtaja vartioi, reitillinen kulkee (saalistaja partioi, muut ruokailevat), muut asuvat.
static func resident_reason(is_guard: bool, is_leader: bool, has_route: bool, predator: bool) -> String:
	if is_guard or is_leader:
		return "guarding"
	if has_route:
		return "patrol" if predator else "feeding"
	return "home"


static func _food(n: Dictionary, totals: Dictionary, caps: Dictionary) -> float:
	var prey: Array = Ecology.species(str(n["species"])).get("prey", [])
	if prey.is_empty():
		return 1.0
	var avail := 0.0
	var prey_cap := 0.0
	for p in prey:
		avail += float(totals.get(p, 0.0))
		prey_cap += float(caps.get(p, 0.0))
	return clampf(avail / maxf(prey_cap * 0.5, 0.01), 0.0, 1.0)


static func _nearest(nests: Array, from: Vector3, pred: Callable) -> Variant:
	var best: Variant = null
	var best_d := INF
	for n in nests:
		if not pred.call(n):
			continue
		var p := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
		var d := p.distance_to(from)
		if d < best_d:
			best_d = d
			best = p
	return best


## Ankkurin paikka tapahtumalle; null, jos sopivaa kohdetta ei ole (silloin tapahtumaa ei synny).
static func anchor_for(kind: String, n: Dictionary, st: Dictionary, def: Dictionary) -> Variant:
	var from := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
	var nests: Array = st["nests"]
	match kind:
		"transition":
			var best: Variant = null
			var best_d := INF
			for t in def.get("transitions", []):
				var p := Vector3(float(t["pos"][0]), from.y, float(t["pos"][1]))
				if p.distance_to(from) < best_d:
					best_d = p.distance_to(from)
					best = p
			return best
		"prey_nest":
			var prey: Array = Ecology.species(str(n["species"])).get("prey", [])
			return _nearest(nests, from, func(o: Dictionary) -> bool: return not bool(o["destroyed"]) and str(o["species"]) in prey and float(o["pop"]) >= 1.0)
		"enemy_nest":
			var fid := Factions.of(str(n["species"]))
			return _nearest(nests, from, func(o: Dictionary) -> bool:
				var of := Factions.of(str(o["species"]))
				return not bool(o["destroyed"]) and of != "" and of != fid and Factions.at_war(fid, of))
		"ruined_nest":
			return _nearest(nests, from, func(o: Dictionary) -> bool: return bool(o["destroyed"]))
	return null


## Yksi pelimaailman tunti: ikääntää kulkijat, palauttaa kotiin ehtyneet ja luo uusia tapahtumista. Palauttaa uudet kulkijat.
static func roam_hour(world: WorldState, region_id: String) -> Array:
	var st := world.region(region_id)
	var roamers: Array = st.get("roamers", [])
	st["roamers"] = roamers
	var def := DataDB.region_def(region_id)
	var nests: Array = st["nests"]
	for r in roamers.duplicate():
		r["ttl"] = float(r["ttl"]) - 1.0
		if float(r["ttl"]) <= 0.0:
			var src := world.nest(region_id, str(r["source"]))
			if not src.is_empty() and not bool(src["destroyed"]):
				src["pop"] = minf(float(src["cap"]), float(src["pop"]) + 1.0)
			roamers.erase(r)
	for n in nests:
		n["roam_cd"] = maxf(0.0, float(n.get("roam_cd", 0.0)) - 1.0)
	var made: Array = []
	var totals := {}
	var caps := {}
	var ruined := 0
	var factions_alive := {}
	for n in nests:
		if bool(n["destroyed"]):
			ruined += 1
			continue
		totals[n["species"]] = float(totals.get(n["species"], 0.0)) + float(n["pop"])
		caps[n["species"]] = float(caps.get(n["species"], 0.0)) + float(n["cap"])
		factions_alive[Factions.of(str(n["species"]))] = true
	for n in nests:
		if roamers.size() >= int(cfg()["max_roamers"]):
			break
		if bool(n["destroyed"]) or float(n["pop"]) < 2.0 or float(n.get("roam_cd", 0.0)) > 0.0:
			continue
		var fid := Factions.of(str(n["species"]))
		var war := 0.0
		for other in factions_alive:
			if other != fid and fid != "" and other != "" and Factions.at_war(fid, str(other)):
				war = 1.0
		var stats := {
			"pressure": float(n["pop"]) / maxf(float(n["cap"]), 0.01),
			"hunger": 1.0 - _food(n, totals, caps),
			"at_war": war,
			"ruined": float(ruined),
		}
		for ev in cfg()["events"]:
			if not Conditions.evaluate(ev["when"], {"stats": stats}):
				continue
			var reason := str(ev["reason"])
			var a: Variant = anchor_for(str(reasons()[reason]["anchor"]), n, st, def)
			if a == null:
				continue
			var anchor: Vector3 = a
			n["pop"] = float(n["pop"]) - 1.0
			n["roam_cd"] = float(ev["cooldown_hours"])
			var r := {"id": world.new_id(), "species": str(n["species"]), "reason": reason, "event": str(ev["id"]),
				"anchor": [anchor.x, anchor.y, anchor.z], "source": str(n["id"]), "ttl": float(ev["ttl_hours"]), "away": false}
			roamers.append(r)
			made.append(r)
			break
	return made


static func remove_roamer(world: WorldState, region_id: String, roamer_id: String) -> void:
	var roamers: Array = world.region(region_id).get("roamers", [])
	for r in roamers.duplicate():
		if str(r["id"]) == roamer_id:
			roamers.erase(r)
