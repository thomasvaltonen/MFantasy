class_name Landmark
extends Node3D
## Ympäristökerrontaa: hylätty leiri tai kiviä, jotka vihjaavat menneestä. Pelkkää koristetta, ei törmäystä.

var kind := "camp"
var seed_v := 1
var discovery_id := ""
var inspect_id := ""
var glow: Dictionary = {}
var ground: Callable   # (x, z) -> lattiapiste maailmassa (siirtymävyöhyke)
var ground_hint: Callable   # (x, z, korkeusvihje) -> lattiapiste; osat asetetaan maamerkin oman korkeuden mukaan (matala katto ei saa viedä alemmas kerrokseen)


const inspect_kind := "landmark"

const STATUES := {
	"statue_a": {"path": "res://assets/converted/demon_statue.glb", "height": 2.6},
	"statue_b": {"path": "res://assets/converted/knightStanding.glb", "height": 2.0},
}


## Rauniosali: patsas ja alttari (7.12.2026: käyttäjän linja, ei tarkoituksettomia raunioesineitä lattialla: kaatunut kivi, pylväs, malja ja penkki poistettu). [malli, korkeus, x, z, kierto (rad), törmäys]
const RUIN_PARTS := [
	["dwarf_guardian_statue", 2.4, 0.0, 3.6, PI, true],
	["dwarf_stone_altar", 1.45, 0.0, -3.2, 0.0, true],
]


func appraise_lines(level: int) -> Array:
	var text_id := inspect_id if inspect_id != "" else kind
	var data: Array = (DataDB.props.get("inspect", {}) as Dictionary).get("lm_" + text_id, [])   # tekstit datassa (data/props.json inspect `lm_<laji>`: otsikko ja rivit Arvioinnin tasoittain)
	if not data.is_empty():
		var dl: Array = [str(data[0])]
		for i in range(1, data.size()):
			if level >= i + 1:
				dl.append(str(data[i]))
		return dl
	if kind == "ruin":
		var rl: Array = ["Ruined hall"]
		if level >= 2:
			rl.append("Only the guardian and the altar are left standing: this was once a used space.")
		if level >= 3:
			rl.append("The statue gazes at the threshold. The altar stone is worn in the middle: many have stood before it.")
		return rl
	if STATUES.has(kind):
		var sl: Array = ["Statue of the stone kin"]
		if level >= 2:
			sl.append("A guardian carved into the stone at the mouth of the cave passage. Its gaze is still on the passage.")
		if level >= 3:
			sl.append("The pedestal bears worn marks: the guards changed here, until someone stopped changing them.")
		if level >= 4:
			sl.append("Loose stones around the statue have piled up over the years. Nobody has repaired the place.")
		return sl
	if kind == "camp":
		var lines: Array = ["Abandoned camp"]
		if level >= 2:
			lines.append("Ashes remain, but the fire went out long ago.")
		if level >= 3:
			lines.append("The bones are gnawed clean. Someone left in a hurry.")
		return lines
	var l2: Array = ["Raised stones"]
	if level >= 2:
		lines2_hint(l2)
	return l2


## Vartiopatsas katsoo lähimmän tunnelinsuun (siirtymän) suuntaan: patsaat ovat vanhojen vartijoiden paikkoja käytävien suulla (data/lore.md).
func _facing_yaw(fallback: float) -> float:
	var reg: Node = get_parent()
	while reg != null and not (reg is Region):
		reg = reg.get_parent()
	if reg == null:
		return fallback
	var best := INF
	var yaw := fallback
	for t in (reg as Region).def.get("transitions", []):
		var tp: Vector3 = (reg as Region).floor_at(float(t["pos"][0]), float(t["pos"][1]))
		var d := Vector2(tp.x - global_position.x, tp.z - global_position.z)
		if d.length() < best and d.length() > 0.1:
			best = d.length()
			yaw = atan2(d.x, d.y)
	return yaw


func lines2_hint(lines: Array) -> void:
	lines.append("Someone placed them on purpose. A territory marker or a memorial.")


## A standing stone of dark rock with a flattish face, scored with short pale cuts (F8 12.12.: the stretched mossy rock did not look like a marker).
func _scored_stone(rng: RandomNumberGenerator) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var height := 1.5
	# outline at the foot and at the shoulder, clockwise seen from above; the front edge (+z) is straight so the cuts lie on a flat face
	var foot: Array = [Vector2(-0.42, 0.17), Vector2(0.42, 0.17), Vector2(0.5, -0.06), Vector2(0.3, -0.24), Vector2(-0.3, -0.24), Vector2(-0.5, -0.02)]
	var top: Array = []
	for q: Vector2 in foot:
		top.append(Vector2(q.x * rng.randf_range(0.66, 0.8), q.y * 0.75 + 0.04))
	var peak := Vector3(rng.randf_range(-0.12, 0.12), height + 0.22, 0.0)
	var n := foot.size()
	for i in n:
		var k := (i + 1) % n
		var a := Vector3(foot[i].x, -0.15, foot[i].y)
		var b := Vector3(foot[k].x, -0.15, foot[k].y)
		var c := Vector3(top[k].x, height - 0.08 * float(k % 2), top[k].y)
		var d := Vector3(top[i].x, height - 0.08 * float(i % 2), top[i].y)
		for v: Vector3 in [a, c, b, a, d, c, d, peak, c]:
			st.add_vertex(v)
	st.generate_normals()
	var stone := MeshInstance3D.new()
	stone.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.27, 0.25, 0.24)
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	stone.material_override = mat
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color(0.66, 0.6, 0.5)
	cut.emission_enabled = true
	cut.emission = Color(0.14, 0.12, 0.09)
	for i in 12:   # both faces are cut: the inspect text reads them as going on around the bend
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.028, rng.randf_range(0.14, 0.26), 0.012)
		var scored := ArrayMesh.new()   # part of the stone, not a stand-in shape
		scored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
		m.mesh = scored
		m.material_override = cut
		var front := i < 7
		var col := i % 4 if front else (i - 7) % 3
		var y := 0.55 + 0.32 * float((i if front else i - 7) / (4 if front else 3))
		var x := -0.18 + 0.12 * float(col) + rng.randf_range(-0.015, 0.015)
		# the face leans from the foot edge to the shoulder edge: follow it
		var t := (y + 0.15) / (height + 0.15)
		var z := lerpf(0.17, 0.17 * 0.75 + 0.04, t) if front else lerpf(-0.24, -0.24 * 0.75 + 0.04, t)
		m.position = Vector3(x, y, z + (0.006 if front else -0.006))
		m.rotation.z = rng.randf_range(-0.3, 0.3)
		stone.add_child(m)
	stone.set_meta("radius", 0.5)
	stone.set_meta("sink", 0.06)
	stone.set_meta("height", height)
	stone.set_meta("size", Vector3(0.95, height + 0.2, 0.45))
	return stone


func _ready() -> void:
	add_to_group("inspectables")
	add_to_group("landmarks")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	if kind == "ruin":
		for rp in RUIN_PARTS:
			var part := Props.make_scene("res://assets/props_meshy/%s.glb" % rp[0], float(rp[1]), Color(0.6, 0.6, 0.62))
			part.position = Vector3(float(rp[2]), 0.0, float(rp[3]))
			part.rotation.y = float(rp[4])
			add_child(part)
			if bool(rp[5]):
				Props.add_box_collider(part, 0.7)
	elif STATUES.has(kind):
		var cfg: Dictionary = STATUES[kind]
		var st := Props.make_scene(str(cfg["path"]), float(cfg["height"]), Color(0.55, 0.55, 0.58))
		st.rotation.y = _facing_yaw(rng.randf() * TAU)   # patsas vartioi: katse käytävän (siirtymän) suuntaan
		add_child(st)
		Props.add_box_collider(st, 0.6)
	elif kind.begins_with("mark_"):   # kaiverrettu merkkikivi: tumma pystypaasi, jonka yhdellä sivulla on viillot
		var slab := _scored_stone(rng)
		slab.rotation.y = _facing_yaw(rng.randf() * TAU)
		add_child(slab)
		Props.add_box_collider(slab, 0.8)
	elif kind == "stone_bed":   # litteistä kivistä koottu makuusija
		for i in 7:
			var fs := PropKit.make("pebble", rng, 0.6, "width")
			fs.position = Vector3(float(i % 2) * 0.55 - 0.27, 0.0, float(i) * 0.3 - 0.9)
			add_child(fs)
	elif kind == "hearth":   # 6.12.2026 (docs/plans/world/suunnitelma_torni.md): selväjärkisten ylläpitämä pieni hiillos kivisyvennyksessä; tornin ensimmäinen turvallinen lepopaikka
		for i in 7:
			var a := TAU * float(i) / 7.0
			var m := PropKit.make("pebble", rng, 0.4, "width")
			m.position = Vector3(cos(a) * 0.6, 0.0, sin(a) * 0.6)
			add_child(m)
		add_child(PropKit.make("ash", rng, 0.9))
		var em := OmniLight3D.new()
		em.light_color = Color(1.0, 0.45, 0.2)
		em.light_energy = 1.1
		em.omni_range = 5.5
		em.omni_attenuation = 1.4
		em.shadow_enabled = false
		em.position = Vector3(0, 0.35, 0)
		em.add_to_group("light_sources")
		add_child(em)
	elif kind == "camp":
		for i in 8:
			var a := TAU * float(i) / 8.0
			var m := PropKit.make("pebble", rng, 0.45, "width")
			m.position = Vector3(cos(a) * 0.9, 0.0, sin(a) * 0.9)
			add_child(m)
		var ash := PropKit.make("ash", rng, 1.4)
		add_child(ash)
		for i in 5:
			var b := PropKit.make("bone", rng, rng.randf_range(0.35, 0.7), "width")
			b.position = Vector3(rng.randf_range(-1.8, 1.8), 0.0, rng.randf_range(-1.8, 1.8))
			b.rotation.y = rng.randf() * TAU
			add_child(b)
	else:
		for i in 3:
			var m := PropKit.make("rock", rng, 0.7, "width", Vector3(0.8, rng.randf_range(2.0, 3.0), 0.8))
			m.position = Vector3(float(i) * 1.1 - 1.1, 0.0, rng.randf_range(-0.3, 0.3))
			m.rotation_degrees = Vector3(rng.randf_range(-6, 6), rng.randf() * 40.0, rng.randf_range(-6, 6))
			add_child(m)
			if m.has_meta("radius") and m.has_meta("height"):   # pystyyn nostetut kivet ovat kiinteitä (F8: propsien läpi käveli)
				var body := StaticBody3D.new()
				body.collision_layer = 1
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				var rr := float(m.get_meta("radius")) * 0.6
				bs.size = Vector3(rr, float(m.get_meta("height")), rr)
				cs.shape = bs
				cs.position.y = bs.size.y * 0.5
				body.add_child(cs)
				m.add_child(body)
	if not glow.is_empty():
		var mineral := PropKit.make("mineral", rng, 0.18)
		mineral.position = Vector3(0.55, 0.0, -0.65)   # behind the standing stones, not wedged into one (prop audit: floated)
		add_child(mineral)
		var light := OmniLight3D.new()
		var tint: Array = glow["color"]
		light.light_color = Color(tint[0], tint[1], tint[2])
		light.light_energy = float(glow["energy"])
		light.omni_range = float(glow["range"])
		light.shadow_enabled = false
		light.position = Vector3(0.55, 0.55, -0.65)
		light.add_to_group("light_sources")
		add_child(light)
	_settle_parts()
	for part in get_children():
		if part.has_meta("sink"):   # a standing stone is set into the floor, not balanced on it
			(part as Node3D).position.y -= float(part.get_meta("sink"))
	if ground.is_valid() and kind.begins_with("mark_"):
		Seams.contact_shadow(self, Vector3.ZERO, 1.8, 0.4)   # a marker stone stands alone: no loose stones round it (F8 13.12.)
	elif ground.is_valid():
		Seams.contact_shadow(self, Vector3.ZERO, 1.8, 0.4)
		var sc := Seams.scatter(self, global_position, 3.2 if not (STATUES.has(kind) or kind == "ruin") else 2.8, 1.0, ground, seed_v + 3, "rock", 16)
		if kind == "ruin":
			# kivimurut eivät leikkaa kokonaisuuden osia: osien rajojen sisään (0,25 m reunus) osuvat poistetaan
			for part in get_children():
				if part is Node3D and not (part is Light3D) and part != sc:
					var pbx := Placement.bounds_of(part as Node3D).grow(0.25)
					for pb in sc.get_children():
						if pbx.has_point((pb as Node3D).global_position):
							pb.queue_free()
		elif STATUES.has(kind):
			# kivimurut eivät leikkaa patsasta (proppitarkistus): patsaan rajojen sisään (0,25 m reunus) osuvat poistetaan
			var sb := Placement.bounds_of(get_child(0) as Node3D if get_child_count() > 0 and get_child(0) is Node3D else self).grow(0.25)
			for pb in sc.get_children():
				if sb.has_point((pb as Node3D).global_position):
					pb.queue_free()


## Jokainen osa asetetaan omaan lattiakohtaansa (leiri ja kivet leviävät usean metrin alueelle: yhden pisteen korkeus ei riitä).
func _settle_parts() -> void:
	if not ground.is_valid():
		return
	var local := ground
	if ground_hint.is_valid():
		var base_y := global_position.y + 1.2
		local = func(x: float, z: float) -> Vector3: return ground_hint.call(x, z, base_y)
	for n in get_children():
		var node := n as Node3D
		if node == null or node.has_meta("grounded") or node is Light3D or node is CollisionObject3D:
			continue
		node.set_meta("grounded", true)
		if node.has_meta("flat") and node.is_inside_tree():   # thin floor tiles rest on the drawn floor (the SDF estimate is a few cm low: the aisle sank)
			var reg: Node = get_parent()
			while reg != null and not (reg is Region):
				reg = reg.get_parent()
			if reg != null:
				var rg := reg as Region
				var by := global_position.y + 1.2
				if Placement.seat_tile(node, func(x: float, z: float) -> Vector3: return rg.floor_physical(x, z, by)):
					continue
		if not Placement.settle_node(node, local, 1.2, INF if not node.has_meta("flat") else 0.3, true):
			node.visible = false   # ei lattiaa alla (kuilun reuna) tai laatta portaan päällä: osaa ei jätetä leijumaan (piilotus, ei vapautus: tuore sävytetty verkko varoittaa)
			for c in node.get_children():
				if c is CollisionObject3D:
					c.queue_free()

