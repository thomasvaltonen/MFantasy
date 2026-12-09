extends GutTest

const TEST_PATH := "user://test_settings_captions.json"

var _sfx_silent: bool


func before_each() -> void:
	Settings.path_override = TEST_PATH
	Settings.reset_cache()
	_sfx_silent = Sfx.silent
	Sfx.silent = false


func after_each() -> void:
	Sfx.silent = _sfx_silent
	DirAccess.remove_absolute(TEST_PATH)
	Settings.path_override = ""
	Settings.reset_cache()


func test_captions_are_opt_in_and_respect_audio_range_and_cooldown() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.current = true
	await get_tree().process_frame
	watch_signals(Events)
	assert_eq(Settings.get_value("sound_captions"), 0.0)
	Sfx.play_at("telegraph", camera.global_position, 0.0, 0.0)
	assert_signal_not_emitted(Events, "sound_caption")

	Settings.set_value("sound_captions", 1.0)
	Sfx.play_at("telegraph", camera.global_position + Vector3.RIGHT * 100.0)
	Sfx.play_at("telegraph", camera.global_position, -50.0, 0.0)
	assert_signal_not_emitted(Events, "sound_caption")
	Sfx.play_at("telegraph", camera.global_position, 0.0, 0.0)
	assert_signal_emit_count(Events, "sound_caption", 1)
	Sfx.play_at("telegraph", camera.global_position, 0.0, 1.0)
	assert_signal_emit_count(Events, "sound_caption", 1)
