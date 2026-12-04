class_name ChapterSelector
extends VBoxContainer
## Selector de capítulos compartido por la pantalla de título y el menú de pausa.
##
## - Desbloqueo progresivo (CampaignManager.is_unlocked): Completado (rejugable),
##   Disponible y Bloqueado (candado + «Completa el Capítulo X para desbloquear»).
## - Cada capítulo desbloqueado ofrece sus tramos (escenas jugables) para repetir
##   zonas concretas sin empezar el capítulo desde el principio.
## - Atajo QA: Ctrl + Mayús + D desbloquea (o vuelve a bloquear) todos los capítulos.

signal part_chosen(chapter: int, part: int)
signal mission_chosen(id: String, resume: bool)

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const RED := Color("#DC2626")

## Lista desplazable de esta altura (px).
var list_height: float = 640.0
## Incluye la sección de misiones sueltas (solo en la pantalla de título).
var show_missions: bool = false

var _list: VBoxContainer
var _desc: Label
var _notice: Label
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
	for st in [["completado", "COMPLETADO"], ["disponible", "DISPONIBLE"], ["bloqueado", "BLOQUEADO"]]:
		var ic := StatusIcon.new()
		ic.status = st[0]
		legend.add_child(ic)
		legend.add_child(UIKit.label(String(st[1]) + "   ", 14, STEEL, UIKit.mono_font()))
	_notice = UIKit.label("", 14, RED, UIKit.mono_font())
	_notice.visible = false
	add_child(_notice)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, list_height)
	scroll.follow_focus = true
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	_desc = UIKit.label("", 16, Color(0.7, 0.75, 0.8))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(1, 52)
	add_child(_desc)
	CampaignManager.progress_changed.connect(rebuild)
	rebuild()


## Da el foco al punto actual de la campaña (o al primer tramo disponible).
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
	_notice.visible = CampaignManager.dev_unlock_all
	_notice.text = "MODO QA · TODOS LOS CAPÍTULOS DESBLOQUEADOS (Ctrl + Mayús + D para desactivar)"
	for c in CampaignManager.CHAPTERS:
		_chapter_block(c)
	if show_missions:
		_list.add_child(_spacer(10))
		_list.add_child(UIKit.label("MISIONES", 22, GOLD, UIKit.title_font()))
		var m: Dictionary = CampaignManager.MISSIONS["east_end"]
		var info: String = String(m["era"]) + " · " + String(m["desc"])
		_part_button(String(m["title"]) + " · nueva", info, func() -> void: mission_chosen.emit("east_end", false))
		if GameState.has_save():
			_part_button(String(m["title"]) + " · continuar", info, func() -> void: mission_chosen.emit("east_end", true))


func _chapter_block(c: Dictionary) -> void:
	var n: int = int(c["n"])
	var status: String = CampaignManager.chapter_status(n)
	var info: String = String(c["era"]) + " · " + String(c["desc"])
	_list.add_child(_spacer(6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_list.add_child(row)
	var icon := StatusIcon.new()
	icon.status = status
	row.add_child(icon)
	var col: Color = {"completado": STEEL, "disponible": GOLD, "bloqueado": Color(0.42, 0.45, 0.5), "desarrollo": Color(0.5, 0.54, 0.6)}[status]
	var title: Label = UIKit.label("CAPÍTULO %d · %s" % [n, String(c["title"]).to_upper()], 19, col, UIKit.bold_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(1, 0)
	row.add_child(title)
	var tag_text: String = {"completado": "COMPLETADO", "disponible": "DISPONIBLE", "bloqueado": "BLOQUEADO", "desarrollo": "EN DESARROLLO"}[status]
	row.add_child(UIKit.label(tag_text, 14, col, UIKit.mono_font()))
	match status:
		"bloqueado":
			var l: Label = UIKit.label("      Completa el Capítulo %d para desbloquear" % (n - 1), 16, Color(0.55, 0.58, 0.62), UIKit.body_font())
			_list.add_child(l)
		"desarrollo":
			_list.add_child(UIKit.label("      En desarrollo · " + String(c["era"]), 16, Color(0.5, 0.54, 0.6), UIKit.body_font()))
		_:
			var parts: Array = c["parts"]
			for i in parts.size():
				var part_i: int = i
				var b: Button = _part_button("Tramo %d · %s" % [i + 1, String(parts[i][0])], info, func() -> void: part_chosen.emit(n, part_i))
				if n == CampaignManager.current_chapter and i == CampaignManager.current_part and status == "disponible":
					b.text += "   — aquí"
					_current_button = b


func _part_button(text: String, desc: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = "        " + text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 40)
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


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_D and k.ctrl_pressed and k.shift_pressed:
		get_viewport().set_input_as_handled()
		CampaignManager.toggle_dev_unlock()
		AudioManager.play("scan_done", Vector2.INF, -6.0, 0.0)
		focus_first()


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
				var col := Color(0.5, 0.53, 0.58) if status == "bloqueado" else Color(0.4, 0.43, 0.48)
				draw_arc(c + Vector2(0, -2), 5.5, PI, TAU, 12, col, 2.5, true)
				draw_line(c + Vector2(-5.5, -2), c + Vector2(-5.5, 1), col, 2.5)
				draw_line(c + Vector2(5.5, -2), c + Vector2(5.5, 1), col, 2.5)
				draw_rect(Rect2(c + Vector2(-8, 1), Vector2(16, 11)), col)
				draw_circle(c + Vector2(0, 6), 1.8, Color("#020305"))
