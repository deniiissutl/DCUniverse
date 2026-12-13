@tool
class_name UStyle
extends Resource
## Identidad visual de un juego del universo: colores, tipografías y sonidos.
## Cada proyecto tiene su propio .tres (por defecto res://ui/estilo.tres); el
## kit (UKit y los componentes U*) solo lee de aquí, nunca de un juego concreto.

@export_group("Color")
## Color de acento del proyecto (en el Hub: Green Lantern #2fbf71).
@export var accent := Color("#2fbf71")
## Variante luminosa del acento: foco, barra de selección, partículas.
@export var accent_bright := Color("#8dffbf")
## Fondo base (casi negro tintado con el acento).
@export var ink := Color("#03110b")
@export var text := Color("#eef7f1")
@export var text_dim := Color(0.86, 0.95, 0.9, 0.72)
@export var text_faint := Color(0.8, 0.92, 0.86, 0.42)
## Bloqueado / aviso.
@export var warn := Color("#ffc861")

@export_group("Tipografía")
## Rotulación opcional (p. ej. Barlow Condensed Bold, la del Hub). Si falta,
## los titulares usan font_bold con el espaciado display_tracking.
@export_file("*.ttf", "*.otf") var font_display: String = ""
@export_file("*.ttf", "*.otf") var font_bold: String = ""
@export_file("*.ttf", "*.otf") var font_body: String = ""
@export_file("*.ttf", "*.otf") var font_mono: String = ""
## Píxeles entre letras de los titulares cuando no hay font_display.
@export var display_tracking: int = -2
## Píxeles entre letras de las etiquetas en mayúsculas (menú, rótulos).
@export var caps_tracking: int = 2

@export_group("Sonido")
## Autoload con un método play(nombre, vol_db, variación); vacío = sin sonido.
@export var sfx_node: String = "Sfx"
@export var sfx_move: String = "ui_move"
@export var sfx_ok: String = "ui_ok"
@export var sfx_back: String = "ui_move"
