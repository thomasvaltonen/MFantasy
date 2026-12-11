extends GutTest
## Äänet: nimeämissääntö, jokaisella tiedostolla on CREDITS-rivi, NC-äänet on merkitty ⚠️, tarvittavat äänet löytyvät, variaatiota toistuviin ääniin.

func _files(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".import"):
			out.append(f)
	return out


func test_every_sound_file_follows_the_naming_rule_and_is_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.md")
	for dir in ["res://assets/audio/sfx/", "res://assets/audio/mood/"]:
		for f in _files(dir):
			var info := Sfx.parse_name(f)
			assert_false(info.is_empty(), "%s noudattaa nimeämissääntöä <tunnus>_<n>_<lisenssi>" % f)
			assert_true(credits.contains(f), "%s on kirjattu CREDITS.md:hen" % f)
			if str(info.get("lic", "")) == "nc":
				for line in credits.split("\n"):
					if line.contains(f):
						assert_true(line.contains("⚠️"), "%s: ei-kaupallinen lisenssi on merkitty ⚠️" % f)


func test_required_sounds_exist_and_repeating_sounds_have_variation() -> void:
	var ids := {}
	for f in _files("res://assets/audio/sfx/"):
		var info := Sfx.parse_name(f)
		ids[info["id"]] = int(ids.get(info["id"], 0)) + 1
	for id in DataDB.audio["required"]:
		assert_true(ids.has(id), "ääni %s on olemassa" % id)
	for id in ["swing_light", "hit", "hurt", "eat", "dodge", "step_stone", "step_gravel"]:
		assert_gte(int(ids.get(id, 0)), 2, "%s: toistuvalla äänellä on vähintään 2 variaatiota" % id)


func test_moods_and_surfaces_resolve_for_every_region() -> void:
	for rid in DataDB.regions["regions"]:
		assert_true(ResourceLoader.exists("res://assets/audio/mood/%s_cc0.wav" % Audio.mood_for(rid)), "%s: tunnelma löytyy" % rid)
		assert_true(DataDB.audio["required"].has("step_" + Audio.surface_for(rid)), "%s: askelpinta" % rid)
	assert_true(ResourceLoader.exists("res://assets/audio/mood/%s_cc0.wav" % DataDB.audio["moods"]["start"]))
	assert_true(ResourceLoader.exists("res://assets/audio/mood/%s_cc0.wav" % DataDB.audio["moods"]["intro"]))


## 11.12.2026: a 245 s file under "roar" kept a golem's slam sounding for minutes. A one-shot is short, or has its own length limit.
func test_no_one_shot_runs_on() -> void:
	var limits: Dictionary = DataDB.audio["max_len_s"]
	for f in _files("res://assets/audio/sfx/"):
		var id := str(Sfx.parse_name(f)["id"])
		if id == "fire_loop" or limits.has(id):
			continue
		var length := (load("res://assets/audio/sfx/" + f) as AudioStream).get_length()
		assert_lte(length, float(DataDB.audio["max_len_default_s"]), "%s is %.1f s long" % [f, length])
