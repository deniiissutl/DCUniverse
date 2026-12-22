extends RefCounted
## Decorado y piezas propias del Capítulo 5 (lo usa `cap05.gd`). Arte vectorial y PNG que ya
## estaban en el proyecto; ninguna cara se dibuja aquí: los personajes son sus rigs de siempre.
##   Hitos        · prólogo 2007-2012: seis estampas a pantalla completa bajo el HUD
##   Rocas        · campo de asteroides con profundidad (parallax)
##   Estacion     · estación comercial del sector y su tráfico
##   Baliza       · baliza de navegación (en rumbo o a la deriva)
##   Pista        · plataforma de patrullaje de Oa
##   SalaEntreno  · centro de entrenamiento
##   Laboratorio  · laboratorios
##   Cabina       · interior de la nave civil (pasaje o sala de máquinas)
##   Barandilla   · terraza de Oa
##   Mundo        · planeta lejano con atmósfera (Korugar)
##   Disco        · blanco de luz que Sinestro lanza a Hal
##   Apoyo · Exclusa · Recuerdo · Resto · Trazos: asteroide de amarre, salida de la nave,
##                  Abin Sur en luz, restos a la deriva y velocidad de crucero

const VERDE := Color(0.5, 1.0, 0.7)


static func _cam_x(n: CanvasItem) -> float:
	var c := n.get_viewport().get_camera_2d()
	return c.get_screen_center_position().x if c != null else 960.0


## Estampas del prólogo. Capa por debajo del HUD (las frases de Hal se leen encima).
class Hitos extends CanvasLayer:
	const LIENZO := Vector2(1920, 1080)
	const ANOS := ["2007", "2008", "2009", "2010", "2011", "2012"]
	var actual: int = -1
	var _negro: ColorRect
	var _escena: Node2D = null
	var _ano: Label

	func _ready() -> void:
		layer = 8
		_negro = ColorRect.new()
		_negro.color = Color.BLACK
		_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
		_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_negro)
		_ano = UI.label("", 92, Color(0.72, 1.0, 0.82), true)
		_ano.position = Vector2(150, 150)
		_ano.modulate.a = 0.0
		_ano.z_index = 100
		add_child(_ano)

	## Funde de la estampa anterior a la `i`.
	func mostrar(i: int) -> void:
		actual = i
		if is_instance_valid(_escena):
			var vieja: Node2D = _escena
			var tv := vieja.create_tween()
			tv.tween_property(vieja, "modulate:a", 0.0, 0.6)
			tv.tween_callback(vieja.queue_free)
		var vp: Vector2 = get_viewport().get_visible_rect().size
		_escena = Node2D.new()
		_escena.position = vp * 0.5
		_escena.modulate.a = 0.0
		add_child(_escena)
		move_child(_ano, -1)
		_monta(i, _escena)
		_ano.text = ANOS[i]
		_ano.modulate.a = 0.0
		var tw := _escena.create_tween().set_parallel(true)
		tw.tween_property(_escena, "modulate:a", 1.0, 0.8)
		tw.tween_property(_ano, "modulate:a", 1.0, 0.9)
		# acercamiento lento durante toda la estampa
		tw.tween_property(_escena, "scale", Vector2(1.06, 1.06), 7.0)

	## Apaga la última estampa y deja el negro para el cartel de título.
	func a_negro() -> void:
		var tw := create_tween().set_parallel(true)
		if is_instance_valid(_escena):
			tw.tween_property(_escena, "modulate:a", 0.0, 0.9)
		tw.tween_property(_ano, "modulate:a", 0.0, 0.5)

	func cerrar(dur: float = 1.0) -> void:
		actual = -1
		var tw := create_tween().set_parallel(true)
		if is_instance_valid(_escena):
			tw.tween_property(_escena, "modulate:a", 0.0, dur)
		tw.tween_property(_ano, "modulate:a", 0.0, dur * 0.6)
		tw.tween_property(_negro, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(queue_free)

	func _fondo(p: Node2D, ruta: String, tono: Color, y: float = 0.0, esc: float = 0.0, x: float = 0.0) -> void:
		var s := Sprite2D.new()
		s.texture = load(ruta)
		var k: float = esc if esc > 0.0 else maxf(2300.0 / s.texture.get_width(), 1290.0 / s.texture.get_height())
		s.scale = Vector2(k, k)
		s.position = Vector2(x, y)
		s.modulate = tono
		p.add_child(s)

	func _suelo(p: Node2D, y: float, col: Color) -> void:
		var r := ColorRect.new()
		r.color = col
		r.position = Vector2(-1300, y)
		r.size = Vector2(2600, 900)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(r)

	func _figura(p: Node2D, kind: String, pos: Vector2, pose: Dictionary, esc: float, mira: int = 1, giro: float = 0.0) -> RigBase:
		var r: HalRig
		if kind == "hal":
			r = HalRig.new()
			r.suited = true
			r.wears_ring = true
		else:
			r = LanternRig.new().setup(kind)
			(r as LanternRig).flota = false   # en la estampa se coloca a mano
		r.cull_offscreen = false
		r.facing = mira
		p.add_child(r)
		r.position = pos
		r.scale = Vector2(esc, esc)
		r.set_pose(pose, 100.0)
		r.snap_pose()
		r.root_rot = giro
		return r

	func _luz(p: Node2D, f: Callable) -> void:
		var n := Luz.new()
		n.pinta = f
		p.add_child(n)

	func _monta(i: int, p: Node2D) -> void:
		var P := Hal.POSES
		match i:
			0:  # el anillo elige en el desierto
				_fondo(p, "res://assets/art/cielo_noche.png", Color(0.8, 0.9, 1.0))
				(p.get_child(-1) as Sprite2D).flip_h = true      # la luna, lejos del rótulo del año
				_fondo(p, "res://assets/art/desierto_lejos.png", Color(0.35, 0.42, 0.55), 210.0, 1.0)
				_suelo(p, 330.0, Color(0.03, 0.035, 0.05))
				_luz(p, func(n: Node2D, t: float) -> void:
					RigBase.mancha(n, Vector2(250, -170), 420.0 + 20.0 * sin(t * 2.0), Color(0.3, 1.0, 0.5, 0.42))
					n.draw_line(Vector2(222, -150), Vector2(222, -900), Color(0.6, 1.0, 0.75, 0.32), 46.0, true)
					n.draw_line(Vector2(222, -150), Vector2(222, -900), Color(0.9, 1.0, 0.95, 0.8), 9.0, true))
				_figura(p, "hal", Vector2(180, 390), P["raise"], 2.7)
			1:  # el primer año: Kilowog no afloja
				_fondo(p, "res://assets/art/espacio.png", Color(0.6, 0.85, 0.72))
				_fondo(p, "res://assets/art/oa_lejos.png", Color(0.7, 0.9, 0.8), 130.0, 1.0)
				_suelo(p, 380.0, Color(0.02, 0.05, 0.045))
				_figura(p, "kilowog", Vector2(-330, 440), P["aim"], 2.3)
				_luz(p, func(n: Node2D, t: float) -> void:
					var c := Vector2(330, 170)
					n.draw_circle(c, 290.0, Color(0.3, 1.0, 0.5, 0.12))
					n.draw_arc(c, 290.0, 0.0, TAU, 60, Color(0.7, 1.0, 0.82, 0.75), 7.0, true)
					var k: float = fposmod(t * 1.3, 1.0)
					n.draw_line(Vector2(-150, 150), Vector2(-150.0 + 190.0 * k, 160), Color(0.8, 1.0, 0.86, 0.9), 12.0, true)
					RigBase.mancha(n, Vector2(48, 165), 90.0 * k, Color(0.8, 1.0, 0.86, 0.6)))
				_figura(p, "hal", Vector2(330, 440), P["block"], 2.4, -1)
			2:  # las primeras misiones con Sinestro
				_fondo(p, "res://assets/art/espacio.png", Color(0.85, 0.95, 1.0))
				_fondo(p, "res://assets/art/planeta.png", Color(0.75, 0.85, 1.0), 60.0, 1.25, 420.0)
				_luz(p, func(n: Node2D, t: float) -> void:
					for e: Vector2 in [Vector2(-420, -150), Vector2(-250, 190)]:
						for j in 4:
							n.draw_line(e, e + Vector2(-900, 70.0 + j * 9.0 + 6.0 * sin(t * 3.0 + j)), Color(0.4, 1.0, 0.6, 0.12), 26.0 - j * 6.0, true))
				_figura(p, "sinestro", Vector2(-60, -90), P["fly"], 2.3, 1, 1.3)
				_figura(p, "hal", Vector2(130, 260), P["fly"], 2.5, 1, 1.24)
			3:  # aprender para quién es el anillo
				_fondo(p, "res://assets/art/cielo_ocaso.png", Color(0.62, 0.5, 0.55))
				_suelo(p, 360.0, Color(0.045, 0.03, 0.04))
				_luz(p, func(n: Node2D, t: float) -> void:
					# techo que se viene abajo, sostenido por columnas de luz
					n.draw_colored_polygon(PackedVector2Array([Vector2(-900, -330), Vector2(700, -230), Vector2(820, -420), Vector2(-820, -560)]), Color(0.07, 0.055, 0.065))
					n.draw_line(Vector2(-900, -330), Vector2(700, -230), Color(1.0, 0.6, 0.35, 0.6), 5.0, true)
					for x: float in [-560.0, -110.0, 420.0]:
						var y: float = lerpf(-330.0, -230.0, (x + 900.0) / 1600.0)
						n.draw_line(Vector2(x, 400), Vector2(x, y), Color(0.35, 1.0, 0.55, 0.3 + 0.05 * sin(t * 5.0 + x)), 54.0, true)
						n.draw_line(Vector2(x, 400), Vector2(x, y), Color(0.8, 1.0, 0.88, 0.8), 6.0, true))
				_figura(p, "hal", Vector2(-110, 430), ChapterBase.ACTS["hold"], 2.4)
				for j in 3:
					var c: LanternRig = _figura(p, "civil", Vector2(170.0 + j * 150.0, 445.0 + j * 8.0), P["idle"], 2.1, 1)
					c.dress(j + 1)
			4:  # uno más del Cuerpo
				_fondo(p, "res://assets/art/espacio.png", Color(0.7, 1.0, 0.82))
				_fondo(p, "res://assets/art/oa_ciudad.png", Color(0.6, 0.85, 0.72), 340.0, 1.0)
				_luz(p, func(n: Node2D, t: float) -> void:
					RigBase.mancha(n, Vector2(0, 60), 760.0, Color(0.3, 1.0, 0.5, 0.2 + 0.03 * sin(t * 2.0))))
				_figura(p, "kilowog", Vector2(-620, 270), P["hover"], 1.75)
				_figura(p, "katma", Vector2(-340, 160), P["hover"], 1.75)
				_figura(p, "chp", Vector2(330, 250), P["hover"], 2.0, -1)
				_figura(p, "tomar_re", Vector2(520, 130), P["hover"], 1.75, -1)
				_figura(p, "gnort", Vector2(790, 290), P["hover"], 1.75, -1)
				_figura(p, "hal", Vector2(0, 330), P["hover"], 2.6)
			_:  # 2012: el guardián de su sector
				_fondo(p, "res://assets/art/espacio.png", Color(0.9, 1.0, 0.96))
				_fondo(p, "res://assets/art/planeta.png", Color(0.9, 1.0, 1.0), 420.0, 2.6, 300.0)
				_luz(p, func(n: Node2D, t: float) -> void:
					RigBase.mancha(n, Vector2(-250, -30), 520.0 + 14.0 * sin(t * 1.6), Color(0.3, 1.0, 0.5, 0.24)))
				_figura(p, "hal", Vector2(-250, 330), P["hover"], 3.3)


## Dibujo libre dentro de una estampa: `pinta(nodo, tiempo)`.
class Luz extends Node2D:
	var pinta: Callable
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		pinta.call(self, t)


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


## Planeta lejano con atmósfera, anclado a la cámara (`par` 1 = pegado a la pantalla).
class Mundo extends Node2D:
	const TEX := preload("res://assets/art/planeta.png")
	var tono := Color(1.0, 0.5, 0.42)
	var halo := Color(1.0, 0.35, 0.28)
	var radio: float = 420.0
	var luces: bool = true
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		RigBase.mancha(self, Vector2.ZERO, radio * 1.75, Color(halo, 0.34 + 0.03 * sin(_t * 0.8)))
		draw_texture_rect(TEX, Rect2(-Vector2(radio, radio) * 1.05, Vector2(radio, radio) * 2.1), false, tono)
		if not luces:
			return
		# ciudades en la cara nocturna
		var g := RandomNumberGenerator.new()
		g.seed = 1417
		for i in 46:
			var a: float = g.randf_range(-0.9, 1.1)
			var r: float = radio * g.randf_range(0.35, 0.86)
			var p := Vector2(cos(a), sin(a)) * r
			draw_circle(p, g.randf_range(1.4, 3.2), Color(1.0, 0.78, 0.5, 0.35 + 0.3 * sin(_t * 1.5 + i)))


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
		_rig.modulate = Color(0.5, 1.0, 0.75, 0.0)
		create_tween().tween_property(_rig, "modulate:a", 0.8, 0.9)

	func _process(delta: float) -> void:
		t += delta
		_rig.position.y = -24.0 + sin(t * 1.4) * 5.0
		queue_redraw()

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-40, 0), Vector2(40, 0), Vector2(120, -300), Vector2(-120, -300)]), Color(0.4, 1.0, 0.65, 0.07))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, 84.0, 0.0, TAU, 40, Color(0.5, 1.0, 0.72, 0.8), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


## Trazos de luz que pasan: velocidad de crucero en el viaje a Korugar.
class Trazos extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = get_viewport().get_camera_2d().get_screen_center_position().x
		for i in (16 if Game.perf() >= 2 else 34):
			var v: float = 500.0 + float((i * 137) % 900)
			var x: float = cx + 1500.0 - fposmod(t * v + i * 311.0, 3000.0)
			var y: float = -900.0 + float((i * 263) % 1300)
			draw_line(Vector2(x, y), Vector2(x + v * 0.12, y), Color(0.8, 0.95, 1.0, 0.05 + v * 0.00016), 2.0, true)
