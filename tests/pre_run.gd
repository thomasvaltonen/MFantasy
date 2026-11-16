extends GutHookScript
## Ennen testejä: roguelite-muistit erilliseen tiedostoon, jottei pelaajan oikea meta-tiedosto sotkeudu.


func run() -> void:
	Meta.path_override = "user://test_meta.json"
	Meta.reset_cache()
	if FileAccess.file_exists("user://test_meta.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_meta.json"))
	# Testit eivät saa koskea pelaajan oikeaan maailmaan tai tallennukseen
	WorldState.path_override = "user://test_world.json"
	Save.path_override = "user://test_save.json"
	GameState.world = null
	for f in ["user://test_world.json", "user://test_save.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
