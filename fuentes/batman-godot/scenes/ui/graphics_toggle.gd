class_name GraphicsToggle
extends Button
## Selector «Gráficos: Alto / Bajo (Modo Rendimiento)» de la Configuración y
## del menú de pausa. Se guarda en los ajustes del usuario y se aplica en
## caliente: lluvia y partículas al 30 %, sin destellos aditivos ni post-proceso
## pesado y el escenario al 70 % de resolución con la interfaz nítida.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")

## Texto compacto para columnas estrechas (menú de pausa).
var compact: bool = false


func _ready() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size = Vector2(0, 52)
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tooltip_text = "Modo Rendimiento: lluvia y partículas al 30 %, sin destellos ni post-proceso pesado y el escenario al 70 % de resolución. La interfaz y los textos siguen nítidos. Recomendado en navegadores sin aceleración por GPU."
	pressed.connect(_toggle)
	GameState.graphics_changed.connect(_on_graphics)
	_refresh()


func _toggle() -> void:
	AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
	GameState.set_low_gfx(not GameState.low_gfx())
	_refresh()


func _on_graphics(_low: bool) -> void:
	_refresh()


func _refresh() -> void:
	var low: bool = GameState.low_gfx()
	if compact:
		text = "   Gráficos: Bajo (Rendimiento)" if low else "   Gráficos: Alto"
	else:
		text = "   Gráficos: Bajo (Modo Rendimiento)" if low else "   Gráficos: Alto"
	var c: Color = GOLD if low else STEEL
	add_theme_color_override("font_color", c)
	add_theme_color_override("font_hover_color", c.lightened(0.25))
	add_theme_color_override("font_focus_color", c.lightened(0.25))
