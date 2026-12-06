extends GutTest


func test_r2_occupants_fit_their_habitat_and_stay_in_territory() -> void:
	var file := FileAccess.open("res://data/spaces.json", FileAccess.READ)
	assert_not_null(file)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	assert_true(parsed is Dictionary)
	var r2: Dictionary = (parsed as Dictionary)["r2"]
	var territories: Dictionary = r2["territories"]
	var species_data: Dictionary = DataDB.ecology["species"]
	var adjacency := _adjacency(r2["links"])
	var occupied_by_space := {}
	var territory_spaces := {}
	var occupants: Array[Dictionary] = []

	for territory_id in territories:
		var territory: Dictionary = territories[territory_id]
		var allowed: Array = territory["spaces"]
		for space_id in allowed:
			assert_true(r2["spaces"].has(space_id), "%s names a valid room" % territory_id)
			assert_false(territory_spaces.has(space_id), "%s has a distinct range" % territory_id)
			territory_spaces[space_id] = territory_id

	for nest_id in r2["nests"]:
		var nest: Dictionary = r2["nests"][nest_id]
		occupants.append({
			"id": nest_id,
			"species": nest["species"],
			"home": nest["space"],
			"route": nest["route_to"],
			"territory_id": nest["territory_id"]
		})
	var between: Array = []
	for wanderer in r2["wanderers"]:
		if bool(wanderer.get("between", false)):
			between.append(wanderer)   # reviirien välissä elävä (data/CLAUDE.md): ei reviiriä, tarkistetaan alla
			continue
		occupants.append({
			"id": wanderer["id"],
			"species": wanderer["species"],
			"home": wanderer["space"],
			"route": wanderer["route_to"],
			"territory_id": wanderer["territory_id"]
		})

	for occupant in occupants:
		var species_id := str(occupant["species"])
		var species: Dictionary = species_data[species_id]
		var territory: Dictionary = territories[occupant["territory_id"]]
		var allowed: Array = territory["spaces"]
		var homes: Array = territory["home_spaces"]
		var home := str(occupant["home"])
		var route := str(occupant["route"])
		var faction := Factions.of(species_id)

		assert_eq(faction, str(territory["faction"]), "%s is assigned to its species' faction territory" % occupant["id"])
		assert_true(home in homes, "%s starts inside its territory's core" % occupant["id"])
		assert_true(_habitat_fits(species, r2["spaces"][home]["attrs"]), "%s starts in fitting habitat" % occupant["id"])
		assert_true(_has_path_within(home, route, allowed, adjacency), "%s route stays inside its territory" % occupant["id"])
		if not occupied_by_space.has(home):
			occupied_by_space[home] = []
		occupied_by_space[home].append({"species": species_id, "faction": faction})

		if occupant["id"] in r2["nests"] and r2["nests"][occupant["id"]].has("night_route_to"):
			var night_route := str(r2["nests"][occupant["id"]]["night_route_to"])
			assert_true(_has_path_within(home, night_route, allowed, adjacency), "%s night route stays inside its territory" % occupant["id"])

	for w in between:
		var fb := Factions.of(str(w["species"]))
		for o in occupied_by_space.get(str(w["space"]), []):
			assert_false(Factions.at_war(fb, o["faction"]), "%s: a creature between territories does not start in a hostile faction's room" % w["id"])
		assert_false(territory_spaces.has(str(w["space"])) and str(w["space"]) in territories[territory_spaces[str(w["space"])]]["home_spaces"], "%s: lives between territories, not in a home room" % w["id"])

	for space_id in occupied_by_space:
		var residents: Array = occupied_by_space[space_id]
		for i in residents.size():
			for j in range(i + 1, residents.size()):
				assert_false(
					Factions.at_war(residents[i]["faction"], residents[j]["faction"]),
					"hostile factions do not share a starting room"
				)

	for first in territories:
		for second in territories:
			if first >= second:
				continue
			var first_faction := str(territories[first]["faction"])
			var second_faction := str(territories[second]["faction"])
			var hostile_relationship := Factions.at_war(first_faction, second_faction)
			for a in occupants:
				if a["territory_id"] != first:
					continue
				for b in occupants:
					if b["territory_id"] != second:
						continue
					var a_prey: Array = species_data[a["species"]].get("prey", [])
					var b_prey: Array = species_data[b["species"]].get("prey", [])
					if hostile_relationship or a["species"] in b_prey or b["species"] in a_prey:
						for space_id in territories[first]["spaces"]:
							assert_false(space_id in territories[second]["spaces"], "predator and prey territories remain distinct")


func _habitat_fits(species: Dictionary, attrs: Dictionary) -> bool:
	var habitat: Dictionary = species.get("habitat", {})
	for key in ["dark", "warm", "rough_walls"]:
		if habitat.has(key) and bool(habitat[key]) != bool(attrs.get(key, false)):
			return false
	if float(attrs.get("shelter", 0.0)) < float(habitat.get("min_shelter", 0.0)):
		return false
	if habitat.get("water_near", false) and not bool(attrs.get("water", false)):
		return false
	# bio "warm" = sietää kuumuutta (voi pesiä kuumassa kolossa), ei vaadi sitä; lämmön tarve on habitat.warm (yllä), 6.12.2026
	return true


func _adjacency(links: Array) -> Dictionary:
	var result := {}
	for link in links:
		var first := str(link[0])
		var second := str(link[1])
		if not result.has(first):
			result[first] = []
		if not result.has(second):
			result[second] = []
		result[first].append(second)
		result[second].append(first)
	return result


func _has_path_within(start: String, target: String, allowed: Array, adjacency: Dictionary) -> bool:
	if not start in allowed or not target in allowed:
		return false
	var pending: Array[String] = [start]
	var visited := {start: true}
	var index := 0
	while index < pending.size():
		var current := pending[index]
		index += 1
		if current == target:
			return true
		for neighbour in adjacency.get(current, []):
			var next := str(neighbour)
			if next in allowed and not visited.has(next):
				visited[next] = true
				pending.append(next)
	return false
