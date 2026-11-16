extends Node
## Syntetisoidut äänitehosteet (ei ulkoisia tiedostoja) ja taustahumina. Kuuntelee Events-väylää.

const RATE := 22050
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer
var _last_play: Dictionary = {}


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
	Events.attacked.connect(func(heavy: bool) -> void: play("swing_heavy" if heavy else "swing"))
	Events.dealt_damage.connect(func(_a: float) -> void: play("hit"))
	Events.took_damage.connect(func(_t: String, _a: float) -> void: play("hurt"))
	Events.dodged.connect(func() -> void: play("dodge"))
	Events.ate.connect(func() -> void: play("eat"))
	Events.evolved.connect(func(_f: String) -> void: play("evolve"))


func _process(_delta: float) -> void:
	if _mood != null and Time.get_ticks_msec() / 1000.0 > _mood_fade_until:
		_mood.volume_db = _mood_target_db()
	if _ambient != null:
		_ambient.volume_db = linear_to_db(maxf(Settings.get_value("ambient") * 0.18, 0.0001))


func play(id: String, min_gap: float = 0.04, extra_db: float = 0.0) -> void:
	if not _streams.has(id) and not _samples.has(id):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(id, -10.0)) < min_gap:
		return
	_last_play[id] = now
	for p in _pool:
		if not p.playing:
			p.stream = _pick_stream(id)
			var gain := float(GAIN.get(id, 0.0)) if _samples.has(id) else 0.0
			p.volume_db = linear_to_db(maxf(Settings.get_value("sfx"), 0.0001)) - 4.0 + extra_db + gain
			p.pitch_scale = randf_range(0.94, 1.06)
			p.play()
			return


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


# --- Äänitiedostot (CC0, assets/audio/sfx) ----------------------------------------
# Jos tiedosto puuttuu tai lataus epäonnistuu, käytetään synteesiä (_streams).

const SAMPLES := {
	"swing": ["swing1", "swing2"],
	"swing_heavy": ["swing3"],
	"hit": ["hit_01", "hit_02"],
	"hurt": ["hit_03", "hit_04"],
	"eat": ["plop_01", "plop_02"],
	"dodge": ["cloth1", "cloth2"],
	"evolve": ["gong_02"],
	"chest": ["wooded_box_open"],
	"step": ["footstep_01", "footstep_02"],
}
var _samples: Dictionary = {}


func _load_samples() -> void:
	for id in SAMPLES:
		var list: Array = []
		for n in SAMPLES[id]:
			for ext in ["wav", "ogg"]:
				var path := "res://assets/audio/sfx/%s.%s" % [n, ext]
				if ResourceLoader.exists(path):
					var s: Variant = load(path)
					if s is AudioStream:
						list.append(s)
						break
		if not list.is_empty():
			_samples[id] = list


func _pick_stream(id: String) -> AudioStream:
	if _samples.has(id):
		return _samples[id][randi() % (_samples[id] as Array).size()]
	return _streams[id]


## Taustaääni: luolan vesisilmukka (CC0). Jos tiedostoa ei ole, jäljelle jää hiljainen synteettinen kohina.
func _use_water_ambient() -> void:
	var path := "res://assets/audio/sfx/loop_water_01.ogg"
	if ResourceLoader.exists(path):
		var s: Variant = load(path)
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
			_ambient.stream = s
			_ambient.play()


## Tiedostokohtaiset tasokorjaukset (dB), jotta äänet ovat keskenään tasapainossa.
const GAIN := {"evolve": -3.0, "eat": -6.0, "hurt": -2.0}


# --- Tunnelmamusiikki (dark ambient, käyttäjän lisäämät tiedostot) -------------------------
# Hidas, hiljainen tausta. Äänenvoimakkuutta säätää asetuksen "Tunnelma" -liukusäädin. Vaihdot häivytetään.

const MOOD_BASE_DB := -12.0
var _mood: AudioStreamPlayer
var _mood_name := ""
var _mood_cache: Dictionary = {}
var _mood_fade_until := 0.0


func set_mood(mood_name: String, fade: float = 3.0) -> void:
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
	var path := "res://assets/audio/sfx/%s.wav" % mood_name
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
