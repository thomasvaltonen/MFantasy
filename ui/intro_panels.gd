class_name IntroPanels
extends Node
## Intron alkuosa still-kuvina (sarjakuvamainen): yksi kuva kerrallaan, hidas zoomaus ja siirto, enintään kaksi virkettä tekstiä, äänet kuvan mukana.
## Data: data/intro_panels.json (kuvat assets/intro/panels/). Sama rajapinta kuin IntroPrologue: `finished`, `t`, `length`, `done`.
## Kuvat ovat paikkamerkkejä (renderöity 3D-näyttämöstä); ne voi vaihtaa samannimisiin tiedostoihin ilman koodimuutosta.

signal finished

const DATA_PATH := "res://data/intro_panels.json"

var t := 0.0
var length := 0.0
var done := false

var _panels: Array = []
var _starts: PackedFloat32Array = PackedFloat32Array()
var _layer: CanvasLayer
var _img_a: TextureRect
var _img_b: TextureRect
var _caption: BandLabel
var _black: ColorRect
var _cues: Array = []
var _next_cue := 0
var _streams := {}
var _loops := {}
var _cur := -1
var _textures := {}


static func load_panels() -> Array:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary and (d as Dictionary).has("panels"):
		return (d as Dictionary)["panels"]
	return []


## Onko kuvasarja käytettävissä (data ja kaikki kuvat olemassa).
static func available() -> bool:
	var ps := load_panels()
	if ps.is_empty():
		return false
	for p in ps:
		if not ResourceLoader.exists(str((p as Dictionary)["image"])):
			return false
	return true


func _ready() -> void:
	_panels = load_panels()
	var acc := 0.0
	for p in _panels:
		_starts.append(acc)
		acc += float((p as Dictionary).get("dur", 5.0))
	length = acc
	_layer = CanvasLayer.new()
	_layer.layer = 12
	add_child(_layer)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_black)
	_img_a = _make_img()
	_img_b = _make_img()
	_caption = BandLabel.new(28, UiStyle.TEXT, 0.62, 980.0)
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.offset_bottom = -64
	_caption.text = ""
	_layer.add_child(_caption)
	_build_cues()
	for p in _panels:
		ResourceLoader.load_threaded_request(str((p as Dictionary)["image"]))   # kuvat taustalla: ei nykäystä kuvan vaihtuessa
	_update()


func _make_img() -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED   # kuvaa ei leikata: sarjakuvaruudut ovat leveitä, mustat reunat ovat osa ilmettä
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	_layer.add_child(r)
	_layer.move_child(r, _layer.get_child_count() - 1)
	return r


func _process(delta: float) -> void:
	if done:
		return
	t += delta
	_update()
	if t >= length:
		done = true
		_stop_all()
		finished.emit()


func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		var st := ResourceLoader.load_threaded_get_status(path)
		_textures[path] = ResourceLoader.load_threaded_get(path) if st != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(path)
	return _textures[path]


func _panel_at(tt: float) -> int:
	var idx := 0
	for i in _starts.size():
		if tt >= _starts[i]:
			idx = i
	return idx


func _update() -> void:
	if _panels.is_empty():
		return
	var i := _panel_at(t)
	var p: Dictionary = _panels[i]
	var dur := float(p.get("dur", 5.0))
	var lt := t - _starts[i]
	if i != _cur:
		# edellinen kuva jää taustalle ja häipyy uuden alta
		var prev := _img_b
		_img_b = _img_a
		_img_a = prev
		_img_a.texture = _tex(str(p["image"]))
		_img_a.modulate.a = 0.0
		_layer.move_child(_img_a, _layer.get_child_count() - 1)
		_layer.move_child(_caption, _layer.get_child_count() - 1)
		_cur = i
	var fin := float(p.get("fade_in", 0.8))
	_img_a.modulate.a = clampf(lt / maxf(fin, 0.01), 0.0, 1.0)
	_img_b.modulate.a = 1.0 - _img_a.modulate.a if _img_a.modulate.a < 1.0 else 0.0
	# hidas zoomaus ja siirto (Ken Burns): z = [alku, loppu], pan = [x0, y0, x1, y1] kuvan osuuksina
	var k := clampf(lt / dur, 0.0, 1.0)
	var z: Array = p.get("zoom", [1.06, 1.14])
	var pan: Array = p.get("pan", [0.0, 0.0, 0.0, 0.0])
	var vs := get_viewport().get_visible_rect().size
	var sc := lerpf(float(z[0]), float(z[1]), k)
	_img_a.pivot_offset = vs * 0.5
	_img_a.scale = Vector2(sc, sc)
	_img_a.position = Vector2(lerpf(float(pan[0]), float(pan[2]), k) * vs.x, lerpf(float(pan[1]), float(pan[3]), k) * vs.y)
	# lopussa kuva häipyy mustaan, jos paneeli on merkitty (fade_out)
	var fout := float(p.get("fade_out", 0.0))
	if fout > 0.0 and lt > dur - fout:
		_img_a.modulate.a = minf(_img_a.modulate.a, clampf((dur - lt) / fout, 0.0, 1.0))
	# teksti: enintään kaksi virkettä, ei loppupisteitä
	var txt := str(p.get("text", ""))
	if txt != "":
		var ta := smoothstep(0.7, 1.5, lt) * (1.0 - smoothstep(dur - 0.7, dur - 0.1, lt))
		_caption.text = UiStyle.no_stops(txt)
		_caption.modulate.a = ta
	else:
		_caption.text = ""
	_run_cues()


# --- Äänet ---------------------------------------------------------------------------------------

func _build_cues() -> void:
	for i in _panels.size():
		var p: Dictionary = _panels[i]
		for c in p.get("sfx", []):
			_cues.append([_starts[i] + float(c[0]), "play", c])
		for c in p.get("loops", []):
			_cues.append([_starts[i] + float(c[0]), "loop", c])
		for c in p.get("stops", []):
			_cues.append([_starts[i] + float(c[0]), "stop", c])
	_cues.sort_custom(func(a, b) -> bool: return float(a[0]) < float(b[0]))


func _run_cues() -> void:
	while _next_cue < _cues.size() and float((_cues[_next_cue] as Array)[0]) <= t:
		var c: Array = _cues[_next_cue]
		var a: Array = c[2]
		match str(c[1]):
			"play":
				_shot_play(str(a[1]), float(a[2]) if a.size() > 2 else 0.0, float(a[3]) if a.size() > 3 else 1.0)
			"loop":
				_loop_start(str(a[1]), float(a[2]) if a.size() > 2 else -20.0)
			"stop":
				_loop_stop(str(a[1]))
		_next_cue += 1


func _stream(sname: String) -> AudioStream:
	if not _streams.has(sname):
		var p := "res://assets/audio/intro/%s.wav" % sname
		_streams[sname] = load(p) if ResourceLoader.exists(p) else null
	return _streams[sname]


func _shot_play(sname: String, db := 0.0, pitch := 1.0) -> void:
	var s := _stream(sname)
	if s == null:
		return
	var pl := AudioStreamPlayer.new()
	pl.stream = s
	pl.volume_db = db
	pl.pitch_scale = pitch
	add_child(pl)
	pl.play()
	pl.finished.connect(pl.queue_free)


func _loop_start(sname: String, db: float) -> void:
	var s := _stream(sname)
	if s == null or _loops.has(sname):
		return
	var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = w.data.size() / 2
	var pl := AudioStreamPlayer.new()
	pl.stream = w
	pl.volume_db = db
	add_child(pl)
	pl.play()
	_loops[sname] = pl


func _loop_stop(sname: String) -> void:
	if _loops.has(sname):
		(_loops[sname] as AudioStreamPlayer).queue_free()
		_loops.erase(sname)


func _stop_all() -> void:
	for k in _loops.keys():
		_loop_stop(str(k))
