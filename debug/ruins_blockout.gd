extends Node3D
## Walkable grey-box of the new ruins layout (user 10.12.2026, references docs/plans/world/Ruins/): approach bridge and courtyard
## show the cave, building interiors never do. Round arches everywhere, pointed arches only in the sanctuary wing.
## Plain shapes only: judge size, layout and light, not detail. Not part of the game or the export.
## Run: godot --path . debug/ruins_blockout.tscn          (PageUp / PageDown jumps between the parts)
##      godot --path . debug/ruins_blockout.tscn -- --shots <folder>
##      godot --path . debug/ruins_blockout.tscn -- --walk            (walks the route and reports where it stops)

const SLICES := 24
## [name, stand position, look-at point]
const PARTS := [
	["Approach", Vector3(0, 0, 31), Vector3(0, 6, 8)],
	["Courtyard", Vector3(0, 0, 4), Vector3(0, 8, -34)],
	["Great hall", Vector3(0, 1.6, -37), Vector3(0, 7, -74)],
	["Sanctuary", Vector3(13, 1.6, -58), Vector3(34, 7, -58)],
	["Inner chamber", Vector3(38, 1.6, -58), Vector3(50, 3, -58)],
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
const ROUTE := [Vector2(0, 8), Vector2(0, -20), Vector2(0, -31), Vector2(0, -40), Vector2(0, -58), Vector2(14, -58), Vector2(34, -58), Vector2(40, -58), Vector2(34, -58), Vector2(12, -58), Vector2(0, -58), Vector2(0, -71)]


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

## Plain stone with 2 x 1 m block joints, so that sizes can be read.
func _mat(tone: Color, joints := true) -> StandardMaterial3D:
	var key := str(tone) + str(joints)
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if joints:
		var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
		img.fill(Color.WHITE)
		for x in 64:
			for y in [0, 1, 32, 33]:
				img.set_pixel(x, y, Color(0.6, 0.6, 0.6))
		for y in 64:
			img.set_pixel(0 if y < 32 else 32, y, Color(0.6, 0.6, 0.6))
		img.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	_mats[key] = m
	return m


const STONE := Color(0.56, 0.53, 0.49)
const TRIM := Color(0.66, 0.62, 0.56)
const FLOOR := Color(0.4, 0.38, 0.36)
const ROCK := Color(0.2, 0.19, 0.2)
const DARK := Color(0.05, 0.05, 0.06)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.018, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.68)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.085, 0.11)
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# pale light from openings far above; shadows keep it out of the roofed rooms
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 28, 0)
	sun.light_color = Color(0.7, 0.78, 0.92)
	sun.light_energy = 0.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)


func _fire(at: Vector3, range_m := 11.0, energy := 2.4) -> void:
	_box(at + Vector3(0, 0.55, 0), Vector3(0.35, 1.1, 0.35), TRIM)
	_box(at + Vector3(0, 1.2, 0), Vector3(0.9, 0.25, 0.9), TRIM, false)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.28
	cone.height = 0.7
	flame.mesh = cone
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.62, 0.2)
	flame.material_override = fm
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at + Vector3(0, 1.65, 0)
	add_child(flame)
	var l := OmniLight3D.new()
	l.position = at + Vector3(0, 2.1, 0)
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = energy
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


## Height of an arch above its springing line at offset dx from the middle of a span `w`.
func _rise(dx: float, w: float, pointed: bool) -> float:
	if pointed:
		return sqrt(maxf(w * w - pow(absf(dx) + w * 0.5, 2.0), 0.0))
	return sqrt(maxf(w * w * 0.25 - dx * dx, 0.0))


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
	for side in [left - 0.35, right + 0.35]:
		_box(Vector3(side, base + spring * 0.5, z), Vector3(0.7, spring, depth + 0.6), TRIM)


## The same across Z (facing +-X).
func _door_wall_x(x: float, z0: float, z1: float, height: float, door_z: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var near := door_z - w * 0.5
	var far := door_z + w * 0.5
	_box(Vector3(x, base + height * 0.5, (z0 + near) * 0.5), Vector3(depth, height, near - z0))
	_box(Vector3(x, base + height * 0.5, (far + z1) * 0.5), Vector3(depth, height, z1 - far))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, base, door_z)), w, spring, height, depth, pointed)
	for side in [near - 0.35, far + 0.35]:
		_box(Vector3(x, base + spring * 0.5, side), Vector3(depth + 0.6, spring, 0.7), TRIM)


## Column with base and capital, standing on `base`.
func _column(at: Vector3, height: float, radius := 0.6) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.85
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 12
	mi.mesh = c
	mi.material_override = _mat(TRIM)
	mi.position = at + Vector3(0, height * 0.5, 0)
	add_child(mi)
	_collider(mi.position, Vector3(radius * 1.7, height, radius * 1.7))
	_box(at + Vector3(0, 0.25, 0), Vector3(radius * 2.6, 0.5, radius * 2.6), TRIM)
	_box(at + Vector3(0, height - 0.2, 0), Vector3(radius * 2.7, 0.4, radius * 2.7), TRIM, false)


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


func _courtyard() -> void:
	_floor(-19, 19, -34, 7)
	for side in [-1.0, 1.0]:
		var face := Basis(Vector3.UP, -side * PI * 0.5)
		_front(Transform3D(face, Vector3(side * 17.0, 0, -4.0)), 14.4, 10.5)
		_front(Transform3D(face, Vector3(side * 17.0, 0, -22.0)), 18.0, 14.5)
		_box(Vector3(side * 19.5, 11, -32.0), Vector3(5, 22, 5))
		_box(Vector3(side * 19.5, 22.5, -32.0), Vector3(6, 1, 6), TRIM, false)
		_fire(Vector3(side * 8.0, 0, -8.0), 13.0)
		_fire(Vector3(side * 8.0, 1.5, -30.5), 13.0, 3.0)
	# the main building: steps up to a tall front
	_stairs(-9, 9, -25.0, -30.0, 0.0, 1.5)
	_floor(-12, 12, -34, -30, 1.5)
	_door_wall_z(-34.7, -17, 17, 20.0, 0.0, 6.0, 7.0, 0.0)
	for x in [-14.0, -9.0, -5.0, 5.0, 9.0, 14.0]:
		_column(Vector3(x, 1.5 if absf(x) < 12.0 else 0.0, -33.2), 11.0, 0.7)
	_box(Vector3(0, 13.2, -33.2), Vector3(32, 1.0, 2.2), TRIM, false)
	for x in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		_box(Vector3(x, 16.0, -33.95), Vector3(1.8, 3.0, 0.2), DARK, false)
		_arch(Transform3D(Basis.IDENTITY, Vector3(x, 14.5, -33.8)), 1.8, 3.0, 4.6, 0.4, false, TRIM)
	_box(Vector3(0, 20.4, -34.2), Vector3(35, 0.8, 2.6), TRIM, false)


## Secular hall: a tall middle aisle under a round vault, arcades and upper galleries at the sides, a raised dais at the far end.
func _great_hall() -> void:
	const Z0 := -75.0
	const Z1 := -35.4
	var mid := (Z0 + Z1) * 0.5
	var length := Z1 - Z0
	_floor(-11, 11.6, Z0, -34.0, 1.5)
	_box(Vector3(-10.9, 11.5, mid), Vector3(1.0, 20, length))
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
	_stairs(-4, 4, -67.0, -69.5, 1.5, 2.7)
	_floor(-6, 6, Z0, -69.5, 2.7, TRIM)
	_box(Vector3(0, 4.2, -73.0), Vector3(2.4, 3.0, 1.6), TRIM)
	_box(Vector3(0, 6.9, -73.6), Vector3(2.8, 3.2, 0.5), TRIM, false)
	for x in [-3.8, 3.8]:
		_fire(Vector3(x, 2.7, -71.5), 12.0, 3.0)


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
	for p in [Vector3(51.2, 0, -53), Vector3(51.2, 0, -63), Vector3(46, 0, -65.4), Vector3(46, 0, -50.6)]:
		_box(Vector3(p.x, 3.2, p.z), Vector3(1.1, 3.4, 1.1), TRIM)
		_box(Vector3(p.x, 5.3, p.z), Vector3(0.7, 0.8, 0.7), TRIM, false)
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
