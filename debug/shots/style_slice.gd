extends Node3D
## Kehittäjätyökalu: kuvat aloitusalueesta pelaajan kuvakulmasta (silmät lattian yläpuolella, oma valo) kansioon debug/output/style_slice/.
## Käyttö: godot --path . debug/shots/style_slice.tscn -- <alue> (oletus r1)

const SHOTS := [
	["saapuminen", [-28, 0], [-18, -6]],
	["iso_sali", [24, 6], [14, 12]],
	["pesa_lahella", [4.5, -5], [8, -8]],
	["pesa_toinen", [-7, 13], [-2, 16]],
	["aarrehuoneen_ovi", [-39.5, 28.1], [-44, 30]],
	["aarrehuoneen_sisalla", [-44.5, 30], [-48, 30]],
	["ahdas_kaytava", [-12, -22], [-11, -30]],
	["pimea_kohta", [28, 2], [40, 4]],
	["siirtymatunneli", [42, 2], [49, 2]],
	["maamerkki", [-16, -12], [-12, -16]],
]

var _own: OmniLight3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rid: String = args[0] if args.size() > 0 else "r1"
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.25
	add_child(r)
	r.build(rid, false)
	var def: Dictionary = DataDB.region_def(rid)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	_own = OmniLight3D.new()
	_own.light_color = Color(1.0, 0.85, 0.65)
	_own.light_energy = 0.9
	_own.omni_range = 7.0
	add_child(_own)
	for i in 4:
		await get_tree().process_frame
	var n := 0
	for s in SHOTS:
		var p: Array = s[1]
		var t: Array = s[2]
		var hint := _hall_floor(def, float(p[0]), float(p[1])) + 3.0
		var fp := r.floor_near(float(p[0]), float(p[1]), hint)
		var ft := r.floor_near(float(t[0]), float(t[1]), hint)
		if fp.y == -INF or ft.y == -INF:
			print("ohitettu: ", s[0])
			continue
		cam.global_position = fp + Vector3(0, 1.5, 0)
		cam.look_at(ft + Vector3(0, 1.1, 0))
		_own.global_position = cam.global_position
		for _f in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path("res://debug/output/style_slice/%02d_%s.png" % [n + 1, s[0]])).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/style_slice/%02d_%s.png" % [n + 1, s[0]]))
		n += 1
	get_tree().quit()


func _hall_floor(def: Dictionary, x: float, z: float) -> float:
	var best := INF
	var y := 0.0
	for h in def["cave"]["halls"]:
		var d := Vector2(x - float(h["center"][0]), z - float(h["center"][2])).length()
		if d < best:
			best = d
			y = float(h["center"][1]) - float(h.get("radius_low", 3.0))
	return y
