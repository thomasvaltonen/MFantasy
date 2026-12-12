extends Node3D
## Kehittäjätyökalu (6.12.2026): myöhäisen kaiverruksen (bores) koepilari. Rakentaa pienen ontelon, jonka keskellä kalliopilari; pilarin sisään
## kaiverretaan kaksi kerrosta, nousu ja ikkuna-aukot. Tulostaa verkon reiät ja ottaa kuvat. Käyttö: godot --path . debug/probes/bore_probe.tscn -- <kuvakansio>
const DATA := {
	"seed": 77, "cell": 0.7, "chunk": 16,
	"bounds": {"min": [-22, -2, -22], "max": [22, 34, 22]},
	"noise": {"amp_big": 2.6, "amp_small": 0.45, "freq_big": 0.045, "freq_small": 0.2},
	"halls": [{"center": [0, 14, 0], "radii": [17, 15, 17], "radius_low": 6}],
	"tubes": [], "pits": [], "areas": [],
	"solids": [{"center": [0, 15, 0], "radii": [6.2, 14, 6.2]}],
	"bores": [
		{"kind": "box", "center": [0, 9.7, 0], "half": [2.8, 1.7, 2.8]},
		{"kind": "tube", "points": [[-12, 9.4, 0], [-3, 9.4, 0]], "radius": 1.3},
		{"kind": "tube", "points": [[1.6, 9.2, 1.6], [1.9, 11.5, -1.6], [-1.6, 13.8, -1.9], [-1.9, 16.2, 1.6]], "radius": 1.25},
		{"kind": "box", "center": [0, 17.9, 0], "half": [2.8, 1.7, 2.8]},
		{"kind": "tube", "points": [[1.0, 17.6, 0], [9.5, 17.6, 0]], "radius": 1.0},
		{"kind": "tube", "points": [[0, 17.6, -1.0], [0, 17.6, -9.5]], "radius": 0.9}
	]
}


func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://bore"
	var cw := CaveWorld.new()
	add_child(cw)
	cw.build(DATA)
	var chunks := cw.generate_chunks()
	var r := MeshCheck.analyze(chunks, 60.0, cw.sdf.bounds_min, cw.sdf.bounds_max)
	print("BORE tris %d, holes %d, sharp>60 %d, max %.0f" % [r["tris"], (r["boundary"] as Array).size(), (r["sharp"] as Array).size(), r["max_deg"]])
	print("BORE floor lower %.2f upper %.2f outside %.2f" % [cw.sdf.floor_y(0, 0, 11, 5), cw.sdf.floor_y(0, 0, 19, 14), cw.sdf.floor_y(-10, 0, 14, 4)])
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.current = true
	var lamp := OmniLight3D.new()
	lamp.omni_range = 30.0
	lamp.light_energy = 3.0
	add_child(lamp)
	var shots := [["outside", Vector3(-13, 10.5, -9), Vector3(0, 14, 0)], ["base", Vector3(-11, 9.2, 2), Vector3(0, 20, 0)], ["door", Vector3(-8, 10, 0.5), Vector3(0, 9.5, 0)],
		["lower", Vector3(-2.0, 10.0, -2.0), Vector3(2, 10.5, 2)], ["climb", Vector3(1.6, 10.2, 1.6), Vector3(1.9, 12.0, -1.6)], ["upper", Vector3(-2.0, 18.4, 2.0), Vector3(3, 18, -1)], ["window", Vector3(13, 18, 4), Vector3(0, 17.5, 0)]]
	for s in shots:
		cam.global_position = s[1]
		lamp.global_position = s[1] + Vector3(0, 0.5, 0)
		cam.look_at(s[2])
		for _i in 6:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s/%s.png" % [dir, s[0]]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, s[0]])
	get_tree().quit()
