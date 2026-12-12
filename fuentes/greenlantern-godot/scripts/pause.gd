extends CanvasLayer
## Menú de pausa: continuar, reiniciar sección, controles táctiles y salir.

var level: Node
var _box: VBoxContainer
var _panel: Control
var _touch_btn: Button


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UI.theme()
	_panel.visible = false
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.02, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(620, 0)
	center.add_child(pc)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	pc.add_child(_box)
	_box.add_child(UI.label("PAUSA", 44, UI.GREEN))
	_box.add_child(UI.button("Continuar", toggle))
	_box.add_child(UI.button("Reiniciar sección", func() -> void:
		toggle()
		level.retry_phase()))
	_touch_btn = UI.button("", _cycle_touch, 26)
	_box.add_child(_touch_btn)
	_box.add_child(UI.button("Menú principal", func() -> void: Game.go("res://scenes/Title.tscn")))
	_box.add_child(UI.label("Teclado: WASD · ESPACIO volar · C bajar · J golpe · K pesado · SHIFT esquiva · Q/E o 1-6 construcción", 18, UI.DIM, true))
	_refresh()


func _refresh() -> void:
	var t: int = int(Game.settings["touch"])
	_touch_btn.text = "Controles táctiles: " + ["Automático", "Ocultos", "Visibles"][t + 1]


func _cycle_touch() -> void:
	var t: int = int(Game.settings["touch"])
	t = (t + 2) % 3 - 1
	Game.settings["touch"] = t
	Game.save_game()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and level != null and not level.finished:
		toggle()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# botón de pausa táctil (Controls pulsa la acción)
	if Input.is_action_just_pressed("pause") and not _panel.visible and level != null and not level.finished and Controls.active():
		toggle()


func toggle() -> void:
	var on: bool = not _panel.visible
	_panel.visible = on
	get_tree().paused = on
	if on:
		_refresh()
		(_box.get_child(1) as Button).grab_focus()
