class_name BatTerminal
extends Control
## BAT-ORDENADOR del Modo Libre (Batcueva). Terminal Dark-OS a pantalla
## completa, al estilo de los centros de mando de los juegos de colección:
##   CAPÍTULOS · rejugar cualquier capítulo de la historia.
##   PERSONAJES · galería de fichas con retrato y biografía canónica.
##   CASOS · los expedientes recuperados durante la campaña.
## Esc / botón «CERRAR» lo cierra.

signal closed
signal chapter_chosen(n: int)

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
## Capítulo en que aparece cada personaje por primera vez.
const FIRST_SEEN := {
	"Bruce Wayne / Batman": 1, "Alfred Pennyworth": 2, "Thomas Wayne": 1, "Martha Wayne": 1, "Joe Chill": 1,
	"Henri Ducard / Ra's al Ghul": 1, "Lucius Fox": 3, "Jim Gordon": 4, "Oswald Cobblepot": 4,
	"Edward Nygma / Enygma": 5,
}

var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _detail_portrait: Control
var _detail_name: Label
var _detail_meta: Label
var _detail_text: Label
var _detail_box: VBoxContainer
var _char_buttons: Array[Button] = []
var _t: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = get_viewport_rect().size

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 110)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)
	# cabecera
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	col.add_child(head)
	head.add_child(UIKit.batman_icon(Vector2(70, 70)))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	hv.add_child(UIKit.label("BAT-ORDENADOR", 40, GOLD, UIKit.title_font()))
	hv.add_child(UIKit.label("WAYNETECH DARK-OS · v" + GameState.version() + " · MODO LIBRE", 14, STEEL, UIKit.mono_font()))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close_b := Button.new()
	close_b.text = "CERRAR  ·  Esc"
	close_b.custom_minimum_size = Vector2(200, 48)
	close_b.pressed.connect(close)
	head.add_child(close_b)
	# pestañas
	var tabbar := HBoxContainer.new()
	tabbar.add_theme_constant_override("separation", 12)
	col.add_child(tabbar)
	for t in ["CAPÍTULOS", "PERSONAJES", "CASOS", "MAPA"]:
		var b := Button.new()
		b.text = t
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(220, 50)
		var idx: int = _tabs.size()
		b.pressed.connect(func() -> void: show_tab(idx))
		tabbar.add_child(b)
		_tabs.append(b)
	var rule := ColorRect.new()
	rule.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.5)
	rule.custom_minimum_size = Vector2(0, 1)
	col.add_child(rule)
	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(pages)
	_build_chapters(pages)
	_build_characters(pages)
	_build_cases(pages)
	_build_map(pages)
	show_tab(0)


func show_tab(i: int) -> void:
	for k in _pages.size():
		_pages[k].visible = k == i
		_tabs[k].button_pressed = k == i
	AudioManager.play("ui_move", Vector2.INF, -10.0, 0.0)
	if i == 0:
		var sel: ChapterSelector = _pages[0].get_meta("selector")
		sel.focus_first()
	elif i == 1 and not _char_buttons.is_empty():
		_char_buttons[0].call_deferred("grab_focus")
		_show_character(0)


func close() -> void:
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.008, 0.012, 0.02, 0.96))
	if s.x < 2.0 or s.y < 2.0:
		return
	var c: Control = self
	var y: float = fposmod(_t * 60.0, s.y)
	c.draw_line(Vector2(0, y), Vector2(s.x, y), Color(STEEL.r, STEEL.g, STEEL.b, 0.05), 2.0)
	for k in [Vector2(40, 40), Vector2(s.x - 40, 40), Vector2(40, s.y - 40), Vector2(s.x - 40, s.y - 40)]:
		var dx: float = 30.0 if k.x < s.x * 0.5 else -30.0
		var dy: float = 30.0 if k.y < s.y * 0.5 else -30.0
		c.draw_line(k, k + Vector2(dx, 0), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 2.0)
		c.draw_line(k, k + Vector2(0, dy), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 2.0)


# ------------------------------------------------------------------ capítulos

func _build_chapters(parent: Control) -> void:
	var page := HBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 60)
	parent.add_child(page)
	_pages.append(page)
	var sel := ChapterSelector.new()
	sel.list_height = 560.0
	sel.custom_minimum_size = Vector2(900, 0)
	sel.chapter_chosen.connect(func(n: int) -> void: chapter_chosen.emit(n))
	page.add_child(sel)
	page.set_meta("selector", sel)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(side)
	side.add_child(UIKit.label("REJUGAR LA HISTORIA", 22, GOLD, UIKit.title_font()))
	var done: int = CampaignManager.completed.size()
	side.add_child(UIKit.label("%d / %d CAPÍTULOS COMPLETADOS" % [done, CampaignManager.CHAPTERS.size()], 15, STEEL, UIKit.mono_font()))


# ------------------------------------------------------------------ personajes

func _build_characters(parent: Control) -> void:
	var page := HBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 50)
	parent.add_child(page)
	_pages.append(page)
	var grid := GridContainer.new()
	grid.columns = 4   # 10 fichas: 4 + 4 + 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	page.add_child(grid)
	var names: Array = GameState.CHARACTERS.keys()
	for i in names.size():
		var nm: String = String(names[i])
		var b := Button.new()
		b.custom_minimum_size = Vector2(160, 172)
		b.tooltip_text = ""
		var who: String = String(GameState.CHARACTER_PORTRAITS.get(nm, "system"))
		var f: PanelContainer = UIKit.portrait_frame(who, Vector2(128, 128), "neutral")
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.position = Vector2(16, 10)
		b.add_child(f)
		var short: String = nm.get_slice(" / ", 0).to_upper()
		var l: Label = UIKit.label(short, 12, GOLD, UIKit.mono_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 146)
		l.size = Vector2(160, 20)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		var idx: int = i
		b.focus_entered.connect(func() -> void: _show_character(idx))
		b.mouse_entered.connect(func() -> void: _show_character(idx))
		b.pressed.connect(func() -> void: _show_character(idx))
		grid.add_child(b)
		_char_buttons.append(b)
	# ficha ampliada
	var card := PanelContainer.new()
	var st: StyleBoxFlat = UIKit.panel_style(Color(0.56, 0.7, 0.77, 0.25), 0.9)
	st.set_content_margin_all(28.0)
	card.add_theme_stylebox_override("panel", st)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	page.add_child(card)
	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 12)
	card.add_child(_detail_box)
	_detail_portrait = Control.new()
	_detail_portrait.custom_minimum_size = Vector2(240, 240)
	_detail_box.add_child(_detail_portrait)
	_detail_name = UIKit.label("", 30, GOLD, UIKit.title_font())
	_detail_box.add_child(_detail_name)
	_detail_meta = UIKit.label("", 14, STEEL, UIKit.mono_font())
	_detail_box.add_child(_detail_meta)
	_detail_text = UIKit.label("", 19, Color(0.84, 0.86, 0.9))
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(1, 0)
	_detail_box.add_child(_detail_text)


var _shown: int = -1


func _show_character(i: int) -> void:
	if i == _shown:
		return
	_shown = i
	var names: Array = GameState.CHARACTERS.keys()
	var nm: String = String(names[i])
	for c in _detail_portrait.get_children():
		c.queue_free()
	var who: String = String(GameState.CHARACTER_PORTRAITS.get(nm, "system"))
	_detail_portrait.add_child(UIKit.portrait_frame(who, Vector2(240, 240), "neutral"))
	_detail_name.text = nm.to_upper()
	var n: int = int(FIRST_SEEN.get(nm, 1))
	_detail_meta.text = "PRIMERA APARICIÓN · CAPÍTULO %d · %s" % [n, String(CampaignManager.chapter(n).get("title", "")).to_upper()]
	_detail_text.text = String(GameState.CHARACTERS[nm])
	AudioManager.play("ui_move", Vector2.INF, -14.0, 0.0)


# ------------------------------------------------------------------ casos

## Mapa táctico de Gotham (el mismo que la pestaña «Mapa de Gotham» de la pausa).
func _build_map(parent: Control) -> void:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(c)
	_pages.append(c)
	c.add_child(GothamMap.panel(Vector2(1120, 700)))


func _build_cases(parent: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	_pages.append(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)
	for id in GameState.DOCUMENTS.keys():
		var d: Dictionary = GameState.DOCUMENTS[id]
		var card := PanelContainer.new()
		var st: StyleBoxFlat = UIKit.panel_style(Color(0.56, 0.7, 0.77, 0.18), 0.85)
		st.set_content_margin_all(18.0)
		card.add_theme_stylebox_override("panel", st)
		v.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var green: bool = String(id).contains("enygma") or String(id).contains("guarida") or String(id).contains("ace_emision")
		cv.add_child(UIKit.label(String(d["title"]), 21, GREEN if green else GOLD, UIKit.bold_font()))
		var l: Label = UIKit.label(String(d["body"]), 17, Color(0.8, 0.83, 0.86))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(1, 0)
		cv.add_child(l)
