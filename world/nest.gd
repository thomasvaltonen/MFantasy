class_name Nest
extends StaticBody3D
## Pesä: kohde, jonka pelaaja voi tuhota. Tuhottu pesä ei enää tuota asukkaita, ja siitä saa palkinnon.

signal destroyed(nest: Nest)

var nest_id := ""
var species := ""
var hp := 45.0
var max_hp := 45.0
var is_destroyed := false
var _mound: Node3D
var _glow: StandardMaterial3D


func _ready() -> void:
	add_to_group("nests")
	add_to_group("inspectables")
	collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.2
	shape.height = 1.2
	cs.shape = shape
	cs.position.y = 0.6
	add_child(cs)
	_mound = Node3D.new()
	add_child(_mound)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.16, 0.13, 0.11)
	rock.roughness = 1.0
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color(0.55, 0.5, 0.4)
	_glow.emission_enabled = true
	_glow.emission = Color(0.8, 0.5, 0.25)
	_glow.emission_energy_multiplier = 0.6
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nest_id + species)
	for i in 7:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = rng.randf_range(0.3, 0.55)
		s.height = s.radius * rng.randf_range(1.2, 1.8)
		m.mesh = s
		m.material_override = rock
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.9)
		m.position = Vector3(cos(a) * r, s.height * 0.3, sin(a) * r)
		_mound.add_child(m)
	for i in 4:
		var egg := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.16
		es.height = 0.3
		egg.mesh = es
		egg.material_override = _glow
		var a2 := rng.randf() * TAU
		egg.position = Vector3(cos(a2) * 0.5, 0.75 + rng.randf() * 0.2, sin(a2) * 0.5)
		_mound.add_child(egg)


## Pelaajan isku osuu pesään.
func hit(damage: float) -> void:
	if is_destroyed:
		return
	hp -= damage
	Fx.shake.emit(0.05, 0.1)
	_mound.scale = Vector3(1.08, 0.92, 1.08)
	create_tween().tween_property(_mound, "scale", Vector3.ONE * clampf(0.4 + hp / max_hp * 0.6, 0.4, 1.0), 0.2)
	_glow.emission_energy_multiplier = 2.0
	create_tween().tween_property(_glow, "emission_energy_multiplier", 0.6, 0.3)
	if hp <= 0.0:
		is_destroyed = true
		var tw := create_tween()
		tw.tween_property(_mound, "scale", Vector3(1.0, 0.15, 1.0), 0.6)
		(get_child(0) as CollisionShape3D).disabled = true
		destroyed.emit(self)


func show_destroyed() -> void:
	is_destroyed = true
	_mound.scale = Vector3(1.0, 0.15, 1.0)
	_glow.emission_energy_multiplier = 0.0
	(get_child(0) as CollisionShape3D).disabled = true


const inspect_kind := "nest"


func appraise_lines(level: int) -> Array:
	var lines: Array = ["Pesä"]
	if is_destroyed:
		lines.append("Tuhottu. Se ei enää tuota asukkaita.")
		return lines
	if level >= 2:
		lines.append("Kestävyys  %d / %d" % [maxf(hp, 0.0), max_hp])
	if level >= 3:
		var st: Dictionary = GameState.world.nest(GameState.world.current_region, nest_id) if GameState.world != null else {}
		var fid := Factions.of(species)
		lines.append("Ryhmittymä: %s   ·   asukkaita noin %d / %d" % [str(Factions.cfg()["factions"][fid]["name"]) if fid != "" else "?", int(round(float(st.get("pop", 0.0)))), int(st.get("cap", 0))])
	if level >= 4:
		lines.append("Tuhoaminen palkitsee aarteella. Vartijat puolustavat sitä.")
	return lines
