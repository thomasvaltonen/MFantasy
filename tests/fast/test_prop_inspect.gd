extends GutTest
## Kaikilla rekvisiittarooleilla on tutkimisteksti (nimi ja kolme riviä), ja rekvisiitta on tutkittava (F).


func test_every_role_has_inspect_text() -> void:
	var roles: Array = DataDB.props["roles"].keys()
	roles.append_array(DataDB.props["procedural"])
	for r in roles:
		var info: Array = DataDB.props["inspect"].get(r, [])
		assert_eq(info.size(), 4, "rooli %s: nimi ja kolme riviä" % r)


func test_prop_is_inspectable_and_levels_reveal_more() -> void:
	var root := Node3D.new()
	add_child_autofree(root)
	var p := PropKit.make("rock", RandomNumberGenerator.new(), 1.0)
	root.add_child(p)
	assert_true(p.is_in_group("inspectables"), "rekvisiitta on tutkittava")
	assert_eq(p.appraise_lines(1).size(), 1)
	assert_eq(p.appraise_lines(4).size(), 4)
	assert_true(str(p.inspect_kind).begins_with("prop_"))
