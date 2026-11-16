class_name ExitStairs
extends Node3D
## Reikä lattiassa, josta laskeudutaan seuraavaan kerrokseen (E). Hehkuva reunus näkyy pimeässä.

var _light_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("stairs")
	var pit := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.45
	disc.bottom_radius = 1.45
	disc.height = 0.04
	pit.mesh = disc
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.0, 0.0, 0.0)
	black.roughness = 1.0
	pit.material_override = black
	pit.position = Vector3(0, 0.03, 0)
	add_child(pit)
	# reunus: kivinen rengas, jonka alla hehku
	_light_mat = StandardMaterial3D.new()
	_light_mat.albedo_color = Color(0.9, 0.6, 0.3)
	_light_mat.emission_enabled = true
	_light_mat.emission = Color(0.95, 0.55, 0.2)
	_light_mat.emission_energy_multiplier = 0.9
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.4
	tm.outer_radius = 1.7
	ring.mesh = tm
	ring.material_override = _light_mat
	ring.position = Vector3(0, 0.06, 0)
	ring.scale = Vector3(1, 0.25, 1)
	add_child(ring)
	# portaat: porrastuvat kiekot syvemmälle
	for i in 4:
		var step := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.3 - i * 0.28
		cm.bottom_radius = cm.top_radius
		cm.height = 0.03
		step.mesh = cm
		var sm := StandardMaterial3D.new()
		var shade := 0.18 - i * 0.04
		sm.albedo_color = Color(shade, shade * 0.8, shade * 0.6)
		step.material_override = sm
		step.position = Vector3(0, 0.0 - i * 0.0, 0)
		step.position.y = 0.055 - i * 0.006
		add_child(step)


func prompt() -> String:
	return "[E] Laskeudu syvemmälle"
