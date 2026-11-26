class_name Awareness
extends RefCounted
## Yhteinen ärsykejärjestelmä (tilannetaju): tapahtumat (toverin kuolema, pesän tuho) leviävät aistien kautta säteen mukaan, ei koko kartalle.
## Reaktiot ovat lajikohtaisia (Enemy.on_event, lukuarvot data/ecology.json `awareness`); myöhemmin tähän liitetään opportunismi (raadonsyönti, lajien yllyttäminen).

static func cfg() -> Dictionary:
	return DataDB.ecology["awareness"]


## Levittää tapahtuman kaikille säteen sisällä oleville eläville vihollisille. kind: "death" | "nest_destroyed". nest_id: tapahtuman pesä ("" jos ei pesää).
static func broadcast(tree: SceneTree, kind: String, pos: Vector3, source: Node = null, nest_id: String = "", radius_override: float = -1.0) -> int:
	var radius := radius_override if radius_override >= 0.0 else float(cfg()["%s_radius" % kind])
	var n := 0
	for e in tree.get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or en == source or en.is_dead:
			continue
		if Vector2(en.global_position.x - pos.x, en.global_position.z - pos.z).length() > radius:
			continue
		if en.on_event(kind, pos, source, nest_id):
			n += 1
	return n
