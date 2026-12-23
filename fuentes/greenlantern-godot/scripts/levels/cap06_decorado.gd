extends RefCounted
## Decorado y piezas de juego del Capítulo 6 (Korugar). Las usa cap06.gd.
## Korugar es una ciudad próspera, limpia y vigilada: acero azulado, líneas rectas y dos únicos
## acentos, el carmín del gobierno y el ámbar de los sensores. Nunca ruinas.
##
## Marcadores de posición: la ciudad, las fachadas y los uniformes se dibujan aquí por código.
## Los fondos pintados que los sustituyen están pedidos en docs/ENCARGOS_CAP6.md; `Ciudad` usa
## los PNG de assets/art/korugar/ en cuanto existan.

const ACERO_0 := Color("#0b0e14")
const ACERO_1 := Color("#151a23")
const ACERO_2 := Color("#242b38")
const ACERO_3 := Color("#3a4457")
const ACERO_4 := Color("#5b6880")
const LUZ := Color(0.74, 0.84, 1.0)
const CARMIN := Color(0.86, 0.17, 0.21)
const AMBAR := Color(1.0, 0.74, 0.36)
const VERDE := Color(0.5, 1.0, 0.7)
const ARTE := "res://assets/art/korugar/"
const LETRA := preload("res://fonts/Inter-Bold.otf")

## Trazos comunes del decorado. Van en una clase porque las clases internas no ven las
## funciones estáticas del archivo.
class Pinta:
	static var _vent: Array[ImageTexture] = []

	static func _cam_x(n: CanvasItem) -> float:
		return n.get_viewport().get_camera_2d().get_screen_center_position().x

	## Rectángulo con degradado vertical.
	static func grad(ci: CanvasItem, r: Rect2, arriba: Color, abajo: Color) -> void:
		ci.draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([arriba, arriba, abajo, abajo]), PackedVector2Array())

	## Haz de luz que se apaga hacia la punta.
	static func haz(ci: CanvasItem, p: Vector2, ang: float, semi: float, largo: float, col: Color) -> void:
		ci.draw_polygon(PackedVector2Array([p, p + Vector2.from_angle(ang - semi) * largo, p + Vector2.from_angle(ang + semi) * largo]),
			PackedColorArray([col, Color(col, 0.0), Color(col, 0.0)]))

	## Suelo de Korugar: calle, azotea, metal o tierra, con las losas en fuga hacia `cx`.
	static func suelo(ci: CanvasItem, suelo: String, a: float, b: float, back: float, front: float, cx: float) -> void:
		var fondo: Color = {"calle": Color("#1b212c"), "azotea": Color("#171c26"), "metal": Color("#161b24"), "tierra": Color("#1d191a")}[suelo]
		var luz: Color = {"calle": Color("#333c4d"), "azotea": Color("#2a3140"), "metal": Color("#2b3341"), "tierra": Color("#3a3130")}[suelo]
		ci.draw_primitive(PackedVector2Array([Vector2(a, back), Vector2(b, back), Vector2(b, front), Vector2(a, front)]), PackedColorArray([fondo, fondo, luz, luz]), PackedVector2Array())
		# losas a escuadra, con fuga hacia el centro del plano
		var paso: float = {"calle": 240.0, "azotea": 420.0, "metal": 180.0, "tierra": 300.0}[suelo]
		for k in ([0.3, 0.64] if suelo != "azotea" else [0.5]):
			var y: float = lerpf(back, front, k)
			ci.draw_line(Vector2(a, y), Vector2(b, y), Color(0, 0, 0, 0.3), 2.0 + 2.0 * k)
		var x: float = floorf((a - 400.0) / paso) * paso
		while x < b + 400.0:
			var f: float = x + (x - cx) * 0.22
			if x > a and x < b and f > a and f < b:
				ci.draw_line(Vector2(x, back), Vector2(f, front), Color(0, 0, 0, 0.34), 3.0)
				ci.draw_line(Vector2(x + 3, back), Vector2(f + 4, front), Color(LUZ, 0.07), 1.5)
			x += paso
		if suelo == "calle":
			# carril peatonal: una franja que dice por dónde se anda
			var y0: float = lerpf(back, front, 0.8)
			ci.draw_rect(Rect2(a, y0, b - a, 7), Color(CARMIN, 0.45))
			ci.draw_rect(Rect2(a, back - 10, b - a, 12), ACERO_4.darkened(0.25))
		ci.draw_primitive(PackedVector2Array([Vector2(a, front), Vector2(b, front), Vector2(b, front + 30), Vector2(a, front + 30)]),
			PackedColorArray([ACERO_2, ACERO_2, ACERO_0, ACERO_0]), PackedVector2Array())
		ci.draw_line(Vector2(a, front), Vector2(b, front), Color(LUZ, 0.35), 2.5)

	## Rejilla de ventanas (8 × 16) con unas encendidas y otras no. Tres variantes, hechas una vez.
	static func ventanas(k: int) -> ImageTexture:
		if _vent.is_empty():
			for v in 3:
				var g := RandomNumberGenerator.new()
				g.seed = 640 + v * 17
				var im := Image.create(128, 256, false, Image.FORMAT_RGBA8)
				im.fill(Color(0, 0, 0, 0))
				for f in 16:
					var planta: float = g.randf()          # se encienden plantas enteras a la misma hora
					for c in 8:
						var col := Color(0.02, 0.03, 0.05, 0.55)
						if planta > 0.42 and g.randf() > 0.16:
							col = Color(1.0, 0.87, 0.66, 0.85) if g.randf() < 0.3 else Color(0.76, 0.86, 1.0, 0.8)
						im.fill_rect(Rect2i(c * 16 + 4, f * 16 + 4, 8, 7), col)
				im.generate_mipmaps()
				_vent.append(ImageTexture.create_from_image(im))
		return _vent[posmod(k, 3)]

	## Escudo del gobierno: hexágono con una vertical y dos galones que apuntan a ella.
	static func emblema(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
		var hex := PackedVector2Array()
		for i in 7:
			hex.append(c + Vector2.from_angle(PI / 6.0 + i * PI / 3.0) * r)
		ci.draw_polyline(hex, col, r * 0.12, true)
		ci.draw_line(c + Vector2(0, -r * 0.62), c + Vector2(0, r * 0.62), col, r * 0.13, true)
		for s: float in [-1.0, 1.0]:
			ci.draw_polyline(PackedVector2Array([c + Vector2(s * r * 0.58, -r * 0.34), c + Vector2(s * r * 0.24, 0), c + Vector2(s * r * 0.58, r * 0.34)]), col, r * 0.11, true)

	## Edificio de volúmenes rectos. `niebla` lo funde con el aire del fondo.
	static func torre(ci: CanvasItem, x: float, base: float, w: float, h: float, k: int, aire: Color, niebla: float, vent: float) -> void:
		var cara: Color = ACERO_3.lerp(aire, niebla)
		var canto: Color = ACERO_1.lerp(aire, niebla * 0.85)
		var pie: Color = ACERO_2.lerp(aire, minf(1.0, niebla + 0.25))
		var fondo: float = w * 0.24
		var y: float = base - h
		grad(ci, Rect2(x, y, w - fondo, h), cara, pie)
		ci.draw_primitive(PackedVector2Array([Vector2(x + w - fondo, y), Vector2(x + w, y + fondo * 0.5), Vector2(x + w, base), Vector2(x + w - fondo, base)]),
			PackedColorArray([canto, canto, pie.darkened(0.2), pie.darkened(0.2)]), PackedVector2Array())
		# cuerpo retranqueado en la coronación
		var w2: float = (w - fondo) * (0.5 + 0.1 * float(posmod(k, 3)))
		var h2: float = h * (0.1 + 0.05 * float(posmod(k * 7, 3)))
		var x2: float = x + ((w - fondo) - w2) * 0.5
		grad(ci, Rect2(x2, y - h2, w2, h2), cara.lightened(0.05), cara)
		if vent > 0.01:
			var cols: int = clampi(int((w - fondo) / 26.0), 2, 8)
			var filas: int = clampi(int(h / 40.0), 4, 16)
			ci.draw_texture_rect_region(ventanas(k), Rect2(x + 8.0, y + 16.0, w - fondo - 16.0, h - 40.0), Rect2(0, 0, cols * 16, filas * 16), Color(1, 1, 1, vent))
		# la calle ilumina la fachada desde abajo; pilastra a la izquierda y cornisas de planta técnica
		var claro: float = 1.0 - niebla
		grad(ci, Rect2(x, base - h * 0.42, w - fondo, h * 0.42), Color(LUZ, 0.0), Color(LUZ, 0.11 * claro))
		grad(ci, Rect2(x, y, 7.0, h), Color(LUZ, 0.2 * claro), Color(LUZ, 0.03))
		grad(ci, Rect2(x + w - fondo - 9.0, y, 9.0, h), Color(0, 0, 0, 0.05), Color(0, 0, 0, 0.3 * claro))
		for c: float in [0.3, 0.62]:
			ci.draw_rect(Rect2(x - 3.0, y + h * c, w - fondo + 6.0, 8.0), cara.lightened(0.09))
			ci.draw_rect(Rect2(x - 3.0, y + h * c + 8.0, w - fondo + 6.0, 9.0), Color(0, 0, 0, 0.26 * claro))
		ci.draw_line(Vector2(x, y), Vector2(x + w - fondo, y), Color(LUZ, 0.35 * claro), 2.0)
		match posmod(k, 4):
			0:
				ci.draw_line(Vector2(x2 + w2 * 0.5, y - h2), Vector2(x2 + w2 * 0.5, y - h2 - h * 0.16), cara, 4.0)
			1:
				ci.draw_rect(Rect2(x + (w - fondo) * 0.5 - 3.0, y + 10.0, 6.0, h - 20.0), Color(CARMIN, 0.55 * (1.0 - niebla)))

	## Patrullera del ejército, vista de lado. `d` = sentido de la marcha.
	static func patrullera(ci: CanvasItem, c: Vector2, s: float, d: float, t: float, motor: float = 1.0) -> void:
		ci.draw_set_transform(c, 0.0, Vector2(s * d, s))
		if motor > 0.0:
			for y: float in [-20.0, 16.0]:
				RigBase.mancha(ci, Vector2(-196, y), 34.0 + 5.0 * sin(t * 21.0 + y), Color(0.55, 0.75, 1.0, 0.55 * motor))
				ci.draw_line(Vector2(-186, y), Vector2(-250 - 20.0 * absf(sin(t * 17.0 + y)), y), Color(0.8, 0.9, 1.0, 0.5 * motor), 7.0, true)
		# ala baja y toberas
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-150, 20), Vector2(30, 24), Vector2(-60, 62), Vector2(-176, 58)]), ACERO_0)
		for y2: float in [-34.0, 4.0]:
			ci.draw_rect(Rect2(-190, y2, 60, 26), Color("#0f1218"))
		# casco: arista de luz arriba, vientre en sombra
		var casco := PackedVector2Array([Vector2(-160, -44), Vector2(-40, -58), Vector2(70, -46), Vector2(178, -10), Vector2(204, 4), Vector2(150, 24), Vector2(-20, 36), Vector2(-160, 28)])
		ci.draw_polygon(casco, PackedColorArray([ACERO_2, ACERO_4, ACERO_4, ACERO_3, ACERO_2, ACERO_1, ACERO_0, ACERO_0]))
		ci.draw_polyline(PackedVector2Array([casco[0], casco[1], casco[2], casco[3], casco[4]]), Color(LUZ, 0.6), 2.5, true)
		ci.draw_line(Vector2(-150, -6), Vector2(176, 0), Color(0, 0, 0, 0.45), 3.0, true)
		# cabina, franja del gobierno y cañón
		ci.draw_polygon(PackedVector2Array([Vector2(58, -42), Vector2(128, -22), Vector2(116, -8), Vector2(50, -16)]), PackedColorArray([Color("#5e7ea6"), Color("#1c2838"), Color("#0f1620"), Color("#22334a")]))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-120, -46), Vector2(-88, -50), Vector2(-104, 30), Vector2(-136, 28)]), Color(CARMIN, 0.9))
		ci.draw_line(Vector2(90, 26), Vector2(186, 28), Color("#0d1015"), 9.0)
		ci.draw_circle(Vector2(-150, -40), 4.0, Color(CARMIN, 0.3 + 0.7 * float(fmod(t, 1.2) < 0.2)))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- la ciudad

## Fondo de la capital en capas. `hora`: 0 tarde · 1 anochecer · 2 noche. `alto` < 1: vista
## desde una azotea (los edificios quedan más bajos).
class Ciudad extends Node2D:
	const CIELOS := [
		[Color("#121826"), Color("#3b4256"), Color("#8d6a72")],
		[Color("#0a0e18"), Color("#23293c"), Color("#6b3f4c")],
		[Color("#04060b"), Color("#0e1422"), Color("#2b2838")],
	]
	var hora: int = 0
	var alto: float = 1.0
	var patrullas: int = 3
	var tren: bool = true
	var t: float = 0.0
	var _lejos: Texture2D = null
	var _medio: Texture2D = null
	var _bruma: ColorRect = null
	var _nubes: ColorRect = null

	func _ready() -> void:
		if ResourceLoader.exists(ARTE + "ciudad_lejos.png"):
			_lejos = load(ARTE + "ciudad_lejos.png")
		if ResourceLoader.exists(ARTE + "ciudad_medio.png"):
			_medio = load(ARTE + "ciudad_medio.png")
		# bruma baja entre los edificios (los shaders se omiten en el perfil Bajo)
		if Game.perf() < 2:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/bruma.gdshader")
			m.set_shader_parameter("ruido", preload("res://assets/art/flashback/ruido.png"))
			m.set_shader_parameter("tono", Color((CIELOS[hora][2] as Color).lerp(LUZ, 0.12), 0.7))
			m.set_shader_parameter("viento", Vector2(0.006, 0.0))
			_bruma = ColorRect.new()
			_bruma.material = m
			_bruma.size = Vector2(3400, 460)
			_bruma.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_bruma)
			# techo de nubes bajas que recoge la luz de la capital; por detrás de los edificios
			var n := m.duplicate() as ShaderMaterial
			n.set_shader_parameter("tono", Color((CIELOS[hora][1] as Color).lerp(CIELOS[hora][2], 0.55).lightened(0.08), 0.62))
			n.set_shader_parameter("viento", Vector2(0.003, 0.0))
			_nubes = ColorRect.new()
			_nubes.material = n
			_nubes.size = Vector2(3400, 900)
			_nubes.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_nubes.show_behind_parent = false
			_nubes.z_index = -1
			add_child(_nubes)

	func _process(delta: float) -> void:
		t += delta
		if _bruma != null:
			_bruma.position = Vector2(Pinta._cam_x(self) - 1700.0, -430.0)
			_nubes.position = Vector2(Pinta._cam_x(self) - 1700.0, -1560.0)
		queue_redraw()

	func _draw() -> void:
		var cx: float = Pinta._cam_x(self)
		var x0: float = cx - 1700.0
		var c: Array = CIELOS[hora]
		Pinta.grad(self, Rect2(x0, -2300, 3400, 1300), c[0], c[1])
		Pinta.grad(self, Rect2(x0, -1000, 3400, 1010), c[1], c[2])
		# estrella baja, velada
		var sol := Vector2(cx + 520.0, -640.0 + 70.0 * hora)
		RigBase.mancha(self, sol, 330.0, Color(1.0, 0.72, 0.66, 0.16 - 0.04 * hora))
		draw_circle(sol, 74.0, Color(1.0, 0.86, 0.82, 0.42 - 0.14 * hora))
		var aire: Color = (c[1] as Color).lerp(c[2], 0.55)
		_reflectores(cx)
		_sede(cx, aire)
		if _lejos != null:
			_capa(_lejos, 0.84, cx)
		else:
			_torres(cx, 0.84, 210.0, 470.0, 420.0, aire, 0.66, 0.16 + 0.12 * hora, 31)
		_patrullas(cx, 0.76)
		Pinta.grad(self, Rect2(x0, -560, 3400, 570), Color(aire, 0.0), Color(c[2], 0.5))
		if _medio != null:
			_capa(_medio, 0.62, cx)
		else:
			_torres(cx, 0.62, 330.0, 380.0, 520.0, aire, 0.28, 0.42 + 0.16 * hora, 77)
		if tren:
			_tren(cx)
		Pinta.grad(self, Rect2(x0, -340, 3400, 350), Color(aire, 0.0), Color(aire.darkened(0.45), 0.72))

	## Reflectores del ejército: barren las nubes por parejas, siempre al mismo compás.
	func _reflectores(cx: float) -> void:
		for i in 4:
			var x: float = cx + fposmod(i * 940.0 - cx * 0.1, 3760.0) - 1880.0
			var ang: float = -PI * 0.5 + (0.34 if i % 2 == 0 else -0.34) * sin(t * 0.22 + float(i / 2) * 1.3)
			Pinta.haz(self, Vector2(x, -120.0), ang, 0.028, 1750.0, Color(LUZ, 0.13 + 0.06 * hora))

	## Sede del gobierno: un monolito que se ve desde cualquier calle.
	func _sede(cx: float, aire: Color) -> void:
		var x: float = cx + 420.0 - fposmod(cx * 0.08, 5200.0) + (5200.0 if fposmod(cx * 0.08, 5200.0) > 2600.0 else 0.0)
		var h: float = 1240.0 * lerpf(1.0, alto, 0.7)
		var col: Color = ACERO_2.lerp(aire, 0.7)
		var osc: Color = ACERO_1.lerp(aire, 0.62)
		draw_polygon(PackedVector2Array([Vector2(x - 120, -h), Vector2(x + 34, -h), Vector2(x + 78, 0), Vector2(x - 210, 0)]), PackedColorArray([col.lightened(0.05), col, aire, aire]))
		draw_polygon(PackedVector2Array([Vector2(x + 34, -h), Vector2(x + 120, -h + 40.0), Vector2(x + 210, 0), Vector2(x + 78, 0)]), PackedColorArray([osc, osc, aire, aire]))
		draw_line(Vector2(x - 120, -h), Vector2(x + 34, -h), Color(LUZ, 0.24), 2.5, true)
		Pinta.grad(self, Rect2(x - 46, -h + 230.0, 7, h - 500.0), Color(CARMIN, 0.6), Color(CARMIN, 0.05))
		RigBase.mancha(self, Vector2(x - 42, -h + 130.0), 120.0, Color(CARMIN, 0.16))
		Pinta.emblema(self, Vector2(x - 42, -h + 130.0), 46.0, Color(CARMIN.lightened(0.15), 0.72))
		draw_circle(Vector2(x - 42, -h - 6.0), 4.5, Color(CARMIN, 0.25 + 0.75 * float(fmod(t, 1.8) < 0.3)))

	func _capa(tx: Texture2D, par: float, cx: float) -> void:
		var w: float = tx.get_width()
		var x: float = cx * par
		x += floorf((cx - 1700.0 - x) / w) * w
		while x < cx + 1700.0:
			draw_texture(tx, Vector2(x, -tx.get_height()))
			x += w

	func _torres(cx: float, par: float, paso: float, h0: float, h1: float, aire: Color, niebla: float, vent: float, semilla: int) -> void:
		var i0: int = int(floorf((cx * (1.0 - par) - 1800.0) / paso))
		var i1: int = int(ceilf((cx * (1.0 - par) + 1700.0) / paso))
		for i in range(i0, i1 + 1):
			var r: int = absi((i * 7919 + semilla * 104729) % 9973)
			var h: float = (h0 + float(r % 100) / 100.0 * h1) * alto
			var w: float = paso * (0.62 + 0.03 * float((r / 100) % 10))
			Pinta.torre(self, i * paso + cx * par, 0.0, w, h, r, aire, niebla, vent)

	## Vía elevada con cápsulas: el transporte llega siempre a su hora.
	func _tren(cx: float) -> void:
		var y: float = -372.0 * alto
		var par: float = 0.46
		var i0: int = int(floorf((cx * (1.0 - par) - 1700.0) / 460.0))
		for i in range(i0, i0 + 9):
			Pinta.grad(self, Rect2(i * 460.0 + cx * par - 11, y + 12, 22, -y - 12), ACERO_2, ACERO_0)
		draw_rect(Rect2(cx - 1700.0, y, 3400, 12), ACERO_1)
		draw_line(Vector2(cx - 1700.0, y), Vector2(cx + 1700.0, y), Color(LUZ, 0.32), 2.0)
		for k in 2:
			var px: float = cx + fposmod(t * 330.0 + k * 1950.0 - cx * (1.0 - par), 3900.0) - 1950.0
			for v in 4:
				var r := Rect2(px - v * 118.0, y - 40, 110, 38)
				Pinta.grad(self, r, ACERO_4, ACERO_2)
				draw_rect(Rect2(r.position + Vector2(8, 9), Vector2(94, 13)), Color(1.0, 0.88, 0.7, 0.75))

	func _patrullas(cx: float, par: float) -> void:
		for i in patrullas:
			var d: float = 1.0 if i % 2 == 0 else -1.0
			var x: float = cx + d * (fposmod(t * (62.0 + 16.0 * i) + i * 1430.0 - d * cx * (1.0 - par), 3700.0) - 1850.0)
			var p := Vector2(x, -760.0 * lerpf(1.0, alto, 0.4) - 95.0 * (i % 3) + 8.0 * sin(t * 0.9 + i))
			# foco que barre los tejados
			Pinta.haz(self, p + Vector2(0, 12), PI * 0.5 + 0.38 * sin(t * 0.55 + i * 2.1), 0.075, 620.0, Color(LUZ, 0.34))
			Pinta.patrullera(self, p, 0.34, d, t + i)


# ---------------------------------------------------------------- la calle

## Fachadas a pie de calle. Todas miden lo mismo y todas están limpias.
class Calle extends Node2D:
	const VANO := 640.0
	const ORDEN := ["portal", "comedor", "hueco", "panaderia", "portal", "boticario", "hueco", "oficina", "portal"]
	const ESCAPARATE := {"panaderia": Color("#ffd9a0"), "comedor": Color("#f6d8b4"), "boticario": Color("#cfe6ea"), "oficina": Color("#c6d4ea")}
	var hora: int = 0
	var cierre: bool = false        # persianas echadas (toque de queda)
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func tipo(i: int) -> String:
		return ORDEN[posmod(i, ORDEN.size())]

	func _noche() -> float:
		return [0.35, 0.7, 1.0][hora]

	## Para `Ambiente`: farolas y escaparates abiertos.
	func luces(cx: float) -> Array:
		var l: Array = []
		var n: float = _noche()
		for i in range(int(floorf((cx - 1300.0) / VANO)), int(ceilf((cx + 1300.0) / VANO)) + 1):
			l.append([i * VANO + 61.0, 62.0, 0.5 + 0.75 * n, Color(0.74, 0.84, 1.0), 466.0, 330.0])
			if not cierre and ESCAPARATE.has(tipo(i)):
				l.append([i * VANO + 217.0, 150.0, 0.4 + 0.5 * n, ESCAPARATE[tipo(i)], 0.0, 0.0])
		return l

	func _draw() -> void:
		var cx: float = Pinta._cam_x(self)
		var i0: int = int(floorf((cx - 1500.0) / VANO))
		var i1: int = int(ceilf((cx + 1500.0) / VANO))
		for i in range(i0, i1):
			if tipo(i) == "hueco":
				_jardin(i * VANO)
			else:
				_casa(i * VANO + 12.0, i, tipo(i))
		for i in range(i0, i1 + 1):
			_farola(i * VANO, i)

	func _casa(x: float, i: int, que: String) -> void:
		var h: float = 520.0
		var w: float = VANO - 24.0
		var muro: Color = (ACERO_3 if posmod(i, 2) == 0 else ACERO_2.lightened(0.05)).darkened(0.16 * hora)
		Pinta.grad(self, Rect2(x, -h, w, h - 16.0), muro, muro.darkened(0.45))
		# plaquetas y cornisa iluminada
		for k in 4:
			draw_line(Vector2(x, -h + 78.0 * (k + 1)), Vector2(x + w, -h + 78.0 * (k + 1)), Color(0, 0, 0, 0.22), 2.0)
		Pinta.grad(self, Rect2(x - 8, -h - 18, w + 16, 20), ACERO_4, ACERO_2)
		draw_rect(Rect2(x, -h + 4, w, 4), Color(LUZ, 0.25 + 0.3 * _noche()))
		# dos plantas de ventanas idénticas
		for f in 2:
			for c in 5:
				var r := Rect2(x + 40.0 + c * 112.0, -h + 38.0 + f * 100.0, 72, 66)
				var enc: bool = not cierre and posmod(i * 5 + c * 3 + f * 7, 4) != 0
				draw_rect(r.grow(5.0), ACERO_1)
				Pinta.grad(self, r, Color("#a9bad8") if enc else Color("#1a212d"), Color("#5f6f8e") if enc else Color("#10141c"))
				if enc:
					draw_rect(Rect2(r.position, Vector2(r.size.x, 24)), Color(0.93, 0.9, 0.86, 0.4))
					# alguien mira y se aparta
					if posmod(i + c * 2 + f, 7) == 3:
						var fase: float = t * 0.4 + i
						Comensales.asomado(self, Vector2(r.position.x + 36.0 + 9.0 * sin(fase), r.end.y), 1 if cos(fase) > 0.0 else -1, posmod(i + c + f * 3, 6), 0.62, Color(0.56, 0.58, 0.7))
				_brillo(r, enc)
				draw_line(r.position + Vector2(36, 0), r.position + Vector2(36, 66), ACERO_1, 4.0)
		_bajo(x, w, i, que)
		draw_rect(Rect2(x, -18, w, 18), ACERO_0)

	func _bajo(x: float, w: float, i: int, que: String) -> void:
		var y: float = -236.0
		draw_rect(Rect2(x + 22, y, w - 44, 220), ACERO_1)
		if not ESCAPARATE.has(que):
			_puerta(Rect2(x + 236, y + 24, 144, 196), not cierre)
			for s: float in [70.0, 440.0]:
				draw_rect(Rect2(x + s, y + 50, 106, 96), Color("#202836"))
				draw_rect(Rect2(x + s, y + 50, 106, 96), Color(0, 0, 0, 0.4), false, 5.0)
			# censo del edificio: una luz por vecino; en rojo, los que faltan
			for k in 12:
				draw_rect(Rect2(x + 396.0 + (k % 3) * 11.0, y + 92.0 + (k / 3) * 12.0, 8, 8), Color(LUZ if posmod(k * 5 + i, 6) != 1 else CARMIN, 0.65))
			return
		var esc := Rect2(x + 40, y + 40, 330, 146)
		if cierre:
			Pinta.grad(self, esc, Color("#333c4c"), Color("#1c222d"))
			for k in 10:
				draw_line(Vector2(esc.position.x, esc.position.y + k * 15.0), Vector2(esc.end.x, esc.position.y + k * 15.0), Color(0, 0, 0, 0.35), 3.0)
		else:
			var cal: Color = ESCAPARATE[que]
			Pinta.grad(self, esc, cal, cal.darkened(0.42))
			_genero(esc, que, i)
			_cristal(esc)
			# luz que cae en la acera
			var sue := Color(cal, 0.22 * _noche())
			draw_polygon(PackedVector2Array([Vector2(esc.position.x, -16), Vector2(esc.end.x, -16), Vector2(esc.end.x + 50, 60), Vector2(esc.position.x - 50, 60)]),
				PackedColorArray([sue, sue, Color(cal, 0.0), Color(cal, 0.0)]))
		# rótulo: icono y banda, sin letras
		Pinta.grad(self, Rect2(x + 34, y - 4, 342, 38), ACERO_3, ACERO_2)
		draw_rect(Rect2(x + 34, y + 30, 342, 4), Color(CARMIN, 0.85))
		_icono(Vector2(x + 60, y + 14), que)
		for k in 5:
			draw_rect(Rect2(x + 92.0 + k * 22.0, y + 6.0 + 5.0 * (k % 2), 14, 11.0 - 5.0 * (k % 2)), Color(LUZ, 0.6))
		_puerta(Rect2(x + 430, y + 32, 118, 188), not cierre)

	## Luna del escaparate, por delante del género: tinte frío, la calle reflejada abajo, brillos en
	## diagonal que se deslizan al andar y marco con montantes.
	func _cristal(r: Rect2) -> void:
		var a: Vector2 = r.position
		var b: Vector2 = r.end
		draw_rect(r, Color(0.5, 0.68, 0.92, 0.1))
		var y: float = b.y - 74.0
		var calle := Color(0.06, 0.09, 0.16, 0.5)
		draw_polygon(PackedVector2Array([Vector2(a.x, y), Vector2(b.x, y), b, Vector2(a.x, b.y)]),
			PackedColorArray([Color(calle, 0.0), Color(calle, 0.0), calle, calle]))
		var marco := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		var cx: float = Pinta._cam_x(self)
		for f: Array in [[0.0, 74.0, 0.32], [92.0, 14.0, 0.46], [232.0, 46.0, 0.3], [292.0, 9.0, 0.46]]:
			var ancho: float = f[1]
			var x: float = a.x - 90.0 - ancho + fposmod(f[0] + a.x * 0.37 - cx * 0.4, r.size.x + 90.0 + ancho)
			var franja := PackedVector2Array([Vector2(x + 90.0, a.y), Vector2(x + 90.0 + ancho, a.y), Vector2(x + ancho, b.y), Vector2(x, b.y)])
			for p: PackedVector2Array in Geometry2D.intersect_polygons(franja, marco):
				var cs := PackedColorArray()
				for v in p:   # el brillo se apaga hacia abajo
					cs.append(Color(0.9, 0.96, 1.0, float(f[2]) * lerpf(1.0, 0.25, (v.y - a.y) / r.size.y)))
				draw_polygon(p, cs)
		# canto del vidrio, montantes y marco
		draw_rect(Rect2(a, Vector2(r.size.x, 9)), Color(0, 0, 0, 0.3))
		for k in 2:
			var m: float = a.x + r.size.x * (k + 1) / 3.0
			draw_rect(Rect2(m - 4.0, a.y, 8, r.size.y), ACERO_2)
			draw_rect(Rect2(m - 4.0, a.y, 2, r.size.y), Color(LUZ, 0.45))
			draw_rect(Rect2(m + 4.0, a.y, 3, r.size.y), Color(0, 0, 0, 0.22))
		draw_rect(r.grow(1.0), ACERO_2, false, 8.0)
		draw_rect(r.grow(-4.0), Color(0.86, 0.94, 1.0, 0.3), false, 1.5)
		Pinta.grad(self, Rect2(a.x - 8, b.y - 2, r.size.x + 16, 10), ACERO_4, ACERO_1)

	## El mismo vidrio en las ventanas de las casas.
	func _brillo(r: Rect2, enc: bool) -> void:
		var a: Vector2 = r.position
		var col := Color(0.92, 0.97, 1.0, 0.3 if enc else 0.1)
		draw_colored_polygon(PackedVector2Array([a + Vector2(30, 0), a + Vector2(58, 0), a + Vector2(28, 66), a + Vector2(0, 66)]), col)
		draw_colored_polygon(PackedVector2Array([a + Vector2(64, 0), a + Vector2(70, 0), a + Vector2(40, 66), a + Vector2(34, 66)]), col)

	func _puerta(r: Rect2, luz: bool) -> void:
		draw_rect(r.grow(8.0), ACERO_2)
		Pinta.grad(self, r, Color("#2c3646"), Color("#161b25"))
		draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color(0, 0, 0, 0.6), 4.0)
		draw_rect(Rect2(r.position.x + 10, r.position.y + 12, r.size.x - 20, 34), Color(0.73, 0.79, 0.89, 0.55 if luz else 0.08))
		draw_circle(Vector2(r.end.x + 20, r.position.y + 78), 5.0, Color(LUZ if luz else CARMIN, 0.9))

	func _genero(e: Rect2, que: String, i: int) -> void:
		var y: float = e.end.y
		match que:
			"panaderia":
				for f in 2:
					draw_rect(Rect2(e.position.x + 16, y - 26.0 - f * 52.0, e.size.x - 32, 6), Color("#5d4636"))
					for k in 9:
						draw_set_transform(Vector2(e.position.x + 36.0 + k * 32.0, y - 36.0 - f * 52.0), 0.0, Vector2(1.0, 0.62))
						draw_circle(Vector2.ZERO, 14.0, Color("#9a5f34"))
						draw_circle(Vector2(-2, -4), 10.0, Color("#c98a4e"))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"boticario":
				for f in 3:
					draw_rect(Rect2(e.position.x + 16, y - 20.0 - f * 42.0, e.size.x - 32, 5), Color("#56707a"))
					for k in 11:
						var hh: float = 16.0 + float(posmod(k * 7 + f * 3 + i, 3)) * 5.0
						draw_rect(Rect2(e.position.x + 28.0 + k * 26.0, y - 20.0 - f * 42.0 - hh, 14, hh), [Color("#7fa5ad"), Color("#c9d6d2"), Color("#8c7f9c")][posmod(k + f, 3)])
			"comedor":
				# lámpara sobre cada mesa; comen sin hablar (`Comensales`), y siempre sobra un sitio
				for k in 3:
					var m := Vector2(e.position.x + 59.0 + k * 106.0, y)
					RigBase.mancha(self, m + Vector2(0, -96), 42.0, Color(1.0, 0.92, 0.74, 0.5))
					draw_line(Vector2(m.x, e.position.y), Vector2(m.x, y - 128), Color("#4a3c34"), 2.0)
					draw_colored_polygon(PackedVector2Array([Vector2(m.x - 5, y - 130), Vector2(m.x + 5, y - 130), Vector2(m.x + 15, y - 119), Vector2(m.x - 15, y - 119)]), Color("#5b2a30"))
					var q: int = posmod(i, 5) + k * 2
					Comensales.mesa(self, m - Vector2(0, 3), q, -1 if k == posmod(i, 3) else q + 1, t, 0.6, Color(0.88, 0.78, 0.72))
			_:
				for k in 4:
					draw_rect(Rect2(e.position.x + 24.0 + k * 76.0, y - 62, 60, 40), Color("#2a3444"))
					draw_rect(Rect2(e.position.x + 30.0 + k * 76.0, y - 56, 48, 26), Color(0.6, 0.78, 1.0, 0.4 + 0.12 * sin(t * 1.4 + k)))

	func _icono(c: Vector2, que: String) -> void:
		var col := Color(LUZ, 0.95)
		match que:
			"panaderia":
				draw_set_transform(c, 0.0, Vector2(1.35, 0.85))
				draw_circle(Vector2.ZERO, 10.0, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for k in 3:
					draw_line(c + Vector2(-8 + k * 8, -5), c + Vector2(-4 + k * 8, 5), ACERO_2, 2.5, true)
			"boticario":
				draw_rect(Rect2(c + Vector2(-3, -11), Vector2(6, 22)), col)
				draw_rect(Rect2(c + Vector2(-11, -3), Vector2(22, 6)), col)
			"comedor":
				draw_arc(c + Vector2(0, -2), 11.0, 0.0, PI, 16, col, 4.0, true)
				draw_line(c + Vector2(-13, -2), c + Vector2(13, -2), col, 3.0)
			_:
				Pinta.emblema(self, c, 12.0, col)

	## Jardín recortado a escuadra: deja ver la ciudad entre dos casas.
	func _jardin(x: float) -> void:
		draw_rect(Rect2(x + 12, -58, VANO - 24, 58), ACERO_2)
		draw_rect(Rect2(x + 12, -62, VANO - 24, 6), ACERO_4)
		for k in 5:
			var c: float = x + 78.0 + k * 122.0
			draw_rect(Rect2(c - 5, -110, 10, 54), Color("#22242a"))
			Pinta.grad(self, Rect2(c - 38, -186, 76, 82), Color("#3e5a58"), Color("#1c2b2c"))
			draw_rect(Rect2(c + 14, -186, 24, 82), Color(0, 0, 0, 0.22))

	## Farola con altavoz. Una de cada tres lleva una cámara: no es de ninguna misión, solo mira.
	func _farola(x: float, i: int) -> void:
		var n: float = _noche()
		draw_rect(Rect2(x - 15, -22, 30, 22), ACERO_0)
		Pinta.grad(self, Rect2(x - 5, -424, 10, 404), ACERO_4, ACERO_1)
		draw_line(Vector2(x, -420), Vector2(x + 74, -420), ACERO_3, 8.0)
		draw_rect(Rect2(x + 34, -418, 54, 7), Color(0.92, 0.96, 1.0, 0.5 + 0.45 * n))
		RigBase.mancha(self, Vector2(x + 61, -406), 46.0 + 26.0 * n, Color(LUZ, 0.26 * n))
		draw_polygon(PackedVector2Array([Vector2(x + 36, -412), Vector2(x + 86, -412), Vector2(x + 186, -8), Vector2(x - 64, -8)]),
			PackedColorArray([Color(LUZ, 0.13 * n), Color(LUZ, 0.13 * n), Color(LUZ, 0.0), Color(LUZ, 0.0)]))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, -352), Vector2(x - 40, -370), Vector2(x - 40, -322), Vector2(x - 8, -338)]), ACERO_2)
		if posmod(i, 3) == 1:
			draw_circle(Vector2(x, -444), 15.0, ACERO_1)
			draw_circle(Vector2(x, -444) + Vector2.from_angle(PI * 0.5 + 0.9 * sin(t * 0.5 + i)) * 8.0, 5.0, Color(CARMIN, 0.95))


## Pantalla institucional: consignas y el retrato del protector del planeta.
class Pantalla extends Node2D:
	const LEMAS := ["EL ORDEN ES CALMA", "TU VECINO TAMBIÉN TE CUIDA", "LLEVA TU REGISTRO SIEMPRE CONTIGO", "KORUGAR NO TIENE MIEDO"]
	const CADA := 5.0
	const CARA := preload("res://assets/art/retratos/sinestro.png")
	const ANCHO := 430.0
	const ALTO := 250.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		if Hub.a_la_vista(self, position.x, 1400.0):
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(-ANCHO * 0.5, -610.0, ANCHO, ALTO)
		for s: float in [-1.0, 1.0]:
			Pinta.grad(self, Rect2(s * ANCHO * 0.36 - 9, -610 + ALTO, 18, 610 - ALTO), ACERO_3, ACERO_0)
		RigBase.mancha(self, r.get_center(), ANCHO * 0.62, Color(CARMIN, 0.13))
		draw_rect(r.grow(12.0), ACERO_0)
		draw_rect(r.grow(12.0), Color(ACERO_4, 0.7), false, 3.0)
		Pinta.grad(self, r, Color("#3a0d14"), Color("#170609"))
		var f: float = fmod(t, CADA)
		var a: float = clampf(minf(f, CADA - f) * 2.5, 0.0, 1.0)
		# retrato en un solo tono, entero dentro de la pantalla
		var lado: float = ALTO - 16.0
		draw_texture_rect(CARA, Rect2(r.end.x - lado - 8.0, r.position.y + 8.0, lado, lado), false, Color(1.0, 0.36, 0.36, 0.62))
		Pinta.emblema(self, r.position + Vector2(42, 44), 24.0, Color(1.0, 0.86, 0.84, 0.9))
		var y: float = r.position.y + 112.0
		for l: String in _parte(LEMAS[posmod(int(t / CADA), LEMAS.size())]):
			draw_string(LETRA, Vector2(r.position.x + 20.0, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(1.0, 0.93, 0.91, a))
			y += 31.0
		for i in 12:
			draw_line(Vector2(r.position.x, r.position.y + i * ALTO / 12.0), Vector2(r.end.x, r.position.y + i * ALTO / 12.0), Color(0, 0, 0, 0.14), 2.0)
		var b: float = r.position.y + fmod(t * 60.0, ALTO)
		draw_rect(Rect2(r.position.x, b, ANCHO, minf(16.0, r.end.y - b)), Color(1.0, 0.8, 0.8, 0.05))

	func _parte(s: String) -> PackedStringArray:
		var out := PackedStringArray()
		var cur: String = ""
		for p: String in s.split(" "):
			var c: String = p if cur == "" else cur + " " + p
			if cur != "" and LETRA.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x > ANCHO * 0.5:
				out.append(cur)
				cur = p
			else:
				cur = c
		out.append(cur)
		return out


## Arco de control: todo el que pasa queda registrado.
class Arco extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		if Hub.a_la_vista(self, position.x, 1300.0):
			queue_redraw()

	func _draw() -> void:
		for s: float in [-1.0, 1.0]:
			Pinta.grad(self, Rect2(s * 150.0 - 26, -330, 52, 330), ACERO_4, ACERO_1)
			draw_rect(Rect2(s * 150.0 - 5, -300, 10, 280), Color(AMBAR, 0.4 + 0.2 * sin(t * 2.0)))
		Pinta.grad(self, Rect2(-190, -378, 380, 52), ACERO_3, ACERO_2)
		Pinta.emblema(self, Vector2(0, -352), 18.0, Color(1.0, 0.9, 0.88, 0.95))
		draw_rect(Rect2(-190, -328, 380, 5), CARMIN)
		var y: float = -300.0 + 270.0 * pingpong(t * 0.5, 1.0)
		draw_rect(Rect2(-124, y - 14, 248, 28), Color(AMBAR, 0.08))
		draw_line(Vector2(-124, y), Vector2(124, y), Color(AMBAR, 0.75), 3.0)


# ---------------------------------------------------------------- llegada

## Patrulleras que escoltan a Hal en la aproximación: se arriman hasta quedar demasiado cerca.
class Escolta extends Node2D:
	var t: float = 0.0
	var cerca: float = 0.0          # 0 lejos · 1 pegadas a Hal

	func _process(delta: float) -> void:
		t += delta
		cerca = move_toward(cerca, 1.0, delta * 0.16)
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = get_viewport().get_camera_2d().get_screen_center_position() - position
		var k: float = smoothstep(0.0, 1.0, cerca)
		Pinta.patrullera(self, c + Vector2(lerpf(1700, 660, k), -400 + 10.0 * sin(t * 0.8 + 4.0)), 0.5, 1.0, t + 5.0)
		Pinta.patrullera(self, c + Vector2(lerpf(-1500, -620, k), -330 + 14.0 * sin(t * 1.1)), 0.72, 1.0, t)
		Pinta.patrullera(self, c + Vector2(lerpf(-1700, -560, k), 330 + 14.0 * sin(t * 0.9 + 2.0)), 0.95, 1.0, t + 3.0)


## Defensa orbital: plataformas armadas delante del planeta.
class Orbita extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = Pinta._cam_x(self)
		for i in 7:
			var s: float = 0.55 + 0.12 * float(i % 3)
			draw_set_transform(Vector2(cx - 1700.0 + fposmod(i * 520.0 - cx * 0.16, 3640.0), -470.0 + 46.0 * sin(i * 1.9)), 0.0, Vector2(s, s))
			Pinta.grad(self, Rect2(-150, -16, 300, 34), ACERO_4, ACERO_1)
			Pinta.grad(self, Rect2(-46, -62, 92, 48), ACERO_3, ACERO_2)
			for k: float in [-1.0, 1.0]:
				draw_line(Vector2(k * 60.0, 18), Vector2(k * 94.0, 86), ACERO_1, 12.0)
				draw_line(Vector2(k * 128.0, 0), Vector2(k * 192.0, 8), ACERO_2, 10.0)
				draw_circle(Vector2(k * 128.0, -16), 5.0, Color(CARMIN, 0.35 + 0.65 * float(fmod(t + i * 0.3, 1.6) < 0.3)))
			for k2 in 6:
				draw_rect(Rect2(-36.0 + k2 * 13.0, -48, 7, 10), Color(LUZ, 0.7))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Plataforma militar de aterrizaje: muralla con portones numerados, torres y naves en espera.
class Pista extends Node2D:
	var t: float = 0.0

	## Para `Ambiente`: portones y el foco de cada torre, que barre el suelo.
	func luces(cx: float) -> Array:
		var l: Array = []
		for i in range(int(floorf((cx - 1300.0) / 560.0)), int(ceilf((cx + 1300.0) / 560.0))):
			l.append([i * 560.0 + 280.0, 130.0, 0.34, CARMIN, 0.0, 0.0])
		for k in 3:
			l.append([420.0 + k * 1180.0 - 620.0 * tan(0.55 * sin(t * 0.42 + k * 1.7)), 150.0, 1.0, LUZ, 0.0, 0.0])
		return l

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = Pinta._cam_x(self)
		Pinta.grad(self, Rect2(cx - 1600.0, -330, 3200, 330), ACERO_3, ACERO_1)
		draw_rect(Rect2(cx - 1600.0, -344, 3200, 16), ACERO_4)
		draw_rect(Rect2(cx - 1600.0, -322, 3200, 4), Color(LUZ, 0.4))
		for i in range(int(floorf((cx - 1600.0) / 560.0)), int(ceilf((cx + 1600.0) / 560.0))):
			var x: float = i * 560.0
			draw_polygon(PackedVector2Array([Vector2(x - 34, -330), Vector2(x + 34, -330), Vector2(x + 52, 0), Vector2(x - 52, 0)]), PackedColorArray([ACERO_4, ACERO_2, ACERO_0, ACERO_1]))
			draw_rect(Rect2(x + 110, -262, 340, 244), ACERO_0)
			Pinta.grad(self, Rect2(x + 122, -250, 316, 232), ACERO_2, ACERO_1)
			for k in 6:
				draw_line(Vector2(x + 122, -250.0 + k * 40.0), Vector2(x + 438, -250.0 + k * 40.0), Color(0, 0, 0, 0.35), 3.0)
			draw_string(LETRA, Vector2(x + 210, -96), "%02d" % posmod(i + 3, 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 110, Color(LUZ, 0.16))
			draw_rect(Rect2(x + 122, -26, 316, 8), Color(CARMIN, 0.7))
		for k in 3:
			var tx: float = 420.0 + k * 1180.0
			Pinta.grad(self, Rect2(tx - 22, -640, 44, 640), ACERO_4, ACERO_1)
			Pinta.grad(self, Rect2(tx - 74, -720, 148, 84), ACERO_3, ACERO_2)
			draw_rect(Rect2(tx - 64, -702, 128, 24), Color(0.62, 0.78, 1.0, 0.5))
			Pinta.haz(self, Vector2(tx, -636), PI * 0.5 + 0.55 * sin(t * 0.42 + k * 1.7), 0.1, 900.0, Color(LUZ, 0.34))
		for nx: float in [1010.0, 2360.0]:
			for s: float in [-90.0, 60.0]:
				draw_line(Vector2(nx + s, -58), Vector2(nx + s, -4), ACERO_1, 12.0)
			Pinta.patrullera(self, Vector2(nx, -96), 1.15, 1.0 if nx < 2000.0 else -1.0, t, 0.0)


# ---------------------------------------------------------------- azoteas

## Repetidor de una azotea: Hal se queda a su altura un momento, el anillo lo mide y un hilo de
## luz marca hacia dónde manda la señal.
class Repetidor extends Actor:
	const PUNTA := Vector2(0, -196)
	const MIDE := 1.5               # segundos de lectura
	const CERCA := Vector2(230, 170)
	var leido: bool = false
	var destino := Vector2.ZERO     # en coordenadas del mundo
	var on_leido: Callable = Callable()
	var _m: float = 0.0
	var _k: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func _process(delta: float) -> void:
		_t += delta
		var h: Hal = level.hal
		if leido:
			_k = minf(1.0, _k + delta * 0.8)
		elif not level.cine.active and h.state != "dead":
			var dentro: bool = absf(h.wx - wx) < CERCA.x and absf(h.alt - alt) < CERCA.y
			_m = move_toward(_m, MIDE if dentro else 0.0, delta)
			if _m >= MIDE:
				lee()
		sync_pos()

	func lee() -> void:
		if leido:
			return
		leido = true
		level.burst("ring", wx, wz, alt + 190.0, VERDE, 1.2)
		Sfx.play("ring", -4.0, 0.0, 0.9)
		level.add_score("explore", 200)
		if on_leido.is_valid():
			on_leido.call()

	func _draw() -> void:
		if alt > 1.0:
			# torre de ventilación que lo sostiene
			var largo: float = alt / scale.y
			Pinta.grad(self, Rect2(-58, 0, 116, largo), ACERO_3, ACERO_1)
			draw_rect(Rect2(-70, -8, 140, 14), ACERO_4)
			for i in int(largo / 54.0):
				draw_line(Vector2(-46, 32.0 + i * 54.0), Vector2(46, 32.0 + i * 54.0), Color(0, 0, 0, 0.45), 9.0)
		draw_rect(Rect2(-46, -20, 92, 20), ACERO_1)
		draw_line(Vector2(-30, -20), Vector2(0, -180), ACERO_3, 8.0, true)
		draw_line(Vector2(30, -20), Vector2(0, -180), ACERO_2, 8.0, true)
		draw_line(Vector2(-16, -96), Vector2(16, -96), ACERO_3, 6.0)
		var c: Color = VERDE if leido else CARMIN
		for i in 3:
			var r: float = 20.0 + i * 15.0 + 5.0 * fmod(_t * 1.4, 1.0)
			for g: float in [0.0, PI]:
				draw_arc(PUNTA, r, g - 0.75, g + 0.75, 14, Color(c, 0.65 - i * 0.18), 4.0, true)
		RigBase.mancha(self, PUNTA, 24.0, Color(c, 0.75))
		if _m > 0.0 and not leido:
			draw_arc(PUNTA, 74.0, -PI * 0.5, -PI * 0.5 + TAU * _m / MIDE, 40, VERDE, 7.0, true)
		if _k > 0.0:
			var p: Vector2 = PUNTA.lerp((destino - position) / scale, smoothstep(0.0, 1.0, _k))
			draw_line(PUNTA, p, Color(VERDE, 0.16), 14.0, true)
			draw_line(PUNTA, p, Color(VERDE, 0.7), 3.0, true)


## Interceptor en pasada: cruza la calle a baja altura y va dejando caer descargas señaladas.
class Pasada extends Node2D:
	const VEL := 1050.0
	const CADA := 230.0
	var level: LevelBase
	var d: float = 1.0
	var fin: float = 0.0
	var z: float = 130.0
	var _sig: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		_sig = position.x + d * CADA
		Sfx.play("whoosh", -2.0, 0.05, 0.6)

	func _process(delta: float) -> void:
		_t += delta
		position.x += d * VEL * delta
		if (position.x - _sig) * d >= 0.0:
			if not level.cine.active and _sig > level.bounds.x + 60.0 and _sig < level.bounds.y - 60.0:
				level.strike_at(_sig, z, 0.75, 105.0, 11.0, Color(1.0, 0.45, 0.36))
			_sig += d * CADA
		if (position.x - fin) * d >= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		Pinta.patrullera(self, Vector2.ZERO, 0.8, d, _t)


## Azoteas: pretiles, casetas y conductos.
class Azoteas extends Node2D:
	var length: float = 4600.0

	func _draw() -> void:
		var i: int = 0
		var x: float = -900.0
		while x < length + 900.0:
			match posmod(i, 4):
				1:
					Pinta.grad(self, Rect2(x + 40, -176, 190, 130), ACERO_3, ACERO_1)
					draw_rect(Rect2(x + 30, -186, 210, 12), ACERO_4)
					draw_rect(Rect2(x + 100, -140, 62, 94), ACERO_0)
				2:
					for k in 3:
						Pinta.grad(self, Rect2(x + 30.0 + k * 84.0, -112, 64, 66), ACERO_3, ACERO_1)
						for s in 4:
							draw_line(Vector2(x + 36.0 + k * 84.0, -102.0 + s * 14.0), Vector2(x + 88.0 + k * 84.0, -102.0 + s * 14.0), Color(0, 0, 0, 0.5), 4.0)
				3:
					draw_line(Vector2(x, -84), Vector2(x + 300, -84), ACERO_2, 24.0)
					draw_line(Vector2(x, -92), Vector2(x + 300, -92), Color(LUZ, 0.2), 3.0)
			Pinta.grad(self, Rect2(x, -46, 300, 46), ACERO_3, ACERO_1)
			draw_rect(Rect2(x, -54, 300, 10), ACERO_4)
			draw_line(Vector2(x, -46), Vector2(x, 0), Color(0, 0, 0, 0.4), 3.0)
			x += 300.0
			i += 1


# ---------------------------------------------------------------- la instalación

## Fachada de la Administración Central de Registros: bloque ciego con tres cornisas.
## `escotilla` (x, altura de los pies de Hal) es la entrada.
class Bloque extends Node2D:
	const NIVELES := [860.0, 590.0, 322.0]
	var x0: float = 700.0
	var x1: float = 5200.0
	var escotilla := Vector2(4900.0, 420.0)
	var abierta: float = 0.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = Pinta._cam_x(self)
		var a: float = maxf(x0, cx - 1500.0)
		var b: float = minf(x1, cx + 1500.0)
		if b <= a:
			return
		var alto: float = NIVELES[0]
		Pinta.grad(self, Rect2(a, -alto, b - a, alto), Color("#2a3342"), Color("#10141c"))
		for i in range(int(floorf(a / 300.0)), int(ceilf(b / 300.0))):
			var x: float = i * 300.0
			if x < x0 or x + 300.0 > x1:
				continue
			# costillas verticales y troneras de luz fría
			draw_polygon(PackedVector2Array([Vector2(x, -alto), Vector2(x + 46, -alto), Vector2(x + 46, 0), Vector2(x, 0)]), PackedColorArray([ACERO_4.darkened(0.1), ACERO_2, ACERO_0, ACERO_1]))
			for f in 3:
				var y: float = -alto + 74.0 + f * 268.0
				draw_rect(Rect2(x + 92, y, 156, 26), ACERO_0)
				draw_rect(Rect2(x + 98, y + 6, 144, 12), Color(LUZ, 0.5 if posmod(i * 3 + f, 5) != 2 else 0.12))
				draw_rect(Rect2(x + 92, y + 62, 156, 118), Color(0, 0, 0, 0.16))
			if posmod(i, 4) == 1:
				Pinta.emblema(self, Vector2(x + 170, -alto + 214), 40.0, Color(CARMIN, 0.6))
		for h: float in NIVELES:
			Pinta.grad(self, Rect2(a - 14, -h - 10, b - a + 28, 22), ACERO_4, ACERO_1)
			draw_rect(Rect2(a - 14, -h + 12, b - a + 28, 5), Color(CARMIN, 0.5))
		draw_rect(Rect2(a, -36, b - a, 36), ACERO_0)
		_escotilla()

	func _escotilla() -> void:
		var c := Vector2(escotilla.x, -escotilla.y - 90.0)
		var l: Color = AMBAR.lerp(VERDE, abierta)
		var hueco := Rect2(c - Vector2(88, 102), Vector2(176, 204))
		draw_rect(hueco.grow(16.0), ACERO_0)
		draw_rect(hueco, Color("#05070a"))
		RigBase.mancha(self, c, 120.0, Color(l, 0.2 + 0.05 * sin(t * 2.0)))
		var d: float = 80.0 * abierta
		for hoja: Rect2 in [Rect2(c.x - 88.0 - d, c.y - 102, 88, 204), Rect2(c.x + d, c.y - 102, 88, 204)]:
			var r: Rect2 = hoja.intersection(hueco)
			if r.size.x > 1.0:
				Pinta.grad(self, r, ACERO_3, ACERO_1)
		draw_rect(hueco.grow(8.0), Color(l, 0.75), false, 4.0)


## Interior: base de las salas de Korugar. `_vano` pinta lo que hay entre dos pilares.
class Sala extends Node2D:
	const VANO := 540.0
	var arriba := Color("#0c1017")
	var abajo := Color("#262e3c")
	var tira := LUZ
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var x0: float = Pinta._cam_x(self) - 1500.0
		var x1: float = x0 + 3000.0
		draw_rect(Rect2(x0, -1600, 3000, 760), arriba)
		Pinta.grad(self, Rect2(x0, -840, 3000, 840), arriba, abajo)
		var i0: int = int(floorf(x0 / VANO))
		var i1: int = int(ceilf(x1 / VANO))
		for i in range(i0, i1):
			_vano(i * VANO, i)
		for i in range(i0, i1 + 1):
			var x: float = i * VANO
			draw_primitive(PackedVector2Array([Vector2(x - 30, -1600), Vector2(x + 30, -1600), Vector2(x + 30, 0), Vector2(x - 30, 0)]),
				PackedColorArray([arriba.lightened(0.06), arriba, abajo.darkened(0.3), abajo.lightened(0.12)]), PackedVector2Array())
			draw_rect(Rect2(x - 3, -730, 6, 640), Color(tira, 0.5))
			draw_rect(Rect2(x - 44, -40, 88, 40), abajo.darkened(0.35))
		draw_rect(Rect2(x0, -22, 3000, 22), arriba)
		_encima(x0, x1)

	func _vano(_x: float, _i: int) -> void:
		pass

	func _encima(_x0: float, _x1: float) -> void:
		pass

	## Para `Ambiente`: la tira de cada pilar y un foco de techo en mitad del vano.
	func luces(cx: float) -> Array:
		var l: Array = []
		for i in range(int(floorf((cx - 1300.0) / VANO)), int(ceilf((cx + 1300.0) / VANO)) + 1):
			l.append([i * VANO, 26.0, 0.9, tira, 0.0, 0.0])
			l.append([(i + 0.5) * VANO, 120.0, 0.55, tira, 760.0, 440.0])
		return l


## Archivo de registros: columnas de fichas que nadie debería tener.
class Registros extends Sala:
	var volcado: float = 0.0        # 0..1: las pruebas ya copiadas viran a verde
	var alarma: float = 0.0

	func _vano(x: float, i: int) -> void:
		for k in 3:
			var r := Rect2(x + 48.0 + k * 152.0, -640, 136, 600)
			Pinta.grad(self, r, Color("#1c2330"), Color("#12161f"))
			draw_rect(r, Color(LUZ, 0.13), false, 2.0)
			for f in 13:
				var y: float = r.position.y + 18.0 + f * 45.0
				draw_rect(Rect2(r.position.x + 12, y, 112, 30), Color("#0a0d13"))
				var s: int = absi(i * 31 + k * 17 + f * 7)
				var c: Color = CARMIN if s % 6 == 0 else LUZ
				c = c.lerp(VERDE, clampf(volcado * 1.4 - float(s % 10) * 0.04, 0.0, 1.0))
				for b in 5:
					draw_rect(Rect2(r.position.x + 18.0 + b * 20.0, y + 10, 13, 9), Color(c, 0.18 + 0.55 * float(sin(t * (1.1 + 0.2 * (s % 5)) + b + s) > 0.1)))

	func _encima(x0: float, x1: float) -> void:
		# raíl del brazo que ordena las fichas
		draw_rect(Rect2(x0, -712, x1 - x0, 16), ACERO_2)
		var x: float = 900.0 + 700.0 * sin(t * 0.32)
		draw_rect(Rect2(x - 40, -730, 80, 40), ACERO_4)
		draw_line(Vector2(x, -690), Vector2(x, -430.0 + 90.0 * sin(t * 0.9)), ACERO_3, 10.0)
		if alarma > 0.0:
			draw_rect(Rect2(x0, -1600, x1 - x0, 1600), Color(CARMIN, 0.10 * alarma * (0.5 + 0.5 * sin(t * 5.0))))


## Muelle de carga subterráneo.
class Muelle extends Sala:
	func _vano(x: float, i: int) -> void:
		if posmod(i, 2) == 0:
			var r := Rect2(x + 74, -430, 392, 412)
			draw_rect(r.grow(14.0), ACERO_0)
			Pinta.grad(self, r, ACERO_3, ACERO_1)
			for k in 8:
				draw_line(Vector2(r.position.x, r.position.y + k * 52.0), Vector2(r.end.x, r.position.y + k * 52.0), Color(0, 0, 0, 0.4), 4.0)
			for k2 in 8:
				var bx: float = r.position.x + 8.0 + k2 * 46.0
				draw_colored_polygon(PackedVector2Array([Vector2(bx, -18), Vector2(bx + 20.0, -18), Vector2(bx + 38.0, -46), Vector2(bx + 18.0, -46)]), Color(AMBAR, 0.5))
		else:
			for f in 2:
				for k in 2:
					var c := Rect2(x + 96.0 + k * 186.0, -152.0 - f * 136.0, 170, 130)
					Pinta.grad(self, c, ACERO_4.darkened(0.12 * f), ACERO_2)
					draw_rect(c, Color(0, 0, 0, 0.5), false, 4.0)
					Pinta.emblema(self, c.get_center(), 26.0, Color(CARMIN, 0.65))

	func _encima(x0: float, x1: float) -> void:
		for k in 3:
			draw_line(Vector2(x0, -640.0 - k * 46.0), Vector2(x1, -640.0 - k * 46.0), [ACERO_2, ACERO_1, ACERO_3][k], 26.0)
			draw_line(Vector2(x0, -650.0 - k * 46.0), Vector2(x1, -650.0 - k * 46.0), Color(1, 1, 1, 0.06), 4.0)


## Refugio de Katma: antigua depuradora. Lo único cálido del planeta.
class Refugio extends Sala:
	const TUBO := Color("#3c3436")
	const CALIDA := Color(1.0, 0.76, 0.46)
	## Hoja de `herramientas/retratos_korugar.py`: 12 columnas de 80 x 108, a doble tamaño.
	const HOJA := "res://assets/art/vecinos/retratos.png"
	const RETRATOS := 54            # por pared, en nueve columnas
	const EL_388 := 22              # el cuñado de Katma

	## Retratos dibujados a mano, clavados uno a uno, y una repisa con velas.
	func _desaparecidos(x: float, desde: int) -> void:
		draw_rect(Rect2(x + 66, -452, 408, 350), Color("#1a1517"))
		Pinta.grad(self, Rect2(x + 72, -446, 396, 338), Color("#4a3a32"), Color("#2e2422"))
		var tex: Texture2D = RigBase.sprite(HOJA)
		if tex != null:
			# por pasadas (sombras, papeles, chinchetas): así cada una va en un solo lote de dibujo
			for pasada in 3:
				for k in RETRATOS:
					var n: int = desde + k
					var c := Vector2(x + 98.0 + (k % 9) * 43.0, -418.0 + (k / 9) * 56.0)
					c += Vector2(float(posmod(n * 7, 5)) - 2.0, float(posmod(n * 11, 5)) - 2.0)
					draw_set_transform(c, (float(posmod(n * 13, 9)) - 4.0) * 0.014)
					match pasada:
						0:
							draw_rect(Rect2(-18, -24, 40, 54), Color(0, 0, 0, 0.35))
						1:
							draw_texture_rect_region(tex, Rect2(-20, -27, 40, 54), Rect2(n % 12 * 80, n / 12 * 108, 80, 108), Color(0.94, 0.88, 0.8))
						2:
							if n == EL_388:   # la hermana de Katma le cambia el lazo
								draw_colored_polygon(PackedVector2Array([Vector2(-20, -15), Vector2(-8, -27), Vector2(-1, -27), Vector2(-20, -8)]), CARMIN)
							draw_rect(Rect2(-1.8, -25.8, 3.6, 3.6), Color("#c9ccd6") if posmod(n, 3) else CARMIN)
			draw_set_transform(Vector2.ZERO)
		# repisa
		Pinta.grad(self, Rect2(x + 78, -72, 384, 10), Color("#7a5c48"), Color("#4a372c"))
		for k in 7:
			var v := Vector2(x + 112.0 + k * 52.0, -72.0)
			var alto: float = 12.0 + 5.0 * float(posmod(k * 5, 4))
			var llama: float = 0.8 + 0.2 * sin(t * (6.0 + k) + k * 2.0)
			draw_rect(Rect2(v.x - 4, v.y - alto, 8, alto), Color("#d8cbb8"))
			RigBase.mancha(self, v - Vector2(0, alto + 6.0), 26.0, Color(1.0, 0.7, 0.36, 0.3 * llama))
			draw_colored_polygon(PackedVector2Array([v + Vector2(-2.6, -alto - 2.0), v + Vector2(0, -alto - 5.0 - 7.0 * llama), v + Vector2(2.6, -alto - 2.0), v + Vector2(0, -alto)]), Color(1.0, 0.86, 0.56))

	func _init() -> void:
		arriba = Color("#0d0c10")
		abajo = Color("#332b2c")
		tira = Color(1.0, 0.72, 0.42)

	func _vano(x: float, i: int) -> void:
		# bóveda y tuberías
		draw_arc(Vector2(x + VANO * 0.5, -470), 238.0, PI, TAU, 40, Color("#4a4042"), 20.0, true)
		draw_rect(Rect2(x + 32, -470, 20, 452), TUBO)
		draw_rect(Rect2(x + VANO - 52, -470, 20, 452), TUBO)
		match posmod(i, 3):
			0:  # cajas de papel: lo que no pasa por la red no se puede borrar
				for f in 4:
					draw_rect(Rect2(x + 90, -100.0 - f * 92.0, 360, 9), Color("#5a4a40"))
					for k in 6:
						var hh: float = 44.0 + float(posmod(k * 5 + f * 3 + i, 4)) * 8.0
						Pinta.grad(self, Rect2(x + 100.0 + k * 58.0, -100.0 - f * 92.0 - hh, 48, hh), Color("#8a745c"), Color("#5c4a3b"))
						draw_rect(Rect2(x + 110.0 + k * 58.0, -88.0 - f * 92.0 - hh, 28, 12), Color("#d9cbb2"))
			1:  # pared de caras: los que faltan
				_desaparecidos(x, posmod(i / 3, 2) * RETRATOS)
			2:  # depósito
				Pinta.grad(self, Rect2(x + 130, -400, 280, 382), Color("#566068"), Color("#2a3036"))
				for k in 3:
					draw_rect(Rect2(x + 124, -360.0 + k * 130.0, 292, 12), Color("#6d7880"))
				draw_circle(Vector2(x + 270, -206), 40.0, Color("#20262b"))
				draw_arc(Vector2(x + 270, -206), 40.0, 0.0, TAU, 32, Color("#7d8a92"), 7.0, true)
		# lámpara colgada
		var l := Vector2(x + VANO * 0.5 + sin(t * 0.8 + i) * 7.0, -486)
		draw_line(Vector2(x + VANO * 0.5, -700), l, Color("#1c1a1c"), 4.0, true)
		draw_colored_polygon(PackedVector2Array([l + Vector2(-10, -8), l + Vector2(10, -8), l + Vector2(38, 18), l + Vector2(-38, 18)]), Color("#2c2628"))
		RigBase.mancha(self, l + Vector2(0, 22), 150.0, Color(1.0, 0.7, 0.38, 0.2))
		draw_polygon(PackedVector2Array([l + Vector2(-34, 18), l + Vector2(34, 18), Vector2(l.x + 210, -10), Vector2(l.x - 210, -10)]),
			PackedColorArray([Color(CALIDA, 0.2), Color(CALIDA, 0.2), Color(CALIDA, 0.0), Color(CALIDA, 0.0)]))


# ---------------------------------------------------------------- piezas de juego

## Vecinos que colaboran con Katma. Avanzan hacia la salida si Hal va con ellos y se agachan
## cuando los apuntan (`cubiertos`, lo pone el nivel).
class Colaboradores extends Actor:
	const ROPA := [2, 4, 1]
	const CERCA := 430.0
	var meta_x: float = 3000.0
	var hp: float = 100.0
	var max_hp: float = 100.0
	var cubiertos: bool = false
	var a_salvo: bool = false
	var perdidos: bool = false
	var on_fin: Callable = Callable()      # (a salvo)
	var barra: bool = true                 # se ve cuánto aguantan
	var _gente: Array[LanternRig] = []
	var _paso: float = 0.0
	var _golpe: float = 0.0

	func _ready() -> void:
		shadow_r = 120.0
		for i in 3:
			var r := VecinoRig.new()
			r.skin = Color("#c4566e")
			r.skin_dk = r.skin.darkened(0.4)
			r.hand_col = r.skin
			r.dress(ROPA[i])
			r.position = Vector2(-86.0 + i * 82.0, float(i % 2) * 10.0)
			add_child(r)
			r.set_pose(Hal.POSES["idle"], 100.0)
			r.snap_pose()
			_gente.append(r)
		sync_pos()

	func danar(d: float) -> void:
		if a_salvo or perdidos:
			return
		hp = maxf(0.0, hp - d)
		_golpe = 1.0
		level.burst("spark", wx, wz, 90.0, AMBAR, 1.2)
		Sfx.play("hurt", -6.0, 0.1, 0.9)
		if hp <= 0.0:
			perdidos = true
			if on_fin.is_valid():
				on_fin.call(false)

	func _process(delta: float) -> void:
		_golpe = maxf(0.0, _golpe - delta * 2.0)
		var h: Actor = level.hal
		var anda: bool = not a_salvo and not perdidos and not cubiertos and not level.cine.active and absf(h.wx - wx) < CERCA
		if anda:
			wx += 165.0 * delta
			_paso += delta * 8.0
			if wx >= meta_x:
				a_salvo = true
				if on_fin.is_valid():
					on_fin.call(true)
		for i in _gente.size():
			var r: LanternRig = _gente[i]
			r.facing = 1
			r.modulate = Color.WHITE.lerp(Color(1.6, 1.1, 1.0), _golpe)
			if cubiertos and not a_salvo:
				r.set_pose({"lean": 0.5, "head": 0.25, "l_sh": 2.0, "l_el": 1.6, "r_sh": 2.1, "r_el": 1.7, "l_hip": 1.2, "l_knee": 1.9, "r_hip": 1.0, "r_knee": 2.0, "drop": 28.0}, 8.0)
			elif anda:
				var s: float = sin(_paso + i * 1.3)
				r.set_pose({"lean": 0.14, "head": 0.06, "l_sh": -s * 0.45, "l_el": 0.6, "r_sh": s * 0.45, "r_el": 0.6,
					"l_hip": s * 0.45, "l_knee": maxf(0.0, -s) * 0.8 + 0.1, "r_hip": -s * 0.45, "r_knee": maxf(0.0, s) * 0.8 + 0.1, "drop": 0.0}, 14.0)
			else:
				r.set_pose(Hal.POSES["idle"], 6.0)
		sync_pos()

	func _draw() -> void:
		super()
		if a_salvo or not barra:
			return
		var k: float = hp / max_hp
		draw_rect(Rect2(-90, -238, 180, 10), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-88, -236, 176.0 * k, 6), VERDE if k > 0.35 else Color(1.0, 0.5, 0.3))


## Torreta del muelle: apunta al grupo, avisa con un hilo de luz y descarga. Solo la para el
## ESCUDO de Hal junto a ellos. Se inutiliza con un golpe, un disparo o el gancho.
class Torreta extends Actor:
	const APUNTA := 1.5
	const DESCARGA := 1.0
	const PAUSA := 2.2
	var grupo: Colaboradores
	var rota: bool = false
	var alcance: float = 900.0
	var paradas: int = 0            # descargas frenadas con el escudo
	var _reloj: float = 0.0
	var _t: float = 0.0
	var _ang: float = PI * 0.5
	var _tic: float = 0.0
	var _contada: bool = false

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func is_target() -> bool:
		return not rota

	func pide_gancho() -> bool:
		return not rota

	func box() -> Array:
		return [wx - 54.0, wx + 54.0, wz, 160.0, alt - 60.0, alt + 50.0]

	func take_hit(_info: Dictionary) -> bool:
		if rota:
			return false
		rompe()
		return true

	func pulled(_por: Actor) -> void:
		rompe()

	func rompe() -> void:
		if rota:
			return
		rota = true
		level.targets.erase(self)
		level.burst("boom", wx, wz, alt, AMBAR, 0.7)
		level.add_score("constructs", 150)
		Sfx.play("explode", -8.0, 0.05, 1.3)

	func activa() -> bool:
		return not rota and is_instance_valid(grupo) and not grupo.a_salvo and not grupo.perdidos and absf(grupo.wx - wx) < alcance

	func apuntando() -> bool:
		return activa() and _reloj < APUNTA + DESCARGA

	## Hal cubre al grupo con el escudo.
	func cubierto() -> bool:
		var h: Hal = level.hal
		return h.shielding and absf(h.wx - grupo.wx) < 250.0 and absf(h.wz - grupo.wz) < 150.0 and h.alt < 220.0

	func _process(delta: float) -> void:
		_t += delta
		if activa() and not level.cine.active and level.hal.state != "dead":
			_ang = lerp_angle(_ang, (Vector2(grupo.wx, Actor.screen_y(grupo.wz, 90.0)) - position).angle(), clampf(delta * 6.0, 0.0, 1.0))
			_reloj += delta
			if _reloj >= APUNTA and _reloj < APUNTA + DESCARGA:
				_tic -= delta
				if _tic <= 0.0:
					_tic = 0.2
					_dispara()
			elif _reloj >= APUNTA + DESCARGA + PAUSA:
				_reloj = 0.0
				_contada = false
		sync_pos()

	func _dispara() -> void:
		var h: Hal = level.hal
		var tapa: bool = cubierto()
		var fin := Vector3(grupo.wx, grupo.wz, 90.0)
		if tapa:
			fin = Vector3(h.wx + (150.0 if wx > h.wx else -150.0), h.wz, 190.0)
		level.beam(Vector3(wx, wz, alt), fin, Color(1.0, 0.45, 0.35))
		if not tapa:
			grupo.danar(3.4 + 0.9 * Game.diff())
			return
		level.burst("guard", fin.x, fin.y, fin.z, VERDE, 0.6)
		if not _contada:
			_contada = true
			paradas += 1
			level.add_score("objectives", 80)

	func _draw() -> void:
		draw_line(Vector2(0, -70), Vector2(0, 0), ACERO_2, 22.0)
		draw_rect(Rect2(-46, -88, 92, 22), ACERO_1)
		draw_set_transform(Vector2.ZERO, PI * 0.5 if rota else _ang, Vector2.ONE)
		draw_polygon(PackedVector2Array([Vector2(-34, -24), Vector2(26, -20), Vector2(26, 20), Vector2(-34, 24)]), PackedColorArray([ACERO_2, ACERO_4, ACERO_2, ACERO_0]))
		for s: float in [-9.0, 9.0]:
			draw_line(Vector2(20, s), Vector2(70, s), Color("#0c0f14"), 9.0)
		draw_circle(Vector2(-6, 0), 8.0, Color(0.2, 0.2, 0.24) if rota else CARMIN)
		if apuntando() and _reloj < APUNTA:
			var d: float = (Vector2(grupo.wx, Actor.screen_y(grupo.wz, 90.0)) - position).length() / scale.x
			var k: float = _reloj / APUNTA
			draw_line(Vector2(70, 0), Vector2(d, 0), Color(1.0, 0.3, 0.25, 0.25 + 0.6 * k), 1.5 + 3.5 * k, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
