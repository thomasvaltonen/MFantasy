extends Node
## Rinnemittaus: kuinka moni lähtöpiste pelaajan ympärillä pääsee navigointiverkolla pelaajan luo (kokoluokittain). Käyttö:
## godot --headless --path . debug/slope_probe.tscn -- r4 25.0,1.8,-14.8
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(args[0], false)
	for _i in 30:
		await get_tree().physics_frame
	var tc := args[1].split(",")
	var target := Vector3(float(tc[0]), float(tc[1]), float(tc[2]))
	var sdf: CaveSdf = (r.cave as CaveWorld).sdf
	for ci in r.nav_maps.size():
		var map: RID = r.nav_maps[ci]
		NavigationServer3D.map_force_update(map)
		var tn: Vector3 = NavigationServer3D.map_get_closest_point(map, target)
		var ok := 0
		var total := 0
		var bad := []
		for rad in [4.0, 6.0, 8.0, 10.0, 12.0]:
			for k in 12:
				var a := TAU * float(k) / 12.0
				var f := Vector3(target.x + cos(a) * rad, target.y + 3.0, target.z + sin(a) * rad)
				var fy: float = sdf.floor_y(f.x, f.z, target.y + 6.0, target.y - 6.0)
				if fy == -INF:
					continue
				f.y = fy + 0.15
				var q: Vector3 = NavigationServer3D.map_get_closest_point(map, f)
				if q.distance_to(f) > 1.6:
					continue   # ei verkolla: ei kelpaa lähtöpisteeksi
				total += 1
				var path := NavigationServer3D.map_get_path(map, q, tn, true)
				if path.size() > 1 and (path[path.size() - 1] as Vector3).distance_to(tn) < 1.5:
					ok += 1
				else:
					bad.append("%.1f m, korkeusero %.1f" % [rad, f.y - target.y])
		print("SLOPE luokka %d: %d / %d lähtöpisteestä pääsee perille; epäonnistuneet: %s" % [ci, ok, total, str(bad.slice(0, 8))])
	get_tree().quit()
