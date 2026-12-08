class_name Seams
extends RefCounted
## Siirtymävyöhykkeet (docs/core/style.md): rakennelman, pesän, maamerkin tai ison esineen ympärille sijoitetaan irtokiviä, soraa, roskaa tai sammalta,
## ja kosketuskohta tummuu, jotta mikään ei näytä asetetulta luolan päälle. Kaikki osat asetetaan lattiaan annetulla ground-funktiolla.

const PALETTE_STONE := Color(0.34, 0.30, 0.27)
const PALETTE_MOSS := Color(0.26, 0.33, 0.21)
const PALETTE_DEBRIS := Color(0.30, 0.22, 0.15)


## center: lattiapiste, radius: vyöhykkeen ulkoreuna, inner: sisäreuna (esim. rakennelman alue, jonka sisälle ei sirotella).
## kind: "rock" (irtokiviä ja soraa), "debris" (roskaa, puunkappaleita), "moss" (sammalta kivien ohessa). ground: Callable (x, z) -> lattiapiste.
static func scatter(parent: Node3D, center: Vector3, radius: float, inner: float, ground: Callable, seed_v: int, kind: String = "rock", count: int = 18) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Seam_" + kind
	parent.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in count:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(inner, radius)
		var x := center.x + cos(ang) * r
		var z := center.z + sin(ang) * r
		var g: Vector3 = ground.call(x, z) if ground.is_valid() else Vector3(x, center.y, z)
		if g.y == -INF or absf(g.y - center.y) > 1.5:
			continue
		var s := rng.randf_range(0.08, 0.34) * (1.0 + (1.0 - r / maxf(radius, 0.1)) * 0.6)   # isommat lähempänä rakennelmaa
		var role := "moss" if (kind == "moss" and rng.randf() < 0.45) else "pebble"
		# pohja asetetaan lattian keskiarvoon jalanjäljen viidestä pisteestä (Placement), upotus muutama cm; maailmakoordinaatit
		var hs := Placement.heights(ground, x, z, s * 0.7) if ground.is_valid() else [g.y]
		if Placement.spread(hs) > 0.3:
			continue   # jyrkällä rinteellä kivi ei pysy paikallaan: hylätään
		var m := PropKit.make(role, rng, s * 2.0, "width")
		holder.add_child(m)
		m.set_meta("grounded", true)
		var ry := Placement.rest_y(hs)
		m.rotation = Vector3(rng.randf() * 0.18, rng.randf() * TAU, rng.randf() * 0.18) if role == "pebble" else Vector3(0, rng.randf() * TAU, 0)
		m.global_position = Vector3(x, 0.0, z)
		var bb := Placement.bounds_of(m)   # kierron jälkeinen todellinen pohja lattiaan
		m.global_position = Vector3(x, (ry if ry != -INF else g.y) - bb.position.y, z)
		# tukitarkistus: SDF-lattia voi poiketa verkosta ohuissa piirteissä (kivi jäisi ilmaan): kivi, jonka alla ei ole törmäyspintaa, poistetaan
		if m.is_inside_tree():
			var base := Placement.bounds_of(m).position.y
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, base + 0.3, z), Vector3(x, base - 0.6, z), 1)
			if m.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				holder.remove_child(m)
				m.free()
	return holder


## Kosketusvarjo: tumma, läpikuultava levy esineen alla (pitää sen kiinni maassa).
static func contact_shadow(parent: Node3D, center: Vector3, radius: float, strength: float = 0.5) -> MeshInstance3D:
	# pehmeäreunainen kosketusvarjo: säteittäinen läpinäkyvyysliuku (ei näkyvää reunaa)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	m.mesh = pm
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.03, 0.02, 0.015, strength), Color(0.03, 0.02, 0.015, 0.0)])
	g.offsets = PackedFloat32Array([0.15, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.position = center + Vector3(0, 0.04, 0)
	return m
