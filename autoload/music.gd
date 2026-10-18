extends Node
## Background music. Plays the tracks in res://audio/music by time of day:
## files named day_* from 06:00 to 18:00, night_* in the evening and on the
## title screen, festival_* on festival days, rain_* while a shower falls; any other
## file can play at any time. Drop licensed recordings
## (.ogg/.wav/.mp3) in that folder with the same prefixes and they join the playlist.

const DIR := "res://audio/music"
const FADE := 2.5
const GAP_MIN := 6.0      # quiet seconds between songs, like a cozy farm game
const GAP_MAX := 16.0

var _tracks := {&"day": [], &"night": [], &"festival": [], &"rain": [], &"any": []}
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _mood := &""
var _last := ""
var _waiting := false
var _bus := 0
var _sfx_bus := 0
var _amb_bus := 0
var _ambience: AudioStreamPlayer
var _amb_kind := &""
var wild := false   # Dara is in the jungle: cicadas and gibbons instead of village birds


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus = AudioServer.bus_count
	AudioServer.add_bus(_bus)
	AudioServer.set_bus_name(_bus, "Music")
	_sfx_bus = AudioServer.bus_count
	AudioServer.add_bus(_sfx_bus)
	AudioServer.set_bus_name(_sfx_bus, "SFX")
	_amb_bus = AudioServer.bus_count
	AudioServer.add_bus(_amb_bus)
	AudioServer.set_bus_name(_amb_bus, "Ambience")
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Ambience"
	_ambience.volume_db = -80.0
	add_child(_ambience)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		p.finished.connect(_on_finished.bind(p))
		add_child(p)
		_players.append(p)
	for file in ResourceLoader.list_directory(DIR):
		if not (file.ends_with(".wav") or file.ends_with(".ogg") or file.ends_with(".mp3")):
			continue
		var kind := &"any"
		for k in [&"day", &"night", &"festival", &"rain"]:
			if file.begins_with(String(k) + "_"):
				kind = k
		_tracks[kind].append(DIR.path_join(file))
	apply_volume()
	GameClock.hour_changed.connect(func(_h: int) -> void:
		_check_mood()
		update_ambience())
	_check_mood.call_deferred()
	GameClock.day_started.connect(func(_d: int) -> void: refresh())
	Weather.changed.connect(refresh)
	Weather.rain_changed.connect(func() -> void:
		update_ambience()
		_check_mood())


func apply_volume() -> void:
	for pair in [[_bus, Settings.music_volume], [_sfx_bus, Settings.sfx_volume], [_amb_bus, Settings.sfx_volume * 0.7]]:
		AudioServer.set_bus_mute(pair[0], pair[1] <= 0.0)
		AudioServer.set_bus_volume_db(pair[0], linear_to_db(maxf(pair[1], 0.0001)))


func set_wild(on: bool) -> void:
	if on != wild:
		wild = on
		update_ambience()


## Background sounds of the place: birds and wind by day (cicadas and gibbons in the
## jungle), crickets and frogs at night, rain on rainy days. Silent outside the game.
func update_ambience() -> void:
	var kind := &""
	if SaveManager.in_game:
		var h := GameClock.hour()
		kind = &"day" if h >= 5 and h < 19 else &"night"
		if kind == &"day" and wild:
			kind = &"jungle"
		if Weather.raining():
			kind = &"rain"
	if kind == _amb_kind:
		return
	_amb_kind = kind
	var t := create_tween()
	t.tween_property(_ambience, "volume_db", -60.0, 1.5)
	if kind == &"":
		t.tween_callback(_ambience.stop)
		return
	t.tween_callback(func() -> void:
		var s: AudioStreamWAV = load("res://audio/sfx/ambience_%s.wav" % kind)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		_ambience.stream = s
		_ambience.play())
	t.tween_property(_ambience, "volume_db", -6.0, 2.0)


## Day music in daylight hours of a running game, festival music on a festival day,
## calm evening music otherwise.
func mood() -> StringName:
	var playing_game := SaveManager.in_game
	var h := GameClock.hour()
	if playing_game and Village.festival() != &"" and h >= 7 and h < 22 and not _tracks[&"festival"].is_empty():
		return &"festival"
	if playing_game and Weather.raining() and not _tracks[&"rain"].is_empty():
		return &"rain"
	return &"day" if playing_game and h >= 6 and h < 18 else &"night"


func _check_mood() -> void:
	var m := mood()
	if m == _mood:
		return
	_mood = m
	_play_next()


func _pool() -> Array:
	var pool: Array = _tracks[_mood] + _tracks[&"any"]
	if pool.is_empty():
		pool = _tracks[&"day"] + _tracks[&"night"]
	return pool


func _play_next() -> void:
	_waiting = false
	var pool := _pool()
	if pool.is_empty():
		return
	var choices := pool.filter(func(p: String) -> bool: return p != _last)
	var path: String = (choices if not choices.is_empty() else pool).pick_random()
	_last = path
	var old := _players[_active]
	_active = 1 - _active
	var new := _players[_active]
	new.stream = load(path)
	new.volume_db = -40.0
	new.play()
	var t := create_tween().set_parallel()
	t.tween_property(new, "volume_db", 0.0, FADE)
	if old.playing:
		t.tween_property(old, "volume_db", -60.0, FADE)
		t.chain().tween_callback(old.stop)


func _on_finished(p: AudioStreamPlayer) -> void:
	if p != _players[_active] or _waiting:
		return
	_waiting = true
	await get_tree().create_timer(randf_range(GAP_MIN, GAP_MAX), true).timeout
	if _waiting:
		_check_mood()
		if _waiting:
			_play_next()


## Called when a new game starts or the title screen opens, so the mood fits.
func refresh() -> void:
	_check_mood()
	update_ambience()


func _exit_tree() -> void:
	_ambience.stop()
	_ambience.stream = null
	for p in _players:
		p.stop()
		p.stream = null
