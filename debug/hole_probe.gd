extends Node
func _ready() -> void:
	var def := DataDB.region_def("r1")
	var sdf := CaveSdf.new(def["cave"])
	var span := 0.7 * 16
	var q := Vector3(54.0, 10.0, -30.0)
	var rel := q - sdf.bounds_min
	print("chunk ", Vector3i(floori(rel.x / span), floori(rel.y / span), floori(rel.z / span)), " bounds_min ", sdf.bounds_min, " noise_amp ", sdf.noise_amp())
	var half_diag := span * 0.866 * 1.25
	var margin := sdf.noise_amp() + 0.7 * 2.0
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var c := sdf.bounds_min + (Vector3(floori(rel.x / span), floori(rel.y / span), floori(rel.z / span)) + Vector3(dx, dy, 0) + Vector3.ONE * 0.5) * span
			print("  naapuri ", dx, dy, " base(center)=", snappedf(sdf.base(c), 0.1), " raja ", snappedf(half_diag + margin, 0.1))
	for pt in [Vector2(-28.78, 18.64), Vector2(-28.54, 18.88), Vector2(-28.9, 18.67), Vector2(-28.2, 18.3)]:
		print("floor_y ", pt, " ", sdf.floor_y(pt.x, pt.y, 5.3, -8.0), "  ilma y=4,3.97,3: ", sdf.air(Vector3(pt.x, 4.0, pt.y)), sdf.air(Vector3(pt.x, 3.97, pt.y)), sdf.air(Vector3(pt.x, 3.0, pt.y)))
	get_tree().quit()
