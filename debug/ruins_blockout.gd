extends Node3D
## Walkable block-out of the new ruins layout, second pass (dwarven, worn, dark) (user 10.12.2026, references docs/plans/world/Ruins/): approach bridge and courtyard
## show the cave, building interiors never do. Angular dwarven openings everywhere, pointed arches only in the sanctuary wing.
## Plain shapes only: judge size, layout and light, not detail. Not part of the game or the export.
## Run: godot --path . debug/ruins_blockout.tscn          (PageUp / PageDown jumps between the parts)
##      godot --path . debug/ruins_blockout.tscn -- --shots <folder>
##      godot --path . debug/ruins_blockout.tscn -- --walk            (walks the route and reports where it stops)

const SLICES := 20
const HEIGHT := 0.78   # the buildings are drawn tall and pressed down to this share, footprint unchanged
## [name, stand position, look-at point]
const PARTS := [
	["Approach", Vector3(0, 0, 31), Vector3(0, 6, 8)],
	["Courtyard", Vector3(0, 0, 4), Vector3(-1, 8, -34)],
	["Terrace", Vector3(11.5, 2.4, -6), Vector3(-8, 3, -26)],
	["Throne room", Vector3(0, 1.6, -37), Vector3(0, 7, -74)],
	["Upstairs", Vector3(8.4, 8.1, -55), Vector3(2, 6, -72)],
	["Upper chamber", Vector3(12.6, 8.1, -71), Vector3(21, 9, -72)],
	["Sanctuary", Vector3(13, 1.6, -58), Vector3(34, 6, -60)],
	["Inner chamber", Vector3(38, 1.6, -58), Vector3(50, 3, -59)],
	["Forge (steps down)", Vector3(-12.2, 1.6, -45.3), Vector3(-22, -0.5, -44)],
	["Feast hall", Vector3(-12.5, 1.6, -58.5), Vector3(-28, 3, -58)],
	["Treasury", Vector3(-12.5, 1.6, -71.7), Vector3(-19, 2.5, -70)],
	["Rock meets the great front", Vector3(6, 0, -23), Vector3(16, 4, -34)],
	["Rock meets the gate", Vector3(5, 0, -4), Vector3(16, 4, 7)],
	["Rock meets the gate tower", Vector3(-2.5, 0, 20), Vector3(-15, 6, 8)],
	["Rock in a chamber corner", Vector3(42, 1.6, -57), Vector3(52, 3, -50)],
]

## The only places where rock meets masonry: [centre, radii] in finished (lowered) coordinates. The same shapes
## make the rock and break the walls back around it, so the two never run through each other.
const JOINTS := [
	# east end of the great front
	[Vector3(18.5, 3.0, -34.0), Vector3(6.0, 8.0, 5.0)],
	[Vector3(19.5, 12.0, -34.5), Vector3(5.5, 7.0, 4.5)],
	[Vector3(21.0, 20.0, -34.0), Vector3(6.5, 7.0, 5.0)],
	# east end of the gate
	[Vector3(17.5, 3.0, 7.0), Vector3(5.5, 8.0, 4.5)],
	[Vector3(19.0, 11.0, 7.0), Vector3(5.0, 7.0, 4.5)],
	[Vector3(20.5, 19.0, 7.0), Vector3(6.0, 7.0, 5.0)],
	# foot of the high gate tower
	[Vector3(-19.5, 2.0, 8.0), Vector3(5.5, 7.0, 5.0)],
	[Vector3(-21.5, 11.0, 8.5), Vector3(5.0, 7.0, 5.0)],
	[Vector3(-22.0, 19.0, 8.5), Vector3(6.0, 7.0, 5.0)],
	# one corner indoors
	[Vector3(52.4, 2.0, -50.0), Vector3(3.2, 5.0, 3.2)],
]
## Paving broken away around something that is not built from the list above.
const BARE := [[Vector3(-11.5, 0.0, -8.0), Vector3(3.6, 1.2, 3.6)]]

var player: Player
var _mats := {}
var _part := 0


func _ready() -> void:
	GameState.world = null
	GameState.new_run(1)
	GameState.run.discovered[Instinct.DONE_KEY] = true
	# judge the size with a grown form, not the starting one
	GameState.run.add_xp(GameState.run.progression.xp_needed())
	GameState.run.evolve("goblin_weak")
	_environment()
	_noise.seed = 11
	_noise.frequency = 0.04
	_approach()
	_courtyard()
	_great_hall()
	_side_rooms()
	_sanctuary()
	_chamber()
	_lower()
	_cave_shell()
	player = Player.new()
	player.immortal = true
	add_child(player)
	_jump(0)
	var hint := BandLabel.new()
	hint.text = "Grey-box. PageUp / PageDown: next part. Close the window to quit."
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hint)
	hint.position = Vector2(24, 24)
	var args := OS.get_cmdline_user_args()
	if args.has("--walk"):
		_walk()
	var i := args.find("--shots")
	if i >= 0:
		hint.visible = false
		_shots(args[i + 1] if args.size() > i + 1 else "res://debug/_tmpshots")


func _jump(i: int) -> void:
	_part = wrapi(i, 0, PARTS.size())
	var at: Vector3 = PARTS[_part][1] * Vector3(1, HEIGHT, 1)
	var look: Vector3 = PARTS[_part][2] * Vector3(1, HEIGHT, 1)
	player.global_position = at + Vector3.UP * 0.2
	player.velocity = Vector3.ZERO
	player._yaw = atan2(-(look.x - at.x), -(look.z - at.z))
	player.facing = player._yaw
	player._pitch = 0.12


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_PAGEDOWN:
			_jump(_part + 1)
		elif event.keycode == KEY_PAGEUP:
			_jump(_part - 1)


func _process(_delta: float) -> void:
	if player != null and player.global_position.y < -8.0:
		_jump(_part)


## Walks the whole route with the real controls; prints each waypoint reached or where the character stopped.
const ROUTE := [Vector2(0, 8), Vector2(0, -2), Vector2(11.6, 3), Vector2(11.6, -6), Vector2(11.6, -19), Vector2(5, -19), Vector2(0, -24), Vector2(0, -31), Vector2(0, -40), Vector2(8.4, -39.4), Vector2(8.4, -55.5), Vector2(8.4, -71), Vector2(15, -71), Vector2(8.4, -71), Vector2(8.4, -54), Vector2(8.4, -39.4), Vector2(8.4, -37.5), Vector2(3, -38), Vector2(0, -44), Vector2(0, -58), Vector2(14, -58), Vector2(34, -58), Vector2(40, -58), Vector2(34, -58), Vector2(12, -58), Vector2(0, -45.3), Vector2(-18, -45.3), Vector2(-12, -45.3), Vector2(0, -45.3), Vector2(0, -58.5), Vector2(-14, -58.5), Vector2(-28, -58.5), Vector2(-14, -58.5), Vector2(-8.6, -58.5), Vector2(-8.2, -62), Vector2(-8.2, -68), Vector2(-9, -71.7), Vector2(-15, -71.7), Vector2(-8.6, -71.7), Vector2(-4.5, -65.5), Vector2(0.5, -65.5), Vector2(0, -72)]


func _walk() -> void:
	for _f in 30:
		await get_tree().physics_frame
	var ok := true
	for target in ROUTE:
		var reached := false
		for _f in 900:
			var d: Vector2 = target - Vector2(player.global_position.x, player.global_position.z)
			if d.length() < 1.2:
				reached = true
				break
			player._yaw = atan2(-d.x, -d.y)
			Input.action_press("move_forward")
			await get_tree().physics_frame
		print("WALK %s %s at %s" % [target, "ok" if reached else "STOPPED", player.global_position.snapped(Vector3.ONE * 0.1)])
		if not reached:
			ok = false
			break
	Input.action_release("move_forward")
	get_tree().quit(0 if ok else 1)


func _shots(folder: String) -> void:
	for i in PARTS.size():
		_jump(i)
		for _f in 60:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(folder) + "/blockout_%d.png" % i)
	get_tree().quit()


# --- materials, light --------------------------------------------------------

const STONE := Color(0.30, 0.29, 0.28)
const TRIM := Color(0.37, 0.35, 0.32)
const FLOOR := Color(0.23, 0.22, 0.215)
const ROCK := Color(0.11, 0.105, 0.115)
const DARK := Color(0.02, 0.02, 0.025)
const CARVED := Color(0.371, 0.351, 0.321)   # trim tone that gets the zigzag band
const KIT := "res://assets/props_meshy/dwarf_%s.glb"
const SHADE := Color(0.55, 0.52, 0.48)   # the new pieces are delivered light grey; darkened to the mood of the ruins
const SHADE_OLD := Color(0.85, 0.82, 0.78)   # the earlier pieces are darker to begin with

## Worn stone drawn in world space: block courses, pitting, cracks, damp streaks, grime and optional zigzag carving.
const SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tone : source_color;
uniform float joints = 1.0;
uniform float carve = 0.0;
varying vec3 wp;
varying vec3 wn;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(wn);
	bool flat_top = n.y > 0.6;
	vec2 uv = flat_top ? wp.xz : (n.x > n.z ? wp.zy : wp.xy);
	vec2 size = flat_top ? vec2(1.7, 1.7) : vec2(1.9, 0.95);
	float row = floor(uv.y / size.y);
	vec2 q = vec2(uv.x / size.x + mod(row, 2.0) * 0.5, uv.y / size.y);
	vec2 cell = floor(q);
	vec2 e = (0.5 - abs(fract(q) - 0.5)) * size;
	float chip = (vn(wp * 4.0) - 0.4) * 0.14;
	float joint = mix(1.0, smoothstep(0.015, 0.075, min(e.x, e.y) - chip), joints);
	float grime = vn(wp * 0.35) * 0.65 + vn(wp * 1.4) * 0.35;
	float pits = smoothstep(0.60, 0.78, vn(wp * 6.0));
	vec3 jag = wp + vec3(vn(wp * 5.0), vn(wp * 5.0 + 3.0), vn(wp * 5.0 + 9.0)) * 0.35;
	float crack = (1.0 - smoothstep(0.003, 0.011, abs(vn(jag * 1.1) - 0.5))) * smoothstep(0.64, 0.76, vn(wp * 0.45 + 7.0));
	float streak = flat_top ? 0.0 : smoothstep(0.55, 0.85, vn(vec3(uv.x * 2.6, uv.y * 0.18, 3.0)));
	float v = h3(vec3(cell, 1.0));
	vec3 col = tone * (0.72 + 0.5 * v) * mix(0.35, 1.0, joint);
	col = mix(col, col * vec3(0.55, 0.60, 0.45), smoothstep(0.52, 0.75, grime));
	col *= (1.0 - 0.35 * pits) * (1.0 - 0.7 * crack) * (1.0 - 0.45 * streak);
	float height = joint * 0.8 - pits * 0.35 - crack * 0.6 + vn(wp * 2.5) * 0.35;
	if (carve > 0.5 && !flat_top) {
		float zig = abs(fract(uv.x / 0.8) - 0.5) * 2.0;
		float band = fract(uv.y / 0.45);
		float groove = 1.0 - smoothstep(0.08, 0.16, abs(band - 0.25 - zig * 0.5));
		col *= 1.0 - 0.55 * groove;
		height -= groove * 0.9;
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.55, streak);
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(height) * r1 + dFdy(height) * r2) * (flat_top ? 0.018 : 0.03));
}
"""

var _shader: Shader


func _mat(tone: Color, joints := true) -> ShaderMaterial:
	var key := str(tone) + str(joints)
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("joints", 1.0 if joints else 0.0)
	m.set_shader_parameter("carve", 1.0 if tone == CARVED else 0.0)
	_mats[key] = m
	return m


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.005, 0.008)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.5, 0.68)
	env.ambient_light_energy = 0.17
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.04, 0.055)
	env.fog_density = 0.011
	env.fog_height = -3.0   # mist lying in the chasm
	env.fog_height_density = 0.09
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# faint light from openings far above; shadows keep it out of the roofed rooms
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 28, 0)
	sun.light_color = Color(0.6, 0.72, 0.95)
	sun.light_energy = 0.16
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)


var _kit := {}


## [mesh, tinted materials] of a kit file; `part` picks one mesh by node name.
func _kit_mesh(id: String, part := "") -> Array:
	var key := id + "/" + part
	if not _kit.has(key):
		var scene := (load(KIT % id) as PackedScene).instantiate()
		for found in scene.find_children("*", "MeshInstance3D", true, false):
			if part == "" or found.name == part:
				var mesh: Mesh = (found as MeshInstance3D).mesh
				var mats := []
				for i in mesh.get_surface_count():
					mats.append(_shaded(mesh.surface_get_material(i), SHADE if id.begins_with("ruined") or id == "stone_rubble" else SHADE_OLD))
				_kit[key] = [mesh, mats]
				break
		scene.free()
	return _kit[key]


func _shaded(source: Material, tint := SHADE_OLD) -> Material:
	var m := source.duplicate() as StandardMaterial3D
	m.albedo_color = tint
	return m


## A kit mesh stretched to `size` (width, height, depth) with its bottom centre on `at`; its front faces local +Z.
func _piece(id: String, part: String, at: Vector3, size: Vector3, yaw := 0.0) -> void:
	if id.ends_with("floor_tile") or id == "ruined_floor":
		if _into_rock(at + Vector3(0, size.y, 0), true) < 1.15:
			return
	elif (id == "ruined_wall" or id == "ruined_pillar" or id == "ruined_arch") and _into_rock(at + Vector3(0, size.y * 0.5, 0)) < 1.1:
		return
	var kit := _kit_mesh(id, part)
	var mi := MeshInstance3D.new()
	mi.mesh = kit[0]
	for i in (kit[1] as Array).size():
		mi.set_surface_override_material(i, kit[1][i])
	var b: AABB = mi.mesh.get_aabb()
	var k := Vector3(size.x / b.size.x, size.y / b.size.y, size.z / b.size.z)
	var turned := Basis(Vector3.UP, yaw) * Basis.from_scale(k)
	mi.transform = Transform3D(turned, at - turned * Vector3(b.get_center().x, b.position.y, b.get_center().z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the plain boxes behind already cast it
	add_child(mi)


## Masonry over one wall face, centred on `at` (floor level on the face): plain courses with a carved band on top.
## `gaps` = [offset along the face, width, height] left bare for doorways.
func _clad(at: Vector3, width: float, height: float, yaw := 0.0, gaps := []) -> void:
	var courses := maxi(roundi(height / 4.0), 1)
	var rise := height / courses
	for r in courses:
		var part := "Band" if r == courses - 1 else "Plain"
		var wide := rise * (0.685 if part == "Band" else 0.93)
		var n := maxi(roundi(width / wide), 1)
		for i in n:
			var x := -width * 0.5 + (i + 0.5) * width / n
			var open := false
			for g in gaps:
				open = open or (absf(x - g[0]) < g[1] * 0.5 + width / n * 0.35 and r * rise < g[2])
			if open:
				continue
			var turn := Basis(Vector3.UP, yaw)
			var foot := at + turn * Vector3(x, r * rise, 0)
			if not _near_rock(foot + Vector3(0, rise * 0.5, 0), Vector3(width / n, rise, width / n) * 0.5):
				_piece("ruined_wall", part, foot, Vector3(width / n + 0.04, rise, 0.5), yaw)
				continue
			_loose_facing(foot, width / n, rise, yaw)


## Facing next to the rock: single stones of the same size as the kit's, each one either standing, loosened or gone.
func _loose_facing(foot: Vector3, width: float, rise: float, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var courses := maxi(roundi(rise / 0.8), 1)
	var high := rise / courses
	for c in courses:
		var n := maxi(roundi(width / 1.2), 1)
		var wide := width / n
		var shift := wide * 0.4 * (c % 2)
		for i in n:
			var at := foot + turn * Vector3(-width * 0.5 + (i + 0.5) * wide + shift - wide * 0.2, c * high + high * 0.5, 0.05)
			var depth := _into_rock(at)
			if depth < 1.08:
				continue
			var shake := _noise.get_noise_3dv(at * 70.0)
			var loose := depth < 1.45
			_whole_box(at + turn * Vector3(0, 0, shake * (0.5 if loose else 0.12)), Vector3(wide - 0.07, high - 0.07, 0.42), STONE.darkened(0.3) if loose else STONE, false, yaw + (shake * 0.3 if loose else 0.0))


## The carved arch around a doorway `w` wide and `h` high to its crown, on the wall face at `at`.
func _surround(at: Vector3, w: float, h: float, yaw := 0.0) -> void:
	_piece("ruined_arch", "", at, Vector3(w * 2.06, h / 0.74, clampf(w * 0.24, 0.85, 1.7)), yaw)


## A collapsed stretch of wall standing on its own.
func _stub(at: Vector3, height: float, yaw: float) -> void:
	_piece("ruined_wall", "Broken", at, Vector3(height * 1.07, height, height * 0.18), yaw)
	_collider(at + Vector3(0, height * 0.4, 0), Vector3(height * 0.85, height * 0.8, height * 0.16), Vector3(0, yaw, 0))


## A kit piece scaled to `height`, standing on `at`.
func _model(id: String, at: Vector3, height: float, yaw := 0.0, solid := true) -> void:
	var node := (load(KIT % id) as PackedScene).instantiate() as Node3D
	add_child(node)
	var box := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var k := height / maxf(box.size.y, 0.01)
	var mid := box.get_center()
	node.scale = Vector3(k, k, k)
	node.rotation.y = yaw
	node.position = at - Basis(Vector3.UP, yaw) * Vector3(mid.x, box.position.y, mid.z) * k
	if height < 3.0:
		node.set_meta("floor", at.y)   # furniture keeps its shape when the buildings are lowered
	for m in node.find_children("*", "MeshInstance3D", true, false):
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			(m as MeshInstance3D).set_surface_override_material(i, _shaded((m as MeshInstance3D).mesh.surface_get_material(i)))
	if solid:
		var turned := Basis(Vector3.UP, yaw)
		_collider(at + Vector3(0, height * 0.5, 0), Vector3(box.size.x * k * 0.8, height, box.size.z * k * 0.8), turned.get_euler())


## Fallen stone from the kit: one heap and a few smaller falls around it (walked through).
func _rubble(at: Vector3, spread: float, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var big := count >= 9
	_piece("stone_rubble", "", at - Vector3(0, 0.08, 0), Vector3(spread * 1.5, spread * (0.75 if big else 0.55), spread * 1.2), rng.randf() * TAU)
	for i in (3 if big else 1):
		var side := rng.randf_range(0.5, 1.1) * minf(spread, 1.6) * 0.6
		var off := Vector3(rng.randf_range(-spread, spread) * 1.2, -0.06, rng.randf_range(-spread, spread) * 0.8)
		_piece("stone_rubble", "", at + off, Vector3(side, side * 0.4, side * 0.8), rng.randf() * TAU)


## A carved zigzag band along a wall.
func _frieze(from: Vector3, to: Vector3, height := 0.9, depth := 0.35) -> void:
	var d := to - from
	_box((from + to) * 0.5, Vector3(d.length(), height, depth), CARVED, false, atan2(-d.z, d.x))


func _fire(at: Vector3, range_m := 11.0, energy := 2.4) -> void:
	_model("stone_brazier", at, 1.25)
	_flame(at + Vector3(0, 1.38, 0), 1.0, range_m, energy)


func _flame(at: Vector3, size: float, range_m: float, energy: float) -> void:
	for layer in [[0.24, 0.5, Color(1.0, 0.42, 0.08, 0.75), 0.0], [0.13, 0.34, Color(1.0, 0.8, 0.35, 0.95), -0.04]]:
		var flame := MeshInstance3D.new()
		var drop := SphereMesh.new()
		drop.radius = layer[0] * size
		drop.height = layer[1] * size
		drop.radial_segments = 8
		drop.rings = 5
		flame.mesh = drop
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.albedo_color = layer[2]
		flame.material_override = fm
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = at + Vector3(0, layer[3] * size, 0)
		add_child(flame)
	var l := OmniLight3D.new()
	l.position = at + Vector3(0, 0.7, 0)
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = energy * 1.15
	l.shadow_enabled = range_m > 11.0
	l.omni_range = range_m
	add_child(l)


# --- building blocks ---------------------------------------------------------

## How deep a drawn point is in the rock: below 1 the stone is gone, a little above 1 it has come loose.
func _into_rock(p: Vector3, bare := false) -> float:
	var q := p * Vector3(1.0, HEIGHT, 1.0)
	var worst := 99.0
	for joint in (JOINTS + BARE if bare else JOINTS):
		worst = minf(worst, ((q - joint[0]) / joint[1]).length())
	return worst + _noise.get_noise_3dv(q * 14.0) * 0.45 - 0.12


func _near_rock(at: Vector3, half: Vector3) -> bool:
	var mid := at * Vector3(1.0, HEIGHT, 1.0)
	var reach := half * Vector3(1.0, HEIGHT, 1.0)
	for joint in JOINTS:
		var d: Vector3 = (mid - joint[0]).abs() - reach - joint[1] * 1.45
		if d.x < 0.0 and d.y < 0.0 and d.z < 0.0:
			return true
	return false


func _box(at: Vector3, size: Vector3, tone := STONE, solid := true, yaw := 0.0) -> void:
	if (tone == STONE or tone == TRIM or tone == CARVED) and _near_rock(at, Vector3.ONE * maxf(size.x, size.z) * 0.5 + Vector3(0, size.y * 0.5 - maxf(size.x, size.z) * 0.5, 0)):
		_broken_box(at, size, tone, solid, yaw)
		return
	_whole_box(at, size, tone, solid, yaw)


## Splits a piece of masonry into blocks and leaves out those the rock has taken.
func _broken_box(at: Vector3, size: Vector3, tone: Color, solid: bool, yaw: float) -> void:
	var over := Vector3(size.x / 1.4, size.y / 0.95, size.z / 1.4)
	var axis := over.max_axis_index()
	if over[axis] > 1.0:
		var share := 0.5 + _noise.get_noise_3dv(at * 40.0) * 0.2
		var first := size
		var second := size
		first[axis] = size[axis] * share
		second[axis] = size[axis] - first[axis]
		var turn := Basis(Vector3.UP, yaw)
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		a[axis] = (first[axis] - size[axis]) * 0.5
		b[axis] = (size[axis] - second[axis]) * 0.5
		_box(at + turn * a, first, tone, solid, yaw)
		_box(at + turn * b, second, tone, solid, yaw)
		return
	var depth := _into_rock(at)
	if depth < 1.0:
		return
	if depth > 1.4:
		_whole_box(at, size, tone, solid, yaw)
		return
	# the broken edge: darker, worked loose
	var shake := Vector3(_noise.get_noise_3dv(at * 90.0), _noise.get_noise_3dv(at * 90.0 + Vector3.ONE * 7.0) * 0.4, _noise.get_noise_3dv(at * 90.0 + Vector3.ONE * 17.0))
	_whole_box(at + shake * 0.35, size * 0.93, tone.darkened(0.35), solid, yaw + shake.x * 0.25)


func _whole_box(at: Vector3, size: Vector3, tone: Color, solid: bool, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(tone, tone != DARK and tone != ROCK)
	mi.position = at
	mi.rotation.y = yaw
	add_child(mi)
	if solid:
		_collider(at, size, Vector3(0, yaw, 0))


func _collider(at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = at
	body.rotation = rot
	add_child(body)


## Floor slab whose top surface is at `top`.
func _floor(x0: float, x1: float, z0: float, z1: float, top := 0.0, tone := FLOOR, tile := "ruined_floor") -> void:
	_box(Vector3((x0 + x1) * 0.5, top - 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, 1.0, z1 - z0), tone)
	if tone != FLOOR:
		return
	var nx := maxi(roundi((x1 - x0) / 4.2), 1)
	var nz := maxi(roundi((z1 - z0) / 4.2), 1)
	for i in nx:
		for j in nz:
			var spot := Vector3(x0 + (i + 0.5) * (x1 - x0) / nx, top - 0.47 + 0.004 * ((i + j) % 2), z0 + (j + 0.5) * (z1 - z0) / nz)
			_piece(tile, "", spot, Vector3((x1 - x0) / nx, 0.5, (z1 - z0) / nz), PI * ((i * 3 + j) % 2))


## Height of an arch above its springing line at offset dx from the middle of a span `w`.
func _rise(dx: float, w: float, pointed: bool) -> float:
	if pointed:
		return sqrt(maxf(w * w - pow(absf(dx) + w * 0.5, 2.0), 0.0))
	return clampf(w * 0.5 - absf(dx), 0.0, w * 0.3)   # dwarven: 45 degree shoulders and a flat head


## The wall above an arched opening, in the local XY plane of `xf`: from the arch curve up to `top`, `depth` thick.
func _arch(xf: Transform3D, w: float, spring: float, top: float, depth: float, pointed := false, tone := STONE) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var h := depth * 0.5
	for i in SLICES:
		var a := -w * 0.5 + w * i / SLICES
		var b := -w * 0.5 + w * (i + 1) / SLICES
		var ya := spring + _rise(a, w, pointed)
		var yb := spring + _rise(b, w, pointed)
		for z in [h, -h]:
			_quad(st, Vector3(a, ya, z), Vector3(b, yb, z), Vector3(b, top, z), Vector3(a, top, z))
		_quad(st, Vector3(a, ya, -h), Vector3(b, yb, -h), Vector3(b, yb, h), Vector3(a, ya, h))
	_quad(st, Vector3(-w * 0.5, top, -h), Vector3(w * 0.5, top, -h), Vector3(w * 0.5, top, h), Vector3(-w * 0.5, top, h))
	_commit(st, xf, tone)


## Vaulted ceiling over the span `w` (local X), running `length` along local Z, springing at height `spring`.
func _vault(xf: Transform3D, w: float, spring: float, length: float, pointed := false, ribs := 6) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in SLICES:
		var a := -w * 0.5 + w * i / SLICES
		var b := -w * 0.5 + w * (i + 1) / SLICES
		var pa := Vector3(a, spring + _rise(a, w, pointed), -length * 0.5)
		var pb := Vector3(b, spring + _rise(b, w, pointed), -length * 0.5)
		var l := Vector3(0, 0, length)
		_quad(st, pa, pb, pb + l, pa + l)
	_commit(st, xf, STONE)
	for r in ribs + 1:
		var z := -length * 0.5 + length * r / ribs
		var spot := xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
		for i in SLICES:
			var a := -w * 0.5 + w * (i + 0.5) / SLICES
			var da := w / SLICES
			var y0 := spring + _rise(a - da * 0.5, w, pointed)
			var y1 := spring + _rise(a + da * 0.5, w, pointed)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(Vector2(da, y1 - y0).length() + 0.05, 0.35, 0.5)
			mi.mesh = bm
			mi.material_override = _mat(TRIM)
			mi.transform = spot * Transform3D(Basis(Vector3.BACK, atan2(y1 - y0, da)), Vector3(a, (y0 + y1) * 0.5 - 0.18, 0))
			add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.add_vertex(p)


func _commit(st: SurfaceTool, xf: Transform3D, tone: Color) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(tone)
	mi.transform = xf
	add_child(mi)


## A wall across X (facing +-Z) from x0 to x1 with one arched doorway centred on `door_x`.
func _door_wall_z(z: float, x0: float, x1: float, height: float, door_x: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var left := door_x - w * 0.5
	var right := door_x + w * 0.5
	_box(Vector3((x0 + left) * 0.5, base + height * 0.5, z), Vector3(left - x0, height, depth))
	_box(Vector3((right + x1) * 0.5, base + height * 0.5, z), Vector3(x1 - right, height, depth))
	_arch(Transform3D(Basis.IDENTITY, Vector3(door_x, base, z)), w, spring, height, depth, pointed)
	if pointed:
		for side in [left - 0.35, right + 0.35]:
			_box(Vector3(side, base + spring * 0.5, z), Vector3(0.7, spring, depth + 0.6), TRIM)


## The same across Z (facing +-X).
func _door_wall_x(x: float, z0: float, z1: float, height: float, door_z: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var near := door_z - w * 0.5
	var far := door_z + w * 0.5
	_box(Vector3(x, base + height * 0.5, (z0 + near) * 0.5), Vector3(depth, height, near - z0))
	_box(Vector3(x, base + height * 0.5, (far + z1) * 0.5), Vector3(depth, height, z1 - far))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, base, door_z)), w, spring, height, depth, pointed)
	if pointed:
		for side in [near - 0.35, far + 0.35]:
			_box(Vector3(x, base + spring * 0.5, side), Vector3(depth + 0.6, spring, 0.7), TRIM)


## Massive square pillar: plinth, carved bands, stepped capital.
func _column(at: Vector3, height: float, radius := 0.6) -> void:
	var w := radius * 1.7
	_box(at + Vector3(0, height * 0.5, 0), Vector3(w, height, w))
	if w >= 0.9:   # the heavy pillars are faced with the same masonry as the walls
		var courses := maxi(roundi(height / 2.6), 1)
		for r in courses:
			for q in 4:
				var yaw := q * PI * 0.5
				_piece("ruined_wall", "Plain", at + Vector3(0, r * height / courses, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, w * 0.5), Vector3(w + 0.1, height / courses, 0.2), yaw)
	_box(at + Vector3(0, 0.35, 0), Vector3(w * 1.55, 0.7, w * 1.55), TRIM)
	_box(at + Vector3(0, height * 0.3, 0), Vector3(w * 1.12, minf(0.9, height * 0.12), w * 1.12), CARVED, false)
	_box(at + Vector3(0, height - 0.85, 0), Vector3(w * 1.2, 0.5, w * 1.2), CARVED, false)
	_box(at + Vector3(0, height - 0.45, 0), Vector3(w * 1.45, 0.35, w * 1.45), TRIM, false)
	_box(at + Vector3(0, height - 0.13, 0), Vector3(w * 1.7, 0.3, w * 1.7), TRIM, false)


## A row of columns joined by round arches, along local X of `xf`.
func _arcade(xf: Transform3D, bays: int, bay: float, col_h: float, top: float, radius := 0.55) -> void:
	for i in bays + 1:
		_column(xf * Vector3(-bays * bay * 0.5 + i * bay, 0, 0), col_h, radius)
	for i in bays:
		_arch(xf * Transform3D(Basis.IDENTITY, Vector3(-bays * bay * 0.5 + (i + 0.5) * bay, 0, 0)), bay, col_h, top, radius * 1.8)


## Low stone parapet with a post every few metres.
func _railing(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(roundi(d.length() / 1.3), 1)
	for i in n:
		_piece("ruined_wall", "Plain", from.lerp(to, (i + 0.5) / n), Vector3(d.length() / n + 0.03, 0.95, 0.32), yaw)
	var posts := maxi(roundi(d.length() / 3.9), 1)
	for i in posts + 1:
		_piece("ruined_pillar", "", from.lerp(to, float(i) / posts), Vector3(0.55, 1.35, 0.55), yaw)
	_collider((from + to) * 0.5 + Vector3(0, 0.55, 0), Vector3(d.length(), 1.1, 0.3), Vector3(0, yaw, 0))


## Steps climbing towards -Z from height `y0` to `y1`; walked on as a ramp.
func _stairs(x0: float, x1: float, z_bottom: float, z_top: float, y0: float, y1: float) -> void:
	var n := maxi(int((y1 - y0) / 0.22), 1)
	var run := (z_bottom - z_top) / n
	for i in n:
		var h := (y1 - y0) * (i + 1) / n
		_box(Vector3((x0 + x1) * 0.5, y0 + h * 0.5, z_bottom - run * (i + 0.5)), Vector3(x1 - x0, h, run), TRIM, false)
	var slope := Vector2(z_bottom - z_top, y1 - y0)
	var angle := atan2(slope.y, slope.x)
	var mid := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z_bottom + z_top) * 0.5)
	_collider(mid - Vector3(0, cos(angle), sin(angle)) * 0.25, Vector3(x1 - x0, 0.5, slope.length()), Vector3(angle, 0, 0))


## A building front you cannot enter: arcade below, two storeys of arched windows, cornices. Faces local +Z.
func _front(xf: Transform3D, width: float, height: float) -> void:
	var yaw := xf.basis.get_euler().y
	_box(xf * Vector3(0, height * 0.5, -3.0), Vector3(width, height, 3.0), STONE, true, yaw)
	var bays := int(width / 3.6)
	var bay := width / bays
	_arcade(xf, bays, bay, 3.6, 5.8, 0.4)
	_clad(xf * Vector3(0, 0, -1.5), width, 5.7, yaw)
	_box(xf * Vector3(0, 5.95, -0.6), Vector3(width + 0.6, 0.35, 2.4), TRIM, false, yaw)
	for storey in [6.8, 10.6]:
		if storey + 3.0 > height:
			break
		for i in bays:
			var x := -width * 0.5 + (i + 0.5) * bay
			_box(xf * Vector3(x, storey + 1.1, -1.45), Vector3(1.2, 2.2, 0.15), DARK, false, yaw)
			_arch(xf * Transform3D(Basis.IDENTITY, Vector3(x, storey, -1.3)), 1.2, 2.2, 3.1, 0.3, false, TRIM)
		_box(xf * Vector3(0, storey + 3.3, -1.3), Vector3(width + 0.4, 0.3, 0.9), TRIM, false, yaw)


# --- built features ----------------------------------------------------------

## A block of masonry standing on `at`: solid core faced with stone courses on all four sides.
func _stone(at: Vector3, size: Vector3, yaw := 0.0, solid := true) -> void:
	_box(at + Vector3(0, size.y * 0.5, 0), size - Vector3(0.1, 0, 0.1), STONE, solid, yaw)
	var turn := Basis(Vector3.UP, yaw)
	for q in 4:
		var face := size.z * 0.5 if q % 2 == 0 else size.x * 0.5
		var wide := size.x if q % 2 == 0 else size.z
		var side := turn * Basis(Vector3.UP, q * PI * 0.5)
		_clad(at + side * Vector3(0, 0, face - 0.1), wide, size.y, yaw + q * PI * 0.5)


## The square pillar from the kit; tall ones are stacked drums so the stones keep their shape.
func _pillar(at: Vector3, height: float, width := 1.1) -> void:
	var drums := maxi(roundi(height / (width * 3.0)), 1)
	for i in drums:
		_piece("ruined_pillar", "", at + Vector3(0, i * height / drums, 0), Vector3(width, height / drums + 0.02, width), PI * 0.5 * (i % 4))
	_collider(at + Vector3(0, height * 0.5, 0), Vector3(width * 0.85, height, width * 0.85))


## A wall buttress stepping back as it rises; `at` is on the wall face, `yaw` points out of the wall.
func _buttress(at: Vector3, height: float, yaw: float, width := 1.8) -> void:
	var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	var h := 0.0
	var depths := [1.7, 1.2, 0.7]
	var parts := [0.4, 0.35, 0.25]
	for i in 3:
		_stone(at + out * depths[i] * 0.5 + Vector3(0, h, 0), Vector3(width - i * 0.25, height * parts[i], depths[i]), yaw, i == 0)
		h += height * parts[i]
		_box(at + out * depths[i] * 0.5 + Vector3(0, h, 0), Vector3(width - i * 0.25 + 0.2, 0.22, depths[i] + 0.2), TRIM, false, yaw)


## Corbels (small brackets) under a ledge, from `from` to `to`.
func _corbels(from: Vector3, to: Vector3, spacing := 2.2) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(int(d.length() / spacing), 1)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		_box(p, Vector3(0.45, 0.35, 0.9), TRIM, false, yaw)
		_box(p - Vector3(0, 0.34, 0), Vector3(0.38, 0.34, 0.55), TRIM, false, yaw)


## Steps from the middle of the lower edge to the middle of the upper edge; walked on as a ramp.
func _flight(bottom: Vector3, top: Vector3, width: float) -> void:
	var rise := top.y - bottom.y
	var flat := Vector3(top.x - bottom.x, 0, top.z - bottom.z)
	var yaw := atan2(-flat.x, -flat.z)
	var n := maxi(int(rise / 0.24), 1)
	var run := flat.length() / n
	for i in n:
		var h := rise * (i + 1) / n
		var p := bottom + flat * ((i + 0.5) / n) + Vector3(0, h * 0.5, 0)
		_box(p, Vector3(width, h, run), FLOOR if i % 2 else TRIM, false, yaw)
	var angle := atan2(rise, flat.length())
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, angle)
	_collider((bottom + top) * 0.5 - turn.y * 0.25, Vector3(width, 0.5, Vector2(flat.length(), rise).length()), turn.get_euler())


## Stone posts and a sloping coping beside a flight.
func _stair_rail(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var turn := Basis.looking_at(d.normalized())
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 0.3, d.length())
	mi.mesh = bm
	mi.material_override = _mat(STONE)
	mi.transform = Transform3D(turn, (from + to) * 0.5 + Vector3(0, 1.15, 0))
	add_child(mi)
	_collider((from + to) * 0.5 + Vector3(0, 0.6, 0), Vector3(0.3, 1.3, d.length()), turn.get_euler())
	var n := maxi(roundi(d.length() / 2.2), 1)
	for i in n + 1:
		_piece("ruined_pillar", "", from.lerp(to, float(i) / n), Vector3(0.5, 1.45, 0.5), atan2(-d.z, d.x))


## Torn dark cloth with a pale stripe, hanging from a rod; `at` is the rod's middle on the wall.
func _banner(at: Vector3, yaw: float, width := 1.6, drop := 4.5) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_box(at, Vector3(width + 0.4, 0.12, 0.2), TRIM, false, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	for strip in 4:
		var h := drop * rng.randf_range(0.72, 1.0)
		var x := -width * 0.5 + (strip + 0.5) * width / 4.0
		for layer in [[h, 0.0, Color(0.17, 0.035, 0.03)], [0.28, drop * 0.2, Color(0.36, 0.27, 0.12)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(width / 4.0, layer[0], 0.05)
			mi.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = layer[2]
			m.roughness = 1.0
			mi.material_override = m
			mi.position = at + turn * Vector3(x, -layer[1] - layer[0] * 0.5, 0.35 + layer[1] * 0.004)
			mi.rotation.y = yaw
			add_child(mi)


## Wall torch from the kit; `at` is on the wall face, `yaw` points out of the wall.
func _torch(at: Vector3, yaw: float, range_m := 8.0, energy := 1.6) -> void:
	var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	_piece("stone_torch_bracket", "", at + out * 0.45, Vector3(0.5, 1.4, 0.6), yaw)
	_flame(at + out * 0.65 + Vector3(0, 1.3, 0), 0.7, range_m, energy)


## A stone bowl of fire hung on chains from `ceiling`.
func _hanging(at: Vector3, ceiling: float, range_m := 12.0, energy := 2.2) -> void:
	_piece("stone_bowl", "", at, Vector3(1.5, 0.8, 1.5))
	for dx in [-0.6, 0.6]:
		_box(Vector3(at.x + dx, (at.y + 0.8 + ceiling) * 0.5, at.z), Vector3(0.07, ceiling - at.y - 0.8, 0.07), DARK, false)
	_flame(at + Vector3(0, 0.95, 0), 1.2, range_m, energy)


## A guardian that has toppled off its plinth.
func _fallen_statue(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_piece("stone_pedestal", "", at, Vector3(2.4, 1.6, 2.4), yaw)
	_collider(at + Vector3(0, 0.8, 0), Vector3(2.2, 1.6, 2.2), Vector3(0, yaw, 0))
	var kit := _kit_mesh("guardian_statue")
	var mi := MeshInstance3D.new()
	mi.mesh = kit[0]
	for i in (kit[1] as Array).size():
		mi.set_surface_override_material(i, kit[1][i])
	var b: AABB = mi.mesh.get_aabb()
	var k := 6.5 / b.size.y
	var lying := turn * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(k, k, k))
	mi.transform = Transform3D(lying, at + turn * Vector3(0, b.size.z * k * 0.45, 1.6) - lying * Vector3(b.get_center().x, b.position.y, b.get_center().z))
	add_child(mi)
	_collider(at + turn * Vector3(0, 0.8, 4.8), Vector3(2.8, 1.6, 6.0), Vector3(0, yaw, 0))
	_piece("fallen_ruins", "", at + turn * Vector3(2.6, 0, 3.0), Vector3(2.4, 1.2, 2.0), yaw + 1.0)


## Arched window slit with a sill, on a wall face.
func _window(at: Vector3, yaw: float, w := 1.2, h := 2.2) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	_box(xf * Vector3(0, h * 0.5, 0.2), Vector3(w, h, 0.2), DARK, false, yaw)
	_arch(xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)), w, h, h + 0.9, 0.3, false, TRIM)
	for x in [-w * 0.5 - 0.2, w * 0.5 + 0.2]:
		_box(xf * Vector3(x, h * 0.5, 0.35), Vector3(0.4, h, 0.35), TRIM, false, yaw)
	_box(xf * Vector3(0, -0.12, 0.4), Vector3(w + 1.0, 0.24, 0.6), TRIM, false, yaw)


# --- the parts ---------------------------------------------------------------

func _approach() -> void:
	_floor(-7, 7, 34, 46, 0.0, ROCK)
	_floor(-3.5, 3.5, 7, 34)
	# a lookout a few steps down on the west side of the bridge only
	_floor(-11.0, -5.0, 16.0, 27.0, -1.2)
	_flight(Vector3(-5.0, -1.2, 21.5), Vector3(-3.5, 0.0, 21.5), 3.4)
	_floor(-5.0, -3.5, 16.0, 19.8, -1.2)
	_floor(-5.0, -3.5, 23.2, 27.0, -1.2)
	_stone(Vector3(-8.0, -21.2, 21.5), Vector3(5.0, 19.0, 3.0))
	_railing(Vector3(-10.8, -1.2, 26.8), Vector3(-10.8, -1.2, 16.2))
	_railing(Vector3(-10.8, -1.2, 26.8), Vector3(-4.0, -1.2, 26.8))
	_railing(Vector3(-10.8, -1.2, 16.2), Vector3(-6.5, -1.2, 16.2))
	_pillar(Vector3(-10.4, -1.2, 26.4), 3.4, 1.0)
	_model("stone_bench", Vector3(-9.8, -1.2, 21.0), 0.7, PI * 0.5)
	_fire(Vector3(-9.6, -1.2, 24.5), 8.0, 1.8)
	_railing(Vector3(-3.3, 0, 34), Vector3(-3.3, 0, 23.4))
	_railing(Vector3(-3.3, 0, 19.6), Vector3(-3.3, 0, 8))
	_railing(Vector3(3.3, 0, 34), Vector3(3.3, 0, 22.0))
	_railing(Vector3(3.3, 0, 17.5), Vector3(3.3, 0, 8))
	for z in [14.0, 30.0]:
		_box(Vector3(0, -11, z), Vector3(5.0, 20, 1.6))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -7.0, 22.0)), 14.4, 0.0, 6.0, 5.0)
	_pillar(Vector3(-3.2, 0, 33.4), 4.2, 1.0)
	_pillar(Vector3(3.2, 0, 33.4), 1.9, 1.0)
	_rubble(Vector3(3.9, 0, 32.4), 0.9, 9)
	_fire(Vector3(-2.2, 0, 31.8), 9.0)
	# the gate: a high tower to the west, a broken stump to the east
	_door_wall_z(7.0, -16, 16, 14.0, 0.0, 7.0, 8.0, 0.0, 2.4)
	_box(Vector3(-5.5, 16.5, 7.0), Vector3(12, 5, 2.4))
	_clad(Vector3(-5.5, 14.0, 8.2), 12.0, 5.0)
	_box(Vector3(-5.5, 19.3, 7.0), Vector3(13, 0.7, 3.4), TRIM, false)
	_corbels(Vector3(-11.0, 18.7, 8.5), Vector3(0.0, 18.7, 8.5), 1.8)
	_stone(Vector3(-13.0, 0, 7.8), Vector3(7.5, 26.0, 5.5))
	_box(Vector3(-13.0, 26.4, 7.8), Vector3(8.8, 0.8, 6.8), TRIM, false)
	_corbels(Vector3(-16.5, 25.7, 10.8), Vector3(-9.5, 25.7, 10.8), 1.4)
	for y in [13.0, 18.5]:
		_window(Vector3(-13.0, y, 10.5), 0.0, 1.0, 2.4)
	_stone(Vector3(11.5, 0, 7.6), Vector3(5.0, 9.5, 4.2))
	_stub(Vector3(12.8, 9.5, 8.6), 4.0, 3.0)
	_rubble(Vector3(10.0, 9.4, 8.0), 1.6, 9)
	_stub(Vector3(5.5, 14.0, 7.0), 3.4, 0.0)
	_clad(Vector3(-2.0, 0, 8.2), 15.0, 13.0, 0.0, [[2.0, 7.0, 11.0]])
	_clad(Vector3(10.0, 0, 8.2), 9.0, 13.0)
	_clad(Vector3(0, 0, 5.8), 32.0, 13.0, PI, [[0.0, 7.0, 11.0]])
	_surround(Vector3(0, 0, 8.2), 7.0, 10.1)
	_surround(Vector3(0, 0, 5.8), 7.0, 10.1, PI)
	_banner(Vector3(-7.0, 17.5, 8.3), 0.0, 2.4, 8.0)
	_torch(Vector3(-5.2, 3.0, 8.6), 0.0, 12.0, 2.4)
	_torch(Vector3(5.2, 3.0, 8.6), 0.0, 12.0, 2.4)
	_model("guardian_statue", Vector3(-7.8, 0, 10.8), 8.5, 0.0)
	_fallen_statue(Vector3(8.2, 0, 10.2), 0.25)
	_rubble(Vector3(2.4, 0, 18.0), 0.7, 5)


func _courtyard() -> void:
	_floor(-19, 19, -34, 7, 0.0, FLOOR, "cobblestone_floor_tile")
	# west side: a tall narrow house, a collapsed wing, a squat tower
	_stone(Vector3(-17.5, 0, -25.0), Vector3(5.0, 18.0, 11.0))
	_box(Vector3(-17.5, 18.3, -25.0), Vector3(6.0, 0.6, 12.0), TRIM, false)
	_corbels(Vector3(-14.7, 17.7, -20.0), Vector3(-14.7, 17.7, -30.0), 1.7)
	for z in [-28.0, -22.5]:
		_window(Vector3(-15.0, 8.0, z), PI * 0.5)
	_window(Vector3(-15.0, 13.0, -25.5), PI * 0.5, 1.6, 2.6)
	_box(Vector3(-14.85, 2.0, -25.0), Vector3(0.2, 4.0, 2.4), DARK, false)
	_surround(Vector3(-14.8, 0, -25.0), 2.6, 4.2, PI * 0.5)
	_banner(Vector3(-14.7, 12.0, -21.0), PI * 0.5, 1.4, 6.0)
	_stub(Vector3(-17.0, 0, -15.5), 7.0, PI * 0.5)
	_stub(Vector3(-17.2, 0, -10.0), 4.2, PI * 0.5 + 0.12)
	_stub(Vector3(-14.0, 0, -17.8), 3.0, 0.2)
	_rubble(Vector3(-14.5, 0, -12.5), 2.6, 16)
	_stone(Vector3(-16.5, 0, -1.0), Vector3(7.0, 9.0, 7.0))
	_stone(Vector3(-17.2, 9.0, -1.6), Vector3(4.6, 5.0, 4.6), 0.0, false)
	_box(Vector3(-16.5, 9.2, -1.0), Vector3(8.0, 0.5, 8.0), TRIM, false)
	_window(Vector3(-13.0, 4.0, -1.0), PI * 0.5)
	_torch(Vector3(-13.0, 2.0, -3.4), PI * 0.5, 10.0, 1.8)
	# east side: a raised terrace with a roofed walk behind it
	_stone(Vector3(14.0, -0.05, -14.5), Vector3(10.0, 2.4, 21.0), 0.0, false)
	_floor(9.0, 19.0, -25.0, -4.0, 2.4)
	_flight(Vector3(11.6, 0.0, 1.0), Vector3(11.6, 2.4, -4.0), 3.6)
	_stair_rail(Vector3(9.7, 0.0, 1.0), Vector3(9.7, 2.4, -4.0))
	_railing(Vector3(9.3, 2.4, -4.4), Vector3(9.3, 2.4, -17.0))
	_railing(Vector3(9.3, 2.4, -21.0), Vector3(9.3, 2.4, -25.0))
	_flight(Vector3(5.6, 0.0, -19.0), Vector3(9.0, 2.4, -19.0), 3.6)
	for z in [-6.0, -11.0, -16.5, -23.0]:
		_pillar(Vector3(13.6, 2.4, z), 4.6, 1.1)
	_box(Vector3(16.3, 7.3, -14.5), Vector3(6.2, 0.6, 20.0), TRIM, false)
	_corbels(Vector3(13.4, 6.7, -6.0), Vector3(13.4, 6.7, -23.0), 2.1)
	_stone(Vector3(18.6, 2.4, -14.5), Vector3(1.6, 4.6, 21.0))
	_stone(Vector3(18.0, 7.6, -19.0), Vector3(3.0, 5.0, 10.0), 0.0, false)
	_stub(Vector3(17.5, 7.6, -9.0), 4.5, -PI * 0.5)
	for z in [-22.0, -17.0]:
		_window(Vector3(16.5, 8.8, z), -PI * 0.5, 1.1, 1.8)
	for z in [-8.5, -19.5]:
		_torch(Vector3(17.8, 4.0, z), -PI * 0.5, 9.0, 1.6)
	_model("stone_barrel", Vector3(16.8, 2.4, -5.4), 1.3)
	_model("stone_barrel", Vector3(15.6, 2.4, -4.8), 1.1, 0.8)
	_model("stone_jar", Vector3(16.9, 2.4, -24.0), 1.7)
	# a dry basin off the middle line, fallen pieces
	_piece("stone_bowl", "", Vector3(-6.5, 0, -11.0), Vector3(4.4, 1.7, 4.4))
	_collider(Vector3(-6.5, 0.85, -11.0), Vector3(3.2, 1.7, 3.2))
	_pillar(Vector3(-6.5, 0.4, -11.0), 3.4, 0.8)
	_model("broken_stone_pillar", Vector3(-9.5, 0, -19.0), 3.2, 0.7)
	_piece("fallen_ruins", "", Vector3(6.5, 0, -6.0), Vector3(3.2, 1.5, 2.6), 0.6)
	_fire(Vector3(-8.5, 0, -2.0), 13.0)
	_fire(Vector3(6.0, 0, -13.0), 13.0)
	# the main building: a deep tower bay to the left, a lower broken wing to the right
	_flight(Vector3(-2.0, 0.0, -25.0), Vector3(-2.0, 1.5, -30.0), 14.0)
	_floor(-9.0, 12.0, -34.0, -30.0, 1.5)
	_door_wall_z(-34.7, -17, 17, 14.0, 0.0, 6.0, 7.0, 0.0)
	_box(Vector3(-2.5, 17.0, -34.7), Vector3(17.0, 6.0, 1.4))
	_clad(Vector3(-2.5, 14.0, -34.0), 17.0, 6.0)
	_clad(Vector3(0, 0, -34.0), 17.0, 12.7, 0.0, [[0.0, 6.0, 9.0]])
	_clad(Vector3(12.5, 0, -34.0), 8.0, 12.7)
	_surround(Vector3(0, 1.5, -34.0), 6.0, 7.3)
	_clad(Vector3(0, 14.0, -35.05), 22.0, 11.0)
	_stone(Vector3(-12.8, 0, -32.8), Vector3(8.0, 25.0, 4.0))
	_box(Vector3(-12.8, 25.4, -32.8), Vector3(9.2, 0.8, 5.0), TRIM, false)
	_corbels(Vector3(-16.6, 24.7, -30.7), Vector3(-9.0, 24.7, -30.7), 1.5)
	for y in [9.0, 14.5, 20.0]:
		_window(Vector3(-12.8, y, -30.8), 0.0, 1.4, 2.6)
	_buttress(Vector3(-8.6, 0, -34.0), 12.0, 0.0, 1.6)
	_box(Vector3(-2.5, 20.3, -34.2), Vector3(18, 0.7, 2.6), TRIM, false)
	_box(Vector3(-2.5, 13.4, -33.4), Vector3(13, 0.8, 1.8), TRIM, false)
	_corbels(Vector3(-8.0, 12.8, -33.2), Vector3(3.6, 12.8, -33.2), 1.9)
	for x in [-5.6, -2.0, 1.6]:
		_window(Vector3(x, 15.0, -34.0), 0.0, 1.4, 2.8)
	_pillar(Vector3(4.6, 1.5, -32.8), 11.5, 1.6)
	_pillar(Vector3(8.2, 1.5, -32.8), 7.0, 1.6)
	_stub(Vector3(11.0, 14.0, -34.5), 5.0, 0.0)
	_stub(Vector3(15.4, 14.0, -34.5), 3.0, 0.1)
	_rubble(Vector3(13.5, 0, -30.5), 3.0, 16)
	_banner(Vector3(6.6, 11.5, -33.7), 0.0, 2.0, 6.5)
	_model("guardian_statue", Vector3(-6.4, 1.5, -31.4), 9.0, 0.0)
	_torch(Vector3(-4.4, 3.8, -33.7), 0.0, 11.0, 2.4)
	_torch(Vector3(3.6, 3.8, -33.7), 0.0, 11.0, 2.4)


## Throne room: a solid buttressed wall with a great hearth to the west, an upper gallery with its stair to the east.
func _great_hall() -> void:
	const Z0 := -75.0
	const Z1 := -35.4
	const UP := 8.0
	var mid := (Z0 + Z1) * 0.5
	var length := Z1 - Z0
	_floor(-11, 11.6, Z0, -34.0, 1.5)
	_door_wall_x(-10.9, Z0, -65.2, 20.0, -71.7, 3.2, 3.8, 1.5, 1.0)
	_door_wall_x(-10.9, -65.2, -51.2, 20.0, -58.5, 3.2, 3.8, 1.5, 1.0)
	_door_wall_x(-10.9, -51.2, Z1, 20.0, -45.3, 3.2, 3.8, 1.5, 1.0)
	_box(Vector3(10.9, 4.75, -71.0), Vector3(1.0, 6.5, 8.0))
	_door_wall_x(10.9, Z0, -67.0, 13.5, -71.0, 3.0, 3.4, UP, 1.0)
	_door_wall_x(10.9, -67.0, Z1, 20.0, -58.0, 4.0, 4.5, 1.5, 1.0)
	_door_wall_z(Z1 + 0.1, -11, 11, 24.0, 0.0, 6.0, 5.5, 1.5, 0.4)
	_box(Vector3(0, 13.5, Z0), Vector3(23, 24, 1.2))
	_vault(Transform3D(Basis.IDENTITY, Vector3(0, 0, mid)), 22.0, 13.5, length, false, 5)
	_clad(Vector3(-10.4, 1.5, mid), length, 11.8, PI * 0.5, [[mid + 45.3, 3.2, 4.0], [mid + 58.5, 3.2, 4.0], [mid + 71.7, 3.2, 4.0]])
	_clad(Vector3(10.4, 1.5, mid), length, 5.9, -PI * 0.5, [[-58.0 - mid, 4.0, 4.0]])
	_clad(Vector3(10.4, UP, mid), length, 5.3, -PI * 0.5, [[-71.0 - mid, 3.0, 4.0]])
	_clad(Vector3(0, 1.5, Z0 + 0.6), 21.0, 12.0)
	_clad(Vector3(0, 1.5, Z1 - 0.1), 21.0, 12.0, PI, [[0.0, 6.0, 7.0]])
	_surround(Vector3(0, 1.5, Z1 - 0.1), 6.0, 7.3, PI)
	for z in [-45.3, -58.5, -71.7]:
		_surround(Vector3(-10.4, 1.5, z), 3.2, 4.76, PI * 0.5)
		_surround(Vector3(-11.4, 1.5, z), 3.2, 4.76, -PI * 0.5)
	_surround(Vector3(10.4, 1.5, -58.0), 4.0, 4.4, -PI * 0.5)
	_surround(Vector3(10.4, UP, -71.0), 3.0, 4.0, -PI * 0.5)

	# the east gallery and the stair up to it
	_box(Vector3(8.3, UP - 0.28, (Z0 - 54.0) * 0.5), Vector3(4.4, 0.5, -54.0 - Z0), FLOOR)
	for i in 5:
		_piece("ruined_floor", "", Vector3(8.3, UP - 0.34, -56.1 - i * 4.2), Vector3(4.4, 0.36, 4.2), PI * (i % 2))
	for z in [-54.6, -62.2, -68.4]:
		_pillar(Vector3(6.5, 1.5, z), UP - 2.0, 1.15)
	_corbels(Vector3(6.4, UP - 0.7, -54.6), Vector3(6.4, UP - 0.7, -74.4), 2.0)
	_railing(Vector3(6.3, UP, -54.2), Vector3(6.3, UP, Z0 + 0.8))
	_flight(Vector3(8.4, 1.5, -41.0), Vector3(8.4, UP, -54.0), 3.6)
	_stair_rail(Vector3(6.45, 1.5, -41.0), Vector3(6.45, UP, -54.0))
	_pillar(Vector3(6.45, 1.5, -40.3), 2.2, 0.8)
	_upper_room(UP)

	# the west side: heavy pillars at uneven spacing, one fallen; buttresses, hearth, banners
	_pillar(Vector3(-6.4, 1.5, -40.6), 11.8, 1.9)
	_pillar(Vector3(-6.4, 1.5, -63.6), 11.8, 1.9)
	_pillar(Vector3(-6.4, 1.5, -52.2), 3.4, 1.9)
	_piece("fallen_ruins", "", Vector3(-4.6, 1.4, -51.0), Vector3(3.0, 1.4, 2.4), 0.4)
	_buttress(Vector3(-10.4, 1.5, -39.4), 10.0, PI * 0.5)
	_buttress(Vector3(-10.4, 1.5, -52.2), 10.0, PI * 0.5, 2.4)
	_stone(Vector3(-9.7, 1.5, -65.1), Vector3(1.4, 4.4, 4.4))
	_box(Vector3(-8.95, 3.0, -65.1), Vector3(0.2, 3.0, 2.8), DARK, false)
	_box(Vector3(-9.6, 6.15, -65.1), Vector3(2.0, 0.5, 5.2), TRIM, false)
	_stone(Vector3(-10.0, 6.4, -65.1), Vector3(0.9, 6.0, 2.6), 0.0, false)
	_flame(Vector3(-8.7, 2.1, -65.1), 3.0, 14.0, 3.2)
	for z in [-49.0, -55.4]:
		_banner(Vector3(-10.15, 11.8, z), PI * 0.5, 1.8, 6.0)
	_banner(Vector3(-5.4, 11.5, Z0 + 0.85), 0.0, 2.2, 7.0)
	_torch(Vector3(-10.15, 4.0, -42.6), PI * 0.5)
	_torch(Vector3(-10.15, 4.0, -55.4), PI * 0.5)
	_model("guardian_statue", Vector3(-8.9, 1.5, -37.4), 6.5, PI * 0.5)
	for z in [-47.0, -60.0]:
		_hanging(Vector3(-1.5, 8.5, z), 18.5, 15.0, 2.4)

	# the dais, climbed from the front and from a side flight on the west
	_flight(Vector3(0.8, 1.5, -66.5), Vector3(0.8, 2.7, -69.0), 6.4)
	_floor(-5.8, 5.8, Z0, -69.0, 2.7, TRIM)
	_flight(Vector3(-8.4, 1.5, -72.4), Vector3(-5.8, 2.7, -72.4), 3.0)
	_flight(Vector3(0, 2.7, -70.4), Vector3(0, 3.5, -71.6), 5.2)
	_floor(-3.4, 3.4, Z0, -71.6, 3.5, TRIM)
	_throne(Vector3(0, 3.5, -73.4))
	_model("guardian_statue", Vector3(-4.4, 2.7, -73.0), 8.5, 0.0)
	_pillar(Vector3(4.4, 2.7, -73.2), 9.0, 1.4)
	_model("stone_urn", Vector3(5.0, 2.7, -70.2), 1.6)
	_fire(Vector3(-2.7, 3.5, -72.0), 12.0, 2.8)
	_fire(Vector3(3.6, 2.7, -70.0), 12.0, 2.4)
	_clad(Vector3(0, 13.5, Z0 + 0.6), 21.0, 10.0)
	_rubble(Vector3(-8.6, 1.5, -48.6), 1.3, 10)
	_rubble(Vector3(3.8, 1.5, -48.0), 1.1, 6)


func _throne(at: Vector3) -> void:
	_piece("stone_altar", "", at, Vector3(2.8, 1.3, 1.9))
	_collider(at + Vector3(0, 0.65, 0), Vector3(2.8, 1.3, 1.9))
	_piece("stone_wall", "", at + Vector3(0, 0, -0.85), Vector3(3.2, 6.2, 0.6))
	_piece("stone_wall", "", at + Vector3(0, 6.1, -0.85), Vector3(2.0, 1.6, 0.55))
	for x in [-1.9, 1.9]:
		_piece("ruined_pillar", "", at + Vector3(x, 0, 0.1), Vector3(0.9, 2.3, 1.7))
		_piece("ruined_pillar", "", at + Vector3(x, 0, -0.85), Vector3(0.75, 7.0, 0.75))
		_piece("stone_bowl", "", at + Vector3(x, 7.0, -0.85), Vector3(0.9, 0.55, 0.9))
		_flame(at + Vector3(x, 7.7, -0.85), 0.8, 7.0, 1.2)


## The chamber above, reached from the gallery.
func _upper_room(floor_y: float) -> void:
	_floor(11.4, 22.0, -76.0, -66.8, floor_y)
	_floor(10.4, 11.4, -73.0, -69.0, floor_y)
	_box(Vector3(16.7, floor_y + 3.0, -76.3), Vector3(11.6, 6.0, 0.6))
	_box(Vector3(16.7, floor_y + 3.0, -66.6), Vector3(11.6, 6.0, 0.6))
	_box(Vector3(22.4, floor_y + 3.0, -71.4), Vector3(0.8, 6.0, 10.4))
	_box(Vector3(16.7, floor_y + 6.3, -71.4), Vector3(11.8, 0.6, 10.4), STONE, false)
	_clad(Vector3(16.7, floor_y, -76.0), 10.6, 6.0)
	_clad(Vector3(16.7, floor_y, -66.9), 10.6, 6.0, PI)
	_clad(Vector3(22.0, floor_y, -71.45), 9.1, 6.0, -PI * 0.5)
	_clad(Vector3(11.4, floor_y, -71.45), 9.1, 6.0, PI * 0.5, [[-0.45, 3.0, 4.0]])
	for x in [14.0, 18.5]:
		_box(Vector3(x, floor_y + 5.75, -71.4), Vector3(0.6, 0.5, 9.4), TRIM, false)
	_model("stone_table", Vector3(18.0, floor_y, -72.0), 1.1, PI * 0.5)
	_model("stone_bench", Vector3(16.4, floor_y, -72.0), 0.6, PI * 0.5)
	_model("stone_chest", Vector3(21.0, floor_y, -68.4), 1.1, -PI * 0.5)
	_model("stone_jar", Vector3(21.2, floor_y, -75.0), 1.6)
	_model("stone_jar", Vector3(19.8, floor_y, -75.3), 1.2)
	_banner(Vector3(21.7, floor_y + 5.0, -72.0), -PI * 0.5, 2.2, 3.6)
	_torch(Vector3(16.0, floor_y + 1.8, -75.7), 0.0, 9.0, 2.0)
	_rubble(Vector3(13.2, floor_y, -68.2), 0.8, 6)


## Walls and ceiling of a room west of the hall; the doorway side is at x = -11.4.
func _room(x0: float, z0: float, z1: float, floor_y: float, ceiling: float, door_z: float) -> void:
	var w := -11.4 - x0
	var cx := (x0 - 11.4) * 0.5
	var cz := (z0 + z1) * 0.5
	var h := ceiling - floor_y
	_box(Vector3(x0 - 0.5, floor_y + h * 0.5, cz), Vector3(1.0, h, z1 - z0 + 0.6))
	for z in [z0 - 0.15, z1 + 0.15]:
		_box(Vector3(cx, floor_y + h * 0.5, z), Vector3(w, h, 0.3))
	_box(Vector3(cx, ceiling + 0.4, cz), Vector3(w + 1.2, 0.8, z1 - z0 + 0.6), STONE, false)
	if floor_y < 1.5:   # close the gap under the hall wall of a sunken room
		var under := 1.5 - floor_y
		for part in [[z0, door_z - 1.7], [door_z + 1.7, z1]]:
			_box(Vector3(-10.9, floor_y + under * 0.5, (part[0] + part[1]) * 0.5), Vector3(1.0, under, part[1] - part[0]))
	_clad(Vector3(x0, floor_y, cz), z1 - z0, h, PI * 0.5)
	_clad(Vector3(cx, floor_y, z0), w, h)
	_clad(Vector3(cx, floor_y, z1), w, h, PI)
	_clad(Vector3(-11.4, floor_y, cz), z1 - z0, h, -PI * 0.5, [[door_z - cz, 3.2, 6.6 - floor_y]])
	for i in int(w / 4.5):
		var x := x0 + 3.0 + i * 4.5
		_box(Vector3(x, ceiling - 0.35, cz), Vector3(0.7, 0.7, z1 - z0), TRIM, false)
		for z in [z0 + 0.4, z1 - 0.4]:
			_box(Vector3(x, ceiling - 0.95, z), Vector3(0.6, 0.5, 0.8), TRIM, false)


## Three unlike rooms west of the hall: a sunken forge, a long high feast hall with a raised end, a small low treasury.
func _side_rooms() -> void:
	# forge, a few steps down
	_room(-26.0, -50.9, -37.6, -0.3, 8.0, -45.3)
	_floor(-26.0, -14.2, -50.9, -37.6, -0.3, FLOOR, "cobblestone_floor_tile")
	_floor(-14.2, -11.4, -50.9, -47.0, -0.3, FLOOR, "cobblestone_floor_tile")
	_floor(-14.2, -11.4, -43.6, -37.6, -0.3, FLOOR, "cobblestone_floor_tile")
	_floor(-11.4, -11.0, -47.0, -43.6, 1.5)
	_flight(Vector3(-14.2, -0.3, -45.3), Vector3(-11.4, 1.5, -45.3), 3.4)
	_piece("stone_fire_pit", "", Vector3(-22.5, -0.3, -44.0), Vector3(3.4, 1.2, 3.4))
	_collider(Vector3(-22.5, 0.3, -44.0), Vector3(3.0, 1.2, 3.0))
	_flame(Vector3(-22.5, 1.1, -44.0), 2.4, 14.0, 3.4)
	_stone(Vector3(-22.5, 4.4, -44.0), Vector3(3.2, 3.6, 3.2), 0.0, false)
	_model("stone_workbench_anvil", Vector3(-18.0, -0.3, -40.6), 1.5, 0.3)
	_model("stone_workbench_anvil", Vector3(-20.0, -0.3, -48.6), 1.5, 2.8)
	for z in [-39.0, -40.5]:
		_model("stone_barrel", Vector3(-25.0, -0.3, z), 1.3)
	_model("stone_barrel", Vector3(-23.6, -0.3, -38.8), 1.0, 1.1)
	_stone(Vector3(-25.0, -0.3, -49.4), Vector3(2.0, 1.2, 2.6))
	_torch(Vector3(-18.0, 2.2, -50.7), 0.0)
	_rubble(Vector3(-14.5, -0.3, -49.3), 1.0, 7)
	# feast hall
	_room(-31.0, -64.9, -51.5, 1.5, 11.5, -58.5)
	_floor(-26.0, -11.0, -64.9, -51.5, 1.5)
	_floor(-31.0, -26.0, -64.9, -51.5, 2.7)
	_flight(Vector3(-24.0, 1.5, -58.5), Vector3(-26.0, 2.7, -58.5), 7.0)
	_model("stone_table", Vector3(-29.0, 2.7, -58.2), 1.2, PI * 0.5)
	_model("stone_bench", Vector3(-30.2, 2.7, -58.2), 0.7, PI * 0.5)
	for x in [-21.5, -17.0]:
		_model("stone_table", Vector3(x, 1.5, -55.0), 1.1)
		_model("stone_bench", Vector3(x, 1.5, -53.5), 0.6)
		_model("stone_bench", Vector3(x, 1.5, -56.5), 0.6)
	for x in [-23.0, -16.0]:
		_pillar(Vector3(x, 1.5, -62.0), 10.0, 1.2)
	_hanging(Vector3(-27.5, 7.2, -58.2), 11.5, 14.0, 2.6)
	_hanging(Vector3(-18.0, 8.0, -57.0), 11.5, 13.0, 2.0)
	_banner(Vector3(-30.7, 10.0, -54.5), PI * 0.5, 2.0, 5.5)
	_banner(Vector3(-30.7, 10.0, -62.0), PI * 0.5, 2.0, 5.5)
	_model("stone_jar", Vector3(-29.8, 2.7, -63.6), 1.7)
	_model("stone_urn", Vector3(-29.8, 2.7, -52.8), 1.5)
	_model("stone_barrel", Vector3(-13.0, 1.5, -63.6), 1.3)
	_piece("fallen_ruins", "", Vector3(-19.5, 1.4, -62.6), Vector3(2.8, 1.3, 2.2), 1.9)
	_torch(Vector3(-13.5, 4.0, -51.7), PI)
	# treasury
	_room(-20.0, -75.0, -65.5, 1.5, 7.0, -71.7)
	_floor(-20.0, -11.0, -75.0, -65.5, 1.5)
	for z in [-67.2, -70.4]:
		_model("stone_chest", Vector3(-18.9, 1.5, z), 1.2, PI * 0.5)
		_gold(Vector3(-17.2, 1.5, z - 0.9), 40)
	_model("open_stone_chest", Vector3(-15.0, 1.5, -73.8), 1.3, 0.2)
	_gold(Vector3(-14.6, 1.5, -72.6), 55)
	_model("stone_pedestal", Vector3(-18.6, 1.5, -73.6), 1.4)
	_model("stone_jar", Vector3(-12.6, 1.5, -66.6), 1.4)
	_torch(Vector3(-19.8, 3.6, -68.8), PI * 0.5, 10.0, 2.0)


func _gold(at: Vector3, count: int) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.56, 0.18)
	m.metallic = 0.85
	m.roughness = 0.35
	var coin := CylinderMesh.new()
	coin.top_radius = 0.11
	coin.bottom_radius = 0.11
	coin.height = 0.05
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = coin
		mi.material_override = m
		var r := rng.randf() * 0.8
		var a := rng.randf() * TAU
		mi.position = at + Vector3(cos(a) * r, 0.03 + (0.8 - r) * 0.3 * rng.randf(), sin(a) * r)
		mi.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
		add_child(mi)


## Religious side wing off the hall's east wall: a colonnade on one side, tombs in deep bays on the other.
func _sanctuary() -> void:
	const X0 := 11.4
	const X1 := 36.0
	var mid := (X0 + X1) * 0.5
	var length := X1 - X0
	_floor(X0, X1, -66, -50, 1.5)
	_box(Vector3(mid, 9.5, -66.3), Vector3(length, 16, 0.6))
	_box(Vector3(mid, 9.5, -49.5), Vector3(length, 16, 1.0))
	_door_wall_x(X0 + 0.2, -66, -50, 22.0, -58.0, 4.0, 4.5, 1.5, 0.4, true)
	_door_wall_x(X1, -66, -50, 22.0, -58.0, 3.4, 4.0, 1.5, 1.2, true)
	_vault(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(mid, 0, -58)), 16.0, 8.5, length, true, 5)
	for i in 5:
		var x := X0 + 2.0 + i * 5.0
		_pillar(Vector3(x, 1.5, -53.0), 8.0, 0.85)
		if i < 4:
			_arch(Transform3D(Basis.IDENTITY, Vector3(x + 2.5, 1.5, -53.0)), 5.0, 8.0, 12.6, 0.6, true)
	for x in [15.5, 22.5, 29.5]:
		_buttress(Vector3(x - 3.4, 1.5, -66.0), 9.0, 0.0, 1.2)
		_piece("stone_sarcophagus", "", Vector3(x, 1.5, -64.4), Vector3(3.0, 1.8, 1.6))
		_collider(Vector3(x, 2.4, -64.4), Vector3(3.0, 1.8, 1.6))
		_arch(Transform3D(Basis.IDENTITY, Vector3(x, 1.5, -65.7)), 3.6, 4.0, 8.0, 0.6, true, TRIM)
		_torch(Vector3(x + 2.2, 3.0, -65.9), 0.0, 7.0, 1.2)
	for x in [19.0, 29.0]:
		_fire(Vector3(x, 1.5, -51.4), 10.0, 1.8)
	for z in [-62.2, -53.8]:
		_box(Vector3(X1 - 0.65, 3.9, z), Vector3(0.2, 4.0, 1.6), DARK, false)
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X1 - 0.75, 1.5, z)), 1.6, 4.4, 6.4, 0.3, true, TRIM)
		_box(Vector3(X1 - 1.1, 3.4, z), Vector3(0.7, 2.6, 0.8), TRIM)
		_box(Vector3(X1 - 1.1, 5.0, z), Vector3(0.45, 0.55, 0.45), TRIM, false)
	for z in [-61.0, -58.0, -55.0]:
		_box(Vector3(X1 - 0.65, 12.5, z), Vector3(0.2, 5.0, 1.4), DARK, false)
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X1 - 0.8, 10.0, z)), 1.4, 5.0, 6.8, 0.35, true, TRIM)
	for x in [14.5, 19.5, 24.5, 29.5, 34.0]:
		_box(Vector3(x, 6.0, -50.4), Vector3(0.9, 9.0, 0.7), TRIM)
	_frieze(Vector3(X0 + 0.5, 7.6, -50.4), Vector3(X1 - 0.5, 7.6, -50.4), 1.0, 0.45)
	_rubble(Vector3(32.5, 1.5, -52.0), 1.2, 8)


## Small fully enclosed room behind the sanctuary: stepped dais, altar, standing figures.
func _chamber() -> void:
	const X0 := 36.6
	const X1 := 52.0
	var mid := (X0 + X1) * 0.5
	_floor(36.0, X1, -66, -50, 1.5)
	for z in [-66.5, -49.5]:
		_box(Vector3(mid, 6.0, z), Vector3(X1 - X0, 9, 1.0))
	_box(Vector3(X1 + 0.5, 6.0, -58), Vector3(1.0, 9, 18))
	_box(Vector3(mid, 10.9, -58), Vector3(X1 - X0 + 1.2, 0.8, 17), STONE, false)
	for i in 3:
		var s := 7.0 - i * 1.4
		_box(Vector3(46, 1.5 + 0.13 + i * 0.26, -59.5), Vector3(s, 0.26, s), TRIM, i == 0)
	_piece("stone_altar", "", Vector3(46, 2.28, -59.5), Vector3(1.6, 1.4, 2.8))
	_collider(Vector3(46, 3.0, -59.5), Vector3(1.6, 1.4, 2.8))
	_model("guardian_statue", Vector3(50.4, 1.5, -61.5), 7.0, -PI * 0.5)
	_buttress(Vector3(43.0, 1.5, -50.0), 8.0, PI, 1.6)
	_piece("stone_sarcophagus", "", Vector3(48.0, 1.5, -51.6), Vector3(3.0, 1.8, 1.6), PI)
	_pillar(Vector3(38.4, 1.5, -64.6), 8.8, 1.3)
	_pillar(Vector3(38.4, 1.5, -51.4), 4.0, 1.3)
	_pillar(Vector3(50.6, 1.5, -64.6), 8.8, 1.3)
	_clad(Vector3(mid, 1.5, -66.0), X1 - X0, 8.8)
	_clad(Vector3(mid, 1.5, -50.0), X1 - X0, 8.8, PI)
	_clad(Vector3(X1, 1.5, -58.0), 16.0, 8.8, -PI * 0.5)
	_clad(Vector3(X0, 1.5, -58.0), 16.0, 8.8, PI * 0.5, [[0.0, 3.4, 5.0]])
	_banner(Vector3(51.7, 9.4, -54.5), -PI * 0.5, 2.0, 5.0)
	_rubble(Vector3(39.5, 1.5, -52.4), 1.2, 9)
	_fire(Vector3(43.2, 1.5, -56.0), 9.0, 2.0)
	_fire(Vector3(48.6, 1.5, -64.0), 9.0, 2.0)


## Presses everything built so far down to HEIGHT. Colliders become convex hulls of their squashed corners,
## because physics shapes cannot be scaled unevenly.
func _lower() -> void:
	var squash := Transform3D(Basis.from_scale(Vector3(1, HEIGHT, 1)), Vector3.ZERO)
	for node in get_children():
		if node is StaticBody3D:
			var shape := node.get_child(0) as CollisionShape3D
			var half: Vector3 = (shape.shape as BoxShape3D).size * 0.5
			var xf: Transform3D = squash * (node as StaticBody3D).transform
			var points := PackedVector3Array()
			for i in 8:
				points.append(xf * Vector3(half.x if i & 1 else -half.x, half.y if i & 2 else -half.y, half.z if i & 4 else -half.z))
			var hull := ConvexPolygonShape3D.new()
			hull.points = points
			shape.shape = hull
			(node as StaticBody3D).transform = Transform3D.IDENTITY
		elif node is OmniLight3D or node is SpotLight3D:
			node.position.y *= HEIGHT
		elif node is Node3D and not node is DirectionalLight3D:
			if node.has_meta("floor"):
				node.position.y += float(node.get_meta("floor")) * (HEIGHT - 1.0)
			else:
				node.transform = squash * node.transform


var _noise := FastNoiseLite.new()
var _rock_mat: ShaderMaterial


## Height of the cave roof: highest over the middle, coming down towards the sides and behind the way in.
func _roof_at(x: float, z: float) -> float:
	var h := 22.5 + _noise.get_noise_2d(x * 3.0, z * 3.0) * 6.0 - maxf(absf(x) - 18.0, 0.0) * 0.5 - maxf(z - 30.0, 0.0) * 0.35
	return maxf(h, 23.0) if _over_buildings(x, z) else h


func _over_buildings(x: float, z: float) -> bool:
	return absf(x) < 22.0 and (z < -27.0 or (z > -1.0 and z < 14.0) or absf(x) > 11.0 and z < 6.0)


## A lumpy rock turned around a vertical axis: `rings` are [height, radius] from the bottom up.
func _lathe(at: Vector3, rings: Array, rough := 0.3, solid := false, squeeze := 1.0) -> void:
	var around := 22
	var points := []
	for ring in rings:
		var row := []
		for j in around:
			var a := TAU * j / around
			var p := Vector3(cos(a) * ring[1], ring[0], sin(a) * ring[1] * squeeze)
			var w := at + p
			# lumps, sharp breaks and upright flutes
			var n := _noise.get_noise_3dv(w * 9.0) + 0.5 * _noise.get_noise_3dv(w * 27.0)
			n += 0.7 * (0.35 - absf(_noise.get_noise_3dv(Vector3(w.x * 22.0, w.y * 5.0, w.z * 22.0))))
			row.append(at + Vector3(p.x * (1.0 + rough * 2.0 * n), p.y + n * rough * minf(ring[1], 2.0), p.z * (1.0 + rough * 2.0 * n)))
		points.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)   # faceted, so the rock breaks into planes
	for i in rings.size() - 1:
		for j in around:
			_quad(st, points[i][j], points[i][(j + 1) % around], points[i + 1][(j + 1) % around], points[i + 1][j])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _rock_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if solid:
		mi.create_trimesh_collision()


func _boulder(at: Vector3, size: Vector3, solid := false, rough := 0.28) -> void:
	var rings := []
	for i in 11:
		var t := PI * i / 10.0
		rings.append([-cos(t) * size.y * 0.5, maxf(sin(t) * size.x * 0.5, 0.05)])
	_lathe(at, rings, rough, solid, size.z / size.x)


## Hanging from `top`, flaring where it grows out of the rock.
func _stalactite(top: Vector3, length: float, radius: float) -> void:
	_lathe(top, [[-length, 0.04], [-length * 0.75, radius * 0.25], [-length * 0.45, radius * 0.5], [-length * 0.18, radius * 0.9], [0.0, radius * 1.6], [0.8, radius * 2.0]], 0.2)


func _stalagmite(at: Vector3, length: float, radius: float) -> void:
	_lathe(at, [[-0.4, radius * 1.9], [length * 0.12, radius * 1.2], [length * 0.4, radius * 0.7], [length * 0.75, radius * 0.35], [length, 0.05]], 0.22, true)


## Roof and floor grown together.
func _rock_column(at: Vector3, radius: float) -> void:
	var top := _roof_at(at.x, at.z) + 2.0
	var rings := []
	for i in 22:
		var t := i / 21.0
		var y := lerpf(at.y, top, t)
		var flare := pow(absf(t - 0.55) * 2.0, 3.0)
		rings.append([y - at.y, radius * (1.0 + flare * 1.6)])
	_lathe(at, rings, 0.24, true)
	if at.y > -5.0:
		_skirt(Vector3(at.x, 0.0, at.z), radius * 2.4, rng_skirt)


var rng_skirt := RandomNumberGenerator.new()


## Loose broken rock lying where the rock meets the paving.
func _skirt(at: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf() * 0.4
		var s := rng.randf_range(0.35, 1.5)
		_boulder(at + Vector3(cos(a), 0, sin(a)) * radius * rng.randf_range(0.8, 1.25), Vector3(s, s * 0.55, s * 0.9))


## Dressed stones tumbled out of the broken edge, lying on the floor in front of the rock.
func _fallen_blocks(centre: Vector3, radii: Vector3, rng: RandomNumberGenerator) -> void:
	var inward := -signf(centre.x)   # towards the middle of the building
	var level := 1.2 if centre.z < -45.0 else 0.0
	for i in 30:
		var at := Vector3(centre.x + inward * (radii.x * rng.randf_range(0.75, 1.35)), level, centre.z + rng.randf_range(-1.0, 1.0) * (radii.z + 1.0))
		if centre.z < -45.0:
			at.z = clampf(at.z, -65.5, -50.5)
		elif centre.z < -25.0:
			at.z = maxf(at.z, -32.8)
		var s := rng.randf_range(0.3, 0.9)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(s * 1.5, s * 0.75, s)
		mi.mesh = bm
		mi.material_override = _mat(STONE.darkened(rng.randf_range(0.0, 0.3)))
		mi.position = at + Vector3(0, s * 0.3, 0)
		mi.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		add_child(mi)


## Cold daylight falling through a crack, as the game draws it.
func _shaft(floor_at: Vector3, height: float, width: float, energy := 5.0, visible_beam := true) -> void:
	var tint := Color(0.55, 0.7, 0.95)
	var cyl := CylinderMesh.new()
	cyl.top_radius = width * 0.35
	cyl.bottom_radius = width
	cyl.height = height
	cyl.radial_segments = 20
	cyl.cap_top = false
	cyl.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = cyl
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/light_shaft.gdshader")
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("strength", 0.14)
	mat.set_shader_parameter("height", height)
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = floor_at + Vector3(0, height * 0.5, 0)
	beam.visible = visible_beam
	add_child(beam)
	var light := SpotLight3D.new()
	light.position = floor_at + Vector3(0, height - 0.5, 0)
	light.rotation_degrees = Vector3(-90, 0, 0)
	light.light_color = tint
	light.light_energy = energy
	light.spot_range = height + 3.0
	light.spot_angle = rad_to_deg(atan(width * 1.6 / height))
	add_child(light)


## The cave and the ruins as one place. Rock touches masonry only at JOINTS; everything else keeps clear.
func _cave_shell() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# the game's cave material, in the grey of the reference pictures
	_rock_mat = CaveWorld.make_material({}, {"floor": [0.25, 0.235, 0.22], "wall": [0.2, 0.2, 0.205], "ceil": [0.13, 0.135, 0.15],
		"accent": [0.55, 0.56, 0.6], "contrast": 0.8, "crack_amount": 0.18, "strata": 0.2, "pattern_scale": 0.16})

	# the roof
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 45:
		for j in 48:
			var corners := []
			for c in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
				var x: float = -45.0 + (i + c.x) * 2.0
				var z: float = -36.0 + (j + c.y) * 2.0
				corners.append(Vector3(x, _roof_at(x, z) + _noise.get_noise_2d(x * 14.0, z * 14.0) * 1.6, z))
			_quad(st, corners[0], corners[1], corners[2], corners[3])
	st.generate_normals()
	var roof := MeshInstance3D.new()
	roof.mesh = st.commit()
	roof.material_override = _rock_mat
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roof)
	for i in 120:
		var x := rng.randf_range(-28, 28)
		var z := rng.randf_range(-30, 46)
		var long := pow(rng.randf(), 2.0) * 7.0 + 1.0
		if not _over_buildings(x, z):
			_stalactite(Vector3(x, _roof_at(x, z), z), long, 0.25 + long * 0.11)

	# water far down
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(140, 140)
	water.mesh = plane
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.015, 0.045, 0.06)
	wm.roughness = 0.08
	wm.metallic = 0.4
	water.material_override = wm
	water.position = Vector3(0, -15.0, 0)
	add_child(water)

	# the far walls
	for i in 130:
		var t := float(i) / 130.0 * TAU
		var at := Vector3(cos(t) * rng.randf_range(28, 35), rng.randf_range(-14, 12), 8.0 + sin(t) * rng.randf_range(40, 47))
		if at.z < -26.0 or (at.z < 14.0 and absf(at.x) < 31.0):
			continue
		_boulder(at, Vector3(rng.randf_range(9, 15), rng.randf_range(10, 20), rng.randf_range(9, 15)))
	# the sides of the courtyard, clear of the buildings, and the cliff edge below them
	for side in [-1.0, 1.0]:
		var z := -29.0
		while z < 2.0:
			_boulder(Vector3(side * rng.randf_range(28, 30), rng.randf_range(1, 7), z), Vector3(rng.randf_range(8, 10), rng.randf_range(11, 22), 9))
			_boulder(Vector3(side * rng.randf_range(25, 27), 18.0, z + 2.0), Vector3(9, 10, 9))
			_boulder(Vector3(side * rng.randf_range(21.5, 22.5), -6.0, z), Vector3(4.5, 9.0, 6.5))
			z += 5.5
	# where rock and building meet, and the stone it has brought down
	for i in JOINTS.size():
		var joint: Array = JOINTS[i]
		_boulder(joint[0], joint[1] * 1.85, joint[0].y < 5.0, 0.15)
		if joint[0].y < 5.0:
			_fallen_blocks(joint[0], joint[1], rng)
	for spot in [Vector3(-3, 0, -6), Vector3(5, 0, 24)]:
		for i in 5:
			var p: Vector3 = spot + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-3, 3))
			_stalactite(Vector3(p.x, _roof_at(p.x, p.z), p.z), rng.randf_range(4, 7), rng.randf_range(0.8, 1.4))
	_rock_column(Vector3(-11.5, -0.5, -8.0), 1.0)
	_rock_column(Vector3(-12.5, -15.0, 31.0), 1.8)
	_rock_column(Vector3(12.5, -15.0, 18.0), 1.8)
	_rock_column(Vector3(27.0, -15.0, -9.0), 2.2)
	# cliffs: what the buildings and the way in stand on
	for i in 26:
		var x := -20.0 + i * 1.6
		if absf(x) < 3.0:
			continue
		_boulder(Vector3(x, rng.randf_range(-5.6, -3.4), rng.randf_range(7.5, 9.5)), Vector3(rng.randf_range(3.5, 6.0), rng.randf_range(3.5, 4.6), 3.5))
		_boulder(Vector3(x, rng.randf_range(-13.0, -8.0), rng.randf_range(7.0, 10.5)), Vector3(6.0, 9.0, 5.0))
	for i in 18:
		var t := TAU * i / 18.0
		var at := Vector3(cos(t) * 6.0, rng.randf_range(-6.0, -3.5), 40.0 + sin(t) * 6.0)
		_boulder(at, Vector3(rng.randf_range(4, 6), rng.randf_range(4, 7), rng.randf_range(4, 6)))
		if absf(cos(t)) > 0.8:
			_stalagmite(Vector3(cos(t) * 6.2, 0, 40.0 + sin(t) * 5.0), rng.randf_range(1.2, 3.0), 0.5)

	_shaft(Vector3(-3.0, 0.0, -17.0), _roof_at(-3.0, -17.0), 3.0, 6.0)
	_shaft(Vector3(-18.0, -15.0, 16.0), _roof_at(-18.0, 16.0) + 15.0, 2.2, 6.0)
	_shaft(Vector3(31.0, 1.2, -58.0), 14.0, 2.0, 5.0, false)   # indoors there is no hole to show a beam from
	_shaft(Vector3(46.0, 3.0, -59.5), 5.0, 1.3, 3.0, false)
	# faint cold light along the roof so that the rock reads overhead
	for spot in [Vector2(-14, 40), Vector2(16, 30), Vector2(-18, 14), Vector2(14, 2), Vector2(-8, -12), Vector2(12, -22)]:
		var l := OmniLight3D.new()
		l.position = Vector3(spot.x, _roof_at(spot.x, spot.y) - 7.0, spot.y)
		l.light_color = Color(0.45, 0.6, 0.85)
		l.light_energy = 1.3
		l.omni_range = 18.0
		add_child(l)
