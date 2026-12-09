extends GutTest

const TEST_PATH := "user://test_settings_shake.json"


func before_each() -> void:
	Settings.path_override = TEST_PATH
	Settings.reset_cache()


func after_each() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	Settings.path_override = ""
	Settings.reset_cache()


func test_legacy_settings_keep_full_shake_and_new_setting_persists() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('{"master": 0.7}')
	file.close()
	assert_eq(Settings.get_value("camera_shake"), 1.0)
	Settings.set_value("camera_shake", 0.25)
	Settings.reset_cache()
	assert_eq(Settings.get_value("camera_shake"), 0.25)


func test_disabling_shake_clears_a_running_effect() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_process(false)
	player.set_physics_process(false)
	player._on_shake(0.5, 1.0)
	player._camera.h_offset = 0.5
	player._camera.v_offset = 0.5
	Settings.set_value("camera_shake", 0.0)
	player._update_camera_shake(0.01)
	assert_eq(player._camera.h_offset, 0.0)
	assert_eq(player._camera.v_offset, 0.0)
	assert_gt(player._shake_time, 0.0)
