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
	if kind == "dwarf_hall":
		var hl: Array = ["Hall of the stone kin"]
		if level >= 2:
			hl.append("Pillars in two rows, an altar at the far end, a forge and a table: people lived and worked here, not just passed through.")
		if level >= 3:
			hl.append("The braziers are cold and the forge ash is old dust. Whatever emptied this hall did not break the altar.")
		return hl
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


## The stone kin's quarter behind the ruin gate (7.12.2026, decisions.md): assembled as architecture by RuinTown from data/ruins.json.
func _build_town() -> void:
	var reg: Node = get_parent()
	while reg != null and not (reg is Region):
		reg = reg.get_parent()
	if reg == null:
		return
	var rg := reg as Region
	var origin := global_position
	var floor_at := func(x: float, z: float) -> float:
		var g: Vector3 = rg.cave_collision_floor(origin.x + x, origin.z + z, origin.y + 3.5)
		return g.y - origin.y if g.y != -INF else -INF
	RuinTown.build(self, RuinTown.load_layout("stone_quarter"), floor_at)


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


func _ready() -> void:
	add_to_group("inspectables")
	add_to_group("landmarks")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	if kind == "ruin" or kind == "dwarf_hall":
		if kind == "dwarf_hall":
			_build_town()   # the stone kin's quarter: buildings, walls, street and forecourt assembled from the kit (world/ruin_town.gd, data/ruins.json)
		else:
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
	elif kind.begins_with("mark_"):   # kaiverrettu merkkikivi: yksi pystylaatta
		var slab := PropKit.make("rock", rng, 0.9, "width", Vector3(0.9, 2.4, 0.35))
		slab.rotation_degrees = Vector3(rng.randf_range(-4, 4), rng.randf() * 360.0, rng.randf_range(-3, 3))
		add_child(slab)
		if slab.has_meta("radius") and slab.has_meta("height"):
			var sb := StaticBody3D.new()
			sb.collision_layer = 1
			var scs := CollisionShape3D.new()
			var sbs := BoxShape3D.new()
			sbs.size = Vector3(float(slab.get_meta("radius")) * 0.6, float(slab.get_meta("height")), float(slab.get_meta("radius")) * 0.6)
			scs.shape = sbs
			scs.position.y = sbs.size.y * 0.5
			sb.add_child(scs)
			slab.add_child(sb)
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
		mineral.position = Vector3(0.35, 0.0, 0.25)
		add_child(mineral)
		var light := OmniLight3D.new()
		var tint: Array = glow["color"]
		light.light_color = Color(tint[0], tint[1], tint[2])
		light.light_energy = float(glow["energy"])
		light.omni_range = float(glow["range"])
		light.shadow_enabled = false
		light.position = Vector3(0.35, 0.55, 0.25)
		light.add_to_group("light_sources")
		add_child(light)
	if kind != "dwarf_hall":
		_settle_parts()
	if ground.is_valid():
		Seams.contact_shadow(self, Vector3.ZERO, 1.8, 0.4)
		var sc := Seams.scatter(self, global_position, 3.2 if not (STATUES.has(kind) or kind == "ruin" or kind == "dwarf_hall") else 2.8, 1.0, ground, seed_v + 3, "rock", 16)
		if kind == "ruin" or kind == "dwarf_hall":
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
	# rauniosali on kulhossa (lattia nousee pohjoisseinää kohti noin 2,5 m, decisions.md 6.12.): osa etsii lattiaa korkeammalta, muuten
	# rinteen puoleiset osat eivät löytäneet lattiaa ja jäivät piiloon (test_placement, test_placement_physical 6.12.2026)
	var lift := 3.5 if kind == "dwarf_hall" else 1.2
	if ground_hint.is_valid():
		var base_y := global_position.y + lift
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
				var by := global_position.y + lift
				if Placement.seat_tile(node, func(x: float, z: float) -> Vector3: return rg.floor_physical(x, z, by)):
					continue
		if not Placement.settle_node(node, local, 1.2, INF if not node.has_meta("flat") else 0.3, true):
			node.visible = false   # ei lattiaa alla (kuilun reuna) tai laatta portaan päällä: osaa ei jätetä leijumaan (piilotus, ei vapautus: tuore sävytetty verkko varoittaa)
			for c in node.get_children():
				if c is CollisionObject3D:
					c.queue_free()

