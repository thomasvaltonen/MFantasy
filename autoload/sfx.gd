extends Node
## Syntetisoidut äänitehosteet (ei ulkoisia tiedostoja) ja taustahumina. Kuuntelee Events-väylää.

const RATE := 22050
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer
var _last_play: Dictionary = {}
var drips_enabled := false
var silent := false   ## intron aikana ei kuulu mitään pelin äänistä (tehosteet, tunnelma, silmukat); intron omat äänet soivat omilla soittimillaan
var _silent_mood := ""
var _loop_nodes: Array = []


## Hiljentää pelin äänet (intro) tai palauttaa ne; tunnelma palautuu viimeksi pyydettyyn.
func set_silent(v: bool) -> void:
	if silent == v:
		return
	silent = v
	for n in _loop_nodes:
		if is_instance_valid(n):
			(n as AudioStreamPlayer3D).stream_paused = v
	if v:
		stop_mood(0.2)
	else:
		set_mood(_silent_mood, 1.5)   # luolissa (ei ulkona eikä valikoissa): kaukaiset pisarat satunnaisin välein


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.apply()
	_build()
	_load_samples()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = _streams["ambient"]
	add_child(_ambient)
	_ambient.volume_db = linear_to_db(maxf(Settings.get_value("ambient") * 0.18, 0.0001))
	# Ei jatkuvaa taustaääntä: vain varmasti sopivat tapahtumaäänet
	_ambient.stop()
	Events.attacked.connect(func(heavy: bool) -> void: play("swing_heavy" if heavy else "swing_light"))
	Events.dealt_damage.connect(func(_a: float) -> void: play("hit"))
	Events.took_damage.connect(func(_t: String, _a: float) -> void: play("hurt"))
	Events.dodged.connect(func() -> void: play("dodge"))
	Events.ate.connect(func() -> void: play("eat"))
	Events.evolved.connect(func(_f: String) -> void: play("evolve"))
	Events.enemy_killed.connect(func(_e: Node) -> void: play("kill", 0.2))
	Events.player_died.connect(_on_player_died)
	Events.appraisal_report.connect(func(_l: Array) -> void: play("paper_rustle", 0.3))
	Events.message.connect(_on_message)


## Kuoleman jälkeen pelimaailman äänet (tappajan ääntely, iskut, askeleet, silmukat) vaimenevat ja tilalle tulee rauhallinen tunnelma;
## vain kuolinääni ja käyttöliittymän äänet kuuluvat. Palautuu, kun maailma rakennetaan uudelleen (`end_death_quiet`, World._ready).
var death_quiet := false


func _on_player_died(_c: String) -> void:
	play("death")
	death_quiet = true
	for p in _pool:
		if p.playing and str(p.get_meta("sfx_id", "")) != "death":
			create_tween().tween_property(p, "volume_db", -60.0, 0.6).finished.connect(p.stop)
	for n in _loop_nodes:
		if is_instance_valid(n):
			(n as AudioStreamPlayer3D).stream_paused = true
	drips_enabled = false
	set_edge_mood("", 0.0)
	set_mood(str(DataDB.audio["moods"].get("death", DataDB.audio["moods"]["start"])), 2.5)


func end_death_quiet() -> void:
	if not death_quiet:
		return
	death_quiet = false
	for n in _loop_nodes:
		if is_instance_valid(n):
			(n as AudioStreamPlayer3D).stream_paused = silent


func _on_message(_text: String, kind: String) -> void:
	match kind:
		"levelup":
			play("levelup", 0.5)
		"skill":
			play("skill", 0.3)
		"highlight":
			play("chime", 0.6)


var _drip_t := 8.0


func _process(_delta: float) -> void:
	var tnow := Time.get_ticks_msec() / 1000.0
	for pl in _pool:
		if pl.playing and pl.has_meta("sfx_end") and float(pl.get_meta("sfx_end")) > 0.0 and tnow > float(pl.get_meta("sfx_end")):
			pl.stop()   # liian pitkät näytteet katkaistaan (F-arvioinnin ääni jäi soimaan pitkäksi aikaa)
	_drip_t -= _delta
	if _drip_t <= 0.0:
		var d: Dictionary = DataDB.audio["drip"]
		_drip_t = randf_range(float(d["min_s"]), float(d["max_s"]))
		if drips_enabled:
			play("drip", 0.5, float(d["db"]) + randf_range(-4.0, 2.0))
	if _mood != null and Time.get_ticks_msec() / 1000.0 > _mood_fade_until:
		_mood.volume_db = _mood_target_db() + (linear_to_db(1.0 - 0.6 * _edge_amount) if _edge_amount > 0.0 else 0.0)
	if _ambient != null:
		_ambient.volume_db = linear_to_db(maxf(Settings.get_value("ambient") * 0.18, 0.0001))


func play(id: String, min_gap: float = 0.04, extra_db: float = 0.0, pitch: float = 1.0, max_len: float = -1.0, variant: int = -1) -> bool:
	if silent:
		return false
	if death_quiet and id != "death" and not id.begins_with("ui_"):
		return false
	if not _streams.has(id) and not _samples.has(id):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(id, -10.0)) < min_gap:
		return false
	_last_play[id] = now
	if max_len < 0.0:
		max_len = float(DataDB.audio.get("max_len_s", {}).get(id, -1.0))
	# sama ääni käynnistyy uudelleen samalta soittimelta: toistuva painallus ei kasaa päällekkäisiä ääniä
	var target: AudioStreamPlayer = null
	for p in _pool:
		if p.playing and p.has_meta("sfx_id") and str(p.get_meta("sfx_id")) == id and max_len > 0.0:
			target = p
			break
	if target == null:
		for p in _pool:
			if not p.playing:
				target = p
				break
	if target == null:
		return false
	target.stream = _pick_stream(id) if variant < 0 or not _samples.has(id) else (_samples[id] as Array)[variant % (_samples[id] as Array).size()]   # variant >= 0: kiinteä variaatio
	var gain := gain_of(id) if _samples.has(id) else 0.0
	target.volume_db = linear_to_db(maxf(Settings.get_value("sfx"), 0.0001)) - 4.0 + extra_db + gain
	target.pitch_scale = randf_range(0.92, 1.08) * pitch
	target.set_meta("sfx_id", id)
	target.set_meta("sfx_end", now + max_len if max_len > 0.0 else -1.0)
	target.play()
	return true


# --- Synteesi ------------------------------------------------------------------

func _build() -> void:
	_streams["swing"] = _noise(0.14, 0.35, 900.0, 3.0)
	_streams["swing_heavy"] = _noise(0.26, 0.45, 450.0, 2.0)
	_streams["hit"] = _mix(_tone(0.12, 140.0, 55.0, 0.8, 18.0), _noise(0.08, 0.5, 2500.0, 25.0))
	_streams["hurt"] = _mix(_tone(0.2, 200.0, 90.0, 0.7, 9.0), _noise(0.1, 0.3, 1500.0, 20.0))
	_streams["dodge"] = _noise(0.2, 0.25, 1400.0, 2.5)
	_streams["eat"] = _mix(_noise(0.07, 0.4, 700.0, 30.0), _tone(0.12, 260.0, 180.0, 0.4, 14.0))
	_streams["kill"] = _tone(0.3, 110.0, 45.0, 0.8, 7.0)
	_streams["death"] = _tone(1.1, 150.0, 35.0, 0.9, 2.5)
	_streams["roar"] = _mix(_tone(0.9, 70.0, 45.0, 0.9, 2.0), _noise(0.9, 0.35, 300.0, 1.8))
	_streams["levelup"] = _arp([523.25, 659.25, 783.99, 1046.5], 0.11)
	_streams["chime"] = _arp([659.25, 987.77], 0.16)
	_streams["skill"] = _arp([440.0, 554.37], 0.09)
	_streams["evolve"] = _arp([196.0, 246.94, 329.63, 392.0, 493.88, 659.25], 0.14)
	_streams["drip"] = _mix(_tone(0.16, 2100.0, 1200.0, 0.45, 26.0), _tone(0.3, 900.0, 700.0, 0.12, 9.0))
	_streams["ambient"] = _ambient_loop()


func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## Sinikaiku, taajuus liukuu f0 → f1, vaimenee eksponentiaalisesti.
func _tone_samples(dur: float, f0: float, f1: float, vol: float, decay: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * lerpf(f0, f1, t) / RATE
		out[i] = sin(phase) * vol * exp(-decay * t)
	return out


func _tone(dur: float, f0: float, f1: float, vol: float, decay: float) -> AudioStreamWAV:
	return _wav(_tone_samples(dur, f0, f1, vol, decay))


func _noise_samples(dur: float, vol: float, cutoff: float, decay: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234 + n
	var a := clampf(cutoff / RATE * 6.0, 0.02, 1.0)
	var y := 0.0
	for i in n:
		var t := float(i) / n
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		var env := sin(minf(t * 6.0, 1.0) * PI * 0.5) * exp(-decay * t)
		out[i] = y * vol * env * 2.0
	return out


func _noise(dur: float, vol: float, cutoff: float, decay: float) -> AudioStreamWAV:
	return _wav(_noise_samples(dur, vol, cutoff, decay))


func _mix(a: AudioStreamWAV, b: AudioStreamWAV) -> AudioStreamWAV:
	var da := a.data
	var db := b.data
	var n := maxi(da.size(), db.size()) / 2
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var s := 0.0
		if i * 2 + 1 < da.size():
			s += da.decode_s16(i * 2) / 32000.0
		if i * 2 + 1 < db.size():
			s += db.decode_s16(i * 2) / 32000.0
		out[i] = s * 0.7
	return _wav(out)


func _arp(notes: Array, step: float) -> AudioStreamWAV:
	var total := int((step * notes.size() + 0.35) * RATE)
	var out := PackedFloat32Array()
	out.resize(total)
	for ni in notes.size():
		var start := int(ni * step * RATE)
		var s := _tone_samples(0.5, float(notes[ni]), float(notes[ni]), 0.45, 5.0)
		for i in s.size():
			if start + i < total:
				out[start + i] += s[i]
	return _wav(out)


func _ambient_loop() -> AudioStreamWAV:
	var n := RATE * 6
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y += 0.004 * (rng.randf_range(-1.0, 1.0) - y)
		var drone := sin(TAU * 48.0 * t) * 0.5 + sin(TAU * 71.0 * t + 1.3) * 0.3
		# Jaksot sopivat täsmälleen 6 s -> saumaton silmukka (48 ja 71 jakavat 6 s:n kokonaisiksi jaksoiksi)
		out[i] = (drone * 0.5 + y * 14.0) * 0.5
	return _wav(out, true)


# --- Äänitiedostot (assets/audio/sfx, nimeämissääntö) --------------------------------------
# Tiedostonimi: <tunnus>_<n>_<lisenssi>.<pääte> (esim. step_stone_2_cc0.ogg). Samalla tunnuksella olevat tiedostot ovat saman äänen
# variaatioita; ne löytyvät kansiosta automaattisesti. Lisenssi: cc0 | by (nimeäminen) | nc (ei-kaupallinen, vaihdetaan ennen julkaisua).
# Jos tunnukselle ei ole tiedostoa, käytetään synteesiä (_streams), jos sellainen on.

const SFX_DIR := "res://assets/audio/sfx/"
const EXTS := ["wav", "ogg", "mp3"]
var _samples: Dictionary = {}
var _last_pick: Dictionary = {}
var _fire_loops: Dictionary = {}


## Jäsentää tiedostonimen: palauttaa {id, n, lic} tai tyhjän, jos nimi ei noudata sääntöä.
static func parse_name(file: String) -> Dictionary:
	var base := file
	for suffix in [".import", ".remap"]:
		if base.ends_with(suffix):
			base = base.trim_suffix(suffix)
	var ext := base.get_extension()
	if not (ext in EXTS):
		return {}
	var parts := base.get_basename().split("_")
	if parts.size() < 3 or not str(parts[-2]).is_valid_int() or not (str(parts[-1]) in ["cc0", "by", "nc"]):
		return {}
	return {"id": "_".join(parts.slice(0, parts.size() - 2)), "n": int(parts[-2]), "lic": str(parts[-1]), "file": base}


func _load_samples() -> void:
	var seen := {}
	for f in DirAccess.get_files_at(SFX_DIR):
		var info := parse_name(f)
		if info.is_empty() or seen.has(info["file"]):
			continue
		seen[info["file"]] = true
		var s: Variant = load(SFX_DIR + str(info["file"]))
		if s is AudioStream:
			var id := str(info["id"])
			if not _samples.has(id):
				_samples[id] = []
			(_samples[id] as Array).append(s)
	# Vakaa järjestys (1, 2, ... 9, 10), jotta kiinteät variaatioindeksit (play: variant) osoittavat aina samaan tiedostoon
	for id in _samples:
		(_samples[id] as Array).sort_custom(func(x: Variant, y: Variant) -> bool:
			var px := str((x as Resource).resource_path)
			var py := str((y as Resource).resource_path)
			return px.length() < py.length() or (px.length() == py.length() and px < py))


## Variaatio: satunnainen tiedosto, mutta ei samaa kahdesti peräkkäin.
func _pick_stream(id: String) -> AudioStream:
	if _samples.has(id):
		var list: Array = _samples[id]
		var i := randi() % list.size()
		if list.size() > 1 and i == int(_last_pick.get(id, -1)):
			i = (i + 1) % list.size()
		_last_pick[id] = i
		return list[i]
	return _streams[id]


func gain_of(id: String) -> float:
	return float(DataDB.audio["gain_db"].get(id, 0.0))


## Sijainnillinen ääni: vaimenee etäisyyden mukaan kuuntelijaan (kamera); liian kaukaa ei kuulu.
func play_at(id: String, pos: Vector3, extra_db: float = 0.0, min_gap: float = 0.04, pitch: float = 1.0, max_len: float = -1.0) -> void:
	if silent:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position.distance_to(pos)
	if d > float(DataDB.audio["voices"]["max_distance"]):
		return
	var positional_db := extra_db - d * float(DataDB.audio["voices"]["db_per_m"])
	if play(id, min_gap, positional_db, pitch, max_len):
		_caption_sound(id, positional_db)


func _caption_sound(id: String, positional_db: float) -> void:
	if Settings.get_value("sound_captions") < 0.5:
		return
	var cfg: Dictionary = DataDB.audio.get("captions", {})
	var text := str(cfg.get("sounds", {}).get(id, ""))
	if text == "":
		return
	var gain := gain_of(id) if _samples.has(id) else 0.0
	if positional_db + gain - 4.0 < float(cfg["min_db"]):
		return
	Events.sound_caption.emit(text, float(cfg["duration_s"]))


## Silmukoitu 3D-ääni (esim. nuotio) kiinnitettynä solmuun. Kuuluu vain lähellä.
func attach_loop(id: String, parent: Node3D, pos: Vector3) -> AudioStreamPlayer3D:
	if not _samples.has(id):
		return null
	var src: AudioStream = (_samples[id] as Array)[0]
	var key := id
	if not _fire_loops.has(key):
		var w := (src as AudioStreamWAV).duplicate() as AudioStreamWAV if src is AudioStreamWAV else null
		if w == null:
			return null
		var bytes := 2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1
		var frames := w.data.size() / (bytes * (2 if w.stereo else 1))
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = frames
		_fire_loops[key] = w
	var p := AudioStreamPlayer3D.new()
	p.stream = _fire_loops[key]
	p.max_distance = float(DataDB.audio["fire"]["max_distance"])
	p.unit_size = float(DataDB.audio["fire"]["unit_size"])
	p.volume_db = float(DataDB.audio["fire"]["db"]) + gain_of(id)
	p.autoplay = true
	parent.add_child(p)
	p.position = pos
	_loop_nodes.append(p)
	p.stream_paused = silent
	return p


# --- Tunnelmamusiikki (dark ambient, käyttäjän lisäämät tiedostot) -------------------------
# Hidas, hiljainen tausta. Äänenvoimakkuutta säätää asetuksen "Ambience" -liukusäädin. Vaihdot häivytetään.

const MOOD_BASE_DB := -12.0
var _mood: AudioStreamPlayer
var _mood_name := ""
var _mood_cache: Dictionary = {}
var _mood_fade_until := 0.0
var _edge: AudioStreamPlayer
var _edge_name := ""
var _edge_amount := 0.0


## Alueen rajan tuntumassa naapurialueen tunnelma sekoittuu vähitellen (amount 0..1); 0 lopettaa sekoituksen.
func set_edge_mood(mood_name: String, amount: float) -> void:
	_edge_amount = clampf(amount, 0.0, 1.0)
	if death_quiet:
		_edge_amount = 0.0   # kuoleman jälkeen ei reunatunnelmaa
	if _edge_amount < 0.02 or mood_name == "" or mood_name == _mood_name:
		_edge_amount = 0.0
		if _edge != null:
			_edge.queue_free()
			_edge = null
			_edge_name = ""
		return
	if _edge == null or _edge_name != mood_name:
		if _edge != null:
			_edge.queue_free()
		var stream := _mood_stream(mood_name)
		if stream == null:
			return
		_edge = AudioStreamPlayer.new()
		_edge.stream = stream
		add_child(_edge)
		_edge.play()
		_edge_name = mood_name
	_edge.volume_db = _mood_target_db() + linear_to_db(maxf(_edge_amount, 0.0001))


func set_mood(mood_name: String, fade: float = 3.0) -> void:
	if silent:
		_silent_mood = mood_name   # palautetaan, kun hiljaisuus päättyy
		return
	if mood_name == _mood_name:
		return
	_mood_name = mood_name
	var old := _mood
	var stream := _mood_stream(mood_name)
	if old != null:
		var to := create_tween()
		to.tween_property(old, "volume_db", -60.0, fade)
		to.tween_callback(old.queue_free)
	_mood_fade_until = Time.get_ticks_msec() / 1000.0 + fade + 0.2
	_mood = null
	if stream == null:
		return
	_mood = AudioStreamPlayer.new()
	_mood.stream = stream
	_mood.volume_db = -60.0
	add_child(_mood)
	_mood.play()
	create_tween().tween_property(_mood, "volume_db", _mood_target_db(), fade)


func _mood_target_db() -> float:
	return linear_to_db(maxf(Settings.get_value("ambient"), 0.0001)) + MOOD_BASE_DB


func _mood_stream(mood_name: String) -> AudioStream:
	if mood_name == "":
		return null
	if _mood_cache.has(mood_name):
		return _mood_cache[mood_name]
	var path := "res://assets/audio/mood/%s_cc0.wav" % mood_name
	if not ResourceLoader.exists(path):
		return null
	var s: Variant = load(path)
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		var bytes := 2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1
		var frames := w.data.size() / (bytes * (2 if w.stereo else 1))
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = frames
		_mood_cache[mood_name] = w
		return w
	return null


func stop_mood(fade: float = 2.0) -> void:
	set_mood("", fade)
