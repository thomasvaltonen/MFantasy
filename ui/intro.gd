class_name Intro
extends Node3D
## Intro uuden maailman alussa (~40 s): pelimoottorilla tehty, ei dialogia eikä kertojaa. Kamera lipuu pimeän luolan läpi,
## muutama järjestelmäviesti ilmestyy, ja goblin herää. Ohitus: pidä mitä tahansa näppäintä pohjassa. Päättyy häivytykseen peliin.

const GAME_SCENE := "res://world/world.tscn"
const SKIP_HOLD := 1.3
const SEAM_T := 32.0   ## 3D-alkuosan jälkeen herätys alkaa tästä hetkestä (lyhennetty versio)
const PANEL_SEAM_T := 14.0   ## sarjakuva-alkuosan jälkeen herätys alkaa tästä hetkestä: hahmo herää altaassa ja ui reunalle (14-30 s), nousee seisomaan (30-38 s)
const LENGTH := 46.0
const CAM_RADIUS := 0.3
static var return_scene := ""   # esikatselu (testimaailma): palataan tähän intron jälkeen peliin siirtymisen sijaan

signal finished(skipped: bool)   ## upotettu tila: intro päättyi (World vie pelaajan peliin)
var host: World   ## upotettu tila: intro pelataan pelin omassa maailmassa (ei omaa aluetta, ei latausruutua)
var _saved_ambient := 0.0

var _region: Region
var _warm: Thread
var _loading_label: BandLabel
var _cam: Camera3D
var _goblin: Node3D
var _t := 0.0
var _hold := 0.0
var _label: BandLabel
var _hint: BandLabel
var _bar: ProgressBar
var _fade: ColorRect
var _veil: ColorRect
var _veil_mat: ShaderMaterial
var _fill: OmniLight3D
var _ground := Vector3.ZERO
var _water_y := -INF   ## altaan vesipinta (-INF = ei allasta)
var _pool_pos := Vector3.ZERO   ## altaan pohja, josta hahmo herää (sama kuin _ground, jos allasta ei ole)
var _done := false
var _stage := 0
var _next_sound := 0
static var panels_enabled := true   ## alkuosa still-kuvina (data/intro_panels.json); false = 3D-alkuosa
static var prologue_enabled := true   ## intron alkuosa (heimo, heitto, vesi); testit voivat ohittaa
var _pro: Node   # IntroPanels (still-kuvat) tai IntroPrologue (3D, varalla); molemmilla `finished`

## Aistit palaavat vähitellen: ensin äänet, sumea kuva, sitten tarkkuus ja valo. Ei dialogia eikä kertojaa; vain pari järjestelmäviestiä.
const LINES := [
	[14.0, 20.0, "[Tietoisuus palautuu.]", "info"],
	[30.0, 36.0, "[Tila: heikoin kaikista.]", "info"],
]

## Äänet ajan mukaan (sekuntia, äänitunnus, voimakkuus dB, valinnainen kiinteä variaatio): pisaroita ja kaukaisia askelia ennen kuin kuva tarkentuu. Sorasteissa kaksi kiinteää, pehmeintä variaatiota (1. ja 10.), ei satunnaista.
const SOUNDS := [
	[1.5, "drip", -12.0], [4.0, "step_gravel", -22.0, 0], [6.5, "drip", -10.0], [9.0, "breath_heavy", -18.0], [11.0, "step_gravel", -20.0, 9],
	[15.0, "drip", -8.0], [19.0, "breath_heavy", -14.0], [24.0, "drip", -8.0], [34.0, "step_dirt", -8.0],
]

## Kameran avainkohdat hahmon alla olevaan lattiapisteeseen suhteutettuna: [aika, kameran siirtymä, katsepiste]. Aluksi silmien tasolla
## hahmon vierellä, sitten katse nousee valtavaan kattoon; viimeinen kohta on pelikameran asento (lasketaan CameraRig:llä).
const KEYS := [
	[0.0, Vector3(0.55, 0.30, 0.45), Vector3(0.0, 0.08, -0.9)],
	[7.0, Vector3(0.55, 0.33, 0.45), Vector3(0.0, 0.10, -0.9)],
	[14.0, Vector3(0.62, 0.46, 0.40), Vector3(-1.5, 0.9, -2.5)],
	[22.0, Vector3(0.66, 0.66, 0.30), Vector3(-1.0, 6.0, -3.0)],
	[30.0, Vector3(0.70, 0.72, 0.25), Vector3(3.0, 2.6, -7.0)],
	[37.0, Vector3(0.85, 1.05, 1.3), Vector3(0.0, 0.9, 0.0)],
]


## Kameran tila ajanhetkellä t: paikka, katsepiste, kuvakulma, sumeus (mip-taso), tummuus ja kuvan kirkkaus. Solmuista riippumaton (testattavissa).
static func camera_state(t: float, ground: Vector3, yaw: float = 0.0) -> Dictionary:
	var end_pos := CameraRig.camera_position(ground, 1.0, yaw)
	var cp := CameraRig.params(1.0)
	var fwd := Basis.from_euler(Vector3(float(cp["pitch"]), yaw, 0.0)) * Vector3(0, 0, -1)
	var rot := Basis(Vector3.UP, yaw)
	var end_look := end_pos + fwd * 6.0
	var pts: Array = []
	for k in KEYS:
		pts.append([float(k[0]), ground + rot * (k[1] as Vector3), ground + rot * (k[2] as Vector3)])
	pts.append([LENGTH - 2.0, end_pos, end_look])
	pts.append([LENGTH, end_pos, end_look])
	var pos: Vector3 = (pts[0][1] as Vector3)
	var look: Vector3 = (pts[0][2] as Vector3)
	for i in pts.size() - 1:
		var t0: float = pts[i][0]
		var t1: float = pts[i + 1][0]
		if t >= t0 and t <= t1:
			var k := smoothstep(0.0, 1.0, (t - t0) / maxf(t1 - t0, 0.001))
			pos = (pts[i][1] as Vector3).lerp(pts[i + 1][1], k)
			look = (pts[i][2] as Vector3).lerp(pts[i + 1][2], k)
			break
		if t > t1:
			pos = pts[i + 1][1]
			look = pts[i + 1][2]
	var sway := sin(t * 0.7) * 0.015 * clampf(1.0 - t / 30.0, 0.0, 1.0)
	return {
		"pos": pos + Vector3(0, sway, 0), "look": look,
		"fov": lerpf(52.0, 70.0, smoothstep(0.0, 40.0, t)),
		"blur": lerpf(5.5, 0.0, smoothstep(5.0, 34.0, t)),
		"vignette": lerpf(0.95, 0.3, smoothstep(5.0, 34.0, t)) * (1.0 - smoothstep(LENGTH - 8.0, LENGTH - 1.0, t)),
		"bright": lerpf(0.04, 1.0, smoothstep(0.5, 36.0, t)),
		"fill": lerpf(0.0, 1.5, smoothstep(6.0, 34.0, t)) * (1.0 - smoothstep(LENGTH - 8.0, LENGTH - 1.0, t)),
		"amb": 1.0 - smoothstep(LENGTH - 8.0, LENGTH - 1.0, t),   # intron oma ympäristövalo (0 lopussa: kuva = pelin kuva)
	}


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if host != null:
		_region = host.region   # pelin oma alue: ei toista rakennusta
	else:
		_region = Region.new()
		_region.allow_moon = false
		add_child(_region)
		_region.build(str(DataDB.regions["start_region"]), true)
	_ground = _region.spawn_point() - Vector3(0, 0.1, 0)
	if host != null and host.player != null:
		_ground = host.player.global_position   # kamera ja hahmo lasketaan pelaajan todellisesta alkupaikasta
	_pool_pos = _ground
	for w in _region.def["cave"].get("water", []):
		var wc := Vector2(float(w["center"][0]), float(w["center"][1]))
		if wc.distance_to(Vector2(_ground.x, _ground.z)) < float(w["radius"]):
			# aloitus uimaaltaassa: herääminen altaan pohjalla, nousu pinnalle ja pelaaja jatkaa uimalla rannalle
			_water_y = float(w["y"])
	_goblin = GoblinRig.create(Color.WHITE)
	_goblin.scale = Vector3.ONE * 0.62
	_goblin.position = _anchor()
	if host != null and host.player != null:
		host.player.apply_form_to(_goblin)   # pelaajan muodon asento ja ulkoasu
	_goblin.rotation.y = Player.START_YAW
	_goblin.rotation.x = deg_to_rad(-85.0)  # makaa maassa
	_goblin.position.y += 0.15
	add_child(_goblin)
	if Player.HAS_CLUB and host != null and host.player != null:
		GoblinRig.attach_club(_goblin, Vector3(0, 90, 0))   # sama nuija kädessä kuin pelaajalla
	var ap := GoblinRig.anim_player(_goblin)
	if ap != null:
		ap.play("Idle")
	_cam = Camera3D.new()
	_cam.far = 250.0
	add_child(_cam)
	_cam.current = true
	# Intron oma valaistus: pimeä tunnelma säilyy, mutta kuva on luettava (heikko viileä täytevalo kameran mukana, ei pelin valonlähderyhmässä)
	_fill = OmniLight3D.new()
	_fill.light_color = Color(0.75, 0.82, 1.0)
	_fill.omni_range = 9.0
	_fill.light_energy = 0.0
	_fill.shadow_enabled = false
	_cam.add_child(_fill)
	_saved_ambient = _region.env.ambient_light_energy
	_region.env.ambient_light_energy = maxf(_region.env.ambient_light_energy, 0.5)
	_build_ui()
	_place_camera(0.0)
	if host != null and prologue_enabled:
		_pro = IntroPanels.new() if (panels_enabled and IntroPanels.available()) else IntroPrologue.new()
		add_child(_pro)
		_pro.finished.connect(_on_prologue_finished)
		_veil.visible = false
		_goblin.visible = false
	if host == null:
		_start_warm()
	if _pro != null:
		Sfx.set_mood("", 0.5)
		Sfx.set_silent(true)   # alkuosan aikana ei kuulu pelin ääniä (ei tunnelmaa, tehosteita eikä silmukoita); käyttäjä tuo introon sopivat äänet myöhemmin
	else:
		Sfx.set_mood(str(DataDB.audio["moods"]["intro"]), 4.0)
	Sfx.drips_enabled = false


## Hahmon ja kameran ankkuri: altaan pohjasta (herääminen) uiden altaan reunalle, eli pelin aloituspaikkaan (14-30 s).
func _anchor() -> Vector3:
	return _pool_pos.lerp(_ground, smoothstep(0.0, 1.0, (_t - 14.0) / 16.0))


func _place_camera(_dt: float) -> void:
	var st := camera_state(_t, _anchor(), Player.START_YAW)
	_region.env.ambient_light_energy = lerpf(_saved_ambient, maxf(_saved_ambient, 0.5), float(st["amb"]))
	_cam.global_position = st["pos"]
	_cam.fov = float(st["fov"])
	_cam.look_at(st["look"], Vector3.UP)
	_fill.light_color = Color(0.3, 0.7, 0.8) if (_water_y > -INF and _cam.global_position.y < _water_y) else Color(0.75, 0.82, 1.0)   # veden alla sinivihreä
	_fill.light_energy = float(st["fill"])
	_veil_mat.set_shader_parameter("blur", float(st["blur"]))
	_veil_mat.set_shader_parameter("vignette", float(st["vignette"]))
	_veil_mat.set_shader_parameter("bright", float(st["bright"]))


const VEIL_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur = 5.0;
uniform float vignette = 0.9;
uniform float bright = 0.1;
void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, blur).rgb;
	float d = distance(SCREEN_UV, vec2(0.5)) * 1.6;
	float v = 1.0 - clamp(d * d * vignette * 1.4, 0.0, 1.0);
	COLOR = vec4(c * bright * v, 1.0);
}
"""


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiStyle.make_theme()
	layer.add_child(root)
	_label = BandLabel.new(28, UiStyle.GOLD, 0.6, 900.0)
	_label.hide_when_empty = false
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_bottom = -150
	_label.modulate.a = 0.0
	root.add_child(_label)
	_hint = BandLabel.new(14, UiStyle.MUTED.lightened(0.25), 0.5)
	_hint.text = "Pidä mitä tahansa näppäintä pohjassa ohittaaksesi"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -24
	_hint.offset_bottom = -40
	root.add_child(_hint)
	_bar = ProgressBar.new()
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_right = -24
	_bar.offset_bottom = -22
	_bar.custom_minimum_size = Vector2(240, 8)
	_bar.show_percentage = false
	_bar.max_value = SKIP_HOLD
	_bar.modulate.a = 0.0
	root.add_child(_bar)
	var veil_layer := CanvasLayer.new()
	veil_layer.layer = 5
	add_child(veil_layer)
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VEIL_SHADER
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = sh
	_veil.material = _veil_mat
	veil_layer.add_child(_veil)
	if host != null:
		return   # upotettu: pimennys ja silmien aukeaminen kuuluvat World:lle; ei latausruutua, -palkkia eikä -tekstiä
	var fl := CanvasLayer.new()
	fl.layer = 100
	add_child(fl)
	_loading_label = BandLabel.new(26, UiStyle.GOLD, 0.6)
	_loading_label.set_anchors_preset(Control.PRESET_CENTER)
	_loading_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_loading_label.modulate.a = 0.0
	fl.add_child(_loading_label)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 3.0)


func _process(delta: float) -> void:
	if _done:
		return
	if _pro != null:
		_update_skip(delta)   # ohitus toimii alkuosassakin; alkuosa etenee omalla ajallaan
		return
	_t += delta
	_place_camera(delta)
	_update_text()
	_update_sounds()
	_update_goblin()
	_update_skip(delta)
	if _t >= LENGTH:
		_finish(false)


## Alkuosa päättyi mustaan: jatketaan tavalliseen heräämiseen (oma kamera, hahmo ja sumu palaavat).
func _on_prologue_finished() -> void:
	if _pro == null:
		return
	var from_panels := _pro is IntroPanels
	_pro.queue_free()
	_pro = null
	Sfx.set_silent(false)
	if from_panels and host != null:
		# sarjakuvan jälkeen ei herätyskohtausta: pelaaja saa ohjauksen heti altaan pohjalla (silmät aukeavat mustasta) ja uipi itse pintaan
		host.begin_swim_start()
		_finish(false)
		return
	_cam.current = true
	_veil.visible = true
	_goblin.visible = true
	_t = PANEL_SEAM_T if from_panels else SEAM_T   # pinnan murtumisen jälkeen herätys jatkuu lyhennettynä (hahmo nousee ja kamera asettuu pelikameraan)
	while _next_sound < SOUNDS.size() and float((SOUNDS[_next_sound] as Array)[0]) < _t:
		_next_sound += 1
	Sfx.set_mood(str(DataDB.audio["moods"]["intro"]), 3.0)
	_place_camera(0.0)
	# valkoinen häivytys: jatkuu suoraan alkuosan päätöskuvasta
	var wl := CanvasLayer.new()
	wl.layer = 20
	add_child(wl)
	var wr := ColorRect.new()
	wr.color = Color(1, 1, 1, 1)
	wr.set_anchors_preset(Control.PRESET_FULL_RECT)
	wr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wl.add_child(wr)
	var wt := create_tween()
	wt.tween_property(wr, "color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	wt.tween_callback(wl.queue_free)


func _update_sounds() -> void:
	while _next_sound < SOUNDS.size() and _t >= float((SOUNDS[_next_sound] as Array)[0]):
		var snd: Array = SOUNDS[_next_sound]
		Sfx.play(str(snd[1]), 0.0, float(snd[2]), 1.0, -1.0, int(snd[3]) if snd.size() > 3 else -1)
		_next_sound += 1


func _update_text() -> void:
	var shown := false
	for i in LINES.size():
		var l: Array = LINES[i]
		if _t >= float(l[0]) and _t <= float(l[1]):
			if _stage != i + 1:
				_stage = i + 1
				_label.text = UiStyle.no_stops(str(l[2]))
			var fin := smoothstep(0.0, 1.0, (_t - float(l[0])) / 1.0)
			var fout := smoothstep(0.0, 1.0, (float(l[1]) - _t) / 1.0)
			_label.modulate.a = minf(fin, fout)
			shown = true
	if not shown:
		_label.modulate.a = 0.0


## Goblin herää: nousee makuulta pystyyn viimeisen kolmanneksen aikana.
func _update_goblin() -> void:
	var k := smoothstep(0.0, 1.0, clampf((_t - 30.0) / 8.0, 0.0, 1.0))
	_goblin.rotation.y = Player.START_YAW
	_goblin.rotation.x = lerpf(deg_to_rad(-85.0), 0.0, k)
	# Lopussa hahmo on täsmälleen pelaajan mallin paikassa (sama sijainti, katse ja koko)
	var rest := _anchor() + Vector3(0, 0.15, 0)
	if host != null and host.player != null:
		rest = rest.lerp(host.player.global_position, k)
	_goblin.position = rest
	if host != null and host.player != null:
		host.player.sync_vision_light()   # sama katsesuuntavalo kuin pelin ensimmäisessä kuvassa


func _update_skip(delta: float) -> void:
	if not _held.is_empty():
		_hold += delta
	else:
		_hold = maxf(0.0, _hold - delta * 2.0)
	_bar.value = _hold
	_bar.modulate.a = clampf(_hold / 0.25, 0.0, 1.0)
	if _hold >= SKIP_HOLD:
		_finish(true)


func _finish(skipped := false) -> void:
	if _done:
		return
	_done = true
	if host != null:
		finished.emit(skipped)
		return
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.5)
	await tw.finished
	# Jos maailman generointi on kesken, näytetään tunnelmallinen odotus (ei edistymispalkkia)
	if _warm != null and _warm.is_alive():
		_loading_label.text = "Silmät tottuvat pimeään..."
		_loading_label.modulate.a = 0.0
		var lt := create_tween().set_loops()
		lt.tween_property(_loading_label, "modulate:a", 0.9, 1.4)
		lt.tween_property(_loading_label, "modulate:a", 0.25, 1.4)
		while _warm.is_alive():
			await get_tree().process_frame
	if _warm != null:
		_warm.wait_to_finish()
		_warm = null
	var target := return_scene if return_scene != "" else GAME_SCENE
	return_scene = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if target != GAME_SCENE else Input.MOUSE_MODE_CAPTURED
	get_tree().change_scene_to_file(target)


var _held := {}  # tällä hetkellä pohjassa olevat näppäimet, hiiren ja ohjaimen napit


func _input(event: InputEvent) -> void:
	var key := ""
	if event is InputEventKey and not (event as InputEventKey).echo:
		key = "k%d" % (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton:
		key = "m%d" % (event as InputEventMouseButton).button_index
	elif event is InputEventJoypadButton:
		key = "j%d_%d" % [(event as InputEventJoypadButton).device, (event as InputEventJoypadButton).button_index]
	if key == "":
		return
	if event.is_pressed():
		_held[key] = true
	else:
		_held.erase(key)


## Upotettu intro loppuu: pelin ympäristö, ääni ja hahmo palautetaan ja intron solmut poistetaan (World kutsuu, kun alue on valmis).
func _exit_tree() -> void:
	Sfx.set_silent(false)


func end_embedded() -> void:
	Sfx.set_silent(false)
	# Pelaajan hahmo jatkaa samasta animaatiohetkestä kuin intron hahmo (ei hyppyä asennossa)
	if host != null and host.player != null and _goblin != null:
		var iap := GoblinRig.anim_player(_goblin)
		var pap := GoblinRig.anim_player(host.player._model)
		if iap != null and pap != null and iap.is_playing():
			pap.play(iap.current_animation, 0.0)
			pap.seek(iap.current_animation_position, true)
	if _region != null and _region.env != null:
		_region.env.ambient_light_energy = _saved_ambient
	queue_free()


## Maailman ensimmäinen alue generoidaan taustasäikeessä intron aikana (valmiit tulokset haetaan pääsäikeessä).
func _start_warm() -> void:
	var rid := str(DataDB.regions["start_region"])
	var cave: Dictionary = (DataDB.region_def(rid)["cave"] as Dictionary).duplicate(true)   # kopio: säie ei jaa sanakirjaa pääsäikeen kanssa
	if CaveWorld.is_cached(cave, "region_" + rid):
		return
	_warm = Thread.new()
	_warm.start(func() -> void: CaveWorld.warm(cave, "region_" + rid))

