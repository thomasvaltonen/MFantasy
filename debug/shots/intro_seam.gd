extends Node
## Intron ja pelin saumakohdan vertailu (IKKUNALLISENA): godot --path . debug/shots/intro_seam.tscn -- <kuvakansio> [siemen]
## Ottaa kuvan hetkeä ennen intron loppua (a.png) ja pelin ensimmäisestä kuvasta (b.png), laskee erokuvan (diff.png) ja tulostaa eron tunnusluvut.

var _w: World
var _out := "res://debug/output/seam"
var _a: Image
var _state := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_out = a[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("res://") else _out)
	GameState.new_world(int(a[1]) if a.size() > 1 else 7)
	GameState.intro_pending = true
	GameState.autosave_enabled = false
	_w = load("res://world/world.tscn").instantiate()
	_w.play_started.connect(_on_play)
	add_child(_w)


func _process(_d: float) -> void:
	if _state == 0 and _w.intro != null and _w._build_done:
		_w.intro._t = Intro.LENGTH - 3.0   # ohitetaan alkuosa (kamera ja tehosteet ovat funktioita ajasta)
		_state = 1
	elif _state == 1 and _w.intro != null and _w.intro._t >= Intro.LENGTH - 0.3:
		_state = 2
		await RenderingServer.frame_post_draw
		_a = get_viewport().get_texture().get_image()
		_a.save_png(_out.path_join("a.png"))
		print("A otettu t=%.2f" % _w.intro._t)


func _on_play() -> void:
	if _a == null:
		print("EI A-kuvaa"); get_tree().quit(); return
	for i in 3:
		await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	b.save_png(_out.path_join("b.png"))
	var d := Image.create(b.get_width(), b.get_height(), false, Image.FORMAT_RGB8)
	var sum := 0.0
	var big := 0
	for y in b.get_height():
		for x in b.get_width():
			var ca := _a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var e := (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			sum += e
			if e > 0.08:
				big += 1
			d.set_pixel(x, y, Color(e * 4.0, e * 4.0, e * 4.0))
	d.save_png(_out.path_join("diff.png"))
	print("EROTUS: keskiarvo %.4f, yli 8 %% eroavia pikseleitä %.2f %%" % [sum / float(b.get_width() * b.get_height()), 100.0 * big / float(b.get_width() * b.get_height())])
	get_tree().quit()
