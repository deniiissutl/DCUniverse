extends RefCounted
## Piezas compartidas del Capítulo 7 (Ace Chemicals): decorados de la planta,
## focos de vigilancia, fugas de vapor tóxico, balsas químicas, pruebas
## forenses, válvulas de escape y manómetro, cabina de control de Enygma y
## paneles del acertijo final.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")
## Luminiscencia del ácido de la planta: verde ácido #38B000 (distinto del
## verde neón #00FF66, exclusivo de los hackeos de Enygma).
const CHEM := Color("#38B000")
const A := preload("res://scenes/chapters/chapter7_ace_art.gd")


## Decorado de Ace Chemicals en el plano del juego. mode: "exterior" (valla
## del perímetro; la planta va en capas de parallax), "tower" (interior de la
## Torre de Mezclas) o "walkway" (sala de la pasarela central sobre la gran
## cuba). Lo fijo se dibuja una vez; lo animado, en AceArtFX.
class AceArt:
	extends Node2D
	var mode: String = "exterior"
	var from_x: float = 0.0
	var to_x: float = 4000.0
	var top_y: float = -1600.0
	var vats: Array = []     # [Rect2 del líquido] para las burbujas y el brillo

	func _ready() -> void:
		z_index = -6
		var fx := AceArtFX.new()
		fx.art = self
		fx.z_index = 1
		fx.light_mask = 0
		add_child(fx)
		queue_redraw()

	func _draw() -> void:
		match mode:
			"exterior":
				_exterior()
			"tower":
				_tower()
			_:
				_walkway()

	# --------------------------------------------------------------- exterior
	func _exterior() -> void:
		var dark := Color("#141a21")
		# valla perimetral con concertina
		var fx: float = from_x
		while fx < from_x + 700.0:
			draw_line(Vector2(fx, -220), Vector2(fx, 0), Color("#1b1f25"), 3.0)
			fx += 60.0
		draw_line(Vector2(from_x, -220), Vector2(from_x + 700.0, -220), Color("#1b1f25"), 3.0)
		for k in 12:
			draw_line(Vector2(from_x + k * 60.0, -220), Vector2(from_x + k * 60.0 + 60.0, 0), Color(0.3, 0.33, 0.36, 0.18), 1.0)
			draw_line(Vector2(from_x + k * 60.0 + 60.0, -220), Vector2(from_x + k * 60.0, 0), Color(0.3, 0.33, 0.36, 0.18), 1.0)
			draw_arc(Vector2(from_x + k * 60.0 + 30.0, -232), 14.0, 0.0, TAU, 10, Color(0.4, 0.43, 0.46, 0.3), 1.5)
		# rack de tuberías a ras de patio, de lado a lado
		A.D.pipe_rack(self, from_x + 700.0, to_x, -380.0, 0.0, dark, 3)

	# --------------------------------------------------------------- torre
	func _tower() -> void:
		var tf: Font = UIKit.title_font()
		var steel := Color("#11161c")
		draw_rect(Rect2(from_x, top_y, to_x - from_x, -top_y + 40.0), Color("#06080a"))
		# grandes cubas de mezcla al fondo, con el ácido a la vista
		for k in 4:
			var cx: float = from_x + 450.0 + k * 820.0
			var r := Rect2(cx - 170, -1150, 340, 1110)
			A.D.cylinder(self, r, Color("#0d1116"), A.ACID, 0.12)
			# mirilla de nivel: tubo de vidrio con el ácido a media altura
			var glass := Rect2(cx - 28, r.position.y + 200, 56, r.size.y - 300)
			draw_rect(glass.grow(8), Color("#1a2028"))
			draw_rect(glass, Color("#05070a"))
			var lvl: float = 0.35 + 0.12 * k
			var liq := Rect2(glass.position.x, glass.position.y + glass.size.y * lvl, glass.size.x, glass.size.y * (1.0 - lvl))
			draw_rect(liq, Color(A.ACID.r * 0.3, A.ACID.g * 0.3, A.ACID.b * 0.3))
			for m in 6:
				draw_line(Vector2(glass.end.x, glass.position.y + m * glass.size.y / 6.0), Vector2(glass.end.x + 14, glass.position.y + m * glass.size.y / 6.0), Color(0.6, 0.65, 0.7, 0.35), 2.0)
			vats.append(liq)
			A.D.spiral(self, r, Color("#1a2028"))
			draw_string(UIKit.mono_font(), Vector2(cx - 60, -1190), "MEZCLA %02d" % (k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.79, 0.63, 0.29, 0.35))
		# estructura: pilares de celosía y vigas
		var x: float = from_x + 40.0
		while x < to_x:
			A.D.truss(self, Vector2(x, 0), Vector2(x, top_y), 44.0, steel, 80.0)
			x += 680.0
		var y: float = top_y + 260.0
		while y < -200.0:
			A.D.truss(self, Vector2(from_x, y), Vector2(to_x, y), 28.0, steel, 90.0)
			y += 640.0
		# tuberías de presión y pasarelas colgantes de servicio
		A.D.pipe_rack(self, from_x, to_x, top_y + 420.0, top_y + 420.0, Color("#141a21"), 3)
		A.D.hanging_walk(self, from_x + 300.0, from_x + 1100.0, -1500.0, top_y + 260.0, Color("#161b22"))
		A.D.hanging_walk(self, from_x + 2500.0, from_x + 3300.0, -1250.0, top_y + 260.0, Color("#161b22"))
		draw_string(tf, Vector2(from_x + 120, top_y + 180), "TORRE DE MEZCLAS · ACE CHEMICALS", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.79, 0.63, 0.29, 0.28))

	# --------------------------------------------------------------- pasarela
	func _walkway() -> void:
		var tf: Font = UIKit.title_font()
		var steel := Color("#11161c")
		draw_rect(Rect2(from_x, top_y, to_x - from_x, -top_y + 40.0), Color("#05070a"))
		# ventanales de la sala: la planta de noche al otro lado
		for k in 3:
			var wx: float = from_x + 500.0 + k * 1400.0
			var wr := Rect2(wx, top_y + 260.0, 900.0, 520.0)
			draw_rect(wr, Color("#0a0f16"))
			A.D.chimney(self, wx + 200.0, wr.end.y, 480.0, 70.0, 44.0, Color("#0d1218"))
			A.D.cylinder(self, Rect2(wx + 420.0, wr.end.y - 300.0, 200.0, 300.0), Color("#0d1218"), A.ACID, 0.15)
			A.D.truss(self, Vector2(wx + 760.0, wr.end.y), Vector2(wx + 760.0, wr.position.y + 40.0), 34.0, Color("#10161d"), 60.0)
			for m in 4:
				draw_line(Vector2(wx + m * 300.0, wr.position.y), Vector2(wx + m * 300.0, wr.end.y), steel, 10.0)
			draw_rect(wr, steel, false, 10.0)
		# estructura y cadenas
		var x: float = from_x
		while x < to_x:
			A.D.truss(self, Vector2(x, 0), Vector2(x, top_y), 40.0, steel, 80.0)
			x += 840.0
		for cx in [from_x + 900.0, from_x + 2100.0, from_x + 3300.0]:
			var y: float = top_y
			while y < -560.0:
				draw_arc(Vector2(cx, y), 6.0, 0.0, TAU, 8, Color("#1a2028"), 2.0)
				y += 14.0
			draw_rect(Rect2(cx - 30, -560, 60, 40), Color("#1a2028"))
		A.D.hanging_walk(self, from_x + 200.0, from_x + 1300.0, -820.0, top_y, Color("#141a21"))
		# la gran cuba de ácido bajo la pasarela central
		draw_rect(Rect2(from_x, 40, to_x - from_x, 600), Color(A.ACID.r * 0.16, A.ACID.g * 0.16, A.ACID.b * 0.16))
		vats.append(Rect2(from_x, 20, to_x - from_x, 30))
		draw_string(tf, Vector2(from_x + 160, top_y + 200), "SALA DE CONTROL · PASARELA CENTRAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.79, 0.63, 0.29, 0.26))


## Lo animado del decorado: burbujas y brillo del ácido en las cubas.
class AceArtFX:
	extends Node2D
	var art: AceArt
	var _t: float = 0.0
	var _acc: float = 0.0
	var _low: bool = false

	func _ready() -> void:
		_low = GameState.low_gfx()

	func _process(delta: float) -> void:
		_t += delta
		_acc += delta
		if not _low or _acc >= 0.1:
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		if art == null:
			return
		for i in art.vats.size():
			var liq: Rect2 = art.vats[i]
			var glow: float = 0.16 + 0.05 * sin(_t * 1.3 + i)
			draw_rect(Rect2(liq.position.x, liq.position.y, liq.size.x, 8), Color(A.ACID.r, A.ACID.g, A.ACID.b, glow * 3.0))
			draw_rect(liq, Color(A.ACID.r, A.ACID.g, A.ACID.b, glow * (0.6 if art.mode == "walkway" else 0.35)))
			if art.mode == "walkway":
				# reflejo del ácido en las paredes de la sala
				draw_rect(Rect2(liq.position.x, -700.0, liq.size.x, 700.0), Color(A.ACID.r, A.ACID.g, A.ACID.b, glow * 0.18))
			elif not _low:
				for b in 3:
					var by: float = liq.end.y - fposmod(_t * 60.0 + b * 140.0 + i * 50.0, liq.size.y)
					draw_rect(Rect2(liq.position.x + 10 + b * 14.0, by, 6, 6), Color(A.ACID.r, A.ACID.g, A.ACID.b, 0.6))


## Foco de vigilancia sobre un mástil o una torreta. Barre entre dos ángulos;
## si ilumina a Batman (sin humo ni cobertura) durante un instante, da la
## alarma y lo sigue en rojo.
class AceSearchlight:
	extends Node2D
	signal spotted
	var a_from: float = deg_to_rad(60.0)
	var a_to: float = deg_to_rad(120.0)
	var half: float = deg_to_rad(9.0)
	var reach: float = 1400.0
	var speed: float = 0.45
	var on: bool = true
	var angle: float = deg_to_rad(90.0)
	var _t: float = 0.0
	var _seen: float = 0.0
	var _alert: float = 0.0
	var phase: float = 0.0

	func _ready() -> void:
		z_index = 3
		_t = phase

	func reset() -> void:
		_seen = 0.0
		_alert = 0.0

	## ¿El cono ilumina el punto p (con línea de visión)?
	func lights(p: Vector2) -> bool:
		if not on:
			return false
		var d: Vector2 = p - global_position
		if d.length() > reach or absf(angle_difference(d.angle(), angle)) > half:
			return false
		var q := PhysicsRayQueryParameters2D.create(global_position, p, 1)
		return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

	## Llamar cada fotograma con el jugador. Devuelve true el fotograma en que da la alarma.
	func watch(pl: PlayerController, delta: float) -> bool:
		if not on:
			return false
		var cp: Vector2 = pl.chest_position()
		var lit: bool = lights(cp) and not pl.in_smoke and pl.state != PlayerController.S.VENT
		if _alert > 0.0:
			_alert -= delta
			angle = lerp_angle(angle, (cp - global_position).angle(), clampf(delta * 4.0, 0.0, 1.0))
			return false
		if lit:
			_seen += delta
			if _seen >= 0.55:
				_seen = 0.0
				_alert = 5.0
				AudioManager.play("alarm", global_position, -4.0)
				spotted.emit()
				return true
		else:
			_seen = maxf(0.0, _seen - delta * 0.8)
		return false

	func is_alert() -> bool:
		return _alert > 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _alert <= 0.0 and on:
			var k: float = 0.5 + 0.5 * sin(_t * speed)
			angle = lerp_angle(angle, lerpf(a_from, a_to, k), clampf(delta * 3.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-22, -14, 44, 40), Color("#20252c"))
		draw_set_transform(Vector2.ZERO, angle, Vector2.ONE)
		draw_rect(Rect2(-12, -18, 46, 36), Color("#2c323b"))
		var hot: bool = _alert > 0.0
		var lamp := Color(1.0, 0.35, 0.3) if hot else Color(1.0, 0.97, 0.85)
		draw_circle(Vector2(34, 0), 15.0, Color(lamp.r, lamp.g, lamp.b, 0.95 if on else 0.15))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not on:
			return
		var a0: Vector2 = Vector2.from_angle(angle - half) * reach
		var a1: Vector2 = Vector2.from_angle(angle + half) * reach
		var col := Color(1.0, 0.3, 0.25, 0.11) if hot else Color(0.95, 0.97, 1.0, 0.07)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, a0, a1]), col)
		var b0: Vector2 = Vector2.from_angle(angle - half * 0.4) * reach
		var b1: Vector2 = Vector2.from_angle(angle + half * 0.4) * reach
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, b0, b1]), Color(col.r, col.g, col.b, col.a))
		if _seen > 0.05:
			draw_arc(Vector2.ZERO, 30.0, -PI * 0.5, -PI * 0.5 + TAU * (_seen / 0.55), 24, Color(RED.r, RED.g, RED.b, 0.9), 4.0, true)


## Fuga de vapor tóxico de una tubería rota: reposo, siseo de aviso y chorro
## (hacia arriba o de lado). El chorro hace daño y empuja.
class SteamVent:
	extends Node2D
	var dir: Vector2 = Vector2.UP
	var length: float = 360.0
	var idle: float = 2.6
	var warn_time: float = 0.75
	var burst_time: float = 1.3
	var phase: float = 0.0
	var active: bool = true
	var _t: float = 0.0
	var _state: int = 0     # 0 reposo · 1 aviso · 2 chorro
	var _hit_cd: float = 0.0
	var _puff: float = 0.0

	func _ready() -> void:
		z_index = 6
		_t = phase

	func bursting() -> bool:
		return _state == 2

	func _process(delta: float) -> void:
		if not active:
			_state = 0
			queue_redraw()
			return
		_t += delta
		_hit_cd = maxf(0.0, _hit_cd - delta)
		var cyc: float = idle + warn_time + burst_time
		var k: float = fmod(_t, cyc)
		var ns: int = 0 if k < idle else (1 if k < idle + warn_time else 2)
		if ns != _state:
			_state = ns
			if _state == 1:
				AudioManager.play("smoke", global_position, -14.0)
			elif _state == 2:
				AudioManager.play("whoosh", global_position, -8.0)
		_puff -= delta
		if _state >= 1 and _puff <= 0.0 and not GameState.low_gfx():
			_puff = 0.12 if _state == 2 else 0.3
			var tip: Vector2 = global_position + dir * (length * (0.8 if _state == 2 else 0.1))
			FX.burst(get_parent(), tip, Color(0.75, 0.82, 0.62, 0.35), 4, 80.0, 0.6, 9.0, -60.0)
		queue_redraw()

	## ¿El chorro alcanza al jugador? (una vez cada medio segundo)
	func hits(p: Node2D) -> bool:
		if _state != 2 or _hit_cd > 0.0:
			return false
		var c: Vector2 = p.global_position + Vector2(0, -90)
		var a: Vector2 = global_position
		var b: Vector2 = global_position + dir * length
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < 70.0:
			_hit_cd = 0.5
			return true
		return false

	func _draw() -> void:
		# boca de la tubería
		var n: Vector2 = dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([n * 16 - dir * 10, n * 16 + dir * 14, -n * 16 + dir * 14, -n * 16 - dir * 10]), Color("#2a2f36"))
		draw_line(-dir * 40.0, -dir * 10.0, Color("#1f2329"), 20.0)
		if _state == 1:
			var a: float = 0.4 + 0.4 * absf(sin(_t * 20.0))
			draw_circle(dir * 20.0, 10.0, Color(CHEM.r, CHEM.g, CHEM.b, a * 0.5))
			draw_line(dir * 20.0, dir * length, Color(CHEM.r, CHEM.g, CHEM.b, 0.08 * a), 40.0)
		elif _state == 2:
			for k in 6:
				var t0: float = float(k) / 6.0
				var w: float = lerpf(26.0, 120.0, t0)
				var c: Vector2 = dir * (length * (t0 + 0.08))
				draw_circle(c + n * sin(_t * 9.0 + k) * 10.0, w * 0.5, Color(0.78, 0.84, 0.66, 0.22 - t0 * 0.12))
			draw_line(dir * 14.0, dir * length * 0.9, Color(0.86, 0.9, 0.78, 0.18), 30.0)


## Balsa / cuba de compuestos químicos. Tocarla quema y devuelve a Batman al
## último punto seguro.
class ChemPool:
	extends Node2D
	var width: float = 600.0
	var depth: float = 60.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 9

	func touches(p: Node2D) -> bool:
		var x: float = p.global_position.x - global_position.x
		return x > 0.0 and x < width and p.global_position.y > global_position.y - 12.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var det: bool = GameState.detective_mode
		draw_rect(Rect2(0, -6, width, depth + 6), DetVision.hi(DetVision.ACID, 0.55) if det else Color(CHEM.r * 0.3, CHEM.g * 0.3, CHEM.b * 0.3))
		var a: float = 0.35 + 0.1 * sin(_t * 2.0)
		if det:
			draw_rect(Rect2(0, -30, width, 24), DetVision.hi(DetVision.ACID, 0.18))
		var pts := PackedVector2Array()
		var x: float = 0.0
		while x <= width:
			pts.append(Vector2(x, -8.0 + sin(x * 0.03 + _t * 2.5) * 3.0))
			x += 20.0
		draw_polyline(pts, Color(CHEM.r, CHEM.g, CHEM.b, a + 0.3), 3.0)
		draw_rect(Rect2(0, -2, width, 14), Color(CHEM.r, CHEM.g, CHEM.b, a * 0.5))
		if not GameState.low_gfx():
			for k in int(width / 90.0):
				var bx: float = fmod(k * 97.0 + _t * 13.0, width)
				var r: float = 3.0 + 3.0 * absf(sin(_t * 3.0 + k))
				draw_circle(Vector2(bx, -4), r, Color(CHEM.r, CHEM.g, CHEM.b, 0.5))


## Prueba forense de Ace Chemicals: se analiza con la Visión Detective.
class EvidenceClue:
	extends InteractableTypes.Clue

	func _draw() -> void:
		var det: bool = GameState.detective_mode
		var a: float = 0.95 if det else 0.45
		match look:
			"cisterna":
				# albarán sujeto a la escalerilla de una cisterna
				draw_rect(Rect2(-14, -150, 28, 36), Color(0.85, 0.82, 0.72, a))
				for k in 4:
					draw_line(Vector2(-10, -142 + k * 7), Vector2(9, -142 + k * 7), Color(0.2, 0.2, 0.22, a), 1.0)
				draw_rect(Rect2(-6, -122, 12, 6), Color(RED.r, RED.g, RED.b, a))
			"valvula":
				# volante de válvula forzado con un precinto verde
				draw_arc(Vector2(0, -60), 22.0, 0.0, TAU, 20, Color(0.55, 0.58, 0.6, a), 4.0, true)
				draw_line(Vector2(-22, -60), Vector2(22, -60), Color(0.55, 0.58, 0.6, a), 3.0)
				draw_line(Vector2(0, -82), Vector2(0, -38), Color(0.55, 0.58, 0.6, a), 3.0)
				draw_string(UIKit.title_font(), Vector2(-8, -48), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(GREEN.r, GREEN.g, GREEN.b, a))
				for k in 3:
					draw_line(Vector2(-16 + k * 12, -30), Vector2(-12 + k * 12, -20), Color(0.8, 0.85, 0.9, a * 0.7), 1.5)
			"cable":
				# fibra de WayneTech que sube por el mástil de la antena
				draw_line(Vector2(-30, -2), Vector2(0, -2), Color(0.1, 0.12, 0.14, 1.0), 5.0)
				draw_line(Vector2(0, -2), Vector2(0, -420), Color(0.1, 0.12, 0.14, 1.0), 5.0)
				if det:
					draw_dashed_line(Vector2(0, -2), Vector2(0, -420), DetVision.hi(DetVision.CYAN, 0.85), 3.0, 14.0)
				draw_rect(Rect2(-18, -24, 36, 20), Color("#1b1e23"))
				draw_rect(Rect2(-18, -24, 36, 20), Color(STEEL.r, STEEL.g, STEEL.b, a * 0.6), false, 1.5)
			"credencial":
				# credencial de un operario y una brida cortada
				draw_rect(Rect2(-12, -8, 24, 16), Color(0.86, 0.86, 0.82, a))
				draw_rect(Rect2(-9, -5, 8, 9), Color(0.4, 0.45, 0.5, a))
				draw_line(Vector2(2, -3), Vector2(9, -3), Color(0.2, 0.2, 0.2, a), 1.0)
				draw_arc(Vector2(24, -4), 8.0, 0.4, 5.4, 12, Color(0.92, 0.92, 0.92, a), 2.0)
			_:
				super._draw()
		if det and not scanned:
			var near: bool = DetVision.player_near(global_position + anchor, reach)
			DetVision.marker(self, anchor + Vector2(0, -40), 34.0, _t, "ANALIZAR PRUEBA" if near else "PRUEBA", near)
		elif det and scanned:
			draw_arc(anchor + Vector2(0, -40), 26.0, 0.0, TAU, 24, DetVision.hi(DetVision.CYAN, 0.5), 1.5, true)


## Válvula de escape de la Torre de Mezclas. Su tubería sube hasta el colector
## de la chimenea. En Visión Detective, las que llevan presión brillan en ámbar
## y las de señuelo en acero apagado. Un Batarang en el volante la bloquea.
class Valve:
	extends Node2D
	signal blocked(real: bool)
	var real: bool = true
	var pipe: PackedVector2Array = PackedVector2Array()   # globales, desde la válvula
	var enabled: bool = false
	var dead: bool = false
	var _t: float = 0.0
	var _flash: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 3

	func is_hittable() -> bool:
		return enabled and not dead

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 56.0:
			return false
		dead = true
		_flash = 1.0
		FX.sparks(get_parent(), c)
		if real:
			AudioManager.play("block", c, 0.0)
			FX.burst(get_parent(), c, Color(0.8, 0.85, 0.7, 0.5), 12, 220.0, 0.7, 8.0, -40.0)
		else:
			AudioManager.play("alarm", c, -6.0)
			FX.burst(get_parent(), c, Color(CHEM.r, CHEM.g, CHEM.b, 0.6), 18, 320.0, 0.8, 8.0, -80.0)
		blocked.emit(real)
		return true

	func restore() -> void:
		dead = false

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta)
		queue_redraw()

	func _draw() -> void:
		var det: bool = GameState.detective_mode
		for i in range(1, pipe.size()):
			var a: Vector2 = to_local(pipe[i - 1])
			var b: Vector2 = to_local(pipe[i])
			draw_line(a, b, Color("#15181c"), 16.0)
			draw_line(a, b, Color("#262b31"), 10.0)
			if det and enabled and not dead and not real:
				# señuelo: no lleva a ninguna parte (trazo de acero, sin color en el visor)
				draw_dashed_line(a, b, Color(STEEL.r, STEEL.g, STEEL.b, 0.5), 3.0, 12.0)
		if det and enabled and real and pipe.size() > 1:
			# rastreo: la presión viaja por la tubería hasta el colector de la chimenea
			var loc := PackedVector2Array()
			for q in pipe:
				loc.append(to_local(q))
			DetVision.trace(self, loc, _t, not dead)
		# cuerpo y volante
		draw_rect(Rect2(-26, -22, 52, 44), Color("#20242a"))
		var spin: float = 0.0 if dead else _t * (2.0 if real else 1.2)
		var col := Color(0.45, 0.48, 0.5) if dead else (Color(0.86, 0.15, 0.15) if int(_t * 3.0) % 2 == 0 else Color(0.6, 0.12, 0.12))
		if det and not dead:
			col = Color(0.42, 0.47, 0.52)   # en el visor el rojo es solo para enemigos
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, col, 5.0, true)
		for k in 3:
			var d: Vector2 = Vector2.from_angle(spin + k * TAU / 3.0) * 22.0
			draw_line(-d, d, col, 3.0)
		if dead and real:
			# bloqueada: el Batarang clavado en el volante
			draw_colored_polygon(Batarang.shape(1.3), Color(0.1, 0.1, 0.12))
		if det and enabled and not dead:
			if real:
				var near: bool = DetVision.player_near(global_position, 900.0)
				DetVision.marker(self, Vector2.ZERO, 32.0, _t, "VÁLVULA · BATARANG" if near else "", near)
			else:
				draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, Color(STEEL.r, STEEL.g, STEEL.b, 0.4), 2.0, true)
		if _flash > 0.0:
			draw_circle(Vector2.ZERO, 40.0 * (1.0 + _flash), Color(1.0, 0.9, 0.6, 0.25 * _flash))


## Manómetro de la sobrecarga (interfaz): esfera con aguja y zona roja.
class PressureGauge:
	extends Control
	var value: float = 0.0      # 0..1
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 132.0)
		var r: float = 58.0
		var crit: bool = value >= 0.8
		draw_circle(c, r + 8.0, Color(0.008, 0.012, 0.02, 0.8))
		draw_arc(c, r, PI * 0.75, PI * 2.25, 48, Color(0.56, 0.7, 0.77, 0.35), 4.0, true)
		draw_arc(c, r, PI * 0.75 + PI * 1.5 * 0.8, PI * 2.25, 24, Color(RED.r, RED.g, RED.b, 0.9), 6.0, true)
		for k in 11:
			var a: float = PI * 0.75 + PI * 1.5 * float(k) / 10.0
			draw_line(c + Vector2.from_angle(a) * (r - 10.0), c + Vector2.from_angle(a) * (r - 2.0), Color(0.8, 0.85, 0.9, 0.5), 2.0)
		var jitter: float = sin(_t * 31.0) * 0.012 * (1.0 + value * 2.0)
		var na: float = PI * 0.75 + PI * 1.5 * clampf(value + jitter, 0.0, 1.0)
		var tip: Vector2 = c + Vector2.from_angle(na) * (r - 8.0)
		var ncol := RED if crit and int(_t * 6.0) % 2 == 0 else Color(0.95, 0.95, 0.9)
		draw_line(c, tip, ncol, 3.0, true)
		draw_circle(c, 6.0, Color("#2a2d33"))
		if crit:
			draw_arc(c, r + 14.0, 0.0, TAU, 48, Color(RED.r, RED.g, RED.b, 0.3 + 0.3 * sin(_t * 12.0)), 3.0, true)


## Cabina de control de Enygma sobre la pasarela central: cristal blindado,
## consola de emisión y pantallas con su rostro. «shield»: 1 cerrada, 0 abierta.
class ControlCabin:
	extends Node2D
	var shield: float = 1.0
	var rage: float = 0.0
	var broadcast: float = 0.0     # 0..1 progreso de la emisión
	var _t: float = 0.0

	var _glass: CabinGlass

	func _ready() -> void:
		z_index = 1
		# el cristal se dibuja por delante de Enygma
		_glass = CabinGlass.new()
		_glass.cabin = self
		_glass.z_index = 3
		add_child(_glass)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		_glass.queue_redraw()

	func _draw() -> void:
		var body := Rect2(-220, -300, 440, 300)
		draw_rect(Rect2(-240, -10, 480, 24), Color("#1b1f25"))
		draw_rect(body, Color("#0d1114"))
		draw_rect(body, Color(0.56, 0.7, 0.77, 0.25), false, 3.0)
		# antena de emisión
		draw_line(Vector2(160, -300), Vector2(160, -560), Color("#1d2228"), 8.0)
		for k in 4:
			draw_line(Vector2(160 - 40 + k * 8, -560 + k * 60), Vector2(160 + 40 - k * 8, -560 + k * 60), Color("#1d2228"), 4.0)
		var blink: bool = int(_t * 2.0) % 2 == 0
		draw_circle(Vector2(160, -566), 7.0, Color(RED.r, RED.g, RED.b, 0.95 if blink else 0.3))
		if broadcast > 0.0:
			for k in 3:
				var rr: float = fmod(_t * 120.0 + k * 60.0, 180.0)
				draw_arc(Vector2(160, -566), rr, -PI * 0.9, -PI * 0.1, 24, Color(GREEN.r, GREEN.g, GREEN.b, 0.4 * (1.0 - rr / 180.0) * broadcast), 2.0, true)
		# pantallas interiores (rostro de Enygma)
		for k in 2:
			var sc := Rect2(-200 + k * 210, -270, 190, 120)
			draw_rect(sc, Color(0.0, 0.06, 0.03))
			EnygmaSignal.draw_face(self, sc.get_center() + Vector2(0, 6), 0.55, _t + k * 0.3, 0.8)
		# consola y barra de emisión
		draw_rect(Rect2(-180, -120, 360, 50), Color("#1a1e24"))
		draw_rect(Rect2(-160, -104, 320, 8), Color(0.05, 0.12, 0.08))
		draw_rect(Rect2(-160, -104, 320 * broadcast, 8), Color(GREEN.r, GREEN.g, GREEN.b, 0.8))


## Cristal blindado y persiana de acero de la cabina (por delante de Enygma).
class CabinGlass:
	extends Node2D
	var cabin: Node2D

	func _draw() -> void:
		var shield: float = float(cabin.get("shield"))
		var rage: float = float(cabin.get("rage"))
		var t: float = float(cabin.get("_t"))
		var body := Rect2(-220, -300, 440, 300)
		draw_rect(body, Color(0.0, 1.0, 0.4, 0.05 + 0.03 * sin(t * 2.0)))
		draw_line(body.position + Vector2(40, 20), body.position + Vector2(140, 280), Color(1, 1, 1, 0.08), 4.0)
		if shield > 0.01:
			var h: float = 300.0 * shield
			draw_rect(Rect2(-220, -300, 440, h), Color(0.12, 0.14, 0.17, 0.92))
			var y: float = -300.0
			while y < -300.0 + h:
				draw_line(Vector2(-220, y), Vector2(220, y), Color(0.25, 0.28, 0.32, 0.8), 2.0)
				y += 22.0
		if rage > 0.0:
			draw_rect(body.grow(6), Color(RED.r, RED.g, RED.b, 0.25 * rage * (0.5 + 0.5 * sin(t * 8.0))), false, 4.0)

## Panel de respuesta del acertijo final: un Batarang lo elige.
class AnswerPanel:
	extends Node2D
	signal chosen(correct: bool)
	var text: String = ""
	var correct: bool = false
	var enabled: bool = false
	var dead: bool = false
	var _t: float = 0.0
	var _flash: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 3

	func is_hittable() -> bool:
		return enabled and not dead

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 80.0:
			return false
		_flash = 1.0
		FX.sparks(get_parent(), c)
		if correct:
			dead = true
			AudioManager.play("scan_done", c, 0.0)
		else:
			AudioManager.play("alarm", c, -4.0)
		chosen.emit(correct)
		return true

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(-110, -60, 220, 120)
		draw_rect(r.grow(6), Color("#14171b"))
		var lit: bool = enabled and not dead
		draw_rect(r, Color(0.0, 0.07, 0.03) if lit else Color("#0c0e10"))
		var f: Font = UIKit.mono_font()
		var col := Color(GREEN.r, GREEN.g, GREEN.b, 0.9) if lit else Color(0.5, 0.55, 0.5, 0.35)
		if dead:
			col = Color(GOLD.r, GOLD.g, GOLD.b, 0.9)
		var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(f, Vector2(-tw * 0.5, 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
		draw_rect(r, Color(col.r, col.g, col.b, 0.5), false, 2.0)
		if lit and int(_t * 2.5) % 2 == 0:
			draw_string(UIKit.title_font(), Vector2(-12, -70), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(GREEN.r, GREEN.g, GREEN.b, 0.6))
		if lit and GameState.detective_mode:
			DetVision.outline_rect(self, r, _t)
		if _flash > 0.0:
			var fc := Color(1.0, 0.9, 0.5) if correct else Color(1.0, 0.25, 0.2)
			draw_rect(r.grow(10), Color(fc.r, fc.g, fc.b, 0.5 * _flash), false, 6.0)


## Pantalla gigante con la emisión pirata de Enygma (rostro y cuenta atrás).
class BroadcastScreen:
	extends Node2D
	var size_px: Vector2 = Vector2(520, 300)
	var on: float = 1.0
	var countdown: String = ""
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -4

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(-size_px * 0.5, size_px)
		draw_rect(r.grow(14), Color("#111418"))
		draw_rect(r, Color(0.0, 0.05, 0.025))
		if on > 0.01:
			EnygmaSignal.draw_face(self, Vector2(0, 10), size_px.y / 300.0 * 1.15, _t, on)
		if countdown != "":
			var f: Font = UIKit.mono_font()
			var tw: float = f.get_string_size(countdown, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
			draw_string(f, Vector2(-tw * 0.5, r.end.y - 20), countdown, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(GREEN.r, GREEN.g, GREEN.b, 0.85))



## Rastreo de la Visión Detective: une cada objetivo (pista, nodo, panel…) con
## lo que desbloquea mediante un cable cian animado y, si `mark`, le pone el
## marcador ámbar. links: [[objetivo: Node2D, puntos globales: PackedVector2Array]].
## Un objetivo está resuelto si tiene `scanned` o `dead` a true (o ya no existe).
class DetTrace:
	extends Node2D
	var links: Array = []
	var mark: bool = false
	var active: bool = true
	var _t: float = 0.0
	var _was: bool = false

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		_t += delta
		if GameState.detective_mode or _was:
			queue_redraw()
		_was = GameState.detective_mode

	static func solved(n: Node) -> bool:
		if n == null or not is_instance_valid(n):
			return true
		return bool(n.get("scanned")) if "scanned" in n else bool(n.get("dead")) if "dead" in n else false

	func _draw() -> void:
		if not GameState.detective_mode or not active:
			return
		for l in links:
			var tgt: Node = l[0]
			var pts: PackedVector2Array = l[1]
			var loc := PackedVector2Array()
			for q in pts:
				loc.append(to_local(q))
			var done: bool = solved(tgt)
			DetVision.trace(self, loc, _t, not done)
			if mark and not done:
				DetVision.marker(self, to_local((tgt as Node2D).global_position), 30.0, _t)
