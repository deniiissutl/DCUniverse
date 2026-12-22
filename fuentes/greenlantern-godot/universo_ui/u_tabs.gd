class_name UTabs
extends HBoxContainer
## Pestañas de texto con subrayado de acento (sin cajas). Las desactivadas se
## ven tenues y no reciben foco. Emite «changed(id)» al elegir una.

signal changed(id: String)

var current: String = ""
var buttons: Array = []


func _init() -> void:
	add_theme_constant_override("separation", 6)


## tabs: [[texto, id, activa(bool)], …]
func setup(tabs: Array, current_id: String) -> void:
	current = current_id
	for t in tabs:
		var b := _Tab.new()
		b.label_text = String(t[0])
		b.id = String(t[1])
		b.enabled = t.size() < 3 or bool(t[2])
		b.active = b.id == current
		b.pressed.connect(func() -> void:
			if not b.enabled or b.id == current:
				return
			UKit.sfx("ok")
			current = b.id
			for o in buttons:
				o.active = o.id == current
				o.queue_redraw()
			changed.emit(b.id))
		add_child(b)
		buttons.append(b)
	# ← → van a la siguiente pestaña activa: con varias desactivadas en medio, el
	# foco automático saltaba al contenido
	var prev: _Tab = null
	for b: _Tab in buttons:
		if not b.enabled:
			continue
		b.focus_neighbor_right = NodePath(".")
		if prev != null:
			prev.focus_neighbor_right = prev.get_path_to(b)
			b.focus_neighbor_left = b.get_path_to(prev)
		prev = b


func button_for(id: String) -> Button:
	for b in buttons:
		if b.id == id:
			return b
	return null


class _Tab extends Button:
	var label_text: String = ""
	var id: String = ""
	var enabled: bool = true
	var active: bool = false
	var _hot: float = 0.0

	func _init() -> void:
		flat = true
		text = ""
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
		var w: float = UKit.font("caps").get_string_size(label_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		custom_minimum_size = Vector2(w + 28.0, 50)
		focus_entered.connect(func() -> void: UKit.sfx("move"))

	func _process(delta: float) -> void:
		_hot = UKit.approach(_hot, 1.0 if enabled and (is_hovered() or has_focus()) else 0.0, 16.0, delta)
		queue_redraw()

	func _draw() -> void:
		var s := UKit.style()
		var col: Color = s.text_faint
		if not enabled:
			col = UKit.with_alpha(s.text_faint, 0.22)
		elif active:
			col = s.text
		else:
			col = s.text_faint.lerp(s.text, _hot)
		if _hot > 0.01:
			draw_style_box(UKit.box(UKit.with_alpha(s.accent, 0.14 * _hot), 6), Rect2(Vector2.ZERO, size))
		UKit.draw_line_text(self, label_text.to_upper(), "caps", 16, 14, size.y * 0.5 - 2.0, col)
		if active:
			draw_rect(Rect2(14, size.y - 4, size.x - 28, 3), s.accent_bright)
		if has_focus():
			draw_style_box(UKit.theme().get_stylebox("focus", "Button"), Rect2(Vector2.ZERO, size))
