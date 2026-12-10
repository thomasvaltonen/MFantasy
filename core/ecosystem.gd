class_name Ecosystem
extends RefCounted
## Abstrakti ekosysteemisimulaatio: pesien populaatiot kasvavat, saalistajat syövät saaliita, tuhotut pesät kuolevat pois.
## Deterministinen (ei satunnaisuutta), ja ajetaan kerran pelimaailman tunnissa alueille, joita pelaaja ei juuri nyt näe.
## Ei solmuriippuvuuksia, joten testattavissa ja bottiajettavissa ilman grafiikkaa.


## Yksi pelimaailman tunti yhden alueen pesille. nests = WorldState.region(id)["nests"].
static func step_hour(nests: Array) -> void:
	var nest_cfg: Dictionary = DataDB.ecology["nest"]
	var imm := float(nest_cfg["immigration_per_hour"])
	_lifecycle(nests)
	# saaliiden kokonaismäärä lajeittain
	var totals := {}
	var caps := {}
	for n in nests:
		if bool(n["destroyed"]) or str(n.get("status", "")) == "abandoned":
			continue
		var sp: String = n["species"]
		totals[sp] = float(totals.get(sp, 0.0)) + float(n["pop"])
		caps[sp] = float(caps.get(sp, 0.0)) + float(n["cap"])
	var kills_by_species := {}
	for n in nests:
		if str(n.get("status", "")) == "abandoned":
			continue
		if bool(n["destroyed"]):
			n["pop"] = maxf(0.0, float(n["pop"]) - maxf(0.5, float(n["cap"]) / 8.0))   # iso pesä (hautakumpu 10) tyhjenee samassa ajassa kuin pieni
			continue
		var info: Dictionary = Ecology.species(str(n["species"]))
		var pop := float(n["pop"])
		var cap := float(n["cap"])
		var food := 1.0
		var prey: Array = info.get("prey", [])
		if not prey.is_empty():
			var avail := 0.0
			var prey_cap := 0.0
			for p in prey:
				avail += float(totals.get(p, 0.0))
				prey_cap += float(caps.get(p, 0.0))
			food = clampf(avail / maxf(prey_cap * 0.5, 0.01), 0.0, 1.0)
			if prey_cap <= 0.0:
				food = 0.6   # none of its prey nests in this region: it forages (wandering prey, carrion) instead of starving to extinction (26.11.)
			# saalistus: tappaa saaliita suhteessa omaan kokoonsa ja saaliiden määrään
			var kills := float(info.get("hunt_rate", 0.0)) * pop * avail
			for p in prey:
				kills_by_species[p] = float(kills_by_species.get(p, 0.0)) + kills * float(totals.get(p, 0.0)) / maxf(avail, 0.01)
			if food < 0.15:
				pop -= 0.15  # nälkä
		var births := float(n.get("birth_rate", info.get("birth_per_hour", 0.0))) * pop * maxf(0.0, 1.0 - pop / cap) * food
		pop += births
		if pop < 1.0 and cap > 0.0 and float(info.get("birth_per_hour", 0.0)) > 0.0:
			pop += imm  # hidas uudelleenasutus, ettei laji katoa ilman syytä
		n["pop"] = clampf(pop, 0.0, cap)
	# ryhmittymien väliset ryöstöt (sotivat ryhmittymät)
	Factions.raid_hour(nests)
	# saaliiden menetykset jaetaan pesille
	for sp in kills_by_species:
		var total: float = float(totals.get(sp, 0.0))
		for n in nests:
			if str(n["species"]) == sp and not bool(n["destroyed"]) and total > 0.0:
				var share := float(n["pop"]) / total
				n["pop"] = maxf(0.0, float(n["pop"]) - float(kills_by_species[sp]) * share)


## Pesän elinkaari: uusi -> vakiintunut (24 h), tyhjä vakiintunut -> hylätty (48 h), tuhottu -> vallattu (12 h jälkeen, jos naapuri on vahva) tai pysyy tuhottuna.
static func _lifecycle(nests: Array) -> void:
	for n in nests:
		var st := str(n.get("status", "established"))
		n["age_h"] = float(n.get("age_h", 0.0)) + 1.0
		if n.has("succ") and bool(n["destroyed"]):
			continue   # Succession decides who moves in here
		if st == "new" and float(n["age_h"]) >= 24.0:
			n["status"] = "established"
		elif st in ["established", "occupied"]:
			if bool(n["destroyed"]):
				n["destroyed_h"] = float(n.get("destroyed_h", 0.0)) + 1.0
				if float(n["destroyed_h"]) >= 12.0:
					for o in nests:
						if o != n and not bool(o["destroyed"]) and str(o.get("status", "")) != "abandoned" and str(o["species"]) != str(n["species"]) and float(o["pop"]) >= 3.0:
							n["species"] = o["species"]   # vallattu: vahvempi naapurilaji muuttaa tuhottuun pesään
							n["leader"] = ""   # the old leader does not command the newcomers
							n["leader_alive"] = false
							n["rewarded"] = false
							n["destroyed"] = false
							n["status"] = "occupied"
							n["pop"] = 1.0
							n["cap"] = maxf(float(n["cap"]), 3.0)
							n["destroyed_h"] = 0.0
							n["age_h"] = 0.0
							break
			elif float(n["pop"]) <= 0.01:
				n["empty_h"] = float(n.get("empty_h", 0.0)) + 1.0
				if float(n["empty_h"]) >= 48.0:
					n["status"] = "abandoned"
			else:
				n["empty_h"] = 0.0


## Kuinka monta tuntia alueen tila on jäänyt jälkeen. Palauttaa kuinka monta askelta ajettiin.
static func catch_up(world: WorldState, region_id: String) -> int:
	var st := world.region(region_id)
	var max_h := int(DataDB.ecology["nest"]["max_catchup_hours"])
	var hours := int(floor(world.game_hours - float(st.get("last_sim", world.game_hours))))
	if hours < 1:
		return 0
	var steps := mini(hours, max_h)
	for _i in steps:
		step_hour(st["nests"])
		Presence.roam_hour(world, region_id)
	st["last_sim"] = float(st.get("last_sim", 0.0)) + float(hours)
	return steps


## Aloittaa alueen simulaatioajan nykyhetkestä (ensimmäinen käynti).
static func mark_now(world: WorldState, region_id: String) -> void:
	world.region(region_id)["last_sim"] = world.game_hours


## Uudelleenasutus: kuolleen kulkijan tilalle tulee aikanaan uusi yksilö muualta (muutto), kun `resettle.after_h` tuntia on kulunut. Ainutkertaiset (laji ei lisäänny: birth_per_hour <= 0) eivät palaa.
## Palauttaa tulijoiden tunnukset; ne siirretään `wanderers_arriving`-listaan, ja ladattu alue päästää ne sisään siirtymän kautta (Region.arrive_wanderers), lataamaton alue asuttaa ne latauksessa.
static func resettle_hour(world: WorldState, region_id: String, wanderer_defs: Array) -> Array:
	var st := world.region(region_id)
	var dead: Array = st.get("wanderers_dead", [])
	if dead.is_empty():
		return []
	var at: Dictionary = st.get("wanderers_dead_at", {})
	var after := float(DataDB.ecology["resettle"]["after_h"])
	var arriving: Array = st.get("wanderers_arriving", [])
	var back: Array = []
	for wid in dead.duplicate():
		var def := {}
		for w in wanderer_defs:
			if str(w["id"]) == str(wid):
				def = w
		if def.is_empty() or float(Ecology.species(str(def["species"])).get("birth_per_hour", 0.0)) <= 0.0:
			continue   # ainutkertainen: ei palaa
		if world.game_hours - float(at.get(wid, -INF)) < after:
			continue
		dead.erase(wid)
		at.erase(wid)
		arriving.append(wid)
		back.append(wid)
	st["wanderers_dead"] = dead
	st["wanderers_dead_at"] = at
	st["wanderers_arriving"] = arriving
	return back


## Kaikki alueet paitsi ladattu: yksi tunti kerrallaan (kutsutaan pelikellon tuntirajoilla).
static func step_other_regions(world: WorldState, except_region: String) -> void:
	for rid in world.regions:
		if rid == except_region:
			continue
		var st: Dictionary = world.regions[rid]
		if st.get("generated", false):
			step_hour(st["nests"])
			Presence.roam_hour(world, rid)
			resettle_hour(world, rid, DataDB.region_def(rid).get("wanderers", []))
			st["last_sim"] = float(st.get("last_sim", 0.0)) + 1.0
