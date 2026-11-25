class_name LoadingScreen
extends CanvasLayer
## Latausnäyttö: arvottu tyylitelty kuva ja pieni nauha ("Loading the world"), kun maailma rakentuu tai alue ei ole vielä valmis.
## Kuvat `assets/ui/loading/load_<n>.png` (käyttäjän Meshy-kuvat, ks. CREDITS.md). Pelkkä kuva ilman latausprosenttia: lataus ei raportoi edistymistä.
## Käyttö: `var ls := LoadingScreen.show_on(parent)`, lopuksi `ls.dismiss()` (häivytys ja poisto; toistuva kutsu on ok).

const COUNT := 6
const LAYER := 101   # mustan häivytyskerroksen (100) päällä
const FADE_IN := 0.35
const FADE_OUT := 0.9

var _root: Control
var _gone := false
static var _last := 0
static var active: LoadingScreen   # näkyvissä oleva latausnäyttö (säilyy sceneraidan vaihdon yli, kun se on lisätty juureen)


static func show_on(parent: Node, text := "Loading the world") -> LoadingScreen:
	if DisplayServer.get_name() == "headless":
		return null   # testit: ei kuvaa
	if active != null and is_instance_valid(active) and not active._gone:
		return active   # jo näkyvissä (aloitusnäytön valmiiksi näyttämä): ei harmaata väliruutua eikä toista kuvaa
	var ls := LoadingScreen.new()
	active = ls
	ls.layer = LAYER
	parent.add_child(ls)
	ls._build(text)
	return ls


static func pick() -> int:
	var n := randi() % COUNT + 1
	if n == _last:
		n = n % COUNT + 1   # ei samaa kuvaa kahdesti peräkkäin
	_last = n
	return n


func _build(text: String) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiStyle.make_theme()
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var path := "res://assets/ui/loading/load_%d.png" % pick()
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# kuvat ovat hyvin tummia (keskiarvo 17-41 / 255): gamma ja nosto tuovat muodot näkyviin
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;
void fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(pow(c.rgb, vec3(0.5)) * 1.15, c.a); }"
		var smat := ShaderMaterial.new()
		smat.shader = sh
		tr.material = smat
		_root.add_child(tr)
	var band := BandLabel.new(UiStyle.F_BODY, UiStyle.TEXT, 0.5)
	band.text = text
	band.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	band.grow_horizontal = Control.GROW_DIRECTION_BOTH
	band.grow_vertical = Control.GROW_DIRECTION_BEGIN
	band.offset_bottom = -56
	_root.add_child(band)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE_IN)


func dismiss() -> void:
	if _gone or not is_instance_valid(self):
		return
	_gone = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)
