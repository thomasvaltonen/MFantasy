extends GutHookScript
## Ennen testejä: roguelite-muistit erilliseen tiedostoon, jottei pelaajan oikea meta-tiedosto sotkeudu.


func run() -> void:
	Meta.path_override = "user://test_meta.json"
	Meta.reset_cache()
	if FileAccess.file_exists("user://test_meta.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_meta.json"))
