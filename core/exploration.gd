class_name Exploration
extends RefCounted
## Kartan tutkittu alue (25.11., käyttäjän linja): kartta vain kerää tietoa sitä mukaa kuin pelaaja kulkee, eikä kartoita aluetta valmiiksi.
## Alueen laatikko jaetaan ruutuihin (CELL m); pelaaja paljastaa ruudut säteeltään. Tiedot kuuluvat yhteen hahmoon (nollataan uudessa hahmossa, ei tallenneta).

const CELL := 3.0
const OPEN := "openworld"   ## the open world has its own coarser grid over data/openworld.json bounds
const OPEN_CELL := 8.0
const OPEN_RADIUS := 85.0   ## under the open sky one sees far

static var grids: Dictionary = {}   # alueen tunnus -> {"min": Vector2, "w": int, "h": int, "data": PackedByteArray}


static func reset() -> void:
	grids.clear()


static func serialize() -> Dictionary:
	var out := {}
	for id in grids:
		var g: Dictionary = grids[id]
		out[id] = {"w": g["w"], "h": g["h"], "data": Marshalls.raw_to_base64(g["data"])}
	return out


static func restore(saved: Dictionary) -> void:
	for id in saved:
		if id != OPEN and not DataDB.regions["regions"].has(id):
			continue
		var g := _grid(str(id))
		var data := Marshalls.base64_to_raw(str(saved[id]["data"]))
		if int(saved[id]["w"]) == int(g["w"]) and int(saved[id]["h"]) == int(g["h"]) and data.size() == int(g["w"]) * int(g["h"]):
			g["data"] = data   # alueen mitat muuttuneet -> vanha kartta hylätään


static func _grid(region_id: String) -> Dictionary:
	if grids.has(region_id):
		return grids[region_id]
	var lo: Vector2
	var hi: Vector2
	var cell := CELL
	if region_id == OPEN:
		var o: Array = DataDB.openworld["bounds"]
		lo = Vector2(o[0], o[1])
		hi = Vector2(o[2], o[3])
		cell = OPEN_CELL
	else:
		var b: Dictionary = DataDB.region_def(region_id)["cave"]["bounds"]
		lo = Vector2(float(b["min"][0]), float(b["min"][2])) - Vector2(8, 8)
		hi = Vector2(float(b["max"][0]), float(b["max"][2])) + Vector2(8, 8)
	var w := int(ceil((hi.x - lo.x) / cell))
	var h := int(ceil((hi.y - lo.y) / cell))
	var data := PackedByteArray()
	data.resize(w * h)
	var g := {"min": lo, "w": w, "h": h, "data": data, "cell": cell}
	grids[region_id] = g
	return g


## Paljastaa ruudut pelaajan ympäriltä.
static func grid(region_id: String) -> Dictionary:
	return _grid(region_id)


static func reveal(region_id: String, pos: Vector3, radius := 11.0) -> void:
	if region_id == str(DataDB.openworld.get("region", "")):
		_reveal(OPEN, pos, OPEN_RADIUS)
	if not DataDB.regions["regions"].has(region_id):
		return   # metsätiellä ei ole karttaa
	_reveal(region_id, pos, radius)


static func _reveal(region_id: String, pos: Vector3, radius: float) -> void:
	var g := _grid(region_id)
	var lo: Vector2 = g["min"]
	var data: PackedByteArray = g["data"]
	var w: int = g["w"]
	var h: int = g["h"]
	var c := Vector2(pos.x, pos.z) - lo
	var cell: float = g["cell"]
	var r := int(ceil(radius / cell))
	var cx := int(c.x / cell)
	var cz := int(c.y / cell)
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := cx + dx
			var z := cz + dz
			if x < 0 or z < 0 or x >= w or z >= h:
				continue
			if Vector2((x + 0.5) * cell - c.x, (z + 0.5) * cell - c.y).length() <= radius:
				data[z * w + x] = 255
	g["data"] = data


static func is_explored(region_id: String, p: Vector2) -> bool:
	if not grids.has(region_id):
		return false
	var g: Dictionary = grids[region_id]
	var q: Vector2 = (p - (g["min"] as Vector2)) / float(g["cell"])
	var x := int(q.x)
	var z := int(q.y)
	if x < 0 or z < 0 or x >= int(g["w"]) or z >= int(g["h"]):
		return false
	return (g["data"] as PackedByteArray)[z * int(g["w"]) + x] > 0


static func has_any(region_id: String) -> bool:
	return grids.has(region_id)


## Kuva shaderille (L8) ja sen maailmasuorakulmio (minx, minz, leveys, korkeus).
static func texture(region_id: String) -> ImageTexture:
	var g := _grid(region_id)
	return ImageTexture.create_from_image(Image.create_from_data(int(g["w"]), int(g["h"]), false, Image.FORMAT_L8, g["data"]))


static func rect(region_id: String) -> Vector4:
	var g := _grid(region_id)
	var lo: Vector2 = g["min"]
	return Vector4(lo.x, lo.y, float(g["w"]) * float(g["cell"]), float(g["h"]) * float(g["cell"]))
