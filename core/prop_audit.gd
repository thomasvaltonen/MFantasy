class_name PropAudit
extends RefCounted
## Proppien tarkistus rakennetulla alueella (tarkistusryhmä tests/audit, työkalu debug/runs/prop_audit_run.tscn). Mittaa jokaiselle propille:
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
	var group_name := ""
	var group := 0                  # ryhmä: lähin Nest/Landmark/TreasureRoom/Seam-ryhmä (saman ryhmän osat saavat leikata enemmän: kasat, kivijoukot)


static var _rules: Dictionary = {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var f := FileAccess.open("res://data/prop_rules.json", FileAccess.READ)
		_rules = JSON.parse_string(f.get_as_text())
	return _rules


## Sääntö roolille: oletus, sitten roolin poikkeus, sitten "rooli@ryhmä" (esim. "rock|TreasureRoom": huoneen kivipuvustus on rakenne, ei irtokivi).
static func rule_for(role: String, group_name := "") -> Dictionary:
	var d: Dictionary = (rules()["default"] as Dictionary).duplicate()
	var r: Dictionary = rules()["roles"]
	for k in r:
		var ks := str(k)
		if ks.ends_with("*") and role.begins_with(ks.trim_suffix("*")):
			d.merge(r[k], true)   # joukkosääntö (esim. "pickup:*")
	if r.has(role):
		d.merge(r[role], true)
	var gb := group_name.split("/")[0].split(" x ")[0]
	if gb != "" and r.has(role + "|" + gb):
		d.merge(r[role + "|" + gb], true)
	return d


static func _ctx(r: Rec) -> String:
	var gb := r.group_name.split("/")[0].split(" x ")[0]
	var rr: Dictionary = rules()["roles"]
	return (r.role + "|" + gb) if rr.has(r.role + "|" + gb) else r.role


## Rooli täsmää kuvioon: täsmällinen nimi, ryhmätön nimi tai etuliite ("pickup:*").
static func _pm(pat: String, full: String, base: String) -> bool:
	if pat.ends_with("*") and pat != "*":
		return full.begins_with(pat.trim_suffix("*")) or base.begins_with(pat.trim_suffix("*"))
	return pat == full or pat == base


## Sallittu tunkeuma kahden roolin välillä: eri ryhmien propeilla (pr[2]) ja saman ryhmän propeilla (pr[3], kasat ja joukot).
static func overlap_allow(a: String, b: String, same_group: bool) -> float:
	var o: Dictionary = rules()["overlap"]
	var best := float(o["same_group_default"]) if same_group else float(o["default"])
	var ba := a.split("|")[0]
	var bb := b.split("|")[0]
	for pr in o["pairs"]:
		var x := str(pr[0])
		var y := str(pr[1])
		var ma := _pm(x, a, ba)
		var mb := _pm(y, b, bb)
		var xa := _pm(y, a, ba)
		var xb := _pm(x, b, bb)
		if (ma and (mb or y == "*")) or (xb and (xa or y == "*")) or (x == "*" and (_pm(y, a, ba) or _pm(y, b, bb))):
			best = maxf(best, float(pr[3]) if same_group else float(pr[2]))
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
		if n is CaveWorld or n is Light3D:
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
		if m.mesh == null or not m.visible or (m.get_parent() != null and m.get_parent().has_meta("audit_skip")):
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
	elif nd is Stash:
		r.role = "stash"
	elif nd is LootChest:
		r.role = "chest"
	else:
		r.role = "grounded:" + nd.name.rstrip("0123456789@")
	var anc: Node = nd.get_parent()
	while anc != null and not (anc is Nest or anc is Landmark or anc is TreasureRoom or anc is Outdoor or str(anc.name).begins_with("Seam_")):
		anc = anc.get_parent()
	r.group = anc.get_instance_id() if anc != null else nd.get_parent().get_instance_id()
	var gn: Node = anc if anc != null else nd.get_parent()
	var scr: Script = gn.get_script()
	r.group_name = (str(scr.get_global_name()) if scr != null and str(scr.get_global_name()) != "" else gn.get_class()) + ("/" + str(gn.name) if str(gn.name).begins_with("Seam_") else "")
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


## Pohjan näytepisteet: neljä kulmaa (sisään 15 %) ja keskipiste maailman alimmalla sivulla (kierretyn propin pohja ei ole paikallinen -y: kyljellään oleva kääre tai luu).
static func base_points(r: Rec) -> Array:
	var best := 0
	var bd := -1.0
	for i in 3:
		var d := absf(r.basis[i].y)
		if d > bd:
			bd = d
			best = i
	var sgn := 1.0 if r.basis[best].y > 0.0 else -1.0
	var ax_a := (best + 1) % 3
	var ax_b := (best + 2) % 3
	var h := r.half
	var face_c := r.center - r.basis[best] * h[best] * sgn
	var out: Array = []
	for sa in [-0.85, 0.85]:
		for sb in [-0.85, 0.85]:
			out.append(face_c + r.basis[ax_a] * h[ax_a] * sa + r.basis[ax_b] * h[ax_b] * sb)
	out.append(face_c)
	return out


## SAT: kahden OBB:n tunkeuman syvyys (0, jos erillään).
static func penetration(a: Rec, b: Rec) -> float:
	var axes: Array = []
	for i in 3:
		axes.append(a.basis[i])
		axes.append(b.basis[i])
	for i in 3:
		for j in 3:
			var c := a.basis[i].cross(b.basis[j])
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
	return absf(r.basis[0].dot(v)) * r.half.x + absf(r.basis[1].dot(v)) * r.half.y + absf(r.basis[2].dot(v)) * r.half.z


static func _is_ancestor_chain(a: Node, b: Node) -> bool:
	return a.is_ancestor_of(b) or b.is_ancestor_of(a)


## Onko löydös tunnettu avoin (vanha pesäluokka alueella, jonka pesät uusitaan aluetyössä)? Ks. data/prop_rules.json -> legacy_groups.
static func is_legacy(f: Dictionary, region_id: String) -> bool:
	var lg: Dictionary = rules().get("legacy_groups", {})
	var g := str(f.get("group", "")).split(" x ")[0]
	return lg.has(g) and region_id in (lg[g] as Array)


## Ajaa kaikki tarkistukset ja palauttaa löydökset: [{kind, role, other, depth, pos, path}].
## Whether collision geometry lies above the top of the prop, hiding it from view.
static func _covered(r: Rec, space: PhysicsDirectSpaceState3D) -> bool:
	var top: float = r.center.y + absf(r.half.y)
	var q := PhysicsRayQueryParameters3D.create(Vector3(r.center.x, top + 1.2, r.center.z), r.center, 1)
	var ex: Array[RID] = []
	for c in r.node.find_children("*", "CollisionObject3D", true, false):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	return not hit.is_empty() and (hit["position"] as Vector3).y > top


## A prop on the open world's surface against the height field: resting on it, not floating above it or sunk into it.
static func _check_open(r: Rec, rule: Dictionary, layout: OpenLayout, out: Array) -> void:
	if not bool(rule.get("rests", true)) or r.node.has_meta("stacked"):
		return
	var max_gap := -INF
	var min_gap := INF
	for p in base_points(r):
		var gap: float = p.y - layout.height(p.x, p.z)
		max_gap = maxf(max_gap, gap)
		min_gap = minf(min_gap, gap)
	if max_gap > float(rule["float_max"]) + 0.15:
		out.append({"kind": "leijuu", "role": r.role, "other": "", "depth": max_gap, "pos": r.center, "path": str(r.node.get_path()), "group": r.group_name})
	if min_gap < -float(rule["sink_max"]) - 0.15:
		out.append({"kind": "uppoaa", "role": r.role, "other": "", "depth": -min_gap, "pos": r.center, "path": str(r.node.get_path()), "group": r.group_name})


static func run(region: Region, space: PhysicsDirectSpaceState3D) -> Array:
	var recs := collect(region)
	var out: Array = []
	var sdf: CaveSdf = region.cave.sdf
	# 1. upotus ja 3. kiinnitys
	var open: OpenSurface = region.surface
	for r in recs:
		var rule := rule_for(r.role, r.group_name)
		if bool(rule.get("skip", false)):
			continue
		if open != null and open.layout != null and open.is_ancestor_of(r.node):
			# the open world's ground is its height field (world/open_layout.gd), loaded near the player only; the cave field does not describe it
			_check_open(r, rule, open.layout, out)
			continue
		var embed := -INF
		var inside := 0
		var pts := sample_points(r)
		for p in pts:
			var av := sdf.air(p)
			embed = maxf(embed, av)
			if av > 0.05:
				inside += 1
		var frac := float(inside) / float(pts.size())
		# Room features set props on the drawn rock; the field also holds thin shapes that are never drawn.
		if r.node.has_meta("on_drawn_floor") and not _covered(r, space):
			continue
		if embed > float(rule["embed_max"]) and frac > float(rule.get("embed_frac_max", 0.0)):
			out.append({"kind": "upotus", "role": r.role, "other": "", "depth": embed, "pos": r.center, "path": str(r.node.get_path()), "group": r.group_name})
		if bool(rule.get("rests", true)) and not r.node.has_meta("stacked"):
			var max_gap := -INF
			var min_gap := INF
			var void_pts := 0
			var rock_pts := 0
			for p in base_points(r):
				if sdf.air(p + Vector3(0, 0.05, 0)) > 0.02:
					rock_pts += 1   # pohjapiste on kallion sisällä: upotettu, ei leijuva
					min_gap = minf(min_gap, -maxf(sdf.air(p), 0.0))
					continue
				var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -2.0, 0), 1)
				var ex: Array[RID] = []
				for c in r.node.find_children("*", "CollisionObject3D", true, false):
					ex.append((c as CollisionObject3D).get_rid())
				q.exclude = ex
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					void_pts += 1
					continue
				var gap: float = p.y - (hit["position"] as Vector3).y
				max_gap = maxf(max_gap, gap)
				min_gap = minf(min_gap, gap)
			if void_pts > 0 and rock_pts + void_pts == 5 and void_pts == 5:
				out.append({"kind": "ei lattiaa", "role": r.role, "other": "", "depth": 2.0, "pos": r.center, "path": str(r.node.get_path()), "group": r.group_name})
			elif void_pts > 0 or max_gap > float(rule["float_max"]):
				out.append({"kind": "leijuu", "role": r.role, "other": "", "depth": maxf(max_gap, 2.0 if void_pts > 0 else 0.0), "pos": r.center, "path": str(r.node.get_path()), "group": r.group_name})
			if min_gap < -float(rule["sink_max"]) and min_gap != INF:
				out.append({"kind": "uppoaa", "role": r.role, "other": "", "depth": -min_gap, "pos": r.center, "path": str(r.node.get_path()), "group": r.group_name})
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
				if _is_ancestor_chain(a.node, b.node) or bool(rule_for(a.role, a.group_name).get("skip", false)) or bool(rule_for(b.role, b.group_name).get("skip", false)):
					continue
				var pen := penetration(a, b)
				if pen > overlap_allow(_ctx(a), _ctx(b), a.group == b.group):
					out.append({"kind": "päällekkäin", "role": a.role, "other": b.role, "depth": pen, "pos": (a.center + b.center) * 0.5, "path": str(a.node.get_path()), "other_path": str(b.node.get_path()), "other_pos": b.center, "group": a.group_name + (" x " + b.group_name if b.group_name != a.group_name else "")})
	return out
