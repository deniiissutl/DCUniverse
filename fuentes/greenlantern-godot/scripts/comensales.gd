class_name Comensales
extends RefCounted
## Clientes de los comedores de Korugar y vecinos asomados a la ventana: los seis de `VecinoRig` ya
## montados en una hoja (`guion=reparto solo=comensales`, con ventana). Columnas: las personas y, al
## final, la mesa y el taburete vacío. Filas: come, bebe, espera cabizbajo y de pie.

const HOJA := "res://assets/art/vecinos/comensales.png"
const CELDA := Operadores.CELDA
const UNIDADES := Operadores.UNIDADES
const ORIGEN := Operadores.ORIGEN
const SUELO := Operadores.SUELO
const FILAS := 4
const PIERNAS := {"l_hip": 1.52, "l_knee": 1.5, "r_hip": 1.44, "r_knee": 1.62, "drop": 0.0}
const POSES := [
	{"lean": 0.16, "head": 0.24, "l_sh": 0.6, "l_el": 0.86, "r_sh": 0.5, "r_el": 1.02},
	{"lean": 0.04, "head": 0.02, "l_sh": 0.5, "l_el": 0.96, "r_sh": 0.86, "r_el": 2.2},
	{"lean": 0.2, "head": 0.34, "l_sh": 0.46, "l_el": 1.0, "r_sh": 0.38, "r_el": 1.1},
]
const MESA_X := 56.0          # de la pelvis de cada comensal al centro de la mesa
## Busto dentro de la celda de pie, en unidades desde la pelvis.
const BUSTO := Rect2(-34.0, -122.0, 68.0, 66.0)


## Una mesa con dos comensales enfrentados; `a` y `b`, quién se sienta (< 0: taburete vacío).
static func mesa(ci: CanvasItem, pie: Vector2, a: int, b: int, t: float, esc: float, luz: Color) -> void:
	var tex: Texture2D = RigBase.sprite(HOJA)
	if tex == null:
		return
	var n: int = VecinoRig.GENTE.size()
	var r := Rect2(-ORIGEN, Vector2(UNIDADES, UNIDADES))
	for lado: Array in [[a, 1], [b, -1]]:
		var quien: int = lado[0]
		var mira: int = lado[1]
		var o := pie + Vector2(-MESA_X * mira, -SUELO) * esc
		ci.draw_set_transform(o, 0.0, Vector2(esc * mira, esc))
		ci.draw_texture_rect_region(tex, r, _celda(n, 1) if quien < 0 else _celda(quien % n, gesto(t, quien * 3 + mira)), luz)
	ci.draw_set_transform(pie - Vector2(0.0, SUELO * esc), 0.0, Vector2(esc, esc))
	ci.draw_texture_rect_region(tex, r, _celda(n, 0), luz)
	ci.draw_set_transform(Vector2.ZERO)


## Busto de un vecino que asoma: `pie` es el centro del alféizar; `alto`, cuánto cuerpo se ve.
static func asomado(ci: CanvasItem, pie: Vector2, mira: int, quien: int, esc: float, luz: Color, alto: float = BUSTO.size.y) -> void:
	var tex: Texture2D = RigBase.sprite(HOJA)
	if tex == null:
		return
	var k: float = CELDA / UNIDADES
	var c: Rect2 = _celda(quien % VecinoRig.GENTE.size(), 3)
	ci.draw_set_transform(pie, 0.0, Vector2(esc * mira, esc))
	ci.draw_texture_rect_region(tex, Rect2(BUSTO.position.x, -alto, BUSTO.size.x, alto),
		Rect2(c.position + (ORIGEN + BUSTO.position) * k, Vector2(BUSTO.size.x, alto) * k), luz)
	ci.draw_set_transform(Vector2.ZERO)


static func _celda(col: int, fila: int) -> Rect2:
	return Rect2(col * CELDA, fila * CELDA, CELDA, CELDA)


## Comen sin hablar: cuchara, un trago y la vista en el plato.
static func gesto(t: float, h: int) -> int:
	var f: float = fposmod(t * 0.09 + h * 0.173, 1.0)
	if f < 0.16:
		return 1
	return 2 if f > 0.66 else 0
