class_name ManorKit
extends RefCounted
## MANSIÓN WAYNE AL COMPLETO (Capítulo 8B y Modo Libre). Arquitectura neo-noir
## en estancias conectadas por arcos, sin cargas:
##   Terraza y jardines (lluvia, Gotham en el horizonte) · Biblioteca y Salón
##   Galería · Vestíbulo y Gran Escalinata (retrato de Thomas y Martha Wayne) ·
##   Estudio privado de Bruce (chimenea, escritorio y el gran reloj de pie que
##   abre el paso a la Batcueva).
## El decorado es estático (se dibuja una vez); solo se animan las ventanas con
## lluvia, el fuego y el péndulo del reloj.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const Manor2 := preload("res://scenes/chapters/chapter2_wayne_manor.gd")

## Estancias (x en el mundo, relativas al origen de la mansión).
const LEFT := -420.0
const TERRACE_END := 1500.0
const LIBRARY_END := 3400.0
const HALL_END := 5600.0
const RIGHT := 7000.0
const VISTA_X := 560.0
const FAMILY_CASE_X := 2160.0
const TRAVEL_CASE_X := 2760.0
const GALLERY_X := 3160.0
const PORTRAIT_X := 3960.0
const ALFRED_X := 4360.0
const WARDROBE_X := 5820.0
const FIRE_X := 6160.0
const DESK_X := 6520.0
const CLOCK_X := 6860.0
const WINDOWS := [1880.0, 3560.0, 4960.0]


static func build(level: ChapterLevel, ox: float, dawn: float = 0.0, rain: bool = true) -> Dictionary:
	var w: Node2D = level.world
	var d := {}
	var sky := TerraceSky.new()
	sky.position = Vector2(ox, 0)
	sky.dawn = dawn
	w.add_child(sky)
	d["sky"] = sky
	var shell := ManorShell.new()
	shell.position = Vector2(ox, 0)
	w.add_child(shell)
	d["shell"] = shell
	for wx in WINDOWS:
		var win := RainWindow.new()
		win.position = Vector2(ox + float(wx), -980)
		win.rain = rain
		win.dawn = dawn
		w.add_child(win)
	var portrait := FamilyPortrait.new()
	portrait.position = Vector2(ox + PORTRAIT_X, -60)
	w.add_child(portrait)
	for cx in [2400.0, 3900.0, 4700.0, 6300.0]:
		var c = Manor2.Chandelier.new()
		c.position = Vector2(ox + cx, -720)
		w.add_child(c)
	var fire = Manor2.Fireplace.new()
	fire.position = Vector2(ox + FIRE_X, 0)
	w.add_child(fire)
	var clock := GrandClock.new()
	clock.position = Vector2(ox + CLOCK_X, 0)
	w.add_child(clock)
	d["clock"] = clock
	# luz cálida de lámparas de mesa en biblioteca y estudio
	for lx in [1900.0, 2900.0, DESK_X]:
		var l := PointLight2D.new()
		l.texture = FX.radial_texture()
		l.texture_scale = 4.0
		l.energy = 0.8
		l.color = Color(1.0, 0.78, 0.5)
		l.position = Vector2(ox + lx, -200)
		w.add_child(l)
	return d


## Cielo exterior de la terraza: noche de tormenta o alba (dawn 0..1), con el
## horizonte iluminado de Gotham y la Torre Wayne.
class TerraceSky:
	extends Node2D
	var dawn: float = 0.0

	func _ready() -> void:
		z_index = -7

	func set_dawn(v: float) -> void:
		dawn = v
		queue_redraw()

	func _draw() -> void:
		var top := Color("#05080f").lerp(Color("#3b4a66"), dawn)
		var low := Color("#0d1626").lerp(Color("#d89a6a"), dawn)
		var steps: int = 12
		for i in steps:
			var k: float = float(i) / float(steps - 1)
			draw_rect(Rect2(LEFT - 900, -1900 + i * 160.0, TERRACE_END - LEFT + 900, 162), top.lerp(low, k))
		if dawn > 0.05:
			draw_circle(Vector2(240, -330), 70.0, Color(1.0, 0.86, 0.6, 0.5 * dawn))
			draw_circle(Vector2(240, -330), 140.0, Color(1.0, 0.75, 0.5, 0.12 * dawn))
		# Gotham en el horizonte, al otro lado del río
		var rr := RandomNumberGenerator.new()
		rr.seed = 1939
		var x: float = LEFT - 900.0
		while x < TERRACE_END:
			var wd: float = rr.randf_range(30.0, 80.0)
			var h: float = rr.randf_range(90.0, 360.0)
			if absf(x - 820.0) < 50.0:
				h = 520.0
			var bcol := Color("#070a10").lerp(Color("#2a2730"), dawn * 0.6)
			draw_rect(Rect2(x, -150.0 - h, wd, h), bcol)
			for k in int(h / 22.0):
				if rr.randf() < 0.3:
					draw_rect(Rect2(x + rr.randf_range(4, wd - 8), -150.0 - h + 10 + k * 22.0, 4, 5), Color(0.95, 0.75, 0.42, 0.65 * (1.0 - dawn * 0.8)))
			x += wd + 4.0
		draw_rect(Rect2(LEFT - 900, -160, TERRACE_END - LEFT + 900, 30), Color("#0a0f18").lerp(Color("#6a5a5a"), dawn * 0.5))


## Paredes, suelos, techos y mobiliario estático de todas las estancias.
class ManorShell:
	extends Node2D

	func _ready() -> void:
		z_index = -6

	func _draw() -> void:
		_terrace()
		_library()
		_hall()
		_study()
		_arches()

	# ---------------------------------------------------------- terraza
	func _terrace() -> void:
		# losas de piedra mojada y balaustrada
		draw_rect(Rect2(LEFT, -18, TERRACE_END - LEFT, 18), Color("#2a2c30"))
		var x: float = LEFT
		while x < TERRACE_END - 60.0:
			draw_rect(Rect2(x, -150, 16, 132), Color("#3b3d42"))
			draw_circle(Vector2(x + 8, -96), 9.0, Color("#3b3d42"))
			x += 44.0
		draw_rect(Rect2(LEFT, -166, TERRACE_END - LEFT - 60.0, 18), Color("#4a4c52"))
		draw_rect(Rect2(LEFT, -150, TERRACE_END - LEFT - 60.0, 6), Color("#2a2c30"))
		# setos recortados y macetones
		for hx in [-260.0, 140.0, 980.0]:
			draw_rect(Rect2(hx - 70, -90, 140, 72), Color("#0f1a12"))
			draw_circle(Vector2(hx - 30, -90), 34.0, Color("#122016"))
			draw_circle(Vector2(hx + 26, -96), 40.0, Color("#122016"))
		# estatua de piedra sobre pedestal
		draw_rect(Rect2(1160, -260, 90, 242), Color("#35373c"))
		draw_circle(Vector2(1205, -330), 34.0, Color("#3d3f45"))
		draw_colored_polygon(PackedVector2Array([Vector2(1160, -300), Vector2(1250, -300), Vector2(1234, -262), Vector2(1176, -262)]), Color("#3d3f45"))
		# fachada de la mansión con las puertas acristaladas
		draw_rect(Rect2(TERRACE_END - 60, -1300, 60, 1300), Color("#2a2522"))
		draw_rect(Rect2(TERRACE_END - 200, -420, 140, 420), Color("#1a1512"))
		draw_rect(Rect2(TERRACE_END - 190, -410, 120, 400), Color(0.95, 0.72, 0.42, 0.18))
		draw_line(Vector2(TERRACE_END - 130, -410), Vector2(TERRACE_END - 130, -10), Color("#1a1512"), 4.0)
		# farol de jardín
		draw_line(Vector2(620, -18), Vector2(620, -300), Color("#1a1a1d"), 6.0)
		draw_rect(Rect2(600, -340, 40, 44), Color("#1a1a1d"))
		draw_rect(Rect2(606, -334, 28, 32), Color(1.0, 0.8, 0.5, 0.55))

	# ---------------------------------------------------------- biblioteca
	func _library() -> void:
		var a: float = TERRACE_END
		var b: float = LIBRARY_END
		_room(a, b, Color("#1a130e"), Color("#22180f"))
		# estanterías de madera oscura hasta el techo
		var x: float = a + 40.0
		var rr := RandomNumberGenerator.new()
		rr.seed = 1887
		while x < b - 200.0:
			if absf(x - FAMILY_CASE_X) < 230.0 or absf(x - TRAVEL_CASE_X) < 230.0:
				x += 60.0
				continue
			draw_rect(Rect2(x, -1000, 160, 980), Color("#140d08"))
			for s in 9:
				var sy: float = -980.0 + s * 106.0
				draw_rect(Rect2(x, sy + 96, 160, 10), Color("#2a1c12"))
				var bx: float = x + 6.0
				while bx < x + 150.0:
					var bw: float = rr.randf_range(8.0, 16.0)
					var bh: float = rr.randf_range(60.0, 92.0)
					var hue: Color = [Color("#3a1a14"), Color("#1d2a3a"), Color("#2a2a1a"), Color("#3a2a14"), Color("#1a2a20")][rr.randi() % 5]
					draw_rect(Rect2(bx, sy + 96 - bh, bw, bh), hue)
					if rr.randf() < 0.3:
						draw_line(Vector2(bx + 2, sy + 96 - bh + 10), Vector2(bx + bw - 2, sy + 96 - bh + 10), GOLD.darkened(0.5), 1.0)
					bx += bw + 1.0
			x += 200.0
		# escalera de biblioteca con raíl de latón
		draw_line(Vector2(a + 40, -1010), Vector2(b - 280, -1010), GOLD.darkened(0.45), 4.0)
		draw_line(Vector2(a + 480, -1004), Vector2(a + 380, -10), Color("#3a2a1e"), 5.0)
		draw_line(Vector2(a + 540, -1004), Vector2(a + 440, -10), Color("#3a2a1e"), 5.0)
		for i in 14:
			var k: float = float(i) / 13.0
			draw_line(Vector2(a + 480 - 100 * k, -1004 + 994 * k), Vector2(a + 540 - 100 * k, -1004 + 994 * k), Color("#3a2a1e"), 3.0)
		# vitrinas: familia Wayne y viaje / entrenamiento
		_case(FAMILY_CASE_X, "FAMILIA WAYNE")
		# maletín médico de Thomas Wayne y una fotografía enmarcada
		draw_rect(Rect2(FAMILY_CASE_X - 120, -210, 110, 70), Color("#2a1a10"))
		draw_rect(Rect2(FAMILY_CASE_X - 80, -226, 30, 16), Color("#2a1a10"), false, 3.0)
		draw_rect(Rect2(FAMILY_CASE_X - 70, -190, 10, 30), Color("#d8d1c2"))
		draw_rect(Rect2(FAMILY_CASE_X - 80, -180, 30, 10), Color("#d8d1c2"))
		draw_rect(Rect2(FAMILY_CASE_X + 30, -300, 90, 120), GOLD.darkened(0.3))
		draw_rect(Rect2(FAMILY_CASE_X + 38, -292, 74, 104), Color("#2a2420"))
		draw_circle(Vector2(FAMILY_CASE_X + 62, -262), 12.0, Color("#8a7060"))
		draw_circle(Vector2(FAMILY_CASE_X + 88, -258), 11.0, Color("#9a7a66"))
		draw_circle(Vector2(FAMILY_CASE_X + 75, -232), 7.0, Color("#a8866e"))
		_case(TRAVEL_CASE_X, "VIAJE · 1998-2011")
		# espada de entrenamiento del santuario, mapa del Himalaya y cuaderno
		draw_line(Vector2(TRAVEL_CASE_X - 150, -170), Vector2(TRAVEL_CASE_X + 40, -330), Color("#b8bcc2"), 4.0)
		draw_line(Vector2(TRAVEL_CASE_X - 150, -170), Vector2(TRAVEL_CASE_X - 125, -191), Color("#2a1c12"), 8.0)
		draw_colored_polygon(PackedVector2Array([Vector2(TRAVEL_CASE_X + 40, -310), Vector2(TRAVEL_CASE_X + 140, -330), Vector2(TRAVEL_CASE_X + 150, -220), Vector2(TRAVEL_CASE_X + 50, -200)]), Color("#8f8468"))
		draw_polyline(PackedVector2Array([Vector2(TRAVEL_CASE_X + 60, -230), Vector2(TRAVEL_CASE_X + 90, -290), Vector2(TRAVEL_CASE_X + 110, -260), Vector2(TRAVEL_CASE_X + 135, -310)]), Color("#5a4a3a"), 2.0)
		draw_rect(Rect2(TRAVEL_CASE_X - 40, -170, 70, 26), Color("#3a2414"))
		# Salón Galería: cuadros con marco dorado
		for i in 3:
			var gx: float = GALLERY_X - 80.0 + i * 70.0
			var gy: float = -640.0 + (i % 2) * 120.0
			draw_rect(Rect2(gx - 4, gy - 4, 60, 84), GOLD.darkened(0.35))
			draw_rect(Rect2(gx, gy, 52, 76), [Color("#2a3a3a"), Color("#3a2a1a"), Color("#1a2a3a")][i])
		# escritorio de lectura y lámpara verde
		draw_rect(Rect2(1820, -110, 180, 14), Color("#3a2a1e"))
		draw_rect(Rect2(1830, -96, 12, 96), Color("#2a1d14"))
		draw_rect(Rect2(1978, -96, 12, 96), Color("#2a1d14"))
		draw_rect(Rect2(1880, -150, 50, 14), Color("#1f4a2a"))
		draw_line(Vector2(1905, -136), Vector2(1905, -110), GOLD.darkened(0.3), 3.0)

	func _case(cx: float, text: String) -> void:
		draw_rect(Rect2(cx - 190, -120, 380, 120), Color("#2a1d14"))
		draw_rect(Rect2(cx - 180, -380, 360, 260), Color(0.06, 0.05, 0.04, 0.9))
		draw_rect(Rect2(cx - 180, -380, 360, 260), GOLD.darkened(0.4), false, 3.0)
		draw_line(Vector2(cx - 160, -370), Vector2(cx - 90, -130), Color(1, 1, 1, 0.05), 10.0)
		draw_rect(Rect2(cx - 70, -112, 140, 18), GOLD.darkened(0.35))
		draw_string(UIKit.mono_font(), Vector2(cx - 68, -98), text, HORIZONTAL_ALIGNMENT_CENTER, 136, 11, Color("#1a130b"))

	# ---------------------------------------------------------- vestíbulo
	func _hall() -> void:
		var a: float = LIBRARY_END
		var b: float = HALL_END
		_room(a, b, Color("#1c140f"), Color("#231912"))
		# columnas
		for cx in [a + 60.0, 4560.0, b - 60.0]:
			draw_rect(Rect2(cx - 34, -1060, 68, 1060), Color("#2e2620"))
			draw_rect(Rect2(cx - 44, -1080, 88, 28), Color("#3a312a"))
			draw_rect(Rect2(cx - 44, -40, 88, 40), Color("#3a312a"))
		# suelo ajedrezado de mármol
		var x: float = a
		var i: int = 0
		while x < b:
			draw_rect(Rect2(x, -16, 80, 16), Color("#2c2a28") if i % 2 == 0 else Color("#151311"))
			x += 80.0
			i += 1
		# Gran Escalinata hacia el rellano superior
		var sx: float = 4620.0
		for k in 11:
			draw_rect(Rect2(sx + k * 40.0, -36.0 - k * 56.0, 42, 36.0 + k * 56.0), Color("#1f1610"))
			draw_line(Vector2(sx + k * 40.0, -36.0 - k * 56.0), Vector2(sx + k * 40.0 + 40, -36.0 - k * 56.0), Color("#3a2a1e"), 3.0)
		draw_line(Vector2(sx, -150), Vector2(sx + 440, -760), GOLD.darkened(0.45), 5.0)
		for k in 10:
			draw_line(Vector2(sx + 20 + k * 42.0, -60.0 - k * 58.0), Vector2(sx + 20 + k * 42.0, -150.0 - k * 58.0), Color("#2a1d14"), 3.0)
		# alfombra roja de la escalera
		draw_colored_polygon(PackedVector2Array([Vector2(sx + 8, -20), Vector2(sx + 30, -20), Vector2(sx + 450, -600), Vector2(sx + 430, -600)]), Color(0.35, 0.08, 0.08, 0.6))
		# rellano y barandilla
		draw_rect(Rect2(5040, -620, 520, 24), Color("#2a1d14"))
		draw_line(Vector2(5040, -700), Vector2(b, -700), GOLD.darkened(0.45), 4.0)
		for k in 13:
			draw_line(Vector2(5050 + k * 40.0, -700), Vector2(5050 + k * 40.0, -620), Color("#2a1d14"), 3.0)
		# consola con flores junto a Alfred
		draw_rect(Rect2(ALFRED_X + 120, -120, 160, 14), Color("#3a2a1e"))
		draw_rect(Rect2(ALFRED_X + 130, -106, 10, 106), Color("#2a1d14"))
		draw_rect(Rect2(ALFRED_X + 260, -106, 10, 106), Color("#2a1d14"))
		draw_rect(Rect2(ALFRED_X + 180, -170, 30, 50), Color("#cfd6dc"))
		for k in 5:
			draw_circle(Vector2(ALFRED_X + 175 + k * 10, -186 - (k % 2) * 12), 9.0, Color("#e8e4f0"))
		# placa del retrato y foco
		draw_string(UIKit.mono_font(), Vector2(a + 120, -1100), "MANSIÓN WAYNE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD.darkened(0.45))

	# ---------------------------------------------------------- estudio
	func _study() -> void:
		var a: float = HALL_END
		var b: float = RIGHT
		_room(a, b, Color("#160f0b"), Color("#1d140e"))
		# estanterías bajas a los lados de la chimenea
		for sx in [FIRE_X - 380.0, FIRE_X + 230.0]:
			draw_rect(Rect2(sx, -640, 150, 620), Color("#120b07"))
			for s in 6:
				draw_rect(Rect2(sx, -640 + s * 100 + 90, 150, 10), Color("#2a1c12"))
				for bk in 7:
					draw_rect(Rect2(sx + 8 + bk * 19, -640 + s * 100 + 20 + (bk % 3) * 6, 15, 70 - (bk % 3) * 6), [Color("#3a1a14"), Color("#1d2a3a"), Color("#2a2a1a")][bk % 3])
		# chimenea de piedra (el fuego es una pieza animada)
		draw_rect(Rect2(FIRE_X - 220, -320, 440, 320), Color("#2a2522"))
		draw_rect(Rect2(FIRE_X - 250, -340, 500, 28), Color("#3a332e"))
		draw_rect(Rect2(FIRE_X - 140, -220, 280, 220), Color("#0b0807"))
		# cuadro sobre la chimenea: un paisaje de la Gotham antigua
		draw_rect(Rect2(FIRE_X - 130, -620, 260, 200), GOLD.darkened(0.35))
		draw_rect(Rect2(FIRE_X - 118, -608, 236, 176), Color("#1a2230"))
		draw_rect(Rect2(FIRE_X - 118, -470, 236, 38), Color("#0d1118"))
		for k in 6:
			draw_rect(Rect2(FIRE_X - 110 + k * 38, -540 + (k % 3) * 20, 24, 108 - (k % 3) * 20), Color("#0f141c"))
		# sillones
		for sx in [FIRE_X - 330.0, FIRE_X + 250.0]:
			draw_rect(Rect2(sx, -150, 90, 130), Color("#3a1414"))
			draw_rect(Rect2(sx - 8, -110, 106, 60), Color("#4a1a1a"))
		# escritorio de Bruce: madera oscura, lámpara, portátil de WayneTech y papeles
		draw_rect(Rect2(DESK_X - 160, -120, 320, 20), Color("#2e1f15"))
		draw_rect(Rect2(DESK_X - 150, -100, 90, 100), Color("#241810"))
		draw_rect(Rect2(DESK_X + 60, -100, 90, 100), Color("#241810"))
		draw_rect(Rect2(DESK_X - 40, -170, 80, 50), Color("#15181f"))
		draw_rect(Rect2(DESK_X - 34, -164, 68, 38), Color(0.56, 0.7, 0.77, 0.25))
		draw_rect(Rect2(DESK_X + 70, -134, 50, 14), Color("#d8d2c2"))
		draw_line(Vector2(DESK_X - 110, -120), Vector2(DESK_X - 110, -200), GOLD.darkened(0.3), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(DESK_X - 140, -200), Vector2(DESK_X - 80, -200), Vector2(DESK_X - 96, -232), Vector2(DESK_X - 124, -232)]), Color("#1f4a2a"))
		# globo terráqueo
		draw_line(Vector2(DESK_X + 220, -10), Vector2(DESK_X + 220, -120), Color("#2a1d14"), 5.0)
		draw_circle(Vector2(DESK_X + 220, -160), 40.0, Color("#3a4a5a"))
		draw_arc(Vector2(DESK_X + 220, -160), 46.0, -PI * 0.8, PI * 0.2, 16, GOLD.darkened(0.3), 3.0)
		# vestidor (cambio de identidad)
		draw_rect(Rect2(WARDROBE_X - 110, -460, 220, 460), Color("#140e0a"))
		draw_rect(Rect2(WARDROBE_X - 110, -460, 220, 460), GOLD.darkened(0.5), false, 3.0)
		draw_line(Vector2(WARDROBE_X, -460), Vector2(WARDROBE_X, 0), Color("#2a1d14"), 3.0)
		draw_circle(Vector2(WARDROBE_X - 14, -230), 5.0, GOLD.darkened(0.2))
		draw_circle(Vector2(WARDROBE_X + 14, -230), 5.0, GOLD.darkened(0.2))
		# muro final
		draw_rect(Rect2(b - 40, -1300, 80, 1300), Color("#120c08"))

	# ---------------------------------------------------------- comunes
	func _room(a: float, b: float, wall: Color, panel: Color) -> void:
		draw_rect(Rect2(a, -1300, b - a, 1300), wall)
		var x: float = a
		while x < b:
			draw_rect(Rect2(x + 10, -270, 150, 240), panel)
			draw_rect(Rect2(x + 10, -270, 150, 240), Color("#2d2118"), false, 3.0)
			x += 170.0
		draw_line(Vector2(a, -280), Vector2(b, -280), GOLD.darkened(0.55), 4.0)
		draw_line(Vector2(a, -1060), Vector2(b, -1060), GOLD.darkened(0.6), 6.0)
		draw_rect(Rect2(a, -1300, b - a, 220), Color("#0d0907"))
		draw_rect(Rect2(a, -18, b - a, 18), Color("#2a2320"))

	func _arches() -> void:
		# arcos entre estancias (sin puertas: se pasa caminando)
		for ax in [LIBRARY_END, HALL_END]:
			draw_rect(Rect2(ax - 40, -1300, 80, 760), Color("#2e2620"))
			draw_arc(Vector2(ax, -540), 120.0, PI, TAU, 20, Color("#3a312a"), 18.0)
			draw_rect(Rect2(ax - 140, -540, 26, 540), Color("#2e2620"))
			draw_rect(Rect2(ax + 114, -540, 26, 540), Color("#2e2620"))


## Ventanal alto con la tormenta (o el alba) al otro lado del cristal.
class RainWindow:
	extends Node2D
	var rain: bool = true
	var dawn: float = 0.0
	var _t: float = 0.0
	var _flash: float = 0.0
	var _next: float = 6.0

	func _ready() -> void:
		z_index = -5

	func _process(delta: float) -> void:
		_t += delta
		if rain:
			_next -= delta
			if _next <= 0.0:
				_next = randf_range(9.0, 16.0)
				_flash = 1.0
			_flash = maxf(0.0, _flash - delta * 2.2)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(-130, 0), Vector2(260, 600))
		var sky: Color = Color("#0a1020").lerp(Color("#8fa6c8"), _flash * 0.6).lerp(Color("#c9a080"), dawn)
		draw_rect(r, sky)
		draw_rect(Rect2(r.position + Vector2(0, 460), Vector2(260, 140)), Color("#05070c").lerp(Color("#3a3440"), dawn * 0.6))
		for i in 6:
			draw_rect(Rect2(r.position + Vector2(10 + i * 42.0, 400 - (i % 3) * 36.0), Vector2(30, 200)), Color("#06090f").lerp(Color("#3a3440"), dawn * 0.5))
		if rain:
			var n: int = 12 if GameState.aula_gfx() else 26
			var rr := RandomNumberGenerator.new()
			rr.seed = int(position.x)
			for i in n:
				var x: float = r.position.x + rr.randf() * r.size.x
				var y0: float = fmod(rr.randf() * r.size.y + _t * rr.randf_range(380.0, 620.0), r.size.y)
				draw_line(Vector2(x, r.position.y + y0), Vector2(x - 3.0, r.position.y + minf(y0 + 26.0, r.size.y)), Color(0.7, 0.78, 0.9, 0.35), 1.5)
		draw_rect(r, Color("#3a2a1e"), false, 12.0)
		draw_line(r.position + Vector2(130, 0), r.position + Vector2(130, 600), Color("#3a2a1e"), 6.0)
		draw_line(r.position + Vector2(0, 300), r.position + Vector2(260, 300), Color("#3a2a1e"), 6.0)
		draw_arc(r.position + Vector2(130, 0), 130.0, PI, TAU, 20, Color("#3a2a1e"), 12.0)


## Óleo de Thomas y Martha Wayne (el mismo del Capítulo 2), con su foco de latón.
class FamilyPortrait:
	extends "res://scenes/chapters/chapter2_wayne_manor.gd".ManorHall

	func _ready() -> void:
		z_index = -4

	func _process(_delta: float) -> void:
		pass

	func _draw() -> void:
		_family_portrait(0.0)


## Gran reloj de pie del estudio: abre el paso secreto a la Batcueva.
## open (0..1) desplaza el reloj y deja ver la escalera de piedra.
class GrandClock:
	extends Node2D
	var open: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -3

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# hueco del pasadizo detrás del reloj
		if open > 0.01:
			draw_rect(Rect2(-60, -440, 120, 440), Color("#050608"))
			for i in 6:
				draw_line(Vector2(-60 + i * 4, -30 - i * 60), Vector2(60, -30 - i * 60), Color(0.56, 0.7, 0.77, 0.12), 2.0)
		var ox: float = open * 130.0
		var cx: float = ox
		draw_rect(Rect2(cx - 60, -460, 120, 460), Color("#2b1c12"))
		draw_rect(Rect2(cx - 60, -460, 120, 460), GOLD.darkened(0.5), false, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 70, -460), Vector2(cx + 70, -460), Vector2(cx + 40, -500), Vector2(cx - 40, -500)]), Color("#2b1c12"))
		draw_circle(Vector2(cx, -380), 40.0, Color("#d9cfb6"))
		draw_arc(Vector2(cx, -380), 40.0, 0, TAU, 32, GOLD.darkened(0.2), 3.0)
		for k in 12:
			var a: float = TAU * float(k) / 12.0
			draw_line(Vector2(cx, -380) + Vector2(sin(a), -cos(a)) * 32.0, Vector2(cx, -380) + Vector2(sin(a), -cos(a)) * 37.0, Color("#1a1410"), 2.0)
		var ma: float = _t * 0.1
		draw_line(Vector2(cx, -380), Vector2(cx, -380) + Vector2(sin(ma), -cos(ma)) * 30.0, Color("#1a1410"), 2.0)
		draw_line(Vector2(cx, -380), Vector2(cx, -380) + Vector2(sin(ma / 12.0 + 3.6), -cos(ma / 12.0 + 3.6)) * 20.0, Color("#1a1410"), 3.0)
		draw_rect(Rect2(cx - 40, -320, 80, 280), Color(0.08, 0.05, 0.03, 0.9))
		var sw: float = sin(_t * 2.4) * 0.3
		draw_line(Vector2(cx, -310), Vector2(cx, -310) + Vector2(sin(sw), cos(sw)) * 200.0, GOLD.darkened(0.3), 2.0)
		draw_circle(Vector2(cx, -310) + Vector2(sin(sw), cos(sw)) * 200.0, 14.0, GOLD.darkened(0.2))
