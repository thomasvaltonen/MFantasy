extends Node3D
## Walkable block-out of the new ruins layout, second pass (dwarven, worn, dark) (user 10.12.2026, references docs/plans/world/Ruins/): approach bridge and courtyard
## show the cave, building interiors never do. Angular dwarven openings everywhere, pointed arches only in the sanctuary wing.
## Plain shapes only: judge size, layout and light, not detail. Not part of the game or the export.
## Run: godot --path . debug/ruins_blockout.tscn          (PageUp / PageDown jumps between the parts)
##      godot --path . debug/ruins_blockout.tscn -- --shots <folder>
##      godot --path . debug/ruins_blockout.tscn -- --walk            (walks the route and reports where it stops)

const SLICES := 20
## [name, stand position, look-at point]
const PARTS := [
	["Approach", Vector3(0, 0, 31), Vector3(0, 6, 8)],
	["Courtyard", Vector3(0, 0, 4), Vector3(0, 8, -34)],
	["Throne room", Vector3(0, 1.6, -37), Vector3(0, 7, -74)],
	["Sanctuary", Vector3(13, 1.6, -58), Vector3(34, 7, -58)],
	["Inner chamber", Vector3(38, 1.6, -58), Vector3(50, 3, -58)],
	["Forge", Vector3(-12.5, 1.6, -45.3), Vector3(-22, 2.5, -44)],
	["Feast room", Vector3(-12.5, 1.6, -58.5), Vector3(-22, 2.5, -57)],
	["Treasury", Vector3(-12.5, 1.6, -71.7), Vector3(-22, 2.5, -69)],
]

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
	_approach()
	_courtyard()
	_great_hall()
	_side_rooms()
	_sanctuary()
	_chamber()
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
	var at: Vector3 = PARTS[_part][1]
	var look: Vector3 = PARTS[_part][2]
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
const ROUTE := [Vector2(0, 8), Vector2(0, -20), Vector2(0, -31), Vector2(0, -40), Vector2(0, -58), Vector2(14, -58), Vector2(34, -58), Vector2(40, -58), Vector2(34, -58), Vector2(12, -58), Vector2(0, -45.3), Vector2(-14, -45.3), Vector2(0, -45.3), Vector2(0, -58.5), Vector2(-14, -58.5), Vector2(-8.8, -58.5), Vector2(-8.8, -71.7), Vector2(-14, -71.7), Vector2(-8.8, -71.7), Vector2(-8.8, -64), Vector2(0, -64), Vector2(0, -72.2)]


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
const SHADE := Color(0.55, 0.52, 0.48)   # the kit is delivered light grey; darkened to the mood of the ruins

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
					mats.append(_shaded(mesh.surface_get_material(i)))
				_kit[key] = [mesh, mats]
				break
		scene.free()
	return _kit[key]


func _shaded(source: Material) -> Material:
	var m := source.duplicate() as StandardMaterial3D
	m.albedo_color = SHADE
	return m


## A kit mesh stretched to `size` (width, height, depth) with its bottom centre on `at`; its front faces local +Z.
func _piece(id: String, part: String, at: Vector3, size: Vector3, yaw := 0.0) -> void:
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
			if not open:
				_piece("ruined_wall", part, at + Basis(Vector3.UP, yaw) * Vector3(x, r * rise, 0), Vector3(width / n + 0.04, rise, 0.5), yaw)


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
	for layer in [[0.24, 0.5, Color(1.0, 0.42, 0.08, 0.75), 0.0], [0.13, 0.34, Color(1.0, 0.8, 0.35, 0.95), -0.04]]:
		var flame := MeshInstance3D.new()
		var drop := SphereMesh.new()
		drop.radius = layer[0]
		drop.height = layer[1]
		drop.radial_segments = 8
		drop.rings = 5
		flame.mesh = drop
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.albedo_color = layer[2]
		flame.material_override = fm
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = at + Vector3(0, 1.38 + layer[3], 0)
		add_child(flame)
	var l := OmniLight3D.new()
	l.position = at + Vector3(0, 2.1, 0)
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = energy * 1.15
	l.shadow_enabled = range_m > 11.0
	l.omni_range = range_m
	add_child(l)


# --- building blocks ---------------------------------------------------------

func _box(at: Vector3, size: Vector3, tone := STONE, solid := true, yaw := 0.0) -> void:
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
func _floor(x0: float, x1: float, z0: float, z1: float, top := 0.0, tone := FLOOR) -> void:
	_box(Vector3((x0 + x1) * 0.5, top - 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, 1.0, z1 - z0), tone)
	if tone != FLOOR:
		return
	var nx := maxi(roundi((x1 - x0) / 4.2), 1)
	var nz := maxi(roundi((z1 - z0) / 4.2), 1)
	for i in nx:
		for j in nz:
			var spot := Vector3(x0 + (i + 0.5) * (x1 - x0) / nx, top - 0.47 + 0.004 * ((i + j) % 2), z0 + (j + 0.5) * (z1 - z0) / nz)
			_piece("ruined_floor", "", spot, Vector3((x1 - x0) / nx, 0.5, (z1 - z0) / nz), PI * ((i * 3 + j) % 2))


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


func _railing(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var mid := (from + to) * 0.5
	_box(mid + Vector3(0, 1.0, 0), Vector3(d.length(), 0.18, 0.35), TRIM, false, yaw)
	_collider(mid + Vector3(0, 0.55, 0), Vector3(d.length(), 1.1, 0.3), Vector3(0, yaw, 0))
	var n := int(d.length() / 0.9)
	for i in n + 1:
		_box(from.lerp(to, float(i) / maxi(n, 1)) + Vector3(0, 0.5, 0), Vector3(0.22, 1.0, 0.22), STONE, false)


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


# --- the parts ---------------------------------------------------------------

func _approach() -> void:
	_floor(-7, 7, 34, 46, 0.0, ROCK)
	_floor(-3.5, 3.5, 7, 34)
	for x in [-3.3, 3.3]:
		_railing(Vector3(x, 0, 34), Vector3(x, 0, 8))
	for z in [14.0, 22.0, 30.0]:
		_box(Vector3(0, -11, z), Vector3(5.0, 20, 1.6))
	for z in [18.0, 26.0]:
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -7.0, z)), 6.4, 0.0, 6.0, 5.0)
	_fire(Vector3(-2.4, 0, 33), 9.0)
	_fire(Vector3(2.4, 0, 33), 9.0)
	# the gate
	_door_wall_z(7.0, -16, 16, 17.0, 0.0, 7.0, 8.0, 0.0, 2.4)
	for x in [-12.5, 12.5]:
		_box(Vector3(x, 11, 7.6), Vector3(6, 22, 4.5))
		_box(Vector3(x, 22.4, 7.6), Vector3(7, 0.8, 5.5), TRIM, false)
	_box(Vector3(0, 17.3, 7.0), Vector3(34, 0.7, 3.4), TRIM, false)
	for x in [-5.0, 5.0]:
		_fire(Vector3(x, 0, 9.6), 12.0, 2.8)
	_clad(Vector3(0, 0, 8.2), 19.0, 17.0, 0.0, [[0.0, 7.0, 11.0]])
	_clad(Vector3(0, 0, 5.8), 32.0, 17.0, PI, [[0.0, 7.0, 11.0]])
	for x in [-12.5, 12.5]:
		_clad(Vector3(x, 0, 9.86), 6.0, 22.0)
	_surround(Vector3(0, 0, 8.2), 7.0, 10.1)
	_surround(Vector3(0, 0, 5.8), 7.0, 10.1, PI)
	for x in [-7.6, 7.6]:
		_model("guardian_statue", Vector3(x, 0, 10.4), 7.5, 0.0)
	_rubble(Vector3(-9.0, 0, 11.0), 2.5, 14)
	_rubble(Vector3(2.4, 0, 20.0), 0.7, 5)


func _courtyard() -> void:
	_floor(-19, 19, -34, 7)
	for side in [-1.0, 1.0]:
		var face := Basis(Vector3.UP, -side * PI * 0.5)
		_front(Transform3D(face, Vector3(side * 17.0, 0, -4.0)), 14.4, 10.5)
		_front(Transform3D(face, Vector3(side * 17.0, 0, -22.0)), 18.0, 14.5)
		_box(Vector3(side * 19.5, 11, -32.0), Vector3(5, 22, 5))
		_box(Vector3(side * 19.5, 22.5, -32.0), Vector3(6, 1, 6), TRIM, false)
		_fire(Vector3(side * 8.0, 0, -8.0), 13.0)
		for z in [-4.0, -22.0]:
			_fire(Vector3(side * 17.6, 0, z), 10.0, 1.3)
		_fire(Vector3(side * 8.0, 1.5, -30.5), 13.0, 3.0)
	# the main building: steps up to a tall front
	_stairs(-9, 9, -25.0, -30.0, 0.0, 1.5)
	_floor(-12, 12, -34, -30, 1.5)
	_door_wall_z(-34.7, -17, 17, 20.0, 0.0, 6.0, 7.0, 0.0)
	_clad(Vector3(0, 0, -34.0), 34.0, 12.7, 0.0, [[0.0, 6.0, 9.0]])
	_surround(Vector3(0, 1.5, -34.0), 6.0, 7.3)
	_stub(Vector3(-13.0, 0, -16.0), 4.6, 0.35)
	_stub(Vector3(13.8, 0, -2.0), 3.6, -2.7)
	_stub(Vector3(10.0, 0, -19.5), 2.6, -0.5)
	for x in [-14.0, -9.0, -5.0, 5.0, 9.0, 14.0]:
		_column(Vector3(x, 1.5 if absf(x) < 12.0 else 0.0, -33.2), 11.0, 0.7)
	_box(Vector3(0, 13.2, -33.2), Vector3(32, 1.0, 2.2), TRIM, false)
	for x in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		_box(Vector3(x, 16.0, -33.95), Vector3(1.8, 3.0, 0.2), DARK, false)
		_arch(Transform3D(Basis.IDENTITY, Vector3(x, 14.5, -33.8)), 1.8, 3.0, 4.6, 0.4, false, TRIM)
	_box(Vector3(0, 20.4, -34.2), Vector3(35, 0.8, 2.6), TRIM, false)
	_frieze(Vector3(-17, 18.6, -33.9), Vector3(17, 18.6, -33.9), 1.6)
	for x in [-7.2, 7.2]:
		_model("guardian_statue", Vector3(x, 1.5, -31.6), 9.0, 0.0)
	for spot in [Vector3(-13.5, 0, -12.0), Vector3(13.0, 0, -27.0), Vector3(-12.0, 0, 2.5), Vector3(11.0, 0, 3.5), Vector3(-13.0, 1.5, -32.0)]:
		_rubble(spot, 2.6, 16)
	_model("broken_stone_pillar", Vector3(-9.5, 0, -17.0), 3.2, 0.7)
	_model("broken_stone_pillar", Vector3(10.5, 0, -12.5), 2.4, 2.4)


## Throne room: a tall middle aisle under an angular vault, pillars and upper galleries at the sides, the throne on a high dais.
func _great_hall() -> void:
	const Z0 := -75.0
	const Z1 := -35.4
	var mid := (Z0 + Z1) * 0.5
	var length := Z1 - Z0
	_floor(-11, 11.6, Z0, -34.0, 1.5)
	_door_wall_x(-10.9, Z0, -63.5, 20.0, -71.7, 3.2, 3.8, 1.5, 1.0)
	_door_wall_x(-10.9, -63.5, -50.5, 20.0, -58.5, 3.2, 3.8, 1.5, 1.0)
	_door_wall_x(-10.9, -50.5, Z1, 20.0, -45.3, 3.2, 3.8, 1.5, 1.0)
	_door_wall_x(10.9, Z0, Z1, 20.0, -58.0, 4.0, 4.5, 1.5)
	_door_wall_z(Z1 + 0.1, -11, 11, 24.0, 0.0, 6.0, 5.5, 1.5, 0.4)
	_box(Vector3(0, 13.5, Z0), Vector3(23, 24, 1.2))
	_vault(Transform3D(Basis.IDENTITY, Vector3(0, 0, mid)), 22.0, 13.5, length, false, 6)
	for side in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side * 6.5, 1.5, mid))
		_arcade(xf, 6, length / 6.0, 5.2, 8.9, 0.6)
		_box(Vector3(side * 8.5, 10.6, mid), Vector3(4.2, 0.5, length), FLOOR, false)
		_railing(Vector3(side * 6.4, 10.8, Z0 + 0.6), Vector3(side * 6.4, 10.8, Z1 - 0.6))
		for i in 7:
			_column(Vector3(side * 6.5, 10.8, Z0 + i * length / 6.0), 3.6, 0.35)
		for z in [-44.0, -66.0]:
			_fire(Vector3(side * 4.6, 1.5, z), 14.0, 2.6)
		_fire(Vector3(side * 9.4, 1.5, -52.0), 9.0, 1.4)
	_stairs(-4, 4, -66.5, -69.0, 1.5, 2.7)
	_floor(-5.8, 5.8, Z0, -69.0, 2.7, TRIM)
	_stairs(-2.6, 2.6, -70.4, -71.6, 2.7, 3.5)
	_floor(-3.4, 3.4, Z0, -71.6, 3.5, TRIM)
	# the throne
	_box(Vector3(0, 4.3, -73.2), Vector3(2.6, 1.6, 1.8), CARVED)
	_box(Vector3(0, 7.2, -74.0), Vector3(3.2, 6.0, 0.6), CARVED, false)
	_box(Vector3(0, 10.5, -74.0), Vector3(2.2, 0.7, 0.7), TRIM, false)
	_box(Vector3(0, 11.2, -74.0), Vector3(1.1, 0.7, 0.7), TRIM, false)
	for x in [-1.7, 1.7]:
		_box(Vector3(x, 4.9, -73.1), Vector3(0.8, 2.8, 2.0), TRIM)
	for x in [-4.3, 4.3]:
		_model("guardian_statue", Vector3(x, 2.7, -73.0), 8.5, 0.0)
		_fire(Vector3(x * 0.62, 3.5, -72.0), 12.0, 2.8)
	for side in [-1.0, 1.0]:
		for z in [-52.0, -38.5]:
			_model("guardian_statue", Vector3(side * 9.2, 1.5, z), 6.0, -side * PI * 0.5)
		_frieze(Vector3(side * 6.2, 10.1, Z0 + 0.8), Vector3(side * 6.2, 10.1, Z1), 0.8, 0.5)
	_clad(Vector3(-10.4, 1.5, mid), length, 9.1, PI * 0.5, [[mid + 45.3, 3.2, 4.0], [mid + 58.5, 3.2, 4.0], [mid + 71.7, 3.2, 4.0]])
	_clad(Vector3(10.2, 1.5, mid), length, 9.1, -PI * 0.5, [[-58.0 - mid, 4.0, 4.0]])
	_clad(Vector3(0, 1.5, Z0 + 0.6), 21.0, 12.0)
	_clad(Vector3(0, 1.5, Z1 - 0.1), 21.0, 12.0, PI, [[0.0, 6.0, 7.0]])
	_surround(Vector3(0, 1.5, Z1 - 0.1), 6.0, 7.3, PI)
	for z in [-45.3, -58.5, -71.7]:
		_surround(Vector3(-10.4, 1.5, z), 3.2, 4.76, PI * 0.5)
		_surround(Vector3(-11.4, 1.5, z), 3.2, 4.76, -PI * 0.5)
	_surround(Vector3(10.2, 1.5, -58.0), 4.0, 5.7, -PI * 0.5)
	_rubble(Vector3(8.4, 1.5, -66.0), 1.6, 14)
	_rubble(Vector3(-8.6, 1.5, -38.0), 1.4, 10)
	_rubble(Vector3(3.8, 1.5, -48.0), 1.1, 6)
	_model("broken_stone_pillar", Vector3(-3.6, 1.5, -61.0), 1.8, 1.2)


## Three closed rooms off the west side of the throne room: forge, feast room, treasury.
func _side_rooms() -> void:
	for room in [[-44.0, -45.3], [-57.0, -58.5], [-69.8, -71.7]]:
		var z: float = room[0]
		_floor(-24.0, -11.0, z - 6.4, z + 6.4, 1.5)
		_box(Vector3(-24.5, 5.5, z), Vector3(1.0, 8.0, 13.0))
		for dz in [-6.4, 6.4]:
			_box(Vector3(-17.7, 5.5, z + dz), Vector3(13.4, 8.0, 0.6))
		_clad(Vector3(-24.0, 1.5, z), 12.2, 7.9, PI * 0.5)
		_clad(Vector3(-17.7, 1.5, z - 6.1), 12.6, 7.9)
		_clad(Vector3(-17.7, 1.5, z + 6.1), 12.6, 7.9, PI)
		_clad(Vector3(-11.4, 1.5, z), 12.2, 7.9, -PI * 0.5, [[float(room[1]) - z, 3.2, 5.0]])
		_box(Vector3(-17.7, 9.8, z), Vector3(14.6, 0.8, 13.4), STONE, false)
		for x in [-21.0, -16.5, -12.5]:
			_box(Vector3(x, 9.1, z), Vector3(0.8, 0.7, 12.4), TRIM, false)
		_rubble(Vector3(-22.5, 1.5, z + 4.8), 1.0, 7)
	# forge
	_model("stone_fire_pit", Vector3(-19.5, 1.5, -44.0), 0.9)
	_fire(Vector3(-22.0, 1.5, -44.0), 12.0, 3.0)
	_model("stone_workbench_anvil", Vector3(-17.0, 1.5, -41.0), 1.5, 0.3)
	_model("stone_workbench_anvil", Vector3(-20.5, 1.5, -48.0), 1.5, 2.8)
	for z in [-39.0, -40.4, -49.0]:
		_model("stone_barrel", Vector3(-23.0, 1.5, z), 1.2)
	# feast room
	for z in [-54.6, -59.4]:
		_model("stone_table", Vector3(-19.0, 1.5, z), 1.1)
		_model("stone_bench", Vector3(-19.0, 1.5, z + 1.5), 0.6)
		_model("stone_bench", Vector3(-19.0, 1.5, z - 1.5), 0.6)
	_fire(Vector3(-22.8, 1.5, -57.0), 12.0, 2.6)
	for z in [-52.4, -61.8]:
		_model("stone_urn", Vector3(-22.8, 1.5, z), 1.4)
	# treasury
	for z in [-66.0, -69.8, -73.6]:
		_model("stone_chest", Vector3(-22.6, 1.5, z), 1.2, PI * 0.5)
		_gold(Vector3(-20.6, 1.5, z + 1.2), 40)
	_model("open_stone_chest", Vector3(-17.5, 1.5, -66.0), 1.3, 0.2)
	_gold(Vector3(-17.0, 1.5, -67.4), 55)
	_model("stone_pedestal", Vector3(-17.5, 1.5, -73.6), 1.4)
	_fire(Vector3(-14.0, 1.5, -65.0), 12.0, 2.2)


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


## Religious side wing off the hall's east wall: slender columns, pointed arches, a pale shaft from high above.
func _sanctuary() -> void:
	const X0 := 11.4
	const X1 := 36.0
	var mid := (X0 + X1) * 0.5
	var length := X1 - X0
	_floor(X0, X1, -66, -50, 1.5)
	for z in [-66.5, -49.5]:
		_box(Vector3(mid, 9.5, z), Vector3(length, 16, 1.0))
	_door_wall_x(X0 + 0.2, -66, -50, 22.0, -58.0, 4.0, 4.5, 1.5, 0.4, true)
	_door_wall_x(X1, -66, -50, 22.0, -58.0, 3.4, 4.0, 1.5, 1.2, true)
	_vault(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(mid, 0, -58)), 16.0, 8.5, length, true, 5)
	for i in 5:
		var x := X0 + 2.0 + i * 5.0
		for z in [-53.0, -63.0]:
			_column(Vector3(x, 1.5, z), 8.0, 0.35)
		if i < 4:
			for z in [-53.0, -63.0]:
				_arch(Transform3D(Basis.IDENTITY, Vector3(x + 2.5, 1.5, z)), 5.0, 8.0, 12.6, 0.6, true)
	for x in [17.0, 29.0]:
		_fire(Vector3(x, 1.5, -51.4), 10.0, 1.8)
		_fire(Vector3(x, 1.5, -64.6), 10.0, 1.8)
	for z in [-62.2, -53.8, -64.6, -51.4]:
		_box(Vector3(X1 - 0.65, 3.9, z), Vector3(0.2, 4.0, 1.6), DARK, false)
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X1 - 0.75, 1.5, z)), 1.6, 4.4, 6.4, 0.3, true, TRIM)
		_box(Vector3(X1 - 1.1, 3.4, z), Vector3(0.7, 2.6, 0.8), TRIM)
		_box(Vector3(X1 - 1.1, 5.0, z), Vector3(0.45, 0.55, 0.45), TRIM, false)
	for z in [-61.0, -58.0, -55.0]:
		_box(Vector3(X1 - 0.65, 12.5, z), Vector3(0.2, 5.0, 1.4), DARK, false)
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X1 - 0.8, 10.0, z)), 1.4, 5.0, 6.8, 0.35, true, TRIM)
	for z in [-65.6, -50.4]:
		for x in [14.5, 19.5, 24.5, 29.5, 34.0]:
			_box(Vector3(x, 6.0, z), Vector3(0.9, 9.0, 0.7), TRIM)
		_frieze(Vector3(X0 + 0.5, 7.6, z), Vector3(X1 - 0.5, 7.6, z), 1.0, 0.45)
	_rubble(Vector3(22.0, 1.5, -64.2), 1.4, 12)
	_rubble(Vector3(32.5, 1.5, -52.0), 1.2, 8)
	var shaft := SpotLight3D.new()
	shaft.position = Vector3(31, 15.5, -58)
	shaft.rotation_degrees = Vector3(-90, 0, 0)
	shaft.light_color = Color(0.75, 0.85, 1.0)
	shaft.light_energy = 7.0
	shaft.spot_range = 18.0
	shaft.spot_angle = 24.0
	add_child(shaft)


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
		_box(Vector3(46, 1.5 + 0.13 + i * 0.26, -58), Vector3(s, 0.26, s), TRIM, i == 0)
	_box(Vector3(46, 2.9, -58), Vector3(1.4, 1.1, 2.8), TRIM)
	for z in [-53.0, -63.0]:
		_model("guardian_statue", Vector3(50.4, 1.5, z), 6.0, -PI * 0.5)
	for p in [Vector3(38.2, 1.5, -64.8), Vector3(38.2, 1.5, -51.2), Vector3(50.8, 1.5, -64.8), Vector3(50.8, 1.5, -51.2)]:
		_column(p, 8.8, 0.7)
	_clad(Vector3(mid, 1.5, -66.0), X1 - X0, 8.8)
	_clad(Vector3(mid, 1.5, -50.0), X1 - X0, 8.8, PI)
	_clad(Vector3(X1, 1.5, -58.0), 16.0, 8.8, -PI * 0.5)
	_clad(Vector3(X0, 1.5, -58.0), 16.0, 8.8, PI * 0.5, [[0.0, 3.4, 5.0]])
	_rubble(Vector3(40.0, 1.5, -64.0), 1.2, 9)
	for z in [-54.2, -61.8]:
		_fire(Vector3(43.2, 1.5, z), 9.0, 2.0)


## Rough rock far around the outdoor parts and a drop under the bridge. Roofed rooms hide all of it.
func _cave_shell() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_box(Vector3(0, -12.5, -14.0), Vector3(40, 23, 44), STONE, false)   # what the gate and courtyard stand on
	_box(Vector3(0, -24, 0), Vector3(140, 1, 140), ROCK, false)
	for i in 150:
		var t := float(i) / 150.0 * TAU
		var at := Vector3(cos(t) * rng.randf_range(32, 42), rng.randf_range(-14, 22), 8.0 + sin(t) * rng.randf_range(44, 52))
		if at.z < -26.0 or (at.z < 14.0 and absf(at.x) < 36.0):
			continue   # keep the buildings clear; nothing behind the main front, those rooms are closed
		_rock(at, Vector3(rng.randf_range(8, 15), rng.randf_range(10, 22), rng.randf_range(8, 15)), rng)
	for i in 70:
		var at := Vector3(rng.randf_range(-30, 30), rng.randf_range(31, 38), rng.randf_range(-30, 50))
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.bottom_radius = 0.0
		c.top_radius = rng.randf_range(0.8, 2.4)
		c.height = rng.randf_range(3, 11)
		c.radial_segments = 6
		s.mesh = c
		s.material_override = _mat(ROCK, false)
		s.position = at
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)


func _rock(at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 7
	s.rings = 4
	mi.mesh = s
	mi.scale = size
	mi.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf()) * 0.6
	mi.material_override = _mat(ROCK, false)
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
