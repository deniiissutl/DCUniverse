class_name UOptionRow
extends Button
## Fila de ajuste: nombre a la izquierda y valor a la derecha.
##   kind "cycle":  ‹ valor ›  (← → / cruceta, clic en cada mitad, Enter avanza)
##   kind "slider": barra 0..1 (← → en pasos, clic o arrastre)
##   kind "action": ejecuta algo (›)
## Emite «previewed» con foco o ratón encima (para mostrar su descripción).

signal previewed

var kind: String = "cycle"
var label_text: String = ""
var description: String = ""
## cycle: Callable() -> String con el valor visible; step: Callable(dir: int).
var get_text: Callable
var step: Callable
## slider: Callable() -> float y Callable(v: float).
var get_value: Callable
var set_value: Callable
var slider_step: float = 0.05
## action: Callable().
var action: Callable

var _hot: float = 0.0
var _flash: float = 0.0
var _drag: bool = false

const VALUE_W := 360.0


static func cycle(label_: String, get_text_: Callable, step_: Callable, desc: String = "") -> UOptionRow:
	var r := UOptionRow.new()
	r.kind = "cycle"
	r.label_text = label_
	r.get_text = get_text_
	r.step = step_
	r.description = desc
	return r


static func slider(label_: String, get_value_: Callable, set_value_: Callable, desc: String = "") -> UOptionRow:
	var r := UOptionRow.new()
	r.kind = "slider"
	r.label_text = label_
	r.get_value = get_value_
	r.set_value = set_value_
	r.description = desc
	return r


static func button_row(label_: String, action_: Callable, desc: String = "") -> UOptionRow:
	var r := UOptionRow.new()
	r.kind = "action"
	r.label_text = label_
	r.action = action_
	r.description = desc
	return r


func _init() -> void:
	flat = true
	text = ""
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	custom_minimum_size.y = 64


func _ready() -> void:
	mouse_entered.connect(func() -> void: previewed.emit())
	focus_entered.connect(func() -> void:
		UKit.sfx("move")
		previewed.emit())
	pressed.connect(func() -> void:
		if kind == "cycle":
			_change(1)
		elif kind == "action" and action.is_valid():
			UKit.sfx("ok")
			_flash = 1.0
			action.call())


func _change(dir: int) -> void:
	if kind == "cycle" and step.is_valid():
		step.call(dir)
	elif kind == "slider" and get_value.is_valid():
		set_value.call(clampf(float(get_value.call()) + slider_step * dir, 0.0, 1.0))
	else:
		return
	UKit.sfx("move")
	_flash = 1.0


func _gui_input(event: InputEvent) -> void:
	if kind != "action":
		if event.is_action_pressed("ui_left", true):
			_change(-1)
			accept_event()
			return
		if event.is_action_pressed("ui_right", true):
			_change(1)
			accept_event()
			return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if kind == "slider":
			_drag = mb.pressed
			if mb.pressed:
				grab_focus()
				_slide_to(mb.position.x)
			accept_event()
		elif kind == "cycle" and mb.pressed:
			grab_focus()
			_change(-1 if mb.position.x < size.x - VALUE_W * 0.5 - 24.0 else 1)
			accept_event()
	elif event is InputEventMouseMotion and _drag:
		_slide_to((event as InputEventMouseMotion).position.x)
		accept_event()


func _slide_to(x: float) -> void:
	var r := _bar_rect()
	set_value.call(clampf(snappedf((x - r.position.x) / r.size.x, 0.01), 0.0, 1.0))


func _bar_rect() -> Rect2:
	return Rect2(size.x - VALUE_W - 24.0, size.y * 0.5 - 3.0, VALUE_W, 6.0)


func _process(delta: float) -> void:
	_hot = UKit.approach(_hot, 1.0 if (is_hovered() or has_focus()) else 0.0, 16.0, delta)
	_flash = UKit.approach(_flash, 0.0, 8.0, delta)
	queue_redraw()


func _draw() -> void:
	var s := UKit.style()
	var w: float = size.x
	var h: float = size.y
	if _hot > 0.003:
		UKit.draw_hgrad(self, Rect2(0, 0, w, h), UKit.with_alpha(s.accent, 0.16 * _hot), UKit.with_alpha(s.accent, 0.03 * _hot))
		draw_rect(Rect2(0, h * (0.5 - 0.5 * _hot), 3, h * _hot), s.accent_bright)
	else:
		draw_rect(Rect2(0, h - 1, w, 1), Color(1, 1, 1, 0.05))
	var col: Color = s.text_dim.lerp(s.text, _hot)
	UKit.draw_line_text(self, label_text, "heading", 22, 26, h * 0.5, col)
	var vc: Color = s.text.lerp(s.accent_bright, _flash)
	match kind:
		"cycle":
			var t: String = String(get_text.call()) if get_text.is_valid() else ""
			var f := UKit.font("caps")
			var tw: float = f.get_string_size(t.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var cx: float = w - 24.0 - VALUE_W * 0.5
			UKit.draw_line_text(self, t.to_upper(), "caps", 18, cx - tw * 0.5, h * 0.5, vc)
			var cc: Color = UKit.with_alpha(s.accent_bright, 0.35 + 0.65 * _hot)
			UKit.draw_chevron(self, Vector2(cx - VALUE_W * 0.5 + 10.0, h * 0.5), 16.0, -1, cc)
			UKit.draw_chevron(self, Vector2(cx + VALUE_W * 0.5 - 10.0, h * 0.5), 16.0, 1, cc)
		"slider":
			var v: float = clampf(float(get_value.call()), 0.0, 1.0) if get_value.is_valid() else 0.0
			var r := _bar_rect()
			draw_style_box(UKit.box(Color(1, 1, 1, 0.1), 3), r)
			draw_style_box(UKit.box(s.accent.lerp(s.accent_bright, _hot), 3), Rect2(r.position, Vector2(r.size.x * v, r.size.y)))
			draw_circle(Vector2(r.position.x + r.size.x * v, r.get_center().y), 8.0 + 3.0 * _hot, s.text.lerp(s.accent_bright, _flash), true, -1.0, true)
		"action":
			UKit.draw_chevron(self, Vector2(w - 34.0, h * 0.5), 18.0, 1, UKit.with_alpha(s.accent_bright, 0.4 + 0.6 * _hot + 0.0 * _flash))
