extends Node
func _ready() -> void:
	var def := DataDB.region_def("r1")
	var w := WorldState.create(5, "r1")
	var sdf := CaveSdf.new(def["cave"])
	RegionGen.populate(w, "r1", def, sdf)
	for c in w.region("r1")["chests"]:
		var fy := sdf.floor_y(float(c["pos"][0]), float(c["pos"][2]), float(c["pos"][1]) + 1.0, float(c["pos"][1]) - 3.0)
		print(c["kind"], " ", c["pos"], " sdf-lattia ", fy)
	for n in def["nests"]:
		print("pesä ", n["id"], n["pos"], n.get("den", {}).get("kind"), n.get("den", {}).get("base"), n.get("den", {}).get("base_y"))
	get_tree().quit()
