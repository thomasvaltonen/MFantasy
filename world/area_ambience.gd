class_name AreaAmbience
extends Node
## The looping soundscape of the area the player is in (data/audio.json "ambience": biome ambience id -> day and night
## loop, assets/audio/ambience/). Two players crossfade so that borders are never heard as cuts.

const DIR := "res://assets/audio/ambience/"
const FADE := 3.5       ## seconds
const GAIN := 0.9

var current := ""       ## the loop that is fading in or playing

var _players: Array[AudioStreamPlayer] = []
var _levels := [0.0, 0.0]
var _front := 0


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		_players.append(p)


## `id` is a biome's ambience id; night picks its night loop.
func set_area(id: String, night: bool) -> void:
	var entry: Dictionary = DataDB.audio.get("ambience", {}).get(id, {})
	var name := str(entry.get("night" if night else "day", ""))
	if name == current:
		return
	current = name
	_front = 1 - _front
	var p := _players[_front]
	p.stop()
	_levels[_front] = 0.0
	if name == "":
		return
	var stream := load(DIR + name + "_cc0.wav") as AudioStreamWAV
	if stream == null:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	p.stream = stream
	p.volume_db = -60.0
	p.play()


func _process(delta: float) -> void:
	var quiet := Sfx.silent or Sfx.death_quiet
	var volume := float(Settings.get_value("ambient")) * GAIN
	for i in _players.size():
		var target := 1.0 if (i == _front and current != "" and not quiet) else 0.0
		_levels[i] = move_toward(_levels[i], target, delta / FADE)
		var p := _players[i]
		p.volume_db = linear_to_db(maxf(_levels[i] * volume, 0.0001))
		if i != _front and _levels[i] <= 0.0 and p.playing:
			p.stop()
