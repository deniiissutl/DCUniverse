class_name UIKit
extends RefCounted
## Tipografías y tema de la interfaz Dark-OS (paneles oscuros, bordes metálicos,
## indicadores dorados). Títulos: Cinzel (si está instalada); texto: Inter;
## datos técnicos: JetBrains Mono (con alternativas del sistema).

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const NIGHT := Color("#070B12")
const ABYSS := Color("#020305")
const RED := Color("#DC2626")

static var _title: Font
static var _body: Font
static var _bold: Font
static var _mono: Font
static var _theme: Theme


static func title_font() -> Font:
	if _title == null:
		_title = _variable("res://fonts/Cinzel.ttf", 600)
		if _title == null:
			var f := SystemFont.new()
			f.font_names = PackedStringArray(["Cinzel", "Cinzel Decorative", "Trajan Pro", "Cormorant Garamond", "Georgia", "Times New Roman", "DejaVu Serif"])
			f.font_weight = 600
			_title = f
	return _title


## Fuente variable incluida en el proyecto (necesaria en la versión web, donde
## no hay fuentes del sistema), con el peso indicado en el eje «wght».
static func _variable(path: String, weight: int) -> Font:
	if not ResourceLoader.exists(path):
		return null
	var base: Resource = load(path)
	if not base is FontFile:
		return null
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return v


static func body_font() -> Font:
	if _body == null:
		_body = _load_or_system("res://fonts/Inter-Regular.otf", ["Inter", "Segoe UI", "Arial"])
	return _body


static func bold_font() -> Font:
	if _bold == null:
		_bold = _load_or_system("res://fonts/Inter-Bold.otf", ["Inter", "Segoe UI", "Arial"])
	return _bold


static func mono_font() -> Font:
	if _mono == null:
		_mono = _variable("res://fonts/JetBrainsMono.ttf", 400)
		if _mono == null:
			var f := SystemFont.new()
			f.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Courier New", "DejaVu Sans Mono"])
			_mono = f
	return _mono


static func _load_or_system(path: String, names: Array) -> Font:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Font:
			return res
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	return f


static func panel_style(border: Color = Color(0.56, 0.7, 0.77, 0.35), bg_alpha: float = 0.86) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(NIGHT.r, NIGHT.g, NIGHT.b, bg_alpha)
	s.border_color = border
	s.set_border_width_all(1)
	s.border_width_left = 3
	s.set_content_margin_all(18.0)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 8
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 22
	var normal := StyleBoxFlat.new()
	# Dark-OS: filas limpias con filete inferior de acero; la seleccionada lleva
	# barra dorada a la izquierda y un velo dorado tenue
	normal.bg_color = Color(0.027, 0.043, 0.07, 0.62)
	normal.border_color = Color(0.56, 0.7, 0.77, 0.14)
	normal.set_border_width_all(0)
	normal.border_width_bottom = 1
	normal.set_content_margin_all(12.0)
	normal.content_margin_left = 22.0
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.2, 0.16, 0.07, 0.55)
	hover.border_color = GOLD
	hover.border_width_bottom = 0
	hover.border_width_left = 3
	var pressed: StyleBoxFlat = hover.duplicate()
	pressed.bg_color = Color(0.12, 0.1, 0.05, 0.95)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color(0.02, 0.02, 0.03, 0.5)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("focus", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_color("font_color", "Button", Color(0.82, 0.86, 0.9))
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.42, 0.45))
	t.set_font("font", "Button", bold_font())
	t.set_font_size("font_size", "Button", 22)
	t.set_constant("h_separation", "Button", 10)
	t.set_color("font_color", "Label", Color(0.84, 0.87, 0.9))
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	var grab := StyleBoxFlat.new()
	grab.bg_color = GOLD
	grab.set_corner_radius_all(2)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(0.2, 0.24, 0.3)
	slider.content_margin_top = 3.0
	slider.content_margin_bottom = 3.0
	t.set_stylebox("slider", "HSlider", slider)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	t.set_stylebox("panel", "ScrollContainer", sb)
	_theme = t
	return t


static var _logo_tex: Texture2D


static func logo_texture() -> Texture2D:
	if _logo_tex == null and ResourceLoader.exists("res://assets/batman_logo.png"):
		_logo_tex = load("res://assets/batman_logo.png")
	return _logo_tex


## Emblema oficial (res://assets/batman_logo.png, blanco con alfa) teñido con
## «color»; mantiene la proporción 2:1 sea cual sea el tamaño del contenedor.
static func logo(size: Vector2, color: Color = Color("#C9A24B")) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/batman_logo.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.size = size
	r.self_modulate = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Emblema de la pantalla de título: recortado a su silueta, algo más ancho y
## bajo que el original (estirado a «size») y con degradado y bisel dorados.
static func emblem(size: Vector2) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/batman_logo.png")
	at.region = Rect2(64, 22, 896, 468)
	var r := TextureRect.new()
	r.texture = at
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = size
	r.size = size
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/shaders/emblem.gdshader")
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Marco dorado envejecido (#C9A24B) para retratos e iconos.
static func gold_frame(size: Vector2, width: int = 2) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#020305")
	s.border_color = Color("#C9A24B")
	s.set_border_width_all(width)
	s.set_content_margin_all(width + 2)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 6
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Icono de Batman: retrato PNG de alta resolución (512 px) dentro de un marco
## dorado, con la proporción exacta (KEEP_ASPECT_CENTERED).
static func batman_icon(size: Vector2) -> PanelContainer:
	var frame: PanelContainer = gold_frame(size, 2 if size.x < 120 else 3)
	var r := TextureRect.new()
	r.texture = load("res://assets/sprites/portraits/batman_base.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(r)
	return frame


## Retrato animado de novela gráfica (CinePortrait) enmarcado en dorado.
static func portrait_frame(who: String, size: Vector2, expression: String = "neutral") -> PanelContainer:
	var frame: PanelContainer = gold_frame(size)
	var p := CinePortrait.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.setup(who, expression, false, Color("#C9A24B"))
	frame.add_child(p)
	return frame


static func label(text: String, size: int = 22, color: Color = Color(0.84, 0.87, 0.9), font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l
