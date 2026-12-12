class_name UI
extends RefCounted
## Estilo de interfaz «Anillo de Oa»: paneles oscuros verdes, bordes
## luminosos y botones que funcionan con ratón, teclado, mando y toque.

const GREEN := Color(0.35, 1.0, 0.55)
const PANEL := Color(0.01, 0.07, 0.04, 0.88)
const TEXT := Color(0.9, 1.0, 0.93)
const DIM := Color(0.55, 0.75, 0.62)

static var _theme: Theme = null


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var bold: Font = load("res://fonts/Inter-Bold.otf")
	t.default_font = bold
	t.default_font_size = 30
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.02, 0.1, 0.06, 0.75)
	normal.border_color = Color(0.35, 1.0, 0.55, 0.35)
	normal.set_border_width_all(2)
	normal.border_width_left = 5
	normal.set_content_margin_all(14)
	normal.content_margin_left = 26
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.08, 0.38, 0.2, 0.9)
	hover.border_color = GREEN
	hover.shadow_color = Color(0.3, 1.0, 0.5, 0.35)
	hover.shadow_size = 14
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.15, 0.6, 0.3, 0.95)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.02, 0.05, 0.04, 0.6)
	disabled.border_color = Color(0.3, 0.45, 0.35, 0.3)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("focus", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.6, 0.5))
	t.set_constant("h_separation", "Button", 14)
	var pnl := StyleBoxFlat.new()
	pnl.bg_color = PANEL
	pnl.border_color = Color(0.35, 1.0, 0.55, 0.45)
	pnl.set_border_width_all(2)
	pnl.set_content_margin_all(30)
	t.set_stylebox("panel", "PanelContainer", pnl)
	t.set_color("font_color", "Label", TEXT)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(0.1, 0.25, 0.15)
	slider.set_content_margin_all(5)
	t.set_stylebox("slider", "HSlider", slider)
	var grab := StyleBoxFlat.new()
	grab.bg_color = GREEN
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	_theme = t
	return t


static func button(text: String, cb: Callable, size: int = 30) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, size + 34)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void:
		Sfx.play("ui_ok", -6.0, 0.0)
		cb.call())
	b.focus_entered.connect(func() -> void: Sfx.play("ui_move", -12.0, 0.0))
	return b


static func label(text: String, size: int = 26, col: Color = TEXT, mono: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if mono:
		l.add_theme_font_override("font", load("res://fonts/JetBrainsMono.ttf"))
	# solo los párrafos largos se ajustan (en filas, una etiqueta con ajuste
	# se encogería a una letra por línea)
	if text.length() > 70:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 300
	return l


# ---------------------------------------------------------------- menú principal
# Estados del menú lateral y de las tarjetas: normal, encima/foco, seleccionado
# (sección abierta) y desactivado. Mismo lenguaje que el menú de Batman: barra
# luminosa a la izquierda que crece al pasar por encima.

static func bold() -> Font:
	return load("res://fonts/Inter-Bold.otf")


static func regular() -> Font:
	return load("res://fonts/Inter-Regular.otf")


## PNG opcional colocado a mano (logo, anillo, iconos): null si no existe, y
## quien lo pide dibuja su versión de respaldo.
static func optional_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func _box(bg: Color, border: Color, left: int, shadow: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.border_width_left = left
	s.set_content_margin_all(12)
	s.content_margin_left = 90
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_right = 6
	if shadow > 0.0:
		s.shadow_color = Color(0.3, 1.0, 0.5, shadow)
		s.shadow_size = 16
	return s


## "normal", "hover", "selected", "pressed", "disabled".
static func menu_style(state: String) -> StyleBoxFlat:
	match state:
		"hover":
			return _box(Color(0.07, 0.34, 0.18, 0.92), GREEN, 10, 0.32)
		"selected":
			return _box(Color(0.04, 0.2, 0.11, 0.9), Color(0.35, 1.0, 0.55, 0.7), 10)
		"pressed":
			return _box(Color(0.15, 0.55, 0.3, 0.95), GREEN, 10, 0.4)
		"disabled":
			return _box(Color(0.02, 0.04, 0.03, 0.5), Color(0.3, 0.42, 0.34, 0.25), 3)
	return _box(Color(0.01, 0.06, 0.035, 0.62), Color(0.35, 1.0, 0.55, 0.22), 4)


static func style_menu_button(b: Button, selected: bool = false, ghost: bool = false) -> void:
	var n: StyleBoxFlat = menu_style("selected" if selected else "normal")
	if ghost and not selected:
		n = n.duplicate() as StyleBoxFlat
		n.bg_color = Color(0.0, 0.0, 0.0, 0.25)
		n.border_width_left = 2
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", menu_style("hover"))
	b.add_theme_stylebox_override("focus", menu_style("hover"))
	b.add_theme_stylebox_override("pressed", menu_style("pressed"))
	b.add_theme_stylebox_override("disabled", menu_style("disabled"))
	b.add_theme_color_override("font_color", Color(0.86, 1.0, 0.9) if not selected else Color.WHITE)


## Candado sencillo para los elementos bloqueados.
static func draw_lock(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.32, PI, TAU, 12, col, maxf(2.0, s * 0.1), true)
	ci.draw_rect(Rect2(c + Vector2(-s * 0.45, -s * 0.1), Vector2(s * 0.9, s * 0.62)), col)
	ci.draw_circle(c + Vector2(0, s * 0.18), s * 0.08, Color(0, 0, 0, 0.6))


## Tarjeta pulsable: título, etiqueta a la derecha (rango, «PRÓXIMAMENTE»...)
## y descripción. Es un PanelContainer (se ajusta a su texto) que se enfoca y
## se pulsa con ratón, toque, teclado o mando. Desactivada: apagada y con candado.
static func card(title: String, desc: String, cb: Callable, tag: String = "", enabled: bool = true) -> Control:
	var p := PanelContainer.new()
	p.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	var n := _box(Color(0.02, 0.1, 0.06, 0.7), Color(0.35, 1.0, 0.55, 0.3), 4)
	var h := _box(Color(0.06, 0.28, 0.15, 0.92), GREEN, 8, 0.25)
	var d := _box(Color(0.02, 0.05, 0.04, 0.55), Color(0.3, 0.42, 0.34, 0.22), 2)
	for sb in [n, h, d]:
		sb.content_margin_left = 26
		sb.content_margin_right = 26 if enabled else 64
		sb.content_margin_top = 14
		sb.content_margin_bottom = 16
	var paint := func(hot: bool) -> void:
		p.add_theme_stylebox_override("panel", d if not enabled else (h if hot else n))
	paint.call(false)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var tl := Label.new()
	tl.text = title
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_override("font", bold())
	tl.add_theme_font_size_override("font_size", 27)
	tl.add_theme_color_override("font_color", TEXT if enabled else Color(0.5, 0.62, 0.55))
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tl)
	if tag != "":
		var tg := Label.new()
		tg.text = tag
		tg.add_theme_font_override("font", bold())
		tg.add_theme_font_size_override("font_size", 18)
		tg.add_theme_color_override("font_color", GREEN if enabled else Color(1.0, 0.78, 0.4, 0.8))
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tg)
	if desc != "":
		var dl := Label.new()
		dl.text = desc
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size.x = 200
		dl.add_theme_font_override("font", regular())
		dl.add_theme_font_size_override("font_size", 20)
		dl.add_theme_color_override("font_color", DIM if enabled else Color(0.42, 0.52, 0.46))
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(dl)
	if not enabled:
		p.draw.connect(func() -> void: draw_lock(p, Vector2(p.size.x - 32.0, p.size.y * 0.5 + 2.0), 20.0, Color(1.0, 0.78, 0.4, 0.55)))
		return p
	p.mouse_entered.connect(func() -> void: paint.call(true))
	p.mouse_exited.connect(func() -> void: paint.call(p.has_focus()))
	p.focus_entered.connect(func() -> void:
		paint.call(true)
		Sfx.play("ui_move", -12.0, 0.0))
	p.focus_exited.connect(func() -> void: paint.call(false))
	p.gui_input.connect(func(e: InputEvent) -> void:
		var hit: bool = e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if hit or e.is_action_pressed("ui_accept"):
			p.accept_event()
			Sfx.play("ui_ok", -6.0, 0.0)
			cb.call())
	return p
