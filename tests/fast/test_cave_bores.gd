extends GutTest
## Myöhäinen kaiverrus (bores, 6.12.2026): kerrokset ja nousut kaiverretaan kiinteän kalliopilarin sisään kallioiden jälkeen.

func _data(with_bores: bool) -> Dictionary:
	var d := {"seed": 3, "bounds": {"min": [-20, -2, -20], "max": [20, 30, 20]}, "noise": {"amp_big": 0.0, "amp_small": 0.0},
		"halls": [{"center": [0, 14, 0], "radii": [16, 14, 16], "radius_low": 6}],
		"solids": [{"center": [0, 15, 0], "radii": [6, 14, 6]}]}
	if with_bores:
		d["bores"] = [{"kind": "box", "center": [0, 9.7, 0], "half": [2.5, 1.7, 2.5]},
			{"kind": "tube", "points": [[-10, 9.4, 0], [-2, 9.4, 0]], "radius": 1.2},
			{"kind": "hall", "center": [0, 18, 0], "radii": [2.5, 2.0, 2.5], "radius_low": 1.6}]
	return d


func test_solid_pillar_fills_the_hall_air() -> void:
	var s := CaveSdf.new(_data(false))
	assert_gt(s.air(Vector3(0, 10, 0)), 0.0, "pilarin sisällä on kalliota")
	assert_lt(s.air(Vector3(-11, 10, 0)), 0.0, "pilarin vieressä salin ilmaa")


func test_bores_carve_inside_the_pillar_after_the_solids() -> void:
	var s := CaveSdf.new(_data(true))
	assert_lt(s.air(Vector3(0, 10, 0)), 0.0, "laatikkokaiverrus: ilmaa pilarin sisällä")
	assert_lt(s.air(Vector3(-5, 9.6, 0)), 0.0, "putki pilarin kyljestä sisään")
	assert_lt(s.air(Vector3(0, 18.5, 0)), 0.0, "salikaiverrus")
	assert_gt(s.air(Vector3(3.0, 14.0, 3.0)), 0.0, "kaiverrusten ulkopuolella pilari on ehjä")
	assert_almost_eq(s.floor_y(0, 0, 11, 6, 0.1), 8.0, 0.15, "laatikon lattia on tasainen ja oikealla korkeudella")
