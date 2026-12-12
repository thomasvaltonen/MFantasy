extends Node
## Pelikamera jokaisella pelaajan muodolla oikeassa maailmassa: tähtäin ja hahmo samassa kuvassa; tulostaa pään korkeuden ja pivotin korkeuden.
## Käyttö: godot --path . debug/shots/camera_forms.tscn -- <kuvan-etuliite> [muodot pilkulla] --no-enemies

func _ready() -> void:
	var a: Array = Array(OS.get_cmdline_user_args()).filter(func(s): return not str(s).begins_with("--"))
	Intro.prologue_enabled = false
	Instinct.enabled = false
	RunState.start_form = "goblin_baby"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(321)
	GameState.intro_pending = false
	GameState.dry_start = true
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var run := GameState.run
	var ids: Array = (a[1] as String).split(",") if a.size() > 1 else run.forms.keys()
	for id in ids:
		run.form_id = str(id)
		w.player._apply_form()
		w.player._refresh_derived()
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(str("%s_%s.png" % [a[0], id]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], id])
		var head: float = w.player._head_top
		print("kamera %s: paa %.2f m, pivot %.2f m, etaisyys %.2f m" % [id, head, w.player._cam_pivot.global_position.y - w.player.global_position.y, w.player._spring.spring_length])
	get_tree().quit()
