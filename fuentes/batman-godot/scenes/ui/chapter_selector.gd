class_name ChapterSelector
extends VBoxContainer
## Selector de capítulos compartido por la pantalla de título y el menú de pausa.
##
## - Un único botón por capítulo, que lo empieza desde el principio.
## - Libertad de acceso: todos los capítulos con escena jugable están abiertos
##   desde el principio (Completado o Disponible); solo quedan bloqueados, con
##   candado, los capítulos futuros que aún están en desarrollo.

signal chapter_chosen(chapter: int)
signal mission_chosen(id: String, resume: bool)

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const MUTED := Color(0.45, 0.49, 0.55)

## Lista desplazable de esta altura (px).
var list_height: float = 640.0
## Incluye la sección de misiones sueltas (solo en la pantalla de título).
var show_missions: bool = false

var _list: VBoxContainer
var _desc: Label
var _current_button: Button


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	add_child(head)
	head.add_child(UIKit.batman_icon(Vector2(76, 76)))
	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(hv)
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
	_desc = UIKit.label("", 16, Color(0.7, 0.75, 0.8))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(1, 52)
	add_child(_desc)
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
	if show_missions:
		_list.add_child(_spacer(10))
		_list.add_child(UIKit.label("MISIONES", 22, GOLD, UIKit.title_font()))
		var m: Dictionary = CampaignManager.MISSIONS["east_end"]
		var info: String = String(m["era"]) + " · " + String(m["desc"])
		_mission_button(String(m["title"]) + " · nueva", info, func() -> void: mission_chosen.emit("east_end", false))
		if GameState.has_save():
			_mission_button(String(m["title"]) + " · continuar", info, func() -> void: mission_chosen.emit("east_end", true))


## Un capítulo = un botón: icono de estado, título, época y etiqueta.
func _chapter_button(c: Dictionary) -> void:
	var n: int = int(c["n"])
	var status: String = CampaignManager.chapter_status(n)
	var locked: bool = status == "bloqueado"
	var here: bool = not locked and n == CampaignManager.current_chapter and not CampaignManager.is_completed(n)
	var col: Color = {"completado": STEEL, "disponible": GOLD, "bloqueado": MUTED}[status]
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 66)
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
	var title: Label = UIKit.label("CAPÍTULO %d · %s" % [n, String(c["title"]).to_upper()], 18, col, UIKit.bold_font())
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_child(title)
	var sub_text: String = String(c["era"])
	if locked:
		sub_text = "En desarrollo · próximamente"
	elif not (c["parts"] as Array).is_empty():
		sub_text += " · %d escenas" % (c["parts"] as Array).size()
	var sub: Label = UIKit.label(sub_text, 14, Color(0.6, 0.64, 0.7) if not locked else MUTED, UIKit.mono_font())
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_child(sub)
	var tag_text: String = {"completado": "COMPLETADO", "disponible": "DISPONIBLE", "bloqueado": "BLOQUEADO"}[status]
	if here:
		tag_text = "EN CURSO"
	var tag: Label = UIKit.label(tag_text, 14, GOLD if here else col, UIKit.mono_font())
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tag)
	if here:
		_current_button = b
	if not locked:
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
			chapter_chosen.emit(n))
	b.focus_entered.connect(func() -> void:
		AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		_desc.text = info)
	b.mouse_entered.connect(func() -> void: _desc.text = info)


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
	b.focus_entered.connect(func() -> void:
		AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		_desc.text = desc)
	b.mouse_entered.connect(func() -> void: _desc.text = desc)
	_list.add_child(b)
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
