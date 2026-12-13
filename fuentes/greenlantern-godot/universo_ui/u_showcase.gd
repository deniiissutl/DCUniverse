class_name UShowcase
extends VBoxContainer
## Página «escaparate»: un UHero arriba y una cuadrícula de UTile debajo. Al
## pasar por encima o enfocar una tarjeta, el héroe muestra su detalle; al
## pulsarla (o el botón del héroe) se lanza su acción. Sirve para capítulos,
## desafíos, modos… en cualquier juego del universo.
##
## Cada elemento de setup(): {number, title, tag, locked, action: Callable,
## hero: {eyebrow, title, body, chips, lock_text, cta_text, watermark…}}

var hero: UHero
var grid: GridContainer
var tiles: Array = []
var _items: Array = []
var _current: int = -1
var _rail_label: Label


func _init() -> void:
	add_theme_constant_override("separation", 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero = UHero.new()
	add_child(hero)
	_rail_label = UKit.label("", "caps", 15, Color.WHITE)
	add_child(_rail_label)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)


func setup(items: Array, columns: int, rail_title: String = "", hero_height: float = 340.0, tile_height: float = 118.0, selected: int = 0) -> void:
	_items = items
	hero.custom_minimum_size.y = hero_height
	_rail_label.text = rail_title.to_upper()
	_rail_label.add_theme_color_override("font_color", UKit.style().text_faint)
	_rail_label.custom_minimum_size.y = 46
	_rail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rail_label.visible = rail_title != ""
	grid.columns = columns
	for i in items.size():
		var it: Dictionary = items[i]
		var t := UTile.make(String(it.get("title", "")), String(it.get("number", "")))
		t.locked = bool(it.get("locked", false))
		t.tag = String(it.get("tag", ""))
		t.custom_minimum_size.y = tile_height
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.previewed.connect(_preview.bind(i))
		t.pressed.connect(_activate.bind(i))
		grid.add_child(t)
		tiles.append(t)
	_preview(clampi(selected, 0, items.size() - 1), false)


## Control que debe recibir el foco al entrar en la página.
func first_focus() -> Control:
	return tiles[_current] if _current >= 0 else null


func _preview(i: int, animate: bool = true) -> void:
	if i == _current:
		return
	_current = i
	for k in tiles.size():
		(tiles[k] as UTile).selected = k == i
	var it: Dictionary = _items[i]
	var d: Dictionary = (it.get("hero", {}) as Dictionary).duplicate()
	d["locked"] = bool(it.get("locked", false))
	d["show_cta"] = true
	if not d.has("cta") and it.has("action") and not d["locked"]:
		d["cta"] = it["action"]
	hero.show_item(d, animate)
	hero.cta.focus_neighbor_bottom = hero.cta.get_path_to(tiles[i])


func _activate(i: int) -> void:
	_preview(i)
	var it: Dictionary = _items[i]
	if bool(it.get("locked", false)) or not (it.get("action", Callable()) as Callable).is_valid():
		UKit.sfx("back")
		var tw := create_tween()
		tw.tween_property(hero, "position:x", hero.position.x + 8.0, 0.05)
		tw.tween_property(hero, "position:x", hero.position.x, 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	UKit.sfx("ok")
	(it["action"] as Callable).call()
