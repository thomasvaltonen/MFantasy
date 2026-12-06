extends GutTest
## Johtaja ja seuraajat (6.12.2026, decisions.md): johtajan lähellä seuraaja ei pakene, johtajan kaatuessa lähellä olevat seuraajat hajoavat
## hetkeksi pakoon; mielettömät (fearless) eivät pelkää; vieraan joukon johtaja ei vaikuta.


func _mk(id: String, nest: String, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = id
	e.nest_id = nest
	e.region_id = "rx"
	add_child_autofree(e)
	e.global_position = pos
	return e


func _fearful_species() -> String:
	for m in DataDB.monsters:
		if not bool(Ecology.species(str(m)).get("fearless", false)) and str(DataDB.monsters[m].get("size", "")) != "giant":
			return str(m)
	return ""


func _fearless_species() -> String:
	for m in DataDB.monsters:
		if bool(Ecology.species(str(m)).get("fearless", false)):
			return str(m)
	return ""


func test_leader_nearby_is_found_only_within_the_band() -> void:
	var sp := _fearful_species()
	var lead := _mk(sp, "n1", Vector3(0, 0, 0))
	lead.is_leader = true
	var f := _mk(sp, "n1", Vector3(3, 0, 0))
	var stranger := _mk(sp, "n2", Vector3(2, 0, 0))
	await get_tree().physics_frame
	assert_eq(f._leader_near(), lead, "oman pesän johtaja lähellä")
	assert_null(stranger._leader_near(), "vieraan pesän johtaja ei ole oma")
	assert_null(lead._leader_near(), "johtaja ei etsi johtajaa")
	f.global_position = Vector3(40, 0, 0)
	assert_null(f._leader_near(), "kaukana oleva johtaja ei rohkaise")


func test_followers_scatter_when_the_leader_falls_but_the_mindless_do_not() -> void:
	var sp := _fearful_species()
	var lead := _mk(sp, "n1", Vector3(0, 0, 0))
	lead.is_leader = true
	var f := _mk(sp, "n1", Vector3(3, 0, 0))
	var stranger := _mk(sp, "n2", Vector3(2, 0, 0))
	await get_tree().physics_frame
	assert_true(f._leader_fell(lead), "seuraaja reagoi johtajan kaatumiseen")
	assert_eq(f.state, Enemy.S.FLEE, "seuraaja pakenee")
	assert_false(stranger._leader_fell(lead), "vieras ei reagoi")
	var fl := _fearless_species()
	if fl != "":
		var lead2 := _mk(fl, "n3", Vector3(0, 0, 5))
		lead2.is_leader = true
		var m := _mk(fl, "n3", Vector3(2, 0, 5))
		await get_tree().physics_frame
		assert_false(m._leader_fell(lead2), "mieletön ei pakene")
