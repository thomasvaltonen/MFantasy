extends Node
## Kaatumisjälki: moottorin kaatuminen (c0000005, c0000374) ei kirjoita lokiin mitään. Siksi istunnon tila kirjoitetaan levylle 1 s välein
## (alue, sijainti, kuva-ajat, muisti) ja puhdas poistuminen merkitään. Jos seuraavassa käynnistyksessä edellinen istunto ei päättynyt puhtaasti,
## kirjataan lokiin ja pysyvään `user://logs/crashes.log`-tiedostoon, mihin tilanteeseen peli kaatui.

const TRAIL := "user://logs/session_trail.json"
const HISTORY := "user://logs/crashes.log"
var _t := 0.0
var _started := ""


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)   # testiajot eivät tuota kaatumisjälkeä
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("user://logs")
	_started = Time.get_datetime_string_from_system()
	_report_previous()
	_write(false)


func _report_previous() -> void:
	if not FileAccess.file_exists(TRAIL):
		return
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRAIL))
	if not (v is Dictionary) or bool(v.get("clean", true)):
		return
	var line := "KAATUMINEN: edellinen istunto (alkoi %s, viimeinen jälki %s) ei päättynyt puhtaasti: %s" % [v.get("started", "?"), v.get("time", "?"), JSON.stringify(v)]
	push_error(line)
	var f := FileAccess.open(HISTORY, FileAccess.READ_WRITE if FileAccess.file_exists(HISTORY) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line(line)
		f.close()


func _write(clean: bool) -> void:
	var d := {"clean": clean, "started": _started, "time": Time.get_datetime_string_from_system(), "uptime_s": snappedf(Time.get_ticks_msec() / 1000.0, 0.1),
		"fps": Engine.get_frames_per_second(), "mem_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "version": Engine.get_version_info().get("string", "")}
	if GameState != null and GameState.world != null:
		d["region"] = GameState.world.current_region
	var p: Node3D = null
	if is_inside_tree():   # poistuttaessa (PREDELETE) puuta ei enää ole
		p = get_tree().get_first_node_in_group("player") as Node3D
	if p != null:
		d["pos"] = [snappedf(p.global_position.x, 0.1), snappedf(p.global_position.y, 0.1), snappedf(p.global_position.z, 0.1)]
	var f := FileAccess.open(TRAIL, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()   # sulku tyhjentää levylle


func _process(delta: float) -> void:
	_t += delta
	if _t >= 1.0:
		_t = 0.0
		_write(false)


func _notification(what: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		_write(true)
