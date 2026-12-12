extends GutTest
## Crash-safe saves (core/safe_file.gd): a broken or cut-off save must not lose the world.

const P := "user://test_safe_file.json"


func before_each() -> void:
	SafeFile.delete(P)


func after_each() -> void:
	SafeFile.delete(P)


func test_write_then_read() -> void:
	assert_true(SafeFile.write_json(P, {"a": 1}))
	assert_eq(int(SafeFile.read_json_dict(P)["a"]), 1)
	assert_false(FileAccess.file_exists(P + ".tmp"), "no temporary copy is left behind")


func test_overwrite_keeps_previous_as_backup() -> void:
	SafeFile.write_json(P, {"a": 1})
	SafeFile.write_json(P, {"a": 2})
	assert_eq(int(SafeFile.read_json_dict(P)["a"]), 2)
	assert_true(FileAccess.file_exists(P + ".bak"))
	assert_eq(int(JSON.parse_string(FileAccess.get_file_as_string(P + ".bak"))["a"]), 1)


func test_cut_off_file_falls_back_to_backup() -> void:
	SafeFile.write_json(P, {"a": 1})
	SafeFile.write_json(P, {"a": 2})
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string("{\"a\": 3, \"b\":")   # what a crash in the middle of the old in-place write left
	f.close()
	assert_eq(int(SafeFile.read_json_dict(P)["a"]), 1, "the last good copy is used")


func test_missing_main_file_uses_backup() -> void:
	SafeFile.write_json(P, {"a": 1})
	SafeFile.write_json(P, {"a": 2})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P))
	assert_true(SafeFile.exists(P))
	assert_eq(int(SafeFile.read_json_dict(P)["a"]), 1)


func test_delete_removes_everything() -> void:
	SafeFile.write_json(P, {"a": 1})
	SafeFile.write_json(P, {"a": 2})
	SafeFile.delete(P)
	assert_false(SafeFile.exists(P))
	assert_eq(SafeFile.read_json_dict(P), {})


func test_world_state_survives_a_broken_write() -> void:
	var old := WorldState.path_override
	WorldState.path_override = P
	var w := WorldState.create(42, str(DataDB.regions["start_region"]))
	assert_true(w.write())
	assert_true(w.write())
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string("{\"version\": ")
	f.close()
	var back := WorldState.read()
	WorldState.path_override = old
	assert_not_null(back, "a cut-off world file falls back to the previous save instead of starting a new world")
	if back != null:
		assert_eq(back.world_seed, 42)
