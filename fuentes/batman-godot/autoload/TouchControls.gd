extends CanvasLayer
## Controlador táctil para móviles y tablets (WayneTech Dark-OS).
##
## · Izquierda: stick flotante (aparece donde se apoya el pulgar). Horizontal
##   = moverse (a fondo = correr), abajo = agacharse (en carrera = deslizarse),
##   abajo del todo = bajar de una pasarela, arriba = subir. Un botón de sigilo
##   deja a Batman agachado sin mantener el pulgar.
## · Derecha: Salto/Planeo (mantener), Golpe, Golpe fuerte, Contraataque,
##   Esquiva, Batgarra, Gadget (+ cambio), Visión Detective e Interacción.
## · Arriba a la derecha: Pausa (en cinemáticas: mantener = saltar escena).
##
## Todo pasa por las mismas acciones del InputMap que el teclado y el mando
## (Input.action_press/release), así que el juego no distingue el origen.
## Multitáctil: cada dedo (índice de toque) se asigna a un único control.
##
## Visibilidad: «Auto» (aparece con el primer toque o en pantallas táctiles
## de móvil/tablet y se oculta al usar teclado o mando), «Activado» o
## «Desactivado». Opacidad y tamaño se ajustan en Configuración y Pausa.
## Coste: solo se redibuja cuando cambia algo (toques, estado), nunca por frame.
##
## Primera partida con el mando en pantalla: mini tutorial (TouchTutorial) que
## pausa el juego y señala cada control con flechas. Se guarda como visto en
## settings.touch_tutorial_done y se repite desde Configuración.

signal visibility_changed_touch(on: bool)

const MODE_AUTO := 0
const MODE_ON := 1
const MODE_OFF := 2
const MODE_NAMES := ["Auto", "Activado", "Desactivado"]

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const RED := Color("#DC2626")
const INK := Color("#020305")

## Botones: id, acciones, posición en píxeles CSS desde la esquina (ancla),
## radio CSS, icono, capacidad del jugador que lo habilita y si es principal.
const BUTTONS := [
	{"id": "jump", "actions": ["jump"], "anchor": Vector2(1, 1), "at": Vector2(-80, -80), "r": 44.0, "icon": "jump", "can": "jump", "main": true},
	{"id": "attack", "actions": ["attack_light"], "anchor": Vector2(1, 1), "at": Vector2(-196, -64), "r": 40.0, "icon": "attack", "can": "attack", "main": true},
	{"id": "heavy", "actions": ["attack_heavy"], "anchor": Vector2(1, 1), "at": Vector2(-290, -50), "r": 28.0, "icon": "heavy", "can": "attack"},
	{"id": "counter", "actions": ["counter"], "anchor": Vector2(1, 1), "at": Vector2(-178, -170), "r": 31.0, "icon": "counter", "can": "attack"},
	{"id": "dodge", "actions": ["dodge"], "anchor": Vector2(1, 1), "at": Vector2(-74, -196), "r": 29.0, "icon": "dodge", "can": "attack"},
	{"id": "detective", "actions": ["detective"], "anchor": Vector2(1, 1), "at": Vector2(-268, -150), "r": 26.0, "icon": "eye", "can": "detective"},
	{"id": "interact", "actions": ["interact", "takedown"], "anchor": Vector2(1, 1), "at": Vector2(-262, -240), "r": 28.0, "icon": "hand", "can": "interact"},
	{"id": "gadget", "actions": ["gadget_use"], "anchor": Vector2(1, 1), "at": Vector2(-160, -266), "r": 28.0, "icon": "batarang", "can": "gadget"},
	{"id": "gnext", "actions": ["gadget_next"], "anchor": Vector2(1, 1), "at": Vector2(-200, -320), "r": 19.0, "icon": "cycle", "can": "gadget"},
	{"id": "grapple", "actions": ["grapple"], "anchor": Vector2(1, 1), "at": Vector2(-70, -292), "r": 27.0, "icon": "hook", "can": "grapple"},
	{"id": "sneak", "actions": [], "anchor": Vector2(0, 1), "at": Vector2(262, -50), "r": 24.0, "icon": "sneak", "can": "crouch"},
	{"id": "pause", "actions": ["pause"], "anchor": Vector2(1, 0), "at": Vector2(-46, 46), "r": 24.0, "icon": "pause", "can": ""},
]
## Altura CSS que ocupa el racimo derecho (para encogerlo en móviles bajos).
const CLUSTER_CSS_H := 345.0
## Posición de reposo del stick (CSS desde abajo a la izquierda) y radios.
const STICK_REST := Vector2(136, -132)
const STICK_BASE_R := 62.0
const STICK_KNOB_R := 27.0

var _view: Control
## true mientras los controles están en pantalla y gobiernan el juego.
var shown: bool = false
## «play» (todo), «cine» (solo saltar escena) u «off».
var _ctx: String = "off"
## Modo Auto: ha llegado un toque y no se ha usado teclado/ratón/mando después.
var _touch_seen: bool = false
var _mobile_hint: bool = false

var _u: float = 1.0           # píxeles lógicos por píxel CSS
var _fit: float = 1.0         # escala para que el racimo quepa en pantallas bajas
var _rects: Dictionary = {}   # id → [centro, radio] en coordenadas lógicas
var _enabled: Dictionary = {} # id → disponible para el perfil del jugador
var _down: Dictionary = {}    # id → índice del dedo que lo pulsa
var _held: Dictionary = {}    # acción → fuerza aplicada
var _sneak_on: bool = false
var _prompt_on: bool = false  # hay algo con lo que interactuar (resalta el botón)

var _stick_finger: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_vec: Vector2 = Vector2.ZERO

var _mouse_stripped: bool = false
var _stripped_events: Dictionary = {}   # acción → [InputEventMouseButton]
var _last_touch_ms: int = -100000
var _poll_t: float = 0.0
var _last_view: Vector2 = Vector2.ZERO

var tutorial: TouchTutorial
var _play_since_ms: int = -1
## Segundos de juego con el mando visible antes de lanzar el tutorial (deja
## acabar transiciones y el primer fundido del nivel).
const TUTORIAL_DELAY_MS := 1200


func _ready() -> void:
	layer = 48   # sobre el HUD y las cinemáticas, bajo el menú de pausa (50)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	add_child(_view)
	tutorial = TouchTutorial.new()
	tutorial.closed.connect(func() -> void: _update_context(true))
	add_child(tutorial)
	visible = false
	_mobile_hint = _detect_mobile()
	_touch_seen = _mobile_hint
	if _mobile_hint:
		_strip_mouse_attacks(true)
	get_tree().root.size_changed.connect(_relayout)
	_relayout.call_deferred()


# ------------------------------------------------------------------ ajustes

func mode() -> int:
	return clampi(int(GameState.settings.get("touch_mode", MODE_AUTO)), MODE_AUTO, MODE_OFF)


func mode_name(m: int = -1) -> String:
	return String(MODE_NAMES[mode() if m < 0 else clampi(m, 0, 2)])


func opacity() -> float:
	return clampf(float(GameState.settings.get("touch_opacity", 0.6)), 0.15, 1.0)


func size_mul() -> float:
	return clampf(float(GameState.settings.get("touch_size", 1.0)), 0.7, 1.4)


func set_mode(m: int) -> void:
	GameState.settings["touch_mode"] = clampi(m, MODE_AUTO, MODE_OFF)
	GameState.save_settings()
	if mode() == MODE_ON:
		_strip_mouse_attacks(_touch_seen)
	_update_context(true)


## Tutorial táctil: ya visto / volver a mostrarlo en la próxima partida.
func tutorial_done() -> bool:
	return bool(GameState.settings.get("touch_tutorial_done", false))


func restart_tutorial() -> void:
	GameState.settings["touch_tutorial_done"] = false
	GameState.save_settings()
	_play_since_ms = -1


## Píxeles lógicos por píxel CSS (para escalar textos y flechas del tutorial).
func unit() -> float:
	return _u


## [centro, radio] de un control en coordenadas lógicas («stick» = palanca en
## reposo); vacío si no existe.
func target_rect(id: String) -> Array:
	if id == "stick":
		return [_stick_rest(), _stick_r()]
	return _rects.get(id, [])


## El jugador ya tiene la habilidad de ese control (los demás salen atenuados).
func is_available(id: String) -> bool:
	return id == "stick" or bool(_enabled.get(id, true))


func redraw() -> void:
	if _view != null:
		_view.queue_redraw()


## Llamado por GameState.apply_settings (opacidad, tamaño).
func settings_changed() -> void:
	_relayout()


## El jugador está usando la pantalla táctil (para los textos de ayuda).
func is_touch_active() -> bool:
	return shown or (mode() != MODE_OFF and _touch_seen)


## Un punto lógico de la pantalla está sobre un control táctil visible
## (las cinemáticas no avanzan el diálogo al tocar «saltar escena»).
func owns_point(p: Vector2) -> bool:
	if not shown:
		return false
	for id in _rects.keys():
		if _visible_in_ctx(String(id)):
			var cr: Array = _rects[id]
			if p.distance_to(cr[0]) <= float(cr[1]) * 1.25:
				return true
	return false


# ------------------------------------------------------------------ detección

## Móvil o tablet: SO móvil, o navegador con puntero principal grueso (dedo).
func _detect_mobile() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):
		var r: Variant = JavaScriptBridge.eval("(function(){try{var c=window.matchMedia&&matchMedia('(pointer: coarse)').matches;var t=(navigator.maxTouchPoints||0)>0;var ua=/Android|iPhone|iPad|iPod|Mobile|Tablet|Silk|Kindle/i.test(navigator.userAgent)||(navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1);return !!(t&&(c||ua));}catch(e){return false;}})()", true)
		return r == true
	return false


func is_mobile() -> bool:
	return _mobile_hint


# ------------------------------------------------------------------ bucle

func _process(delta: float) -> void:
	_poll_t -= delta
	if _poll_t > 0.0:
		return
	# 8 veces por segundo basta para decidir el contexto y las habilidades
	_poll_t = 0.12
	_update_context(false)


func _update_context(force: bool) -> void:
	var want: String = _wanted_context()
	var vr: Vector2 = _view_size()
	if vr != _last_view:
		_relayout()
	if want != _ctx or force:
		_ctx = want
		if _ctx != "play":
			_release_all(_ctx == "cine")
		var on: bool = _ctx != "off"
		if on != shown:
			shown = on
			visible = on
			visibility_changed_touch.emit(on)
	if _ctx == "play":
		_refresh_abilities()
		_maybe_start_tutorial()
	else:
		_play_since_ms = -1
	if shown:
		_view.queue_redraw()


## Primera vez que el mando gobierna el juego: tras un instante, el tutorial.
func _maybe_start_tutorial() -> void:
	if tutorial == null or tutorial.active or tutorial_done():
		_play_since_ms = -1
		return
	var now: int = Time.get_ticks_msec()
	if _play_since_ms < 0:
		_play_since_ms = now
	elif now - _play_since_ms >= TUTORIAL_DELAY_MS:
		_play_since_ms = -1
		tutorial.start()
		_update_context.call_deferred(true)


func _wanted_context() -> String:
	if tutorial != null and tutorial.active:
		return "tuto"
	var m: int = mode()
	if m == MODE_OFF or (m == MODE_AUTO and not _touch_seen):
		return "off"
	if not GameState.in_level or get_tree().paused:
		return "off"
	var lvl: Node = GameState.level
	if lvl == null or not is_instance_valid(lvl) or not lvl.is_inside_tree():
		return "off"
	if CinematicManager.active:
		return "cine"
	var pm: Variant = lvl.get("pause_menu")
	if pm is PauseMenu and (pm as PauseMenu).is_open:
		return "off"
	return "play"


func _player() -> Node:
	var lvl: Node = GameState.level
	if lvl == null or not is_instance_valid(lvl):
		return null
	var p: Variant = lvl.get("player")
	return p as Node if p is Node and is_instance_valid(p) else null


func _refresh_abilities() -> void:
	var p: Node = _player()
	var changed: bool = false
	for b in BUTTONS:
		var need: String = String(b["can"])
		var ok: bool = true
		if need != "" and p != null and p.has_method("can"):
			ok = bool(p.call("can", need))
		if bool(_enabled.get(b["id"], true)) != ok:
			_enabled[b["id"]] = ok
			changed = true
	var pr: bool = p != null and String(p.get("prompt")) != ""
	if pr != _prompt_on:
		_prompt_on = pr
	if changed and not bool(_enabled.get("sneak", true)) and _sneak_on:
		_sneak_on = false
		_apply_stick()


# ------------------------------------------------------------------ entrada

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_last_touch_ms = Time.get_ticks_msec()
		if not _touch_seen:
			_touch_seen = true
			_strip_mouse_attacks(true)
			_update_context(true)
		elif not _mouse_stripped:
			_strip_mouse_attacks(true)
		if not shown:
			return
		if st.pressed:
			if _touch_down(st.index, st.position):
				get_viewport().set_input_as_handled()
		elif _touch_up(st.index):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if shown and sd.index == _stick_finger:
			_stick_vec = ((sd.position - _stick_origin) / maxf(_stick_r(), 1.0)).limit_length(1.0)
			_apply_stick()
			_view.queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		_other_input()
	elif event is InputEventJoypadButton and event.is_pressed():
		_other_input()
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		# ratón real (no el emulado a partir de un toque)
		if Time.get_ticks_msec() - _last_touch_ms > 600:
			if event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0):
				_strip_mouse_attacks(false)
				if event is InputEventMouseButton:
					_other_input()


## Teclado, ratón o mando: en Auto, los controles táctiles se retiran.
func _other_input() -> void:
	if mode() == MODE_AUTO and _touch_seen:
		_touch_seen = false
		_strip_mouse_attacks(false)
		_update_context(true)


func _touch_down(index: int, pos: Vector2) -> bool:
	if _ctx == "tuto":
		# tocar el control señalado avanza; el resto de toques va a los botones
		# del tutorial (Siguiente / Saltar) a través del ratón emulado
		if tutorial.hits_target(pos):
			tutorial.next()
			return true
		return false
	for b in BUTTONS:
		var id: String = String(b["id"])
		if not _visible_in_ctx(id) or not _rects.has(id):
			continue
		var cr: Array = _rects[id]
		if pos.distance_to(cr[0]) <= float(cr[1]) * 1.25:
			_down[id] = index
			if id == "sneak":
				_sneak_on = not _sneak_on
				_apply_stick()
			else:
				for a in b["actions"]:
					_press(String(a))
			_view.queue_redraw()
			return true
	if _ctx == "play" and _stick_finger < 0 and _in_stick_zone(pos):
		_stick_finger = index
		_stick_origin = _clamp_origin(pos)
		_stick_vec = ((pos - _stick_origin) / maxf(_stick_r(), 1.0)).limit_length(1.0)
		_apply_stick()
		_view.queue_redraw()
		return true
	return false


func _touch_up(index: int) -> bool:
	var hit: bool = false
	if index == _stick_finger:
		_stick_finger = -1
		_stick_vec = Vector2.ZERO
		_apply_stick()
		hit = true
	for id in _down.keys():
		if int(_down[id]) != index:
			continue
		_down.erase(id)
		hit = true
		for b in BUTTONS:
			if String(b["id"]) == String(id):
				for a in b["actions"]:
					_release(String(a))
	if hit:
		_view.queue_redraw()
	return hit


func _visible_in_ctx(id: String) -> bool:
	match _ctx:
		"play":
			return true
		"cine":
			return id == "pause"
		"tuto":
			return true
	return false


func _in_stick_zone(p: Vector2) -> bool:
	var vs: Vector2 = _view_size()
	return p.x < vs.x * 0.45 and p.y > vs.y * 0.28


func _clamp_origin(p: Vector2) -> Vector2:
	var vs: Vector2 = _view_size()
	var r: float = _stick_r()
	return Vector2(clampf(p.x, r + 12.0 * _u, vs.x * 0.45), clampf(p.y, vs.y * 0.28 + r, vs.y - r - 8.0 * _u))


## Stick → acciones de movimiento con fuerza analógica.
func _apply_stick() -> void:
	var v: Vector2 = _stick_vec
	var dead: float = 0.18
	var sx: float = clampf((absf(v.x) - dead) / (1.0 - dead), 0.0, 1.0)
	_set_strength("move_left", sx if v.x < 0.0 else 0.0)
	_set_strength("move_right", sx if v.x > 0.0 else 0.0)
	_set_strength("run", 1.0 if absf(v.x) > 0.9 and v.y < 0.45 else 0.0)
	var down: bool = v.y > 0.5 and v.y > absf(v.x) * 0.6
	_set_strength("crouch_stealth", 1.0 if (down or _sneak_on) else 0.0)
	_set_strength("move_down", 1.0 if v.y > 0.86 else 0.0)
	_set_strength("move_up", 1.0 if v.y < -0.65 and -v.y > absf(v.x) * 0.6 else 0.0)


func _set_strength(action: String, s: float) -> void:
	if s > 0.0:
		_press(action, s)
	else:
		_release(action)


func _press(action: String, strength: float = 1.0) -> void:
	if not InputMap.has_action(action):
		return
	if _held.has(action) and is_equal_approx(float(_held[action]), strength):
		return
	_held[action] = strength
	Input.action_press(action, strength)


func _release(action: String) -> void:
	if _held.has(action):
		_held.erase(action)
		Input.action_release(action)


## Suelta todo (al pausar, en cinemáticas o al ocultarse) para que ninguna
## acción quede «pegada». En cinemáticas se conserva la pausa (saltar escena).
func _release_all(keep_pause: bool = false) -> void:
	for a in _held.keys():
		if keep_pause and String(a) == "pause":
			continue
		Input.action_release(String(a))
		_held.erase(a)
	for id in _down.keys():
		if not (keep_pause and String(id) == "pause"):
			_down.erase(id)
	_stick_finger = -1
	_stick_vec = Vector2.ZERO
	_sneak_on = false


## Con el dedo, el ratón emulado (clic izquierdo/derecho) no debe golpear:
## se retiran los clics de las acciones de ataque y se devuelven al volver
## a usar un ratón de verdad.
func _strip_mouse_attacks(on: bool) -> void:
	if on == _mouse_stripped:
		return
	_mouse_stripped = on
	for action in ["attack_light", "attack_heavy"]:
		if not InputMap.has_action(action):
			continue
		if on:
			var removed: Array = []
			for ev in InputMap.action_get_events(action):
				if ev is InputEventMouseButton:
					removed.append(ev)
					InputMap.action_erase_event(action, ev)
			_stripped_events[action] = removed
		else:
			for ev in _stripped_events.get(action, []):
				if not InputMap.action_has_event(action, ev):
					InputMap.action_add_event(action, ev)
			_stripped_events.erase(action)


# ------------------------------------------------------------------ disposición

func _view_size() -> Vector2:
	if not is_inside_tree():
		return Vector2(1920, 1080)
	return get_viewport().get_visible_rect().size


func _relayout() -> void:
	if not is_inside_tree():
		return
	var vs: Vector2 = _view_size()
	_last_view = vs
	var win: Vector2 = Vector2(get_tree().root.size)
	var css_h: float
	if OS.has_feature("web"):
		css_h = win.y / maxf(DisplayServer.screen_get_scale(), 0.5)
	else:
		# escritorio: píxeles físicos → «CSS» a 96 ppp (monitores 4K escalados)
		var dpi: float = float(DisplayServer.screen_get_dpi())
		css_h = win.y * 96.0 / clampf(dpi, 96.0, 400.0)
	css_h = maxf(css_h, 1.0)
	_u = clampf(vs.y / css_h, 0.6 if _mobile_hint else 0.85, 4.0)
	# que el racimo derecho nunca ocupe más del 82 % del alto ni del 45 % del ancho
	var css_w: float = vs.x / _u
	var fit_max: float = minf(css_h * 0.82 / CLUSTER_CSS_H, css_w * 0.45 / 330.0)
	# el tamaño elegido nunca hace que el racimo choque con la pausa o se salga
	_fit = minf(minf(1.0, fit_max) * size_mul(), fit_max)
	var k: float = _u * _fit
	var margin: float = (14.0 if not _mobile_hint else 22.0) * _u
	_rects.clear()
	for b in BUTTONS:
		var anchor: Vector2 = b["anchor"]
		var at: Vector2 = b["at"]
		var corner := Vector2(vs.x * anchor.x, vs.y * anchor.y)
		var pad := Vector2(-margin if anchor.x > 0.5 else margin, -margin if anchor.y > 0.5 else margin)
		var r: float = float(b["r"]) * k
		var c: Vector2 = corner + pad + at * k
		if String(b["id"]) == "pause":
			# la pausa no se encoge tanto y queda a la izquierda del indicador
			# de visibilidad del HUD (arriba a la derecha)
			r = float(b["r"]) * _u * maxf(_fit, 0.85)
			c = Vector2(vs.x - 190.0 - r, 20.0 + r)
		_rects[b["id"]] = [c, r]
	if _view != null:
		_view.queue_redraw()


func _stick_r() -> float:
	return STICK_BASE_R * _u * _fit


func _stick_rest() -> Vector2:
	var vs: Vector2 = _view_size()
	var margin: float = (14.0 if not _mobile_hint else 22.0) * _u
	return Vector2(margin, vs.y - margin) + STICK_REST * _u * _fit


# ------------------------------------------------------------------ dibujo

func _draw_view() -> void:
	if not shown:
		return
	var op: float = opacity()
	var focus: Array = tutorial.targets() if _ctx == "tuto" else []
	if _ctx == "tuto":
		# escena en penumbra: solo destaca lo que señala el tutorial
		_view.draw_rect(Rect2(Vector2.ZERO, _view_size()), Color(INK.r, INK.g, INK.b, 0.62))
	if _ctx == "play" or _ctx == "tuto":
		var sop: float = op if focus.is_empty() else (maxf(op, 0.95) if focus.has("stick") else op * 0.3)
		_draw_stick(sop)
		if focus.has("stick"):
			_draw_focus_ring(_stick_rest(), _stick_r())
	for b in BUTTONS:
		var id: String = String(b["id"])
		if not _visible_in_ctx(id) or not _rects.has(id):
			continue
		var cr: Array = _rects[id]
		var c: Vector2 = cr[0]
		var r: float = cr[1]
		var on: bool = _down.has(id) or (id == "sneak" and _sneak_on)
		var avail: bool = _ctx == "cine" or bool(_enabled.get(id, true))
		var a: float = op * (1.0 if avail else 0.35)
		if not focus.is_empty():
			a = maxf(op, 0.95) * (1.0 if avail else 0.55) if focus.has(id) else op * 0.25
		var tint: Color = GOLD if bool(b.get("main", false)) or on else STEEL
		if id == "counter":
			tint = Color("#7FB8D6") if not on else GOLD
		_view.draw_circle(c, r, Color(INK.r, INK.g, INK.b, (0.62 if not on else 0.8) * a))
		if on:
			_view.draw_circle(c, r, Color(GOLD.r, GOLD.g, GOLD.b, 0.28 * a))
		_view.draw_arc(c, r, 0.0, TAU, 40, Color(tint.r, tint.g, tint.b, 0.9 * a), maxf(2.0, r * 0.07), true)
		var icon_name: String = String(b["icon"])
		if _ctx == "cine" and id == "pause":
			icon_name = "skip"
			var sp: float = CinematicManager.layer.skip_progress if CinematicManager.layer != null else 0.0
			if sp > 0.0:
				_view.draw_arc(c, r + 5.0 * _u, -PI * 0.5, -PI * 0.5 + TAU * sp, 40, Color(GOLD.r, GOLD.g, GOLD.b, a), 3.0 * _u, true)
		if id == "interact" and _prompt_on and _ctx == "play":
			_view.draw_arc(c, r + 4.0 * _u, 0.0, TAU, 40, Color(GOLD.r, GOLD.g, GOLD.b, a), 3.0 * _u, true)
		if id == "gadget" and GameState.current_gadget() != "disco" and GameState.GADGETS.has(GameState.current_gadget()):
			icon_name = "smoke"
		_draw_icon(icon_name, c, r * 0.5, Color(tint.r, tint.g, tint.b, a) if avail else Color(0.5, 0.55, 0.6, a))
		if focus.has(id):
			_draw_focus_ring(c, r)


## Anillo dorado que late alrededor del control que señala el tutorial.
func _draw_focus_ring(c: Vector2, r: float) -> void:
	var k: float = fmod(float(Time.get_ticks_msec()) / 900.0, 1.0)
	_view.draw_arc(c, r * 1.12, 0.0, TAU, 48, GOLD, maxf(2.5, 3.0 * _u), true)
	_view.draw_arc(c, r * (1.12 + 0.3 * k), 0.0, TAU, 48, Color(GOLD.r, GOLD.g, GOLD.b, 0.8 * (1.0 - k)), maxf(2.0, 2.5 * _u), true)


func _draw_stick(op: float) -> void:
	var active: bool = _stick_finger >= 0
	var base: Vector2 = _stick_origin if active else _stick_rest()
	var r: float = _stick_r()
	var a: float = op * (1.0 if active else 0.7)
	_view.draw_circle(base, r, Color(INK.r, INK.g, INK.b, 0.45 * a))
	_view.draw_arc(base, r, 0.0, TAU, 48, Color(STEEL.r, STEEL.g, STEEL.b, 0.75 * a), maxf(2.0, r * 0.05), true)
	# marcas: izquierda, derecha y abajo (agacharse)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		var tip: Vector2 = base + d * r * 0.8
		var side: Vector2 = d.orthogonal() * r * 0.09
		_view.draw_colored_polygon(PackedVector2Array([tip + d * r * 0.1, tip + side, tip - side]), Color(STEEL.r, STEEL.g, STEEL.b, 0.6 * a))
	var knob: Vector2 = base + _stick_vec * r
	var kc: Color = GOLD if active else STEEL
	_view.draw_circle(knob, STICK_KNOB_R * _u * _fit, Color(kc.r, kc.g, kc.b, 0.55 * a))
	_view.draw_arc(knob, STICK_KNOB_R * _u * _fit, 0.0, TAU, 32, Color(kc.r, kc.g, kc.b, 0.95 * a), 2.0, true)


func _draw_icon(icon: String, c: Vector2, s: float, col: Color) -> void:
	var w: float = maxf(2.0, s * 0.16)
	match icon:
		"jump":
			_view.draw_polyline(PackedVector2Array([c + Vector2(-0.7, 0.15) * s, c + Vector2(0, -0.5) * s, c + Vector2(0.7, 0.15) * s]), col, w, true)
			_view.draw_polyline(PackedVector2Array([c + Vector2(-0.7, 0.75) * s, c + Vector2(0, 0.1) * s, c + Vector2(0.7, 0.75) * s]), Color(col.r, col.g, col.b, col.a * 0.55), w, true)
		"attack":
			_view.draw_colored_polygon(_star(c, s * 0.95, s * 0.42, 8), col)
		"heavy":
			_view.draw_colored_polygon(_star(c, s * 1.0, s * 0.5, 6), col)
			_view.draw_circle(c, s * 0.28, Color(INK.r, INK.g, INK.b, col.a))
		"counter":
			# flecha que vuelve: el golpe del rival se devuelve
			_view.draw_arc(c, s * 0.62, PI * 0.15, PI * 1.6, 20, col, w, true)
			var tip: Vector2 = c + Vector2(cos(PI * 0.15), sin(PI * 0.15)) * s * 0.62
			_view.draw_colored_polygon(PackedVector2Array([tip + Vector2(0.38, -0.05) * s, tip + Vector2(-0.12, -0.42) * s, tip + Vector2(-0.18, 0.2) * s]), col)
		"dodge":
			for o in [-0.32, 0.32]:
				_view.draw_polyline(PackedVector2Array([c + Vector2(o - 0.3, -0.55) * s, c + Vector2(o + 0.25, 0) * s, c + Vector2(o - 0.3, 0.55) * s]), col, w, true)
		"eye":
			var pts := PackedVector2Array()
			for i in 13:
				var t: float = float(i) / 12.0
				pts.append(c + Vector2(lerpf(-0.95, 0.95, t), -sin(t * PI) * 0.55) * s)
			for i in 13:
				var t: float = 1.0 - float(i) / 12.0
				pts.append(c + Vector2(lerpf(-0.95, 0.95, t), sin(t * PI) * 0.55) * s)
			_view.draw_polyline(pts, col, w, true)
			_view.draw_circle(c, s * 0.26, col)
		"hand":
			# rombo de acción con punto central (interactuar / derribo)
			var d := PackedVector2Array([c + Vector2(0, -0.8) * s, c + Vector2(0.8, 0) * s, c + Vector2(0, 0.8) * s, c + Vector2(-0.8, 0) * s, c + Vector2(0, -0.8) * s])
			_view.draw_polyline(d, col, w, true)
			_view.draw_circle(c, s * 0.2, col)
		"batarang":
			var p := PackedVector2Array([
				c + Vector2(-1.0, -0.25) * s, c + Vector2(-0.45, -0.05) * s, c + Vector2(-0.16, -0.38) * s,
				c + Vector2(0, -0.18) * s, c + Vector2(0.16, -0.38) * s, c + Vector2(0.45, -0.05) * s,
				c + Vector2(1.0, -0.25) * s, c + Vector2(0.55, 0.38) * s, c + Vector2(0, 0.22) * s, c + Vector2(-0.55, 0.38) * s,
			])
			_view.draw_colored_polygon(p, col)
		"cycle":
			_view.draw_arc(c, s * 0.6, -PI * 0.3, PI * 1.2, 16, col, w, true)
			var t2: Vector2 = c + Vector2(cos(-PI * 0.3), sin(-PI * 0.3)) * s * 0.6
			_view.draw_colored_polygon(PackedVector2Array([t2 + Vector2(0.35, 0.1) * s, t2 + Vector2(-0.15, -0.35) * s, t2 + Vector2(-0.1, 0.3) * s]), col)
		"hook":
			_view.draw_line(c + Vector2(-0.7, 0.7) * s, c + Vector2(0.35, -0.35) * s, col, w, true)
			_view.draw_colored_polygon(PackedVector2Array([c + Vector2(0.75, -0.75) * s, c + Vector2(0.55, -0.05) * s, c + Vector2(0.05, -0.55) * s]), col)
			_view.draw_arc(c + Vector2(-0.7, 0.7) * s, s * 0.16, 0.0, TAU, 12, col, w * 0.8, true)
		"sneak":
			_view.draw_polyline(PackedVector2Array([c + Vector2(-0.6, -0.45) * s, c + Vector2(0, 0.1) * s, c + Vector2(0.6, -0.45) * s]), col, w, true)
			_view.draw_line(c + Vector2(-0.7, 0.55) * s, c + Vector2(0.7, 0.55) * s, col, w, true)
		"smoke":
			for i in 5:
				var ang: float = TAU * i / 5.0
				_view.draw_circle(c + Vector2(cos(ang), sin(ang)) * s * 0.3 - Vector2(0, s * 0.15), s * 0.32, Color(col.r, col.g, col.b, col.a * 0.6))
			for i in GameState.smoke_charges:
				_view.draw_circle(c + Vector2((float(i) - (GameState.smoke_charges - 1) * 0.5) * s * 0.42, s * 0.78), s * 0.12, GOLD)
		"pause":
			_view.draw_rect(Rect2(c + Vector2(-0.45, -0.55) * s, Vector2(0.3, 1.1) * s), col)
			_view.draw_rect(Rect2(c + Vector2(0.15, -0.55) * s, Vector2(0.3, 1.1) * s), col)
		"skip":
			for o in [-0.45, 0.1]:
				_view.draw_colored_polygon(PackedVector2Array([c + Vector2(o - 0.2, -0.5) * s, c + Vector2(o + 0.35, 0) * s, c + Vector2(o - 0.2, 0.5) * s]), col)
			_view.draw_rect(Rect2(c + Vector2(0.5, -0.5) * s, Vector2(0.14, 1.0) * s), col)


func _star(c: Vector2, ro: float, ri: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2:
		var ang: float = -PI * 0.5 + PI * float(i) / float(n)
		p.append(c + Vector2(cos(ang), sin(ang)) * (ro if i % 2 == 0 else ri))
	return p
