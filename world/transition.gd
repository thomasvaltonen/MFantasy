class_name Transition
extends Node3D
## Alueiden välinen siirtymäportti käytävän päässä: kivinen kaari ja hehkuva verho. Siirtyminen tapahtuu vain painamalla E portin edessä.
## Portti on suljettu (himmeä, punertava), jos sen ehto ei täyty.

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


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("transitions")
	add_to_group("inspectables")
	# kaari avautuu sisäänpäin (kohti aluetta): verho on kohtisuorassa sisääntulosuuntaan nähden
	var iw: Array = def.get("inward", [0, 1])
	var inward := Vector2(float(iw[0]), float(iw[1]))
	rotation.y = atan2(inward.x, inward.y)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.16, 0.14, 0.13)
	stone.roughness = 1.0
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.6, 3.6, 0.7)
		pillar.mesh = pm
		pillar.material_override = stone
		pillar.position = Vector3(side * 1.6, 1.8, 0.0)
		add_child(pillar)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(3.8, 0.55, 0.8)
	lintel.mesh = lm
	lintel.material_override = stone
	lintel.position = Vector3(0, 3.7, 0)
	add_child(lintel)
	_veil_mat = StandardMaterial3D.new()
	_veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_veil_mat.emission_enabled = true
	_veil = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 3.4)
	_veil.mesh = qm
	_veil.material_override = _veil_mat
	_veil.position = Vector3(0, 1.75, 0)
	add_child(_veil)
	# lattiarengas
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.5
	tm.outer_radius = 1.75
	ring.mesh = tm
	ring.material_override = _veil_mat
	ring.position = Vector3(0, 0.06, 1.3)
	ring.scale = Vector3(1.0, 0.1, 1.0)
	add_child(ring)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 2.0, 0.6)
	_light.omni_range = 9.0
	_light.shadow_enabled = false
	add_child(_light)
	_refresh_look()


func is_open() -> bool:
	return requires.is_empty() or (GameState.run != null and Conditions.evaluate(requires, GameState.run.ctx()))


func _refresh_look() -> void:
	var open := is_open()
	var col := Color(0.45, 0.85, 1.0) if open else Color(0.8, 0.25, 0.2)
	_veil_mat.albedo_color = Color(col.r, col.g, col.b, 0.28 if open else 0.14)
	_veil_mat.emission = col
	_veil_mat.emission_energy_multiplier = 1.4 if open else 0.4
	_light.light_color = col
	_light.light_energy = 2.2 if open else 0.7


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
	var lines: Array = ["Siirtymäportti"]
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
		lines.append("Portin avaamiseen tarvitaan: %s" % q)
	return lines
