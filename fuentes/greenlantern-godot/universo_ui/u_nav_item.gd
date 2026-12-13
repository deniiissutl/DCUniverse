class_name UNavItem
extends Button
## Elemento del menú lateral. Sin caja: en reposo es solo texto atenuado; al
## pasar por encima se ilumina; seleccionado (sección abierta) muestra la barra
## de acento, un velo que se disuelve hacia la derecha y el texto se desplaza.
## Las transiciones se animan (rápidas) y funcionan igual con ratón, teclado,
## mando y toque.

var index_text: String = ""
var label_text: String = ""
var icon_tex: Texture2D
var locked: bool = false
## Elemento secundario (Volver / Salir): más pequeño y con flecha.
var minor: bool = false
var selected: bool = false:
	set(v):
		selected = v
		set_process(true)

var _hot: float = 0.0
var _sel: float = 0.0


static func make(label_: String, index_: String = "", minor_: bool = false) -> UNavItem:
	var b := UNavItem.new()
	b.label_text = label_
	b.index_text = index_
	b.minor = minor_
	return b


func _init() -> void:
	flat = true
	text = ""
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _ready() -> void:
	custom_minimum_size.y = 52.0 if minor else 66.0
	tooltip_text = ""
	for s in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(func() -> void: set_process(true))
	focus_entered.connect(func() -> void: UKit.sfx("move"))


func _process(delta: float) -> void:
	var hot_t: float = 1.0 if (is_hovered() or has_focus()) else 0.0
	_hot = UKit.approach(_hot, hot_t, 16.0, delta)
	_sel = UKit.approach(_sel, 1.0 if selected else 0.0, 14.0, delta)
	queue_redraw()
	if absf(_hot - hot_t) < 0.004 and absf(_sel - (1.0 if selected else 0.0)) < 0.004:
		set_process(false)


func _draw() -> void:
	var s := UKit.style()
	var w: float = size.x
	var h: float = size.y
	var lit: float = maxf(_hot, _sel)
	# velo: tenue al pasar por encima, más intenso en la sección abierta
	var a: float = 0.07 * _hot + 0.16 * _sel
	if a > 0.003:
		UKit.draw_hgrad(self, Rect2(0, 0, w, h), UKit.with_alpha(s.accent, a), UKit.with_alpha(s.accent, 0.0))
	# barra de acento: crece desde el centro al seleccionar; un trazo fino al pasar
	var bh: float = h * (0.36 * _hot * (1.0 - _sel) + _sel)
	if bh > 0.5:
		draw_rect(Rect2(0, (h - bh) * 0.5, 2.0 + 2.0 * _sel, bh), UKit.with_alpha(s.accent_bright, 0.5 + 0.5 * lit))
	var x: float = 28.0 + 12.0 * _sel + 4.0 * _hot * (1.0 - _sel)
	var col: Color = s.text_dim.lerp(s.text, lit)
	if locked:
		col = UKit.with_alpha(col, col.a * 0.75)
	var cy: float = h * 0.5
	if minor:
		UKit.draw_chevron(self, Vector2(x + 6, cy), 18.0, -1, col, 2.0)
		x += 34.0
	elif icon_tex != null:
		draw_texture_rect(icon_tex, Rect2(x - 2, cy - 17, 34, 34), false, s.accent_bright.lerp(Color.WHITE, lit) if lit > 0.0 else col)
		x += 54.0
	elif index_text != "":
		UKit.draw_line_text(self, index_text, "caps", 15, x, cy, s.accent_bright if lit > 0.5 else s.text_faint)
		x += 46.0
	var tw: float = UKit.draw_line_text(self, label_text.to_upper(), "caps", 19 if minor else 25, x, cy, col)
	if locked:
		UKit.draw_lock(self, Vector2(x + tw + 22.0, cy + 1.0), 18.0, UKit.with_alpha(s.warn, 0.55 + 0.3 * lit))
