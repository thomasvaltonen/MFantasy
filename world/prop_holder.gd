class_name PropHolder
extends Node3D
## Rekvisiitan kantasolmu (PropKit): kaikki rekvisiitat ovat tutkittavia (F). Tutkimisen tekstit tulevat `data/props.json` -> `inspect` (rooli -> nimi ja kolme riviä: kuvaus, havainto, arvo).
## Rekvisiitta ei rekisteröidy tutkittavaksi, jos sen yläpuolella on jo oma tutkittava kohde (esine, arkku): kohteen oma teksti on tarkempi.

const inspect_kind_prefix := "prop_"


func _ready() -> void:
	if not has_meta("prop_role"):
		return
	var a: Node = get_parent()
	while a != null:
		if a.is_in_group("inspectables"):
			return
		a = a.get_parent()
	add_to_group("inspectables")


var inspect_kind: String:
	get:
		return inspect_kind_prefix + str(get_meta("prop_role", ""))


func appraise_lines(level: int) -> Array:
	var role := str(get_meta("prop_role", ""))
	var info: Array = DataDB.props.get("inspect", {}).get(role, [])
	if info.is_empty():
		return ["Object"]
	var lines: Array = [str(info[0])]
	for i in range(1, mini(level + 0, info.size())):
		lines.append(str(info[i]))
	return lines
