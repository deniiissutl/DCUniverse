class_name ChapterSelector
extends VBoxContainer
## Selector de capítulos compartido por la pantalla de título y el menú de pausa.
##
## - Un único botón por capítulo, que lo empieza desde el principio.
## - Libertad de acceso: todos los capítulos con escena jugable están abiertos
##   desde el principio (Completado o Disponible); los capítulos futuros,
##   aún en desarrollo, aparecen con candado y no se pueden empezar.

signal chapter_chosen(chapter: int)
signal mission_chosen(id: String, resume: bool)

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const MUTED := Color(0.45, 0.49, 0.55)

## Lista desplazable de esta altura (px) y alto de cada capítulo.
var list_height: float = 640.0
var row_height: float = 66.0
## Incluye la sección de misiones sueltas (solo en la pantalla de título).
var show_missions: bool = false

var _list: VBoxContainer
var _desc: Label
var _missions: VBoxContainer
var _current_button: Button
## Sinopsis del elemento con el foco: es la que vuelve al quitar el ratón.
var _focus_info: String = ""


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	# cabecera: solo el título y la leyenda (sin retrato)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	add_child(hv)
	hv.add_child(UIKit.label("CAPÍTULOS", 28, GOLD, UIKit.title_font()))
	# leyenda con los mismos iconos dibujados (sin depender de glifos de la fuente web)
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 6)
	hv.add_child(legend)
	for st in [["completado", "COMPLETADO"], ["disponible", "DISPONIBLE"], ["bloqueado", "EN DESARROLLO"]]:
		var ic := StatusIcon.new()
		ic.status = st[0]
		legend.add_child(ic)
		legend.add_child(UIKit.label(String(st[1]) + "   ", 14, STEEL, UIKit.mono_font()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, list_height)
	scroll.follow_focus = true
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	# sinopsis del capítulo resaltado, en su propia tarjeta
	var card := PanelContainer.new()
	var cs: StyleBoxFlat = UIKit.panel_style(Color(0.56, 0.7, 0.77, 0.22), 0.55)
	cs.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", cs)
	add_child(card)
	_desc = UIKit.label("", 16, Color(0.76, 0.8, 0.85))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(1, 46)
	card.add_child(_desc)
	# misiones secundarias: separador dorado y tarjeta aparte
	if show_missions:
		var sep := ColorRect.new()
		sep.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
		sep.custom_minimum_size = Vector2(0, 1)
		add_child(sep)
		var mcard := PanelContainer.new()
		var ms: StyleBoxFlat = UIKit.panel_style(Color(GOLD.r, GOLD.g, GOLD.b, 0.28), 0.45)
		ms.set_content_margin_all(12)
		mcard.add_theme_stylebox_override("panel", ms)
		add_child(mcard)
		_missions = VBoxContainer.new()
		_missions.add_theme_constant_override("separation", 4)
		mcard.add_child(_missions)
	CampaignManager.progress_changed.connect(rebuild)
	rebuild()


## Da el foco al capítulo en curso (o al primero disponible).
func focus_first() -> void:
	if _current_button != null and is_instance_valid(_current_button):
		_current_button.call_deferred("grab_focus")
		return
	for n in _list.find_children("*", "Button", true, false):
		var b: Button = n
		if not b.disabled:
			b.call_deferred("grab_focus")
			return


func rebuild() -> void:
	if _list == null:
		return
	_current_button = null
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for c in CampaignManager.CHAPTERS:
		_chapter_button(c)
	if _missions != null:
		for c in _missions.get_children():
			_missions.remove_child(c)
			c.queue_free()
		_missions.add_child(UIKit.label("MISIONES SECUNDARIAS", 20, GOLD, UIKit.title_font()))
		var m: Dictionary = CampaignManager.MISSIONS["east_end"]
		var info: String = String(m["era"]) + " · " + String(m["desc"])
		_mission_button(String(m["title"]) + " · nueva", info, func() -> void: mission_chosen.emit("east_end", false))
		if GameState.has_save():
			_mission_button(String(m["title"]) + " · continuar", info, func() -> void: mission_chosen.emit("east_end", true))


## Enlaza un botón con la sinopsis: el ratón encima le da el foco (resaltado
## y sinopsis siempre coinciden); al salir, vuelve la del elemento con foco.
func _link_desc(b: Button, info: String) -> void:
	b.focus_entered.connect(func() -> void:
		AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		_focus_info = info
		_desc.text = info)
	b.mouse_entered.connect(func() -> void:
		if b.focus_mode != Control.FOCUS_NONE and not b.disabled:
			if not b.has_focus():
				b.grab_focus()
		else:
			_desc.text = info)
	b.mouse_exited.connect(func() -> void:
		if not b.has_focus():
			_desc.text = _focus_info)


## Un capítulo = un botón: icono de estado, título completo y, debajo, época y estado.
func _chapter_button(c: Dictionary) -> void:
	var n: int = int(c["n"])
	var status: String = CampaignManager.chapter_status(n)
	var locked: bool = status == "bloqueado"
	var here: bool = not locked and n == CampaignManager.current_chapter and not CampaignManager.is_completed(n)
	var col: Color = {"completado": STEEL, "disponible": GOLD, "bloqueado": MUTED}[status]
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, row_height)
	b.disabled = locked
	b.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	var info: String = String(c["era"]) + " · " + String(c["desc"])
	if locked:
		info = "En desarrollo · " + info
	b.tooltip_text = CampaignManager.chapter_label(n)
	_list.add_child(b)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var icon := StatusIcon.new()
	icon.status = status
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col_v := VBoxContainer.new()
	col_v.alignment = BoxContainer.ALIGNMENT_CENTER
	col_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_v.add_theme_constant_override("separation", 2)
	col_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col_v)
	var title: Label = UIKit.label("CAPÍTULO %d · %s" % [n, String(c["title"]).to_upper()], 17, col, UIKit.bold_font())
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_child(title)
	# época a la izquierda y estado a la derecha: el título usa todo el ancho
	var sub_row := HBoxContainer.new()
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_child(sub_row)
	var sub_text: String = String(c["era"])
	if locked:
		sub_text = "Próximamente"
	elif not (c["parts"] as Array).is_empty():
		sub_text += " · %d escenas" % (c["parts"] as Array).size()
	var sub: Label = UIKit.label(sub_text, 14, Color(0.6, 0.64, 0.7) if not locked else MUTED, UIKit.mono_font())
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(sub)
	var tag_text: String = {"completado": "COMPLETADO", "disponible": "DISPONIBLE", "bloqueado": "EN DESARROLLO"}[status]
	if here:
		tag_text = "EN CURSO"
	var tag: Label = UIKit.label(tag_text, 14, GOLD if here else col, UIKit.mono_font())
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(tag)
	if here:
		_current_button = b
	if not locked:
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
			chapter_chosen.emit(n))
	_link_desc(b, info)


func _mission_button(text: String, desc: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = "   " + text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = text
	b.pressed.connect(func() -> void:
		AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
		cb.call())
	_link_desc(b, desc)
	_missions.add_child(b)
	return b


func _spacer(h: float) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	return s


## Icono de estado dibujado a mano (no depende de glifos de la fuente):
## visto bueno, triángulo de «jugar» o candado.
class StatusIcon:
	extends Control
	var status: String = "disponible"

	func _ready() -> void:
		custom_minimum_size = Vector2(26, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(13, 13)
		match status:
			"completado":
				draw_circle(c, 11.0, Color(0.56, 0.7, 0.77, 0.18))
				draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1, 5), c + Vector2(7, -5)]), Color("#8FB3C4"), 2.5, true)
			"disponible":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -8), c + Vector2(8, 0), c + Vector2(-5, 8)]), Color("#C9A24B"))
			_:
				var col := Color(0.5, 0.53, 0.58)
				draw_arc(c + Vector2(0, -2), 5.5, PI, TAU, 12, col, 2.5, true)
				draw_line(c + Vector2(-5.5, -2), c + Vector2(-5.5, 1), col, 2.5)
				draw_line(c + Vector2(5.5, -2), c + Vector2(5.5, 1), col, 2.5)
				draw_rect(Rect2(c + Vector2(-8, 1), Vector2(16, 11)), col)
				draw_circle(c + Vector2(0, 6), 1.8, Color("#020305"))
