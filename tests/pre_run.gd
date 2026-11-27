extends GutHookScript
## Ennen testejä: roguelite-muistit erilliseen tiedostoon, jottei pelaajan oikea meta-tiedosto sotkeudu.


const TEST_LIMIT_S := 120.0   # yksittäisen testin aikaraja: jumittunut testi kaatuu virheeseen eikä jää odottamaan
var _started := 0.0
var _current := ""


func run() -> void:
	_install_watchdog()
	# Testit eivät saa koskea pelaajan oikeaan maailmaan tai tallennukseen
	WorldState.path_override = "user://test_world.json"
	Save.path_override = "user://test_save.json"
	GameState.world = null
	RunState.start_form = "goblin_weak"   # tests start from the grown-up start form; the baby form has its own tests
	GameState.dry_start = true   # the real start is the bottom of the start pool (swimming: no attacks, no rest); most tests need dry land
	Instinct.enabled = false   # the first-encounter calm would change enemy behaviour in other tests; test_instinct turns it on
	GameState.saving_enabled = true   # testit käyttävät omia tallennuspolkujaan; pelissä tallennus on pois (25.11.), tallennusta testaavat testit tarvitsevat sen päälle
	for f in ["user://test_world.json", "user://test_save.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## Valvoja: jos yksi testi kestää yli aikarajan (esim. jumittunut pysäytys tai odotus), ajo päättyy virheeseen ja testin nimi tulostetaan.
func _install_watchdog() -> void:
	var limit := float(OS.get_environment("TEST_LIMIT_S")) if OS.get_environment("TEST_LIMIT_S") != "" else TEST_LIMIT_S
	gut.start_test.connect(func(test_name: String) -> void:
		_started = Time.get_ticks_msec() / 1000.0
		var so = gut.get_current_script_object()
		_current = "%s::%s" % [str(so.get_script().resource_path) if so != null else "?", test_name])
	gut.end_test.connect(func() -> void: _current = "")
	var t := Timer.new()
	t.wait_time = 3.0
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.autostart = true
	gut.add_child(t)
	t.timeout.connect(func() -> void:
		if _current != "" and Time.get_ticks_msec() / 1000.0 - _started > limit:
			printerr("TESTI AIKAKATKAISU (yli %.0f s): %s" % [limit, _current])
			print("TESTI AIKAKATKAISU (yli %.0f s): %s" % [limit, _current])
			gut.get_tree().quit(3))
