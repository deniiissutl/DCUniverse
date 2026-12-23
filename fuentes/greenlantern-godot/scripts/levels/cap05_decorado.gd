extends RefCounted
## Decorado y piezas propias del Capítulo 5 (lo usa `cap05.gd`; el prólogo está en `cap05_flashback.gd`). Arte vectorial y PNG que ya
## estaban en el proyecto; ninguna cara se dibuja aquí: los personajes son sus rigs de siempre.
##   Rocas        · campo de asteroides con profundidad (parallax)
##   Estacion     · estación comercial del sector y su tráfico
##   Baliza       · baliza de navegación (en rumbo o a la deriva)
##   Pista        · plataforma de patrullaje de Oa
##   SalaEntreno  · centro de entrenamiento
##   Laboratorio  · laboratorios
##   Cabina       · interior de la nave civil (pasaje o sala de máquinas)
##   Barandilla   · terraza de Oa
##   Disco        · blanco de luz que Sinestro lanza a Hal
##   Apoyo · Exclusa · Recuerdo · Resto: asteroide de amarre, salida de la nave, Abin Sur en
##                  luz y restos a la deriva

const VERDE := Color(0.5, 1.0, 0.7)


static func _cam_x(n: CanvasItem) -> float:
	var c := n.get_viewport().get_camera_2d()
	return c.get_screen_center_position().x if c != null else 960.0


## Campo de asteroides en tres planos. Solo dibuja los que caben en pantalla.
class Rocas extends Node2D:
	var length: float = 6000.0
	var densidad: float = 1.0
	var delante: bool = false        # plano cercano, por delante de Hal
	var _r: Array = []
	var _t: float = 0.0

	func _ready() -> void:
		var g := RandomNumberGenerator.new()
		g.seed = 2814 + int(delante)
		var n: int = int(length / 260.0 * densidad * (0.6 if Game.perf() >= 2 else 1.0))
		for i in n:
			var par: float = 1.35 if delante else [0.35, 0.55, 0.78][i % 3]
			# las cercanas solo por los bordes del cuadro: en el centro taparían aros y objetivos
			var y: float = g.randf_range(-820.0, 190.0)
			if delante:
				y = g.randf_range(-900.0, -720.0) if g.randf() < 0.5 else g.randf_range(190.0, 300.0)
			_r.append({"x": g.randf_range(-600.0, length + 600.0), "y": y, "par": par,
				"r": g.randf_range(20.0, 74.0) * (0.55 + par), "s": g.randi() % 9999, "v": g.randf_range(-0.12, 0.12), "d": g.randf() * TAU})
		_r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["par"] < b["par"])

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = get_viewport().get_camera_2d().get_screen_center_position().x
		for a: Dictionary in _r:
			var par: float = a["par"]
			var x: float = float(a["x"]) + (cx - length * 0.5) * (1.0 - par)
			if absf(x - cx) > 1450.0:
				continue
			var y: float = float(a["y"]) + sin(_t * 0.25 + float(a["d"])) * 16.0
			var tono: Color = Color(0.5, 0.47, 0.48).lerp(Color(0.16, 0.24, 0.27), clampf(1.0 - par, 0.0, 0.75))
			if delante:
				tono = Color(0.13, 0.13, 0.15)
			Rescate.roca(self, Vector2(x, y), a["r"], a["s"], _t * float(a["v"]) + float(a["d"]), tono, Game.perf() >= 1 or par < 0.5)


## Estación comercial: eje con dos anillos habitados, muelles, contenedores y tráfico.
class Estacion extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var metal := Color(0.2, 0.24, 0.28)
		var claro := Color(0.42, 0.5, 0.56)
		var luz := Color(1.0, 0.85, 0.55)
		RigBase.mancha(self, Vector2(0, -300), 900.0, Color(0.4, 0.75, 0.9, 0.1))
		# mitad trasera de los anillos
		for e: Array in [[-170.0, 520.0, 118.0], [90.0, 640.0, 146.0]]:
			_anillo(Vector2(float(e[0]), -300), float(e[1]), float(e[2]), PI, TAU, metal.darkened(0.45), claro.darkened(0.5), luz, 0.35)
		# eje
		draw_rect(Rect2(-620, -352, 1240, 104), metal)
		draw_primitive(PackedVector2Array([Vector2(-620, -352), Vector2(620, -352), Vector2(620, -318), Vector2(-620, -318)]),
			PackedColorArray([claro, claro, metal, metal]), PackedVector2Array())
		for i in 15:
			draw_line(Vector2(-590.0 + i * 84.0, -352), Vector2(-590.0 + i * 84.0, -248), Color(0, 0, 0, 0.35), 3.0)
			if posmod(i * 7 + int(t * 0.5), 5) != 0:
				draw_rect(Rect2(-572.0 + i * 84.0, -306, 40, 12), Color(luz, 0.85))
		# torre de control y antena
		draw_colored_polygon(PackedVector2Array([Vector2(-60, -352), Vector2(80, -352), Vector2(52, -520), Vector2(-32, -520)]), metal)
		draw_rect(Rect2(-46, -506, 112, 26), Color(0.55, 0.95, 1.0, 0.75))
		draw_line(Vector2(10, -520), Vector2(10, -640), claro, 6.0)
		draw_circle(Vector2(10, -644), 8.0, Color(1.0, 0.35, 0.3, 0.4 + 0.6 * float(fmod(t, 1.4) < 0.7)))
		# muelles con contenedores de colores apagados
		for lado: float in [-1.0, 1.0]:
			draw_rect(Rect2(lado * 620.0 - (0.0 if lado > 0.0 else 210.0), -322, 210, 44), metal.lightened(0.05))
			for i in 4:
				var c: Color = [Color(0.55, 0.3, 0.22), Color(0.25, 0.42, 0.5), Color(0.55, 0.48, 0.25), Color(0.32, 0.45, 0.33)][i]
				var bx: float = lado * (640.0 + i * 50.0) - 21.0
				draw_rect(Rect2(bx, -364.0 - 40.0 * float(i % 2), 42, 40), c)
				draw_rect(Rect2(bx, -278, 42, 40), c.darkened(0.25))
			draw_circle(Vector2(lado * 836.0, -300), 9.0, Color(0.4, 1.0, 0.6, 0.5 + 0.5 * sin(t * 4.0 + lado)))
		# mitad delantera de los anillos y radios
		for e2: Array in [[-170.0, 520.0, 118.0], [90.0, 640.0, 146.0]]:
			var c0 := Vector2(float(e2[0]), -300)
			for k in 4:
				var a: float = t * 0.12 + k * PI * 0.5
				var q: Vector2 = c0 + Vector2(cos(a) * float(e2[2]), sin(a) * float(e2[1]) * 0.5)
				draw_line(c0, q, metal.lightened(0.04) if sin(a) > 0.0 else metal.darkened(0.3), 12.0, true)
			_anillo(c0, float(e2[1]), float(e2[2]), 0.0, PI, metal, claro, luz, 0.9)
		# tráfico: cargueros que llegan y salen despacio
		for i in 5:
			var dir: float = 1.0 if i % 2 == 0 else -1.0
			var k: float = fposmod(t * (0.018 + i * 0.004) + i * 0.23, 1.0)
			var p := Vector2(dir * lerpf(-1900.0, 1900.0, k), -620.0 + i * 118.0)
			_carguero(p, dir, 0.5 + 0.12 * float(i % 3))

	## Anillo visto casi de canto: `rx` es su alto y `ry` su ancho en pantalla.
	func _anillo(c: Vector2, rx: float, ry: float, a0: float, a1: float, metal: Color, claro: Color, luz: Color, va: float) -> void:
		var pts := PackedVector2Array()
		for i in 33:
			var a: float = lerpf(a0, a1, i / 32.0) - PI * 0.5
			pts.append(c + Vector2(cos(a) * ry, sin(a) * rx * 0.5))
		draw_polyline(pts, metal, 44.0, true)
		draw_polyline(pts, Color(claro, 0.5), 5.0, true)
		for i in range(1, 32):
			if posmod(i * 5, 7) != 0:
				draw_circle(pts[i], 4.5, Color(luz, va))

	func _carguero(p: Vector2, dir: float, s: float) -> void:
		draw_set_transform(p, 0.0, Vector2(dir * s, s))
		draw_colored_polygon(PackedVector2Array([Vector2(-90, -18), Vector2(60, -20), Vector2(96, 0), Vector2(60, 20), Vector2(-90, 18)]), Color(0.27, 0.31, 0.35))
		for i in 3:
			draw_rect(Rect2(-76.0 + i * 40.0, -34, 34, 16), [Color(0.5, 0.3, 0.2), Color(0.24, 0.4, 0.46), Color(0.5, 0.45, 0.26)][i])
		draw_rect(Rect2(52, -8, 22, 9), Color(0.7, 0.95, 1.0, 0.8))
		RigBase.mancha(self, Vector2(-104, 0), 34.0, Color(0.5, 0.85, 1.0, 0.5))
		draw_circle(Vector2(-94, 0), 8.0, Color(0.85, 0.97, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Baliza de navegación. `en_rumbo` = false: ámbar, cabecea y parpadea fuera de compás.
## Con `sitio` (x, altura) es la descolocada: el GANCHO la lleva allí; los golpes solo la zarandean.
class Baliza extends Actor:
	var en_rumbo: bool = true
	var sitio := Vector2.INF
	var on_golpe: Callable = Callable()
	var t: float = 0.0
	var sacudida: float = 0.0
	var _viaje: bool = false

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func is_target() -> bool:
		return not en_rumbo and not _viaje

	func box() -> Array:
		return [wx - 90.0, wx + 90.0, wz, 170.0, alt - 60.0, alt + 90.0]

	## Marca para Hal: aquí el golpe fuerte lanza el gancho sin elegir PLATAFORMA.
	func pide_gancho() -> bool:
		return true

	func take_hit(info: Dictionary) -> bool:
		if not is_target() or int(info.get("c", -1)) == Entorno.GANCHO:
			return false
		sacudida = 1.0
		if on_golpe.is_valid():
			on_golpe.call()
		return true

	func pulled(_por: Actor) -> void:
		if not is_target():
			return
		_viaje = true
		var tw := create_tween()
		tw.set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "wx", sitio.x, 1.3)
		tw.tween_property(self, "alt", sitio.y, 1.3)
		tw.chain().tween_callback(_encaja)

	func _encaja() -> void:
		en_rumbo = true
		level.burst("ring", wx, wz, alt, VERDE, 1.6)
		Sfx.play("ui_ok", -4.0, 0.0, 0.9)

	func _process(delta: float) -> void:
		t += delta
		sacudida = maxf(0.0, sacudida - delta * 1.5)
		sync_pos()

	func _draw() -> void:
		var c: Color = Color(0.5, 1.0, 0.7) if en_rumbo else Color(1.0, 0.68, 0.3)
		var a: float = 0.0 if en_rumbo else 0.35 + sin(t * 1.3) * 0.22 + sin(t * 30.0) * 0.2 * sacudida
		var on: bool = fmod(t, 1.6) < 0.8 if en_rumbo else fmod(t * 1.7, 1.0) < 0.3 + 0.3 * sin(t * 2.3)
		draw_set_transform(Vector2(0, sin(t * 1.2) * 8.0), a, Vector2.ONE)
		for s: float in [-1.0, 1.0]:
			draw_rect(Rect2(s * 78.0 - 44.0, -26, 88, 52), Color(0.09, 0.15, 0.24))
			for i in 3:
				draw_line(Vector2(s * 78.0 - 44.0 + i * 30.0, -26), Vector2(s * 78.0 - 44.0 + i * 30.0, 26), Color(0.35, 0.5, 0.65, 0.6), 2.0)
			draw_line(Vector2(s * 20.0, 0), Vector2(s * 36.0, 0), Color(0.5, 0.56, 0.62), 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-22, -44), Vector2(22, -44), Vector2(30, 0), Vector2(22, 44), Vector2(-22, 44), Vector2(-30, 0)]), Color(0.3, 0.35, 0.4))
		draw_colored_polygon(PackedVector2Array([Vector2(-22, -44), Vector2(0, -44), Vector2(0, 44), Vector2(-22, 44), Vector2(-30, 0)]), Color(0.46, 0.53, 0.58))
		draw_line(Vector2(0, -44), Vector2(0, -78), Color(0.5, 0.56, 0.62), 5.0)
		RigBase.mancha(self, Vector2(0, -84), 70.0 if on else 24.0, Color(c, 0.5 if on else 0.15))
		draw_circle(Vector2(0, -84), 10.0, Color(c, 1.0 if on else 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Anillos de despegue de la plataforma. Van en su propia capa, entre el suelo y los personajes.
class Anillos extends Node2D:
	const PISTAS := [1150.0, 1900.0, 2650.0]
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		# pistas: anillos en el suelo con luces que corren hacia dentro
		for j in PISTAS.size():
			var c := Vector2(float(PISTAS[j]), 120.0)
			if not Hub.a_la_vista(self, c.x, 300.0):
				continue
			draw_set_transform(c, 0.0, Vector2(1.0, 0.36))
			draw_circle(Vector2.ZERO, 214.0, Color(0.03, 0.075, 0.06, 0.9))
			draw_arc(Vector2.ZERO, 210.0, 0.0, TAU, 56, Color(0.4, 1.0, 0.62, 0.65), 7.0, true)
			draw_arc(Vector2.ZERO, 150.0, 0.0, TAU, 48, Color(0.4, 1.0, 0.62, 0.25), 3.0, true)
			for i in 16:
				var a: float = i * TAU / 16.0
				var on: float = 0.25 + 0.75 * float(posmod(i + int(t * 7.0) + j * 5, 8) == 0)
				draw_circle(Vector2(cos(a), sin(a)) * 182.0, 8.0, Color(0.7, 1.0, 0.82, on))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Plataforma de patrullaje: mástiles y tablero de salidas.
class Pista extends Node2D:
	const TABLERO := 2280.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		# mástiles con reflectores
		for i in 5:
			var x: float = 720.0 + i * 640.0
			if not Hub.a_la_vista(self, x, 260.0):
				continue
			draw_line(Vector2(x, 0), Vector2(x, -560), Color(0.05, 0.1, 0.085), 18.0)
			draw_line(Vector2(x - 5, 0), Vector2(x - 5, -560), Color(0.18, 0.36, 0.28, 0.7), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 44, -560), Vector2(x + 44, -560), Vector2(x + 26, -592), Vector2(x - 26, -592)]), Color(0.08, 0.15, 0.12))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 40, -558), Vector2(x + 40, -558), Vector2(x + 190, 40), Vector2(x - 190, 40)]), Color(0.55, 1.0, 0.75, 0.035))
			draw_rect(Rect2(x - 38, -562, 76, 6), Color(0.8, 1.0, 0.88, 0.9))
		if Hub.a_la_vista(self, TABLERO, 330.0):
			_tablero(Vector2(TABLERO, -330))

	## Holograma de salidas: sectores del Cuerpo, y el 2814 resaltado.
	func _tablero(c: Vector2) -> void:
		var hc := Color(0.45, 1.0, 0.7)
		draw_rect(Rect2(c + Vector2(-30, 250), Vector2(60, 80)), Color(0.07, 0.13, 0.11))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-24, 250), c + Vector2(24, 250), c + Vector2(250, 130), c + Vector2(-250, 130)]), Color(hc, 0.05))
		draw_rect(Rect2(c + Vector2(-250, -140), Vector2(500, 270)), Color(0.02, 0.09, 0.06, 0.62))
		draw_rect(Rect2(c + Vector2(-250, -140), Vector2(500, 270)), Color(hc, 0.5), false, 3.0)
		for i in 6:
			for k in 3:
				var q: Vector2 = c + Vector2(-206.0 + i * 82.0, -92.0 + k * 86.0)
				var mio: bool = i == 3 and k == 1
				var v: float = 0.25 + 0.25 * sin(t * 1.4 + i * 1.9 + k * 2.7)
				draw_circle(q, 7.0 if not mio else 13.0, Color(hc, v + (0.5 if mio else 0.1)))
				if mio:
					draw_arc(q, 24.0 + 6.0 * sin(t * 3.0), 0.0, TAU, 24, Color(0.85, 1.0, 0.92, 0.9), 3.0, true)
				if i < 5:
					draw_line(q, q + Vector2(82.0, 0.0), Color(hc, 0.12), 2.0)
				if k < 2:
					draw_line(q, q + Vector2(0.0, 86.0), Color(hc, 0.12), 2.0)


## Muro interior de Oa: columnas, bóveda y luz de zócalo. Base de entrenamiento y laboratorio.
class SalaOa extends Node2D:
	const VANO := 520.0
	var length: float = 3200.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = get_viewport().get_camera_2d().get_screen_center_position().x
		var x0: float = cx - 1500.0
		var x1: float = cx + 1500.0
		var alto := Color(0.022, 0.05, 0.048)
		var bajo := Color(0.085, 0.165, 0.145)
		draw_rect(Rect2(x0, -1500, x1 - x0, 700), alto)
		draw_primitive(PackedVector2Array([Vector2(x0, -800), Vector2(x1, -800), Vector2(x1, 0), Vector2(x0, 0)]), PackedColorArray([alto, alto, bajo, bajo]), PackedVector2Array())
		draw_rect(Rect2(x0, -20, x1 - x0, 22), Color(0.03, 0.06, 0.055))
		var i0: int = int(floorf(x0 / VANO))
		var i1: int = int(ceilf(x1 / VANO))
		for i in range(i0, i1 + 1):
			_vano(i * VANO, i)
		for i in range(i0, i1 + 1):
			var x: float = i * VANO
			draw_primitive(PackedVector2Array([Vector2(x - 36, -1500), Vector2(x + 36, -1500), Vector2(x + 36, 0), Vector2(x - 36, 0)]),
				PackedColorArray([Color(0.03, 0.06, 0.055), Color(0.02, 0.04, 0.038), Color(0.05, 0.1, 0.085), Color(0.1, 0.19, 0.16)]), PackedVector2Array())
			draw_rect(Rect2(x - 4, -760, 8, 700), Color(0.45, 1.0, 0.68, 0.32 + 0.12 * sin(t * 1.3 + i)))
			draw_rect(Rect2(x - 52, -44, 104, 44), Color(0.07, 0.13, 0.11))
		_encima(x0, x1)

	## Lo que hay entre dos columnas (`x` = columna izquierda).
	func _vano(_x: float, _i: int) -> void:
		pass

	func _encima(_x0: float, _x1: float) -> void:
		pass

	func perfil_ambiente() -> String:
		return "oa_sala"

	## Para `Ambiente`: la tira de cada columna y la luz cenital de cada vano.
	func luces(cx: float) -> Array:
		var l: Array = []
		for i in range(int(floorf((cx - 1300.0) / VANO)), int(ceilf((cx + 1300.0) / VANO)) + 1):
			l.append([i * VANO, 30.0, 0.9, Color(0.45, 1.0, 0.68), 0.0, 0.0])
			l.append([(i + 0.5) * VANO, 130.0, 0.5, Color(0.72, 1.0, 0.88), 780.0, 460.0])
		return l


class SalaEntreno extends SalaOa:
	func _vano(x: float, i: int) -> void:
		var c := Vector2(x + VANO * 0.5, -500)
		if posmod(i, 2) == 0:
			# ventanal ovalado a la noche de Oa, con la Batería a lo lejos
			draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
			draw_circle(Vector2.ZERO, 168.0, Color(0.012, 0.035, 0.04))
			for s in 14:
				draw_circle(Vector2(-130.0 + float((s * 97 + i * 31) % 260), -120.0 + float((s * 61) % 150)), 1.6, Color(0.8, 1.0, 0.9, 0.6))
			for s2 in 5:
				var h: float = 60.0 + float((s2 * 53 + absi(i) * 29) % 80)
				draw_rect(Rect2(-120.0 + s2 * 52.0, 112.0 - h, 30, h), Color(0.03, 0.09, 0.07))
				draw_rect(Rect2(-108.0 + s2 * 52.0, 122.0 - h, 6, h - 24.0), Color(0.45, 1.0, 0.65, 0.35))
			draw_arc(Vector2.ZERO, 168.0, 0.0, TAU, 48, Color(0.35, 0.8, 0.58, 0.5), 7.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			# estandarte con la linterna del Cuerpo
			draw_colored_polygon(PackedVector2Array([c + Vector2(-92, -230), c + Vector2(92, -230), c + Vector2(92, 170), c + Vector2(0, 226), c + Vector2(-92, 170)]), Color(0.03, 0.2, 0.11))
			draw_polyline(PackedVector2Array([c + Vector2(-92, -230), c + Vector2(-92, 170), c + Vector2(0, 226), c + Vector2(92, 170), c + Vector2(92, -230)]), Color(0.45, 1.0, 0.65, 0.4), 4.0, true)
			draw_circle(c + Vector2(0, -20), 62.0, Color(0.86, 1.0, 0.92, 0.85))
			draw_circle(c + Vector2(0, -20), 38.0, Color(0.03, 0.2, 0.11))
			draw_circle(c + Vector2(0, -20), 20.0, Color(0.86, 1.0, 0.92, 0.85))
			for s3: float in [-1.0, 1.0]:
				draw_line(c + Vector2(-62, -20.0 + s3 * 74.0), c + Vector2(62, -20.0 + s3 * 74.0), Color(0.86, 1.0, 0.92, 0.85), 14.0)

	func _encima(_x0: float, _x1: float) -> void:
		# aros de luz del circuito, colgados de la bóveda y en giro lento
		for i in 4:
			var c := Vector2(900.0 + i * 560.0, -760.0 + 60.0 * sin(t * 0.5 + i))
			draw_set_transform(c, 0.0, Vector2(0.3 + 0.62 * absf(sin(t * 0.35 + i * 0.8)), 1.0))
			draw_arc(Vector2.ZERO, 92.0, 0.0, TAU, 40, Color(0.5, 1.0, 0.7, 0.5), 6.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class Laboratorio extends SalaOa:
	func _vano(x: float, i: int) -> void:
		var c := Vector2(x + VANO * 0.5, 0)
		match posmod(i, 3):
			0:  # tanque con una muestra de luz sólida
				draw_rect(Rect2(c + Vector2(-96, -70), Vector2(192, 70)), Color(0.07, 0.13, 0.12))
				draw_rect(Rect2(c + Vector2(-96, -560), Vector2(192, 50)), Color(0.07, 0.13, 0.12))
				draw_primitive(PackedVector2Array([c + Vector2(-80, -510), c + Vector2(80, -510), c + Vector2(80, -70), c + Vector2(-80, -70)]),
					PackedColorArray([Color(0.1, 0.4, 0.28, 0.35), Color(0.1, 0.4, 0.28, 0.35), Color(0.3, 1.0, 0.6, 0.5), Color(0.3, 1.0, 0.6, 0.5)]), PackedVector2Array())
				for b in 6:
					var k: float = fposmod(t * 0.16 + b * 0.171, 1.0)
					draw_circle(c + Vector2(-50.0 + b * 20.0 + 6.0 * sin(t * 2.0 + b), -80.0 - 420.0 * k), 4.0 + b % 3, Color(0.85, 1.0, 0.92, 0.5 * (1.0 - k)))
				var y: float = -290.0 + 14.0 * sin(t * 0.9 + i)
				RigBase.mancha(self, c + Vector2(0, y), 120.0, Color(0.6, 1.0, 0.8, 0.45))
				var lados: int = 4 + posmod(i, 4)
				var pts := PackedVector2Array()
				for s in lados:
					var a: float = t * 0.4 + s * TAU / lados
					pts.append(c + Vector2(cos(a) * 46.0, y + sin(a) * 46.0))
				draw_colored_polygon(pts, Color(0.7, 1.0, 0.85, 0.75))
				draw_line(c + Vector2(-62, -490), c + Vector2(-62, -90), Color(1, 1, 1, 0.16), 10.0)
			1:  # banco de análisis con pantallas de onda
				draw_rect(Rect2(c + Vector2(-170, -96), Vector2(340, 18)), Color(0.16, 0.26, 0.23))
				draw_rect(Rect2(c + Vector2(-150, -78), Vector2(300, 78)), Color(0.05, 0.1, 0.09))
				for p in 2:
					var o: Vector2 = c + Vector2(-166.0 + p * 174.0, -400)
					draw_rect(Rect2(o, Vector2(158, 190)), Color(0.015, 0.06, 0.045))
					draw_rect(Rect2(o, Vector2(158, 190)), Color(0.4, 1.0, 0.66, 0.4), false, 3.0)
					var l := PackedVector2Array()
					for s4 in 24:
						l.append(o + Vector2(10.0 + s4 * 6.0, 95.0 + sin(s4 * (0.5 + p * 0.35) + t * (2.0 + p)) * (18.0 + 26.0 * sin(s4 * 0.21 + t * 0.7))))
					draw_polyline(l, Color(0.6, 1.0, 0.8, 0.85), 3.0, true)
				draw_line(c + Vector2(0, -210), c + Vector2(0, -96), Color(0.1, 0.18, 0.16), 14.0)
				# probetas
				for q in 4:
					draw_rect(Rect2(c + Vector2(-140.0 + q * 26.0, -132), Vector2(14, 36)), [Color(0.4, 1.0, 0.6, 0.7), Color(0.5, 0.85, 1.0, 0.7), Color(1.0, 0.8, 0.45, 0.7), Color(0.85, 0.6, 1.0, 0.7)][q])
			2:  # banco de calibrado: un anillo flota entre dos brazos
				draw_colored_polygon(PackedVector2Array([c + Vector2(-90, 0), c + Vector2(90, 0), c + Vector2(58, -150), c + Vector2(-58, -150)]), Color(0.06, 0.12, 0.105))
				var r0: Vector2 = c + Vector2(0, -262.0 + 8.0 * sin(t * 1.5))
				for s5: float in [-1.0, 1.0]:
					var codo: Vector2 = c + Vector2(s5 * 150.0, -330.0 + 26.0 * sin(t * 0.8 + s5))
					draw_line(c + Vector2(s5 * 52.0, -150), codo, Color(0.2, 0.32, 0.28), 14.0, true)
					draw_line(codo, r0 + Vector2(s5 * 58.0, 0), Color(0.3, 0.45, 0.4), 9.0, true)
					draw_circle(codo, 13.0, Color(0.4, 0.6, 0.52))
					draw_line(r0 + Vector2(s5 * 56.0, 0), r0 + Vector2(s5 * 26.0, 0), Color(0.7, 1.0, 0.85, 0.5 + 0.4 * sin(t * 11.0)), 3.0, true)
				RigBase.mancha(self, r0, 110.0, Color(0.4, 1.0, 0.6, 0.45))
				draw_arc(r0, 24.0, 0.0, TAU, 28, Color(0.72, 1.0, 0.82), 9.0, true)
				draw_circle(r0 + Vector2(0, -26), 11.0, Color(0.9, 1.0, 0.94))


## Interior de la nave civil, escorado: ventanillas con el campo de asteroides girando fuera.
## `maquinas` = true: sala de máquinas (tuberías, reactor y paneles).
class Cabina extends Node2D:
	var length: float = 3000.0
	var maquinas: bool = false
	var giro: float = 1.0
	var t: float = 0.0

	func perfil_ambiente() -> String:
		return "nave"

	## Para `Ambiente`: ventanillas (o paneles) y la emergencia del techo, que late.
	func luces(cx: float) -> Array:
		var l: Array = []
		var late: float = 0.55 + 0.35 * sin(t * 3.4)
		for i in range(int(floorf((cx - 1300.0) / 640.0)), int(ceilf((cx + 1300.0) / 640.0)) + 1):
			l.append([i * 640.0 + 160.0, 110.0, 0.6, Color(1.0, 0.72, 0.44) if maquinas else Color(0.7, 0.84, 1.0), 0.0, 0.0])
			l.append([i * 640.0 + 480.0, 70.0, late, Color(1.0, 0.55, 0.25), 620.0, 380.0])
		return l

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var alto := Color(0.075, 0.085, 0.1) if not maquinas else Color(0.07, 0.065, 0.07)
		var bajo := Color(0.27, 0.3, 0.33) if not maquinas else Color(0.21, 0.19, 0.18)
		draw_rect(Rect2(-900, -1500, length + 1800, 900), alto.darkened(0.45))
		draw_primitive(PackedVector2Array([Vector2(-900, -620), Vector2(length + 900, -620), Vector2(length + 900, 0), Vector2(-900, 0)]), PackedColorArray([alto, alto, bajo, bajo]), PackedVector2Array())
		# techo curvo con conducto de luz de emergencia
		draw_rect(Rect2(-900, -650, length + 1800, 34), Color(0.14, 0.16, 0.18))
		var alarma: float = 0.35 + 0.3 * sin(t * 3.4)
		draw_rect(Rect2(-900, -616, length + 1800, 7), Color(1.0, 0.55, 0.25, alarma))
		# franja verde de la compañía: es la misma nave que se ve desde fuera
		draw_rect(Rect2(-900, -176, length + 1800, 12), Color(0.12, 0.62, 0.38, 0.75))
		draw_rect(Rect2(-900, -30, length + 1800, 12), Color(0.55, 0.68, 0.75, 0.22))
		var x: float = -640.0
		var i: int = 0
		while x < length + 640.0:
			if maquinas:
				_maquina(x, i)
			else:
				_modulo(x, i)
			x += 320.0
			i += 1

	func _modulo(x: float, i: int) -> void:
		var c := Vector2(x + 160, -390)
		# ventanilla: el cielo pasa de lado mientras la nave gira
		draw_circle(c, 96.0, Color(0.3, 0.34, 0.38))
		draw_circle(c, 82.0, Color(0.012, 0.016, 0.035))
		for s in 7:
			var p := Vector2(fposmod(float(s * 47 + i * 23) + t * 60.0 * giro, 160.0) - 80.0, float((s * 59 + i * 17) % 140) - 70.0)
			if p.length() < 76.0:
				draw_circle(c + p, 1.8, Color(1, 1, 1, 0.75))
		if posmod(i, 3) == 1:
			var q := Vector2(fposmod(t * 34.0 * giro + i * 60.0, 300.0) - 150.0, 10.0 * sin(i))
			if absf(q.x) < 46.0:
				Rescate.roca(self, c + q, 28.0, 7 + i, t * 0.3, Color(0.5, 0.46, 0.44), true)
		draw_arc(c, 88.0, 0.0, TAU, 40, Color(0.62, 0.7, 0.76, 0.8), 6.0, true)
		draw_line(Vector2(x, -616), Vector2(x, -18), Color(0, 0, 0, 0.3), 5.0)
		# butacas de dos en dos
		for k in 2:
			var b := Vector2(x + 86.0 + k * 120.0, -18)
			draw_rect(Rect2(b + Vector2(-34, -52), Vector2(74, 24)), Color(0.13, 0.27, 0.26))
			draw_colored_polygon(PackedVector2Array([b + Vector2(-46, -150), b + Vector2(-20, -154), b + Vector2(-12, -40), b + Vector2(-36, -36)]), Color(0.16, 0.34, 0.32))
			draw_line(b + Vector2(4, -28), b + Vector2(4, 0), Color(0.3, 0.34, 0.36), 8.0)
		# cables y mascarillas sueltos
		if posmod(i, 2) == 0:
			var s1: float = sin(t * 1.4 + i) * 22.0
			draw_polyline(PackedVector2Array([Vector2(x + 250, -616), Vector2(x + 250 + s1 * 0.4, -560), Vector2(x + 250 + s1, -500)]), Color(0.75, 0.78, 0.5, 0.8), 4.0, true)
			draw_circle(Vector2(x + 250 + s1, -492), 11.0, Color(0.85, 0.8, 0.4, 0.85))
		if posmod(i, 4) == 3 and sin(t * 12.0 + i) > 0.6:
			RigBase.mancha(self, Vector2(x + 40, -600), 60.0, Color(1.0, 0.9, 0.6, 0.6))
			draw_line(Vector2(x + 40, -612), Vector2(x + 58, -570), Color(1.0, 0.96, 0.8), 3.0, true)

	func _maquina(x: float, i: int) -> void:
		for k in 3:
			var y: float = -560.0 + k * 66.0
			draw_line(Vector2(x, y), Vector2(x + 320, y), [Color(0.3, 0.24, 0.2), Color(0.2, 0.28, 0.3), Color(0.26, 0.26, 0.22)][k], 26.0)
			draw_line(Vector2(x, y - 7), Vector2(x + 320, y - 7), Color(1, 1, 1, 0.08), 4.0)
			draw_rect(Rect2(x + 148.0 - k * 22.0, y - 18, 20, 36), Color(0.36, 0.34, 0.32))
		match posmod(i, 3):
			0:  # bomba de refrigerante
				draw_rect(Rect2(x + 60, -210, 190, 192), Color(0.16, 0.18, 0.2))
				draw_circle(Vector2(x + 155, -150), 56.0, Color(0.1, 0.12, 0.13))
				for a in 5:
					var an: float = t * 1.5 + a * TAU / 5.0
					draw_line(Vector2(x + 155, -150), Vector2(x + 155, -150) + Vector2(cos(an), sin(an)) * 48.0, Color(0.42, 0.48, 0.5), 9.0, true)
				draw_arc(Vector2(x + 155, -150), 56.0, 0.0, TAU, 32, Color(0.5, 0.58, 0.62), 5.0, true)
			1:  # panel de cartas de navegación
				draw_rect(Rect2(x + 50, -330, 220, 180), Color(0.03, 0.05, 0.06))
				draw_rect(Rect2(x + 50, -330, 220, 180), Color(0.9, 0.65, 0.35, 0.55), false, 4.0)
				for s in 4:
					draw_line(Vector2(x + 66, -300.0 + s * 38.0), Vector2(x + 130.0 + 60.0 * sin(s * 2.1 + i), -300.0 + s * 38.0), Color(1.0, 0.72, 0.38, 0.35 + 0.4 * float(fmod(t + s * 0.3, 1.2) < 0.8)), 5.0)
			2:  # reactor auxiliar
				draw_colored_polygon(PackedVector2Array([Vector2(x + 70, -18), Vector2(x + 250, -18), Vector2(x + 226, -300), Vector2(x + 94, -300)]), Color(0.14, 0.15, 0.17))
				for s2 in 4:
					draw_rect(Rect2(x + 104, -270.0 + s2 * 58.0, 112, 26), Color(0.45, 0.85, 1.0, 0.22 + 0.16 * sin(t * 2.0 + s2)))


## Barandilla de la terraza con vistas a la Batería.
class Barandilla extends Node2D:
	var length: float = 3000.0

	func _draw() -> void:
		var x: float = -400.0
		while x < length + 400.0:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 16, 0), Vector2(x + 16, 0), Vector2(x + 9, -96), Vector2(x - 9, -96)]), Color(0.05, 0.11, 0.095))
			draw_line(Vector2(x - 9, -96), Vector2(x - 15, 0), Color(0.45, 1.0, 0.68, 0.28), 2.0, true)
			x += 120.0
		draw_rect(Rect2(-400, -112, length + 800, 18), Color(0.08, 0.16, 0.135))
		draw_rect(Rect2(-400, -114, length + 800, 4), Color(0.5, 1.0, 0.72, 0.55))


## Disco de luz del juego de Sinestro: Hal tiene que alcanzarlo antes de que se apague.
class Disco extends Actor:
	var vel := Vector2(0, 0)
	var vida: float = 3.4
	var roto: bool = false
	var on_fin: Callable = Callable()     # (acertado)
	var _t: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func is_target() -> bool:
		return not roto

	func box() -> Array:
		return [wx - 46.0, wx + 46.0, wz, 170.0, alt - 46.0, alt + 46.0]

	func take_hit(_info: Dictionary) -> bool:
		if roto:
			return false
		_acaba(true)
		return true

	func pulled(_por: Actor) -> void:
		if not roto:
			_acaba(true)

	func _acaba(bien: bool) -> void:
		roto = true
		level.targets.erase(self)
		level.burst("ring" if bien else "spark", wx, wz, alt, VERDE, 1.0 if bien else 0.5)
		if bien:
			Sfx.play("ring", -6.0, 0.05, 1.2)
		if on_fin.is_valid():
			on_fin.call(bien)
		queue_free()

	func _process(delta: float) -> void:
		_t += delta
		if not level.cine.active and not roto:
			wx += vel.x * delta
			vel.y -= 210.0 * delta
			alt += vel.y * delta
			vida -= delta
			if vida <= 0.0 or alt < 20.0:
				_acaba(false)
				return
		sync_pos()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.25, Vector2(1.0, 0.34 + 0.1 * sin(_t * 9.0)))
		draw_circle(Vector2.ZERO, 48.0, Color(0.4, 1.0, 0.6, 0.35))
		draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 32, Color(0.85, 1.0, 0.92, 0.95), 6.0, true)
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(0.6, 1.0, 0.78, 0.7), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Asteroide quieto que sirve de apoyo a un amarre (`alt` = la cara de arriba).
class Apoyo extends Actor:
	var r: float = 130.0
	var semilla: int = 5

	func _ready() -> void:
		draw_shadow = false
		sync_pos()
		# por detrás del amarre que lleva encima
		z_index -= 4

	func _draw() -> void:
		Rescate.roca(self, Vector2(0, r * 0.72), r, semilla, 0.3, Color(0.5, 0.45, 0.44))


## Exclusa de la nave: compuerta abierta a una cápsula de luz de Hal. Es la zona segura.
class Exclusa extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-170, -430, 340, 430), Color(0.2, 0.23, 0.26))
		draw_rect(Rect2(-138, -398, 276, 398), Color(0.01, 0.02, 0.03))
		RigBase.mancha(self, Vector2(0, -190), 260.0, Color(0.35, 1.0, 0.55, 0.34 + 0.05 * sin(t * 2.4)))
		draw_set_transform(Vector2(0, -190), 0.0, Vector2(0.72, 1.0))
		draw_circle(Vector2.ZERO, 180.0, Color(0.35, 1.0, 0.55, 0.16))
		for i in 3:
			draw_arc(Vector2.ZERO, 180.0 - i * 9.0, -0.6 + t * 0.4 + i, 1.6 + t * 0.4 + i, 28, Color(0.8, 1.0, 0.88, 0.7 - i * 0.2), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for s: float in [-1.0, 1.0]:
			draw_rect(Rect2(s * 154.0 - 16.0, -430, 32, 430), Color(0.32, 0.36, 0.4))
			draw_rect(Rect2(s * 154.0 - 4.0, -380, 8, 330), Color(0.4, 1.0, 0.62, 0.55 + 0.3 * sin(t * 4.0)))


## Recuerdo de Abin Sur proyectado por el Archivo: su rig, en luz.
class Recuerdo extends Node2D:
	var pose: Dictionary = {}
	var mira: int = 1
	var t: float = 0.0
	var _rig: AbinRig

	func _ready() -> void:
		_rig = AbinRig.new()
		_rig.facing = mira
		add_child(_rig)
		_rig.scale = Vector2(1.15, 1.15)
		_rig.set_pose(pose, 100.0)
		_rig.snap_pose()
		# por encima de 1: el uniforme es casi negro y la proyección tiene que leerse como luz
		_rig.modulate = Color(1.1, 2.6, 1.8, 0.0)
		create_tween().tween_property(_rig, "modulate:a", 0.92, 0.9)

	func _process(delta: float) -> void:
		t += delta
		_rig.position.y = -24.0 + sin(t * 1.4) * 5.0
		queue_redraw()

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-40, 0), Vector2(40, 0), Vector2(120, -300), Vector2(-120, -300)]), Color(0.4, 1.0, 0.65, 0.1))
		RigBase.mancha(self, Vector2(0, -130), 190.0, Color(0.35, 1.0, 0.62, 0.42 + 0.06 * sin(t * 2.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, 84.0, 0.0, TAU, 40, Color(0.5, 1.0, 0.72, 0.8), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Cristal que guarda un recuerdo de Abin Sur. Se ve desde lejos por su haz de luz. Dos
## estados: cerrado (cristal flotando) y abierto (Abin Sur proyectado sobre el pedestal).
class Memoria extends Actor:
	var pose: Dictionary = {}
	var titulo: String = ""
	var abierto: bool = false
	## Es el siguiente cristal: haz más fuerte y flecha (en el borde si queda fuera de cuadro).
	var guia: bool = false
	var t: float = 0.0
	var _k: float = 1.0          # presencia del cristal: 1 cerrado, 0 deshecho en luz

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	## Proyecta el recuerdo. Devuelve false si ya estaba abierto.
	func abrir() -> bool:
		if abierto:
			return false
		abierto = true
		guia = false
		var h := Recuerdo.new()
		h.pose = pose
		h.position = Vector2(0, -48)
		add_child(h)
		return true

	func _process(delta: float) -> void:
		t += delta
		_k = move_toward(_k, 0.0 if abierto else 1.0, delta * 2.4)
		sync_pos()
		if guia:
			z_index += 1   # la flecha, por delante de los recuerdos ya abiertos

	func _draw() -> void:
		var hc := Color(0.5, 1.0, 0.74)
		var late: float = 0.5 + 0.5 * sin(t * 3.2)
		# pedestal
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 92.0, Color(0.04, 0.1, 0.085))
		draw_arc(Vector2.ZERO, 92.0, 0.0, TAU, 40, Color(hc, 0.85 if not abierto else 0.4), 6.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-46, 0), Vector2(46, 0), Vector2(34, -48), Vector2(-34, -48)]), Color(0.07, 0.15, 0.125))
		draw_line(Vector2(-34, -48), Vector2(34, -48), Color(hc, 0.8), 4.0, true)
		if _k > 0.01:
			var y: float = -138.0 + sin(t * 1.8) * 7.0
			var f: float = (0.24 + 0.1 * late if guia else 0.12) * _k
			# haz: se ve de una parada a la siguiente
			draw_primitive(PackedVector2Array([Vector2(-30, -48), Vector2(30, -48), Vector2(54, -620), Vector2(-54, -620)]),
				PackedColorArray([Color(hc, f), Color(hc, f), Color(hc, 0.0), Color(hc, 0.0)]), PackedVector2Array())
			RigBase.mancha(self, Vector2(0, y), 96.0 + 14.0 * late, Color(hc, 0.4 * _k))
			var s: float = 1.0 + (1.0 - _k) * 0.8
			var c := Vector2(0, y)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -46) * s, c + Vector2(25, -10) * s, c + Vector2(14, 40) * s, c + Vector2(-14, 40) * s, c + Vector2(-25, -10) * s]), Color(0.3, 0.85, 0.58, 0.9 * _k))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -46) * s, c + Vector2(25, -10) * s, c + Vector2(0, 2) * s]), Color(0.85, 1.0, 0.92, 0.9 * _k))
			draw_line(c + Vector2(0, 2) * s, c + Vector2(0, 40) * s, Color(0.85, 1.0, 0.92, 0.6 * _k), 2.0, true)
		if guia and not level.cine.active:
			_flecha(late)

	func _flecha(late: float) -> void:
		var col := Color(0.88, 1.0, 0.93, 0.95)
		if Hub.a_la_vista(self, wx, -40.0):
			var y: float = -232.0 - 12.0 * late
			draw_polyline(PackedVector2Array([Vector2(-20, y - 14), Vector2(0, y + 6), Vector2(20, y - 14)]), col, 7.0, true)
			return
		# fuera de cuadro: la flecha espera en el borde de la pantalla y señala hacia el cristal
		var cam: Camera2D = get_viewport().get_camera_2d()
		var cx: float = cam.get_screen_center_position().x
		var lado: float = signf(wx - cx)
		var borde: float = cx + lado * (get_viewport_rect().size.x * 0.5 / maxf(cam.zoom.x, 0.01) - 90.0)
		var q := Vector2((borde - position.x) / maxf(scale.x, 0.01) + lado * 12.0 * late, -350.0)
		RigBase.mancha(self, q, 70.0, Color(0.4, 1.0, 0.66, 0.35))
		draw_polyline(PackedVector2Array([q + Vector2(-lado * 14.0, -24), q + Vector2(lado * 12.0, 0), q + Vector2(-lado * 14.0, 24)]), col, 8.0, true)


## Resto de la nave a la deriva: "maleta" (contenedor de equipaje) o "timon".
class Resto extends Actor:
	var kind: String = "maleta"
	var t: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func _process(delta: float) -> void:
		t += delta
		sync_pos()

	func _draw() -> void:
		draw_set_transform(Vector2(0, sin(t) * 8.0), t * 0.22, Vector2.ONE)
		if kind == "maleta":
			draw_rect(Rect2(-62, -38, 124, 76), Color(0.78, 0.82, 0.84))
			draw_rect(Rect2(-62, 8, 124, 30), Color(0.55, 0.6, 0.63))
			draw_rect(Rect2(-62, -8, 124, 10), Color(0.12, 0.62, 0.38))
			for x: float in [-30.0, 30.0]:
				draw_line(Vector2(x, -38), Vector2(x, 38), Color(0.3, 0.34, 0.37), 5.0)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(-80, 20), Vector2(-20, -46), Vector2(64, -34), Vector2(36, -4), Vector2(70, 26), Vector2(-30, 34)]), Color(0.72, 0.77, 0.8))
			draw_colored_polygon(PackedVector2Array([Vector2(-80, 20), Vector2(-20, -6), Vector2(36, -4), Vector2(70, 26), Vector2(-30, 34)]), Color(0.5, 0.56, 0.6))
			# escarcha del refrigerante
			for i in 6:
				RigBase.mancha(self, Vector2(-50.0 + i * 21.0, 10.0 - (i % 3) * 14.0), 24.0, Color(0.8, 0.95, 1.0, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var on: float = float(fmod(t, 1.1) < 0.45)
		RigBase.mancha(self, Vector2(0, -52), 20.0 + 34.0 * on, Color(1.0, 0.45, 0.3, 0.25 + 0.4 * on))
