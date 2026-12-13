class_name UHintBar
extends HBoxContainer
## Pistas de control al pie («[Enter] Seleccionar  [Esc] Volver»). Muestra la
## tecla o el botón del dispositivo en uso (teclado o mando) y se oculta si se
## está usando la pantalla táctil.
##
## set_hints([{"action": "ui_accept", "text": "Seleccionar"},
##            {"kb": "1–5", "pad": "LB RB", "text": "Sección"}])

var _hints: Array = []
var _pad: bool = false
var _touch: bool = false


func _init() -> void:
	add_theme_constant_override("separation", 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_hints(hints: Array) -> void:
	if hints == _hints:
		return
	_hints = hints
	_rebuild()


func _input(event: InputEvent) -> void:
	var pad: bool = _pad
	var touch: bool = _touch
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
		touch = false
	elif event is InputEventKey or (event is InputEventMouseButton and not event.is_echo()):
		pad = false
		touch = false
	elif event is InputEventScreenTouch:
		touch = true
	if pad != _pad or touch != _touch:
		_pad = pad
		_touch = touch
		_rebuild()


func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	visible = not _touch
	for h in _hints:
		var key: String
		if h.has("action"):
			key = UKit.glyph(String(h["action"]), _pad)
		else:
			key = String(h.get("pad" if _pad else "kb", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_KeyCap.make(key, _pad))
		row.add_child(UKit.label(String(h.get("text", "")), "body", 18, UKit.style().text_dim))
		add_child(row)


class _KeyCap extends Control:
	var key: String = ""
	var circle: bool = false

	static func make(k: String, pad: bool) -> Control:
		var c := _KeyCap.new()
		c.key = k
		c.circle = pad and k.length() == 1
		var w: float = UKit.font("caps").get_string_size(k.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		c.custom_minimum_size = Vector2(34 if c.circle else maxf(34.0, w + 20.0), 34)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var s := UKit.style()
		var sb := UKit.box(Color(1, 1, 1, 0.08), 17 if circle else 6)
		sb.border_color = UKit.with_alpha(s.text, 0.35)
		sb.set_border_width_all(1)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var f := UKit.font("caps")
		var t := key.to_upper()
		var tw: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		UKit.draw_line_text(self, t, "caps", 14, (size.x - tw) * 0.5 + 1.0, size.y * 0.5, s.text)
