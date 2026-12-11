class_name ChapterSelector
extends VBoxContainer
## Selector de capítulos minimalista (pantalla de título y menú de pausa).
##
## - Pestañas CAPÍTULOS | MISIONES (las misiones solo en la pantalla de título).
## - Solo los capítulos jugables, con aire y sin etiquetas repetidas: el
##   seleccionado se marca con su número en dorado y un velo sutil.
## - Progresión bloqueada: los capítulos aún no desbloqueados en este equipo
##   salen con candado y no se pueden lanzar hasta superar el anterior.
## - Los capítulos en desarrollo se resumen en una única línea discreta.
## - Sinopsis integrada sin recuadro y botón principal «JUGAR CAPÍTULO».
## - Ratón encima o foco de teclado/mando = seleccionado: resalte y sinopsis
##   siempre coinciden.

signal chapter_chosen(chapter: int)
signal mission_chosen(id: String, resume: bool)

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const DIM := Color("#6E7B86")
const FAINT := Color("#56616B")
const TEXT := Color("#AEB8C1")
const BRIGHT := Color("#F1ECE0")

## Alto reservado para el título y la sinopsis del capítulo seleccionado.
const SYNOPSIS_HEIGHT := 166.0

## Se conserva por compatibilidad (el alto ya lo marca el contenido).
var list_height: float = 640.0
var row_height: float = 64.0
## Incluye la pestaña de misiones sueltas (solo en la pantalla de título).
var show_missions: bool = false

var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _list: VBoxContainer
var _rows: Array[Button] = []
var _row_parts: Array = []   # por fila: [número, título]
var _chapters: Array[int] = []
var _locked: Array[bool] = []
var _sel: int = -1
var _syn_title: Label
var _desc: Label
var _play: Button
var _missions: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	# ---- pestañas
	var tabbar := HBoxContainer.new()
	tabbar.add_theme_constant_override("separation", 48)
	add_child(tabbar)
	for t in (["CAPÍTULOS", "MISIONES"] if show_missions else ["CAPÍTULOS"]):
		var b := TabButton.new()
		b.text = t
		var idx: int = _tabs.size()
		b.pressed.connect(func() -> void: _show_tab(idx))
		tabbar.add_child(b)
		_tabs.append(b)
	add_child(_hairline())
	# ---- página de capítulos
	var cap := VBoxContainer.new()
	cap.add_theme_constant_override("separation", 0)
	add_child(cap)
	_pages.append(cap)
	cap.add_child(_gap(16))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	cap.add_child(_list)
	cap.add_child(_gap(12))
	var dev := HBoxContainer.new()
	dev.add_theme_constant_override("separation", 12)
	dev.name = "DevLine"
	cap.add_child(dev)
	cap.add_child(_gap(26))
	var rule := ColorRect.new()
	rule.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.6)
	rule.custom_minimum_size = Vector2(64, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cap.add_child(rule)
	cap.add_child(_gap(16))
	# bloque de alto fijo (título de hasta 2 líneas + sinopsis de hasta 3): el
	# botón «JUGAR CAPÍTULO» no se mueve al cambiar de capítulo y siempre
	# conserva margen inferior, incluso con la sinopsis larga del Capítulo 4
	var syn := VBoxContainer.new()
	syn.add_theme_constant_override("separation", 8)
	syn.custom_minimum_size = Vector2(1, SYNOPSIS_HEIGHT)
	cap.add_child(syn)
	_syn_title = UIKit.label("", 24, Color("#E6E1D3"), UIKit.title_font())
	_syn_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_syn_title.custom_minimum_size = Vector2(1, 0)
	_syn_title.max_lines_visible = 2
	syn.add_child(_syn_title)
	_desc = UIKit.label("", 17, Color("#9AA6B0"))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(1, 0)
	_desc.max_lines_visible = 3
	_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	syn.add_child(_desc)
	cap.add_child(_gap(18))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 28)
	cap.add_child(actions)
	_play = PrimaryButton.new()
	_play.text = "JUGAR CAPÍTULO"
	_play.pressed.connect(func() -> void:
		if _sel >= 0 and not _locked[_sel]:
			AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
			chapter_chosen.emit(_chapters[_sel]))
	actions.add_child(_play)
	# ---- página de misiones
	if show_missions:
		_missions = VBoxContainer.new()
		_missions.add_theme_constant_override("separation", 0)
		_missions.visible = false
		add_child(_missions)
		_pages.append(_missions)
	CampaignManager.progress_changed.connect(rebuild)
	rebuild()
	_show_tab(0)


## Da el foco al capítulo en curso (o al último jugable).
func focus_first() -> void:
	_show_tab(0)
	if _rows.is_empty():
		return
	var i: int = _chapters.find(CampaignManager.current_chapter)
	if i < 0:
		i = _locked.rfind(false) if _locked.has(false) else 0
	_rows[i].call_deferred("grab_focus")


func rebuild() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	_row_parts.clear()
	_chapters.clear()
	_locked.clear()
	var dev_from: int = 0
	var dev_to: int = 0
	for c in CampaignManager.CHAPTERS:
		var n: int = int(c["n"])
		if CampaignManager.chapter_status(n) == "desarrollo":
			if dev_from == 0:
				dev_from = n
			dev_to = n
		else:
			_chapter_row(c)
	# capítulos en desarrollo: una sola línea discreta
	var dev: HBoxContainer = find_child("DevLine", true, false)
	for c in dev.get_children():
		dev.remove_child(c)
		c.queue_free()
	dev.visible = dev_from > 0
	if dev_from > 0:
		dev.add_child(_gap(0, 22))
		var lock := LockIcon.new()
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dev.add_child(lock)
		var span: String = ("CAPÍTULOS %d — %d" % [dev_from, dev_to]) if dev_to > dev_from else ("CAPÍTULO %d" % dev_from)
		var l: Label = UIKit.label(span + " · PRÓXIMAMENTE · EN DESARROLLO", 13, FAINT, UIKit.mono_font())
		dev.add_child(l)
	_build_missions()
	var i: int = _chapters.find(CampaignManager.current_chapter)
	if i < 0:
		i = _locked.rfind(false) if _locked.has(false) else 0
	_select(i)


func _chapter_row(c: Dictionary) -> void:
	var n: int = int(c["n"])
	var idx: int = _rows.size()
	var b := RowButton.new()
	b.custom_minimum_size = Vector2(0, row_height)
	b.tooltip_text = ""   # el título y la sinopsis ya se muestran debajo
	_list.add_child(b)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22
	row.offset_right = -22
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var num: Label = UIKit.label("%02d" % n, 18, FAINT, UIKit.mono_font())
	num.custom_minimum_size = Vector2(30, 0)
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(num)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var title: Label = UIKit.label(String(c["title"]), 22, TEXT, UIKit.body_font())
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var parts: int = (c["parts"] as Array).size()
	var locked: bool = CampaignManager.chapter_status(n) == "bloqueado"
	var meta: String = "%s · %d ESCENAS" % [String(c["era"]).get_slice(" · ", 0), parts]
	if locked:
		meta = "BLOQUEADO"
	elif CampaignManager.is_completed(n):
		meta += " · COMPLETADO"
	else:
		meta += " · DISPONIBLE"
		if n == CampaignManager.current_chapter:
			meta += " · EN CURSO"
	var m: Label = UIKit.label(meta.to_upper(), 13, DIM, UIKit.mono_font())
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(m)
	if locked:
		var lock := LockIcon.new()
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lock)
		title.add_theme_color_override("font_color", FAINT)
	_rows.append(b)
	_row_parts.append([num, title])
	_chapters.append(n)
	_locked.append(locked)
	b.focus_entered.connect(func() -> void:
		AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		_select(idx))
	b.mouse_entered.connect(func() -> void:
		if not b.has_focus():
			b.grab_focus())
	b.pressed.connect(func() -> void:
		if locked:
			AudioManager.play("ui_move", Vector2.INF, -8.0, 0.0)
			return
		AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
		chapter_chosen.emit(n))


## Marca la fila «i» como seleccionada y pone su sinopsis.
func _select(i: int) -> void:
	if i < 0 or i >= _rows.size():
		return
	_sel = i
	for k in _rows.size():
		var on: bool = k == i
		(_rows[k] as RowButton).selected = on
		_rows[k].queue_redraw()
		var num: Label = _row_parts[k][0]
		var title: Label = _row_parts[k][1]
		var lk: bool = _locked[k]
		num.add_theme_color_override("font_color", (GOLD if not lk else DIM) if on else FAINT)
		title.add_theme_color_override("font_color", (BRIGHT if not lk else DIM) if on else (TEXT if not lk else FAINT))
		title.add_theme_font_override("font", UIKit.bold_font() if on else UIKit.body_font())
	var c: Dictionary = CampaignManager.chapter(_chapters[i])
	_syn_title.text = "Capítulo %d · %s" % [_chapters[i], String(c["title"])]
	if _locked[i]:
		_desc.text = "Completa el Capítulo %d para desbloquearlo." % (_chapters[i] - 1)
		_play.text = "BLOQUEADO"
		_play.disabled = true
	else:
		_desc.text = String(c["desc"])
		_play.text = "JUGAR CAPÍTULO"
		_play.disabled = false


func _show_tab(t: int) -> void:
	for k in _pages.size():
		_pages[k].visible = k == t
	for k in _tabs.size():
		(_tabs[k] as TabButton).active = k == t
		_tabs[k].queue_redraw()


func _build_missions() -> void:
	if _missions == null:
		return
	for c in _missions.get_children():
		_missions.remove_child(c)
		c.queue_free()
	var m: Dictionary = CampaignManager.MISSIONS["east_end"]
	_missions.add_child(_gap(40))
	_missions.add_child(UIKit.label(String(m["era"]).to_upper(), 13, DIM, UIKit.mono_font()))
	_missions.add_child(_gap(10))
	var t: Label = UIKit.label(String(m["title"]), 28, Color("#E6E1D3"), UIKit.title_font())
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(1, 0)
	_missions.add_child(t)
	_missions.add_child(_gap(14))
	var d: Label = UIKit.label(String(m["desc"]), 17, Color("#9AA6B0"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(1, 0)
	_missions.add_child(d)
	_missions.add_child(_gap(34))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_missions.add_child(row)
	if GameState.has_save():
		var cont := PrimaryButton.new()
		cont.text = "CONTINUAR MISIÓN"
		cont.pressed.connect(func() -> void: mission_chosen.emit("east_end", true))
		row.add_child(cont)
	var fresh: Button = PrimaryButton.new() if not GameState.has_save() else GhostButton.new()
	fresh.text = "EMPEZAR MISIÓN" if not GameState.has_save() else "EMPEZAR DE NUEVO"
	fresh.pressed.connect(func() -> void: mission_chosen.emit("east_end", false))
	row.add_child(fresh)


func _hairline() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(STEEL.r, STEEL.g, STEEL.b, 0.14)
	r.custom_minimum_size = Vector2(0, 1)
	return r


func _gap(h: float, w: float = 0.0) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(w, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


static func _flat(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())


## Pestaña: texto mono espaciado y subrayado dorado si está activa.
class TabButton:
	extends Button
	var active: bool = false

	func _ready() -> void:
		ChapterSelector._flat(self)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(0, 52)
		add_theme_font_override("font", UIKit.mono_font())
		add_theme_font_size_override("font_size", 15)
		add_theme_constant_override("h_separation", 0)

	var _shown: Color = Color(0, 0, 0, 0)

	func _draw() -> void:
		if active:
			draw_rect(Rect2(0, size.y - 2.0, size.x, 2.0), ChapterSelector.GOLD)

	func _process(_d: float) -> void:
		var c: Color = ChapterSelector.GOLD if active else (ChapterSelector.STEEL if is_hovered() else ChapterSelector.DIM)
		if c != _shown:
			_shown = c
			for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
				add_theme_color_override(st, c)
			queue_redraw()


## Fila de capítulo: sin caja; el seleccionado lleva un velo dorado muy sutil.
class RowButton:
	extends Button
	var selected: bool = false

	func _ready() -> void:
		ChapterSelector._flat(self)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		if selected:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.79, 0.64, 0.29, 0.07))


## Botón principal: dorado macizo con texto oscuro.
class PrimaryButton:
	extends Button

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 56)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_theme_font_override("font", UIKit.bold_font())
		add_theme_font_size_override("font_size", 16)
		for pair in [["normal", 1.0], ["hover", 1.12], ["pressed", 0.9], ["focus", 1.12], ["hover_pressed", 0.9]]:
			var s := StyleBoxFlat.new()
			s.bg_color = ChapterSelector.GOLD * float(pair[1])
			s.bg_color.a = 1.0
			s.set_corner_radius_all(2)
			s.content_margin_left = 34
			s.content_margin_right = 34
			if pair[0] == "focus":
				s.draw_center = false
				s.border_color = Color("#F1ECE0")
				s.set_border_width_all(2)
				s.set_expand_margin_all(3)
			add_theme_stylebox_override(String(pair[0]), s)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			add_theme_color_override(st, Color("#07080B"))
		# bloqueado: filete acero apagado, sin dorado
		var off := StyleBoxFlat.new()
		off.bg_color = Color(0.56, 0.7, 0.77, 0.06)
		off.border_color = Color(0.56, 0.7, 0.77, 0.25)
		off.set_border_width_all(1)
		off.set_corner_radius_all(2)
		off.content_margin_left = 34
		off.content_margin_right = 34
		add_theme_stylebox_override("disabled", off)
		add_theme_color_override("font_disabled_color", ChapterSelector.FAINT)


## Botón secundario: solo un filete acero.
class GhostButton:
	extends Button

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 56)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_theme_font_override("font", UIKit.body_font())
		add_theme_font_size_override("font_size", 16)
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(0.56, 0.7, 0.77, 0.08 if st in ["hover", "focus"] else 0.0)
			s.border_color = Color(0.56, 0.7, 0.77, 0.6 if st in ["hover", "focus"] else 0.35)
			s.set_border_width_all(1)
			s.set_corner_radius_all(2)
			s.content_margin_left = 26
			s.content_margin_right = 26
			add_theme_stylebox_override(st, s)
		add_theme_color_override("font_color", Color("#C9D1D9"))


## Candado discreto para la línea de capítulos en desarrollo.
class LockIcon:
	extends Control

	func _ready() -> void:
		custom_minimum_size = Vector2(14, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var col := ChapterSelector.FAINT
		draw_arc(Vector2(7, 6), 4.0, PI, TAU, 10, col, 1.6, true)
		draw_line(Vector2(3, 6), Vector2(3, 8), col, 1.6)
		draw_line(Vector2(11, 6), Vector2(11, 8), col, 1.6)
		draw_rect(Rect2(1, 8, 12, 8), col, false, 1.6)
