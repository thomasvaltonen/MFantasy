class_name Transition
extends Node3D
## Alueiden välinen siirtymä: luonnollinen pimeä aukko (kolo, tunnelin pää tai rako), ei porttia. Siirtyminen tapahtuu painamalla E aukon edessä.
## Jos ehto ei täyty, aukon tukkii sortunut kivikasa.

signal triggered(transition: Transition)

var def: Dictionary
var region_id := ""
var requires: Dictionary = {}
var blocked_msg := ""
var enabled_at := 0.0
var reach := 3.4  # kuinka läheltä E toimii

var _veil: MeshInstance3D
var _veil_mat: Material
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
	if str(def.get("style", "")) == "road":   # tie jatkuu: ei aukkoa eikä kivikasaa
		_veil = MeshInstance3D.new()
		_rubble = Node3D.new()
		add_child(_veil)
		add_child(_rubble)
		_refresh_look()
		return
	# No frame or gate: the way on is a natural dark opening. Three looks: "hollow" (a black niche sunk into the wall), "tunnel" (the end of a short
	# walkable tunnel, the opening fills its cross-section) and "gap" (a low crack between fallen rocks).
	var style := _style()
	var disc_r := 1.4
	var disc_y := 1.3
	var squash := 1.0
	match style:
		"hollow":
			disc_r = 1.3
			disc_y = 1.2
			squash = 0.9
		"gap":
			disc_r = 1.5
			disc_y = 0.8
			squash = 0.5
	# Darkness fading to nothing at its edge (no hard black cut-out): the opening reads as depth, not as a sticker on the rock
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform float seed = 0.0;\nvoid fragment() {\n\tvec2 p = UV * 2.0 - 1.0;\n\tfloat a = atan(p.y, p.x);\n\tfloat jag = 0.10 * sin(a * 5.0 + seed) + 0.06 * sin(a * 11.0 + seed * 2.3) + 0.03 * sin(a * 23.0 + seed * 4.1);\n\tfloat d = length(vec2(p.x * 1.5, p.y));\n\tALBEDO = vec3(0.0);\n\tALPHA = 1.0 - smoothstep(0.82 + jag, 0.88 + jag, d);\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = sh
	vm.set_shader_parameter("seed", float(rng.randi() % 100))
	_veil_mat = vm
	_veil = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(disc_r * 1.9, disc_r * 3.0 * squash)   # a tall, irregular crack rather than a round hole
	_veil.mesh = qm
	_veil.material_override = _veil_mat
	_veil.position = Vector3(0, disc_y, -0.35)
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
	_refresh_look()


## Look of the opening: from data (`style`), otherwise picked per transition id so neighbouring openings differ.
func _style() -> String:
	var st := str(def.get("style", ""))
	if st in ["hollow", "tunnel", "gap"]:
		return st
	return ["hollow", "tunnel", "gap"][absi(hash(str(def.get("id", "")) + region_id)) % 3]


func is_open() -> bool:
	return requires.is_empty() or (GameState.run != null and Conditions.evaluate(requires, GameState.run.ctx()))


func _refresh_look() -> void:
	var open := is_open()
	_rubble.visible = not open


func _process(_delta: float) -> void:
	_refresh_look()


func prompt() -> String:
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.has_region(str(def["to"])) else "?"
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
	var target := str(DataDB.region_def(str(def["to"]))["name"]) if DataDB.has_region(str(def["to"])) else "?"
	if str(def.get("style", "")) == "road":
		return ["The road goes on", "Leads to: %s" % target]
	var lines: Array = [{"hollow": "Dark hollow", "tunnel": "Tunnel end", "gap": "Low gap"}.get(_style(), "Dark opening")]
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
