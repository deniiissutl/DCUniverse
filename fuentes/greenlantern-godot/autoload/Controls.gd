extends CanvasLayer
## Entrada de GREEN LANTERN (2012): crea las acciones (teclado + ratón + mando)
## y dibuja el controlador táctil para móvil y tablet (stick, botones de
## combate, vuelo y anillo) con visibilidad y opacidad configurables.
## Los botones táctiles pulsan las mismas acciones que el teclado y el mando:
## la experiencia es idéntica en PC y en móvil.

signal touch_used

## Mapa alineado con Batman: Begins (fuentes/batman-godot/autoload/InputSetup.gd)
## para que pasar de un juego a otro no cambie la memoria muscular:
##   subir = saltar (Espacio / A) · bajar = agacharse (C / LT) · golpe J / X ·
##   golpe fuerte K / RB · escudo rápido = contraataque (L / Y) · esquiva Q / B ·
##   investigar = interactuar (E / LB) · construcción = gadget (Tab / cruceta).
## Clic izquierdo / derecho = golpe / fuerte: no van en este mapa, los lee
## Hal en _unhandled_input para que un clic sobre la interfaz no ataque.
const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT, "jaxis:0:-1"],
	"move_right": [KEY_D, KEY_RIGHT, "jaxis:0:1"],
	"move_up": [KEY_W, KEY_UP, "jaxis:1:-1"],
	"move_down": [KEY_S, KEY_DOWN, "jaxis:1:1"],
	"ascend": [KEY_SPACE, "jbtn:0"],
	"descend": [KEY_C, "jaxis:4:1"],  # sin Ctrl: Ctrl+W cierra la pestaña del navegador
	"attack_light": [KEY_J, "jbtn:2"],
	"attack_heavy": [KEY_K, "jbtn:10"],
	"shield": [KEY_L, "jbtn:3"],
	"dodge": [KEY_Q, KEY_SHIFT, "jbtn:1"],
	"interact": [KEY_E, "jbtn:9"],
	"construct_next": [KEY_TAB, "jbtn:14"],
	"construct_prev": ["jbtn:13"],
	"c1": [KEY_1], "c2": [KEY_2], "c3": [KEY_3], "c4": [KEY_4], "c5": [KEY_5], "c6": [KEY_6],
	"pause": [KEY_ESCAPE, KEY_P, "jbtn:6"],
	"accept": [KEY_ENTER, KEY_KP_ENTER, "jbtn:0"],
}

const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 9: "LB", 10: "RB",
	11: "Cruceta ↑", 12: "Cruceta ↓", 13: "Cruceta ←", 14: "Cruceta →"}
const AXIS_NAMES := {4: "LT", 5: "RT"}
const KEY_NAMES := {"Space": "ESPACIO", "Shift": "SHIFT", "Ctrl": "CTRL", "Escape": "ESC", "Enter": "ENTER", "Tab": "TAB",
	"Left": "←", "Right": "→", "Up": "↑", "Down": "↓"}
## Nombre de cada botón del controlador táctil.
const TOUCH_NAMES := {"attack_light": "GOLPE", "attack_heavy": "FUERTE", "dodge": "ESQUIVA", "ascend": "VOLAR",
	"descend": "BAJAR", "construct_next": "CONSTRUCCIÓN", "shield": "FUERTE con ESCUDO", "interact": "GOLPE"}

signal device_changed(is_gamepad: bool)
var using_gamepad: bool = false

## Botones táctiles: acción, centro (en el lienzo 1920x1080 anclado a la
## esquina inferior derecha), radio y etiqueta-icono.
const BUTTONS := [
	{"action": "attack_light", "pos": Vector2(-210, -200), "r": 96.0, "icon": "golpe"},
	{"action": "attack_heavy", "pos": Vector2(-410, -130), "r": 78.0, "icon": "fuerte"},
	{"action": "dodge", "pos": Vector2(-150, -420), "r": 66.0, "icon": "esquiva"},
	{"action": "ascend", "pos": Vector2(-360, -330), "r": 66.0, "icon": "subir"},
	{"action": "descend", "pos": Vector2(-540, -250), "r": 58.0, "icon": "bajar"},
	{"action": "construct_next", "pos": Vector2(-320, -520), "r": 56.0, "icon": "anillo"},
]

var enabled_in_scene: bool = false     # la escena de juego lo activa
var _root: Control
var _touches: Dictionary = {}          # índice -> acción o "stick"
var _stick_center := Vector2(250, 820)
var _stick_vec := Vector2.ZERO
var _stick_index: int = -1
var _pressed: Dictionary = {}
var _tutorial_t: float = 0.0
var _last_touch_ms: int = -100000


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_actions()
	using_gamepad = Input.get_connected_joypads().size() > 0
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_controls)
	add_child(_root)


func _setup_actions() -> void:
	for action in ACTIONS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.35)
		if not InputMap.action_get_events(action).is_empty():
			continue
		for spec in ACTIONS[action]:
			var ev: InputEvent = _make_event(spec)
			if ev != null:
				InputMap.action_add_event(action, ev)


func _make_event(spec: Variant) -> InputEvent:
	if spec is int:
		var k := InputEventKey.new()
		k.physical_keycode = spec
		return k
	var s: String = spec
	var parts: PackedStringArray = s.split(":")
	match parts[0]:
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(parts[1]) as MouseButton
			return m
		"jbtn":
			var b := InputEventJoypadButton.new()
			b.button_index = int(parts[1]) as JoyButton
			return b
		"jaxis":
			var a := InputEventJoypadMotion.new()
			a.axis = int(parts[1]) as JoyAxis
			a.axis_value = float(parts[2])
			return a
	return null


## ¿Hubo un toque hace poco? Los toques emulan clics de ratón y esos clics
## no deben atacar además del botón táctil.
func touch_recent() -> bool:
	return Time.get_ticks_msec() - _last_touch_ms < 600


## Clic de ratón sobre un botón táctil visible (PC con el mando en pantalla):
## pulsa esa acción y se consume, así no se suma el ataque del clic.
const MOUSE_TOUCH := -100


func _mouse_on_buttons(mb: InputEventMouseButton) -> bool:
	if mb.button_index != MOUSE_BUTTON_LEFT or mb.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if not mb.pressed:
		var held: Variant = _touches.get(MOUSE_TOUCH, "")
		if held == "":
			return false
		_press(String(held), false)
		_touches.erase(MOUSE_TOUCH)
		_root.queue_redraw()
		return true
	var a: String = _button_at(_to_canvas(mb.position), _root.get_viewport_rect().size)
	if a == "":
		return false
	_touches[MOUSE_TOUCH] = a
	_press(a, true)
	_root.queue_redraw()
	return true


## Visible solo durante el juego y si el ajuste (o la detección) lo pide.
func active() -> bool:
	return enabled_in_scene and Game.touch_visible() and not get_tree().paused


func set_enabled(on: bool) -> void:
	enabled_in_scene = on
	if not on:
		_release_all()
	_root.queue_redraw()
	if on and active() and not bool(Game.settings["touch_tutorial_done"]):
		_tutorial_t = 9.0


## Nombre del control de una acción en el dispositivo en uso (como en Batman).
func label_for(action: String) -> String:
	if Game.touch_visible() and not using_gamepad:
		return String(TOUCH_NAMES.get(action, action.to_upper()))
	if not InputMap.has_action(action):
		return "?"
	for ev in InputMap.action_get_events(action):
		if using_gamepad:
			if ev is InputEventJoypadButton:
				return String(PAD_NAMES.get(int((ev as InputEventJoypadButton).button_index), "Botón"))
			if ev is InputEventJoypadMotion and AXIS_NAMES.has(int((ev as InputEventJoypadMotion).axis)):
				return String(AXIS_NAMES[int((ev as InputEventJoypadMotion).axis)])
		else:
			if ev is InputEventKey:
				var txt: String = OS.get_keycode_string((ev as InputEventKey).physical_keycode)
				return String(KEY_NAMES.get(txt, txt.to_upper()))
	return "?"


## Última tecla, clic o toque: la deriva de un stick gastado no debe cambiar los botones de las
## ayudas de WASD a Stick (y vuelta) mientras se juega con teclado.
var _tecla_ms: int = -100000


func _track_device(event: InputEvent) -> void:
	var pad: bool = using_gamepad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		pad = using_gamepad or Time.get_ticks_msec() - _tecla_ms > 700
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		pad = false
		_tecla_ms = Time.get_ticks_msec()
	if pad != using_gamepad:
		using_gamepad = pad
		device_changed.emit(pad)


func _input(event: InputEvent) -> void:
	_track_device(event)
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		touch_used.emit()
	if not active():
		return
	if event is InputEventMouseButton and _mouse_on_buttons(event as InputEventMouseButton):
		get_viewport().set_input_as_handled()
		return
	var vp: Vector2 = _root.get_viewport_rect().size
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var p: Vector2 = _to_canvas(st.position)
		if st.pressed:
			if p.x < vp.x * 0.42 and p.y > vp.y * 0.35:
				_stick_index = st.index
				_stick_center = p
				_stick_vec = Vector2.ZERO
				_touches[st.index] = "stick"
			else:
				var a: String = _button_at(p, vp)
				if a != "":
					_touches[st.index] = a
					_press(a, true)
		else:
			var a2: Variant = _touches.get(st.index, "")
			if a2 == "stick":
				_stick_index = -1
				_stick_vec = Vector2.ZERO
				_apply_stick()
			elif a2 != "":
				_press(String(a2), false)
			_touches.erase(st.index)
		_root.queue_redraw()
		if _tutorial_t > 0.0 and _tutorial_t < 7.5:
			_tutorial_t = 0.0
			Game.settings["touch_tutorial_done"] = true
			Game.save_game()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_index:
			var d: Vector2 = _to_canvas(sd.position) - _stick_center
			_stick_vec = d.limit_length(130.0) / 130.0
			_apply_stick()
			_root.queue_redraw()


func _to_canvas(p: Vector2) -> Vector2:
	return _root.get_global_transform_with_canvas().affine_inverse() * p


func _button_center(b: Dictionary, vp: Vector2) -> Vector2:
	return vp + (b["pos"] as Vector2)


func _button_at(p: Vector2, vp: Vector2) -> String:
	for b in BUTTONS:
		if p.distance_to(_button_center(b, vp)) <= float(b["r"]) * 1.25:
			return b["action"]
	# botón de pausa (arriba a la derecha)
	if p.distance_to(Vector2(vp.x - 70, 70)) < 60.0:
		return "pause"
	return ""


func _press(action: String, on: bool) -> void:
	_pressed[action] = on
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _apply_stick() -> void:
	var v: Vector2 = _stick_vec
	_set_axis("move_left", maxf(0.0, -v.x))
	_set_axis("move_right", maxf(0.0, v.x))
	_set_axis("move_up", maxf(0.0, -v.y))
	_set_axis("move_down", maxf(0.0, v.y))


func _set_axis(action: String, s: float) -> void:
	if s > 0.2:
		Input.action_press(action, clampf(s, 0.0, 1.0))
	else:
		Input.action_release(action)


func _release_all() -> void:
	for a in _pressed.keys():
		if _pressed[a]:
			Input.action_release(a)
	_pressed.clear()
	_touches.clear()
	_stick_index = -1
	_stick_vec = Vector2.ZERO
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


func _process(delta: float) -> void:
	if _tutorial_t > 0.0:
		_tutorial_t -= delta
		if _tutorial_t <= 0.0:
			Game.settings["touch_tutorial_done"] = true
			Game.save_game()
		_root.queue_redraw()
	if not active() and not _pressed.is_empty():
		_release_all()
		_root.queue_redraw()
	_root.visible = active()


# ---------------------------------------------------------------- dibujo

func _draw_controls() -> void:
	if not active():
		return
	var vp: Vector2 = _root.get_viewport_rect().size
	var op: float = float(Game.settings["touch_opacity"])
	var green := Color(0.35, 1.0, 0.55, op)
	var dim := Color(0.02, 0.12, 0.06, op * 0.55)
	# stick
	var c: Vector2 = _stick_center if _stick_index >= 0 else Vector2(250, vp.y - 260)
	_root.draw_circle(c, 140.0, dim)
	_root.draw_arc(c, 140.0, 0, TAU, 48, green, 3.0, true)
	_root.draw_circle(c + _stick_vec * 110.0, 62.0, Color(0.35, 1.0, 0.55, op * 0.55))
	# botones
	for b in BUTTONS:
		var bc: Vector2 = _button_center(b, vp)
		var r: float = b["r"]
		var on: bool = bool(_pressed.get(b["action"], false))
		_root.draw_circle(bc, r, Color(0.2, 0.9, 0.45, op * 0.45) if on else dim)
		_root.draw_arc(bc, r, 0, TAU, 40, green, 3.0, true)
		_draw_icon(String(b["icon"]), bc, r * 0.5, Color(0.85, 1.0, 0.9, op + 0.2))
	# pausa
	var pc := Vector2(vp.x - 70, 70)
	_root.draw_circle(pc, 42.0, dim)
	_root.draw_rect(Rect2(pc + Vector2(-14, -16), Vector2(9, 32)), green)
	_root.draw_rect(Rect2(pc + Vector2(5, -16), Vector2(9, 32)), green)
	# tutorial inicial (primera partida táctil): señala cada zona
	if _tutorial_t > 0.0:
		var a: float = clampf(_tutorial_t, 0.0, 1.0)
		var f: Font = ThemeDB.fallback_font
		var col := Color(1, 1, 1, a)
		_root.draw_string(f, c + Vector2(-110, -170), "MOVERTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
		for b in BUTTONS:
			var label: String = {"golpe": "GOLPE", "fuerte": "FUERTE", "esquiva": "ESQUIVA", "subir": "VOLAR", "bajar": "BAJAR", "anillo": "CONSTRUCCIÓN"}[b["icon"]]
			_root.draw_string(f, _button_center(b, vp) + Vector2(-60, -float(b["r"]) - 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)


func _draw_icon(icon: String, c: Vector2, s: float, col: Color) -> void:
	match icon:
		"golpe":
			_root.draw_rect(Rect2(c - Vector2(s * 0.7, s * 0.55), Vector2(s * 1.4, s * 1.1)), col)
			_root.draw_rect(Rect2(c + Vector2(-s * 0.95, -s * 0.2), Vector2(s * 0.35, s * 0.7)), col)
		"fuerte":
			_root.draw_rect(Rect2(c + Vector2(-s, -s * 0.8), Vector2(s * 2.0, s * 0.8)), col)
			_root.draw_rect(Rect2(c + Vector2(-s * 0.15, 0), Vector2(s * 0.3, s)), col)
		"esquiva":
			for i in 3:
				var x: float = -s * 0.8 + i * s * 0.6
				_root.draw_polyline(PackedVector2Array([c + Vector2(x, -s * 0.6), c + Vector2(x + s * 0.5, 0), c + Vector2(x, s * 0.6)]), col, 5.0, true)
		"subir":
			_root.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.85, s * 0.55), c + Vector2(-s * 0.85, s * 0.55)]), col)
		"bajar":
			_root.draw_colored_polygon(PackedVector2Array([c + Vector2(0, s), c + Vector2(s * 0.85, -s * 0.55), c + Vector2(-s * 0.85, -s * 0.55)]), col)
		"anillo":
			_root.draw_arc(c, s * 0.8, 0, TAU, 32, col, 6.0, true)
			_root.draw_circle(c, s * 0.3, col)
