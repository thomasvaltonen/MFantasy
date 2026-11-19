extends GutTest
## Pesät (docs/decisions.md 19.11.: pesä on asukkaan elämäntavan jälki ympäristössä, ei huonetyyppi): jokaisella pesällä on oma muoto, oma sijoittelusääntö,
## oma tapa tulla huomatuksi ja oma kohtaamisen rakenne; yhteistä on vain koti-ankkuri. Pesä ei toimi, jos asukkaan vaihtaa lajiin, jonka elämäntapa ei sovi.

const REGIONS := ["r1", "r2"]


func _nests() -> Array:
	var out: Array = []
	for rid in REGIONS:
		for n in DataDB.region_def(rid)["nests"]:
			out.append([rid, n])
	return out


func test_every_den_has_its_own_form_placement_notice_and_encounter() -> void:
	var kinds := {}
	var shapes := {}
	var encounters := {}
	for pair in _nests():
		var n: Dictionary = pair[1]
		var den: Dictionary = n["den"]
		var kind := str(den["kind"])
		assert_false(kinds.has(kind), "%s %s: pesämuoto %s on jo toisella pesällä" % [pair[0], n["id"], kind])
		kinds[kind] = true
		# rakenteen avaimet ovat muotokohtaiset: kaksi pesää ei jaa geometriadataa
		var shape_key := JSON.stringify((den.keys() as Array).filter(func(k: Variant) -> bool: return k != "kind"))
		assert_false(shapes.has(shape_key), "%s: rakenne (%s) on jo toisella pesällä" % [n["id"], shape_key])
		shapes[shape_key] = true
		var style := str(DataDB.ecology["nest_styles"][kind].get("cue", "")) + str(DataDB.ecology["nest_styles"][kind].get("alarm", false)) + str(DataDB.ecology["nest_styles"][kind].get("ambush", false)) + str(DataDB.ecology["nest_styles"][kind].get("dormant", false))
		assert_false(encounters.has(style), "%s: kohtaamisen rakenne on jo toisella pesällä" % n["id"])
		encounters[style] = true
		assert_true(n["traces"].is_empty(), "%s: ei yhteistä askelkuviota (jäljet ovat pesäluokan omia)" % n["id"])


func test_den_classes_share_no_geometry_code() -> void:
	# jokainen pesämuoto on oma luokkansa; Nest on vain ankkuri: muotojen rakennusfunktiot eivät ole yhteisiä
	var kinds := {"sprawl": DenSprawl, "shaft": DenShaft, "fissures": DenFissures}
	for k in kinds:
		var script: Script = kinds[k]
		assert_true(script.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "_build_den"), "%s: oma _build_den" % k)
		assert_eq(script.get_base_script().resource_path, "res://world/nest.gd", "%s: vain ankkuriperusta yhteistä" % k)


func test_swapping_the_resident_species_breaks_the_den() -> void:
	# lajin elämäntapa (ecology.json -> species.<laji>.bio) määrää, sopiiko pesä; jos mikä tahansa laji kävisi, pesä olisi tilapohja
	for pair in _nests():
		var n: Dictionary = pair[1]
		var kind := str(n["den"]["kind"])
		var need: Array = DataDB.ecology["dens"][kind]["requires"]
		var fits_now := true
		for t in need:
			if not t in DataDB.ecology["species"][str(n["species"])]["bio"]:
				fits_now = false
		assert_true(fits_now, "%s: nykyinen asukas sopii pesään" % n["id"])
		var misfits := 0
		for sid in DataDB.ecology["species"]:
			var bio: Array = DataDB.ecology["species"][sid].get("bio", [])
			var ok := true
			for t in need:
				if not t in bio:
					ok = false
			if not ok:
				misfits += 1
		assert_gt(misfits, 3, "%s: usea laji ei sovi tähän pesään (se ei ole yleispätevä pohja)" % n["id"])


func test_anchors_are_on_floor_zones_are_open_and_traces_are_absent() -> void:
	for pair in _nests():
		var d := DataDB.region_def(str(pair[0]))
		var n: Dictionary = pair[1]
		var sdf := CaveSdf.new(d["cave"])
		var p := Vector3(float(n["pos"][0]), float(n["pos"][1]), float(n["pos"][2]))
		assert_lt(sdf.air(p + Vector3(0, 0.8, 0)), 0.0, "%s: ankkuri on ilmassa" % n["id"])
		assert_gt((n["zones"] as Array).size(), 2, "%s: useita vyöhykkeitä (ei yhtä keskusta)" % n["id"])
		for z in n["zones"]:
			var zx := p.x + float(z["off"][0])
			var zz := p.z + float(z["off"][1])
			var zy := sdf.floor_y(zx, zz, p.y + 6.0, p.y - 6.0, 0.15)
			assert_ne(zy, -INF, "%s: vyöhykkeellä %s on lattia" % [n["id"], z["kind"]])
			assert_lt(absf(zy - p.y), 4.5, "%s: vyöhyke %s on pesän korkeudella" % [n["id"], z["kind"]])


func test_dens_build_in_a_region_and_residents_follow_their_den_rules() -> void:
	for rid in REGIONS:
		GameState.new_world(321)
		var vp := SubViewport.new()
		vp.own_world_3d = true
		add_child_autofree(vp)
		var r := Region.new()
		vp.add_child(r)
		r.build(rid, false)
		await get_tree().physics_frame
		var nodes := 0
		for nn in get_tree().get_nodes_in_group("nests"):
			if r.is_ancestor_of(nn):
				nodes += 1
				var kind := str((nn as Nest).den_data.get("kind", ""))
				assert_ne(kind, "", "pesällä on muoto")
				assert_true(nn.get_script().get_global_name() in ["DenSprawl", "DenShaft", "DenFissures"], "oma pesäluokka (ei Nest-oletus)")
		assert_eq(nodes, (r.def["nests"] as Array).size())
		var wanderers := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if r.is_ancestor_of(e) and (e as Enemy).is_wanderer:
				wanderers += 1
		assert_gte(wanderers, 4, "pesättömät kulkijat pitävät alueen elävänä")
