extends Node
## AudioManager — identidad sonora sintetizada en tiempo de carga.
## Genera efectos (golpes, contraataques, disparos, truenos), lluvia en bucle
## y dos capas musicales (exploración: cuerdas graves + piano; combate:
## percusión industrial) sin depender de archivos externos.
## Si más adelante añades .ogg/.wav reales, regístralos con register_stream().

const RATE := 22050

var sfx: Dictionary = {}
var ready_sounds: bool = false

var _pool: Array[AudioStreamPlayer] = []
var _pool_i: int = 0
var _music_explore: AudioStreamPlayer
var _music_combat: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _music_state: String = "none"
var _piano_timer: float = 4.0
var _thread: Thread
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music_explore = _make_player("Music")
	_music_combat = _make_player("Music")
	_rain = _make_player("Ambience")
	_load_recorded()
	if OS.has_feature("web") or OS.has_feature("headless_audio_sync"):
		# exportación web sin hilos (Thread Support desactivado): la síntesis se
		# hace en el hilo principal, un fotograma después de arrancar
		call_deferred("_generate_all")
	else:
		_thread = Thread.new()
		_thread.start(_generate_all)


# ---------------------------------------------------------------- desbloqueo web

## Los navegadores arrancan WebAudio suspendido hasta el primer gesto del
## usuario. En el primer clic, toque o tecla se reanuda el AudioContext (la
## plantilla web registra window.__godotResumeAudio) y se reactivan los buses.
var _audio_unlocked: bool = false

func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	var gesture: bool = (event is InputEventMouseButton and event.pressed) 		or (event is InputEventKey and event.pressed) 		or (event is InputEventScreenTouch and event.pressed) 		or (event is InputEventJoypadButton and event.pressed)
	if gesture:
		unlock_audio()


func unlock_audio() -> void:
	_audio_unlocked = true
	for i in AudioServer.bus_count:
		AudioServer.set_bus_mute(i, false)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__godotResumeAudio && window.__godotResumeAudio();", true)
	# los bucles que se lanzaron con el contexto suspendido se relanzan
	if ready_sounds:
		for p in [_music_explore, _music_combat, _rain]:
			if p.stream != null and not p.playing:
				p.play()


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = -80.0
	add_child(p)
	return p


func _setup_buses() -> void:
	for bus_name in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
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


# ---------------------------------------------------------------- audio grabado

## Efectos .ogg generados con herramientas/generar_audio.py. Sustituyen a los
## sintetizados con el mismo nombre (golpes, bloqueo, pasos, lluvia, batarang,
## batgarra) y añaden los del Capítulo 3 (motor, propulsor, blindaje…).
const RECORDED := ["hit_light", "hit_heavy", "block", "step", "throw", "grapple", "smoke", "rain", "engine", "boost",
	"armor", "crash", "debris", "elevator", "keys", "alarm", "drone", "bats"]
const LOOPED := ["rain", "engine", "drone"]


func _load_recorded() -> void:
	for n in RECORDED:
		var path: String = "res://assets/audio/%s.ogg" % n
		if not ResourceLoader.exists(path):
			continue
		var st: AudioStream = load(path)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = n in LOOPED
		sfx[n] = st


## Reproductor en bucle propio (motor del Batmóvil, zumbido de drones…).
func make_loop(sound_name: String, bus: String = "SFX") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.stream = sfx.get(sound_name)
	p.volume_db = -80.0
	add_child(p)
	return p


# ---------------------------------------------------------------- reproducción

func register_stream(sound_name: String, stream: AudioStream) -> void:
	sfx[sound_name] = stream


func play(sound_name: String, world_pos: Vector2 = Vector2.INF, volume_db: float = 0.0, pitch_var: float = 0.07) -> void:
	if not sfx.has(sound_name):
		return
	var vol: float = volume_db
	if world_pos != Vector2.INF:
		var cam: Camera2D = get_viewport().get_camera_2d()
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


var _pending_rain: float = -80.0


func set_music_state(state: String) -> void:
	if not ready_sounds:
		_music_state = state
		return
	if state == _music_state:
		return
	_music_state = state
	var t := create_tween().set_parallel(true)
	match state:
		"explore":
			t.tween_property(_music_explore, "volume_db", -9.0, 2.5)
			t.tween_property(_music_combat, "volume_db", -80.0, 2.0)
		"combat":
			t.tween_property(_music_explore, "volume_db", -22.0, 0.8)
			t.tween_property(_music_combat, "volume_db", -7.0, 0.6)
		"tension":
			t.tween_property(_music_explore, "volume_db", -6.0, 1.0)
			t.tween_property(_music_combat, "volume_db", -24.0, 1.0)
		_:
			t.tween_property(_music_explore, "volume_db", -80.0, 2.0)
			t.tween_property(_music_combat, "volume_db", -80.0, 2.0)


func set_rain(on: bool, volume_db: float = -10.0) -> void:
	if not ready_sounds:
		_pending_rain = volume_db if on else -80.0
		return
	var t := create_tween()
	t.tween_property(_rain, "volume_db", volume_db if on else -80.0, 1.5)


func _process(delta: float) -> void:
	if not ready_sounds:
		return
	if _music_state == "explore" or _music_state == "tension":
		_piano_timer -= delta
		if _piano_timer <= 0.0:
			_piano_timer = _rng.randf_range(2.8, 6.5)
			var notes: Array = ["p_a3", "p_c4", "p_e4", "p_d4", "p_g3", "p_b3"]
			play(notes[_rng.randi() % notes.size()], Vector2.INF, -14.0, 0.0)


# ---------------------------------------------------------------- síntesis

func _generate_all() -> void:
	var out: Dictionary = {}
	var r := RandomNumberGenerator.new()
	r.seed = 2012
	out["hit_light"] = _wav(_mix([_thump(0.2, 170.0, 70.0, 0.9, 26.0, r)], [1.0]))
	out["hit_heavy"] = _wav(_mix([_thump(0.42, 120.0, 42.0, 1.2, 12.0, r), _noise(0.25, 0.25, 18.0, r)], [1.0, 0.6]))
	out["counter"] = _wav(_mix([_thump(0.3, 150.0, 55.0, 0.8, 16.0, r), _ping([1240.0, 1860.0, 2610.0], 0.5, 9.0)], [1.0, 0.35]))
	out["block"] = _wav(_mix([_ping([690.0, 1105.0, 1620.0], 0.35, 14.0), _noise(0.12, 0.6, 40.0, r)], [0.6, 0.5]))
	out["whoosh"] = _wav(_whoosh(0.24, r))
	out["takedown"] = _wav(_mix([_thump(0.3, 130.0, 50.0, 1.0, 15.0, r), _delay(_thump(0.35, 100.0, 40.0, 1.0, 13.0, r), 0.2)], [1.0, 1.0]))
	out["gunshot"] = _wav(_mix([_noise(0.5, 0.7, 22.0, r), _thump(0.45, 95.0, 38.0, 0.6, 9.0, r)], [1.0, 0.9]))
	out["alert"] = _wav(_stinger(r))
	out["detect"] = _wav(_tone(1500.0, 1900.0, 0.08, 30.0))
	out["ui_move"] = _wav(_tone(880.0, 900.0, 0.05, 40.0))
	out["ui_select"] = _wav(_tone(520.0, 1240.0, 0.14, 14.0))
	out["scan_done"] = _wav(_mix([_tone(660.0, 660.0, 0.5, 6.0), _delay(_tone(990.0, 990.0, 0.5, 6.0), 0.09), _delay(_tone(1320.0, 1320.0, 0.6, 5.0), 0.18)], [0.6, 0.5, 0.45]))
	out["glass"] = _wav(_mix([_noise(0.35, 0.95, 14.0, r), _ping([3100.0, 4230.0, 5170.0], 0.4, 12.0)], [0.6, 0.4]))
	out["spark"] = _wav(_crackle(0.7, r))
	out["explosion"] = _wav(_mix([_noise(2.2, 0.06, 2.4, r), _thump(1.2, 70.0, 28.0, 0.5, 3.5, r)], [1.0, 1.0]))
	out["grapple"] = _wav(_mix([_tone(380.0, 1700.0, 0.28, 8.0), _noise(0.25, 0.5, 14.0, r)], [0.5, 0.35]))
	out["thunder"] = _wav(_thunder(r))
	out["step"] = _wav(_noise(0.07, 0.35, 60.0, r))
	out["land"] = _wav(_mix([_thump(0.16, 90.0, 50.0, 0.8, 30.0, r), _noise(0.12, 0.4, 30.0, r)], [0.8, 0.5]))
	out["throw"] = _wav(_whoosh(0.16, r))
	out["smoke"] = _wav(_noise(1.3, 0.12, 3.0, r))
	out["hack"] = _wav(_mix([_tone(300.0, 300.0, 0.6, 3.0), _tone(1200.0, 1200.0, 0.6, 3.0)], [0.3, 0.12]))
	out["vent"] = _wav(_noise(0.6, 0.08, 5.0, r))
	# cinemáticas: tecleo, clic de radio y tono de teléfono
	out["type"] = _wav(_noise(0.025, 0.7, 140.0, r))
	out["radio"] = _wav(_mix([_noise(0.22, 0.85, 9.0, r), _tone(1800.0, 1700.0, 0.06, 40.0)], [0.25, 0.3]))
	out["ring"] = _wav(_mix([_tone(1320.0, 1320.0, 0.18, 6.0), _delay(_tone(1320.0, 1320.0, 0.18, 6.0), 0.24)], [0.35, 0.35]))
	out["pearls"] = _wav(_mix([_ping([4200.0, 5300.0, 6100.0], 0.5, 10.0), _delay(_ping([3900.0, 5000.0], 0.4, 12.0), 0.12), _delay(_ping([4600.0, 5800.0], 0.3, 14.0), 0.27), _delay(_ping([4100.0, 5500.0], 0.3, 16.0), 0.41)], [0.3, 0.25, 0.2, 0.15]))
	# Capítulo 2: sirena del GCPD, latido de la herida y sutura de Alfred
	out["siren"] = _wav(_mix([_tone(640.0, 1180.0, 0.75, 0.3), _delay(_tone(1180.0, 640.0, 0.75, 0.3), 0.75)], [0.22, 0.22]))
	out["heartbeat"] = _wav(_mix([_thump(0.2, 62.0, 40.0, 0.6, 18.0, r), _delay(_thump(0.22, 56.0, 36.0, 0.5, 16.0, r), 0.24)], [0.9, 0.7]))
	out["stitch"] = _wav(_mix([_noise(0.05, 0.9, 90.0, r), _ping([2400.0, 3300.0], 0.12, 40.0)], [0.4, 0.15]))
	out["rain"] = _wav(_rain_loop(r), true)
	out["music_explore"] = _wav(_strings_loop(), true)
	out["music_combat"] = _wav(_combat_loop(r), true)
	var piano := {"p_g3": 196.0, "p_a3": 220.0, "p_b3": 246.94, "p_c4": 261.63, "p_d4": 293.66, "p_e4": 329.63}
	for k in piano.keys():
		out[k] = _wav(_piano(float(piano[k])))
	call_deferred("_on_generated", out)


func _on_generated(out: Dictionary) -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	for k in out.keys():
		if not sfx.has(k):
			sfx[k] = out[k]
	_music_explore.stream = sfx["music_explore"]
	_music_combat.stream = sfx["music_combat"]
	_rain.stream = sfx["rain"]
	_music_explore.play()
	_music_combat.play()
	_rain.play()
	ready_sounds = true
	if _pending_rain > -79.0:
		set_rain(true, _pending_rain)
	var pending: String = _music_state
	_music_state = "none"
	set_music_state(pending if pending != "none" else "explore")


func _wav(data: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size()
	return w


func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * RATE))
	return b


func _mix(parts: Array, gains: Array) -> PackedFloat32Array:
	var n: int = 0
	for p in parts:
		n = maxi(n, (p as PackedFloat32Array).size())
	var out := PackedFloat32Array()
	out.resize(n)
	for j in parts.size():
		var p: PackedFloat32Array = parts[j]
		var g: float = gains[j]
		for i in p.size():
			out[i] += p[i] * g
	return out


func _delay(src: PackedFloat32Array, secs: float) -> PackedFloat32Array:
	var off: int = int(secs * RATE)
	var out := PackedFloat32Array()
	out.resize(src.size() + off)
	for i in src.size():
		out[i + off] = src[i]
	return out


func _thump(dur: float, f0: float, f1: float, noise_amt: float, decay: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _buf(dur)
	var ph: float = 0.0
	var lp: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var f: float = lerpf(f0, f1, minf(1.0, t / dur * 2.5))
		ph += TAU * f / RATE
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.3
		var env: float = exp(-t * decay)
		out[i] = (sin(ph) * 0.95 + lp * noise_amt) * env
	return out


func _noise(dur: float, lp_coef: float, decay: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _buf(dur)
	var lp: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		lp += (r.randf_range(-1.0, 1.0) - lp) * lp_coef
		out[i] = lp * exp(-t * decay) * (1.0 if lp_coef > 0.2 else 2.5)
	return out


func _ping(freqs: Array, dur: float, decay: float) -> PackedFloat32Array:
	var out := _buf(dur)
	for i in out.size():
		var t: float = float(i) / RATE
		var v: float = 0.0
		for f in freqs:
			v += sin(TAU * float(f) * t)
		out[i] = v / freqs.size() * exp(-t * decay)
	return out


func _tone(f0: float, f1: float, dur: float, decay: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var ph: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		ph += TAU * lerpf(f0, f1, t / dur) / RATE
		out[i] = sin(ph) * exp(-t * decay) * minf(1.0, t * 400.0)
	return out


func _whoosh(dur: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _buf(dur)
	var lp: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var coef: float = 0.05 + 0.4 * sin(PI * t / dur)
		lp += (r.randf_range(-1.0, 1.0) - lp) * coef
		out[i] = lp * sin(PI * t / dur) * 1.6
	return out


func _crackle(dur: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _buf(dur)
	var v: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		if r.randf() < 0.012:
			v = r.randf_range(-1.0, 1.0)
		v *= 0.93
		out[i] = (v + r.randf_range(-0.1, 0.1)) * exp(-t * 3.0)
	return out


func _stinger(r: RandomNumberGenerator) -> PackedFloat32Array:
	var dur: float = 1.4
	var out := _buf(dur)
	var table := _saw_table()
	var p1: float = 0.0
	var p2: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var env: float = minf(1.0, t * 12.0) * exp(-t * 2.2)
		p1 = fmod(p1 + 73.42 / RATE, 1.0)
		p2 = fmod(p2 + 77.78 / RATE, 1.0)
		var v: float = table[int(p1 * 511.0)] + table[int(p2 * 511.0)] * 0.8
		out[i] = v * env * 0.45 + r.randf_range(-0.05, 0.05) * env
	return out


func _thunder(r: RandomNumberGenerator) -> PackedFloat32Array:
	var dur: float = 4.0
	var out := _buf(dur)
	var lp: float = 0.0
	var lp2: float = 0.0
	var crack: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.04
		lp2 += (lp - lp2) * 0.15
		if r.randf() < 0.0006:
			crack = 1.0
		crack *= 0.9995
		var env: float = minf(1.0, t * 3.0) * exp(-t * 0.9)
		out[i] = lp2 * 4.0 * env * (0.6 + crack * 0.8)
	return out


func _rain_loop(r: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _buf(4.0)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in out.size():
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.45
		var hp: float = lp - hp_prev * 0.92
		hp_prev = lp
		var drop: float = 0.0
		if r.randf() < 0.002:
			drop = r.randf_range(0.2, 0.5)
		out[i] = hp * 0.35 + drop
	# fundido en los extremos para un bucle limpio
	var fade: int = 2000
	for i in fade:
		var k: float = float(i) / fade
		out[i] *= k
		out[out.size() - 1 - i] *= k
	return out


func _saw_table() -> PackedFloat32Array:
	var tbl := PackedFloat32Array()
	tbl.resize(512)
	for i in 512:
		var ph: float = float(i) / 512.0
		var v: float = 0.0
		for h in range(1, 7):
			v += sin(TAU * ph * h) / h
		tbl[i] = v * 0.55
	return tbl


func _strings_loop() -> PackedFloat32Array:
	# Cuatro acordes graves (La menor - Fa - Re menor - Mi) de 4 s cada uno.
	var chords := [[55.0, 82.41, 130.81], [43.65, 87.31, 130.81], [36.71, 73.42, 116.54], [41.2, 82.41, 123.47]]
	var seg: float = 4.0
	var out := _buf(seg * chords.size())
	var table := _saw_table()
	var phases := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var lp: float = 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var ci: int = int(t / seg) % chords.size()
		var lt: float = fmod(t, seg)
		var env: float = minf(1.0, lt / 1.2) * minf(1.0, (seg - lt) / 0.9)
		var v: float = 0.0
		var chord: Array = chords[ci]
		for j in 3:
			var f: float = float(chord[j])
			var vib: float = 1.0 + sin(TAU * 5.0 * t + j) * 0.002
			phases[j] = fmod(float(phases[j]) + f * vib / RATE, 1.0)
			phases[j + 3] = fmod(float(phases[j + 3]) + f * 1.004 / RATE, 1.0)
			v += table[int(float(phases[j]) * 511.0)] + table[int(float(phases[j + 3]) * 511.0)] * 0.7
		lp += (v - lp) * 0.08
		out[i] = lp * env * 0.22
	return out


func _combat_loop(r: RandomNumberGenerator) -> PackedFloat32Array:
	var bpm: float = 104.0
	var beat: float = 60.0 / bpm
	var bars: int = 2
	var out := _buf(beat * 4.0 * bars)
	var table := _saw_table()
	var ph: float = 0.0
	var bass_lp: float = 0.0
	var clank: float = 0.0
	var notes := [36.71, 36.71, 43.65, 41.2]
	for i in out.size():
		var t: float = float(i) / RATE
		var bt: float = fmod(t, beat)
		var beat_i: int = int(t / beat)
		# bombo industrial
		var kick: float = sin(TAU * (50.0 + 120.0 * exp(-bt * 30.0)) * bt) * exp(-bt * 9.0)
		# golpe metálico en 2 y 4
		if beat_i % 2 == 1:
			if bt < 1.0 / RATE * 2.0:
				clank = 1.0
		clank *= 0.9993
		var metal: float = (r.randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 1730.0 * t) * 0.3) * clank * exp(-bt * 14.0)
		# ostinato de cuerdas graves en semicorcheas
		var sixteenth: float = fmod(t, beat / 4.0)
		var f: float = float(notes[(beat_i / 2) % notes.size()])
		ph = fmod(ph + f / RATE, 1.0)
		var bass: float = table[int(ph * 511.0)] * exp(-sixteenth * 9.0)
		bass_lp += (bass - bass_lp) * 0.2
		out[i] = kick * 0.55 + metal * 0.28 + bass_lp * 0.45
	return out


func _piano(f: float) -> PackedFloat32Array:
	var out := _buf(3.0)
	for i in out.size():
		var t: float = float(i) / RATE
		var env: float = minf(1.0, t * 300.0) * exp(-t * 1.6)
		var v: float = sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.35 * exp(-t * 3.0) + sin(TAU * f * 3.01 * t) * 0.12 * exp(-t * 5.0)
		out[i] = v * env * 0.5
	return out


func _exit_tree() -> void:
	if _thread != null and _thread.is_started() and _thread.is_alive():
		_thread.wait_to_finish()
