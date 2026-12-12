extends Node
## Intro -> peli -siirtymän mittaus (IKKUNALLISENA, piirto mukana): godot --path . debug/runs/intro_run.tscn -- full|skip [siemen]
## Raportoi: pimeä aika ennen intron alkua, aika intron lopusta (loppuun asti / ohituksen alusta) siihen, kun pelaaja saa ohjauksen, ja pisin yksittäinen kuva-aika
## intron alusta pelin alkuun (+1 s). Kuva-ajat mitataan oikeilla kuvaväleillä (Time-kello), ei vain _process-deltalla.

var _mode := "full"
var _w: World
var _t0 := 0
var _intro_t0 := 0
var _end_t := 0
var _play_t := 0
var _last := 0
var _max_ms := 0.0
var _max_at := 0.0
var _measuring := false
var _tail := 0.0
var _skip_after := 2.0
var _skipped := false
var _frames := 0
var _slow := 0   # yli 50 ms kuvat


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_mode = a[0] if a.size() > 0 else "full"
	var seed_v := int(a[1]) if a.size() > 1 else 7
	GameState.new_world(seed_v)
	GameState.intro_pending = true
	GameState.autosave_enabled = false
	Engine.max_fps = 0
	_w = load("res://world/world.tscn").instantiate()
	_w.intro_started.connect(_on_intro_started)
	_w.intro_ended.connect(_on_intro_ended)
	_w.play_started.connect(_on_play_started)
	_t0 = Time.get_ticks_msec()
	add_child(_w)
	_last = Time.get_ticks_usec()


func _on_intro_started() -> void:
	_intro_t0 = Time.get_ticks_msec()
	_measuring = true
	print("INTRO alkoi: pimeää aikaa ennen introa %.2f s" % (float(_intro_t0 - _t0) / 1000.0))


func _on_intro_ended(skipped: bool) -> void:
	_end_t = Time.get_ticks_msec()
	print("INTRO päättyi (ohitettu=%s) %.1f s intron alusta" % [str(skipped), float(_end_t - _intro_t0) / 1000.0])


func _on_play_started() -> void:
	_play_t = Time.get_ticks_msec()
	print("PELI alkoi: ohjaus %.2f s intron lopusta/ohituksen alusta" % (float(_play_t - _end_t) / 1000.0))
	_tail = 1.0


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := float(now - _last) / 1000.0
	_last = now
	_frames += 1
	if _measuring:
		if ms > _max_ms:
			_max_ms = ms
			_max_at = float(Time.get_ticks_msec() - _intro_t0) / 1000.0
		if ms > 50.0:
			_slow += 1
	if _mode == "skip" and not _skipped and _measuring and float(Time.get_ticks_msec() - _intro_t0) / 1000.0 > _skip_after and _w.intro != null:
		_skipped = true
		_w.intro._held["k1"] = true   # pidetään näppäintä pohjassa (ohitus)
		_skip_start = Time.get_ticks_msec()
		print("OHITUS alkaa (pito) %.1f s intron alusta; alue valmis=%s" % [float(_skip_start - _intro_t0) / 1000.0, str(_w._build_done)])
	if _tail > 0.0:
		_tail -= delta
		if _tail <= 0.0:
			print("RAPORTTI: pisin kuva-aika %.1f ms (%.1f s intron alusta), yli 50 ms kuvia %d, kuvia %d" % [_max_ms, _max_at, _slow, _frames])
			get_tree().quit()


var _skip_start := 0
