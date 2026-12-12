class_name BugReport
extends RefCounted
## F8-bugiraportti: tallentaa kuvakaappauksen, pelaajan sijainnin, kameran suunnan, alueen, siemenen ja ajan kansioon user://bugreports/<aika>/.
## Raportin sijainnin voi avaa pelissä työkalulla `debug/bugs/bug_open.tscn` (ks. CLAUDE.md).

static var dir_override := ""


static func base_dir() -> String:
	return dir_override if dir_override != "" else "user://bugreports"


## Kuvakaappaus ennen tekstikentän avaamista (kenttä ei näy kuvassa); null ilman ikkunaa.
static func snapshot(tree: SceneTree) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var img := tree.root.get_viewport().get_texture().get_image()
	return img if img != null and not img.is_empty() else null


## Tallentaa raportin (valinnainen teksti ja etukäteen otettu kuva); palauttaa kansion polun (tyhjä, jos tallennus epäonnistui).
static func capture(tree: SceneTree, note: String = "", img: Image = null) -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var dir := "%s/%s" % [base_dir(), stamp]
	DirAccess.make_dir_recursive_absolute(dir)
	var player := tree.get_first_node_in_group("player") as Player
	var cam := tree.root.get_viewport().get_camera_3d()
	var w: WorldState = GameState.world
	var report := {
		"note": note,
		"time": Time.get_datetime_string_from_system(),
		"region": w.current_region if w != null else "",
		"seed": w.world_seed if w != null else 0,
		"play_seconds": w.play_seconds if w != null else 0.0,
		"game_hours": w.game_hours if w != null else 0.0,
		"player_pos": _v(player.global_position) if player != null else [0, 0, 0],
		"player_yaw": player._yaw if player != null else 0.0,
		"player_pitch": player._pitch if player != null else 0.0,
		"camera_pos": _v(cam.global_position) if cam != null else [0, 0, 0],
		"camera_dir": _v(-cam.global_transform.basis.z) if cam != null else [0, 0, -1],
		"form": GameState.run.form_id if GameState.run != null else "",
	}
	var f := FileAccess.open(dir + "/report.json", FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(report, "  "))
	f.close()
	if img != null:
		img.save_png(dir + "/screenshot.png")
	return dir


static func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


static func read(dir: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "/report.json"))
	return parsed if parsed is Dictionary else {}


## Uusin raportti (kansion polku) tai tyhjä.
static func latest() -> String:
	var best := ""
	for d in DirAccess.get_directories_at(base_dir()):
		if d > best:
			best = d
	return "%s/%s" % [base_dir(), best] if best != "" else ""


## Kaikki raportit vanhimmasta uusimpaan: [{dir, time, region, note}].
static func list() -> Array:
	var out: Array = []
	var dirs := Array(DirAccess.get_directories_at(base_dir()))
	dirs.sort()
	for d in dirs:
		var path := "%s/%s" % [base_dir(), d]
		var r := read(path)
		if not r.is_empty():
			out.append({"dir": path, "time": str(r.get("time", "")), "region": str(r.get("region", "")), "note": str(r.get("note", "")), "status": str(r.get("status", "Avoin")), "summary": str(r.get("summary", ""))})
	return out


const STATUSES := ["Avoin", "Korjattu, tarkistettu", "Korjattu, tarkistamatta pelissä", "Odottaa vahvistusta"]


## Merkitsee raportin tilan ja ratkaisun tiivistelmän (CLAUDE.md, Bugiraportit); palauttaa false, jos raporttia ei löydy tai tila on tuntematon.
static func mark(dir: String, status: String, summary: String = "") -> bool:
	var r := read(dir)
	if r.is_empty() or not status in STATUSES:
		return false
	r["status"] = status
	r["summary"] = summary
	var f := FileAccess.open(dir + "/report.json", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(r, "  "))
	f.close()
	return true
