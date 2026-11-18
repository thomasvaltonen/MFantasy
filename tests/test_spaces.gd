extends GutTest
## Aloitusalueen uniikit tilat (data/spaces.json, 8 kerrosta): jokaisella tilalla on pääpiirre geometriana, ≥2 reittiä, ensivaikutelma
## sisäänkäynniltä, ja alueella ei ole kahta samaa pääpiirrettä. Rytmi: naapuritilat eroavat kooltaan tai sävyltään.

const MISSIONS := ["rest", "stealth", "fight", "route", "lookout", "escape"]
const CLASSES := ["geology", "water", "creatures", "history", "phenomenon"]
const FLOORS := ["stone", "gravel", "dirt"]


func _spaces() -> Dictionary:
	return DataDB.region_def("r1")["spaces"]


func test_every_space_defines_all_eight_layers() -> void:
	var sp := _spaces()
	assert_eq(sp.size(), 8, "8 avaintilaa")
	for k in sp:
		var s: Dictionary = sp[k]
		assert_true(str(s["one_liner"]).length() > 20 and str(s["one_liner"]).ends_with("."), "%s: yhden lauseen muistettava kuvaus" % k)
		assert_true(str(s["mission"]) in MISSIONS, "%s: tehtävä" % k)
		var classes := {}
		for f in s["support"]:
			assert_true(str(f["class"]) in CLASSES)
			classes[f["class"]] = true
		assert_gte((s["support"] as Array).size(), 2)
		assert_lte((s["support"] as Array).size(), 3)
		assert_eq(classes.size(), (s["support"] as Array).size(), "%s: tukipiirteet eri luokista" % k)
		assert_true(s["entrance"].has("pos"), "%s: ensivaikutelma (sisäänkäynti)" % k)
		assert_true(str(s["senses"]["floor"]) in FLOORS, "%s: lattia vaikuttaa askelten ääneen" % k)
		assert_eq((s["senses"]["airflow"] as Array).size(), 2, "%s: ilmavirran suunta" % k)
		assert_true(str(s["story"]).length() > 10, "%s: tarina" % k)
		assert_eq(Conditions.validate(s["change"]["when"], "r1.%s.change" % k).size(), 0, "%s: muutos ehtokielellä" % k)
		assert_true(s["rhythm"].has("size") and s["rhythm"].has("tone"))
		assert_true(s["structure"].has("covers") and s["structure"].has("escape_edges"))


func test_no_two_spaces_share_a_main_feature() -> void:
	var kinds := {}
	for k in _spaces():
		var kind := str(_spaces()[k]["main"]["kind"])
		assert_false(kinds.has(kind), "%s: pääpiirre %s on jo toisella tilalla" % [k, kind])
		kinds[kind] = true


func test_every_space_has_two_routes_and_neighbours_alternate_in_rhythm() -> void:
	var links: Array = DataDB.region_def("r1")["space_links"]
	var deg := {}
	var types := {}
	for l in links:
		deg[l[0]] = int(deg.get(l[0], 0)) + 1
		deg[l[1]] = int(deg.get(l[1], 0)) + 1
		types[l[2]] = true
		var a: Dictionary = _spaces()[l[0]]["rhythm"]
		var b: Dictionary = _spaces()[l[1]]["rhythm"]
		assert_true(a["size"] != b["size"] or a["tone"] != b["tone"], "%s-%s: naapurit eroavat rytmiltään" % [l[0], l[1]])
	for k in _spaces():
		assert_gte(int(deg.get(k, 0)), 2, "%s: vähintään 2 reittiä" % k)
	for t in ["crawl", "climb", "wet", "normal"]:
		assert_true(types.has(t), "yhteyksissä on tyyppi %s" % t)


func test_main_feature_is_visible_from_the_main_entrance() -> void:
	var def := DataDB.region_def("r1")
	var sdf := CaveSdf.new(def["cave"])
	for k in _spaces():
		var s: Dictionary = _spaces()[k]
		var e: Array = s["entrance"]["pos"]
		var f: Array = s["main"]["focus"]
		var from := Vector3(e[0], e[1] + 1.3, e[2])
		var to := Vector3(f[0], f[1], f[2])
		var blocked := 0
		for i in 41:
			var p := from.lerp(to, float(i) / 40.0)
			if i < 33 and sdf.air(p) > 0.0:
				blocked += 1
		assert_eq(blocked, 0, "%s: pääpiirre näkyy sisäänkäynniltä (%d estettyä pistettä)" % [k, blocked])
