class_name MeshCheck
extends RefCounted
## Luolaverkon mittaus (F8-raportit: terävät saumat ja reiät). Hitsaa verteksit palojen rajojen yli ja laskee
## (1) reunat, joilla on vain yksi kolmio (reiät) ja (2) vierekkäisten kolmioiden välisen kulman (terävät saumat).
## Tulos: {tris, boundary: [{p, ...}], sharp: [{p, deg}], max_deg}.

const WELD := 0.004   # hitsausetäisyys (m): palojen rajalla sama verteksi voi erota liukulukuvirheen verran


static func _cell(v: Vector3) -> Vector3i:
	return Vector3i(floori(v.x / WELD), floori(v.y / WELD), floori(v.z / WELD))


## Etsii jo olevan verteksin hitsausetäisyyden sisältä (naapuriruudut mukaan), muuten lisää uuden.
static func _weld(grid: Dictionary, pos: Array[Vector3], v: Vector3) -> int:
	var c := _cell(v)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var k := c + Vector3i(dx, dy, dz)
				if grid.has(k):
					for id in grid[k]:
						if pos[id].distance_to(v) <= WELD:
							return id
	pos.append(v)
	if not grid.has(c):
		grid[c] = []
	(grid[c] as Array).append(pos.size() - 1)
	return pos.size() - 1


## bmin/bmax: luolan kenttälaatikko; sen pinnoilla (reunus edge_margin) olevat avoimet reunat ovat tarkoituksellisia (kenttä loppuu) ja jätetään pois.
static func analyze(chunks: Array, sharp_deg: float, bmin := Vector3(-INF, -INF, -INF), bmax := Vector3(INF, INF, INF), edge_margin := 0.9) -> Dictionary:
	var ids := {}                      # hitsattu verteksi -> numero
	var pos: Array[Vector3] = []
	var tris: Array = []               # [a, b, c] hitsatuilla numeroilla
	for c in chunks:
		var verts: PackedVector3Array = c["v"]
		var idx: PackedInt32Array = c["i"]
		var map := PackedInt32Array()
		map.resize(verts.size())
		for i in verts.size():
			map[i] = _weld(ids, pos, verts[i])
		for t in range(0, idx.size(), 3):
			var a := map[idx[t]]
			var b := map[idx[t + 1]]
			var d := map[idx[t + 2]]
			tris.append([a, b, d])   # romahtaneet kolmiot säilytetään: niiden reunat peittävät toisensa (ei keinotekoisia reikiä)
	var edges := {}                    # (min,max) -> [kolmioindeksit]
	var dirs := {}
	for ti in tris.size():
		var t: Array = tris[ti]
		for e in 3:
			var u: int = t[e]
			var w: int = t[(e + 1) % 3]
			if u == w:
				continue
			var key := (mini(u, w) << 32) | maxi(u, w)
			if not edges.has(key):
				edges[key] = []
			(edges[key] as Array).append(ti)
			if not dirs.has(key):
				dirs[key] = []
			(dirs[key] as Array).append(u < w)   # kulkusuunta: kaksi vierekkäistä kolmiota kulkevat jaetun reunan vastakkaisiin suuntiin, jos kiertosuunta on yhtenäinen
	var pinch := {}   # nollapintaisen kolmion reunat: puristuma, jossa kaksi pintaa koskettaa viivaa pitkin (ei näkyvä reikä)
	for ti in tris.size():
		var tq: Array = tris[ti]
		if (pos[tq[1]] - pos[tq[0]]).cross(pos[tq[2]] - pos[tq[0]]).length() < 1.0e-6:
			for e in 3:
				var u3: int = tq[e]
				var w3: int = tq[(e + 1) % 3]
				pinch[(mini(u3, w3) << 32) | maxi(u3, w3)] = true
	var normals: Array[Vector3] = []
	normals.resize(tris.size())
	for ti in tris.size():
		var t: Array = tris[ti]
		var cr := (pos[t[1]] - pos[t[0]]).cross(pos[t[2]] - pos[t[0]])
		normals[ti] = cr.normalized() if cr.length() > 1.0e-9 else Vector3.ZERO
	var flipped: Array = []            # reunat, joiden kiertosuunta on ristiriitainen (takapuolikarsinta tekee niistä reikiä)
	for key in dirs:
		var dd: Array = dirs[key]
		if dd.size() == 2 and dd[0] == dd[1] and edges[key][0] != edges[key][1]:
			var u2: int = int(key) >> 32
			var w2: int = int(key) & 0xffffffff
			flipped.append({"p": (pos[u2] + pos[w2]) * 0.5})
	var boundary: Array = []
	var sharp: Array = []
	var max_deg := 0.0
	for key in edges:
		var ts: Array = edges[key]
		var u: int = int(key) >> 32
		var w: int = int(key) & 0xffffffff
		var mid := (pos[u] + pos[w]) * 0.5
		if ts.size() == 1:
			var on_bounds := mid.x < bmin.x + edge_margin or mid.y < bmin.y + edge_margin or mid.z < bmin.z + edge_margin or mid.x > bmax.x - edge_margin or mid.y > bmax.y - edge_margin or mid.z > bmax.z - edge_margin
			if not on_bounds and not pinch.has(key):
				boundary.append({"p": mid, "a": pos[u], "b": pos[w]})
		elif ts.size() == 2 and ts[0] != ts[1] and normals[ts[0]] != Vector3.ZERO and normals[ts[1]] != Vector3.ZERO:
			var deg := rad_to_deg(acos(clampf(normals[ts[0]].dot(normals[ts[1]]), -1.0, 1.0)))
			max_deg = maxf(max_deg, deg)
			if deg > sharp_deg:
				sharp.append({"p": mid, "deg": deg})
	return {"tris": tris.size(), "boundary": boundary, "sharp": sharp, "flipped": flipped, "max_deg": max_deg}
