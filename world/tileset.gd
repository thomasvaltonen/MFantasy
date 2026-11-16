class_name Tileset
extends RefCounted
## OpenDungeons-tyylinen laattasetti (assets/Dirt_*.obj ym.). Laatta on 2,5 m x 2,5 m, keskitetty origoon.
## Seinälaatan nimi on 8-bittinen naapurimaski: 1 = naapuri on myös seinää.
## Merkkien järjestys (indeksi -> suunta ruudukossa, y+ = maailman +Z):
##   0: (-1,0)  1: (-1,+1)  2: (0,+1)  3: (+1,+1)  4: (+1,0)  5: (+1,-1)  6: (0,-1)  7: (-1,-1)
## (Selvitetty mittaamalla laattojen pintanormaalit ja varmistettu kuvista.)
## Vinoruudun bitti on mukana vain, kun molemmat viereiset pääsuunnat ovat seinää.

const TILE := 2.5
const TILE_HEIGHT := 2.83
const DIRS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1),
]

static var _variants: Dictionary = {}  # maski -> Array[Mesh]
static var _loaded := false


## Maski ruudulle (x,y): is_wall(x,y) kertoo, onko naapuri seinää.
static func mask_for(x: int, y: int, is_wall: Callable) -> String:
	var bits: Array[int] = []
	for d in DIRS:
		bits.append(1 if is_wall.call(x + d.x, y + d.y) else 0)
	# Vinoruudut vain, jos molemmat viereiset pääsuunnat ovat seinää
	for i in [1, 3, 5, 7]:
		var a: int = bits[(i - 1) % 8]
		var b: int = bits[(i + 1) % 8]
		if a == 0 or b == 0:
			bits[i] = 0
	var s := ""
	for b in bits:
		s += str(b)
	return s


static func _load_all() -> void:
	if _loaded:
		return
	_loaded = true
	for mask in _all_masks():
		var found: Array = []
		for suffix in ["", "a", "b", "c", "d"]:
			var path := "res://assets/Dirt_%s%s.obj" % [mask, suffix]
			if ResourceLoader.exists(path):
				found.append(load(path))
		if not found.is_empty():
			_variants[mask] = found


## Kaikki mahdolliset (siivotut) maskit.
static func _all_masks() -> Array[String]:
	var out: Array[String] = []
	for n in 256:
		var bits: Array[int] = []
		for i in 8:
			bits.append((n >> (7 - i)) & 1)
		var ok := true
		for i in [1, 3, 5, 7]:
			if bits[i] == 1 and (bits[(i - 1) % 8] == 0 or bits[(i + 1) % 8] == 0):
				ok = false
		if ok:
			var s := ""
			for b in bits:
				s += str(b)
			out.append(s)
	return out


static func has_mask(mask: String) -> bool:
	_load_all()
	return _variants.has(mask)


static func missing_masks() -> Array[String]:
	_load_all()
	var out: Array[String] = []
	for m in _all_masks():
		if not _variants.has(m):
			out.append(m)
	return out


## Seinälaatan verkko maskille. Puuttuvalle maskille palautetaan lähin (vähemmän diagonaaleja).
static func wall_mesh(mask: String, pick: int = 0) -> Mesh:
	_load_all()
	var m := mask
	if not _variants.has(m):
		# pudota diagonaalit pois
		var arr := m.split("")
		for i in [1, 3, 5, 7]:
			arr[i] = "0"
		m = "".join(arr)
	if not _variants.has(m):
		m = "00000000"
	var list: Array = _variants[m]
	return list[pick % list.size()]


static func floor_mesh(kind: String = "Dirt") -> Mesh:
	return load("res://assets/%s%s.obj" % [kind, "_0" if kind == "Dirt" else "0"]) as Mesh
