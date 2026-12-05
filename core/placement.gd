class_name Placement
extends RefCounted
## Esineiden ja rakennelmien sijoittelu: lattian korkeus mitataan esineen pohjan alueelta useasta pisteestä (keskipiste ja neljä kulmaa),
## ei yhdellä pisteellä. Jos korkeusero on liian suuri, paikka hylätään. Esine upotetaan muutama senttimetri lattiaan (SINK),
## ja sauma peitetään siirtymävyöhykkeellä (world/seams.gd), jotta pientä leijumista ei näy.

const SINK := 0.07          # upotus lattiaan (m): syvempi upotus peittää epätasaisen kallion (kivet eivät leiju eikä niiden liitos maahan ole terävä)
const MAX_SPREAD := 0.12    # suurin sallittu korkeusero esineen pohjan alueella (m)


## Mittauspisteet jalanjäljen alueella: keskipiste ja neljä kulmaa.
static func footprint(x: float, z: float, radius: float) -> Array[Vector2]:
	return [Vector2(x, z), Vector2(x + radius, z + radius), Vector2(x - radius, z + radius), Vector2(x + radius, z - radius), Vector2(x - radius, z - radius)]


## Lattian korkeudet jalanjäljen pisteissä (puuttuvat jätetään pois). ground: Callable (x, z) -> lattiapiste (y == -INF jos ei lattiaa).
static func heights(ground: Callable, x: float, z: float, radius: float) -> Array[float]:
	var out: Array[float] = []
	for p in footprint(x, z, radius):
		var g: Vector3 = ground.call(p.x, p.y)
		if g.y != -INF:
			out.append(g.y)
	return out


static func spread(h: Array[float]) -> float:
	if h.is_empty():
		return INF
	return h.max() - h.min()


## Esineen lepokorkeus: keskiarvo miinus upotus. Jos jalanjälki on kalteva (korkeusero yli rajan), käytetään korkeinta pistettä,
## jolloin esine ei leiju (se uppoaa matalammalta puolelta, ja sauma peitetään).
static func rest_y(h: Array[float]) -> float:
	if h.is_empty():
		return -INF
	if spread(h) > MAX_SPREAD * 2.0:
		return h.max() - SINK
	var sum := 0.0
	for v in h:
		sum += v
	return sum / float(h.size()) - SINK


## Tasapainotettu lepokorkeus rinteessä: pohjan alueen korkeimman ja matalimman pisteen puoliväli. Leijuminen (matalalla puolella) ja upotus (ylhäällä) ovat kumpikin
## enintään puolet korkeuserosta; isot, leveät osat (patsaat, tuhka, olkipedit) eivät leiju eivätkä uppoa pahasti.
static func rest_y_balanced(h: Array[float]) -> float:
	if h.is_empty():
		return -INF
	return (h.max() + h.min()) * 0.5 - SINK


## Sopiiko paikka esineelle (tasainen jalanjälki)?
static func fits(ground: Callable, x: float, z: float, radius: float) -> bool:
	var h := heights(ground, x, z, radius)
	return h.size() == 5 and spread(h) <= MAX_SPREAD


## Solmun kaikkien verkkojen yhteinen maailmankoordinaattien rajalaatikko (tyhjä AABB, jos verkkoja ei ole).
static func bounds_of(node: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	var meshes: Array = [node] if node is MeshInstance3D else []
	meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	return bb


## Asettaa lattialla lepäävän solmun pohjan lattiaan (mitataan jalanjäljen viidestä pisteestä, upotus SINK). Kaikki ajonaikainen
## sijoittelu kulkee tämän tai `rest_y`:n kautta. Palauttaa false, jos lattiaa ei löytynyt.
static func settle_node(node: Node3D, ground: Callable, max_radius: float = 0.8, max_spread: float = INF, balanced := false) -> bool:
	if not ground.is_valid() or not node.is_inside_tree():
		return false
	var bb := bounds_of(node)
	if bb.size == Vector3.ZERO:
		return false
	var c := bb.get_center()
	var hs := heights(ground, c.x, c.z, clampf(minf(bb.size.x, bb.size.z) * 0.4, 0.05, max_radius))
	var ry := rest_y_balanced(hs) if balanced else rest_y(hs)
	if ry == -INF or spread(hs) > max_spread:
		return false   # liian kalteva tai epätasainen paikka
	node.global_position.y += ry - bb.position.y
	return true

## A thin floor tile (about 1 m, a few cm thick) rests on the highest of its centre and corners, so no corner hides under a faceted floor;
## false (and nothing moved) when the floor under it rises more than `max_spread` (a step or a slope too steep for a flat tile).
static func seat_tile(node: Node3D, ground: Callable, half: float = 0.45, max_spread: float = 0.3) -> bool:
	if not ground.is_valid() or not node.is_inside_tree():
		return false
	var c := node.global_position
	var lo := INF
	var hi := -INF
	for o in [Vector2.ZERO, Vector2(half, half), Vector2(-half, half), Vector2(half, -half), Vector2(-half, -half)]:
		var g: Vector3 = ground.call(c.x + o.x, c.z + o.y)
		if g.y == -INF:
			return false
		lo = minf(lo, g.y)
		hi = maxf(hi, g.y)
	if hi - lo > max_spread:
		return false
	node.global_position.y = hi + 0.01
	return true
