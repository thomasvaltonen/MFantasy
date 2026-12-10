class_name RootFx
extends Node3D
## Roots bursting from the ground around a held creature.


static func hold(target: Node3D, body_radius: float, seconds: float) -> void:
	var fx := RootFx.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.22, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(0.18, 0.3, 0.07)
	var count := 7
	for i in count:
		var a := TAU * i / count
		var shoot := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.09
		cone.height = 0.75 + 0.2 * (i % 3)
		cone.radial_segments = 5
		shoot.mesh = cone
		shoot.material_override = mat
		shoot.position = Vector3(cos(a), 0.0, sin(a)) * (body_radius + 0.22) + Vector3(0, cone.height * 0.4, 0)
		shoot.rotation = Vector3(sin(a) * 0.55, 0.0, -cos(a) * 0.55)   # leaning in over the legs
		fx.add_child(shoot)
	target.add_child(fx)
	fx.scale = Vector3(1.0, 0.05, 1.0)
	var tw := fx.create_tween()
	tw.tween_property(fx, "scale", Vector3.ONE, 0.18)
	tw.tween_interval(maxf(seconds - 0.4, 0.1))
	tw.tween_property(fx, "scale", Vector3(1.0, 0.05, 1.0), 0.22)
	tw.tween_callback(fx.queue_free)
