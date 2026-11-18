extends GutTest
## Alueiden välinen raja tuntuu siirtymältä: geologia (shaderin edge-parametrit), ääni (naapurin tunnelma) ja valo (sävy tunnelin suulla)
## vaihtuvat vähitellen rajan tuntumassa. Vain alueilla, joilla on tyylitelty cave.look (aloitusalue ja sen naapuri).

func test_both_sides_declare_a_blend_and_neighbours_have_a_style() -> void:
	var a: Dictionary = DataDB.region_def("r1")
	var b: Dictionary = DataDB.region_def("r2")
	assert_true(a["cave"].has("look") and b["cave"].has("look"), "molemmilla alueilla tyylitelty ulkoasu")
	assert_ne(JSON.stringify(a["cave"]["look"]), JSON.stringify(b["cave"]["look"]), "alueilla oma geologia")
	assert_lt(float(b["cave"]["noise"]["amp_small"]), 0.4, "pehmeämpi kohina kuin ennen (0,45)")
	for pair in [[a, "to_r2"], [b, "from_r1"]]:
		var found := false
		for t in (pair[0] as Dictionary)["transitions"]:
			if str(t["id"]) == str(pair[1]):
				found = true
				assert_gt(float(t.get("blend", 0.0)), 10.0, "%s: siirtymävyöhyke" % pair[1])
		assert_true(found)


func test_region_applies_geology_light_and_sound_blend() -> void:
	GameState.new_world(5)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r1", false)
	var mat: ShaderMaterial = r.cave.material
	assert_gt(float(mat.get_shader_parameter("edge_radius")), 10.0, "geologian sekoitus päällä")
	var nb_floor: Array = DataDB.region_def("r2")["cave"]["look"]["floor"]
	var c: Color = mat.get_shader_parameter("edge_floor")
	assert_almost_eq(c.r, float(nb_floor[0]), 0.01)
	assert_eq(r._blends.size(), 1)
	Sfx.set_edge_mood("dark_2", 0.5)
	assert_almost_eq(Sfx._edge_amount, 0.5, 0.001)
	Sfx.set_edge_mood("", 0.0)
	assert_eq(Sfx._edge_amount, 0.0)
