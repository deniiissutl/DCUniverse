class_name GraphicsToggle
extends Button
## Selector de perfil gráfico de la Configuración y del menú de pausa:
## Alto (PC con GPU) → Medio (portátil / integrada) → Aula · Sin GPU (CPU).
## Cada pulsación pasa al siguiente perfil; se guarda en los ajustes del
## usuario y se aplica en caliente. Tres barras a la derecha indican el nivel.
## «Auto» marca el perfil elegido por la detección del arranque (llvmpipe…).

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const COLORS := [Color("#8FB3C4"), Color("#C9A24B"), Color("#C9A24B")]

## Texto compacto para columnas estrechas (menú de pausa).
var compact: bool = false


func _ready() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size = Vector2(0, 52)
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tooltip_text = "Alto · PC con GPU\nMedio · portátil o gráfica integrada\nAula · equipos sin GPU"
	pressed.connect(_cycle)
	GameState.graphics_changed.connect(_on_graphics)
	_refresh()


func _cycle() -> void:
	AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
	GameState.set_gfx_profile((GameState.gfx_profile() + 1) % 3)
	_refresh()


func _on_graphics(_low: bool) -> void:
	_refresh()


func _refresh() -> void:
	var p: int = GameState.gfx_profile()
	var name: String = GameState.gfx_name(p)
	if compact and p == GameState.GFX_AULA:
		name = "Aula"
	text = "   Gráficos: " + name + ("  · Auto" if GameState.gfx_auto else "")
	var c: Color = COLORS[p]
	add_theme_color_override("font_color", c)
	add_theme_color_override("font_hover_color", c.lightened(0.25))
	add_theme_color_override("font_focus_color", c.lightened(0.25))
	add_theme_color_override("font_pressed_color", c.lightened(0.25))
	queue_redraw()


func _draw() -> void:
	# tres barras de nivel: Alto = 3, Medio = 2, Aula = 1
	var lit: int = 3 - GameState.gfx_profile()
	var c: Color = COLORS[GameState.gfx_profile()]
	var x0: float = size.x - 46.0
	var base: float = size.y * 0.5 + 10.0
	for i in 3:
		var h: float = 8.0 + i * 6.0
		var r := Rect2(x0 + i * 11.0, base - h, 7.0, h)
		draw_rect(r, c if i < lit else Color(c.r, c.g, c.b, 0.18))
