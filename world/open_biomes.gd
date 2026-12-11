class_name OpenBiomes
extends RefCounted
## Which part of the open world a point belongs to (data/openworld_biomes.json): ground tones, plants, air and sound.
## Everything is resolved in setup(), so worker threads may call the queries freely.

const WOBBLE := 22.0     ## zone borders wander this much (metres)
const FADE := 30.0       ## biomes fade out this close to ground owned by the valley or the forest road (no seam)

## One blended sample of the ground.
class Ground:
	var a := Color()          ## first patch tone (sRGB; the shader converts)
	var b := Color()          ## second patch tone
	var path := Color()       ## way colour
	var crack := 0.0
	var paved := 0.0
	var weight := 0.0         ## how far the point has left the default look (0 = the valley's own ground)


var layout: OpenLayout
var defs := {}               ## id -> biome dictionary
var default_id := "meadow"
var _zones: Array = []       ## [id, centre, radius, blend, coast offset]
var _tones := {}             ## id -> [a, b, path, crack, paved]
var _wobble := FastNoiseLite.new()


func setup(data: Dictionary, p_layout: OpenLayout, seed_v: int, base_floor: Color, base_path: Color) -> void:
	layout = p_layout
	defs = data["biomes"]
	default_id = str(data["default"])
	_wobble.seed = seed_v + 401
	_wobble.frequency = 0.021
	for id in defs:
		var d: Dictionary = defs[id]
		var ground: Array = d.get("ground", [])
		var a := Color(ground[0]) if ground.size() > 0 else base_floor
		var b := Color(ground[1]) if ground.size() > 1 else base_floor
		var path := Color(str(d["path"])) if d.has("path") else base_path
		_tones[id] = [a, b, path, float(d.get("crack", 0.2)), float(d.get("paved", 0.0)) - float(d.get("dry", 0.0))]
	for z in data["zones"]:
		var centre := Vector2.ZERO
		if z.has("c"):
			centre = Vector2(float(z["c"][0]), float(z["c"][1]))
		_zones.append([str(z["biome"]), centre, float(z.get("r", 0.0)), float(z.get("blend", 10.0)), float(z.get("coast", -1.0))])


## Weight 0..1 of one zone at a point (without the seam fade).
func _weight(zone: Array, x: float, z: float, wob: float) -> float:
	var blend: float = zone[3]
	var coast: float = zone[4]
	if coast >= 0.0:
		var inland := layout.coast_x(z) - x + wob * 0.4
		return 1.0 - smoothstep(coast - blend, coast + blend, inland)
	var centre: Vector2 = zone[1]
	var r: float = zone[2]
	var d := Vector2(x, z).distance_to(centre)
	if d > r + blend + WOBBLE:
		return 0.0
	return 1.0 - smoothstep(r - blend, r + blend, d + wob * minf(1.0, blend / 12.0))


## 0 on ground the valley or the forest road own, 1 well away from them.
func _clear_of_owned(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := p.distance_to(p.clamp(layout.valley.position, layout.valley.end))
	if layout.strip != null:
		d = minf(d, layout.strip_sample(x, z).x)
	return smoothstep(0.0, FADE, d)


func ground(x: float, z: float) -> Ground:
	var out := Ground.new()
	var base: Array = _tones[default_id]
	out.a = base[0]
	out.b = base[1]
	out.path = base[2]
	out.crack = base[3]
	var wob := _wobble.get_noise_2d(x, z) * WOBBLE
	var fade := -1.0
	for zone: Array in _zones:
		var w := _weight(zone, x, z, wob)
		if w <= 0.001:
			continue
		if fade < 0.0:
			fade = _clear_of_owned(x, z)
		w *= fade
		var t: Array = _tones[zone[0]]
		out.a = out.a.lerp(t[0], w)
		out.b = out.b.lerp(t[1], w)
		out.path = out.path.lerp(t[2], w)
		out.crack = lerpf(out.crack, t[3], w)
		out.paved = lerpf(out.paved, t[4], w)
		out.weight = lerpf(out.weight, 1.0, w)
	return out


## The biome that rules a point. `roll` (0..1) lets plants of two neighbours mix across a border.
func at(x: float, z: float, roll := 0.5) -> String:
	var wob := _wobble.get_noise_2d(x, z) * WOBBLE
	var fade := -1.0
	var id := default_id
	for zone: Array in _zones:
		var w := _weight(zone, x, z, wob)
		if w <= 0.001:
			continue
		if fade < 0.0:
			fade = _clear_of_owned(x, z)
		if w * fade > roll:
			id = zone[0]
	return id


func def(id: String) -> Dictionary:
	return defs.get(id, defs[default_id])


## Blended air at a point: {"fog": Color, "density": float, "sun": Color}.
func atmosphere(x: float, z: float) -> Dictionary:
	var base: Dictionary = defs[default_id]["atmosphere"]
	var fog := Color(str(base["fog"]))
	var sun := Color(str(base["sun"]))
	var density := float(base["density"])
	var wob := _wobble.get_noise_2d(x, z) * WOBBLE
	for zone: Array in _zones:
		var w := _weight(zone, x, z, wob)
		if w <= 0.001:
			continue
		var a: Dictionary = defs[zone[0]]["atmosphere"]
		fog = fog.lerp(Color(str(a["fog"])), w)
		sun = sun.lerp(Color(str(a["sun"])), w)
		density = lerpf(density, float(a["density"]), w)
	return {"fog": fog, "density": density, "sun": sun}
