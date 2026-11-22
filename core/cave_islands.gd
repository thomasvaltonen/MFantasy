class_name CaveIslands
extends RefCounted
## Leijuvat kallionpalaset: luolan pinnan verkon yhtenäiset osat, jotka eivät kuulu pääverkkoon. Kohinan synnyttämät irralliset kappaleet näkyvät pelissä ilmassa
## leijuvina kivinä (F8-raportit 22.11.). Propit tarkistaa `PropAudit`; tämä tarkistaa itse maaston.
## Verkon pisteet liitetään paikan mukaan yhteen (palojen rajoilla samat pisteet ovat kahteen kertaan), kolmiot yhdistävät pisteet, ja pienemmät yhtenäiset osat kuin pääverkko
## palautetaan listana {verts, center, size}.

## Yhdistää verkon pisteet paikan mukaan ja kolmioiden mukaan: palauttaa {parent, pos, maps} (maps = palojen pistenumeroiden kuvaus yhteisiin numeroihin).
static func _build(chunks: Array) -> Dictionary:
	var ids: Dictionary = {}   # pyöristetty paikka -> pisteen numero
	var parent: Array[int] = []
	var pos: Array[Vector3] = []
	var maps: Array = []
	for c in chunks:
		var v: PackedVector3Array = c["v"]
		var idx: PackedInt32Array = c["i"]
		var map: PackedInt32Array = PackedInt32Array()
		map.resize(v.size())
		for k in v.size():
			var key := Vector3i((v[k] * 50.0).round())
			if ids.has(key):
				map[k] = ids[key]
			else:
				var n := parent.size()
				ids[key] = n
				parent.append(n)
				pos.append(v[k])
				map[k] = n
		var t := 0
		while t + 2 < idx.size():
			_union(parent, map[idx[t]], map[idx[t + 1]])
			_union(parent, map[idx[t]], map[idx[t + 2]])
			t += 3
		maps.append(map)
	return {"parent": parent, "pos": pos, "maps": maps}


## Pääverkon juuri: yhtenäinen osa, jossa on eniten pisteitä.
static func _main_root(parent: Array[int]) -> int:
	var count: Dictionary = {}
	var best := -1
	var best_n := 0
	for i in parent.size():
		var r := _find(parent, i)
		count[r] = int(count.get(r, 0)) + 1
		if int(count[r]) > best_n:
			best_n = int(count[r])
			best = r
	return best


static func find(chunks: Array, min_verts: int = 6) -> Array:
	var b := _build(chunks)
	var parent: Array[int] = b["parent"]
	var pos: Array[Vector3] = b["pos"]
	var comp: Dictionary = {}   # juuri -> [määrä, min, max, summa]
	for i in parent.size():
		var r := _find(parent, i)
		if not comp.has(r):
			comp[r] = [0, pos[i], pos[i], Vector3.ZERO]
		var e: Array = comp[r]
		e[0] += 1
		e[1] = (e[1] as Vector3).min(pos[i])
		e[2] = (e[2] as Vector3).max(pos[i])
		e[3] = (e[3] as Vector3) + pos[i]
	var main := _main_root(parent)
	var out: Array = []
	for r in comp:
		var e: Array = comp[r]
		if r != main and int(e[0]) >= min_verts:
			out.append({"verts": int(e[0]), "center": (e[3] as Vector3) / float(e[0]), "size": (e[2] as Vector3) - (e[1] as Vector3)})
	return out


## Poistaa irralliset osat: kolmiot, jotka eivät kuulu pääverkkoon, jätetään pois (näkyvä pinta, törmäys ja navigointi syntyvät samasta verkosta). Palauttaa palat muokattuina.
static func strip(chunks: Array) -> Array:
	var b := _build(chunks)
	var parent: Array[int] = b["parent"]
	var maps: Array = b["maps"]
	var main := _main_root(parent)
	for ci in chunks.size():
		var idx: PackedInt32Array = chunks[ci]["i"]
		var map: PackedInt32Array = maps[ci]
		var keep := PackedInt32Array()
		var t := 0
		while t + 2 < idx.size():
			if _find(parent, map[idx[t]]) == main:
				keep.append(idx[t])
				keep.append(idx[t + 1])
				keep.append(idx[t + 2])
			t += 3
		chunks[ci]["i"] = keep
	return chunks


static func _find(parent: Array[int], a: int) -> int:
	while parent[a] != a:
		parent[a] = parent[parent[a]]
		a = parent[a]
	return a


static func _union(parent: Array[int], a: int, b: int) -> void:
	var ra := _find(parent, a)
	var rb := _find(parent, b)
	if ra != rb:
		parent[ra] = rb
