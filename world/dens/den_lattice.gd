class_name DenLattice
extends Nest
## Seittiristikko: neljän kapean pilarin (`den.anchors`) väliin on viritetty seittilankoja kolmelle korkeudelle, ja asukkaat väijyvät lankojen päissä pilareilla.
## Pesä on pyyntilaite: langat kulkevat salin poikki siten, että liike saliin tuntuu lankoina, ja saaliin jäänteet ja kotelot roikkuvat langoissa.
## Havaitseminen: lankojen värinä (ääni) ja ohut seitti pilarien välissä. Kohtaaminen: väijytys; kun pelaaja ylittää liipaisualueen, asukkaat laskeutuvat langoilla.

var den: Dictionary = {}


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(0.85, 0.85, 0.8), 0.9, 0.2)
	_glow_base = _glow.emission_energy_multiplier
	_mound = Node3D.new()
	add_child(_mound)
	var anchors: Array = den.get("anchors", [])
	var web := _mat(Color(0.88, 0.88, 0.84), 0.9)
	var levels := int(den.get("web_levels", 3))
	for lv in levels:
		var h := 1.3 + float(lv) * float(den.get("height", 4.2)) / float(levels)
		for i in anchors.size():
			var a: Array = anchors[i]
			var b: Array = anchors[(i + 1) % anchors.size()]
			var pa := _floor_local(float(a[0]), float(a[1])) + Vector3(0, h, 0)
			var pb := _floor_local(float(b[0]), float(b[1])) + Vector3(0, h, 0)
			var mid := pa.lerp(pb, 0.5) + Vector3(0, -0.35 - 0.1 * float(lv), 0)   # lanka painuu keskeltä
			var line := MeshInstance3D.new()
			line.mesh = PropKit._tube_mesh([pa, mid, pb], 0.02)
			line.material_override = web
			_mound.add_child(line)
			if lv == 1 and i % 2 == 0:
				var c := PropKit.make("cocoon", _rng, _rng.randf_range(0.9, 1.4), "height")
				_mound.add_child(c)
				c.position = mid + Vector3(0, -1.2, 0)
				c.set_meta("stacked", true)   # riippuu langassa
	# lisäsäikeet vinoon vastakkaisten pilarien välillä
	if anchors.size() >= 4:
		for k in 2:
			var a2: Array = anchors[k]
			var b2: Array = anchors[k + 2]
			var pa2 := _floor_local(float(a2[0]), float(a2[1])) + Vector3(0, 2.2, 0)
			var pb2 := _floor_local(float(b2[0]), float(b2[1])) + Vector3(0, 3.0, 0)
			var d := MeshInstance3D.new()
			d.mesh = PropKit._tube_mesh([pa2, pa2.lerp(pb2, 0.5) + Vector3(0, -0.3, 0), pb2], 0.017)
			d.material_override = web
			_mound.add_child(d)
	# asukkaiden paikoilla (pilarin juurella salin puolella, `zones`) kotelot, munia ja saaliin jäänteitä; pilarin oma juuri on kiveä
	for z in zones:
		if str(z.get("kind", "")) != "lying":
			continue
		var off: Array = z["off"]
		var base := _floor_local(global_position.x + float(off[0]), global_position.z + float(off[1]))
		for k in 2:
			var e := PropKit.make("cocoon" if k == 0 else "egg", _rng, _rng.randf_range(0.8, 1.2), "height")
			add_child(e)
			e.position = base + Vector3(_rng.randf_range(-0.8, 0.8), 0.0, _rng.randf_range(-0.8, 0.8))
			_settle_strict(e)
		var bn := PropKit.make("bone_pile", _rng, 0.9, "width")
		add_child(bn)
		bn.position = base + Vector3(_rng.randf_range(-1.0, 1.0), 0.03, _rng.randf_range(-1.0, 1.0))
		_settle_strict(bn)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.8, 0.95)
	l.light_energy = 0.3
	l.omni_range = 7.0
	l.add_to_group("light_sources")
	l.position = Vector3(0, 1.2, 0)
	add_child(l)
	if abandoned:
		_go_cold()


func _settle_strict(n: Node3D) -> void:
	if ground.is_valid() and n.is_inside_tree():
		if not Placement.settle_node(n, ground, 1.0, 0.25, true):
			n.queue_free()


func hit_points() -> Array:
	var out: Array = []
	for a in den.get("anchors", []):
		out.append(to_global(_floor_local(float(a[0]), float(a[1]))))
	return out
