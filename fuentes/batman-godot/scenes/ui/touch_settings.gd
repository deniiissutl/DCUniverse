class_name TouchSettings
extends VBoxContainer
## Ajustes del controlador táctil (Configuración de la portada y de la Pausa):
## modo Auto / Activado / Desactivado, opacidad y tamaño de los botones.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")

var _mode_btn: Button
var _tuto_btn: Button
var label_width: float = 260.0
var slider_width: float = 360.0


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_mode_btn = Button.new()
	_mode_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mode_btn.custom_minimum_size = Vector2(0, 52)
	_mode_btn.tooltip_text = "Auto · aparece en móviles y tablets o al tocar la pantalla\nActivado · siempre visible\nDesactivado · nunca"
	_mode_btn.pressed.connect(_cycle)
	add_child(_mode_btn)
	_slider("Opacidad del mando", "touch_opacity", 0.15, 1.0)
	_slider("Tamaño del mando", "touch_size", 0.7, 1.4)
	_tuto_btn = Button.new()
	_tuto_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tuto_btn.custom_minimum_size = Vector2(0, 52)
	_tuto_btn.tooltip_text = "Vuelve a mostrar las flechas que explican cada botón del mando táctil"
	_tuto_btn.pressed.connect(_restart_tutorial)
	add_child(_tuto_btn)
	_refresh()


func _restart_tutorial() -> void:
	AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
	TouchControls.restart_tutorial()
	_refresh()


func _cycle() -> void:
	AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
	TouchControls.set_mode((TouchControls.mode() + 1) % 3)
	_refresh()


func _refresh() -> void:
	var m: int = TouchControls.mode()
	var extra: String = ""
	if m == TouchControls.MODE_AUTO:
		extra = "  · táctil detectado" if TouchControls.is_mobile() else ""
	_mode_btn.text = "   Mando táctil: " + TouchControls.mode_name(m) + extra
	var c: Color = GOLD if m == TouchControls.MODE_ON else STEEL
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		_mode_btn.add_theme_color_override(k, c if k == "font_color" else c.lightened(0.25))
	if _tuto_btn != null:
		var pending: bool = not TouchControls.tutorial_done()
		_tuto_btn.text = "   Tutorial táctil: se mostrará al jugar" if pending else "   Repetir tutorial táctil"
		_tuto_btn.disabled = pending


func _slider(text: String, key: String, lo: float, hi: float) -> void:
	var row := HBoxContainer.new()
	var l: Label = UIKit.label(text, 19)
	l.custom_minimum_size = Vector2(label_width, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = float(GameState.settings.get(key, 1.0))
	s.custom_minimum_size = Vector2(slider_width, 30)
	s.value_changed.connect(func(v: float) -> void:
		GameState.settings[key] = v
		GameState.save_settings())
	row.add_child(s)
	add_child(row)
