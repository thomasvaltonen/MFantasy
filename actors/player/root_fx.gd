class_name RootFx
extends Node3D
## Roots bursting from the ground and coiling round a held creature: they grow, tighten while it holds, then draw back.

const ROOTS := 6
const STEPS := 14
const GROW := 0.4
const WITHER := 0.5
const BARK := Color(0.46, 0.33, 0.17)

var seconds := 3.0
var reach := 0.4         ## the held creature's body radius
var height := 1.2        ## how high up the body the tips climb
var _t := 0.0
var _roots: Array = []   ## {mesh, angle, twist, top, out, thick, delay}


static func hold(target: Node3D, body_radius: float, p_seconds: float) -> void:
	for c in target.get_children():
		if c is RootFx:
			c.queue_free()   # a new hold replaces the old roots
	var fx := RootFx.new()
	fx.seconds = p_seconds
	fx.reach = maxf(body_radius, 0.25)
	var tall: Variant = target.get("body_height")
	fx.height = maxf(float(tall) * 1.15 if tall != null else body_radius * 3.0, 0.9)
	target.add_child(fx)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var bark := Faceted.material(BARK, 0.3)
	var soil := Faceted.material(Color(0.22, 0.17, 0.11))
	for i in ROOTS:
		var mi := Faceted.instance(null, bark)
		add_child(mi)
		var root := {"mesh": mi, "angle": TAU * i / ROOTS + rng.randf_range(-0.3, 0.3), "twist": rng.randf_range(1.6, 3.2) * (1.0 if i % 2 == 0 else -1.0),
			"top": height * rng.randf_range(0.65, 1.15), "out": reach * rng.randf_range(1.8, 2.5), "thick": clampf(reach * 0.32, 0.1, 0.28) * rng.randf_range(0.8, 1.25),
			"delay": rng.randf_range(0.0, 0.12)}
		_roots.append(root)
		var clod := Faceted.instance(Faceted.rock(float(root["thick"]) * 1.9, rng, 0.55), soil)
		clod.position = Vector3(cos(float(root["angle"])), 0, sin(float(root["angle"]))) * float(root["out"])
		add_child(clod)
	_shape()


func _process(delta: float) -> void:
	_t += delta
	if _t >= seconds:
		queue_free()
		return
	if _t < GROW + 0.15 or _t > seconds - WITHER:
		_shape()
	else:   # straining
		for i in _roots.size():
			(_roots[i]["mesh"] as MeshInstance3D).rotation.y = sin(_t * 5.0 + i * 2.1) * 0.045


## Rebuilds each root to the length it has reached.
func _shape() -> void:
	var left := clampf((seconds - _t) / WITHER, 0.0, 1.0)
	for root in _roots:
		var grown := clampf((_t - float(root["delay"])) / GROW, 0.0, 1.0) * left
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for s in STEPS + 1:
			var k := float(s) / STEPS * maxf(grown, 0.02)
			var a: float = float(root["angle"]) + float(root["twist"]) * k * k
			var r := lerpf(float(root["out"]), reach * 0.95, smoothstep(0.0, 0.4, k)) + sin(k * 11.0) * reach * 0.08
			path.append(Vector3(cos(a) * r, -0.08 + float(root["top"]) * pow(k, 0.85) + sin(PI * minf(k * 2.0, 1.0)) * reach * 0.35, sin(a) * r))
			radii.append(float(root["thick"]) * lerpf(1.0, 0.18, float(s) / STEPS))
		(root["mesh"] as MeshInstance3D).mesh = Faceted.tube(path, radii)
