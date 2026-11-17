class_name Ecosystem
extends RefCounted
## Abstrakti ekosysteemisimulaatio: pesien populaatiot kasvavat, saalistajat syövät saaliita, tuhotut pesät kuolevat pois.
## Deterministinen (ei satunnaisuutta), ja ajetaan kerran pelimaailman tunnissa alueille, joita pelaaja ei juuri nyt näe.
## Ei solmuriippuvuuksia, joten testattavissa ja bottiajettavissa ilman grafiikkaa.


## Yksi pelimaailman tunti yhden alueen pesille. nests = WorldState.region(id)["nests"].
static func step_hour(nests: Array) -> void:
	var nest_cfg: Dictionary = DataDB.ecology["nest"]
	var imm := float(nest_cfg["immigration_per_hour"])
	# saaliiden kokonaismäärä lajeittain
	var totals := {}
	var caps := {}
	for n in nests:
		if bool(n["destroyed"]):
			continue
		var sp: String = n["species"]
		totals[sp] = float(totals.get(sp, 0.0)) + float(n["pop"])
		caps[sp] = float(caps.get(sp, 0.0)) + float(n["cap"])
	var kills_by_species := {}
	for n in nests:
		if bool(n["destroyed"]):
			n["pop"] = maxf(0.0, float(n["pop"]) - 0.5)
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
			# saalistus: tappaa saaliita suhteessa omaan kokoonsa ja saaliiden määrään
			var kills := float(info.get("hunt_rate", 0.0)) * pop * avail
			for p in prey:
				kills_by_species[p] = float(kills_by_species.get(p, 0.0)) + kills * float(totals.get(p, 0.0)) / maxf(avail, 0.01)
			if food < 0.15:
				pop -= 0.15  # nälkä
		var births := float(info.get("birth_per_hour", 0.0)) * pop * maxf(0.0, 1.0 - pop / cap) * food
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


## Kaikki alueet paitsi ladattu: yksi tunti kerrallaan (kutsutaan pelikellon tuntirajoilla).
static func step_other_regions(world: WorldState, except_region: String) -> void:
	for rid in world.regions:
		if rid == except_region:
			continue
		var st: Dictionary = world.regions[rid]
		if st.get("generated", false):
			step_hour(st["nests"])
			Presence.roam_hour(world, rid)
			st["last_sim"] = float(st.get("last_sim", 0.0)) + 1.0
