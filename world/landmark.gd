class_name Landmark
extends Node3D
## Ympäristökerrontaa: hylätty leiri tai kiviä, jotka vihjaavat menneestä. Pelkkää koristetta, ei törmäystä.

var kind := "camp"
var seed_v := 1
var ground: Callable   # (x, z) -> lattiapiste maailmassa (siirtymävyöhyke)
var ground_hint: Callable   # (x, z, korkeusvihje) -> lattiapiste; osat asetetaan maamerkin oman korkeuden mukaan (matala katto ei saa viedä alemmas kerrokseen)


const inspect_kind := "landmark"

const STATUES := {
	"statue_a": {"path": "res://assets/converted/demon_statue.glb", "height": 2.6},
	"statue_b": {"path": "res://assets/converted/knightStanding.glb", "height": 2.0},
}


func appraise_lines(level: int) -> Array:
	if STATUES.has(kind):
		var sl: Array = ["Kivipatsas"]
		if level >= 2:
			sl.append("Vanha ja kulunut. Joku on tehnyt sen tarkoituksella.")
		return sl
	if kind == "camp":
		var lines: Array = ["Hylätty leiri"]
		if level >= 2:
			lines.append("Tuhkaa on jäljellä, mutta tuli on sammunut aikaa sitten.")
		if level >= 3:
			lines.append("Luut on jyrsitty puhtaiksi. Joku lähti kiireellä.")
		return lines
	var l2: Array = ["Pystyyn nostetut kivet"]
	if level >= 2:
		lines2_hint(l2)
	return l2


func lines2_hint(lines: Array) -> void:
	lines.append("Joku on asettanut ne tarkoituksella. Merkki reviiristä tai muistomerkki.")


func _ready() -> void:
	add_to_group("inspectables")
	add_to_group("landmarks")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.2, 0.18, 0.16)
	stone.roughness = 1.0
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.78, 0.74, 0.62)
	if STATUES.has(kind):
		var cfg: Dictionary = STATUES[kind]
		var st := Props.make_scene(str(cfg["path"]), float(cfg["height"]), Color(0.55, 0.55, 0.58))
		st.rotation.y = rng.randf() * TAU
		add_child(st)
		Props.add_box_collider(st, 0.6)
	elif kind == "camp":
		for i in 8:
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.22
			s.height = 0.3
			m.mesh = s
			m.material_override = stone
			var a := TAU * float(i) / 8.0
			m.position = Vector3(cos(a) * 0.9, 0.1, sin(a) * 0.9)
			add_child(m)
		var ash := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.7
		cyl.bottom_radius = 0.7
		cyl.height = 0.04
		ash.mesh = cyl
		var ashm := StandardMaterial3D.new()
		ashm.albedo_color = Color(0.05, 0.05, 0.05)
		ash.material_override = ashm
		ash.position.y = 0.03
		add_child(ash)
		for i in 5:
			var b := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.03
			c.bottom_radius = 0.04
			c.height = rng.randf_range(0.3, 0.6)
			b.mesh = c
			b.material_override = bone
			b.position = Vector3(rng.randf_range(-1.8, 1.8), 0.05, rng.randf_range(-1.8, 1.8))
			b.rotation_degrees = Vector3(90, rng.randf() * 360.0, 0)
			add_child(b)
	else:
		for i in 3:
			var m := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(rng.randf_range(0.4, 0.6), rng.randf_range(1.4, 2.2), rng.randf_range(0.3, 0.5))
			m.mesh = box
			m.material_override = stone
			m.position = Vector3(float(i) * 1.1 - 1.1, box.size.y * 0.5, rng.randf_range(-0.3, 0.3))
			m.rotation_degrees = Vector3(rng.randf_range(-6, 6), rng.randf() * 40.0, rng.randf_range(-6, 6))
			add_child(m)
	_settle_parts()
	if ground.is_valid():
		Seams.contact_shadow(self, Vector3.ZERO, 1.8, 0.4)
		Seams.scatter(self, global_position, 3.2 if not STATUES.has(kind) else 2.8, 1.0, ground, seed_v + 3, "rock", 16)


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
		if not Placement.settle_node(node, local, 0.8):
			node.queue_free()   # ei lattiaa alla (kuilun reuna): osaa ei jätetä leijumaan
