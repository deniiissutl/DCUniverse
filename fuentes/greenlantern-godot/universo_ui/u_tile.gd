class_name UTile
extends Button
## Tarjeta seleccionable para cuadrículas (variant "tile": número grande y
## título) y listas (variant "row": arte opcional a la izquierda, título y
## subtítulo). Emite «previewed» al pasar por encima o recibir el foco, para que
## un UHero muestre su detalle; «pressed» funciona con ratón, toque, teclado y
## mando. Bloqueada: atenuada, con candado, pero se puede previsualizar.

signal previewed

var variant: String = "tile"
var number: String = ""
var title: String = ""
var caption: String = ""
## Etiqueta corta arriba a la derecha (rango, «NUEVO»…).
var tag: String = ""
var locked: bool = false
## Control de arte para variant "row" (p. ej. un retrato); se coloca solo.
var art: Control
var selected: bool = false:
	set(v):
		selected = v
		set_process(true)

var _hot: float = 0.0
var _sel: float = 0.0
var _p_title: TextParagraph
var _p_caption: TextParagraph


static func make(title_: String, number_: String = "", variant_: String = "tile") -> UTile:
	var t := UTile.new()
	t.title = title_
	t.number = number_
	t.variant = variant_
	return t


func _init() -> void:
	flat = true
	text = ""
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _ready() -> void:
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size.y = 84.0 if variant == "row" else 118.0
	if art != null:
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
	for s in [mouse_exited, focus_exited]:
		s.connect(func() -> void: set_process(true))
	mouse_entered.connect(func() -> void:
		set_process(true)
		previewed.emit())
	focus_entered.connect(func() -> void:
		set_process(true)
		UKit.sfx("move")
		previewed.emit())
	resized.connect(_relayout)
	_relayout()


func _relayout() -> void:
	pivot_offset = size * 0.5
	var w: float = size.x
	if variant == "row":
		var ax: float = 0.0
		if art != null:
			var side: float = size.y - 20.0
			art.position = Vector2(16, 10)
			art.size = Vector2(side, side)
			ax = side + 16.0
		_p_title = UKit.paragraph(title, "heading", 21, w - ax - 70.0, 1)
		_p_caption = UKit.paragraph(caption, "body", 16, w - ax - 70.0, 1) if caption != "" else null
	else:
		_p_title = UKit.paragraph(title, "heading", 19, w - 36.0, 2)
		_p_caption = null
	queue_redraw()


func _process(delta: float) -> void:
	var hot_t: float = 1.0 if (is_hovered() or has_focus()) else 0.0
	_hot = UKit.approach(_hot, hot_t, 16.0, delta)
	_sel = UKit.approach(_sel, 1.0 if selected else 0.0, 14.0, delta)
	if variant == "tile":
		scale = Vector2.ONE * (1.0 + 0.025 * _hot)
	queue_redraw()
	if absf(_hot - hot_t) < 0.004 and absf(_sel - (1.0 if selected else 0.0)) < 0.004:
		set_process(false)


func _draw() -> void:
	if _p_title == null:
		return
	if variant == "row":
		_draw_row()
	else:
		_draw_tile()


func _draw_tile() -> void:
	var s := UKit.style()
	var w: float = size.x
	var h: float = size.y
	var glass := UKit.with_alpha(s.ink.lerp(Color.WHITE, 0.05 if locked else 0.09), 0.78)
	var bg := UKit.box(glass.lerp(UKit.with_alpha(s.ink.lerp(s.accent, 0.34), 0.92), _hot), 10)
	if _hot > 0.01:
		bg.border_color = UKit.with_alpha(s.accent_bright, 0.75 * _hot)
		bg.set_border_width_all(2)
		bg.shadow_color = UKit.with_alpha(s.accent, 0.32 * _hot)
		bg.shadow_size = int(22.0 * _hot)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	# seleccionada (la que muestra el panel): línea de acento inferior
	if _sel > 0.01:
		var lw: float = (w - 36.0) * _sel
		draw_rect(Rect2(18, h - 5, lw, 3), UKit.with_alpha(s.accent_bright, 0.9))
	var lit: float = maxf(_hot, _sel)
	if number != "":
		var nc: Color = s.text_faint.lerp(s.accent_bright, lit)
		if locked:
			nc = UKit.with_alpha(nc, nc.a * 0.6)
		draw_string(UKit.font("display"), Vector2(18, 48), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, nc)
	if locked:
		UKit.draw_lock(self, Vector2(w - 28, 30), 18.0, UKit.with_alpha(s.warn, 0.45 + 0.35 * lit))
	elif tag != "":
		var f := UKit.font("caps")
		var tw: float = f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_style_box(UKit.box(UKit.with_alpha(s.accent, 0.22), 4), Rect2(w - 26 - tw, 16, tw + 14, 24))
		draw_string(f, Vector2(w - 19 - tw, 34), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, s.accent_bright)
	var tc: Color = (s.text_dim if locked else s.text.lerp(Color.WHITE, lit))
	if locked:
		tc = UKit.with_alpha(tc, 0.55 + 0.3 * lit)
	var ph: float = _p_title.get_size().y
	_p_title.draw(get_canvas_item(), Vector2(18, h - 16 - ph), tc)


func _draw_row() -> void:
	var s := UKit.style()
	var w: float = size.x
	var h: float = size.y
	var a: float = 0.06 * _hot + 0.12 * _sel
	if a > 0.003:
		UKit.draw_hgrad(self, Rect2(0, 0, w, h), UKit.with_alpha(s.accent, a + 0.04 * _hot), UKit.with_alpha(s.accent, a * 0.15))
	if _sel > 0.01:
		var bh: float = h * _sel
		draw_rect(Rect2(0, (h - bh) * 0.5, 3, bh), s.accent_bright)
	var x: float = 22.0 + (art.size.x + 16.0 if art != null else 0.0)
	var lit: float = maxf(_hot, _sel)
	var tc: Color = s.text_dim.lerp(s.text, lit)
	if locked:
		tc = UKit.with_alpha(tc, tc.a * 0.7)
	var th: float = _p_title.get_size().y
	var ch: float = _p_caption.get_size().y + 2.0 if _p_caption != null else 0.0
	var y0: float = (h - th - ch) * 0.5
	_p_title.draw(get_canvas_item(), Vector2(x, y0), tc)
	if _p_caption != null:
		_p_caption.draw(get_canvas_item(), Vector2(x, y0 + th + 2.0), s.text_faint)
	if locked:
		UKit.draw_lock(self, Vector2(w - 30, h * 0.5 + 1.0), 17.0, UKit.with_alpha(s.warn, 0.4 + 0.3 * lit))
