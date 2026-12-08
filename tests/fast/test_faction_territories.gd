extends GutTest
## Viholliset ryhmittyminä (6.12.2026, decisions.md): jokaisella luolan kulkijalla on alueella oman ryhmittymänsä koti (pesä, heimon kammio
## tai jättiläinen), kulkija liikkuu enintään kahden tilan päässä sen kotitiloista, eikä samassa tilassa kulje kahden ryhmittymän kulkijoita.
## Yksinäiset vartijat (sentinels) ja jättiläiset ovat omia tapauksiaan eivätkä tarvitse joukkoa. Kulkija `between: true` elää reviirien välissä
## (yksinäiset saaliit, eksyneet, raadonsyöjät): ei tarvitse kotia alueella, mutta ei asu vieraan ryhmittymän kodin vieressä.

const CAVE := ["r1", "r2", "r3", "r4", "r5"]


func _faction_of() -> Dictionary:
	var out := {}
	for fk in DataDB.factions["factions"]:
		for s in DataDB.factions["factions"][fk]["species"]:
			out[str(s)] = str(fk)
	return out


## ryhmittymä -> kotitilat (pesät, heimojen kammiot ja sisäpiiri, jättiläisten tilat)
func _homes(rid: String, fac: Dictionary) -> Dictionary:
	var d := DataDB.region_def(rid)
	var homes := {}
	for n in d.get("nests", []):
		var f := str(fac.get(str(n["species"]), ""))
		if f != "" and n.has("space"):
			homes[f] = homes.get(f, []) + [str(n["space"])]
	var tribes: Dictionary = DataDB.tribes.get("tribes", {}).get(rid, {})
	for tk in tribes:
		var t: Dictionary = tribes[tk]
		for ch in t.get("chambers", []):
			for m in ch.get("members", []):
				var f2 := str(fac.get(str(m["species"]), ""))
				if f2 != "":
					homes[f2] = homes.get(f2, []) + [str(ch["space"])]
		for m in t.get("inner_members", []):
			var f3 := str(fac.get(str(m["species"]), ""))
			if f3 != "":
				homes[f3] = homes.get(f3, []) + [str(t.get("inner", ""))]
	for g in d.get("giants", []):
		var f4 := str(fac.get(str(g.get("species", "")), ""))
		if f4 != "" and g.has("space"):
			homes[f4] = homes.get(f4, []) + [str(g["space"])]
	return homes


func _dist(rid: String, from: String, goals: Array) -> int:
	var links: Array = DataDB.region_def(rid)["space_links"]
	var seen := {from: 0}
	var q := [from]
	while not q.is_empty():
		var k: String = q.pop_front()
		if k in goals:
			return int(seen[k])
		for l in links:
			var o := ""
			if str(l[0]) == k:
				o = str(l[1])
			elif str(l[1]) == k:
				o = str(l[0])
			if o != "" and not seen.has(o):
				seen[o] = int(seen[k]) + 1
				q.append(o)
	return 99


func _wanderers(rid: String) -> Array:
	var sp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/spaces.json"))
	return sp.get(rid, {}).get("wanderers", [])   # lähdedata: tila ja reitin kohde (route_to)


func test_every_wanderer_belongs_to_a_faction_at_home_in_the_area() -> void:
	var fac := _faction_of()
	for rid in CAVE:
		var homes := _homes(rid, fac)
		var present := {}
		for w in _wanderers(rid):
			present[str(fac.get(str(w["species"]), ""))] = true
		for f0 in homes:
			present[f0] = true
		var whole_area := present.size() == 1   # yhden ryhmittymän alue: koko alue on sen reviiriä
		for w in _wanderers(rid):
			var f := str(fac.get(str(w["species"]), ""))
			assert_ne(f, "", "%s %s: laji kuuluu ryhmittymään" % [rid, w["id"]])
			if bool(w.get("between", false)):
				# reviirien välissä elävä yksinäinen (docs/plans/ecology/suunnitelma_ekosysteemi.md V4): ei tarvitse kotia, mutta ei asu vieraan ryhmittymän kodin vieressä
				for f2 in homes:
					if f2 != f:
						assert_gt(_dist(rid, str(w["space"]), homes[f2]), 1, "%s %s: reviirien välissä elävä ei asu ryhmittymän %s kodin vieressä" % [rid, w["id"], f2])
				continue
			assert_true(homes.has(f), "%s %s (%s): ryhmittymällä %s on alueella koti" % [rid, w["id"], w["species"], f])
			if homes.has(f) and not whole_area:
				assert_lte(_dist(rid, str(w["space"]), homes[f]), 2, "%s %s: kotipaikka %s on enintään kahden tilan päässä %s:n kodista" % [rid, w["id"], w["space"], f])
				var rt := str(w.get("route_to", w["space"]))
				assert_lte(_dist(rid, rt, homes[f]), 3, "%s %s: reitin pää %s on ryhmittymän %s liikkumapiirissä (enintään 3 tilaa)" % [rid, w["id"], rt, f])


func test_no_space_mixes_wanderers_of_two_factions() -> void:
	var fac := _faction_of()
	for rid in CAVE:
		var by_space := {}
		for w in _wanderers(rid):
			var sp := str(w["space"])
			if not by_space.has(sp):
				by_space[sp] = {}
			by_space[sp][str(fac.get(str(w["species"]), "?"))] = true
		for sp in by_space:
			assert_eq((by_space[sp] as Dictionary).size(), 1, "%s %s: yksi ryhmittymä tilassa (%s)" % [rid, sp, str(by_space[sp].keys())])


func test_route_waypoints_stay_within_the_factions_reach() -> void:
	var fac := _faction_of()
	for rid in CAVE:
		var homes := _homes(rid, fac)
		for w in _wanderers(rid):
			var f := str(fac.get(str(w["species"]), ""))
			if not homes.has(f) or bool(w.get("between", false)):
				continue
			for vk in w.get("route_via", []):
				assert_lte(_dist(rid, str(vk), homes[f]), 3, "%s %s: waypoint %s is within reach of the home of %s" % [rid, w["id"], vk, f])

