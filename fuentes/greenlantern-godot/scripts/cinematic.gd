class_name Cinematic
extends Node
## Cinemáticas dentro del motor: una lista de pasos que se ejecutan en orden.
## Bloquean el control de Hal, muestran franjas de cine y un cuadro de diálogo
## con retrato, y pueden mover la cámara. Se puede avanzar cada línea con
## golpe / clic / aceptar / toque y saltar la escena entera con ESQUIVA.
## Las líneas también avanzan solas tras su tiempo de lectura.
##
## Pasos:
##   ["line", quién, texto, (segundos), (expresión)]   diálogo (espera a que
##                                         se lea); quién es una clave de Reparto
##                                         y la expresión puede ir sin segundos:
##                                         ["line", "KILOWOG", "¡Poozer!", "ira"]
##   ["wait", segundos]
##   ["cam", x, y, zoom, (velocidad)]      la cámara va a ese punto
##   ["cam_free"]                          la cámara vuelve a seguir a Hal
##   ["call", Callable]                    acción inmediata
##   ["fade", segundos]                    fundido a negro y vuelta
##   ["letterbox", true/false]
##   ["walk", x]                           Hal camina hasta x (espera a llegar)

signal finished_scene

var level: Node
var active: bool = false
var letterbox: bool = false
var cam_override: bool = false
var cam_target := Vector2(960, 560)
var cam_zoom: float = 1.0
var cam_speed: float = 3.0
var skippable: bool = true
## Línea en pantalla (la HUD la dibuja): [quién, texto, visible 0..1]
var cur_who: String = ""
var cur_text: String = ""
## Expresión del retrato en la línea actual (Reparto.EXPRESSIONS).
var cur_expr: String = "neutral"
var cur_shown: float = 0.0
var _steps: Array = []
var _i: int = 0
var _wait: float = 0.0
var _line_t: float = 0.0
var _line_dur: float = 0.0
var _in_line: bool = false
var _on_done: Callable = Callable()
var _walking: bool = false
## 0..1 franjas de cine (animadas)
var bars: float = 0.0
## Saltar la escena manteniendo PAUSA (como en Batman); 0..1 para la barra.
const SKIP_HOLD := 0.7
var skip_progress: float = 0.0
var _skip_hold: float = 0.0


func play(steps: Array, on_done: Callable = Callable(), with_bars: bool = true) -> void:
	_steps = steps
	_i = 0
	_wait = 0.0
	_in_line = false
	_on_done = on_done
	active = true
	letterbox = with_bars
	cur_who = ""
	cur_text = ""
	# la radio pendiente de antes no sobrevive a la escena (no se cuela en la
	# fase siguiente); lo que se diga durante la escena espera a que acabe
	if level != null and level.hud != null:
		level.hud.clear_comms(false)
	if level != null and level.hal != null:
		level.hal.vx = 0.0
		level.hal.vz = 0.0


func _process(delta: float) -> void:
	bars = move_toward(bars, 1.0 if (active and letterbox) else 0.0, delta * 3.0)
	if not active:
		_skip_hold = 0.0
		skip_progress = 0.0
		return
	if skippable and not get_tree().paused and Input.is_action_pressed("pause"):
		_skip_hold += delta
		if _skip_hold >= SKIP_HOLD:
			_skip_hold = 0.0
			skip_progress = 0.0
			skip()
			return
	else:
		_skip_hold = maxf(0.0, _skip_hold - delta * 2.0)
	skip_progress = clampf(_skip_hold / SKIP_HOLD, 0.0, 1.0)
	if _in_line:
		_line_t += delta
		cur_shown = minf(1.0, cur_shown + delta * 45.0 / maxf(1.0, cur_text.length()))
		if _line_t >= _line_dur:
			_end_line()
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if _walking:
		if level.hal.auto_x == INF:
			_walking = false
		else:
			return
	while active and not _in_line and _wait <= 0.0:
		if _i >= _steps.size():
			_finish()
			return
		var s: Array = _steps[_i]
		_i += 1
		_run(s)


func _run(s: Array) -> void:
	match String(s[0]):
		"line":
			cur_who = String(s[1])
			cur_text = String(s[2])
			cur_expr = "neutral"
			var secs: float = -1.0
			for extra in s.slice(3):
				if extra is String:
					cur_expr = extra
				else:
					secs = float(extra)
			cur_shown = 0.0
			_line_t = 0.0
			# tiempo de lectura: ~15 caracteres por segundo, mínimo 2,6 s
			_line_dur = secs if secs > 0.0 else maxf(2.6, cur_text.length() / 15.0 + 1.2)
			_in_line = true
		"wait":
			_wait = float(s[1])
		"cam":
			cam_override = true
			cam_target = Vector2(float(s[1]), float(s[2]))
			cam_zoom = float(s[3])
			cam_speed = float(s[4]) if s.size() > 4 else 3.0
		"cam_free":
			cam_override = false
		"call":
			(s[1] as Callable).call()
		"fade":
			Game.flash_fade(float(s[1]))
			_wait = float(s[1]) * 0.45
		"letterbox":
			letterbox = bool(s[1])
		"walk":
			level.hal.auto_x = float(s[1])
			_walking = true


func _end_line() -> void:
	_in_line = false
	cur_who = ""
	cur_text = ""
	cur_expr = "neutral"


func _input(event: InputEvent) -> void:
	if not active or get_tree().paused:
		return
	var adv: bool = false
	# avanzar: GOLPE, SUBIR (= saltar en Batman), ENTER o tocar
	if event.is_action_pressed("attack_light") or event.is_action_pressed("accept") or event.is_action_pressed("ascend"):
		adv = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and (event as InputEventMouseButton).device != InputEvent.DEVICE_ID_EMULATION:
		adv = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		adv = true
	# en táctil no hay tecla que mantener: el botón ESQUIVA salta la escena
	if event.is_action_pressed("dodge") and skippable and Controls.active():
		skip()
		get_viewport().set_input_as_handled()
		return
	if adv and _in_line:
		if cur_shown < 1.0:
			cur_shown = 1.0
		else:
			_end_line()
		get_viewport().set_input_as_handled()


## Salta la escena: ejecuta de golpe las acciones pendientes (sin diálogos ni
## esperas) para dejar el mundo en el estado correcto.
func skip() -> void:
	if not active:
		return
	_end_line()
	while _i < _steps.size():
		var s: Array = _steps[_i]
		_i += 1
		if String(s[0]) in ["call", "letterbox"]:
			_run(s)
		elif String(s[0]) == "walk":
			level.hal.wx = float(s[1])
	level.hal.auto_x = INF
	_walking = false
	Game.flash_fade(0.4)
	# la cartela del título se va con la escena: si no, se quedaba unos segundos sobre la partida
	for n: Node in get_tree().get_nodes_in_group(&"rotulo_titulo"):
		n.remove_from_group(&"rotulo")
		n.queue_free()
	_finish()


func _finish() -> void:
	active = false
	cam_override = false
	_end_line()
	if level != null:
		level.lock_input(0.25)
	var cb: Callable = _on_done
	_on_done = Callable()
	finished_scene.emit()
	if cb.is_valid():
		cb.call()
