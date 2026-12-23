class_name DronKorugar
extends RefCounted
## Dibujo por piezas de los drones de Korugar: el de combate (`Drone`) y el de vigilancia
## (`Vigilancia.Dron`). Acero y carmín, sin amarillo. Piezas de herramientas/dron_piezas.py.
## Solo dibuja: ni la caja de golpe ni el movimiento pasan por aquí.

const LUZ := Color(1.0, 0.34, 0.26)
const TINTE := Color(0.9, 0.94, 1.0)        # la luz fría de la ciudad
const ROTULA := Vector2(20.0, 14.0)         # del cañón, desde el centro
const BOCA := 36.0                          # de la rótula a la boca


## Una pieza con su primera ancla en `pos`. `base` es la postura del dron entero.
static func pon(ci: CanvasItem, base: Transform2D, parte: String, pos: Vector2, ang: float = 0.0, esc: float = 1.0, col: Color = TINTE) -> void:
	var t: Texture2D = RigBase.sprite(PiezasDron.CARPETA + parte + ".png")
	if t == null:
		return
	var a: Array = PiezasDron.ANCLAS[parte]
	# la segunda ancla está a una distancia conocida en unidades: de ahí sale la escala del PNG
	var k: float = esc * float(MEDIDA[parte]) / (a[0] as Vector2).distance_to(a[1])
	ci.draw_set_transform_matrix(base * Transform2D(ang, Vector2(k, k), 0.0, pos))
	ci.draw_texture(t, -(a[0] as Vector2), col)


const MEDIDA := {"casco": 20.0, "casco__luz": 20.0, "turbina": 12.0, "canon": 36.0, "vigia": 20.0, "foco": 10.0}


## Chorro de la tobera: cono que se apaga hacia abajo y tiembla.
static func chorro(ci: CanvasItem, base: Transform2D, pos: Vector2, ang: float, esc: float, fuerza: float, t: float) -> void:
	if fuerza <= 0.01:
		return
	ci.draw_set_transform_matrix(base * Transform2D(ang, Vector2(esc, esc), 0.0, pos))
	var l: float = (26.0 + 5.0 * sin(t * 31.0) + 3.0 * sin(t * 53.0)) * (0.6 + 0.5 * fuerza)
	for q: Array in [[8.4, l, 0.5], [4.4, l * 0.62, 0.8]]:
		var w: float = q[0]
		var c := Color(LUZ.lerp(Color(1.0, 0.86, 0.8), 0.0 if w > 5.0 else 0.6), float(q[2]) * minf(fuerza, 1.0))
		ci.draw_polygon(PackedVector2Array([Vector2(-w, 16.0), Vector2(w, 16.0), Vector2(w * 0.35, 16.0 + float(q[1])), Vector2(-w * 0.35, 16.0 + float(q[1]))]),
			PackedColorArray([c, c, Color(c, 0.0), Color(c, 0.0)]))
	RigBase.mancha(ci, Vector2(0.0, 18.0), 15.0, Color(LUZ, 0.32 * minf(fuerza, 1.0)))


## Postura: `lado` 1 mira a la derecha; `incl` inclina el morro hacia donde vuela.
static func postura(lado: float, incl: float, sube: float = 0.0) -> Transform2D:
	return Transform2D(incl, Vector2(0.0, sube)) * Transform2D(0.0, Vector2(lado, 1.0), 0.0, Vector2.ZERO)


## `e`: lado, incl, punteria (rad, + abajo), carga 0..1, retro 0..1, golpe 0..1, luz 0..1, alfa, t.
static func combate(ci: CanvasItem, e: Dictionary) -> void:
	var t: float = e["t"]
	var luz: float = e["luz"]
	var a: float = e["alfa"]
	var carga: float = e["carga"]
	var base: Transform2D = postura(e["lado"], e["incl"], sin(t * 2.6) * 2.5 * luz)
	var g: float = 1.0 + 1.4 * float(e["golpe"])
	var col := Color(TINTE.r * g, TINTE.g * g, TINTE.b * g, a)
	var lejos := Color(col.r * 0.52, col.g * 0.54, col.b * 0.6, a)
	# las góndolas giran contra la inclinación: el empuje sigue hacia abajo
	var gon: float = -float(e["incl"]) * float(e["lado"]) * 0.8
	chorro(ci, base, Vector2(7.0, -13.0), gon, 0.72, 0.5 * luz * a, t + 1.7)
	pon(ci, base, "turbina", Vector2(7.0, -13.0), gon, 0.8, lejos)
	var ap: float = e["punteria"]
	pon(ci, base, "canon", ROTULA - Vector2.from_angle(ap) * 5.0 * float(e["retro"]), ap, 1.0, col)
	pon(ci, base, "casco", Vector2.ZERO, 0.0, 1.0, col)
	var ojo: float = clampf(0.72 + 0.1 * sin(t * 3.0) + 0.4 * carga * (0.5 + 0.5 * sin(t * 34.0)), 0.0, 1.0) * luz * a
	pon(ci, base, "casco__luz", Vector2.ZERO, 0.0, 1.0, Color(1, 1, 1, ojo))
	chorro(ci, base, Vector2(-11.0, -4.0), gon, 0.84, 0.9 * luz * a, t)
	pon(ci, base, "turbina", Vector2(-11.0, -4.0), gon, 0.9, col)
	ci.draw_set_transform_matrix(base)
	RigBase.mancha(ci, Vector2(33.0, -2.0), 20.0 + 10.0 * carga, Color(LUZ, (0.26 + 0.34 * carga) * luz * a))
	if carga > 0.02:   # aviso: la boca se carga antes de disparar
		RigBase.mancha(ci, ROTULA + Vector2.from_angle(ap) * BOCA, 7.0 + 15.0 * carga, Color(1.0, 0.5, 0.42, 0.85 * carga * a))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Dron de vigilancia: el foco mira a `rumbo` (en pantalla) y toma el color del haz.
static func vigilancia(ci: CanvasItem, incl: float, rumbo: float, haz: Color, luz: float, golpe: float, t: float) -> void:
	var base: Transform2D = postura(1.0, incl)
	var g: float = (0.62 + 0.38 * luz) * (1.0 + 1.2 * golpe)
	var col := Color(TINTE.r * g, TINTE.g * g, TINTE.b * g)
	pon(ci, base, "foco", Vector2(0.0, 13.0), rumbo - incl, 1.0, col)
	ci.draw_set_transform_matrix(base)
	RigBase.mancha(ci, Vector2(0.0, 13.0) + Vector2.from_angle(rumbo - incl) * 12.0, 13.0, Color(haz, 0.9 * luz))
	pon(ci, base, "vigia", Vector2.ZERO, 0.0, 1.0, col)
	for s: float in [-1.0, 1.0]:
		var p := Vector2(49.0 * s, -4.0)
		chorro(ci, base, p, -incl * 0.8, 0.6, 0.7 * luz, t + s)
		pon(ci, base, "turbina", p, -incl * 0.8, 0.68, col)
	ci.draw_set_transform_matrix(base)
	var b: float = pow(maxf(0.0, sin(t * 2.4)), 6.0) * luz   # baliza de la antena
	RigBase.mancha(ci, Vector2(10.0, -38.0), 7.0, Color(LUZ, 0.25 * luz + 0.75 * b))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
