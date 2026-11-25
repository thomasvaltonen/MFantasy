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
	# aukon kehys: veistetty kiviportti (kivikitti), jonka takana tunneli jatkuu pimeään; ei irrallisia lohkareita eikä suorakulmaista levyä
	var frame := Props.make_scene("res://assets/props_meshy/dwarf_stone_door_frame.glb", 3.4, Color(0.62, 0.62, 0.65))
	frame.position = Vector3(0, 0, 0.1)
	add_child(frame)
	# pimeä aukko: pyöreä levy portin takana (sopii tunnelin pyöreään läpileikkaukseen)
	_veil_mat = StandardMaterial3D.new()
	_veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil_mat.albedo_color = Color(0.0, 0.0, 0.0)
	_veil = MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 2.1
	dm.bottom_radius = 2.1
	dm.height = 0.05
	dm.radial_segments = 24
	_veil.mesh = dm
	_veil.material_override = _veil_mat
	_veil.position = Vector3(0, 1.6, -0.35)
	_veil.rotation.x = PI * 0.5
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
		return "[E] Travel: %s" % target
	return "Closed: %s" % target


func interact(_player: Node) -> void:
	if Time.get_ticks_msec() / 1000.0 < enabled_at:
		return
	if not is_open():
		Events.message.emit(blocked_msg if blocked_msg != "" else "[The way will not open.]", "warn")
		return
	triggered.emit(self)


const inspect_kind := "gate"


func appraise_lines(level: int) -> Array:
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.regions["regions"].has(str(def["to"])) else "?"
	var lines: Array = ["Tunnel end"]
	if level >= 2:
		lines.append("Leads to: %s" % target)
	if level >= 3:
		lines.append("State: " + ("open" if is_open() else "closed"))
	if level >= 4 and not is_open():
		var q := ""
		if requires.has("stat"):
			q = "a more evolved form"
		elif requires.has("skill"):
			q = "a stronger skill"
		elif requires.has("counter"):
			q = "an achievement"
		lines.append("To open the way you need: %s" % q)
	return lines
