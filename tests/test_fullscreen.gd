extends GutTest
## Koko näytön asetus: oletuksena päällä, vaihtuu ja tallentuu (ikkunatilaa ei muuteta headless-ajossa).

func test_fullscreen_defaults_on_and_toggles() -> void:
	Settings.path_override = "user://test_settings_fs.json"
	Settings.reset_cache()
	assert_gte(Settings.get_value("fullscreen"), 0.5, "koko näyttö on oletuksena päällä")
	Settings.toggle_fullscreen()
	assert_lt(Settings.get_value("fullscreen"), 0.5)
	Settings.reset_cache()
	assert_lt(Settings.get_value("fullscreen"), 0.5, "valinta tallentui")
	Settings.toggle_fullscreen()
	assert_gte(Settings.get_value("fullscreen"), 0.5)
	DirAccess.remove_absolute("user://test_settings_fs.json")
	Settings.path_override = ""
	Settings.reset_cache()
