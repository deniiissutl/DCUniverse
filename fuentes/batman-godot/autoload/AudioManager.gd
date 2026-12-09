extends Node
## AudioManager — audio del juego a partir de archivos importados generados con
## herramientas/generar_audio.py: efectos cortos en WAV (PCM 16 bits, 44100 Hz)
## y bucles largos (música, lluvia, motor, drones) en Ogg Vorbis, que pesan
## unas diez veces menos dentro de index.pck.
##
## Pensado para la exportación Web sin hilos, donde Godot reproduce cada sonido
## como una muestra de WebAudio:
## - no hay síntesis en tiempo de ejecución (todo son recursos importados que
##   viajan dentro de index.pck);
## - los bucles (música, lluvia) se mezclan con el volumen de su bus
##   (MusicExplore, MusicCombat, Rain en default_bus_layout.tres) y no con el
##   volumen del reproductor, que en WebAudio no siempre se actualiza en marcha;
## - el navegador arranca el audio en pausa: en el primer clic, toque o tecla se
##   reanuda el AudioContext y se lanzan los bucles (unlock_audio).

signal audio_state_changed

## Todos los sonidos: res://assets/audio/<nombre>.ogg (bucles) o .wav (efectos)
const SOUNDS := [
	"hit_light", "hit_heavy", "counter", "block", "whoosh", "takedown", "gunshot", "alert", "detect",
	"ui_move", "ui_select", "scan_done", "glass", "spark", "explosion", "grapple", "thunder", "step",
	"land", "throw", "smoke", "hack", "vent", "type", "radio", "ring", "pearls", "siren", "heartbeat",
	"stitch", "rain", "music_explore", "music_combat", "engine", "boost", "armor", "crash", "debris",
	"elevator", "keys", "alarm", "drone", "bats", "p_g3", "p_a3", "p_b3", "p_c4", "p_d4", "p_e4",
	"umbrella_block", "shotgun", "zap", "flame", "spotlight",
]
## Volumen en dB de los buses [MusicExplore, MusicCombat] para cada estado musical.
const MUSIC_STATES := {
	"explore": [-9.0, -80.0],
	"combat": [-22.0, -7.0],
	"tension": [-6.0, -24.0],
	"none": [-80.0, -80.0],
}

var sfx: Dictionary = {}
var ready_sounds: bool = false
## true tras el primer gesto del jugador (en escritorio, desde el arranque).
var audio_unlocked: bool = false
var muted: bool = false
## Time.get_ticks_msec() del desbloqueo (para no silenciar con el mismo clic).
var unlocked_msec: int = -100000

var _pool: Array[AudioStreamPlayer] = []
var _pool_i: int = 0
var _music_explore: AudioStreamPlayer
var _music_combat: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _music_state: String = "none"
var _rain_db: float = -80.0
var _piano_timer: float = 4.0
var _rng := RandomNumberGenerator.new()
var _bus_tweens: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music_explore = _loop_player("MusicExplore")
	_music_combat = _loop_player("MusicCombat")
	_rain = _loop_player("Rain")
	for n in SOUNDS:
		var path: String = "res://assets/audio/%s.ogg" % n
		if not ResourceLoader.exists(path):
			path = "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx[n] = load(path)
		else:
			push_warning("AudioManager: falta " + path)
	_music_explore.stream = sfx.get("music_explore")
	_music_combat.stream = sfx.get("music_combat")
	_rain.stream = sfx.get("rain")
	ready_sounds = true
	# en escritorio no hay bloqueo de autoplay
	if not OS.has_feature("web"):
		unlock_audio()


func _loop_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = 0.0
	add_child(p)
	return p


## Crea los buses si faltara default_bus_layout.tres. La reverberación solo en
## escritorio: el modo de muestras de WebAudio no aplica efectos de bus.
func _ensure_buses() -> void:
	var layout := [["Music", "Master", 0.0], ["SFX", "Master", 0.0], ["Ambience", "Master", 0.0],
		["MusicExplore", "Music", -80.0], ["MusicCombat", "Music", -80.0], ["Rain", "Ambience", -80.0]]
	for b in layout:
		if AudioServer.get_bus_index(b[0]) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b[0])
			AudioServer.set_bus_send(idx, b[1])
			AudioServer.set_bus_volume_db(idx, b[2])
	if not OS.has_feature("web"):
		var sfx_idx: int = AudioServer.get_bus_index("SFX")
		if AudioServer.get_bus_effect_count(sfx_idx) == 0:
			var rv := AudioEffectReverb.new()
			rv.room_size = 0.55
			rv.damping = 0.6
			rv.wet = 0.16
			rv.dry = 0.95
			AudioServer.add_bus_effect(sfx_idx, rv)


func set_bus_volume(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))


# ---------------------------------------------------------------- desbloqueo web

func _input(event: InputEvent) -> void:
	if audio_unlocked:
		return
	var gesture: bool = (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventKey and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if gesture:
		unlock_audio()


## Reanuda el AudioContext del navegador y lanza los bucles. Se llama en el
## primer gesto y también desde los botones del menú principal.
func unlock_audio() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__godotResumeAudio && window.__godotResumeAudio();", true)
	var first: bool = not audio_unlocked
	audio_unlocked = true
	if first:
		unlocked_msec = Time.get_ticks_msec()
	AudioServer.set_bus_mute(0, muted)
	for i in range(1, AudioServer.bus_count):
		AudioServer.set_bus_mute(i, false)
	_start_loops()
	if first:
		audio_state_changed.emit()


func _start_loops() -> void:
	if not audio_unlocked:
		return
	for p in [_music_explore, _music_combat, _rain]:
		var pl: AudioStreamPlayer = p
		if pl.stream != null and not pl.playing:
			pl.play()


## Detiene todas las pistas antes de cerrar el juego: así el servidor de audio
## no se queda con reproducciones vivas al salir (avisos de «leaked instance»).
func shutdown() -> void:
	for n in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		(n as AudioStreamPlayer).stop()
	for n in get_tree().root.find_children("*", "AudioStreamPlayer2D", true, false):
		(n as AudioStreamPlayer2D).stop()
	for p in [_music_explore, _music_combat, _rain]:
		if p != null:
			p.stream = null
	for p in _pool:
		p.stream = null


func quit_game() -> void:
	shutdown()
	await get_tree().process_frame
	get_tree().quit()


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	if not muted:
		unlock_audio()
	audio_state_changed.emit()


## Estado legible del audio para el indicador del menú.
func status_text() -> String:
	if muted:
		return "SILENCIADO"
	if not audio_unlocked:
		return "PULSA PARA ACTIVAR"
	if OS.has_feature("web"):
		var st: Variant = JavaScriptBridge.eval("(window.__godotAudioContexts||[]).map(function(c){return c.state}).join(',')", true)
		if st is String and String(st) != "" and not String(st).contains("running"):
			return "BLOQUEADO POR EL NAVEGADOR"
	return "ACTIVO"


# ---------------------------------------------------------------- reproducción

func register_stream(sound_name: String, stream: AudioStream) -> void:
	sfx[sound_name] = stream


## Reproductor en bucle propio (motor del Batmóvil, zumbido de drones…). Arranca
## audible: en WebAudio el volumen se fija mejor antes de play().
func make_loop(sound_name: String, bus: String = "SFX") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.stream = sfx.get(sound_name)
	p.volume_db = -10.0
	add_child(p)
	return p


func play(sound_name: String, world_pos: Vector2 = Vector2.INF, volume_db: float = 0.0, pitch_var: float = 0.07) -> void:
	if not sfx.has(sound_name):
		return
	var vol: float = volume_db
	if world_pos != Vector2.INF:
		var cam: Camera2D = get_viewport().get_camera_2d()
		if cam == null and GameState.camera != null and is_instance_valid(GameState.camera) and GameState.camera.is_inside_tree():
			cam = GameState.camera   # el mundo vive en el SubViewport del RenderHost
		if cam != null:
			var d: float = cam.get_screen_center_position().distance_to(world_pos)
			if d > 2200.0:
				return
			vol -= d / 2200.0 * 22.0
	var p: AudioStreamPlayer = _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = sfx[sound_name]
	p.volume_db = vol
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)
	p.play()


# ---------------------------------------------------------------- música y ambiente

func _fade_bus(bus_name: String, to_db: float, dur: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	if _bus_tweens.has(bus_name) and (_bus_tweens[bus_name] as Tween).is_valid():
		(_bus_tweens[bus_name] as Tween).kill()
	var from_db: float = AudioServer.get_bus_volume_db(idx)
	var t := create_tween()
	t.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v), from_db, to_db, dur)
	_bus_tweens[bus_name] = t


func set_music_state(state: String) -> void:
	if state == _music_state:
		return
	_music_state = state
	var v: Array = MUSIC_STATES.get(state, MUSIC_STATES["none"])
	var up: bool = state == "combat"
	_fade_bus("MusicExplore", float(v[0]), 0.8 if up else 2.5)
	_fade_bus("MusicCombat", float(v[1]), 0.6 if up else 2.0)
	_start_loops()


func set_rain(on: bool, volume_db: float = -10.0) -> void:
	_rain_db = volume_db if on else -80.0
	_fade_bus("Rain", _rain_db, 1.5)
	_start_loops()


func _process(delta: float) -> void:
	if not audio_unlocked:
		return
	if _music_state == "explore" or _music_state == "tension":
		_piano_timer -= delta
		if _piano_timer <= 0.0:
			_piano_timer = _rng.randf_range(2.8, 6.5)
			var notes: Array = ["p_a3", "p_c4", "p_e4", "p_d4", "p_g3", "p_b3"]
			play(notes[_rng.randi() % notes.size()], Vector2.INF, -14.0, 0.0)
