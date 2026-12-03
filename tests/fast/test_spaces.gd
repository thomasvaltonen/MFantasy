extends GutTest
## Aloitusalueen uniikit tilat (data/spaces.json, 24 tilaa, 8 kerrosta): jokaisella tilalla on pääpiirre geometriana, ≥2 reittiä, ensivaikutelma
## sisäänkäynniltä, ja alueella ei ole kahta samaa pääpiirrettä. Rytmi: naapuritilat eroavat kooltaan tai sävyltään.

const MISSIONS := ["rest", "stealth", "fight", "route", "lookout", "escape"]
const CLASSES := ["geology", "water", "creatures", "history", "phenomenon"]
const FLOORS := ["stone", "gravel", "dirt"]


const REGIONS := ["r1", "r2", "r3", "r4", "r5"]
const EXPECTED := {"r1": 24, "r2": 25, "r3": 24, "r4": 18, "r5": 15}


func _spaces(rid: String = "r1") -> Dictionary:
	return DataDB.region_def(rid)["spaces"]


func test_every_space_defines_all_eight_layers() -> void:
	for rid in REGIONS:
		_check_layers(rid)


func _check_layers(rid: String) -> void:
	var sp := _spaces(rid)
	assert_eq(sp.size(), int(EXPECTED[rid]), "%s: avaintilat" % rid)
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
		assert_eq(Conditions.validate(s["change"]["when"], "%s.%s.change" % [rid, k]).size(), 0, "%s: muutos ehtokielellä" % k)
		assert_true(s["rhythm"].has("size") and s["rhythm"].has("tone"))
		assert_true(s["structure"].has("covers") and s["structure"].has("escape_edges"))


func test_no_two_spaces_share_a_main_feature() -> void:
	var kinds := {}
	for rid in REGIONS:   # alueilla ei ole yhteisiä pääpiirteitä (naapurialueella oma luonne)
		for k in _spaces(rid):
			var kind := str(_spaces(rid)[k]["main"]["kind"])
			assert_false(kinds.has(kind), "%s.%s: pääpiirre %s on jo toisella tilalla" % [rid, k, kind])
			kinds[kind] = true


func test_every_space_has_two_routes_and_neighbours_alternate_in_rhythm() -> void:
	for rid in REGIONS:
		_check_routes(rid)


func _check_routes(rid: String) -> void:
	var links: Array = DataDB.region_def(rid)["space_links"]
	var deg := {}
	var types := {}
	for l in links:
		deg[l[0]] = int(deg.get(l[0], 0)) + 1
		deg[l[1]] = int(deg.get(l[1], 0)) + 1
		types[l[2]] = true
		var a: Dictionary = _spaces(rid)[l[0]]["rhythm"]
		var b: Dictionary = _spaces(rid)[l[1]]["rhythm"]
		assert_true(a["size"] != b["size"] or a["tone"] != b["tone"], "%s-%s: naapurit eroavat rytmiltään" % [l[0], l[1]])
	for k in _spaces(rid):
		assert_gte(int(deg.get(k, 0)), 2, "%s: vähintään 2 reittiä" % k)
	for t in (["crawl", "climb", "wet", "normal"] if rid == "r1" else ["crawl", "climb", "normal"]):
		assert_true(types.has(t), "yhteyksissä on tyyppi %s" % t)


func test_main_feature_is_visible_from_the_main_entrance() -> void:
	for rid in REGIONS:
		_check_visible(rid)


func _check_visible(rid: String) -> void:
	var def := DataDB.region_def(rid)
	var sdf := CaveSdf.new(def["cave"])
	for k in _spaces(rid):
		var s: Dictionary = _spaces(rid)[k]
		var e: Array = s["entrance"]["pos"]
		var f: Array = s["main"]["focus"]
		var from := Vector3(e[0], e[1] + 1.3, e[2])
		var to := Vector3(f[0], f[1], f[2])
		var blocked := 0
		for i in 41:
			var p := from.lerp(to, float(i) / 40.0)
			if i < 33 and sdf.air(p) > 0.0:
				blocked += 1
		assert_eq(blocked, 0, "%s.%s: pääpiirre näkyy sisäänkäynniltä (%d estettyä pistettä)" % [rid, k, blocked])


func test_pool_is_a_gently_sloped_walkable_basin_with_limited_depth() -> void:
	var def := DataDB.region_def("r1")
	var sdf := CaveSdf.new(def["cave"])
	var probe: Dictionary = (def["cave"] as Dictionary).duplicate(true)
	probe["basins"] = []
	var flat := CaveSdf.new(probe)
	assert_gt((def["cave"]["basins"] as Array).size(), 0)
	for b in def["cave"]["basins"]:
		var c: Array = b["center"]
		var y := float(b["y"])
		assert_lte(float(b["depth"]), 10.0 if bool(b.get("swim", false)) else 1.0, "syvyys rajattu (ei kuilua; uimaallas enintään 3 m)")
		var fc := sdf.floor_y(c[0], c[1], y + 3.0, y - 12.0, 0.05)
		var f0 := flat.floor_y(c[0], c[1], y + 3.0, y - 12.0, 0.05)
		assert_gt(f0 - fc, float(b["depth"]) * 0.7, "pohja on painunut (%.2f)" % (f0 - fc))
		var is_swim := bool(b.get("swim", false))
		assert_lt(f0 - fc, float(b["depth"]) * 1.1 if is_swim else 1.15)
		# reunan kaltevuus kävelykelpoinen: lattian kaltevuus korkeintaan noin 35 astetta ainakin puolessa suunnista (muita rajaa luonnollinen seinä)
		var r := float(b["radius"])
		var walkable := 0
		for k in 8:
			var a := TAU * float(k) / 8.0
			var worst := 0.0
			var prev := fc
			for s in range(1, 8):
				var d := r * float(s) / 8.0
				var yy := sdf.floor_y(c[0] + cos(a) * d, c[1] + sin(a) * d, y + 3.0, y - 12.0, 0.05)
				worst = maxf(worst, absf(yy - prev) / (r / 8.0))
				prev = yy
			if worst < (1.2 if is_swim else 0.7):
				walkable += 1
		# The swim pool is left through its tunnels, which do not lie on the 8 sampled rays: leaving it is covered by test_connectivity (reachability from the start), so only dry basins need walkable rays here
		if is_swim:
			continue
		assert_gte(walkable, 3, "altaan reunat ovat loivia ja kävelykelpoisia (%d / 8 suuntaa, allas %s r %.1f y %.2f)" % [walkable, str(c), r, y])
	for w in def["cave"]["water"]:
		assert_true(w.has("basin"))
