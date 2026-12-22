class_name UI
extends RefCounted
## Estilo de interfaz «Anillo de Oa» de las pantallas de partida (pausa,
## resultados): paneles oscuros verdes, bordes luminosos y botones que
## funcionan con ratón, teclado, mando y toque.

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


## Velo oscuro de borde difuso tras un rótulo a pantalla completa: se lee sobre cualquier
## decorado. `alto` en píxeles, centrado en `cy` respecto al centro de la pantalla.
static func velo(alto: float = 460.0, cy: float = 0.0, fuerza: float = 0.62) -> TextureRect:
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	gr.colors = PackedColorArray([Color(0, 0.02, 0.015, 0.0), Color(0, 0.02, 0.015, fuerza), Color(0, 0.02, 0.015, fuerza), Color(0, 0.02, 0.015, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.width = 4
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.anchor_left = 0.0
	t.anchor_right = 1.0
	t.anchor_top = 0.5
	t.anchor_bottom = 0.5
	t.offset_top = cy - alto * 0.5
	t.offset_bottom = cy + alto * 0.5
	return t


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


# El menú principal usa el kit res://universo_ui (UKit y componentes U*).
