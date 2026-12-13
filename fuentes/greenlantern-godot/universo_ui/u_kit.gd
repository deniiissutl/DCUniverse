class_name UKit
extends RefCounted
## Núcleo del kit de interfaz del universo (UNIVERSE): estilo activo (UStyle),
## tipografías por rol, Theme generado a partir del estilo y utilidades de
## dibujo compartidas por los componentes U*. No depende de ningún juego.
##
## Roles de tipografía: "display" (titulares), "heading" (negrita), "body"
## (texto), "caps" (rótulos en mayúsculas con espaciado) y "mono".

const DEFAULT_STYLE := "res://ui/estilo.tres"
const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 9: "LB", 10: "RB",
	11: "↑", 12: "↓", 13: "←", 14: "→"}
const KEY_NAMES := {"Escape": "Esc", "Enter": "Enter", "Space": "Espacio", "Left": "←", "Right": "→",
	"Up": "↑", "Down": "↓", "Tab": "Tab", "Backspace": "Retroceso"}

static var _style: UStyle
static var _theme: Theme
static var _fonts: Dictionary = {}


## Activa un estilo (normalmente al arrancar). Sin llamada se carga DEFAULT_STYLE.
static func use(s: UStyle) -> void:
	_style = s
	_theme = null
	_fonts.clear()


## Suelta las cachés (Theme, fuentes, estilo); se regeneran al pedirlas.
static func release() -> void:
	_style = null
	_theme = null
	_fonts.clear()


static func style() -> UStyle:
	if _style == null:
		_style = load(DEFAULT_STYLE) as UStyle if ResourceLoader.exists(DEFAULT_STYLE) else UStyle.new()
	return _style


# ---------------------------------------------------------------- tipografía

static func font(role: String) -> Font:
	if _fonts.has(role):
		return _fonts[role]
	var s := style()
	var bold: Font = _file(s.font_bold)
	if bold == null:
		bold = ThemeDB.fallback_font
	var f: Font
	match role:
		"display":
			f = _file(s.font_display)
			if f == null:
				f = _tracked(bold, s.display_tracking)
		"caps":
			f = _tracked(bold, s.caps_tracking)
		"heading":
			f = bold
		"mono":
			f = _file(s.font_mono)
			if f == null:
				f = font("body")
		_:
			f = _file(s.font_body)
			if f == null:
				f = bold
	_fonts[role] = f
	return f


static func _file(path: String) -> Font:
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Font
	return null


static func _tracked(base: Font, px: int) -> Font:
	var v := FontVariation.new()
	v.base_font = base
	v.spacing_glyph = px
	return v


## Label con rol de tipografía, tamaño y color (por defecto, el texto del estilo).
static func label(text: String, role: String = "body", size: int = 24, col: Variant = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(role))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", style().text if col == null else col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Párrafo listo para dibujar en _draw (ajuste de línea y «…» al pasarse).
static func paragraph(text: String, role: String, size: int, width: float, max_lines: int = 1) -> TextParagraph:
	var p := TextParagraph.new()
	p.add_string(text, font(role), size)
	p.width = maxf(1.0, width)
	p.max_lines_visible = max_lines
	p.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_EDGE_SPACES
	return p


## Línea de texto centrada verticalmente en y (dibujada desde la línea base).
static func draw_line_text(ci: CanvasItem, text: String, role: String, size: int, x: float, cy: float, col: Color) -> float:
	var f := font(role)
	var base: float = cy + (f.get_ascent(size) - f.get_descent(size)) * 0.5
	ci.draw_string(f, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


# ---------------------------------------------------------------- Theme

## Theme del kit: sin cajas por defecto (Panel y ScrollContainer vacíos),
## botones discretos, botón principal con relleno de acento («PrimaryButton»)
## y un anillo de foco luminoso común a todos los controles.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var s := style()
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 24
	t.set_color("font_color", "Label", s.text)
	var empty := StyleBoxEmpty.new()
	t.set_stylebox("panel", "PanelContainer", empty)
	t.set_stylebox("panel", "Panel", empty)
	t.set_stylebox("panel", "ScrollContainer", empty)
	t.set_stylebox("focus", "ScrollContainer", empty)
	# anillo de foco (teclado y mando)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = s.accent_bright
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(8)
	ring.set_expand_margin_all(4)
	# botón secundario: velo claro que se tiñe de acento al pasar por encima
	var n := box(Color(1, 1, 1, 0.06), 6)
	n.content_margin_left = 26
	n.content_margin_right = 26
	n.content_margin_top = 12
	n.content_margin_bottom = 12
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = with_alpha(s.accent, 0.24)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = with_alpha(s.accent, 0.4)
	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(1, 1, 1, 0.03)
	for pair in [["normal", n], ["hover", h], ["pressed", p], ["disabled", d], ["focus", ring], ["hover_pressed", p]]:
		t.set_stylebox(pair[0], "Button", pair[1])
	t.set_font("font", "Button", font("caps"))
	t.set_font_size("font_size", "Button", 20)
	t.set_color("font_color", "Button", s.text)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", s.text_faint)
	# botón principal (llamada a la acción)
	t.add_type("PrimaryButton")
	t.set_type_variation("PrimaryButton", "Button")
	var pn := n.duplicate() as StyleBoxFlat
	pn.bg_color = s.accent
	pn.content_margin_left = 34
	pn.content_margin_right = 34
	var ph := pn.duplicate() as StyleBoxFlat
	ph.bg_color = s.accent_bright
	ph.shadow_color = with_alpha(s.accent, 0.45)
	ph.shadow_size = 18
	var pp := pn.duplicate() as StyleBoxFlat
	pp.bg_color = s.accent.darkened(0.2)
	var pd := pn.duplicate() as StyleBoxFlat
	pd.bg_color = Color(1, 1, 1, 0.07)
	for pair in [["normal", pn], ["hover", ph], ["pressed", pp], ["hover_pressed", pp], ["disabled", pd]]:
		t.set_stylebox(pair[0], "PrimaryButton", pair[1])
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, "PrimaryButton", s.ink)
	t.set_color("font_disabled_color", "PrimaryButton", s.text_faint)
	# barras de desplazamiento finas y sin carril
	for sb_type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(1, 1, 1, 0.02)
		track.set_corner_radius_all(3)
		track.set_content_margin_all(3)
		var grab := track.duplicate() as StyleBoxFlat
		grab.bg_color = with_alpha(s.accent, 0.3)
		var grab_h := track.duplicate() as StyleBoxFlat
		grab_h.bg_color = s.accent_bright
		t.set_stylebox("scroll", sb_type, track)
		t.set_stylebox("grabber", sb_type, grab)
		t.set_stylebox("grabber_highlight", sb_type, grab_h)
		t.set_stylebox("grabber_pressed", sb_type, grab_h)
	_theme = t
	return t


static func box(bg: Color, radius: int = 8) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.set_corner_radius_all(radius)
	b.anti_aliasing = true
	return b


# ---------------------------------------------------------------- sonido

## kind: "move", "ok" o "back". Usa el autoload que indique el estilo.
static func sfx(kind: String) -> void:
	var s := style()
	if s.sfx_node == "":
		return
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null:
		return
	var node: Node = loop.root.get_node_or_null(s.sfx_node)
	var snd: String = {"move": s.sfx_move, "ok": s.sfx_ok, "back": s.sfx_back}.get(kind, "")
	if node != null and snd != "" and node.has_method("play"):
		node.play(snd, -12.0 if kind == "move" else -6.0, 0.0)


# ---------------------------------------------------------------- entrada

## Nombre corto de la tecla o botón de una acción (para las pistas de control).
static func glyph(action: String, pad: bool) -> String:
	if not InputMap.has_action(action):
		return "?"
	for ev in InputMap.action_get_events(action):
		if pad and ev is InputEventJoypadButton:
			return String(PAD_NAMES.get(int((ev as InputEventJoypadButton).button_index), "?"))
		if not pad and ev is InputEventKey:
			var k := ev as InputEventKey
			var code: int = k.keycode if k.keycode != KEY_NONE else k.physical_keycode
			var txt: String = OS.get_keycode_string(code)
			return String(KEY_NAMES.get(txt, txt))
	return "?"


# ---------------------------------------------------------------- dibujo

static func with_alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


## Degradado horizontal (c0 a la izquierda, c1 a la derecha).
static func draw_hgrad(ci: CanvasItem, r: Rect2, c0: Color, c1: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([c0, c1, c1, c0]))


## Degradado vertical (c0 arriba, c1 abajo).
static func draw_vgrad(ci: CanvasItem, r: Rect2, c0: Color, c1: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([c0, c0, c1, c1]))


## Candado sencillo (elementos bloqueados).
static func draw_lock(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_arc(c + Vector2(0, -s * 0.12), s * 0.3, PI, TAU, 14, col, maxf(1.5, s * 0.11), true)
	var body := box(col, int(s * 0.12))
	ci.draw_style_box(body, Rect2(c + Vector2(-s * 0.42, -s * 0.12), Vector2(s * 0.84, s * 0.6)))


## Chevron (‹ o ›) de grosor fino.
static func draw_chevron(ci: CanvasItem, c: Vector2, s: float, dir: int, col: Color, width: float = 2.0) -> void:
	var d := float(dir)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.3 * d, -s * 0.5), c + Vector2(s * 0.3 * d, 0), c + Vector2(-s * 0.3 * d, s * 0.5)]), col, width, true)


## Aproximación exponencial independiente del framerate (animaciones de estado).
static func approach(v: float, target: float, rate: float, delta: float) -> float:
	return lerpf(v, target, 1.0 - exp(-rate * delta))
