class_name UMasterDetail
extends HBoxContainer
## Lista a la izquierda (UTile en variante "row", con desplazamiento) y detalle
## UHero a la derecha que sigue al elemento enfocado o bajo el ratón. Para
## expedientes, bestiarios, tecnología, códices…
##
## Cada elemento de setup(): {title, caption, locked, thumb: Callable -> Control,
## hero: {eyebrow, title, body, chips, lock_text, art_make: Callable -> Control…}}

var hero: UHero
var list: VBoxContainer
var rows: Array = []
var _scroll: ScrollContainer
var _items: Array = []
var _current: int = -1


func _init() -> void:
	add_theme_constant_override("separation", 48)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.x = 400
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	_scroll.add_child(list)
	hero = UHero.new()
	hero.text_width = 0.0
	hero.title_size = 52
	hero.body_lines = 9
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(hero)


func setup(items: Array, list_width: float = 400.0, row_height: float = 84.0, selected: int = 0) -> void:
	_items = items
	_scroll.custom_minimum_size.x = list_width
	for i in items.size():
		var it: Dictionary = items[i]
		var r := UTile.make(String(it.get("title", "")), "", "row")
		r.caption = String(it.get("caption", ""))
		r.locked = bool(it.get("locked", false))
		r.custom_minimum_size.y = row_height
		var thumb: Callable = it.get("thumb", Callable())
		if thumb.is_valid():
			r.art = thumb.call()
		r.previewed.connect(_preview.bind(i))
		r.pressed.connect(_preview.bind(i))
		list.add_child(r)
		rows.append(r)
	_preview(clampi(selected, 0, items.size() - 1), false)


func first_focus() -> Control:
	return rows[_current] if _current >= 0 else null


func _preview(i: int, animate: bool = true) -> void:
	if i == _current:
		return
	_current = i
	for k in rows.size():
		(rows[k] as UTile).selected = k == i
	var it: Dictionary = _items[i]
	var d: Dictionary = (it.get("hero", {}) as Dictionary).duplicate()
	d["locked"] = bool(it.get("locked", false))
	var mk: Callable = d.get("art_make", Callable())
	if mk.is_valid():
		d["art"] = mk.call()
	hero.show_item(d, animate)
