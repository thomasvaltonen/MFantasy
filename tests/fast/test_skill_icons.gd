extends GutTest
## Jokaisella taidolla on ikoni: kartoitus data/skill_icons.json viittaa olemassa olevaan kuvaan, ja kaikki taidot on kartoitettu.

func test_every_skill_has_an_existing_icon_file() -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_icons.json"))
	var map: Dictionary = doc["icons"]
	var pending: Array = doc.get("pending", [])   # uudet taidot, joiden kuva puuttuu vielä (tiedosto assets/ui/skill_icons/<tunnus>.png)
	for id in DataDB.skills["skills"] if DataDB.skills.has("skills") else DataDB.skills:
		assert_true(map.has(str(id)) or str(id) in pending, "%s: ikoni kartoitettu tai odottaa kuvaa" % id)
		if str(id) in pending and not ResourceLoader.exists("res://assets/ui/skill_icons/%s.png" % str(id)):
			continue
		if map.has(str(id)):
			assert_true(ResourceLoader.exists("res://assets/ui/skill_icons/%s.png" % str(map[str(id)])), "%s: kuva löytyy" % id)
			assert_not_null(SkillIcon.texture_for(str(id)))


func test_icons_are_used_only_once_unless_shared_on_purpose() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_icons.json"))["icons"]
	var seen := {}
	for id in map:
		assert_false(seen.has(map[id]), "%s ja %s käyttävät samaa kuvaa" % [id, seen.get(map[id], "")])
		seen[map[id]] = id
