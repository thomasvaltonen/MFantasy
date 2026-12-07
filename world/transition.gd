class_name Transition
extends Node3D
## Alueiden välinen siirtymä. Kohtauksellinen aukko (data `scene`, 5.12.2026): kallio muodostaa aukon itse (gen_regions.js `stub`), käytävä jatkuu
## aukon ohi ja kääntyy sivuun pimeyteen (`deep`); siirtyminen E:llä suulla tai kävelemällä mutkan taakse pimeään. Ilman kohtausta (ulkoalue):
## pimeä rako tunnelin päässä. Jos ehto ei täyty, aukon tukkii sortunut kivikasa.

signal triggered(transition: Transition)

var def: Dictionary
var region_id := ""
var requires: Dictionary = {}
var blocked_msg := ""
var enabled_at := 0.0
var reach := 4.2  # how close to the dark part E works (measured to focus_point())

var _veil: MeshInstance3D
var _veil_mat: Material
var _rubble: Node3D
var _deep := Vector3.INF      # region space: the dark end round the bend (walking there travels)
var _deep_armed := true
const DEEP_REACH := 1.6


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
	if def.has("deep"):
		_build_scene(rng, rock)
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


## Set-piece opening: the rock itself forms the mouth (cave data), the passage turns out of sight; here only the darkness round the bend,
## daylight for a way out (`light: far`) and the rubble that closes a locked way. Nothing glows without a reason (decisions.md 5.12.2026).
func _build_scene(rng: RandomNumberGenerator, rock: Material) -> void:
	var dp: Array = def["deep"]
	_deep = Vector3(float(dp[0]), float(dp[1]), float(dp[2]))
	var cp: Array = def.get("corner", dp)
	var corner := Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
	var inv := Basis(Vector3.UP, rotation.y).inverse()
	var deep_l := inv * (_deep - position)
	var corner_l := inv * (corner - position)
	var run := Vector3(deep_l.x - corner_l.x, 0, deep_l.z - corner_l.z).normalized()   # direction of the bend
	var far := str(def.get("light", "")) == "far"
	if far:
		# the open far end: cold daylight spills round the bend onto the walls (no glowing shape)
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.66, 0.76, 0.95)
		fl.light_energy = 2.6
		fl.omni_range = 7.5
		fl.omni_attenuation = 1.4
		fl.position = deep_l + run * 1.2 + Vector3(0, 0.6, 0)
		add_child(fl)
	else:
		# darkness that swallows the light: absorbing fog filling the passage past the bend (no painted shape)
		var fv := FogVolume.new()
		fv.size = Vector3(4.6, 3.6, 4.6)
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		var fm := FogMaterial.new()
		fm.density = 6.0
		fm.albedo = Color(0, 0, 0)
		fm.edge_fade = 0.6
		fv.material = fm
		fv.position = deep_l + run * 1.0
		add_child(fv)
	if str(def.get("scene", "")) == "ruin":
		# The way on is the gate itself (7.12.2026): the E prompt and walking-through measure to the doorway under the arch, not to the dark
		# far round the bend, and a dark threshold fills the arch so the interact point reads at a glance.
		_deep = position + Basis(Vector3.UP, rotation.y) * Vector3(0.0, 1.3, -1.7)
		_build_ruin_gate.call_deferred()
		_veil = _arch_veil(rng)
		add_child(_veil)
	# rubble closing a locked way: piled in the mouth (`rubble: false`: something else closes it, e.g. the mine's nailed boards)
	_rubble = Node3D.new()
	for i in (12 if def.get("rubble", true) else 0):
		var rb2 := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var rr := rng.randf_range(0.4, 0.8)
		sm.radius = rr
		sm.height = rr * 1.4
		rb2.mesh = sm
		rb2.material_override = rock
		rb2.position = Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.3, 2.2), rng.randf_range(-0.6, 0.6))
		_rubble.add_child(rb2)
	add_child(_rubble)
	if _veil == null:
		_veil = MeshInstance3D.new()
		add_child(_veil)


## Darkness that fills the arch's opening and fades to nothing at its edge (same look as the natural openings).
func _arch_veil(rng: RandomNumberGenerator) -> MeshInstance3D:
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(vec2(p.x * 1.15, p.y * 0.8));
	ALBEDO = vec3(0.0);
	ALPHA = 1.0 - smoothstep(0.78, 1.0, d);
}
"
	var vm := ShaderMaterial.new()
	vm.shader = sh
	vm.set_shader_parameter("seed", float(rng.randi() % 100))
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.3, 3.0)
	mi.mesh = qm
	mi.material_override = vm
	mi.position = Vector3(0.0, 1.4, -0.45)
	return mi


const DWARF := "res://assets/props_meshy/dwarf_%s.glb"
## The ruin gate (5.12.2026, decisions.md): the stone kit used as one whole, not as single props. Old dwarf masonry fronts the passage: an arch
## over the mouth with wall sections set into the rock beside it, a worn cobbled floor running in, broken pillars and a fallen lintel on the
## hall side, an empty torch bracket. On the ruined halls' own side a guardian statue watches the arch. Local frame: +z into the hall, the passage
## runs to -z. Pieces: [model, height m, x, z, yaw, collider: "" | "box" | "legs"].
const RUIN_GATE := [
	["stone_arch", 3.7, 0.0, -0.4, 0.0, "legs"],
	["stone_wall", 2.6, -2.75, -0.1, 0.0, "box"], ["stone_wall", 2.6, 2.75, -0.1, 0.0, "box"],
	["stone_wall", 1.7, -4.3, 0.6, 0.35, "box"],
	["broken_stone_pillar", 2.2, 3.1, 2.6, 0.4, "box"], ["stone_pillar", 3.0, -3.0, 2.4, 0.0, "box"],
	["fallen_ruins", 0.8, 1.6, 3.6, 0.9, "box"],
	["stone_torch_bracket", 0.9, -1.45, -0.7, PI * 0.5, ""],
]


func _build_ruin_gate() -> void:
	var reg := get_parent()
	if reg == null or not reg.has_method("floor_near"):
		return
	var base_y := position.y + 1.6
	var ground := func(x: float, z: float) -> Vector3: return reg.call("floor_near", x, z, base_y)
	var holder := Node3D.new()
	holder.name = "RuinGate"
	add_child(holder)
	var tint := Color(0.62, 0.6, 0.6)
	var parts: Array = RUIN_GATE.duplicate()
	if region_id == str(def.get("to", "")) or str(def.get("id", "")).begins_with("from_"):
		parts.append(["guardian_statue", 2.6, -2.2, 5.2, PI + 0.35, "box"])   # the ruined halls' side: the guardian watches the arch
	for p in parts:
		var n := Props.make_scene(DWARF % str(p[0]), float(p[1]), tint)
		n.position = Vector3(float(p[2]), 0.0, float(p[3]))
		n.rotation.y = float(p[4])
		holder.add_child(n)
		if not Placement.settle_node(n, ground, 1.0, INF, true):
			n.visible = false
			continue
		match str(p[5]):
			"box":
				Props.add_box_collider(n, 0.8)
			"legs":   # the arch: only its two legs are solid, the way through stays open
				var sz: Vector3 = n.get_meta("size") if n.has_meta("size") else Vector3(3.6, 3.7, 1.0)
				for side in [-1.0, 1.0]:
					var body := StaticBody3D.new()
					body.collision_layer = 1
					var cs := CollisionShape3D.new()
					var bx := BoxShape3D.new()
					bx.size = Vector3(sz.x * 0.16, sz.y, sz.z * 0.8)
					cs.shape = bx
					cs.position = Vector3(side * sz.x * 0.42, sz.y * 0.5, 0.0)
					body.add_child(cs)
					n.add_child(body)
	# a worn cobbled floor running in under the arch (flat tiles, no collision)
	for i in 6:
		for j in 3:
			var tile := Props.make_scene(DWARF % "cobblestone_floor_tile", 0.07, tint)
			var x := float(j - 1) * 1.05
			var z := 2.2 - float(i) * 1.05
			tile.position = Vector3(x, 0.0, z)
			tile.rotation.y = float((i + j) % 4) * PI * 0.5
			holder.add_child(tile)
			if (i * 3 + j) % 5 == 4 or not Placement.settle_node(tile, ground, 0.6, 0.35, true):
				tile.visible = false   # a few missing: old, broken floor; none over a step (hidden, not freed: freeing a fresh tinted mesh warns in the renderer)


## Walking round the bend into the dark travels (once per approach); the E prompt at the mouth works as before.
func _check_deep() -> void:
	if _deep == Vector3.INF:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var reg := get_parent() as Node3D
	var pp := reg.to_local(pl.global_position) if reg != null and reg.is_inside_tree() else pl.global_position
	var d := pp.distance_to(_deep)
	if d > DEEP_REACH * 2.0:
		_deep_armed = true
	elif d < DEEP_REACH and _deep_armed:
		_deep_armed = false
		interact(pl)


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
	_check_deep()


## Where the way on actually is: the dark part. The E prompt is measured to this point (not to the mouth's origin, which for a set-piece opening
## lies several metres from the dark round the bend) and needs the player to be looking towards it.
func focus_point() -> Vector3:
	if _deep != Vector3.INF:
		var reg := get_parent() as Node3D
		return reg.to_global(_deep) if reg != null and reg.is_inside_tree() else _deep
	if _veil != null and _veil.mesh != null and _veil.is_inside_tree():
		return _veil.global_position
	return global_position


func seen_from(player: Node3D) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var to := focus_point() - cam.global_position
	if Vector2(to.x, to.z).length() < 1.2:
		return true   # standing in the dark itself
	return (-cam.global_transform.basis.z).dot(to.normalized()) > 0.55   # within about 57 degrees of the view centre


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
	var lines: Array = [{"slump": "Under a fallen slab", "split": "A crack in the rock", "choke": "Between fallen blocks", "overhang": "Under a low overhang", "ruin": "A passage into old stonework"}.get(str(def.get("scene", "")), {"hollow": "Dark hollow", "tunnel": "Tunnel end", "gap": "Low gap"}.get(_style(), "Dark opening"))]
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
