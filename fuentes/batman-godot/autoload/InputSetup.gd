extends Node
## Define todas las acciones de entrada (teclado/ratón + mando) al arrancar.
## Las acciones se crean por código para que sean fáciles de remapear
## y no dependan de la configuración manual del editor.

signal device_changed(is_gamepad: bool)

const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT, "jaxis:0:-1"],
	"move_right": [KEY_D, KEY_RIGHT, "jaxis:0:1"],
	"move_up": [KEY_W, KEY_UP, "jaxis:1:-1"],
	"move_down": [KEY_S, KEY_DOWN, "jaxis:1:1"],
	"jump": [KEY_SPACE, "jbtn:0"],
	"run": [KEY_SHIFT, "jbtn:7"],
	"crouch_stealth": [KEY_C, KEY_CTRL, "jaxis:4:1"],
	"attack_light": [KEY_J, "mouse:1", "jbtn:2"],
	"attack_heavy": [KEY_K, "mouse:2", "jbtn:10"],
	"counter": [KEY_L, "jbtn:3"],
	"dodge": [KEY_Q, "jbtn:1"],
	"interact": [KEY_E, "jbtn:9"],
	"takedown": [KEY_E, "jbtn:9"],
	"grapple": [KEY_F, "jaxis:5:1"],
	"gadget_use": [KEY_R, "jbtn:11"],
	"gadget_next": [KEY_TAB, "jbtn:14"],
	"detective": [KEY_V, "jbtn:8"],
	"pause": [KEY_ESCAPE, KEY_P, "jbtn:6"],
	"ui_accept_alt": [KEY_ENTER, "jbtn:0"],
}

const PAD_NAMES := {
	0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L3", 8: "R3",
	9: "LB", 10: "RB", 11: "Cruceta ↑", 12: "Cruceta ↓", 13: "Cruceta ←", 14: "Cruceta →",
}
const AXIS_NAMES := {4: "LT", 5: "RT"}
## Nombres de los botones del controlador táctil (móvil / tablet).
const TOUCH_NAMES := {
	"move_left": "←", "move_right": "→", "move_up": "Stick ↑", "move_down": "Stick ↓",
	"jump": "Salto", "run": "Stick a fondo", "crouch_stealth": "Stick ↓", "attack_light": "Golpe",
	"attack_heavy": "Golpe fuerte", "counter": "Contra", "dodge": "Esquiva", "interact": "Acción",
	"takedown": "Acción", "grapple": "Garra", "gadget_use": "Gadget", "gadget_next": "Cambio",
	"detective": "Visión", "pause": "Pausa",
}

var using_gamepad: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Las acciones definidas en Proyecto > Configuración > Mapa de entrada
	# tienen prioridad; aquí solo se crean (o completan) las que falten.
	for action in ACTIONS.keys():
		if InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty():
			continue
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		for spec in ACTIONS[action]:
			var ev: InputEvent = _make_event(spec)
			if ev != null:
				InputMap.action_add_event(action, ev)


## Escribe el mapa por defecto en project.godot (uso desde el editor/headless).
func default_events(action: String) -> Array:
	var out: Array = []
	for spec in ACTIONS.get(action, []):
		var ev: InputEvent = _make_event(spec)
		if ev != null:
			out.append(ev)
	return out


func _make_event(spec: Variant) -> InputEvent:
	if spec is int:
		var k := InputEventKey.new()
		k.device = -1
		k.physical_keycode = int(spec)
		return k
	var parts: PackedStringArray = String(spec).split(":")
	match parts[0]:
		"mouse":
			var m := InputEventMouseButton.new()
			m.device = -1
			m.button_index = int(parts[1])
			return m
		"jbtn":
			var b := InputEventJoypadButton.new()
			b.device = -1
			b.button_index = int(parts[1])
			return b
		"jaxis":
			var a := InputEventJoypadMotion.new()
			a.device = -1
			a.axis = int(parts[1])
			a.axis_value = float(parts[2])
			return a
	return null


func _input(event: InputEvent) -> void:
	# F11 o Alt+Intro: alternar pantalla completa
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_F11 or (k.alt_pressed and (k.physical_keycode == KEY_ENTER or k.physical_keycode == KEY_KP_ENTER)):
			GameState.toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
	var pad: bool = using_gamepad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if pad != using_gamepad:
		using_gamepad = pad
		device_changed.emit(pad)


## Devuelve el nombre legible del control asignado a una acción
## según el dispositivo que se esté usando.
func label_for(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	var tc: Node = get_node_or_null("/root/TouchControls")
	if not using_gamepad and tc != null and bool(tc.call("is_touch_active")) and TOUCH_NAMES.has(action):
		return String(TOUCH_NAMES[action])
	for ev in InputMap.action_get_events(action):
		if using_gamepad:
			if ev is InputEventJoypadButton:
				return PAD_NAMES.get(int((ev as InputEventJoypadButton).button_index), "Botón")
			if ev is InputEventJoypadMotion:
				var ax: int = int((ev as InputEventJoypadMotion).axis)
				if AXIS_NAMES.has(ax):
					return AXIS_NAMES[ax]
		else:
			if ev is InputEventKey:
				var code: Key = (ev as InputEventKey).physical_keycode
				var txt: String = OS.get_keycode_string(code)
				return _translate_key(txt)
			if ev is InputEventMouseButton:
				var bi: int = int((ev as InputEventMouseButton).button_index)
				return "Clic izq." if bi == 1 else "Clic der."
	return "?"


func _translate_key(txt: String) -> String:
	match txt:
		"Space": return "Espacio"
		"Shift": return "Mayús"
		"Ctrl": return "Ctrl"
		"Escape": return "Esc"
		"Tab": return "Tab"
		"Enter": return "Intro"
		"Left": return "←"
		"Right": return "→"
		"Up": return "↑"
		"Down": return "↓"
	return txt
