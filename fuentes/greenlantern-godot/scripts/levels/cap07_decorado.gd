extends RefCounted
## Decorado y piezas de juego del Capítulo 7 (Korugar, fuera de la capital). Las usa cap07.gd.
## Mismo lenguaje que cap06_decorado.gd (acero azulado, carmín y ámbar), pero sin la fachada
## amable: aquí no llega nadie que tenga que creerse nada.
##
## Marcadores de posición: lo que se dibuja aquí tiene su ilustración pedida en
## docs/ENCARGOS_CAP7.md. Los fondos `assets/art/korugar/periferia.png` y `prision.png`
## sustituyen al dibujo en cuanto existan.

const K := preload("res://scripts/levels/cap06_decorado.gd")
const ARTE := "res://assets/art/korugar/"


# ---------------------------------------------------------------- la vía de servicio

## Periferia industrial: vía elevada con postes, vallado y chimeneas al fondo.
class Periferia extends Node2D:
	const PASO := 520.0
	var t: float = 0.0
	var _fondo: Texture2D = null

	func _ready() -> void:
		if ResourceLoader.exists(ARTE + "periferia.png"):
			_fondo = load(ARTE + "periferia.png")

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	## Para `Ambiente`: farolas de los postes.
	func luces(cx: float) -> Array:
		var l: Array = []
		for i in range(int(floorf((cx - 1300.0) / PASO)), int(ceilf((cx + 1300.0) / PASO)) + 1):
			l.append([i * PASO + 35.0, 110.0, 0.95, Color(1.0, 0.8, 0.55), 470.0, 300.0])
		return l

	func _draw() -> void:
		var cx: float = K.Pinta._cam_x(self)
		if _fondo != null:
			var w: float = _fondo.get_width()
			var bx: float = cx * 0.5 + floorf((cx * 0.5 - 1700.0) / w) * w
			while bx < cx + 1700.0:
				draw_texture(_fondo, Vector2(bx, -_fondo.get_height()))
				bx += w
		else:
			_chimeneas(cx)
		_via(cx)

	## Naves y chimeneas a media distancia: se mueven más despacio que la vía.
	func _chimeneas(cx: float) -> void:
		var par: float = 0.5
		var i0: int = int(floorf((cx * (1.0 - par) - 1800.0) / 620.0))
		for i in range(i0, i0 + 8):
			var x: float = i * 620.0 + cx * par
			var h: float = 170.0 + 40.0 * float(posmod(i * 7, 3))
			K.Pinta.grad(self, Rect2(x, -h, 430, h), Color("#1c222e"), Color("#0e1219"))
			for d in 4:
				draw_colored_polygon(PackedVector2Array([Vector2(x + d * 108.0, -h), Vector2(x + d * 108.0 + 108.0, -h), Vector2(x + d * 108.0, -h - 42.0)]), Color("#232b39"))
			for c in 2:
				var tx: float = x + 90.0 + c * 190.0
				var alto: float = 420.0 + 70.0 * float(posmod(i + c * 2, 3))
				draw_polygon(PackedVector2Array([Vector2(tx - 17, -alto), Vector2(tx + 17, -alto), Vector2(tx + 27, -h), Vector2(tx - 27, -h)]),
					PackedColorArray([Color("#2b3444"), Color("#1a202b"), Color("#10141c"), Color("#1a202b")]))
				draw_circle(Vector2(tx, -alto - 6.0), 5.0, Color(K.CARMIN, 0.3 + 0.7 * float(fmod(t + i * 0.4 + c, 2.0) < 0.35)))
				for s in 4:
					var u: float = fposmod(t * 0.09 + s * 0.25 + c * 0.1, 1.0)
					RigBase.mancha(self, Vector2(tx + 150.0 * u, -alto - 260.0 * u), 26.0 + 80.0 * u, Color(0.36, 0.4, 0.5, 0.16 * (1.0 - u)))

	func _via(cx: float) -> void:
		var x0: float = cx - 1600.0
		# pretil de hormigón y vallado
		K.Pinta.grad(self, Rect2(x0, -92, 3200, 92), K.ACERO_3.darkened(0.2), K.ACERO_1)
		draw_rect(Rect2(x0, -100, 3200, 10), K.ACERO_4.darkened(0.15))
		var i0: int = int(floorf(x0 / 130.0))
		for i in range(i0, i0 + 26):
			var x: float = i * 130.0
			draw_line(Vector2(x, -92), Vector2(x, -6), Color(0, 0, 0, 0.35), 3.0)
			draw_line(Vector2(x, -218), Vector2(x, -100), K.ACERO_2, 6.0)
			draw_line(Vector2(x, -218), Vector2(x + 22, -240), K.ACERO_2, 5.0)
		for y: float in [-206.0, -170.0, -134.0]:
			draw_line(Vector2(x0, y), Vector2(x0 + 3200.0, y), Color(K.ACERO_4, 0.5), 2.0)
		# postes con cable: dan el ritmo de la persecución
		var p0: int = int(floorf(x0 / PASO))
		for i in range(p0, p0 + 8):
			var px: float = i * PASO
			K.Pinta.grad(self, Rect2(px - 9, -560, 18, 560), K.ACERO_4.darkened(0.1), K.ACERO_1)
			draw_line(Vector2(px - 84, -540), Vector2(px + 84, -540), K.ACERO_3, 9.0)
			for s: float in [-70.0, 70.0]:
				var hilo := PackedVector2Array()
				for k in 9:
					var u: float = k / 8.0
					hilo.append(Vector2(px + s + PASO * u, -532.0 + 74.0 * sin(u * PI)))
				draw_polyline(hilo, Color(0.03, 0.04, 0.06, 0.9), 3.0, true)
			draw_rect(Rect2(px + 12, -470, 46, 8), Color(1.0, 0.85, 0.66, 0.8))
			RigBase.mancha(self, Vector2(px + 35, -462), 58.0, Color(1.0, 0.78, 0.52, 0.22))
			draw_polygon(PackedVector2Array([Vector2(px + 14, -462), Vector2(px + 56, -462), Vector2(px + 170, -6), Vector2(px - 100, -6)]),
				PackedColorArray([Color(1.0, 0.8, 0.55, 0.12), Color(1.0, 0.8, 0.55, 0.12), Color(1.0, 0.8, 0.55, 0.0), Color(1.0, 0.8, 0.55, 0.0)]))


## Transporte de detenidos. Hal lo sigue de lejos: lleva un foco atrás que barre la vía. Es un
## ojo más de la `Vigilancia.Red`, pero no se puede apagar: si se para, se acaba la pista.
class Convoy extends Vigilancia.Ojo:
	## Detenidos: vecino, hacia dónde mira, manos en la reja cercanía (1 = pegado a los
	## barrotes) y cuánto se corre para que un barrote no le tape la cara.
	const PRESOS := [[3, -1, 2, 1.0, 0.0], [5, 1, 0, 0.88, 5.0], [1, -1, 1, 1.0, 0.0], [0, -1, 0, 0.92, 4.0]]
	const MANGA := {1: Color("#3d5a80"), 3: Color("#5d626b")}
	const PAUSA := 2.8
	var destino: float = 6000.0
	var vel: float = 230.0
	var paradas: Array = []         # x de cada control de la vía
	var hechas: int = 0
	var ultima: float = 1100.0      # desde aquí se reanuda si algo sale mal
	var llegado: bool = false
	var _espera: float = 0.0

	func _ready() -> void:
		shadow_r = 150.0
		apertura = 0.27
		alcance = 760.0
		rumbo = PI
		super()

	func is_target() -> bool:
		return false

	func pide_gancho() -> bool:
		return false

	func take_hit(_info: Dictionary) -> bool:
		return false

	func pulled(_por: Actor) -> void:
		pass

	func box() -> Array:
		return [wx - 210.0, wx + 210.0, wz, 60.0, alt, alt + 210.0]

	func foco() -> Vector2:
		return Vector2(wx - 214.0, Actor.screen_y(wz, alt + 190.0))

	func reinicia() -> void:
		super()
		if llegado:
			return
		wx = ultima
		_espera = 1.0

	func parado() -> bool:
		return _espera > 0.0

	func _mueve(delta: float) -> void:
		# parado barre toda la vía; en marcha, solo lo que deja atrás
		var amplio: float = 0.42 if parado() else 0.2
		rumbo = PI - 0.12 - amplio * sin(_t * (1.5 if parado() else 1.0))
		if llegado:
			return
		if _espera > 0.0:
			_espera -= delta
			return
		wx = minf(destino, wx + vel * delta)
		if hechas < paradas.size() and wx >= float(paradas[hechas]):
			ultima = wx
			hechas += 1
			_espera = PAUSA
		if wx >= destino:
			llegado = true

	func _draw() -> void:
		super()
		_haz()
		var y: float = -34.0 + 4.0 * sin(_t * 2.6)
		for s: float in [-150.0, 0.0, 150.0]:
			RigBase.mancha(self, Vector2(s, y + 26.0), 46.0, Color(0.5, 0.72, 1.0, 0.42))
			draw_rect(Rect2(s - 44, y + 8, 88, 16), K.ACERO_0)
		# caja ciega con respiraderos y cabina
		var caja := PackedVector2Array([Vector2(-214, y), Vector2(-214, y - 176), Vector2(-196, y - 190), Vector2(96, y - 190), Vector2(96, y)])
		draw_polygon(caja, PackedColorArray([K.ACERO_1, K.ACERO_3, K.ACERO_4, K.ACERO_3, K.ACERO_1]))
		draw_polygon(PackedVector2Array([Vector2(100, y), Vector2(100, y - 158), Vector2(160, y - 152), Vector2(210, y - 86), Vector2(222, y)]),
			PackedColorArray([K.ACERO_1, K.ACERO_3, K.ACERO_3, K.ACERO_2, K.ACERO_1]))
		draw_polygon(PackedVector2Array([Vector2(118, y - 138), Vector2(156, y - 134), Vector2(194, y - 84), Vector2(118, y - 84)]),
			PackedColorArray([Color("#4d6a8f"), Color("#2a3b52"), Color("#121a25"), Color("#1b2736")]))
		_chapa(y)
		for k in 4:
			_reja(Rect2(-190.0 + k * 71.0, y - 162, 58, 66), k)
		draw_rect(Rect2(-214, y - 74, 310, 10), Color(K.CARMIN, 0.85))
		K.Pinta.emblema(self, Vector2(60, y - 40), 20.0, Color(1.0, 0.86, 0.84, 0.75))
		draw_circle(Vector2(-206, y - 160), 8.0, Color(Vigilancia.ROJO if viendo else Vigilancia.AMBAR, 0.95))

	## Juntas, remaches y filo de luz de la caja; brillo en la luna de la cabina.
	func _chapa(y: float) -> void:
		draw_line(Vector2(-194, y - 187), Vector2(94, y - 187), Color(K.LUZ, 0.4), 2.0)
		for k in 3:
			var x: float = -125.5 + k * 71.0
			draw_line(Vector2(x, y - 182), Vector2(x, y - 78), Color(0, 0, 0, 0.35), 2.0)
			draw_line(Vector2(x + 2.0, y - 182), Vector2(x + 2.0, y - 78), Color(1, 1, 1, 0.07), 1.0)
		for k in 12:   # hasta el emblema
			draw_circle(Vector2(-204.0 + k * 21.0, y - 56), 1.8, Color(K.LUZ, 0.28))
		draw_line(Vector2(-214, y - 14), Vector2(96, y - 14), Color(0, 0, 0, 0.4), 3.0)
		draw_rect(Rect2(108, y - 72, 60, 58), Color(0, 0, 0, 0.3), false, 2.0)
		draw_rect(Rect2(148, y - 48, 12, 4), Color(K.LUZ, 0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(126, y - 137), Vector2(142, y - 135), Vector2(132, y - 84), Vector2(120, y - 84), Vector2(120, y - 106)]), Color(0.9, 0.96, 1.0, 0.16))

	## Ventanuco enrejado con un detenido. Cada uno a lo suyo: agarrado a los barrotes, con una mano
	## o apartado al fondo.
	func _reja(r: Rect2, k: int) -> void:
		var quien: int = PRESOS[k][0]
		var mira: int = PRESOS[k][1]
		var manos: int = PRESOS[k][2]
		var fondo: float = PRESOS[k][3]
		draw_rect(r.grow(5.0), K.ACERO_1)
		K.Pinta.grad(self, r, Color("#4a5058"), Color("#0c0e13"))
		var vaiven: float = PRESOS[k][4] + 1.2 * sin(_t * 0.7 + k * 1.9)
		Comensales.asomado(self, Vector2(r.get_center().x + vaiven, r.end.y), mira, quien, 0.85 * fondo, Color(0.84 * fondo, 0.8 * fondo, 0.86 * fondo), 88.0)
		for m in manos:   # antebrazos, por detrás de la reja
			var p := _agarre(r, m)
			var codo := Vector2(lerpf(p.x, r.get_center().x, 0.3), r.end.y - 3.0)
			draw_line(p, codo, Color("#0f1218"), 12.0, true)
			draw_line(p, codo, MANGA[quien], 9.0, true)
			draw_line(p + Vector2(-2, 0), codo + Vector2(-2, 0), (MANGA[quien] as Color).lightened(0.2), 2.0, true)
		# el marco come sombra por arriba y los barrotes, delante
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + 16), r.position + Vector2(0, 16)]),
			PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0)]))
		for b in 4:
			var x: float = r.position.x + 7.0 + b * 14.6
			draw_rect(Rect2(x + 2.0, r.position.y, 2.5, r.size.y), Color(0, 0, 0, 0.35))
			draw_rect(Rect2(x - 2.0, r.position.y, 4, r.size.y), K.ACERO_3)
			draw_rect(Rect2(x - 2.0, r.position.y, 1.4, r.size.y), Color(K.LUZ, 0.55))
		for m in manos:
			_puno(_agarre(r, m), 1.0 if m == 0 else -1.0)
		draw_rect(r.grow(2.0), K.ACERO_4, false, 4.0)
		draw_rect(Rect2(r.position.x - 5, r.end.y + 1, r.size.x + 10, 5), K.ACERO_2)

	func _agarre(r: Rect2, m: int) -> Vector2:
		return Vector2(r.position.x + (50.8 if m == 0 else 7.0), r.position.y + 38.0 + 5.0 * m)

	## Mano cerrada sobre un barrote: cuatro dedos y el pulgar.
	func _puno(c: Vector2, lado: float) -> void:
		var piel: Color = KorugarBase.KOR_SKIN.darkened(0.12)
		for d in 4:
			var p := c + Vector2(-0.6 * lado, -7.0 + d * 4.4)
			draw_line(p - Vector2(4.4, 0), p + Vector2(4.4, 0.6), Color("#1a0d12"), 6.0, true)
		for d in 4:
			var p := c + Vector2(-0.6 * lado, -7.0 + d * 4.4)
			draw_line(p - Vector2(3.4, 0), p + Vector2(3.4, 0.6), piel.darkened(0.07 * d), 3.6, true)
			draw_circle(p + Vector2(3.6 * lado, 0.3), 1.9, piel.darkened(0.07 * d))
			draw_line(p + Vector2(-3.0, -1.0), p + Vector2(2.0, -0.6), piel.lightened(0.22), 1.0, true)


# ---------------------------------------------------------------- interiores

## Taller textil cerrado: donde se reúne la resistencia. Telares tapados y una sola lámpara.
class Taller extends K.Sala:
	func _init() -> void:
		arriba = Color("#0c0c10")
		abajo = Color("#2c2a2e")
		tira = Color(1.0, 0.74, 0.46, 0.7)

	func _vano(x: float, i: int) -> void:
		match posmod(i, 3):
			0:  # ventanales tapiados con tablas: entra una rendija de luz
				draw_rect(Rect2(x + 90, -600, 360, 300), Color("#14161c"))
				for k in 6:
					draw_rect(Rect2(x + 84, -596.0 + k * 50.0, 372, 42), Color("#3a312c").darkened(0.08 * float(k % 3)))
				draw_rect(Rect2(x + 90, -404, 360, 5), Color(0.72, 0.82, 1.0, 0.4))
			1:  # telar bajo una lona
				draw_colored_polygon(PackedVector2Array([Vector2(x + 96, -18), Vector2(x + 112, -196), Vector2(x + 190, -238), Vector2(x + 356, -230), Vector2(x + 436, -184), Vector2(x + 452, -18)]), Color("#56514c"))
				for k in 5:
					draw_line(Vector2(x + 140.0 + k * 66.0, -210.0 + 7.0 * float(k % 2)), Vector2(x + 128.0 + k * 72.0, -20), Color(0, 0, 0, 0.24), 5.0, true)
				draw_line(Vector2(x + 112, -196), Vector2(x + 190, -238), Color(1.0, 0.86, 0.7, 0.2), 3.0, true)
			2:  # rollos de tela: el color que ya no se ve en la calle
				for f in 3:
					draw_rect(Rect2(x + 86, -110.0 - f * 104.0, 368, 9), Color("#4a3c33"))
					for k in 6:
						var c: Color = [Color("#7a4149"), Color("#48606a"), Color("#8a7350")][posmod(k + f * 2 + i, 3)]
						K.Pinta.grad(self, Rect2(x + 98.0 + k * 58.0, -170.0 - f * 104.0, 48, 60), c, c.darkened(0.45))
						draw_circle(Vector2(x + 122.0 + k * 58.0, -170.0 - f * 104.0), 24.0, c.lightened(0.06))
						draw_circle(Vector2(x + 122.0 + k * 58.0, -170.0 - f * 104.0), 7.0, Color("#241c1a"))
		if posmod(i, 2) == 1:
			var l := Vector2(x + VANO * 0.5, -470.0)
			draw_line(Vector2(l.x, -900), l, Color("#17161a"), 4.0)
			draw_colored_polygon(PackedVector2Array([l + Vector2(-12, -10), l + Vector2(12, -10), l + Vector2(46, 18), l + Vector2(-46, 18)]), Color("#2a2628"))
			RigBase.mancha(self, l + Vector2(0, 26), 170.0, Color(1.0, 0.72, 0.42, 0.22))
			draw_polygon(PackedVector2Array([l + Vector2(-42, 18), l + Vector2(42, 18), Vector2(l.x + 270, -8), Vector2(l.x - 270, -8)]),
				PackedColorArray([Color(1.0, 0.76, 0.46, 0.2), Color(1.0, 0.76, 0.46, 0.2), Color(1.0, 0.76, 0.46, 0.0), Color(1.0, 0.76, 0.46, 0.0)]))


## Cocina de la hermana de Katma: la mesa sigue puesta para tres.
class Cocina extends K.Sala:
	const MESA_X := 1180.0

	func _init() -> void:
		arriba = Color("#100e12")
		abajo = Color("#3a3031")
		tira = Color(1.0, 0.76, 0.5, 0.0)

	func _vano(x: float, i: int) -> void:
		if posmod(i, 2) == 0:
			# ventana a la calle: la luz de la patrulla pasa cada pocos segundos
			var r := Rect2(x + 130, -470, 280, 220)
			draw_rect(r.grow(14.0), Color("#4a3a34"))
			K.Pinta.grad(self, r, Color("#121a2a"), Color("#36303c"))
			for k in 5:
				var h: float = 60.0 + 34.0 * float(posmod(k * 3 + i, 4))
				draw_rect(Rect2(r.position.x + k * 56.0, r.end.y - h, 50, h), Color("#1a2130"))
				draw_rect(Rect2(r.position.x + 14.0 + k * 56.0, r.end.y - h + 16.0, 9, 12), Color(1.0, 0.86, 0.62, 0.6))
			var barre: float = fposmod(t * 0.16 + i * 0.2, 1.0)
			if barre < 0.3:
				draw_rect(Rect2(r.position.x + r.size.x * barre / 0.3 - 30.0, r.position.y, 40, r.size.y).intersection(r), Color(0.8, 0.88, 1.0, 0.14))
			draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color("#4a3a34"), 9.0)
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(r.get_center().x + s * 168, -494), Vector2(r.get_center().x + s * 92, -494), Vector2(r.get_center().x + s * 128, -240), Vector2(r.get_center().x + s * 176, -240)]), Color("#7b4a4a"))
		else:
			# alacena
			K.Pinta.grad(self, Rect2(x + 110, -196, 330, 178), Color("#6a5144"), Color("#3a2b25"))
			for k in 3:
				draw_rect(Rect2(x + 122.0 + k * 106.0, -180, 96, 150), Color(0, 0, 0, 0.18))
				draw_circle(Vector2(x + 206.0 + k * 106.0, -104), 5.0, Color("#c8a87a"))
			draw_rect(Rect2(x + 100, -208, 350, 14), Color("#8a6a55"))
			for f in 2:
				draw_rect(Rect2(x + 110, -330.0 - f * 92.0, 330, 9), Color("#6a5144"))
				for k in 7:
					var hh: float = 26.0 + 9.0 * float(posmod(k * 5 + f, 3))
					K.Pinta.grad(self, Rect2(x + 122.0 + k * 45.0, -330.0 - f * 92.0 - hh, 30, hh), Color("#a08a78"), Color("#6a5548"))

	func _encima(_x0: float, _x1: float) -> void:
		# lámpara sobre la mesa
		var l := Vector2(MESA_X, -452.0)
		draw_line(Vector2(l.x, -900), l, Color("#1a1618"), 4.0)
		draw_colored_polygon(PackedVector2Array([l + Vector2(-20, -12), l + Vector2(20, -12), l + Vector2(74, 26), l + Vector2(-74, 26)]), Color("#8a4a40"))
		RigBase.mancha(self, l + Vector2(0, 34), 250.0, Color(1.0, 0.74, 0.44, 0.3))
		draw_polygon(PackedVector2Array([l + Vector2(-68, 26), l + Vector2(68, 26), Vector2(l.x + 360, -4), Vector2(l.x - 360, -4)]),
			PackedColorArray([Color(1.0, 0.78, 0.5, 0.2), Color(1.0, 0.78, 0.5, 0.2), Color(1.0, 0.78, 0.5, 0.0), Color(1.0, 0.78, 0.5, 0.0)]))


## La mesa, delante de la pared: tres platos, uno boca abajo para que no coja polvo.
class Mesa extends Actor:
	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func _draw() -> void:
		for s: float in [-150.0, 136.0]:
			draw_rect(Rect2(s, -92, 16, 92), Color("#4a362c"))
		K.Pinta.grad(self, Rect2(-184, -108, 368, 20), Color("#94705a"), Color("#6a4e3e"))
		for k in 3:
			var c := Vector2(-112.0 + k * 112.0, -112.0)
			draw_set_transform(c, 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, 38.0, Color("#d8cbb8") if k < 2 else Color("#b6a894"))
			draw_circle(Vector2.ZERO, 25.0, Color("#c3b5a0") if k < 2 else Color("#a29480"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Galería de celdas. En los vanos de `huecos` va un pabellón (`Pabellon`).
class Galeria extends K.Sala:
	var huecos: Array = []
	var alarma: float = 0.0
	var _pared: Texture2D = null

	func _init() -> void:
		arriba = Color("#080b11")
		abajo = Color("#1e2531")
		if ResourceLoader.exists(ARTE + "prision.png"):
			_pared = load(ARTE + "prision.png")

	func _vano(x: float, i: int) -> void:
		if huecos.has(i):
			K.Pinta.grad(self, Rect2(x + 40, -410, 460, 392), Color("#05070b"), Color("#12161e"))
			draw_rect(Rect2(x + 40, -418, 460, 12), K.ACERO_4.darkened(0.2))
			# literas al fondo
			for f in 2:
				draw_rect(Rect2(x + 74, -140.0 - f * 104.0, 392, 12), K.ACERO_2)
				draw_rect(Rect2(x + 80, -152.0 - f * 104.0, 380, 12), Color("#3a3a40"))
			return
		if _pared != null:
			draw_texture_rect(_pared, Rect2(x + 30, -720, 480, 702), false)
			return
		for k in 2:
			var r := Rect2(x + 62.0 + k * 222.0, -306, 194, 288)
			draw_rect(r.grow(9.0), K.ACERO_0)
			K.Pinta.grad(self, r, K.ACERO_3.darkened(0.12), K.ACERO_1)
			for l: float in [0.36, 0.7]:
				draw_line(Vector2(r.position.x, r.position.y + r.size.y * l), Vector2(r.end.x, r.position.y + r.size.y * l), Color(0, 0, 0, 0.45), 4.0)
			# mirilla, número y piloto: verde no hay ninguno
			draw_rect(Rect2(r.position.x + 60, r.position.y + 42, 74, 16), Color(K.LUZ, 0.34 if posmod(i * 3 + k, 4) != 1 else 0.06))
			draw_string(K.LETRA, r.position + Vector2(52, 176), "%03d" % posmod(i * 34 + k * 17 + 121, 412), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(K.LUZ, 0.2))
			draw_circle(Vector2(r.end.x - 20, r.position.y + 24), 5.0, Color(K.CARMIN, 0.9))
		# galería superior con barandilla
		draw_rect(Rect2(x, -372, VANO, 16), K.ACERO_2)
		draw_line(Vector2(x, -452), Vector2(x + VANO, -452), K.ACERO_3, 6.0)
		for k2 in 7:
			draw_line(Vector2(x + 38.0 + k2 * 78.0, -452), Vector2(x + 38.0 + k2 * 78.0, -372), K.ACERO_2, 4.0)
		for k3 in 2:
			draw_rect(Rect2(x + 74.0 + k3 * 222.0, -668, 170, 206), Color(0, 0, 0, 0.32))
			draw_rect(Rect2(x + 124.0 + k3 * 222.0, -628, 70, 14), Color(K.LUZ, 0.2))

	func _encima(x0: float, x1: float) -> void:
		if alarma > 0.0:
			draw_rect(Rect2(x0, -1600, x1 - x0, 1600), Color(K.CARMIN, 0.13 * alarma * (0.5 + 0.5 * sin(t * 6.0))))


## Reja de un pabellón: se abre hacia arriba. Delante de los detenidos, detrás de Hal.
class Reja extends Actor:
	var abierta: float = 0.0
	var abre: bool = false
	var hallado: bool = false       # el anillo ya sabe quién hay dentro
	var numero: int = 1
	var _k: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func _process(delta: float) -> void:
		abierta = move_toward(abierta, 1.0 if abre else 0.0, delta * 1.3)
		_k = move_toward(_k, 1.0 if hallado else 0.0, delta * 1.6)
		sync_pos()

	func _draw() -> void:
		var luz: Color = K.VERDE if abre else K.AMBAR.lerp(K.VERDE, _k * 0.4)
		for s: float in [-1.0, 1.0]:
			K.Pinta.grad(self, Rect2(s * 238.0 - 18, -430, 36, 430), K.ACERO_4.darkened(0.15), K.ACERO_1)
		K.Pinta.grad(self, Rect2(-256, -478, 512, 56), K.ACERO_3, K.ACERO_2)
		draw_string(K.LETRA, Vector2(-26, -436), "P%d" % numero, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.95, 0.92, 0.45 + 0.5 * _k))
		draw_rect(Rect2(-256, -424, 512, 5), Color(luz, 0.9))
		var sube: float = 410.0 * smoothstep(0.0, 1.0, abierta)
		if sube > 404.0:
			return
		for i in 12:
			var x: float = -214.0 + i * 39.0
			draw_line(Vector2(x, -422), Vector2(x, -sube), K.ACERO_4, 9.0)
			draw_line(Vector2(x - 2, -422), Vector2(x - 2, -sube), Color(K.LUZ, 0.35), 2.0)
		for y: float in [-300.0, -130.0]:
			if y < -sube:
				draw_rect(Rect2(-220, y, 440, 12), K.ACERO_2)


## Salida: túnel de carga abierto por la gente de la resistencia.
class Salida extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		if Hub.a_la_vista(self, position.x, 1300.0):
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-190, -420, 380, 402), K.ACERO_0)
		K.Pinta.grad(self, Rect2(-166, -396, 332, 378), Color("#070a0c"), Color("#1c2a25"))
		RigBase.mancha(self, Vector2(0, -150), 240.0, Color(1.0, 0.8, 0.52, 0.2 + 0.03 * sin(t * 3.0)))
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(s * 178, -410), Vector2(s * 178, -18), Color(K.VERDE, 0.7), 5.0)
		for k in 3:
			var u: float = fposmod(t * 0.7 + k / 3.0, 1.0)
			var x: float = lerpf(-110.0, 90.0, u)
			draw_polyline(PackedVector2Array([Vector2(x - 16, -470), Vector2(x + 8, -450), Vector2(x - 16, -430)]), Color(K.VERDE, sin(u * PI)), 7.0, true)


## Cajas de carga dentro del túnel: tras ellas se esconde Katma mientras Hal despeja la galería.
class Cajas extends Actor:
	func _ready() -> void:
		shadow_r = 70.0
		sync_pos()

	func _draw() -> void:
		super()
		_caja(Rect2(-74, -84, 148, 84))
		_caja(Rect2(14, -132, 62, 48))

	func _caja(r: Rect2) -> void:
		K.Pinta.grad(self, r, K.ACERO_3, K.ACERO_1)
		draw_rect(r, K.ACERO_0, false, 3.0)
		draw_line(r.position + Vector2(2, 2), Vector2(r.end.x - 2, r.position.y + 2), Color(K.LUZ, 0.4), 2.0)
		for s: float in [0.2, 0.8]:
			draw_rect(Rect2(r.position.x + r.size.x * s - 4.0, r.position.y, 8, r.size.y), Color(0, 0, 0, 0.28))
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.42, r.size.x, 6), Color(K.CARMIN, 0.75))


## Archivo central: las órdenes originales. Una bóveda alta, sin una mota de polvo.
class ArchivoCentral extends K.Sala:
	var leidas: float = 0.0         # 0..1: lo copiado vira a verde

	func _init() -> void:
		arriba = Color("#070a10")
		abajo = Color("#222b3a")

	func _vano(x: float, i: int) -> void:
		# nichos de cristal: cada lámina es un año
		draw_arc(Vector2(x + VANO * 0.5, -560), 200.0, PI, TAU, 36, K.ACERO_3, 14.0, true)
		K.Pinta.grad(self, Rect2(x + 70, -560, 400, 542), Color("#0d121b"), Color("#1a212d"))
		for k in 5:
			var r := Rect2(x + 92.0 + k * 74.0, -516, 56, 470)
			var c: Color = K.LUZ.lerp(K.VERDE, clampf(leidas * 1.3 - 0.06 * float(posmod(i * 5 + k, 5)), 0.0, 1.0))
			K.Pinta.grad(self, r, Color(c, 0.2), Color(c, 0.05))
			draw_rect(r, Color(c, 0.3), false, 2.0)
			for f in 15:
				var w: float = 14.0 + 7.0 * float(posmod(k * 7 + f * 3 + i, 4))
				draw_rect(Rect2(r.position.x + 9, r.position.y + 18.0 + f * 29.0, w, 4), Color(c, 0.4 + 0.2 * sin(t * 1.3 + f + k)))
			# firma al pie, igual en todas
			draw_polyline(PackedVector2Array([Vector2(r.position.x + 10, -64), Vector2(r.position.x + 20, -76), Vector2(r.position.x + 28, -60), Vector2(r.position.x + 46, -72)]), Color(K.CARMIN, 0.9), 2.5, true)
		if posmod(i, 3) == 1:
			K.Pinta.emblema(self, Vector2(x + VANO * 0.5, -640), 44.0, Color(K.CARMIN, 0.75))


## Patio de armas del general: gradas de mando y estandartes. Detrás, la capital.
class Patio extends Node2D:
	const TRIBUNA_X := 2480.0
	const TRIBUNA_ALT := 300.0
	var alarma: float = 0.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	## Para `Ambiente`: focos entre estandartes y el resplandor de la tribuna.
	func luces(cx: float) -> Array:
		var l: Array = [[TRIBUNA_X, 230.0, 0.7 + 0.3 * alarma, K.CARMIN, 0.0, 0.0]]
		for i in range(int(floorf((cx - 1300.0) / 450.0)), int(ceilf((cx + 1300.0) / 450.0)) + 1):
			l.append([i * 450.0, 90.0, 0.7, K.LUZ, 0.0, 0.0])
		return l

	func _draw() -> void:
		var cx: float = K.Pinta._cam_x(self)
		K.Pinta.grad(self, Rect2(cx - 1600.0, -286, 3200, 286), K.ACERO_3.darkened(0.12), K.ACERO_1)
		draw_rect(Rect2(cx - 1600.0, -300, 3200, 16), K.ACERO_4)
		draw_rect(Rect2(cx - 1600.0, -278, 3200, 4), Color(K.CARMIN, 0.6))
		var i0: int = int(floorf((cx - 1600.0) / 450.0))
		for i in range(i0, i0 + 9):
			var x: float = i * 450.0
			draw_polygon(PackedVector2Array([Vector2(x - 26, -286), Vector2(x + 26, -286), Vector2(x + 40, 0), Vector2(x - 40, 0)]), PackedColorArray([K.ACERO_4.darkened(0.1), K.ACERO_2, K.ACERO_0, K.ACERO_1]))
			draw_rect(Rect2(x + 96, -196, 260, 5), Color(K.LUZ, 0.22))
			_estandarte(Vector2(x + 225.0, -640.0), i)
		_tribuna()

	func _estandarte(p: Vector2, i: int) -> void:
		draw_line(p + Vector2(-74, 0), p + Vector2(74, 0), K.ACERO_3, 8.0)
		draw_line(p + Vector2(0, 0), p + Vector2(0, 360), K.ACERO_2, 7.0)
		var v: float = 7.0 * sin(t * 1.3 + i)
		draw_polygon(PackedVector2Array([p + Vector2(-60, 6), p + Vector2(60, 6), p + Vector2(60 + v, 250), p + Vector2(v, 290), p + Vector2(-60 + v, 250)]),
			PackedColorArray([Color("#7a1622"), Color("#6a121d"), Color("#3a0a11"), Color("#2c080d"), Color("#430c14")]))
		K.Pinta.emblema(self, p + Vector2(v * 0.4, 120), 34.0, Color(1.0, 0.87, 0.85, 0.7))

	func _tribuna() -> void:
		var x: float = TRIBUNA_X
		var y: float = -TRIBUNA_ALT
		draw_polygon(PackedVector2Array([Vector2(x - 190, y), Vector2(x + 190, y), Vector2(x + 250, 0), Vector2(x - 250, 0)]), PackedColorArray([K.ACERO_4, K.ACERO_3, K.ACERO_0, K.ACERO_1]))
		draw_rect(Rect2(x - 214, y - 12, 428, 20), K.ACERO_4)
		draw_rect(Rect2(x - 214, y + 10, 428, 5), K.CARMIN)
		K.Pinta.emblema(self, Vector2(x, y + 130), 58.0, Color(K.CARMIN, 0.6 + 0.3 * alarma * sin(t * 6.0)))


# ---------------------------------------------------------------- piezas de juego

## Grupo de detenidos: encerrado hasta que se abre su reja y después camina con Hal. Se agacha
## durante una alarma. Los ojos de la `Vigilancia.Red` también lo ven a él.
class Detenidos extends K.Colaboradores:
	var idx: int = 0
	var encerrado: bool = true
	var hallado: bool = false
	var silencio: bool = true       # nadie se ha enterado de esta fuga
	var alarma: bool = false

	func _process(delta: float) -> void:
		cubiertos = encerrado or alarma
		barra = not encerrado and (alarma or hp < max_hp)
		super(delta)


## Cerrojo de un pabellón. La ESPADA y el gancho lo abren sin ruido; a golpes también cede, pero
## se entera toda la galería. `on_abre(en_silencio)`.
class Cerrojo extends Actor:
	const AGUANTE := 24.0
	var activo: bool = false
	var abierto: bool = false
	var hp: float = AGUANTE
	var on_abre: Callable = Callable()
	var _flash: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		shadow_r = 26.0
		sync_pos()

	func is_target() -> bool:
		return activo and not abierto

	func pide_gancho() -> bool:
		return is_target()

	func box() -> Array:
		return [wx - 48.0, wx + 48.0, wz, 80.0, alt, alt + 180.0]

	func altura_gancho() -> float:
		return 112.0 * depth_scale()

	func take_hit(info: Dictionary) -> bool:
		if not is_target():
			return false
		var c: int = int(info.get("c", -1))
		if c == Entorno.ESPADA or (c == Entorno.GANCHO and bool(info.get("heavy", false))):
			abre(true)
			return true
		hp -= float(info.get("dmg", 8.0))
		_flash = 1.0
		level.burst("spark", wx, wz, 112.0, K.AMBAR, 0.9)
		Sfx.play("block", -4.0, 0.08)
		if hp <= 0.0:
			abre(false)
		return true

	func pulled(_por: Actor) -> void:
		if is_target():
			abre(true)

	func abre(en_silencio: bool) -> void:
		if abierto:
			return
		abierto = true
		level.targets.erase(self)
		level.burst("ring" if en_silencio else "boom", wx, wz, 112.0, K.VERDE if en_silencio else K.AMBAR, 1.0)
		Sfx.play("ui_ok" if en_silencio else "explode", -6.0, 0.0, 0.7 if en_silencio else 1.2)
		if on_abre.is_valid():
			on_abre.call(en_silencio)

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 5.0)
		sync_pos()

	func _draw() -> void:
		super()
		var c: Color = K.VERDE if abierto else (K.AMBAR if activo else K.CARMIN)
		K.Pinta.grad(self, Rect2(-15, -86, 30, 86), K.ACERO_3, K.ACERO_0)
		draw_rect(Rect2(-36, -150, 72, 72), K.ACERO_1.lerp(Color.WHITE, _flash * 0.6))
		draw_rect(Rect2(-36, -150, 72, 72), Color(c, 0.85), false, 4.0)
		# candado: cerrado o abierto, sin letras
		draw_rect(Rect2(-15, -116, 30, 24), Color(c, 0.95))
		draw_arc(Vector2(9.0 if abierto else 0.0, -118), 11.0, PI, TAU, 14, Color(c, 0.95), 5.0, true)
		if activo and not abierto:
			var k: float = 0.5 + 0.5 * sin(_t * 5.0)
			draw_arc(Vector2(0, -114), 58.0 + 6.0 * k, 0.0, TAU, 36, Color(c, 0.25 + 0.35 * k), 3.0, true)


