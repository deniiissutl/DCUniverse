class_name Operadores
extends RefCounted
## Operadores del centro de coordinación de Oa: los Linternas de `LinternaRig` sentados ante su consola,
## ya montados en una sola hoja (`guion=reparto solo=operadores`), para que llenar la sala cueste dos
## imágenes por puesto. Columnas: las especies y, al final, la consola y la silla vacía. Filas: gestos.

const HOJA := "res://assets/art/cuerpo/operadores.png"
const CELDA := 256
const UNIDADES := 200.0                   # lo que mide una celda en unidades del esqueleto
const ORIGEN := Vector2(80.0, 146.0)      # pelvis dentro de la celda
const SUELO := 48.0                       # de la pelvis al suelo
const POSES := [
	{"lean": 0.14, "head": 0.08, "l_sh": 0.86, "l_el": 0.62, "r_sh": 0.5, "r_el": 0.96, "l_hip": 1.54, "l_knee": 1.46, "r_hip": 1.48, "r_knee": 1.62, "drop": 0.0},
	{"lean": 0.12, "head": 0.12, "l_sh": 0.72, "l_el": 0.7, "r_sh": 0.7, "r_el": 0.72, "l_hip": 1.54, "l_knee": 1.46, "r_hip": 1.48, "r_knee": 1.62, "drop": 0.0},
	{"lean": -0.06, "head": -0.3, "l_sh": 0.8, "l_el": 0.8, "r_sh": 0.3, "r_el": 1.0, "l_hip": 1.54, "l_knee": 1.46, "r_hip": 1.48, "r_knee": 1.62, "drop": 0.0},
]


## Dibuja un puesto en `ci`: `pie` es el suelo bajo la silla; `mira`, 1 o -1. `quien` < 0: silla vacía.
static func puesto(ci: CanvasItem, pie: Vector2, mira: int, quien: int, gesto: int, esc: float, luz: Color) -> void:
	var t: Texture2D = RigBase.sprite(HOJA)
	if t == null:
		return
	var n: int = LinternaRig.ESPECIES.size()
	ci.draw_set_transform(pie - Vector2(0.0, SUELO * esc), 0.0, Vector2(esc * mira, esc))
	var r := Rect2(-ORIGEN, Vector2(UNIDADES, UNIDADES))
	if quien < 0:
		ci.draw_texture_rect_region(t, r, _celda(n, 1), luz)
	else:
		ci.draw_texture_rect_region(t, r, _celda(quien % n, gesto), luz)
	ci.draw_texture_rect_region(t, r, _celda(n, 0), luz)
	ci.draw_set_transform(Vector2.ZERO)


static func _celda(col: int, fila: int) -> Rect2:
	return Rect2(col * CELDA, fila * CELDA, CELDA, CELDA)


## Qué hace el operador `h` en el instante `t`: teclea a ratos, para y de vez en cuando mira al mapa.
static func gesto(t: float, h: int) -> int:
	if fmod(t * 0.11 + h * 0.137, 1.0) < 0.22:
		return 2
	if fmod(t * 0.45 + h * 0.31, 1.0) < 0.6:
		return int(t * 5.0 + h) % 2
	return 0
