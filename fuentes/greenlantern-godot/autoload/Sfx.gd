extends Node
## Audio: efectos con un grupo de reproductores reciclables, y música y ambientes con
## el gestor modular DirectorMusical (scripts/audio/, diseño en docs/BANDA_SONORA.md).
## Buses: Música, SFX, UI y Ambiente (BusesAudio). Las llamadas antiguas siguen valiendo:
## Sfx.music("musica_combate") pone el tema «combate» sin reiniciarlo si ya suena.

const POOL := 14
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _cache: Dictionary = {}
var _last_play: Dictionary = {}
## Gestor de la música (bus Música) y de los ambientes en bucle (bus Ambiente).
var musica: DirectorMusical
var ambiente: DirectorMusical
var _base_intensidad: float = 1.0   # intensidad pedida, antes de sumar la amenaza
var _cap_ambiente: int = -1          # capítulo del último ambiente de fondo puesto
var _baja_desde: int = -1            # ms desde que la amenaza pide bajar (histéresis)

## La música sube enseguida con la amenaza, pero solo baja si la zona lleva este tiempo
## más tranquila: así las capas no entran y salen cada vez que cae o aparece un enemigo.
const AMENAZA_ESPERA_BAJAR := 4.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	BusesAudio.preparar()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = BusesAudio.SFX
		add_child(p)
		_players.append(p)
	musica = DirectorMusical.new(BusesAudio.MUSICA, MapaMusical.TEMAS)
	add_child(musica)
	ambiente = DirectorMusical.new(BusesAudio.AMBIENTE, MapaMusical.AMBIENTES)
	add_child(ambiente)
	Game.apply_settings()
	# depuración: «-- audio_log=1» imprime cada cambio de tema y cada arranque de pista
	if OS.get_cmdline_user_args().has("audio_log=1"):
		musica.tema_cambiado.connect(func(t: String) -> void:
			print("AUDIO %.1f s · música «%s» · arranques %d · intensidad %.2f" % [Time.get_ticks_msec() / 1000.0, t, musica.reproducciones, musica.intensidad]))
		ambiente.tema_cambiado.connect(func(t: String) -> void:
			print("AUDIO %.1f s · ambiente «%s»" % [Time.get_ticks_msec() / 1000.0, t]))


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
	p.bus = BusesAudio.UI if sound.begins_with("ui_") else BusesAudio.SFX
	p.volume_db = vol_db
	p.pitch_scale = pitch * (1.0 + randf_range(-vary, vary))
	p.play()


## Compatibilidad: tema por nombre antiguo («musica_menu», «musica_combate»,
## «musica_jefe») o nuevo («combate», «korugar»…). «""» apaga la música.
func music(track: String, fade: float = 1.2) -> void:
	tema(MapaMusical.alias(track), -1.0, fade)


## Pone un tema (no lo reinicia si ya suena). nivel = intensidad 0..1 (< 0: la del tema,
## o la actual si ya sonaba); parte = sección concreta («a», «b»…).
func tema(nombre: String, nivel: float = -1.0, fade: float = 1.2, parte: String = "") -> void:
	var cambio: bool = musica.reproducir(nombre, fade, nivel, parte)
	if cambio or nivel >= 0.0:
		_base_intensidad = musica.intensidad
		_baja_desde = -1


## Intensidad 0..1 del tema actual (capas que entran o salen con fundido).
func intensidad(valor: float, tiempo: float = 1.5) -> void:
	_base_intensidad = clampf(valor, 0.0, 1.0)
	musica.set_intensidad(valor, tiempo)


## Cambia de sección del tema actual (en la barra siguiente).
func seccion(nombre: String) -> void:
	musica.cambiar_seccion(nombre)


## Fuerza una capa encendida o apagada (por evento); ver DirectorMusical.liberar_capas.
func capa(nombre: String, activa: bool, tiempo: float = 1.0) -> void:
	musica.forzar_capa(nombre, activa, tiempo)


## Ambiente en bucle («amb_oa», «amb_espacio», «amb_korugar»); «""» lo apaga.
func ambient(nombre: String, fade: float = 2.0) -> void:
	if nombre == "":
		_cap_ambiente = -1
	ambiente.reproducir(nombre, fade)


## Música y ambiente de una fase de capítulo según MapaMusical.FASES.
func cue_fase(capitulo: int, fase: String) -> void:
	var c: Dictionary = MapaMusical.cue(capitulo, fase)
	var amb: String = String(c.get("ambiente", ""))
	if amb == "" and capitulo != _cap_ambiente:
		amb = String(MapaMusical.AMBIENTE_CAPITULO.get(capitulo, ""))
	if amb != "" or capitulo != _cap_ambiente:
		ambient(amb)
	_cap_ambiente = capitulo
	if c.has("tema"):
		tema(String(c["tema"]), float(c["intensidad"]), 2.0)


## Llamada periódica de los niveles: los temas con «amenaza» suben de intensidad con
## los enemigos vivos y bajan cuando se despeja la zona.
func amenaza(enemigos: int) -> void:
	var d: Dictionary = MapaMusical.definicion(MapaMusical.TEMAS, musica.tema_actual)
	var paso: float = float(d.get("amenaza", 0.0))
	if paso <= 0.0:
		return
	var v: float = clampf(_base_intensidad + paso * float(enemigos), 0.0, 1.0)
	if v > musica.intensidad + 0.01:
		_baja_desde = -1
		musica.set_intensidad(v, 1.5)
	elif v < musica.intensidad - 0.01:
		var ahora: int = Time.get_ticks_msec()
		if _baja_desde < 0:
			_baja_desde = ahora
		elif ahora - _baja_desde >= int(AMENAZA_ESPERA_BAJAR * 1000.0):
			_baja_desde = -1
			musica.set_intensidad(v, 3.0)
	else:
		_baja_desde = -1
