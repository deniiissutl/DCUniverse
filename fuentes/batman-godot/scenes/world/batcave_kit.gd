class_name BatcaveKit
extends RefCounted
## BATCUEVA EVOLUCIONADA (Capítulo 8 y Modo Libre).
## Tres semanas después de la cueva improvisada del Capítulo 2, Bruce Wayne y
## Alfred han convertido la gruta en una base: pasarelas metálicas limpias,
## iluminación de servicio, el Batmóvil en su plataforma, la armería con el
## traje de Kevlar y fibra de carbono, la vitrina de trofeos (el paraguas de
## Oswald Cobblepot, el módulo verde de Enygma y la bala del .38), el simulador
## holográfico, la Batcomputadora y el ascensor del reloj hacia la Mansión Wayne.
##
## Uso: var cave := BatcaveKit.build(level, origin_x) → Diccionario con las
## piezas. El decorado de fondo es estático (se dibuja una sola vez): solo se
## redibujan cada fotograma las pantallas, la cascada y los hologramas, para que
## funcione igual de fluido en Alto, Medio y Aula / Sin GPU.

const STEEL := Color("#8FB3C4")
const GOLD := Color("#C9A24B")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")
const Ch5 := preload("res://scenes/chapters/chapter5_batcave.gd")

## Posiciones relativas al origen de la cueva.
const MOUTH_X := -360.0
const CAR_X := 320.0
const TROPHY_X := 1020.0
const ARMORY_X := 1600.0
const FALLS_X := 2060.0
const COMPUTER_X := 2600.0
const SIM_X := 3420.0
const LIFT_X := 4260.0
const LEFT := -560.0
const RIGHT := 4460.0


static func build(level: ChapterLevel, ox: float) -> Dictionary:
	var w: Node2D = level.world
	var d := {}
	var shell := CaveShell.new()
	shell.position = Vector2(ox, 0)
	w.add_child(shell)
	d["shell"] = shell
	var falls := Waterfall.new()
	falls.position = Vector2(ox + FALLS_X, 0)
	w.add_child(falls)
	var mouth := CaveMouth.new()
	mouth.position = Vector2(ox + MOUTH_X, 0)
	w.add_child(mouth)
	d["mouth"] = mouth
	var deck := DeckFloor.new()
	deck.position = Vector2(ox, 0)
	w.add_child(deck)
	var car := Ch5.CaveCar.new()
	car.position = Vector2(ox + CAR_X, 0)
	w.add_child(car)
	d["car"] = car
	var trophy := TrophyCase.new()
	trophy.position = Vector2(ox + TROPHY_X, 0)
	w.add_child(trophy)
	d["trophy"] = trophy
	var armory := ArmoryCase.new()
	armory.position = Vector2(ox + ARMORY_X, 0)
	w.add_child(armory)
	d["armory"] = armory
	var comp := Batcomputer.new()
	comp.position = Vector2(ox + COMPUTER_X, 0)
	w.add_child(comp)
	d["computer"] = comp
	var sim := CombatSimulator.new()
	sim.position = Vector2(ox + SIM_X, 0)
	sim.level = level
	w.add_child(sim)
	d["sim"] = sim
	var lift := ClockLift.new()
	lift.position = Vector2(ox + LIFT_X, 0)
	w.add_child(lift)
	d["lift"] = lift
	# pasarela superior sobre la vitrina y la armería (se sube con la Batgarra)
	WorldPieces.platform(w, ox + 760.0, -700.0, 1120.0, "catwalk")
	WorldPieces.hook(w, ox + 820.0, -700.0)
	WorldPieces.hook(w, ox + 1820.0, -700.0)
	WorldPieces.platform(w, ox + 2980.0, -360.0, 300.0, "catwalk")
	WorldPieces.hook(w, ox + 3080.0, -360.0)
	# iluminación de servicio (luces 2D: se apagan solas en Aula / Sin GPU)
	for lx in [CAR_X, TROPHY_X, ARMORY_X, COMPUTER_X, SIM_X, LIFT_X]:
		var l := PointLight2D.new()
		l.texture = FX.radial_texture()
		l.texture_scale = 6.0
		l.energy = 0.9
		l.color = Color(0.72, 0.84, 1.0) if lx != TROPHY_X else Color(1.0, 0.86, 0.62)
		l.position = Vector2(ox + float(lx), -460.0)
		w.add_child(l)
	return d


# =================================================================== fondo

## Roca de la gruta: bóveda, paredes en capas, estalactitas y vetas de luz fría.
## Estático: se dibuja una vez.
class CaveShell:
	extends Node2D

	func _ready() -> void:
		z_index = -6

	func _draw() -> void:
		var l: float = LEFT - 900.0
		var r: float = RIGHT + 900.0
		draw_rect(Rect2(l, -1800, r - l, 1820), Color("#06080c"))
		var rr := RandomNumberGenerator.new()
		rr.seed = 2012
		# tres capas de roca: lejana (azulada), media y cercana (casi negra)
		var layers := [[Color("#0c1119"), -1250.0, 220.0], [Color("#090d13"), -1100.0, 160.0], [Color("#05070a"), -980.0, 110.0]]
		for li in layers.size():
			var col: Color = layers[li][0]
			var base_y: float = layers[li][1]
			var amp: float = layers[li][2]
			var pts := PackedVector2Array([Vector2(l, -1800)])
			var x: float = l
			while x <= r:
				pts.append(Vector2(x, base_y + sin(x * 0.0021 + li) * amp * 0.5 + rr.randf_range(-amp, amp) * 0.4))
				x += 140.0
			pts.append(Vector2(r, -1800))
			draw_colored_polygon(pts, col)
			# estalactitas colgando de cada capa
			x = l + rr.randf_range(0.0, 200.0)
			while x < r:
				var y0: float = base_y + sin(x * 0.0021 + li) * amp * 0.5 - 10.0
				var h: float = rr.randf_range(60.0, 240.0) * (1.0 + li * 0.25)
				var wd: float = rr.randf_range(18.0, 46.0)
				draw_colored_polygon(PackedVector2Array([Vector2(x - wd, y0), Vector2(x + wd, y0), Vector2(x + rr.randf_range(-6, 6), y0 + h)]), col)
				x += rr.randf_range(160.0, 420.0)
		# paredes laterales de roca hasta el suelo, detrás de la base
		for i in 26:
			var cx: float = l + rr.randf() * (r - l)
			var cy: float = rr.randf_range(-900.0, -200.0)
			var rad: float = rr.randf_range(120.0, 320.0)
			draw_circle(Vector2(cx, cy), rad, Color(0.04, 0.055, 0.08, 0.55))
		# vetas húmedas que reflejan la luz de servicio
		for i in 40:
			var vx: float = l + rr.randf() * (r - l)
			var vy: float = rr.randf_range(-1100.0, -150.0)
			draw_line(Vector2(vx, vy), Vector2(vx + rr.randf_range(-30, 30), vy + rr.randf_range(60, 180)), Color(0.56, 0.7, 0.77, 0.07), 2.0)
		# vigas de acero ancladas a la roca: la cueva ya es una base
		var bx: float = 0.0
		while bx < RIGHT:
			draw_line(Vector2(bx, -1000), Vector2(bx, -40), Color("#0f141b"), 10.0)
			draw_line(Vector2(bx + 4, -1000), Vector2(bx + 4, -40), Color(0.56, 0.7, 0.77, 0.08), 2.0)
			draw_line(Vector2(bx, -720), Vector2(bx + 260, -860), Color("#0d1117"), 5.0)
			bx += 640.0


## Cascada subterránea al fondo: el agua cae desde una grieta de la bóveda.
class Waterfall:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -5

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-70, -1040, 140, 1040), Color(0.12, 0.17, 0.24, 0.55))
		var lite: bool = GameState.aula_gfx()
		var n: int = 10 if lite else 22
		for i in n:
			var x: float = -62.0 + float(i) * 124.0 / float(n - 1)
			var y: float = fposmod(_t * (520.0 + (i % 5) * 60.0) + i * 97.0, 1040.0) - 1040.0
			draw_line(Vector2(x, y), Vector2(x, y + 160.0), Color(0.62, 0.76, 0.88, 0.32), 3.0)
		# poza y espuma
		draw_rect(Rect2(-160, -18, 320, 18), Color(0.1, 0.15, 0.22, 0.9))
		for i in 6:
			var k: float = fposmod(_t * 0.8 + i * 0.17, 1.0)
			draw_arc(Vector2(-60 + i * 24.0, -10), 10.0 + k * 26.0, PI, TAU, 10, Color(0.75, 0.85, 0.95, 0.35 * (1.0 - k)), 2.0)


## Boca de la cueva: un arco de roca que se abre al acantilado con Gotham al
## fondo. signal_on (0..1) proyecta la Batseñal sobre las nubes; dawn (0..1)
## aclara el cielo.
class CaveMouth:
	extends Node2D
	var signal_on: float = 0.0
	var dawn: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -4

	func _process(delta: float) -> void:
		_t += delta
		if signal_on > 0.0:
			queue_redraw()

	func set_signal(v: float) -> void:
		signal_on = v
		queue_redraw()

	func _draw() -> void:
		var arch := PackedVector2Array()
		for i in 21:
			var a: float = PI + PI * float(i) / 20.0
			arch.append(Vector2(cos(a) * 300.0, -40.0 + sin(a) * 640.0))
		arch.append(Vector2(300, 0))
		arch.append(Vector2(-300, 0))
		# cielo nocturno (o del alba) dentro del arco
		var sky := Color("#0b1524").lerp(Color("#5a6f8c"), dawn)
		draw_colored_polygon(arch, sky)
		draw_rect(Rect2(-300, -330, 600, 290), Color(sky.r * 1.3, sky.g * 1.25, sky.b * 1.1, 0.5))
		# Gotham a lo lejos
		var rr := RandomNumberGenerator.new()
		rr.seed = 39
		var x: float = -296.0
		while x < 296.0:
			var wd: float = rr.randf_range(18.0, 46.0)
			var h: float = rr.randf_range(60.0, 250.0)
			if absf(x + 40.0) < 30.0:
				h = 330.0      # Torre Wayne
			draw_rect(Rect2(x, -40.0 - h, wd, h), Color("#05080d"))
			for k in int(h / 18.0):
				if rr.randf() < 0.35:
					draw_rect(Rect2(x + rr.randf_range(3, wd - 6), -40.0 - h + 8 + k * 18.0, 3, 4), Color(0.95, 0.75, 0.42, 0.6 * (1.0 - dawn * 0.7)))
			x += wd + 2.0
		# Batseñal sobre las nubes
		if signal_on > 0.01:
			var c := Vector2(70, -470)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -80), Vector2(10, -80), c + Vector2(60, 40), c + Vector2(-60, 40)]), Color(1.0, 0.95, 0.75, 0.08 * signal_on))
			var pulse: float = 0.9 + 0.1 * sin(_t * 2.0)
			_ellipse(c, Vector2(92, 50), Color(1.0, 0.94, 0.72, 0.55 * signal_on * pulse))
			_bat(c, 0.78, Color(0.03, 0.04, 0.06, 0.9 * signal_on))
		# borde del arco: roca
		draw_polyline(arch, Color("#020305"), 40.0)
		draw_rect(Rect2(-340, -20, 680, 30), Color("#05070a"))

	func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 28:
			var a: float = TAU * float(i) / 28.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_colored_polygon(pts, col)

	func _bat(c: Vector2, k: float, col: Color) -> void:
		var pts := PackedVector2Array([Vector2(0, -16), Vector2(8, -24), Vector2(10, -12), Vector2(36, -20), Vector2(70, -6), Vector2(54, 8),
			Vector2(42, 4), Vector2(30, 16), Vector2(16, 8), Vector2(0, 26), Vector2(-16, 8), Vector2(-30, 16), Vector2(-42, 4), Vector2(-54, 8),
			Vector2(-70, -6), Vector2(-36, -20), Vector2(-10, -12), Vector2(-8, -24)])
		for i in pts.size():
			pts[i] = c + pts[i] * k
		draw_colored_polygon(pts, col)


## Suelo de rejilla metálica, barandillas y balizas azules: la base limpia.
class DeckFloor:
	extends Node2D

	func _ready() -> void:
		z_index = -1

	func _draw() -> void:
		draw_rect(Rect2(LEFT, -16, RIGHT - LEFT, 16), Color("#141922"))
		draw_line(Vector2(LEFT, -16), Vector2(RIGHT, -16), Color(0.56, 0.7, 0.77, 0.3), 2.0)
		var x: float = LEFT
		while x < RIGHT:
			draw_line(Vector2(x, -16), Vector2(x, 0), Color("#0b0e13"), 2.0)
			x += 80.0
		# barandilla trasera con postes y balizas
		x = LEFT + 40.0
		while x < RIGHT:
			draw_line(Vector2(x, -16), Vector2(x, -110), Color("#1b222c"), 4.0)
			draw_circle(Vector2(x, -18), 3.0, Color(0.4, 0.65, 1.0, 0.7))
			x += 240.0
		draw_line(Vector2(LEFT, -110), Vector2(RIGHT, -110), Color("#1b222c"), 4.0)
		draw_line(Vector2(LEFT, -70), Vector2(RIGHT, -70), Color("#151b23"), 3.0)


# =================================================================== piezas

## Batcomputadora: plataforma con siete monitores. mode:
##   "idle" cuadrícula táctica · "case" expediente de Enygma en verde ·
##   "closed" archivo cerrado · "menu" terminal del Modo Libre.
class Batcomputer:
	extends Node2D
	var mode: String = "idle"
	var progress: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-300, -26, 600, 26), Color("#1c2027"))
		draw_line(Vector2(-300, -26), Vector2(300, -26), Color(0.56, 0.7, 0.77, 0.4), 2.0)
		# escalones de acceso y silla
		draw_rect(Rect2(-340, -12, 40, 12), Color("#161a20"))
		draw_rect(Rect2(-190, -128, 380, 22), Color("#20252d"))
		draw_rect(Rect2(-44, -106, 88, 80), Color("#15181d"))
		draw_rect(Rect2(-30, -190, 60, 70), Color("#0f1216"))
		var m: Font = UIKit.mono_font()
		for i in 7:
			var col: int = i - 3
			var w: float = 170.0 if col == 0 else 130.0
			var h: float = 106.0 if col == 0 else 86.0
			var x: float = col * 146.0 - w * 0.5
			var y: float = -320.0 - (0.0 if absi(col) == 3 else 32.0) - (28.0 if col == 0 else 0.0)
			draw_rect(Rect2(x - 6, y - 6, w + 12, h + 12), Color("#0b0d10"))
			var r := Rect2(x, y, w, h)
			draw_rect(r, Color(0.06, 0.1, 0.15))
			var tint: Color = STEEL
			if mode == "case":
				tint = GREEN if (i % 2 == 0) else STEEL
			elif mode == "closed":
				tint = GOLD
			for k in 4:
				var yy: float = y + 14.0 + k * (h - 22.0) / 3.0
				draw_line(Vector2(x + 6, yy), Vector2(x + w - 6, yy), Color(tint.r, tint.g, tint.b, 0.1), 1.0)
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(Vector2(x + 8 + k * (w - 16) / 9.0, y + h * 0.62 - sin(_t * 1.2 + k * 0.9 + i) * h * 0.16))
			draw_polyline(pts, Color(tint.r, tint.g, tint.b, 0.55), 1.5, true)
			if mode == "case" and col == 0:
				draw_string(UIKit.title_font(), Vector2(x + w * 0.5 - 14, y + h * 0.5 + 22), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(0.0, 1.0, 0.4, 0.85))
			if mode == "closed" and col == 0:
				draw_string(m, Vector2(x + 10, y + h * 0.5 + 6), "ARCHIVADO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
			if mode == "menu" and col == 0:
				_bat_logo(Vector2(x + w * 0.5, y + h * 0.5), 1.0 + 0.04 * sin(_t * 2.0))
			draw_rect(r, Color(tint.r, tint.g, tint.b, 0.28), false, 1.0)
		var glow := Color(0.0, 1.0, 0.4, 0.08) if mode == "case" else Color(0.56, 0.7, 0.77, 0.06)
		draw_rect(Rect2(-330, -380, 660, 360), glow)

	func _bat_logo(c: Vector2, k: float) -> void:
		var pts := PackedVector2Array([Vector2(0, -10), Vector2(5, -15), Vector2(6, -7), Vector2(22, -12), Vector2(44, -3), Vector2(34, 5),
			Vector2(26, 3), Vector2(19, 10), Vector2(10, 5), Vector2(0, 16), Vector2(-10, 5), Vector2(-19, 10), Vector2(-26, 3), Vector2(-34, 5),
			Vector2(-44, -3), Vector2(-22, -12), Vector2(-6, -7), Vector2(-5, -15)])
		for i in pts.size():
			pts[i] = c + pts[i] * k
		draw_colored_polygon(pts, Color(0.56, 0.7, 0.77, 0.85))


## Vitrina de trofeos: el paraguas trucado de Oswald Cobblepot, el módulo verde
## de acertijo de Enygma y la bala del .38 de la primera patrulla.
class TrophyCase:
	extends Node2D
	var module_in: bool = true
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		if module_in:
			queue_redraw()

	func _draw() -> void:
		# peana de piedra y vitrina
		draw_rect(Rect2(-230, -90, 460, 90), Color("#1a1d22"))
		draw_rect(Rect2(-230, -90, 460, 6), Color("#2b3038"))
		draw_rect(Rect2(-220, -420, 440, 330), Color(0.05, 0.07, 0.1, 0.92))
		# foco cálido desde arriba
		draw_colored_polygon(PackedVector2Array([Vector2(-60, -420), Vector2(60, -420), Vector2(200, -92), Vector2(-200, -92)]), Color(1.0, 0.86, 0.6, 0.06))
		# 1. paraguas trucado de Cobblepot, cerrado y en vertical sobre su soporte:
		#    puño curvo de madera arriba, tela negra plegada y punta de acero
		var top := Vector2(-130, -390)
		var tip := Vector2(-130, -112)
		draw_arc(top + Vector2(-14, 0), 14.0, PI, TAU, 12, Color("#4a3424"), 7.0)
		draw_line(top, tip, Color("#121318"), 5.0)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-3, 40), top + Vector2(3, 40), top + Vector2(17, 120), top + Vector2(12, 210),
			tip + Vector2(2, -26), tip + Vector2(-2, -26), top + Vector2(-12, 210), top + Vector2(-17, 120)]), Color("#0b0c10"))
		draw_line(top + Vector2(-8, 60), top + Vector2(-12, 200), Color(0.56, 0.7, 0.77, 0.22), 1.5)
		for i in 4:
			draw_circle(top + Vector2(0, 70 + i * 40), 3.0, Color(0.7, 0.75, 0.8, 0.7))
		draw_line(tip + Vector2(0, -26), tip, Color(0.75, 0.78, 0.82), 3.0)
		draw_rect(Rect2(top + Vector2(-26, 96), Vector2(52, 6)), GOLD.darkened(0.3))
		_plaque(Vector2(-135, -100), "O. COBBLEPOT")
		# 2. módulo de acertijo de Enygma (late en verde)
		if module_in:
			var c := Vector2(10, -200)
			var p: float = 0.7 + 0.3 * sin(_t * 3.0)
			draw_rect(Rect2(c - Vector2(46, 40), Vector2(92, 80)), Color("#0f1712"))
			draw_rect(Rect2(c - Vector2(46, 40), Vector2(92, 80)), Color(0.0, 1.0, 0.4, 0.55 * p), false, 2.0)
			draw_rect(Rect2(c - Vector2(36, 30), Vector2(72, 60)), Color(0.0, 1.0, 0.4, 0.12 * p))
			draw_string(UIKit.title_font(), c + Vector2(-12, 20), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(0.0, 1.0, 0.4, 0.9 * p))
			draw_rect(Rect2(c + Vector2(-22, 40), Vector2(44, 52)), Color("#1f242b"))
		else:
			draw_rect(Rect2(Vector2(-12, -108), Vector2(44, 0)), Color("#1f242b"))
			draw_rect(Rect2(Vector2(-12, -148), Vector2(44, 40)), Color("#1f242b"))
		_plaque(Vector2(10, -100), "E. NYGMA")
		# 3. la bala del .38, sobre terciopelo
		var v := Vector2(150, -150)
		draw_rect(Rect2(v - Vector2(36, 22), Vector2(72, 44)), Color("#3a1414"))
		draw_rect(Rect2(v - Vector2(9, 5), Vector2(18, 10)), Color("#b38a4a"))
		draw_circle(v + Vector2(9, 0), 5.0, Color("#8a8f96"))
		_plaque(Vector2(150, -100), "CALIBRE .38")
		# cristal: reflejos y marco
		draw_rect(Rect2(-220, -420, 440, 330), Color(0.56, 0.7, 0.77, 0.35), false, 3.0)
		draw_line(Vector2(-200, -400), Vector2(-120, -110), Color(1, 1, 1, 0.06), 10.0)
		draw_line(Vector2(120, -400), Vector2(170, -260), Color(1, 1, 1, 0.05), 6.0)

	func _plaque(c: Vector2, text: String) -> void:
		draw_rect(Rect2(c - Vector2(52, 9), Vector2(104, 18)), GOLD.darkened(0.35))
		draw_string(UIKit.mono_font(), c + Vector2(-50, 5), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, Color("#1a130b"))


## Armería: vitrina alta con el traje de repuesto sobre su armazón y la pared de
## gadgets (Batarangs, Batgarra, cargas de humo). suit_present = false deja el
## armazón vacío (Batman lleva el traje puesto).
class ArmoryCase:
	extends Node2D
	## Vitrina de la armería: traje táctico sobre su pedestal a escala 1:1
	## (ilustración 2D vectorial de herramientas/traje_vitrina.py), foco cenital
	## y cristal con reflejos diagonales. Pared de gadgets a la derecha.
	const SUIT_TEX := "res://assets/sprites/props/batsuit_display.png"
	const SUIT_TOP_PX := 74.0      # filas que imprime traje_vitrina.py
	const SUIT_SOLE_PX := 1003.0
	const SUIT_TEX_W := 512.0
	const PEDESTAL_H := 15.0       # el traje apoya la suela sobre el pedestal
	## Altura de Bruce Wayne en el mundo (de la coronilla a la suela): el traje
	## mide exactamente lo mismo al ponerse a su lado.
	const HUMAN_H := 212.0
	const HALF_W := 70.0
	const CASE_H := 290.0
	var suit_present: bool = true
	var suit: Sprite2D
	var glass: Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1
		suit = Sprite2D.new()
		suit.texture = load(SUIT_TEX)
		suit.centered = false
		suit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var k: float = HUMAN_H / (SUIT_SOLE_PX - SUIT_TOP_PX)
		suit.scale = Vector2(k, k)
		suit.position = Vector2(-SUIT_TEX_W * 0.5 * k, -SUIT_SOLE_PX * k - PEDESTAL_H)
		add_child(suit)
		glass = Node2D.new()
		glass.draw.connect(_draw_glass)
		add_child(glass)
		suit.visible = suit_present

	func set_suit(on: bool) -> void:
		suit_present = on
		if suit != null:
			suit.visible = on
		queue_redraw()

	func _process(delta: float) -> void:
		if GameState.aula_gfx():
			return
		_t += delta
		if glass != null and int(_t * 20.0) != int((_t - delta) * 20.0):
			glass.queue_redraw()

	## Fondo de la vitrina, foco cenital y charco de luz (detrás del traje).
	func _draw() -> void:
		draw_rect(Rect2(-HALF_W - 10, -CASE_H - 14, HALF_W * 2 + 20, CASE_H + 14), Color("#0a0d11"))
		draw_rect(Rect2(-HALF_W, -CASE_H, HALF_W * 2, CASE_H), Color(0.027, 0.031, 0.043, 0.99))   # #07080B
		# paneles del fondo
		for i in 3:
			var x: float = -HALF_W + 8 + i * (HALF_W * 2 - 16) / 3.0
			draw_rect(Rect2(x, -CASE_H + 30, (HALF_W * 2 - 16) / 3.0 - 6, CASE_H - 44), Color(0.04, 0.05, 0.066, 0.9))
		# charco de luz en la base
		for j in 4:
			draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.16))
			draw_circle(Vector2.ZERO, 70.0 - j * 14.0, Color(0.95, 0.88, 0.7, 0.05 + j * 0.03))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not suit_present:
			# pedestal vacío: el soporte espera al traje
			draw_line(Vector2(0, -CASE_H + 70), Vector2(0, -PEDESTAL_H), Color("#232a33"), 4.0)
			draw_rect(Rect2(-18, -CASE_H + 66, 36, 6), Color("#232a33"))
		# pedestal (siempre: el traje se apoya en él)
		draw_colored_polygon(PackedVector2Array([Vector2(-50, -2), Vector2(-44, -PEDESTAL_H), Vector2(44, -PEDESTAL_H), Vector2(50, -2)]), Color("#1b2029"))
		draw_line(Vector2(-44, -PEDESTAL_H), Vector2(44, -PEDESTAL_H), Color(0.56, 0.7, 0.77, 0.3), 1.0)
		# pared de gadgets a la derecha
		var gx: float = HALF_W + 50.0
		draw_rect(Rect2(gx, -300, 170, 250), Color("#11151b"))
		draw_rect(Rect2(gx, -300, 170, 250), Color(0.56, 0.7, 0.77, 0.25), false, 2.0)
		for i in 4:
			var c := Vector2(gx + 42 + (i % 2) * 86, -262 + (i / 2) * 48)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 0), c + Vector2(-7, -7), c + Vector2(0, -2), c + Vector2(7, -7), c + Vector2(20, 0), c + Vector2(0, 7)]), Color("#2b3340"))
		draw_rect(Rect2(gx + 36, -172, 96, 20), Color("#262d37"))
		draw_rect(Rect2(gx + 124, -169, 18, 14), Color("#3b4c66"))
		for i in 3:
			draw_rect(Rect2(gx + 34 + i * 40, -130, 22, 52), Color("#2a2f37"))
			draw_rect(Rect2(gx + 34 + i * 40, -130, 22, 7), GOLD.darkened(0.4))
		draw_string(UIKit.mono_font(), Vector2(gx + 8, -312), "WAYNETECH · NS-9", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.56, 0.7, 0.77, 0.7))

	## Cristal delante del traje: marco, lámpara y reflejos diagonales.
	func _draw_glass() -> void:
		var r := Rect2(-HALF_W, -CASE_H, HALF_W * 2, CASE_H)
		# reflejos diagonales (uno ancho y dos finos) que barren muy despacio
		# cono del foco cenital, delante del traje para que la luz caiga sobre él
		var lamp := Vector2(0, -CASE_H + 6)
		for j in 5:
			var w0: float = 8.0 + j * 3.0
			var w1: float = 34.0 + j * 9.0
			glass.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-w0, 0), lamp + Vector2(w0, 0), Vector2(w1, -2), Vector2(-w1, -2)]),
				Color(0.95, 0.9, 0.78, 0.022))
		var drift: float = sin(_t * 0.35) * 8.0
		for band in [[-46.0, 16.0, 0.05], [-14.0, 5.0, 0.07], [26.0, 8.0, 0.04]]:
			var x0: float = float(band[0]) + drift
			var bw: float = float(band[1])
			var p := PackedVector2Array([Vector2(x0 + 32, -CASE_H + 4), Vector2(x0 + 32 + bw, -CASE_H + 4),
				Vector2(x0 - 24 + bw, -4), Vector2(x0 - 24, -4)])
			for i in p.size():
				p[i].x = clampf(p[i].x, -HALF_W + 2, HALF_W - 2)
			glass.draw_colored_polygon(p, Color(0.85, 0.93, 1.0, float(band[2])))
		# brillo del borde superior del cristal y lámpara
		glass.draw_rect(Rect2(-HALF_W, -CASE_H - 14, HALF_W * 2, 14), Color("#151a21"))
		glass.draw_rect(Rect2(-24, -CASE_H - 2, 48, 5), Color(1.0, 0.95, 0.82, 0.85))
		glass.draw_line(Vector2(-HALF_W, -CASE_H), Vector2(HALF_W, -CASE_H), GOLD.darkened(0.25), 2.0)
		glass.draw_rect(r, Color(0.56, 0.7, 0.77, 0.38), false, 3.0)
		glass.draw_line(Vector2(-HALF_W + 3, -CASE_H + 3), Vector2(-HALF_W + 3, -3), Color(1, 1, 1, 0.08), 2.0)
		# zócalo
		glass.draw_rect(Rect2(-HALF_W - 10, -4, HALF_W * 2 + 20, 6), Color("#1a1f27"))
		glass.draw_line(Vector2(-HALF_W - 10, -4), Vector2(HALF_W + 10, -4), Color(0.56, 0.7, 0.77, 0.35), 1.0)


## Ascensor del reloj: jaula de latón y acero que sube por un pozo hasta el
## estudio de la Mansión Wayne.
class ClockLift:
	extends Node2D
	var open: float = 1.0

	func _ready() -> void:
		z_index = -2

	func _draw() -> void:
		# pozo que se pierde hacia arriba
		draw_rect(Rect2(-130, -1400, 260, 1400), Color("#07090c"))
		for i in 14:
			draw_line(Vector2(-130, -i * 100.0), Vector2(130, -i * 100.0 - 40.0), Color("#10141a"), 3.0)
		draw_line(Vector2(-100, -1400), Vector2(-100, -300), Color("#2a2f37"), 3.0)
		draw_line(Vector2(100, -1400), Vector2(100, -300), Color("#2a2f37"), 3.0)
		# cabina
		draw_rect(Rect2(-110, -300, 220, 300), Color("#0e1116"))
		draw_rect(Rect2(-110, -300, 220, 300), GOLD.darkened(0.45), false, 4.0)
		draw_rect(Rect2(-110, -316, 220, 16), GOLD.darkened(0.55))
		# esfera del reloj sobre la cabina: el mecanismo es el del reloj de pie
		draw_circle(Vector2(0, -350), 30.0, Color("#d9cfb6"))
		draw_arc(Vector2(0, -350), 30.0, 0.0, TAU, 24, GOLD.darkened(0.2), 3.0)
		draw_line(Vector2(0, -350), Vector2(0, -372), Color("#1a1410"), 2.0)
		draw_line(Vector2(0, -350), Vector2(14, -350), Color("#1a1410"), 3.0)
		# puerta de reja plegable
		var gate_w: float = 200.0 * (1.0 - open) + 20.0
		var x: float = -100.0
		while x < -100.0 + gate_w:
			draw_line(Vector2(x, -292), Vector2(x, -6), GOLD.darkened(0.4), 2.0)
			x += 18.0
		draw_rect(Rect2(-60, -270, 120, 40), Color(0.56, 0.7, 0.77, 0.05))
		draw_string(UIKit.mono_font(), Vector2(-80, -398), "MANSIÓN WAYNE ▲", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD.darkened(0.15))
