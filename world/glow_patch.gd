class_name GlowPatch
extends PropHolder
## Hehkuva sieniryäs ensimmäisen rannan kohdalla: ohjaa uuden pelaajan maihin ja on tutkittava (F, props.json inspect "mushroom"). Koriste ja valo; syötävät sienet ovat erillisiä poimittavia.


static func make(rng: RandomNumberGenerator) -> GlowPatch:
	var patch := GlowPatch.new()
	patch.set_meta("prop_role", "mushroom")
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.45, 0.95, 0.85)
	cap_mat.emission_enabled = true
	cap_mat.emission = Color(0.3, 0.95, 0.8)
	cap_mat.emission_energy_multiplier = 2.2
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.75, 0.85, 0.78)
	stem_mat.emission_enabled = true
	stem_mat.emission = Color(0.25, 0.5, 0.45)
	stem_mat.emission_energy_multiplier = 0.6
	for i in 6:
		var h := rng.randf_range(0.14, 0.38)
		var at := Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35))
		var stem := CylinderMesh.new()
		stem.top_radius = h * 0.09
		stem.bottom_radius = h * 0.13
		stem.height = h
		var sm := MeshInstance3D.new()
		sm.mesh = stem
		sm.material_override = stem_mat
		sm.position = at + Vector3(0, h * 0.5, 0)
		patch.add_child(sm)
		var cap := SphereMesh.new()
		cap.radius = h * 0.42
		cap.height = h * 0.42
		cap.is_hemisphere = true
		var cm := MeshInstance3D.new()
		cm.mesh = cap
		cm.material_override = cap_mat
		cm.position = at + Vector3(0, h, 0)
		patch.add_child(cm)
	var light := OmniLight3D.new()
	light.light_color = Color(0.35, 0.95, 0.8)
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.shadow_enabled = false
	light.position = Vector3(0, 0.7, 0)
	patch.add_child(light)
	return patch
