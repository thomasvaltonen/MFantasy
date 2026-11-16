class_name Transition
extends Node3D
## Alueiden välinen siirtymä: tunnelin pää, jossa pimeä aukko. Siirtyminen tapahtuu painamalla E aukon edessä.
## Jos ehto ei täyty, aukon tukkii sortunut kivikasa.

signal triggered(transition: Transition)

var def: Dictionary
var region_id := ""
var requires: Dictionary = {}
var blocked_msg := ""
var enabled_at := 0.0
var reach := 3.4  # kuinka läheltä E toimii

var _veil: MeshInstance3D
var _light: OmniLight3D
var _veil_mat: StandardMaterial3D
var _rubble: Node3D


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("transitions")
	add_to_group("inspectables")
	# tunnelin pää: +z osoittaa sisäänpäin (kohti aluetta), pimeä aukko on tunnelin takaseinässä
	var iw: Array = def.get("inward", [0, 1])
	var inward := Vector2(float(iw[0]), float(iw[1]))
	rotation.y = atan2(inward.x, inward.y)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.17, 0.155, 0.14)
	rock.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(def.get("id", "")) + region_id)
	# aukon kehys: epäsäännöllisiä kivenlohkareita
	for i in 11:
		var t := float(i) / 10.0
		var ang := PI * t
		var rb := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.5, 0.8), rng.randf_range(0.6, 1.0))
		rb.mesh = m
		rb.material_override = rock
		rb.position = Vector3(cos(ang) * 1.55, 0.3 + sin(ang) * 1.9, rng.randf_range(-0.3, 0.1))
		rb.rotation = Vector3(rng.randf() * 0.6, rng.randf() * 3.0, rng.randf() * 0.6)
		add_child(rb)
	# pimeä aukko
	_veil_mat = StandardMaterial3D.new()
	_veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil_mat.albedo_color = Color(0.0, 0.0, 0.0)
	_veil = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 2.6)
	_veil.mesh = qm
	_veil.material_override = _veil_mat
	_veil.position = Vector3(0, 1.3, -0.15)
	_veil.rotation.y = PI
	add_child(_veil)
	# sortunut kivikasa sulkee tien, kun ehto ei täyty
	_rubble = Node3D.new()
	for i in 14:
		var rb2 := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var rr := rng.randf_range(0.35, 0.7)
		sm.radius = rr
		sm.height = rr * 1.6
		rb2.mesh = sm
		rb2.material_override = rock
		rb2.position = Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(0.3, 2.3), rng.randf_range(0.0, 0.7))
		rb2.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0)
		_rubble.add_child(rb2)
	add_child(_rubble)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 1.6, 1.0)
	_light.omni_range = 7.0
	_light.shadow_enabled = false
	add_child(_light)
	_refresh_look()


func is_open() -> bool:
	return requires.is_empty() or (GameState.run != null and Conditions.evaluate(requires, GameState.run.ctx()))


func _refresh_look() -> void:
	var open := is_open()
	_rubble.visible = not open
	var col := Color(0.55, 0.7, 0.85) if open else Color(0.6, 0.35, 0.25)
	_light.light_color = col
	_light.light_energy = 0.9 if open else 0.3


func _process(_delta: float) -> void:
	_refresh_look()


func prompt() -> String:
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.regions["regions"].has(str(def["to"])) else "?"
	if is_open():
		return "[E] Siirry: %s" % target
	return "Suljettu: %s" % target


func interact(_player: Node) -> void:
	if Time.get_ticks_msec() / 1000.0 < enabled_at:
		return
	if not is_open():
		Events.message.emit(blocked_msg if blocked_msg != "" else "[Tie ei avaudu.]", "warn")
		return
	triggered.emit(self)


const inspect_kind := "gate"


func appraise_lines(level: int) -> Array:
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.regions["regions"].has(str(def["to"])) else "?"
	var lines: Array = ["Tunnelin pää"]
	if level >= 2:
		lines.append("Vie kohteeseen: %s" % target)
	if level >= 3:
		lines.append("Tila: " + ("auki" if is_open() else "suljettu"))
	if level >= 4 and not is_open():
		var q := ""
		if requires.has("stat"):
			q = "kehittyneempi muoto"
		elif requires.has("skill"):
			q = "vahvempi taito"
		elif requires.has("counter"):
			q = "saavutus"
		lines.append("Tien avaamiseen tarvitaan: %s" % q)
	return lines
