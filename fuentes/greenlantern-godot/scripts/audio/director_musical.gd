class_name DirectorMusical
extends Node
## Gestor modular de música (o de ambientes), solo con lo nativo de Godot 4:
##  · cada tema se monta una vez a partir del catálogo (MapaMusical): sus capas suenan
##    juntas en un AudioStreamSynchronized y, si tiene varias secciones, estas van en un
##    AudioStreamInteractive (cambio en la barra siguiente con fundido cruzado, y
##    encadenadas solas si el tema lo pide);
##  · los cambios de tema son fundidos cruzados de potencia constante con Tweens entre
##    varias pistas, nunca cortes secos;
##  · recuerda el tema que suena: pedirlo otra vez no lo reinicia (solo ajusta intensidad
##    o sección) y, si se estaba apagando, lo recupera desde donde iba;
##  · la intensidad (0..1) sube o baja capas con fundido según sus umbrales, y cada capa
##    se puede forzar encendida o apagada por evento.

signal tema_cambiado(tema: String)

const SILENCIO := 0.0001
const PISTAS := 4  # con 4, cambios muy seguidos (A→B→C→D) no cortan ninguno en seco

## Un reproductor del canal y lo que suena en él.
class Pista:
	var jugador: AudioStreamPlayer
	var tema: String = ""       # vacío = libre
	var seccion: String = ""
	var peso: float = 0.0       # 0..1 (fundido de potencia constante)
	var tw: Tween

var bus: StringName
var catalogo: Dictionary
var tema_actual: String = ""
var seccion_actual: String = ""
var intensidad: float = 1.0
## Veces que se ha arrancado una pista desde el principio (para pruebas y depuración).
var reproducciones: int = 0

var _pistas: Array[Pista] = []
var _activa: Pista
var _info: Dictionary = {}      # tema -> datos montados (ver _montar)
var _capa_tw: Tween
var _forzadas: Dictionary = {}  # capa -> bool
var _objetivos: Dictionary = {}  # capa -> peso al que va (para no rehacer fundidos iguales)
var _avisados: Dictionary = {}


func _init(bus_destino: StringName = BusesAudio.MUSICA, temas: Dictionary = MapaMusical.TEMAS) -> void:
	bus = bus_destino
	catalogo = temas
	name = "Director_" + String(bus_destino)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in PISTAS:
		var p := Pista.new()
		p.jugador = AudioStreamPlayer.new()
		p.jugador.bus = bus
		p.jugador.volume_db = linear_to_db(SILENCIO)
		add_child(p.jugador)
		_pistas.append(p)
	_activa = _pistas[0]


# ------------------------------------------------------------------ API

## Pone un tema con fundido. Si ya suena no lo reinicia: solo ajusta la intensidad
## (si se indica, >= 0) y la sección. «""» apaga el canal. Devuelve true si cambia de tema.
func reproducir(tema: String, fundido: float = 1.2, nueva_intensidad: float = -1.0, seccion: String = "") -> bool:
	if tema == "":
		detener(fundido)
		return false
	if tema == tema_actual:
		_fundir(_activa, 1.0, fundido, false)  # por si se estaba apagando
		if nueva_intensidad >= 0.0:
			set_intensidad(nueva_intensidad, fundido)
		if seccion != "":
			cambiar_seccion(seccion)
		return false
	var info: Dictionary = _montar(tema)
	if info.is_empty():
		return false
	var antigua: Pista = _activa
	var viva: Pista = _pista_con(tema)
	var fresca: bool = viva == null
	if fresca:
		_activa = _pista_libre()
		_preparar_pista(_activa, tema, info, seccion)
	else:
		_activa = viva  # aún se estaba apagando: se recupera sin volver a empezar
	if antigua != _activa and antigua.tema != "":
		_fundir(antigua, 0.0, fundido, true)
	tema_actual = tema
	seccion_actual = _activa.seccion
	_forzadas.clear()
	_objetivos.clear()
	var objetivo: float = nueva_intensidad if nueva_intensidad >= 0.0 else float(info["intensidad"])
	_aplicar_intensidad(objetivo, 0.0 if fresca else fundido)
	if not fresca and seccion != "":
		cambiar_seccion(seccion)
	_fundir(_activa, 1.0, fundido, false)
	tema_cambiado.emit(tema)
	return true


## Apaga el canal con fundido.
func detener(fundido: float = 1.2) -> void:
	var habia: bool = tema_actual != ""
	tema_actual = ""
	seccion_actual = ""
	for p in _pistas:
		if p.tema != "":
			_fundir(p, 0.0, fundido, true)
	if habia:
		tema_cambiado.emit("")


## Intensidad 0..1 del tema actual: entra o sale cada capa según su umbral.
func set_intensidad(valor: float, tiempo: float = 1.5) -> void:
	_aplicar_intensidad(valor, tiempo)


## Enciende (true) o apaga (false) una capa por evento, sin mirar la intensidad.
func forzar_capa(capa: String, activa: bool, tiempo: float = 1.0) -> void:
	_forzadas[capa] = activa
	_aplicar_intensidad(intensidad, tiempo)


## Devuelve las capas al control de la intensidad.
func liberar_capas(tiempo: float = 1.0) -> void:
	_forzadas.clear()
	_aplicar_intensidad(intensidad, tiempo)


## Salta a otra sección del tema actual (en la barra siguiente, con fundido). En los
## temas encadenados, el paso a la sección que ya toca después espera al final del clip.
func cambiar_seccion(nombre: String) -> bool:
	var info: Dictionary = _info.get(tema_actual, {})
	# con «encadenar» la sección avanza sola: se compara con la que suena de verdad
	if info.is_empty() or not (info["secciones"] as PackedStringArray).has(nombre) or nombre == seccion_sonando():
		return false
	var j: AudioStreamPlayer = _activa.jugador
	if bool(info["interactivo"]) and j.has_stream_playback():
		var pb := j.get_stream_playback() as AudioStreamPlaybackInteractive
		if pb != null:
			pb.switch_to_clip_by_name(nombre)
	seccion_actual = nombre
	_activa.seccion = nombre
	return true


## Sección que suena ahora mismo (con «encadenar» avanza sola).
func seccion_sonando() -> String:
	var info: Dictionary = _info.get(tema_actual, {})
	var j: AudioStreamPlayer = _activa.jugador
	if not info.is_empty() and bool(info["interactivo"]) and j.has_stream_playback():
		var pb := j.get_stream_playback() as AudioStreamPlaybackInteractive
		if pb != null and pb.get_current_clip_index() >= 0:
			return String((info["secciones"] as PackedStringArray)[pb.get_current_clip_index()])
	return seccion_actual


## Peso (0..1) con el que suena un tema ahora; 0 si no suena.
func peso_de(tema: String) -> float:
	var p: Pista = _pista_con(tema)
	return p.peso if p != null else 0.0


## true mientras algún tema está subiendo o bajando.
func en_fundido() -> bool:
	for p in _pistas:
		if p.tw != null and p.tw.is_valid() and p.tw.is_running():
			return true
	return false


## Capa -> peso actual (0..1) del tema que suena.
func capas() -> Dictionary:
	var info: Dictionary = _info.get(tema_actual, {})
	return (info.get("peso", {}) as Dictionary).duplicate()


## Reproductor del tema actual (para pruebas y depuración).
func jugador_activo() -> AudioStreamPlayer:
	return _activa.jugador


## true si el tema existe en el catálogo o como archivo antiguo.
func tiene_tema(tema: String) -> bool:
	return catalogo.has(tema) or ResourceLoader.exists(MapaMusical.LEGADO % tema)


# ------------------------------------------------------------------ pistas

func _pista_con(tema: String) -> Pista:
	for p in _pistas:
		if p.tema == tema:
			return p
	return null


## Una pista libre o, si todas suenan, la más baja que no sea la activa.
func _pista_libre() -> Pista:
	var mejor: Pista = null
	for p in _pistas:
		if p == _activa and p.tema != "":
			continue
		if p.tema == "":
			return p
		if mejor == null or p.peso < mejor.peso:
			mejor = p
	return mejor


func _preparar_pista(p: Pista, tema: String, info: Dictionary, seccion: String) -> void:
	if p.tw != null:
		p.tw.kill()
		p.tw = null
	p.jugador.stop()
	var secciones: PackedStringArray = info["secciones"]
	var inicial: String = seccion if secciones.has(seccion) else secciones[0]
	if bool(info["interactivo"]):
		(info["stream"] as AudioStreamInteractive).initial_clip = secciones.find(inicial)
	p.tema = tema
	p.seccion = inicial
	p.peso = 0.0
	p.jugador.stream = info["stream"]
	_volumen(p)
	p.jugador.play()
	reproducciones += 1


func _fundir(p: Pista, objetivo: float, tiempo: float, parar: bool) -> void:
	if p.tw != null:
		p.tw.kill()
		p.tw = null
	if tiempo <= 0.0 or is_equal_approx(p.peso, objetivo) or not is_inside_tree():
		_set_peso(objetivo, p)
		if parar and objetivo <= 0.0:
			_parar(p)
		return
	p.tw = create_tween()
	p.tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	p.tw.tween_method(_set_peso.bind(p), p.peso, objetivo, tiempo)
	if parar:
		p.tw.tween_callback(_parar.bind(p))


func _set_peso(valor: float, p: Pista) -> void:
	p.peso = valor
	_volumen(p)


## Fundido de potencia constante: el volumen sigue sin(peso·π/2).
func _volumen(p: Pista) -> void:
	var db: float = float((_info.get(p.tema, {}) as Dictionary).get("db", 0.0))
	p.jugador.volume_db = db + linear_to_db(maxf(SILENCIO, sin(p.peso * PI * 0.5)))


func _parar(p: Pista) -> void:
	p.jugador.stop()
	p.tema = ""
	p.seccion = ""
	p.peso = 0.0
	p.tw = null


# ------------------------------------------------------------------ capas

func _aplicar_intensidad(valor: float, tiempo: float) -> void:
	intensidad = clampf(valor, 0.0, 1.0)
	var info: Dictionary = _info.get(tema_actual, {})
	if info.is_empty():
		return
	var umbrales: Dictionary = info["umbrales"]
	var pesos: Dictionary = info["peso"]
	var objetivos := {}
	for capa: String in info["capas"]:
		var obj: float = 1.0 if intensidad >= float(umbrales.get(capa, 0.0)) else 0.0
		if _forzadas.has(capa):
			obj = 1.0 if bool(_forzadas[capa]) else 0.0
		objetivos[capa] = obj
	# mismas capas que ya iban (p. ej. la amenaza cada 0,5 s): no se rehace el fundido
	if tiempo > 0.0 and objetivos == _objetivos:
		return
	_objetivos = objetivos
	if _capa_tw != null:
		_capa_tw.kill()
		_capa_tw = null
	for capa: String in objetivos:
		var objetivo: float = objetivos[capa]
		var desde: float = float(pesos.get(capa, objetivo))
		if tiempo <= 0.0:
			_set_capa(objetivo, capa, info)
		elif not is_equal_approx(desde, objetivo):
			if not is_inside_tree():
				_set_capa(objetivo, capa, info)
				continue
			if _capa_tw == null:
				_capa_tw = create_tween().set_parallel(true)
				_capa_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_capa_tw.tween_method(_set_capa.bind(capa, info), desde, objetivo, tiempo)


func _set_capa(valor: float, capa: String, info: Dictionary) -> void:
	(info["peso"] as Dictionary)[capa] = valor
	var db: float = linear_to_db(maxf(SILENCIO, valor))
	for ref: Array in (info["capas"] as Dictionary)[capa]:
		(ref[0] as AudioStreamSynchronized).set_sync_stream_volume(int(ref[1]), db)


# ------------------------------------------------------------------ montaje

## Monta (una vez) el stream de un tema. Devuelve {} si no hay ningún archivo.
##   stream       AudioStream que se reproduce
##   secciones    nombres de sección en orden de clip
##   interactivo  true si stream es AudioStreamInteractive
##   capas        capa -> [[AudioStreamSynchronized, índice], ...] (las que se pueden mezclar)
##   peso         capa -> peso actual
##   umbrales, intensidad, db
func _montar(tema: String) -> Dictionary:
	if _info.has(tema):
		return _info[tema]
	var d: Dictionary = MapaMusical.definicion(catalogo, tema)
	if d.is_empty():
		d = {"secciones": {}, "respaldo": tema, "_placeholder": tema}
	var bpm: float = float(d.get("bpm", 0.0))
	var encadenar: bool = bool(d.get("encadenar", false))
	var placeholder: String = d["_placeholder"]
	var clips: Array = []  # [sección, [[capa, AudioStream]]]
	var secs: Dictionary = d.get("secciones", {})
	var definitiva: bool = false
	for seccion: String in secs:
		for capa: String in secs[seccion]:
			if not definitiva and _existe(MapaMusical.rutas(tema, "", seccion, capa, true)):
				definitiva = true
	for seccion: String in secs:
		var capas_ok: Array = []
		for capa: String in secs[seccion]:
			var s: AudioStream = _cargar(MapaMusical.rutas(tema, placeholder, seccion, capa, definitiva))
			if s != null:
				capas_ok.append([capa, s])
		if not capas_ok.is_empty():
			clips.append([seccion, capas_ok])
	if clips.is_empty():
		var respaldo: String = String(d.get("respaldo", ""))
		var s: AudioStream = _cargar(PackedStringArray([MapaMusical.LEGADO % respaldo])) if respaldo != "" else null
		if s == null:
			if not _avisados.has(tema):
				_avisados[tema] = true
				push_warning("DirectorMusical: el tema «%s» no tiene archivos" % tema)
			return {}
		clips.append(["principal", [["base", s]]])
		encadenar = false
	var nombres := PackedStringArray()
	var info := {"capas": {}, "peso": {}, "db": float(d.get("db", 0.0)),
		"intensidad": float(d.get("intensidad", 1.0)), "umbrales": d.get("umbrales", MapaMusical.UMBRALES)}
	var encadenado: bool = encadenar and clips.size() > 1
	var streams: Array[AudioStream] = []
	for c: Array in clips:
		var capas_ok: Array = c[1]
		for par: Array in capas_ok:
			_ajustar_bucle(par[1], not encadenado, bpm)
		var clip: AudioStream
		if capas_ok.size() == 1:
			clip = capas_ok[0][1]
		else:
			var sync := AudioStreamSynchronized.new()
			sync.stream_count = capas_ok.size()
			for i in capas_ok.size():
				sync.set_sync_stream(i, capas_ok[i][1])
				sync.set_sync_stream_volume(i, 0.0)
				var capa: String = capas_ok[i][0]
				if not (info["capas"] as Dictionary).has(capa):
					info["capas"][capa] = []
				info["capas"][capa].append([sync, i])
			clip = sync
		nombres.append(String(c[0]))
		streams.append(clip)
	info["secciones"] = nombres
	if streams.size() == 1:
		info["stream"] = streams[0]
		info["interactivo"] = false
	else:
		var inter := AudioStreamInteractive.new()
		inter.clip_count = streams.size()
		for i in streams.size():
			inter.set_clip_name(i, nombres[i])
			inter.set_clip_stream(i, streams[i])
			if encadenado:
				inter.set_clip_auto_advance(i, AudioStreamInteractive.AUTO_ADVANCE_ENABLED)
				inter.set_clip_auto_advance_next_clip(i, (i + 1) % streams.size())
		inter.add_transition(AudioStreamInteractive.CLIP_ANY, AudioStreamInteractive.CLIP_ANY,
			AudioStreamInteractive.TRANSITION_FROM_TIME_NEXT_BAR if bpm > 0.0 else AudioStreamInteractive.TRANSITION_FROM_TIME_IMMEDIATE,
			AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, 1.0)
		# encadenado: la sección siguiente entra pegada al final de la anterior, sin
		# fundido (con fundido, la entrante empieza en silencio y se oye un bache)
		if encadenado:
			for i in streams.size():
				inter.add_transition(i, (i + 1) % streams.size(), AudioStreamInteractive.TRANSITION_FROM_TIME_END,
					AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_DISABLED, 0.0)
		info["stream"] = inter
		info["interactivo"] = true
	_info[tema] = info
	return info


func _existe(candidatas: PackedStringArray) -> bool:
	for ruta in candidatas:
		if ResourceLoader.exists(ruta):
			return true
	return false


## Primer archivo de la lista que exista y sea un AudioStream.
func _cargar(candidatas: PackedStringArray) -> AudioStream:
	for ruta in candidatas:
		if ResourceLoader.exists(ruta):
			var s := load(ruta) as AudioStream
			if s != null:
				# copia propia: el bucle y el tempo se ajustan por tema sin tocar el recurso
				# compartido (los datos de audio no se duplican)
				return s.duplicate() as AudioStream
	return null


## Bucle limpio sobre todo el archivo; con bpm, los compases para cambiar en la barra.
func _ajustar_bucle(s: AudioStream, bucle: bool, bpm: float) -> void:
	if s is AudioStreamOggVorbis:
		var ogg := s as AudioStreamOggVorbis
		ogg.loop = bucle
		ogg.loop_offset = 0.0
		if bpm > 0.0:
			ogg.bpm = bpm
			ogg.bar_beats = 4
			ogg.beat_count = roundi(ogg.get_length() * bpm / 60.0)
	elif s is AudioStreamWAV:
		var wav := s as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if bucle else AudioStreamWAV.LOOP_DISABLED
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
