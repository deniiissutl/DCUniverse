class_name UMenuShell
extends Control
## Estructura del menú principal (escena MenuShell.tscn): fondo vivo, marca
## arriba a la izquierda, menú lateral de secciones, zona de contenido que
## responde a la sección activa, pistas de control y pie.
##
## El juego solo aporta las secciones:
##   shell.set_brand("DC Universe · Fase 1", "Green Lantern", "2012 · Sector 2814", emblema)
##   shell.add_section("campana", "Campaña", func(page: VBoxContainer) -> Control: …)
##   shell.add_exit("Volver al Hub", callback)
##   shell.open()
## La función de cada sección rellena «page» y devuelve el control que recibe el
## foco al entrar (o null). Navegación: el foco en el menú abre la sección al
## instante; → / Enter / A entran en el contenido; Esc / B vuelven al menú;
## 1–9 y LB / RB cambian de sección desde cualquier sitio.

signal section_changed(id: String)

@onready var backdrop: UBackdrop = $Backdrop
@onready var brand: HBoxContainer = $Brand
@onready var brand_emblem: TextureRect = $Brand/Emblem
@onready var brand_eyebrow: Label = $Brand/Text/Eyebrow
@onready var brand_title: Label = $Brand/Text/Title
@onready var brand_wordmark: TextureRect = $Brand/Text/Wordmark
@onready var brand_sub: Label = $Brand/Text/Sub
@onready var nav: VBoxContainer = $Nav
@onready var content: Control = $Content
@onready var hints: UHintBar = $Hints
@onready var footer: Label = $Footer

var page: VBoxContainer
var _sections: Array = []     # {id, label, build: Callable, item: UNavItem}
var _current: int = -1
var _entry: Control
var _mouse: bool = false
var _page_tw: Tween


func _ready() -> void:
	theme = UKit.theme()
	var s := UKit.style()
	brand_eyebrow.add_theme_font_override("font", UKit.font("caps"))
	brand_eyebrow.add_theme_font_size_override("font_size", 17)
	brand_eyebrow.add_theme_color_override("font_color", s.accent_bright)
	brand_title.add_theme_font_override("font", UKit.font("display"))
	brand_title.add_theme_font_size_override("font_size", 92)
	brand_title.add_theme_color_override("font_color", s.text)
	brand_sub.add_theme_font_override("font", UKit.font("caps"))
	brand_sub.add_theme_font_size_override("font_size", 17)
	brand_sub.add_theme_color_override("font_color", s.text_faint)
	footer.add_theme_font_override("font", UKit.font("body"))
	footer.add_theme_font_size_override("font_size", 16)
	footer.add_theme_color_override("font_color", s.text_faint)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _exit_tree() -> void:
	UKit.release()


# ---------------------------------------------------------------- configuración

## Marca: rótulo, título (o logotipo ancho «wordmark», que lo sustituye),
## subtítulo y emblema (se tiñe con el acento si es blanco).
func set_brand(eyebrow: String, title: String, sub: String, emblem: Texture2D = null, wordmark: Texture2D = null, tint_emblem: bool = true) -> void:
	brand_eyebrow.text = eyebrow.to_upper()
	brand_title.text = title.to_upper()
	brand_sub.text = sub.to_upper()
	brand_sub.visible = sub != ""
	brand_emblem.texture = emblem
	brand_emblem.visible = emblem != null
	brand_emblem.self_modulate = UKit.style().accent_bright if tint_emblem else Color.WHITE
	brand_wordmark.texture = wordmark
	brand_wordmark.visible = wordmark != null
	brand_title.visible = wordmark == null
	if wordmark != null:
		brand_wordmark.custom_minimum_size = Vector2(150.0 * wordmark.get_width() / wordmark.get_height(), 150.0)


func add_section(id: String, label: String, build: Callable, opts: Dictionary = {}) -> UNavItem:
	var item := UNavItem.make(label, "%02d" % (_sections.size() + 1))
	item.locked = bool(opts.get("locked", false))
	item.icon_tex = opts.get("icon", null)
	var i: int = _sections.size()
	item.focus_entered.connect(func() -> void: select_section(i))
	item.pressed.connect(func() -> void:
		select_section(i)
		if not _mouse:
			UKit.sfx("ok")
			enter_content())
	nav.add_child(item)
	_sections.append({"id": id, "label": label, "build": build, "item": item})
	return item


## Elemento final del menú (Volver al Hub / Salir), separado del resto.
func add_exit(label: String, cb: Callable) -> UNavItem:
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(gap)
	var item := UNavItem.make(label, "", true)
	item.pressed.connect(func() -> void:
		UKit.sfx("ok")
		cb.call())
	nav.add_child(item)
	return item


func set_footer(t: String) -> void:
	footer.text = t


## Abre la sección indicada con el foco en el menú lateral.
func open(index: int = 0) -> void:
	var items: Array = _nav_items()
	if items.size() > 1:
		var first: Control = items[0]
		var last: Control = items[items.size() - 1]
		first.focus_neighbor_top = first.get_path_to(last)
		last.focus_neighbor_bottom = last.get_path_to(first)
	select_section(index, false)
	(_sections[index]["item"] as Control).grab_focus.call_deferred()


# ---------------------------------------------------------------- navegación

func current_id() -> String:
	return String(_sections[_current]["id"]) if _current >= 0 else ""


func nav_item(i: int) -> UNavItem:
	return _sections[i]["item"]


func select_section(i: int, animate: bool = true) -> void:
	if i == _current or i < 0 or i >= _sections.size():
		return
	_current = i
	for k in _sections.size():
		(_sections[k]["item"] as UNavItem).selected = k == i
	if page != null:
		content.remove_child(page)
		page.queue_free()
	page = VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 0)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(page)
	_entry = (_sections[i]["build"] as Callable).call(page)
	if animate:
		if _page_tw != null:
			_page_tw.kill()
		page.modulate.a = 0.0
		page.position.x = 40.0
		_page_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_page_tw.tween_property(page, "modulate:a", 1.0, 0.22)
		_page_tw.tween_property(page, "position:x", 0.0, 0.3)
	rewire.call_deferred()
	section_changed.emit(current_id())


## Lleva el foco al contenido de la sección activa.
func enter_content() -> void:
	var target: Control = _entry if is_instance_valid(_entry) and _entry.is_visible_in_tree() else null
	if target == null:
		var f: Array = _focusables(page)
		target = f[0] if not f.is_empty() else null
	if target != null:
		target.grab_focus()


func back_to_nav() -> void:
	UKit.sfx("back")
	(_sections[_current]["item"] as Control).grab_focus()


## Recalcula los vecinos de foco entre el menú y el contenido (llámalo si una
## sección reconstruye parte de su página, p. ej. al cambiar de pestaña).
func rewire(entry: Control = null) -> void:
	if entry != null:
		_entry = entry
	if page == null:
		return
	await get_tree().process_frame
	if page == null or not is_instance_valid(page):
		return
	var f: Array = _focusables(page)
	var nav_btn: Control = _sections[_current]["item"]
	var target: Control = _entry if is_instance_valid(_entry) else (f[0] if not f.is_empty() else null)
	for it in _nav_items():
		var c: Control = it
		c.focus_neighbor_right = c.get_path_to(target) if target != null else NodePath("")
	# los controles sin nada a su izquierda vuelven al menú con ←
	for c in f:
		var r: Rect2 = (c as Control).get_global_rect()
		var has_left: bool = false
		for o in f:
			if o == c:
				continue
			var ro: Rect2 = (o as Control).get_global_rect()
			if ro.end.x <= r.position.x + 2.0 and ro.end.y > r.position.y + 4.0 and ro.position.y < r.end.y - 4.0:
				has_left = true
				break
		if not has_left:
			(c as Control).focus_neighbor_left = (c as Control).get_path_to(nav_btn)


func _focusables(root: Node) -> Array:
	var out: Array = []
	for c in root.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			if (c as Control).focus_mode == Control.FOCUS_ALL:
				out.append(c)
			out.append_array(_focusables(c))
	return out


func _nav_items() -> Array:
	var out: Array = []
	for c in nav.get_children():
		if c is UNavItem:
			out.append(c)
	return out


func _in_content(c: Control) -> bool:
	return c != null and page != null and page.is_ancestor_of(c)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_mouse = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_mouse = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _in_content(get_viewport().gui_get_focus_owner()):
			back_to_nav()
			get_viewport().set_input_as_handled()
		return
	var jump: int = -1
	if event is InputEventJoypadButton and event.pressed:
		var bi: int = (event as InputEventJoypadButton).button_index
		if bi == JOY_BUTTON_LEFT_SHOULDER:
			jump = posmod(_current - 1, _sections.size())
		elif bi == JOY_BUTTON_RIGHT_SHOULDER:
			jump = posmod(_current + 1, _sections.size())
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode - KEY_1
		if k >= 0 and k < mini(_sections.size(), 9):
			jump = k
	if jump >= 0:
		(_sections[jump]["item"] as Control).grab_focus()
		select_section(jump)
		get_viewport().set_input_as_handled()


func _on_focus_changed(c: Control) -> void:
	if c is UNavItem:
		var n: int = _sections.size()
		hints.set_hints([{"action": "ui_accept", "text": "Abrir"}, {"kb": "1–%d" % n, "pad": "LB RB", "text": "Sección"}])
	elif c is UOptionRow:
		hints.set_hints([{"kb": "← →", "pad": "← →", "text": "Cambiar"}, {"action": "ui_cancel", "text": "Volver"}])
	elif _in_content(c):
		hints.set_hints([{"action": "ui_accept", "text": "Seleccionar"}, {"action": "ui_cancel", "text": "Volver"}])
