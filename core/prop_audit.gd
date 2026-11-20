class_name PropAudit
extends RefCounted
## Proppien tarkistus rakennetulla alueella (tarkistusryhmä tests/audit, työkalu debug/prop_audit_run.tscn). Mittaa jokaiselle propille:
##  1. upotus maailmaan: kohteen rajalaatikon (OBB) 14 näytepistettä kallion SDF:ää vasten (syvin piste kiven sisällä)
##  2. päällekkäisyys toisten proppien kanssa: OBB-OBB-leikkaus (SAT), tunkeuman syvyys
##  3. kiinnitys: pohjan viiden pisteen (kulmat ja keskipiste) lattia fysiikkaa vasten: ilmassa (leijuu) tai liian syvällä (uppoaa)
## Rajat ovat proppityypeittäin (`data/prop_rules.json`): oletus plus roolikohtaiset poikkeukset perusteluineen.

class Rec:
	var node: Node3D
	var role := ""
	var center := Vector3.ZERO
	var half := Vector3.ZERO
	var basis := Basis.IDENTITY
	var local_min := Vector3.ZERO   # OBB solmun omassa koordinaatistossa (skaalaamaton)
	var local_max := Vector3.ZERO
	var tangible := true            # rajalaatikko on luotettava (ei null-kokoa)


static var _rules: Dictionary = {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var f := FileAccess.open("res://data/prop_rules.json", FileAccess.READ)
		_rules = JSON.parse_string(f.get_as_text())
	return _rules


static func rule_for(role: String) -> Dictionary:
	var d: Dictionary = (rules()["default"] as Dictionary).duplicate()
	var r: Dictionary = rules()["roles"]
	if r.has(role):
		d.merge(r[role], true)
	return d


static func overlap_allow(a: String, b: String) -> float:
	var o: Dictionary = rules()["overlap"]
	var best := float(o["default"])
	for pr in o["pairs"]:
		var x := str(pr[0])
		var y := str(pr[1])
		if (x == a and (y == b or y == "*")) or (x == b and (y == a or y == "*")) or (x == "*" and (y == a or y == b)):
			best = maxf(best, float(pr[2]))
	return best


## Kerää alueen propit: ylimmän tason solmut, joilla on mesh-geometria ja jotka ovat propit (prop_role), pudotukset/poimittavat, arkut tai lattialla lepäävät (grounded).
static func collect(region: Region) -> Array:
	var out: Array = []
	var stack: Array = [region]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var nd := n as Node3D
		if nd != null and nd != region and _is_prop(nd):
			var rec := _record(nd)
			if rec != null:
				out.append(rec)
				continue   # alipuun solmuja ei käsitellä erikseen
		if n is CaveWorld or n is Light3D or n is CollisionObject3D and not (n is LootChest):
			continue
		for c in n.get_children():
			stack.append(c)
	return out


static func _is_prop(nd: Node3D) -> bool:
	if nd is MeshInstance3D and nd.get_parent() is CaveWorld:
		return false
	if nd is TreasureRoom or nd is Nest or nd is Landmark or nd is Outdoor:
		return false   # kokoelmat: niiden sisällä olevat osat käsitellään
	return nd.has_meta("prop_role") or nd.is_in_group("pickups") or nd is LootChest or nd.has_meta("grounded")


static func _record(nd: Node3D) -> Rec:
	var meshes: Array = [nd] if nd is MeshInstance3D else []
	meshes.append_array(nd.find_children("*", "MeshInstance3D", true, false))
	var first := true
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	var inv := nd.global_transform.affine_inverse()
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible or m is MultiMeshInstance3D:
			continue
		var bb := m.get_aabb()
		var t := inv * m.global_transform
		for i in 8:
			var c := t * (bb.position + Vector3((i & 1) * bb.size.x, ((i >> 1) & 1) * bb.size.y, ((i >> 2) & 1) * bb.size.z))
			if first:
				lo = c
				hi = c
				first = false
			else:
				lo = lo.min(c)
				hi = hi.max(c)
	if first or (hi - lo).length() < 0.02:
		return null
	var r := Rec.new()
	r.node = nd
	if nd.has_meta("prop_role"):
		r.role = str(nd.get_meta("prop_role"))
	elif nd.is_in_group("pickups"):
		r.role = "pickup:" + str(nd.get_meta("item", ""))
	elif nd is LootChest:
		r.role = "chest"
	else:
		r.role = "grounded:" + nd.name.rstrip("0123456789@")
	var gt := nd.global_transform
	var sc := gt.basis.get_scale().abs()
	r.basis = gt.basis.orthonormalized()
	r.local_min = lo
	r.local_max = hi
	r.center = gt * ((lo + hi) * 0.5)
	r.half = ((hi - lo) * 0.5) * sc
	return r


## OBB:n 14 näytepistettä (8 kulmaa ja 6 sivukeskusta), hieman sisäänpäin.
static func sample_points(r: Rec) -> Array:
	var out: Array = []
	var h := r.half * 0.92
	for i in 8:
		out.append(r.center + r.basis * Vector3(h.x * (1.0 if (i & 1) else -1.0), h.y * (1.0 if (i & 2) else -1.0), h.z * (1.0 if (i & 4) else -1.0)))
	for ax in 3:
		for sgn in [-1.0, 1.0]:
			var v := Vector3.ZERO
			v[ax] = h[ax] * sgn
			out.append(r.center + r.basis * v)
	return out


## Pohjan näytepisteet: neljä kulmaa (sisään 15 %) ja keskipiste, pohjatason korkeudella.
static func base_points(r: Rec) -> Array:
	var out: Array = []
	var h := r.half
	for sx in [-0.85, 0.85]:
		for sz in [-0.85, 0.85]:
			out.append(r.center + r.basis * Vector3(h.x * sx, -h.y, h.z * sz))
	out.append(r.center + r.basis * Vector3(0, -h.y, 0))
	return out


## SAT: kahden OBB:n tunkeuman syvyys (0, jos erillään).
static func penetration(a: Rec, b: Rec) -> float:
	var axes: Array = []
	for i in 3:
		axes.append(a.basis.get_column(i))
		axes.append(b.basis.get_column(i))
	for i in 3:
		for j in 3:
			var c := a.basis.get_column(i).cross(b.basis.get_column(j))
			if c.length() > 0.001:
				axes.append(c.normalized())
	var d := b.center - a.center
	var best := INF
	for ax in axes:
		var v: Vector3 = ax
		var ra := _radius(a, v)
		var rb := _radius(b, v)
		var o := ra + rb - absf(d.dot(v))
		if o <= 0.0:
			return 0.0
		best = minf(best, o)
	return best


static func _radius(r: Rec, v: Vector3) -> float:
	return absf(r.basis.get_column(0).dot(v)) * r.half.x + absf(r.basis.get_column(1).dot(v)) * r.half.y + absf(r.basis.get_column(2).dot(v)) * r.half.z


static func _is_ancestor_chain(a: Node, b: Node) -> bool:
	return a.is_ancestor_of(b) or b.is_ancestor_of(a)


## Ajaa kaikki tarkistukset ja palauttaa löydökset: [{kind, role, other, depth, pos, path}].
static func run(region: Region, space: PhysicsDirectSpaceState3D) -> Array:
	var recs := collect(region)
	var out: Array = []
	var sdf: CaveSdf = region.cave.sdf
	# 1. upotus ja 3. kiinnitys
	for r in recs:
		var rule := rule_for(r.role)
		if bool(rule.get("skip", false)):
			continue
		var embed := -INF
		for p in sample_points(r):
			embed = maxf(embed, sdf.air(p))
		if embed > float(rule["embed_max"]):
			out.append({"kind": "upotus", "role": r.role, "other": "", "depth": embed, "pos": r.center, "path": str(r.node.get_path())})
		if bool(rule.get("rests", true)):
			var max_gap := -INF
			var min_gap := INF
			var missing := 0
			for p in base_points(r):
				var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -2.0, 0), 1)
				var ex: Array[RID] = []
				for c in r.node.find_children("*", "CollisionObject3D", true, false):
					ex.append((c as CollisionObject3D).get_rid())
				q.exclude = ex
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					missing += 1
					continue
				var gap: float = p.y - (hit["position"] as Vector3).y
				max_gap = maxf(max_gap, gap)
				min_gap = minf(min_gap, gap)
			if missing >= 5:
				out.append({"kind": "ei lattiaa", "role": r.role, "other": "", "depth": 0.0, "pos": r.center, "path": str(r.node.get_path())})
			elif max_gap > float(rule["float_max"]):
				out.append({"kind": "leijuu", "role": r.role, "other": "", "depth": max_gap, "pos": r.center, "path": str(r.node.get_path())})
			if min_gap < -float(rule["sink_max"]) and min_gap != INF:
				out.append({"kind": "uppoaa", "role": r.role, "other": "", "depth": -min_gap, "pos": r.center, "path": str(r.node.get_path())})
	# 2. päällekkäisyys toisten proppien kanssa (ruudukko 3 m)
	var grid: Dictionary = {}
	for i in recs.size():
		var r: Rec = recs[i]
		var ext := maxf(r.half.x, maxf(r.half.y, r.half.z))
		var lo := r.center - Vector3(ext, ext, ext)
		var hi := r.center + Vector3(ext, ext, ext)
		for x in range(int(floor(lo.x / 3.0)), int(floor(hi.x / 3.0)) + 1):
			for y in range(int(floor(lo.y / 3.0)), int(floor(hi.y / 3.0)) + 1):
				for z in range(int(floor(lo.z / 3.0)), int(floor(hi.z / 3.0)) + 1):
					var k := Vector3i(x, y, z)
					if not grid.has(k):
						grid[k] = []
					(grid[k] as Array).append(i)
	var seen: Dictionary = {}
	for k in grid:
		var cell: Array = grid[k]
		for ai in cell.size():
			for bi in range(ai + 1, cell.size()):
				var ia: int = cell[ai]
				var ib: int = cell[bi]
				var key := ia * 100000 + ib if ia < ib else ib * 100000 + ia
				if seen.has(key):
					continue
				seen[key] = true
				var a: Rec = recs[ia]
				var b: Rec = recs[ib]
				if _is_ancestor_chain(a.node, b.node) or bool(rule_for(a.role).get("skip", false)) or bool(rule_for(b.role).get("skip", false)):
					continue
				var pen := penetration(a, b)
				if pen > overlap_allow(a.role, b.role):
					out.append({"kind": "päällekkäin", "role": a.role, "other": b.role, "depth": pen, "pos": (a.center + b.center) * 0.5, "path": str(a.node.get_path())})
	return out
