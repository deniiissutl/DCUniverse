extends Node
## Audio: efectos con un grupo de reproductores reciclables y música en bucle
## con fundido cruzado. Crea los buses «Music» y «SFX» si no existen.

const POOL := 14
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _cache: Dictionary = {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name: String = ""
var _last_play: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	for m in [_music_a, _music_b]:
		m.bus = "Music"
		add_child(m)
	Game.apply_settings()


func _stream(sound: String) -> AudioStream:
	if _cache.has(sound):
		return _cache[sound]
	var s: AudioStream = null
	for ext in [".wav", ".ogg"]:
		var p: String = "res://assets/audio/" + sound + ext
		if ResourceLoader.exists(p):
			s = load(p)
			break
	_cache[sound] = s
	return s


## Reproduce un efecto. «vary» = variación aleatoria de tono.
func play(sound: String, vol_db: float = 0.0, vary: float = 0.06, pitch: float = 1.0) -> void:
	var now: int = Time.get_ticks_msec()
	# el mismo efecto no se apila más de una vez cada 40 ms
	if now - int(_last_play.get(sound, -1000)) < 40:
		return
	_last_play[sound] = now
	var s: AudioStream = _stream(sound)
	if s == null:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch * (1.0 + randf_range(-vary, vary))
	p.play()


func music(track: String, fade: float = 1.2) -> void:
	if track == _music_name:
		return
	_music_name = track
	var s: AudioStream = _stream(track) if track != "" else null
	var old: AudioStreamPlayer = _music_a if _music_a.playing else _music_b
	var nw: AudioStreamPlayer = _music_b if old == _music_a else _music_a
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	if old.playing:
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(old, "volume_db", -40.0, fade)
		tw.tween_callback(old.stop)
	if s != null:
		nw.stream = s
		nw.volume_db = -30.0
		nw.play()
		var tw2 := create_tween()
		tw2.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw2.tween_property(nw, "volume_db", -4.0, fade)
