class_name EnygmaSignal
extends RefCounted
## Rostro de Edward Nygma en la señal pirata (pantallas del museo y monitores
## de la guarida). Retrato holográfico neo-noir: silueta rellena casi negra,
## contorno de neón verde Enygma con resplandor por capas, bombín ladeado,
## antifaz con ojos encendidos, sonrisa torcida, solapas del traje, líneas de
## barrido y algún fallo de señal ocasional. Todo en coordenadas locales de
## un rostro de ~170 px de alto (escala s = 1), centrado en «c».

const GREEN := Color("#00FF66")
const INK := Color(0.012, 0.04, 0.026)

## Contorno de la cara: sienes, pómulos marcados y mentón afilado.
const HEAD := [
	Vector2(-38, -34), Vector2(-41, -12), Vector2(-39, 10), Vector2(-33, 30), Vector2(-22, 50),
	Vector2(-9, 63), Vector2(2, 66), Vector2(13, 61), Vector2(25, 48), Vector2(34, 29),
	Vector2(40, 9), Vector2(42, -12), Vector2(39, -34),
]
## Copa del bombín (sobre la base del ala, y = -38).
const CROWN := [
	Vector2(-43, -38), Vector2(-46, -58), Vector2(-42, -78), Vector2(-30, -93), Vector2(-12, -100),
	Vector2(8, -101), Vector2(27, -95), Vector2(40, -81), Vector2(45, -61), Vector2(43, -38),
]
## Ala del bombín: lente fina con los extremos curvados hacia arriba.
const BRIM := [
	Vector2(-80, -47), Vector2(-60, -41), Vector2(-30, -38), Vector2(0, -37), Vector2(30, -38),
	Vector2(60, -41), Vector2(80, -47), Vector2(76, -40), Vector2(56, -32), Vector2(28, -29),
	Vector2(0, -28), Vector2(-28, -29), Vector2(-56, -32), Vector2(-76, -40),
]
## Antifaz de dominó con las puntas afiladas.
const MASK := [
	Vector2(-46, -13), Vector2(-32, -20), Vector2(-14, -17), Vector2(0, -11), Vector2(14, -17),
	Vector2(32, -20), Vector2(46, -13), Vector2(37, 1), Vector2(16, 4), Vector2(0, -2),
	Vector2(-16, 4), Vector2(-37, 1),
]
const EYE_L := [Vector2(-31, -9), Vector2(-14, -11), Vector2(-12, -5), Vector2(-28, -3)]
const EYE_R := [Vector2(31, -9), Vector2(14, -11), Vector2(12, -5), Vector2(28, -3)]
## Hombros y solapas del traje (se cortan en y = 112).
const SUIT := [
	Vector2(-16, 64), Vector2(-60, 80), Vector2(-104, 96), Vector2(-118, 112), Vector2(118, 112),
	Vector2(104, 96), Vector2(60, 80), Vector2(16, 64), Vector2(2, 70),
]


## Dibuja el rostro en «ci». t = tiempo (anima la sonrisa, el barrido y los
## fallos de señal); alpha atenúa todo el conjunto.
static func draw_face(ci: CanvasItem, c: Vector2, s: float, t: float, alpha: float = 1.0) -> void:
	# parpadeo leve de la señal y fallo breve cada ~3,7 s
	var flick: float = 0.92 + 0.08 * sin(t * 23.0) * sin(t * 7.3)
	var glitch: bool = fposmod(t, 3.7) < 0.12
	var a: float = alpha * flick
	var tilt: float = -0.09

	# halo de la proyección
	for i in 5:
		ci.draw_circle(c + Vector2(0, -10) * s, (112.0 - i * 18.0) * s, Color(GREEN.r, GREEN.g, GREEN.b, 0.018 * a))

	# traje: relleno oscuro y solapas en neón tenue
	var suit: PackedVector2Array = _pts(SUIT, c, s, 0.0)
	ci.draw_colored_polygon(suit, Color(INK.r, INK.g, INK.b, 0.92 * alpha))
	_glow_line(ci, _pts([Vector2(-118, 112), Vector2(-104, 96), Vector2(-60, 80), Vector2(-16, 64)], c, s, 0.0), s, a * 0.55)
	_glow_line(ci, _pts([Vector2(118, 112), Vector2(104, 96), Vector2(60, 80), Vector2(16, 64)], c, s, 0.0), s, a * 0.55)
	_glow_line(ci, _pts([Vector2(-16, 64), Vector2(-30, 86), Vector2(-14, 112)], c, s, 0.0), s, a * 0.45)
	_glow_line(ci, _pts([Vector2(16, 64), Vector2(30, 86), Vector2(14, 112)], c, s, 0.0), s, a * 0.45)
	# corbata
	ci.draw_colored_polygon(_pts([Vector2(-6, 68), Vector2(6, 68), Vector2(9, 112), Vector2(-9, 112)], c, s, 0.0), Color(GREEN.r, GREEN.g, GREEN.b, 0.22 * a))

	# cara: relleno casi negro, luz lateral y contorno de neón
	var head: PackedVector2Array = _pts(HEAD, c, s, 0.0)
	ci.draw_colored_polygon(head, Color(INK.r, INK.g, INK.b, 0.95 * alpha))
	ci.draw_colored_polygon(_pts([Vector2(8, -34), Vector2(39, -34), Vector2(42, -12), Vector2(40, 9), Vector2(34, 29), Vector2(25, 48), Vector2(13, 61), Vector2(14, 30), Vector2(20, 6)], c, s, 0.0), Color(GREEN.r, GREEN.g, GREEN.b, 0.07 * a))
	_glow_line(ci, _closed(head), s, a)
	# pómulo, nariz y sombra del mentón
	_glow_line(ci, _pts([Vector2(-31, 18), Vector2(-20, 30), Vector2(-17, 40)], c, s, 0.0), s, a * 0.35)
	_glow_line(ci, _pts([Vector2(3, 2), Vector2(7, 20), Vector2(1, 23)], c, s, 0.0), s, a * 0.5)

	# antifaz y ojos encendidos
	var mask: PackedVector2Array = _pts(MASK, c, s, 0.0)
	ci.draw_colored_polygon(mask, Color(0.0, 0.0, 0.0, 0.9 * alpha))
	_glow_line(ci, _closed(mask), s, a * 0.85)
	for eye in [EYE_L, EYE_R]:
		var ep: PackedVector2Array = _pts(eye, c, s, 0.0)
		ci.draw_colored_polygon(ep, Color(0.75, 1.0, 0.85, 0.95 * a))
		_glow_line(ci, _closed(ep), s * 0.8, a * 0.8)

	# sonrisa torcida (sube hacia la derecha)
	var sm: float = 2.5 * sin(t * 2.2)
	_glow_line(ci, _pts([Vector2(-17, 37), Vector2(-5, 41), Vector2(9, 39 + sm * 0.3), Vector2(21, 31 - sm * 0.4), Vector2(26, 25 - sm * 0.5)], c, s, 0.0), s, a)

	# bombín ladeado: copa, cinta y ala
	var crown: PackedVector2Array = _pts(CROWN, c, s, tilt)
	ci.draw_colored_polygon(crown, Color(INK.r, INK.g, INK.b, 0.97 * alpha))
	ci.draw_colored_polygon(_pts([Vector2(-44, -50), Vector2(44, -50), Vector2(43, -38), Vector2(-43, -38)], c, s, tilt), Color(GREEN.r, GREEN.g, GREEN.b, 0.28 * a))
	ci.draw_colored_polygon(_pts([Vector2(-30, -90), Vector2(-12, -97), Vector2(-26, -70), Vector2(-38, -62)], c, s, tilt), Color(GREEN.r, GREEN.g, GREEN.b, 0.08 * a))
	_glow_line(ci, _closed(crown), s, a)
	var brim: PackedVector2Array = _pts(BRIM, c, s, tilt)
	ci.draw_colored_polygon(brim, Color(INK.r, INK.g, INK.b, 0.98 * alpha))
	_glow_line(ci, _closed(brim), s, a)

	# líneas de barrido de la proyección sobre todo el busto
	var top: float = c.y - 104.0 * s
	var bot: float = c.y + 112.0 * s
	var step: float = maxf(3.0, 4.0 * s)
	var y: float = top + fposmod(t * 30.0 * s, step)
	while y < bot:
		ci.draw_line(Vector2(c.x - 120.0 * s, y), Vector2(c.x + 120.0 * s, y), Color(0, 0, 0, 0.18 * alpha), maxf(1.0, s * 0.8))
		y += step
	# banda de barrido brillante que recorre el rostro
	var band_y: float = lerpf(top, bot, fposmod(t * 0.35, 1.0))
	ci.draw_rect(Rect2(c.x - 120.0 * s, band_y, 240.0 * s, 6.0 * s), Color(GREEN.r, GREEN.g, GREEN.b, 0.05 * a))

	# fallo de señal: fantasma desplazado y franjas cortadas
	if glitch:
		var off := Vector2(7.0 * s, 0)
		ci.draw_polyline(_closed(_pts(HEAD, c + off, s, 0.0)), Color(0.55, 0.9, 1.0, 0.35 * alpha), maxf(1.0, 1.4 * s), true)
		ci.draw_polyline(_closed(_pts(BRIM, c - off, s, tilt)), Color(1.0, 0.3, 0.4, 0.25 * alpha), maxf(1.0, 1.4 * s), true)
		for k in 3:
			var gy: float = lerpf(top, bot, fposmod(t * 13.0 + k * 0.37, 1.0))
			ci.draw_rect(Rect2(c.x - 130.0 * s + (k - 1) * 9.0 * s, gy, 260.0 * s, 3.0 * s), Color(GREEN.r, GREEN.g, GREEN.b, 0.22 * alpha))


static func _pts(src: Array, c: Vector2, s: float, rot: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	# el bombín gira sobre la base del ala
	var pivot := Vector2(0, -38)
	for p in src:
		var v: Vector2 = p
		if rot != 0.0:
			v = pivot + (v - pivot).rotated(rot)
		out.append(c + v * s)
	return out


static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out


## Trazo de neón: tres pasadas (resplandor ancho, medio y núcleo brillante).
static func _glow_line(ci: CanvasItem, p: PackedVector2Array, s: float, a: float) -> void:
	var w: float = maxf(1.0, 1.6 * s)
	ci.draw_polyline(p, Color(GREEN.r, GREEN.g, GREEN.b, 0.07 * a), w * 5.0, true)
	ci.draw_polyline(p, Color(GREEN.r, GREEN.g, GREEN.b, 0.22 * a), w * 2.4, true)
	ci.draw_polyline(p, Color(0.7, 1.0, 0.82, 0.9 * a), w, true)
