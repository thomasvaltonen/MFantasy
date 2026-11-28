extends Node
## Kehittäjäkäynnistin: ulkoalueelle tielle kylän ulkopuolelle, huppu päässä, vähän vaihdettavaa. Tallennus pois päältä.
## HUOM: new_world nollaa oletustallennuspaikan, joten aja erillisellä APPDATA-kansiolla.
## Käyttö: APPDATA=<tmp> tools\godot.cmd --path . debug/play_outdoor.tscn   (ikkunallinen)
func _ready() -> void:
	Intro.prologue_enabled = false
	RunState.start_form = "goblin_weak"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	var waited := 0
	while waited < 40000 and (w.region == null or w.player == null or w.region.get_node_or_null("VillageWatch") == null):
		await get_tree().process_frame
		waited += 1
	await get_tree().create_timer(1.0).timeout
	var reg := w.region
	var c: Vector2 = reg.outdoor.village_center
	var pos := Vector2(3.0, 6.0)   # luolansuun puolella tiellä: metsätie alkaa edessä
	c = Vector2(9.8, 19.4)
	var g: Variant = reg.outdoor.ground_at(pos.x, pos.y)
	if g != null:
		w.player.global_position = (g as Vector3) + Vector3(0, 0.6, 0)
		w.player._yaw = atan2(c.x - pos.x, c.y - pos.y) + PI
		w.player.facing = w.player._yaw
	GameState.run.flags["hooded"] = true
	GameState.run.pouch["glow_mushroom"] = 10
	GameState.run.pouch["raw_meat"] = 6
	GameState.run.pouch["mineral"] = 14
	Events.message.emit("[Test start: your hood is up (J). The forest road is ahead, the village beyond it]", "info")
