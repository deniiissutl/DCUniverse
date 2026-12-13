class_name UHero
extends HBoxContainer
## Panel de detalle «héroe»: rótulo, titular grande, etiquetas, texto y botón de
## acción, con arte opcional a la izquierda y una marca de agua (número de
## capítulo, inicial…) muy tenue a la derecha. Altura fija: al cambiar de
## elemento no salta el resto de la página. show_item() hace un fundido rápido.
##
## Claves de show_item(d): eyebrow, title, chips (Array[String]), body, locked,
## lock_text, cta_text, cta (Callable), show_cta (bool: botón visible aunque
## esté bloqueado), art (Control), watermark.

signal cta_pressed

## Ancho de la columna de texto (líneas cómodas de leer); 0 = todo el ancho.
var text_width: float = 820.0
var title_size: int = 64
var body_lines: int = 3

var cta: Button
var _art_slot: Control
var _col: VBoxContainer
var _eyebrow: Label
var _title: Label
var _chips: HBoxContainer
var _body: Label
var _actions: HBoxContainer
var _cta_cb: Callable
var _watermark: String = ""
var _wm_off: float = 0.0
var _tw: Tween


func _init() -> void:
	add_theme_constant_override("separation", 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var s := UKit.style()
	_art_slot = VBoxContainer.new()
	_art_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_slot.visible = false
	add_child(_art_slot)
	_col = VBoxContainer.new()
	_col.custom_minimum_size.x = text_width
	if text_width <= 0.0:
		_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.add_theme_constant_override("separation", 10)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)
	_eyebrow = UKit.label("", "caps", 17, s.accent_bright)
	_col.add_child(_eyebrow)
	_title = UKit.label("", "display", title_size, s.text)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.max_lines_visible = 2
	_col.add_child(_title)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 10)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(_chips)
	_body = UKit.label("", "body", 23, s.text_dim)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.max_lines_visible = body_lines
	_body.add_theme_constant_override("line_spacing", 6)
	_col.add_child(_body)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(gap)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 14)
	_col.add_child(_actions)
	cta = Button.new()
	cta.theme_type_variation = "PrimaryButton"
	cta.custom_minimum_size = Vector2(220, 58)
	cta.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cta.pressed.connect(func() -> void:
		if _cta_cb.is_valid():
			UKit.sfx("ok")
			cta_pressed.emit()
			_cta_cb.call())
	_actions.add_child(cta)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.visible = text_width > 0.0
	add_child(spacer)


func show_item(d: Dictionary, animate: bool = true) -> void:
	var s := UKit.style()
	_eyebrow.text = String(d.get("eyebrow", "")).to_upper()
	_eyebrow.visible = _eyebrow.text != ""
	_title.text = String(d.get("title", "")).to_upper()
	_fit_title()
	_body.text = String(d.get("body", ""))
	_body.visible = _body.text != ""
	for c in _chips.get_children():
		c.queue_free()
	var locked: bool = bool(d.get("locked", false))
	if locked:
		_chips.add_child(chip(String(d.get("lock_text", "Bloqueado")), true))
	for t in d.get("chips", []):
		_chips.add_child(chip(String(t)))
	_chips.visible = _chips.get_child_count() > 0
	_cta_cb = d.get("cta", Callable())
	cta.text = String(d.get("cta_text", "Jugar")).to_upper()
	cta.visible = bool(d.get("show_cta", _cta_cb.is_valid()))
	cta.disabled = locked or not _cta_cb.is_valid()
	cta.focus_mode = Control.FOCUS_NONE if cta.disabled else Control.FOCUS_ALL
	for c in _art_slot.get_children():
		_art_slot.remove_child(c)
		c.queue_free()
	var art: Control = d.get("art", null)
	_art_slot.visible = art != null
	if art != null:
		_art_slot.add_child(art)
	_watermark = String(d.get("watermark", ""))
	if animate:
		if _tw != null:
			_tw.kill()
		_col.modulate.a = 0.0
		_art_slot.modulate.a = 0.0
		_wm_off = 60.0
		_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tw.tween_property(_col, "modulate:a", 1.0, 0.2)
		_tw.tween_property(_art_slot, "modulate:a", 1.0, 0.26)
		_tw.tween_property(self, "_wm_off", 0.0, 0.45)
		_tw.tween_method(func(_v: float) -> void: queue_redraw(), 0.0, 1.0, 0.45)
	queue_redraw()
	_title.add_theme_color_override("font_color", s.text if not locked else s.text.darkened(0.25))


## Reduce el titular hasta que quepa en una línea (mínimo 60 % del tamaño):
## así la altura del héroe no cambia de un elemento a otro.
func _fit_title() -> void:
	var w: float = text_width if text_width > 0.0 else _col.size.x
	if w <= 0.0:
		w = size.x
	var f := UKit.font("display")
	var fs: int = title_size
	while fs > int(title_size * 0.6) and f.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 2
	_title.add_theme_font_size_override("font_size", fs)


## Etiqueta pequeña (rango, año, lugar…); warn = aviso de bloqueo con candado.
static func chip(t: String, warn: bool = false) -> Control:
	var s := UKit.style()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UKit.box(UKit.with_alpha(s.warn, 0.12) if warn else Color(1, 1, 1, 0.07), 4)
	sb.content_margin_left = 34 if warn else 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(UKit.label(t.to_upper(), "caps", 14, s.warn if warn else s.text_dim))
	if warn:
		p.draw.connect(func() -> void: UKit.draw_lock(p, Vector2(18, p.size.y * 0.5 + 1.0), 14.0, s.warn))
	return p


func _draw() -> void:
	if _watermark == "":
		return
	var s := UKit.style()
	var f := UKit.font("display")
	var fs: int = int(size.y * 0.95)
	var w: float = f.get_string_size(_watermark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x: float = size.x - w - 10.0 + _wm_off
	draw_string(f, Vector2(x, size.y * 0.5 + f.get_ascent(fs) * 0.36), _watermark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UKit.with_alpha(s.accent_bright, 0.06))
