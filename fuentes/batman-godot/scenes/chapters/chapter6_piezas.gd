extends RefCounted
## Piezas compartidas del Capítulo 6 (El gran giro bajo la comisaría):
## la fibra de WayneTech robada por Enygma, sensores de proximidad, relés,
## barreras y columnas de voltaje, suelo electrificado, el bastidor colgante
## que la Batgarra derriba, el arte de la guarida y sus monitores.
## Los niveles la cargan con preload y usan sus clases internas.


## Fibra óptica robada de un almacén de Torre Wayne y tendida a escondidas
## hasta la guarida. A simple vista es un cable negro pegado al muro; la
## Visión Detective la enciende en ámbar con los pulsos de datos camino de
## la guarida.
class FiberLine:
	extends Node2D
	var points: PackedVector2Array = PackedVector2Array()   # coordenadas globales
	var _t: float = 0.0
	var _was: bool = false

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		if GameState.detective_mode or _was:
			queue_redraw()
		_was = GameState.detective_mode

	func _draw() -> void:
		for i in range(1, points.size()):
			var a: Vector2 = to_local(points[i - 1])
			var b: Vector2 = to_local(points[i])
			draw_line(a, b, Color(0.04, 0.05, 0.06, 0.95), 4.0)
			if GameState.detective_mode:
				draw_line(a, b, Color(1.0, 0.62, 0.15, 0.55), 3.0)
				var segs: int = maxi(1, int(a.distance_to(b) / 260.0))
				for k in segs:
					var f: float = fposmod(_t * 0.45 + float(k) / float(segs) + i * 0.17, 1.0)
					draw_circle(a.lerp(b, f), 4.5, Color(1.0, 0.82, 0.4, 0.95))
		if GameState.detective_mode and points.size() > 0:
			var tf: Font = UIKit.mono_font()
			var p0: Vector2 = to_local(points[0])
			draw_string(tf, p0 + Vector2(10, -12), "FIBRA WAYNETECH", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.75, 0.35, 0.9))


## Sensor de proximidad de Enygma en la pared. Camuflado: solo la Visión
## Detective muestra su radio (y el radio menor si Batman avanza agachado).
## Revelado, un Batarang lo inutiliza. Si Batman entra en el radio, «tripped».
class ProximitySensor:
	extends Node2D
	signal tripped
	var radius: float = 260.0
	var crouch_mul: float = 0.45
	var active: bool = true
	var revealed: bool = false
	var _t: float = 0.0
	var _cool: float = 0.0
	var _ping: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 4

	func is_hittable() -> bool:
		return active and revealed

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 55.0:
			return false
		active = false
		FX.sparks(get_parent(), c)
		AudioManager.play("spark", c, -2.0)
		GameState.toast.emit("SENSOR NEUTRALIZADO")
		return true

	## Distancia de detección según la postura de Batman.
	func reach_for(p: Node2D) -> float:
		return radius * (crouch_mul if bool(p.get("crouching")) else 1.0)

	func probe_point(p: Node2D) -> Vector2:
		return p.global_position + Vector2(0, -60.0 if bool(p.get("crouching")) else -120.0)

	## Lo llama el nivel cada fotograma: true si Batman acaba de activarlo.
	func check(p: Node2D) -> bool:
		if not active or _cool > 0.0 or not p.visible:
			return false
		if probe_point(p).distance_to(global_position) < reach_for(p):
			_cool = 3.0
			_ping = 1.0
			tripped.emit()
			return true
		return false

	func restore() -> void:
		active = true
		_cool = 0.0

	func _process(delta: float) -> void:
		_t += delta
		_cool = maxf(0.0, _cool - delta)
		_ping = maxf(0.0, _ping - delta * 1.4)
		var lvl: Node = GameState.level
		var p: Node2D = lvl.get("player") if lvl != null else null
		if not revealed and active and GameState.detective_mode and p != null and p.global_position.distance_to(global_position) < 1200.0:
			revealed = true
			AudioManager.play("scan_done", Vector2.INF, -12.0)
		queue_redraw()

	func _draw() -> void:
		# carcasa gris contra el muro: casi invisible en la penumbra
		draw_rect(Rect2(-14, -10, 28, 20), Color("#15171b"))
		draw_rect(Rect2(-14, -10, 28, 20), Color("#23262c"), false, 1.0)
		if not active:
			draw_circle(Vector2(6, 0), 3.0, Color(0.2, 0.2, 0.22))
			return
		var blink: bool = int(_t * 2.0) % 2 == 0
		draw_circle(Vector2(6, 0), 3.0, Color(0.86, 0.15, 0.15, 0.85 if blink else 0.25))
		if _ping > 0.0:
			draw_arc(Vector2.ZERO, radius * (1.15 - _ping * 0.5), 0.0, TAU, 48, Color(0.86, 0.15, 0.15, _ping), 4.0, true)
		if GameState.detective_mode:
			var amb := Color(1.0, 0.62, 0.15)
			draw_rect(Rect2(-20, -16, 40, 32), Color(amb.r, amb.g, amb.b, 0.9), false, 2.0)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(amb.r, amb.g, amb.b, 0.55), 2.0, true)
			draw_arc(Vector2.ZERO, radius * crouch_mul, 0.0, TAU, 40, Color(0.56, 0.7, 0.77, 0.5), 1.5, true)
			var k: float = fposmod(_t * 0.8, 1.0)
			draw_arc(Vector2.ZERO, radius * k, 0.0, TAU, 48, Color(amb.r, amb.g, amb.b, 0.3 * (1.0 - k)), 2.0, true)


## Relé de Enygma: caja con núcleo verde y su cable. La Visión Detective
## sigue el cable: ámbar intenso si alimenta lo que importa, acero apagado si
## es un señuelo. Un Batarang lo revienta y emite «cut(feeds)».
class Relay:
	extends Node2D
	signal cut(feeds: bool)
	var feeds: bool = true
	var cable: PackedVector2Array = PackedVector2Array()   # globales, del relé al destino
	var concealed: bool = false    # tras una rejilla: solo se puede apuntar revelado
	var enabled: bool = true
	var dead: bool = false
	var revealed: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 3

	func is_hittable() -> bool:
		return enabled and not dead and (revealed or not concealed)

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 58.0:
			return false
		dead = true
		FX.sparks(get_parent(), c)
		FX.flash(get_parent(), c, 0.7, Color(0.5, 1.0, 0.7))
		AudioManager.play("zap", c, -3.0)
		cut.emit(feeds)
		return true

	func restore() -> void:
		dead = false

	func _process(delta: float) -> void:
		_t += delta
		var lvl: Node = GameState.level
		var p: Node2D = lvl.get("player") if lvl != null else null
		if concealed and not revealed and GameState.detective_mode and p != null and p.global_position.distance_to(global_position) < 1300.0:
			revealed = true
			GameState.toast.emit("RELÉ OCULTO TRAS LA REJILLA")
			AudioManager.play("scan_done", Vector2.INF, -10.0)
		queue_redraw()

	func _draw() -> void:
		# cable (siempre, oscuro) y su lectura en Visión Detective
		for i in range(1, cable.size()):
			var a: Vector2 = to_local(cable[i - 1])
			var b: Vector2 = to_local(cable[i])
			draw_line(a, b, Color(0.05, 0.06, 0.07, 0.9), 3.0)
			if GameState.detective_mode and not dead:
				if feeds:
					draw_dashed_line(a, b, Color(1.0, 0.62, 0.15, 0.85), 3.0, 14.0)
					draw_circle(a.lerp(b, fposmod(_t * 0.6 + i * 0.27, 1.0)), 4.5, Color(1.0, 0.82, 0.4, 0.95))
				else:
					draw_dashed_line(a, b, Color(0.56, 0.7, 0.77, 0.3), 2.0, 10.0)
		draw_rect(Rect2(-34, -44, 68, 88), Color("#16181d"))
		draw_rect(Rect2(-34, -44, 68, 88), Color(0.79, 0.63, 0.29, 0.45), false, 2.0)
		if dead:
			draw_rect(Rect2(-24, -32, 48, 64), Color(0.04, 0.04, 0.05))
			if int(_t * 7.0) % 5 == 0:
				draw_circle(Vector2(randf_range(-14, 14), randf_range(-20, 20)), 3.0, Color(1.0, 0.85, 0.5, 0.9))
			return
		draw_circle(Vector2(0, -4), 20.0, Color(0.0, 1.0, 0.4, 0.25 + 0.15 * sin(_t * 5.0)))
		draw_string(UIKit.title_font(), Vector2(-9, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.0, 1.0, 0.4, 0.85))
		if concealed and not revealed:
			# rejilla que lo tapa
			draw_rect(Rect2(-38, -48, 76, 96), Color("#1b1e23"))
			for k in 9:
				draw_line(Vector2(-36, -42 + k * 10), Vector2(36, -42 + k * 10), Color("#2b2f36"), 2.0)
		if GameState.detective_mode:
			var col := Color(1.0, 0.62, 0.15, 0.9) if feeds else Color(0.56, 0.7, 0.77, 0.6)
			draw_rect(Rect2(-42, -52, 84, 104), col, false, 2.0)


## Barrera de voltaje de suelo a techo: arcos verdes que saltan entre dos
## emisores. Inactiva, solo quedan los emisores chamuscados.
class ArcBarrier:
	extends Node2D
	var active: bool = true
	var height: float = 900.0
	var flicker: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 9

	func _process(delta: float) -> void:
		_t += delta
		flicker = maxf(0.0, flicker - delta)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-24, -22, 48, 22), Color("#24272d"))
		draw_rect(Rect2(-24, -height, 48, 22), Color("#24272d"))
		if not active:
			draw_rect(Rect2(-24, -22, 48, 4), Color(0.1, 0.1, 0.1))
			return
		var rr := RandomNumberGenerator.new()
		rr.seed = int(_t * 24.0)
		for arc in 3:
			var pts := PackedVector2Array()
			var y: float = -22.0
			while y > -height + 22.0:
				pts.append(Vector2(rr.randf_range(-16, 16), y))
				y -= rr.randf_range(30.0, 70.0)
			pts.append(Vector2(0, -height + 22.0))
			var a: float = 0.55 + 0.35 * rr.randf()
			if flicker > 0.0 and arc == 0:
				a = 0.2
			draw_polyline(pts, Color(0.55, 1.0, 0.75, a), 2.0 + arc, true)
		draw_rect(Rect2(-30, -height, 60, height), Color(0.0, 1.0, 0.4, 0.05 + 0.03 * sin(_t * 9.0)))


## Columna de voltaje que dispara del suelo al techo en ciclos: aviso ámbar,
## descarga. «permanent» la deja siempre encendida (hasta que se corte).
class ArcColumn:
	extends Node2D
	var height: float = 1000.0
	var period: float = 3.2
	var offset: float = 0.0
	var permanent: bool = false
	var active: bool = true
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 9

	## 0 apagada · 1 aviso · 2 descarga
	func phase() -> int:
		if not active:
			return 0
		if permanent:
			return 2
		var k: float = fposmod(_t + offset, period)
		if k < period - 1.7:
			return 0
		if k < period - 0.75:
			return 1
		return 2

	func hits(p: Node2D) -> bool:
		if phase() != 2:
			return false
		var py: float = p.global_position.y
		return absf(p.global_position.x - global_position.x) < 46.0 and py > global_position.y - height and py - 180.0 < global_position.y

	func _process(delta: float) -> void:
		var was: int = phase()
		_t += delta
		if was != 2 and phase() == 2 and not permanent and active:
			AudioManager.play("zap", global_position + Vector2(0, -height * 0.5), -12.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-20, -16, 40, 16), Color("#202329"))
		draw_rect(Rect2(-20, -height, 40, 16), Color("#202329"))
		var ph: int = phase()
		if ph == 1:
			var a: float = 0.3 + 0.5 * absf(sin(_t * 16.0))
			draw_rect(Rect2(-26, -20, 52, 6), Color(1.0, 0.62, 0.15, a))
			draw_rect(Rect2(-26, -height + 14, 52, 6), Color(1.0, 0.62, 0.15, a))
			draw_line(Vector2(0, -20), Vector2(0, -height + 20), Color(1.0, 0.62, 0.15, 0.12), 2.0)
		elif ph == 2:
			var rr := RandomNumberGenerator.new()
			rr.seed = int(_t * 30.0) + int(global_position.x)
			for arc in 2:
				var pts := PackedVector2Array()
				var y: float = -16.0
				while y > -height + 16.0:
					pts.append(Vector2(rr.randf_range(-22, 22), y))
					y -= rr.randf_range(28.0, 60.0)
				pts.append(Vector2(0, -height + 16.0))
				draw_polyline(pts, Color(0.6, 1.0, 0.8, 0.8 - arc * 0.25), 3.0 - arc, true)
			draw_rect(Rect2(-40, -height, 80, height), Color(0.0, 1.0, 0.4, 0.08))


## Suelo electrificado entre dos puntos: arcos que reptan por la rejilla.
## Pisarlo descarga a Batman (lo resuelve el nivel con «touches»).
class LiveFloor:
	extends Node2D
	var width: float = 1000.0
	var active: bool = true
	var shorted: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 9

	func touches(p: Node2D) -> bool:
		if not active:
			return false
		var x: float = p.global_position.x - global_position.x
		return x > 0.0 and x < width and p.global_position.y > -30.0 and bool(p.call("is_on_floor"))

	func short_out() -> void:
		active = false
		shorted = 1.0
		AudioManager.play("zap", global_position + Vector2(width * 0.5, 0), 0.0)

	func _process(delta: float) -> void:
		_t += delta
		shorted = maxf(0.0, shorted - delta * 0.6)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, -8, width, 10), Color(0.1, 0.11, 0.12))
		var x: float = 0.0
		while x < width:
			draw_line(Vector2(x, -8), Vector2(x, 2), Color(0.18, 0.2, 0.22), 2.0)
			x += 24.0
		if shorted > 0.0:
			draw_rect(Rect2(0, -16, width, 18), Color(1.0, 0.85, 0.5, 0.4 * shorted))
		if not active:
			return
		draw_rect(Rect2(0, -14, width, 14), Color(0.0, 1.0, 0.45, 0.1 + 0.05 * sin(_t * 11.0)))
		var rr := RandomNumberGenerator.new()
		rr.seed = int(_t * 22.0) + int(global_position.x)
		var n: int = int(width / 70.0)
		for k in n:
			var x0: float = rr.randf() * width
			var pts := PackedVector2Array([Vector2(x0, -4)])
			for j in 4:
				pts.append(Vector2(x0 + rr.randf_range(-26, 26), -8.0 - rr.randf_range(6, 34) * (j + 1) * 0.45))
			draw_polyline(pts, Color(0.6, 1.0, 0.8, 0.75), 2.0, true)


## Bastidor de servidores colgado del techo por cadenas. La Batgarra frontal
## lo arranca: cae sobre el suelo electrificado y lo cortocircuita («fallen»).
class HangingRack:
	extends Node2D
	signal fallen
	var ceil_y: float = -1100.0    # y global del anclaje
	var down: bool = false
	var _k: float = 0.0
	var _t: float = 0.0
	var _home: Vector2

	func _ready() -> void:
		add_to_group("pull_targets")
		z_index = 4
		_home = position

	func aim_point() -> Vector2:
		return global_position + Vector2(0, -90)

	func pull_label() -> String:
		return "derribar el bastidor"

	func can_be_grapple_pulled(p: Node2D) -> bool:
		if down:
			return false
		var d: Vector2 = aim_point() - p.global_position
		var pf: int = int(p.get("facing"))
		return d.x * pf > 40.0 and absf(d.x) < 760.0 and absf(d.y) < 820.0

	func grapple_pull(_p: Node2D) -> void:
		if down:
			return
		down = true
		AudioManager.play("debris", global_position)
		FX.sparks(get_parent(), aim_point())
		var t := create_tween()
		t.tween_property(self, "_k", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func() -> void:
			GameState.shake(10.0, 0.4)
			FX.explosion(get_parent(), Vector2(global_position.x, -20.0))
			fallen.emit())

	func reset_up() -> void:
		down = false
		_k = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var floor_local: float = -global_position.y
		var top_local: float = ceil_y - global_position.y
		if _k < 1.0:
			var sway: float = sin(_t * 1.3) * 4.0
			var off := Vector2(sway, floor_local * _k)
			var rot: float = _k * PI * 0.5
			if not down:
				draw_line(Vector2(-60, top_local), Vector2(-60 + sway, -180), Color(0.4, 0.42, 0.45), 3.0)
				draw_line(Vector2(60, top_local), Vector2(60 + sway, -180), Color(0.4, 0.42, 0.45), 3.0)
			draw_set_transform(off, rot, Vector2.ONE)
			_rack()
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if GameState.detective_mode and not down:
				draw_rect(Rect2(Vector2(-92, -196) + off, Vector2(184, 212)), Color(1.0, 0.62, 0.15, 0.9), false, 2.0)
		else:
			# tumbado sobre la rejilla: puente aislante
			var r := Rect2(-110, floor_local - 74.0, 220, 70)
			draw_rect(r, Color("#181b20"))
			draw_rect(r, Color(0.79, 0.63, 0.29, 0.35), false, 2.0)
			for i in 8:
				draw_rect(Rect2(r.position.x + 8 + i * 26, r.position.y + 8, 18, 54), Color("#0f1114"))
			if int(_t * 5.0) % 6 == 0:
				draw_circle(Vector2(randf_range(-90, 90), floor_local - 6.0), 3.0, Color(0.7, 1.0, 0.85, 0.9))

	func _rack() -> void:
		draw_rect(Rect2(-80, -180, 160, 180), Color("#181b20"))
		draw_rect(Rect2(-80, -180, 160, 180), Color(0.79, 0.63, 0.29, 0.35), false, 2.0)
		for i in 7:
			draw_rect(Rect2(-70, -170 + i * 24, 140, 16), Color("#0f1114"))
			draw_circle(Vector2(56, -162 + i * 24), 2.5, Color(0.0, 1.0, 0.4, 0.8) if (i + int(_t * 4.0)) % 3 == 0 else Color(0.79, 0.63, 0.29, 0.4))


## Arte de la guarida de Enygma: hormigón del viejo metro, bóveda de ladrillo,
## filas de servidores con luces verdes, cables por el techo, paneles con «?»
## dorados. Iluminación esmeralda y oro apagado. Dibujo estático (sin redibujar
## cada fotograma); lo animado va en LairMonitors.
class LairArt:
	extends Node2D
	var from_x: float = 0.0
	var to_x: float = 1000.0
	var ceil_y: float = -1100.0
	var ruined: bool = false
	var labels: Array = []     # [[x, texto], ...]

	func _ready() -> void:
		z_index = -5

	func _draw() -> void:
		var top: float = ceil_y - 500.0
		draw_rect(Rect2(from_x, top, to_x - from_x, -top), Color("#060a08"))
		# bóveda de ladrillo del viejo metro
		var x: float = from_x
		while x < to_x:
			draw_arc(Vector2(x + 300, ceil_y + 260), 330.0, PI, TAU, 24, Color(0.24, 0.2, 0.14, 0.35), 10.0, true)
			x += 600.0
		var rr := RandomNumberGenerator.new()
		rr.seed = 9061
		var y: float = ceil_y + 40.0
		while y < -40.0:
			x = from_x + (30.0 if int(y) % 2 == 0 else 0.0)
			while x < to_x:
				if rr.randf() < 0.35:
					draw_rect(Rect2(x, y, 58, 22), Color(0.1, 0.09, 0.07, 0.6))
				x += 64.0
			y += 28.0
		# cables gruesos por el techo
		for k in 4:
			var pts := PackedVector2Array()
			var cx: float = from_x
			while cx <= to_x:
				pts.append(Vector2(cx, ceil_y + 60 + k * 18 + sin(cx * 0.004 + k) * 26.0))
				cx += 80.0
			draw_polyline(pts, Color(0.03, 0.05, 0.04), 7.0 - k, true)
		# filas de servidores con LEDs
		x = from_x + 120.0
		var i: int = 0
		while x < to_x - 100.0:
			var h: float = 420.0 + float(i % 3) * 60.0
			draw_rect(Rect2(x, -h - 20, 110, h), Color("#0c110e"))
			draw_rect(Rect2(x, -h - 20, 110, h), Color(0.79, 0.63, 0.29, 0.12), false, 2.0)
			for r in int(h / 26.0):
				var ly: float = -h - 8 + r * 26.0
				draw_rect(Rect2(x + 8, ly, 94, 14), Color("#080b09"))
				if rr.randf() < 0.6:
					draw_circle(Vector2(x + 92, ly + 7), 2.5, Color(0.0, 1.0, 0.4, 0.75))
				if rr.randf() < 0.2:
					draw_circle(Vector2(x + 82, ly + 7), 2.5, Color(0.79, 0.63, 0.29, 0.6))
			x += 260.0 + float(i % 2) * 140.0
			i += 1
		# paneles con «?» dorados
		var tf: Font = UIKit.title_font()
		x = from_x + 420.0
		while x < to_x:
			draw_rect(Rect2(x, ceil_y + 200, 150, 190), Color(0.05, 0.07, 0.05))
			draw_rect(Rect2(x, ceil_y + 200, 150, 190), Color(0.79, 0.63, 0.29, 0.35), false, 2.0)
			draw_string(tf, Vector2(x + 44, ceil_y + 340), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(0.79, 0.63, 0.29, 0.28))
			x += 1300.0
		# resplandor esmeralda a ras de suelo
		draw_rect(Rect2(from_x, -220, to_x - from_x, 220), Color(0.0, 1.0, 0.4, 0.035))
		draw_line(Vector2(from_x, -2), Vector2(to_x, -2), Color(0.79, 0.63, 0.29, 0.2), 2.0)
		for l in labels:
			draw_string(tf, Vector2(float(l[0]), ceil_y + 150), String(l[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.79, 0.63, 0.29, 0.38))
		if ruined:
			# grietas y cascotes tras las explosiones
			rr.seed = 4410
			for k in 40:
				var c := Vector2(rr.randf_range(from_x, to_x), rr.randf_range(ceil_y + 40, -60))
				for j in 4:
					var a: float = rr.randf() * TAU
					draw_line(c, c + Vector2(cos(a), sin(a)) * rr.randf_range(20, 70), Color(0.02, 0.02, 0.02, 0.8), 2.0)
			for k in 30:
				var bx: float = rr.randf_range(from_x, to_x)
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 30, 0), Vector2(bx - 10, -rr.randf_range(20, 50)), Vector2(bx + 25, -rr.randf_range(10, 30)), Vector2(bx + 40, 0)]), Color("#14120f"))


## Pared de monitores de la guarida: cámaras de vigilancia de toda Gotham
## (comisaría, Torre Wayne, museo, muelles, Ace Chemicals) en verde. Modos:
## «feeds» (vigilancia), «files» (archivo de la contabilidad), «face» (el
## rostro de Enygma) y «name» (el nombre que lo cambia todo).
class LairMonitors:
	extends Node2D
	var cols: int = 4
	var rows: int = 3
	var mode: String = "feeds"
	var alarm: float = 0.0
	var broken: float = 0.0
	var _t: float = 0.0
	const FEEDS := ["CAM 01 · COMISARÍA CENTRAL", "CAM 07 · TORRE WAYNE", "CAM 12 · MUSEO DE GOTHAM", "CAM 19 · MUELLE 14",
		"CAM 23 · CALLEJÓN DEL CRIMEN", "CAM 31 · ACE CHEMICALS", "CAM 02 · SÓTANO GCPD", "CAM 44 · MANSIÓN WAYNE",
		"CAM 08 · CALLE GRANT", "CAM 15 · PUENTE DE GOTHAM", "CAM 27 · EAST END", "CAM 50 · AZOTEA GCPD"]

	func _ready() -> void:
		z_index = -2

	func _process(delta: float) -> void:
		_t += delta
		alarm = maxf(0.0, alarm - delta * 0.2)
		queue_redraw()

	func _draw() -> void:
		var w: float = 230.0
		var h: float = 140.0
		var gap: float = 14.0
		var total := Vector2(cols * w + (cols - 1) * gap, rows * h + (rows - 1) * gap)
		var o: Vector2 = -Vector2(total.x * 0.5, total.y)
		draw_rect(Rect2(o - Vector2(20, 20), total + Vector2(40, 40)), Color("#050806"))
		var mono: Font = UIKit.mono_font()
		var tf: Font = UIKit.title_font()
		var g := Color(0.0, 1.0, 0.4)
		for r in rows:
			for c in cols:
				var idx: int = r * cols + c
				var rect := Rect2(o + Vector2(c * (w + gap), r * (h + gap)), Vector2(w, h))
				draw_rect(rect.grow(4), Color("#0a0d0b"))
				var dead: bool = broken > 0.0 and (idx * 7 + int(_t * 3.0)) % 11 < int(broken * 8.0)
				if dead:
					draw_rect(rect, Color(0.02, 0.02, 0.02))
					continue
				draw_rect(rect, Color(0.0, 0.08, 0.04))
				if mode == "feeds" or mode == "files":
					_feed(rect, idx, g, mono)
				for k in 5:
					var yy: float = rect.position.y + fposmod(_t * 40.0 + k * 31.0 + idx * 13.0, rect.size.y)
					draw_line(Vector2(rect.position.x, yy), Vector2(rect.end.x, yy), Color(g.r, g.g, g.b, 0.06), 1.0)
				if alarm > 0.0 and int(_t * 6.0) % 2 == 0:
					draw_rect(rect, Color(0.86, 0.15, 0.15, 0.25 * alarm))
		var full := Rect2(o, total)
		if mode == "face":
			_face(full.get_center() + Vector2(0, 10), g, 2.6)
		elif mode == "name":
			draw_rect(full, Color(0.0, 0.05, 0.02, 0.85))
			var s: String = "BRUCE WAYNE"
			var fs: int = 96
			var sw: float = tf.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var jit := Vector2(sin(_t * 41.0) * 2.0, 0)
			draw_string(tf, full.get_center() + Vector2(-sw * 0.5, fs * 0.35) + jit, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(g.r, g.g, g.b, 0.95))
			draw_string(tf, full.get_center() + Vector2(-30, -fs * 0.6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Color(0.79, 0.63, 0.29, 0.7))
		elif mode == "files":
			draw_rect(Rect2(o + Vector2(0, total.y - 60), Vector2(total.x, 60)), Color(0.0, 0.05, 0.02, 0.9))
			draw_string(mono, o + Vector2(20, total.y - 22), "CIENCIAS APLICADAS · EMPRESAS WAYNE · CRUCE DE FECHAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(g.r, g.g, g.b, 0.9))

	func _feed(rect: Rect2, idx: int, g: Color, mono: Font) -> void:
		var rr := RandomNumberGenerator.new()
		rr.seed = 300 + idx
		# silueta de edificios / interior en verde
		var x: float = rect.position.x
		while x < rect.end.x - 10.0:
			var bh: float = rr.randf_range(20, rect.size.y * 0.6)
			draw_rect(Rect2(x, rect.end.y - bh, rr.randf_range(18, 40), bh), Color(g.r, g.g, g.b, 0.12))
			x += rr.randf_range(20, 44)
		draw_string(mono, rect.position + Vector2(6, 14), String(FEEDS[idx % FEEDS.size()]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(g.r, g.g, g.b, 0.75))
		if int(_t * 1.5 + idx) % 2 == 0:
			draw_circle(rect.end - Vector2(10, rect.size.y - 10), 3.0, Color(0.86, 0.15, 0.15, 0.9))

	## Rostro de Enygma en la señal pirata: bombín, rostro afilado, gafas y sonrisa ladeada.
	func _face(c: Vector2, g: Color, s: float) -> void:
		var head := PackedVector2Array()
		for k in 24:
			var a: float = TAU * float(k) / 24.0
			head.append(c + Vector2(cos(a) * 46.0, sin(a) * 64.0 + (8.0 if sin(a) > 0.6 else 0.0)) * s)
		draw_colored_polygon(head, Color(g.r, g.g, g.b, 0.16))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-70, -54) * s, c + Vector2(74, -60) * s, c + Vector2(74, -50) * s, c + Vector2(-70, -44) * s]), Color(g.r, g.g, g.b, 0.5))
		var crown := PackedVector2Array()
		for k in 13:
			var a2: float = PI + PI * float(k) / 12.0
			crown.append(c + Vector2(2 + cos(a2) * 44.0, -56 + sin(a2) * 52.0) * s)
		draw_colored_polygon(crown, Color(g.r, g.g, g.b, 0.38))
		draw_rect(Rect2(c + Vector2(-38, -14) * s, Vector2(30, 14) * s), Color(g.r, g.g, g.b, 0.6))
		draw_rect(Rect2(c + Vector2(6, -14) * s, Vector2(30, 14) * s), Color(g.r, g.g, g.b, 0.6))
		draw_polyline(PackedVector2Array([c + Vector2(-20, 26) * s, c + Vector2(0, 32 + 3.0 * sin(_t * 6.0)) * s, c + Vector2(22, 26) * s, c + Vector2(30, 16) * s]), Color(g.r, g.g, g.b, 0.8), 4.0, true)


## Cascote que cae del techo: línea roja de aviso y luego el bloque. «hits»
## comprueba el impacto con Batman una sola vez.
class Debris:
	extends Node2D
	var top_y: float = -1200.0
	var land_y: float = 0.0
	var warn: float = 0.9
	var _y: float = 0.0
	var _v: float = 0.0
	var _done: bool = false
	var _hit_checked: bool = false
	var size: float = 46.0

	func _ready() -> void:
		z_index = 8
		_y = top_y

	func falling() -> bool:
		return warn <= 0.0 and not _done

	func hits(p: Node2D) -> bool:
		if _hit_checked or not falling():
			return false
		var pc: Vector2 = p.global_position + Vector2(0, -90)
		if absf(pc.x - global_position.x) < size + 26.0 and absf(pc.y - _y) < size + 70.0:
			_hit_checked = true
			return true
		return false

	func _process(delta: float) -> void:
		if warn > 0.0:
			warn -= delta
		elif not _done:
			_v += 2600.0 * delta
			_y += _v * delta
			if _y >= land_y:
				_y = land_y
				_done = true
				AudioManager.play("debris", Vector2(global_position.x, land_y), -8.0)
				FX.burst(get_parent(), Vector2(global_position.x, land_y - 10.0), Color(0.45, 0.42, 0.38, 0.8), 10, 260.0, 0.5, 4.0)
				var t := create_tween()
				t.tween_property(self, "modulate:a", 0.0, 1.4).set_delay(0.8)
				t.tween_callback(queue_free)
		queue_redraw()

	func _draw() -> void:
		var top_l: float = top_y - global_position.y
		var land_l: float = land_y - global_position.y
		if warn > 0.0:
			var a: float = 0.25 + 0.45 * absf(sin(warn * 18.0))
			draw_dashed_line(Vector2(0, top_l), Vector2(0, land_l), Color(0.86, 0.15, 0.15, a * 0.6), 2.0, 16.0)
			draw_arc(Vector2(0, land_l - 4.0), size + 10.0, PI, TAU, 16, Color(0.86, 0.15, 0.15, a), 3.0, true)
			return
		var yl: float = _y - global_position.y
		draw_colored_polygon(PackedVector2Array([Vector2(-size, yl), Vector2(-size * 0.6, yl - size * 1.1), Vector2(size * 0.5, yl - size), Vector2(size, yl - size * 0.2), Vector2(size * 0.7, yl)]), Color("#2a2622"))
		draw_line(Vector2(-size * 0.6, yl - size * 1.1), Vector2(size * 0.5, yl - size), Color(0.55, 0.5, 0.42, 0.5), 2.0)
