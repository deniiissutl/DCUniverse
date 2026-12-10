extends RefCounted
## Arquitectura de Ace Chemicals: la planta química como silueta por capas con
## parallax (chimeneas con vapor iluminado, depósitos cilíndricos y esféricos,
## celosías de acero, racks de tuberías y pasarelas colgantes sobre cubas de
## ácido), el cartel luminoso de ACE CHEMICALS y la Batseñal en las nubes.
##
## Rendimiento: cada módulo es un CanvasItem propio que se dibuja UNA vez (Godot
## descarta los que quedan fuera de cámara); lo animado (vapor, balizas, neón)
## va en nodos pequeños aparte, que en Modo Rendimiento se redibujan a 10 Hz y
## con menos partículas.

const ACID := Color("#38B000")
const SODIUM := Color(1.0, 0.72, 0.38)
const NEON := Color(1.0, 0.45, 0.16)
const GREEN := Color("#00FF66")


# =================================================================== dibujo
class D:
	extends RefCounted
	static var _soft: Texture2D

	## Mancha radial suave compartida (vapor, halos): 2 triángulos por dibujo
	## en vez de los ~64 de un draw_circle.
	static func soft() -> Texture2D:
		if _soft == null:
			var g := Gradient.new()
			g.set_color(0, Color(1, 1, 1, 1))
			g.set_color(1, Color(1, 1, 1, 0))
			g.add_point(0.55, Color(1, 1, 1, 0.55))
			var t := GradientTexture2D.new()
			t.gradient = g
			t.fill = GradientTexture2D.FILL_RADIAL
			t.fill_from = Vector2(0.5, 0.5)
			t.fill_to = Vector2(1.0, 0.5)
			t.width = 64
			t.height = 64
			_soft = t
		return _soft

	static func puff(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
		ci.draw_texture_rect(soft(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)

	## Vista de la cámara en coordenadas locales del CanvasItem (para descartar).
	static func view_rect(ci: CanvasItem, margin: float) -> Rect2:
		var vp: Rect2 = ci.get_viewport_rect()
		var inv: Transform2D = ci.get_global_transform_with_canvas().affine_inverse()
		var a: Vector2 = inv * vp.position
		var b: Vector2 = inv * vp.end
		return Rect2(a, b - a).abs().grow(margin)

	## Vapor iluminado desde abajo sobre una chimenea, con baliza de aviación.
	static func steam(ci: CanvasItem, top: Vector2, t: float, puffs: int, seed_f: float, drift: float = 260.0, rise: float = 420.0) -> void:
		for j in puffs:
			var life: float = fposmod(t * 0.12 + j / float(puffs) + seed_f, 1.0)
			var p: Vector2 = top + Vector2(life * drift + sin(t * 0.5 + j) * 14.0, -life * rise)
			var r: float = 50.0 + life * 170.0
			var a: float = (1.0 - life) * 0.3
			puff(ci, p, r, Color(0.55, 0.58, 0.55, a))
			puff(ci, p + Vector2(0, r * 0.3), r * 0.75, Color(SODIUM.r, SODIUM.g * 0.9, SODIUM.b * 0.7, a * 0.55))
			puff(ci, p + Vector2(-r * 0.2, r * 0.45), r * 0.55, Color(ACID.r, ACID.g, ACID.b, a * 0.4))
		if int(t * 1.2 + seed_f * 10.0) % 2 == 0:
			ci.draw_rect(Rect2(top + Vector2(-4, -10), Vector2(8, 8)), Color(1.0, 0.15, 0.12, 0.95))
			puff(ci, top + Vector2(0, -6), 22.0, Color(1.0, 0.15, 0.12, 0.4))

	## Cuerpo cilíndrico con sombreado por franjas y cúpula elíptica.
	static func cylinder(ci: CanvasItem, r: Rect2, col: Color, rim: Color, dome: float = 0.18) -> void:
		var n: int = 9
		var w: float = r.size.x / n
		for i in n:
			var k: float = cos((float(i) + 0.5) / n * PI - PI * 0.5)   # 0 en los bordes, 1 en el centro
			var c: Color = col.lerp(col.lightened(0.22), k * 0.6)
			if i >= n - 2:
				c = c.lerp(rim, 0.12)   # borde iluminado por el ácido
			ci.draw_rect(Rect2(r.position.x + i * w, r.position.y, w + 1.0, r.size.y), c)
		# cúpula
		var pts := PackedVector2Array()
		var hh: float = r.size.x * dome
		for i in 17:
			var a: float = PI + PI * i / 16.0
			pts.append(Vector2(r.position.x + r.size.x * 0.5 + cos(a) * r.size.x * 0.5, r.position.y + sin(a) * hh))
		ci.draw_colored_polygon(pts, col.lightened(0.06))
		# aros y costuras
		var y: float = r.position.y + 50.0
		while y < r.end.y - 20.0:
			ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), col.darkened(0.35), 2.0)
			y += 70.0
		ci.draw_line(Vector2(r.end.x - 2.0, r.position.y), Vector2(r.end.x - 2.0, r.end.y), Color(rim.r, rim.g, rim.b, 0.35), 2.0)


	## Escalera helicoidal alrededor de un depósito.
	static func spiral(ci: CanvasItem, r: Rect2, col: Color) -> void:
		var y: float = r.end.y
		var left: bool = true
		while y > r.position.y + 60.0:
			var y2: float = y - 110.0
			var a := Vector2(r.position.x if left else r.end.x, y)
			var b := Vector2(r.end.x if left else r.position.x, y2)
			ci.draw_line(a, b, col, 3.0)
			ci.draw_line(a + Vector2(0, -26), b + Vector2(0, -26), Color(col.r, col.g, col.b, col.a * 0.6), 1.5)
			y = y2
			left = not left


	## Chimenea troncocónica con franjas de aviso y escalerilla.
	static func chimney(ci: CanvasItem, x: float, base: float, h: float, wb: float, wt: float, col: Color) -> Vector2:
		var top: float = base - h
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - wb * 0.5, base), Vector2(x + wb * 0.5, base), Vector2(x + wt * 0.5, top), Vector2(x - wt * 0.5, top)]), col)
		# lado iluminado
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + wb * 0.2, base), Vector2(x + wb * 0.5, base), Vector2(x + wt * 0.5, top), Vector2(x + wt * 0.2, top)]), col.lightened(0.07))
		for k in 2:
			var y: float = top + 40.0 + k * 90.0
			var f: float = (y - top) / h
			var hw: float = lerpf(wt, wb, f) * 0.5
			ci.draw_rect(Rect2(x - hw, y, hw * 2.0, 34.0), Color(0.42, 0.12, 0.1, 0.55))
		ci.draw_rect(Rect2(x - wt * 0.5 - 6.0, top - 8.0, wt + 12.0, 12.0), col.lightened(0.1))
		ci.draw_line(Vector2(x - wb * 0.25, base), Vector2(x - wt * 0.25, top), col.lightened(0.15), 2.0)
		return Vector2(x, top - 8.0)


	## Celosía de acero: dos montantes con arriostramiento en X.
	static func truss(ci: CanvasItem, a: Vector2, b: Vector2, width: float, col: Color, step: float = 70.0) -> void:
		var d: Vector2 = (b - a)
		var len_: float = d.length()
		if len_ < 1.0:
			return
		var u: Vector2 = d / len_
		var nrm := Vector2(-u.y, u.x) * width * 0.5
		ci.draw_line(a + nrm, b + nrm, col, 3.0)
		ci.draw_line(a - nrm, b - nrm, col, 3.0)
		var t: float = 0.0
		var flip: bool = false
		while t < len_ - 1.0:
			var t2: float = minf(t + step, len_)
			var p1: Vector2 = a + u * t
			var p2: Vector2 = a + u * t2
			ci.draw_line(p1 + (nrm if flip else -nrm), p2 + (-nrm if flip else nrm), col, 1.5)
			ci.draw_line(p2 + nrm, p2 - nrm, col, 1.5)
			flip = not flip
			t = t2


	## Rack de tuberías a una altura, con postes y codos.
	static func pipe_rack(ci: CanvasItem, x0: float, x1: float, y: float, base: float, col: Color, pipes: int = 3) -> void:
		for k in pipes:
			var yy: float = y + k * 14.0
			ci.draw_line(Vector2(x0, yy), Vector2(x1, yy), col.lightened(0.04 * k), 8.0 - k * 1.5)
			var fx: float = x0 + 60.0
			while fx < x1 - 20.0:
				ci.draw_rect(Rect2(fx, yy - 6.0, 6, 12), col.lightened(0.12))   # bridas
				fx += 180.0
		var px: float = x0 + 20.0
		while px < x1:
			ci.draw_line(Vector2(px, y - 6.0), Vector2(px, base), col, 4.0)
			ci.draw_line(Vector2(px - 30.0, y - 6.0), Vector2(px + 30.0, y - 6.0), col, 3.0)
			px += 260.0


	## Pasarela colgante: tablero, barandilla y tirantes al techo o a la estructura.
	static func hanging_walk(ci: CanvasItem, x0: float, x1: float, y: float, hang_to: float, col: Color) -> void:
		ci.draw_rect(Rect2(x0, y, x1 - x0, 7), col)
		ci.draw_line(Vector2(x0, y - 40.0), Vector2(x1, y - 40.0), col, 2.0)
		var x: float = x0
		while x <= x1:
			ci.draw_line(Vector2(x, y), Vector2(x, y - 40.0), col, 1.5)
			x += 50.0
		for hx in [x0 + 30.0, (x0 + x1) * 0.5, x1 - 30.0]:
			ci.draw_line(Vector2(hx, y - 40.0), Vector2(hx, hang_to), Color(col.r, col.g, col.b, col.a * 0.7), 1.5)


	## Resplandor de una cuba de ácido (círculos concéntricos translúcidos).
	static func acid_glow(ci: CanvasItem, c: Vector2, rx: float, ry: float, a: float) -> void:
		for k in 4:
			var f: float = 1.0 - k * 0.22
			var pts := PackedVector2Array()
			for i in 24:
				var ang: float = TAU * i / 24.0
				pts.append(c + Vector2(cos(ang) * rx * f, sin(ang) * ry * f))
			ci.draw_colored_polygon(pts, Color(ACID.r, ACID.g, ACID.b, a * (0.25 + k * 0.2)))


# =================================================================== capas

## Una capa de la planta, con parallax manual como SkylineLayer: scroll < 1 =
## más lejos. Se construye por módulos a lo largo de [span_from, span_to].
class AcePlantLayer:
	extends Node2D
	var scroll: float = 0.5
	var span_from: float = -2000.0
	var span_to: float = 6000.0
	var base_y: float = 140.0
	var seed_: int = 7
	var col: Color = Color("#0e1319")
	var detail: float = 1.0          # 1 cerca (más piezas y luces), 0.5 lejos
	var sign_at: float = INF         # x (de la capa) del gran cartel, INF = sin cartel
	var fx: PlantFX

	func _ready() -> void:
		z_index = -9 if scroll < 0.45 else -8
		fx = PlantFX.new()
		fx.detail = detail
		fx.z_index = 1
		_build()
		add_child(fx)
		# fondo lejano y emisivo: las luces 2D del primer plano no lo iluminan
		# (además, cada luz sobre un CanvasItem tan grande multiplica el coste)
		light_mask = 0
		for c in get_children():
			(c as CanvasItem).light_mask = 0
			for cc in c.get_children():
				if cc is CanvasItem:
					(cc as CanvasItem).light_mask = 0

	## Encuadra la capa para que cubra el recorrido de la cámara [x0, x1] del mundo.
	func fit(x0: float, x1: float) -> void:
		span_from = x0 * scroll - 1800.0
		span_to = x1 * scroll + 2200.0

	func update_scroll(cam_center: Vector2) -> void:
		position = Vector2(cam_center.x * (1.0 - scroll), cam_center.y * (1.0 - scroll) * 0.6)

	func _build() -> void:
		var rr := RandomNumberGenerator.new()
		rr.seed = seed_
		var x: float = span_from
		var kinds := ["tanks", "chimneys", "sphere", "process", "truss", "tanks", "chimneys", "process"]
		var last_top := Vector2(x, base_y - 300.0)
		while x < span_to:
			var m := AceModule.new()
			m.kind = String(kinds[rr.randi() % kinds.size()])
			if sign_at != INF and x <= sign_at and x + 900.0 > sign_at:
				m.kind = "sign"
			m.x0 = x
			m.base = base_y
			m.col = col
			m.detail = detail
			m.seed_ = rr.randi()
			m.fx = fx
			add_child(m)
			m.build()
			# rack de tuberías y pasarela colgante hacia el módulo anterior
			if x > span_from:
				var link := LinkArt.new()
				link.a = last_top
				link.b = Vector2(x + 40.0, base_y - rr.randf_range(240.0, 520.0))
				link.base = base_y
				link.col = col
				link.walk = rr.randf() < 0.5 * detail + 0.2
				add_child(link)
			last_top = Vector2(x + m.width - 40.0, base_y - rr.randf_range(260.0, 560.0))
			x += m.width + rr.randf_range(30.0, 160.0)


## Un módulo de la planta (un CanvasItem estático por módulo).
class AceModule:
	extends Node2D
	var kind: String = "tanks"
	var x0: float = 0.0
	var base: float = 140.0
	var col: Color = Color("#0e1319")
	var detail: float = 1.0
	var seed_: int = 1
	var width: float = 400.0
	var fx: PlantFX
	var _cmds: Array = []   # [tipo, args...] ya resueltos al construir

	func build() -> void:
		var rr := RandomNumberGenerator.new()
		rr.seed = seed_
		match kind:
			"tanks":
				var n: int = rr.randi_range(2, 3)
				var x: float = x0
				for i in n:
					var w: float = rr.randf_range(170.0, 280.0)
					var h: float = rr.randf_range(360.0, 640.0)
					_cmds.append(["cyl", Rect2(x, base - h, w, h)])
					if rr.randf() < 0.6:
						_cmds.append(["spiral", Rect2(x, base - h, w, h)])
					if rr.randf() < 0.5 * detail + 0.2:
						fx.lamps.append(Vector2(x + w * 0.5, base - h - w * 0.18 - 4.0))
					x += w + rr.randf_range(20.0, 60.0)
				width = x - x0
				_cmds.append(["glow", Vector2(x0 + width * 0.5, base - 20.0), width * 0.6, 90.0, 0.08 * detail + 0.03])
			"chimneys":
				var n: int = rr.randi_range(1, 3)
				var x: float = x0 + 60.0
				# casa de calderas al pie
				var bw: float = 120.0 + n * 150.0
				_cmds.append(["block", Rect2(x0, base - 260.0, bw, 260.0)])
				for i in n:
					var h: float = rr.randf_range(900.0, 1350.0)
					var top: Vector2 = Vector2(x + i * 150.0, base - h - 8.0)
					_cmds.append(["chimney", x + i * 150.0, h, rr.randf_range(80.0, 110.0), rr.randf_range(48.0, 64.0)])
					fx.stacks.append(top)
				width = bw
			"sphere":
				var r: float = rr.randf_range(110.0, 170.0)
				var c := Vector2(x0 + r + 20.0, base - r - rr.randf_range(140.0, 220.0))
				_cmds.append(["sphere", c, r])
				width = r * 2.0 + 40.0
				fx.lamps.append(c + Vector2(0, -r - 6.0))
			"process":
				var w: float = rr.randf_range(380.0, 620.0)
				var h: float = rr.randf_range(300.0, 520.0)
				_cmds.append(["process", Rect2(x0, base - h, w, h), rr.randi()])
				width = w
			"truss":
				var h: float = rr.randf_range(700.0, 1050.0)
				_cmds.append(["tower", Vector2(x0 + 80.0, base), h])
				width = 200.0
				fx.lamps.append(Vector2(x0 + 80.0, base - h - 10.0))
			"sign":
				# edificio de administración con el gran cartel en lo alto
				var w: float = 900.0
				_cmds.append(["block", Rect2(x0, base - 420.0, w, 420.0)])
				var s := AceSign.new()
				s.position = Vector2(x0 + w * 0.5, base - 420.0)
				s.scale_k = 0.9
				s.hacked = true   # la planta sigue en manos de Enygma
				add_child(s)
				width = w
		queue_redraw()

	func _draw() -> void:
		var rim := Color(ACID.r, ACID.g, ACID.b, 1.0)
		for c in _cmds:
			match String(c[0]):
				"cyl":
					D.cylinder(self, c[1], col, rim)
				"spiral":
					D.spiral(self, c[1], col.lightened(0.12))
				"glow":
					D.acid_glow(self, c[1], c[2], c[3], c[4])
				"block":
					var r: Rect2 = c[1]
					draw_rect(r, col)
					draw_line(r.position, Vector2(r.end.x, r.position.y), col.lightened(0.12), 3.0)
					var rr := RandomNumberGenerator.new()
					rr.seed = int(r.position.x)
					for k in int(r.size.x / 70.0):
						if rr.randf() < 0.35:
							draw_rect(Rect2(r.position.x + 20 + k * 70, r.position.y + 40 + rr.randf_range(0, r.size.y - 100), 30, 14), Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.22))
				"chimney":
					D.chimney(self, c[1], base, c[2], c[3], c[4], col)
				"sphere":
					var cc: Vector2 = c[1]
					var r: float = c[2]
					for lx in [-0.7, -0.25, 0.25, 0.7]:
						draw_line(cc + Vector2(r * lx, r * 0.6), Vector2(cc.x + r * lx * 1.1, base), col, 6.0)
					draw_line(cc + Vector2(-r * 0.7, r * 0.9), Vector2(cc.x + r * 0.25, base - 10.0), col, 2.0)
					draw_line(cc + Vector2(r * 0.7, r * 0.9), Vector2(cc.x - r * 0.25, base - 10.0), col, 2.0)
					draw_circle(cc, r, col)
					draw_arc(cc, r - 3.0, -0.9, 0.5, 16, Color(rim.r, rim.g, rim.b, 0.3), 3.0)
					draw_line(cc + Vector2(-r, 0), cc + Vector2(r, 0), col.darkened(0.3), 2.0)
				"process":
					var r: Rect2 = c[1]
					var rr := RandomNumberGenerator.new()
					rr.seed = int(c[2])
					draw_rect(r, col)
					# cubierta escalonada y respiraderos
					draw_rect(Rect2(r.position.x + r.size.x * 0.15, r.position.y - 90.0, r.size.x * 0.5, 90.0), col)
					for k in 3:
						draw_rect(Rect2(r.position.x + 40.0 + k * 110.0, r.position.y - 130.0 - k * 10.0, 26, 50), col.lightened(0.05))
					# tuberías por la fachada
					for k in 3:
						var py: float = r.position.y + 60.0 + k * 34.0
						draw_line(Vector2(r.position.x - 20.0, py), Vector2(r.end.x + 20.0, py), col.lightened(0.1), 6.0)
					for k in int(r.size.x / 90.0):
						if rr.randf() < 0.4:
							draw_rect(Rect2(r.position.x + 30 + k * 90, r.position.y + 170 + rr.randf_range(0, r.size.y - 220), 40, 16), Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.2))
					D.acid_glow(self, Vector2(r.position.x + r.size.x * 0.5, base - 10.0), r.size.x * 0.4, 60.0, 0.06)
				"tower":
					var b: Vector2 = c[1]
					var h: float = c[2]
					D.truss(self, b, b + Vector2(0, -h), 60.0, col.lightened(0.06))
					draw_rect(Rect2(b.x - 50.0, b.y - h - 30.0, 100, 30), col)
					D.hanging_walk(self, b.x - 40.0, b.x + 140.0, b.y - h * 0.55, b.y - h * 0.8, col.lightened(0.08))


## Rack de tuberías y, a veces, pasarela colgante entre dos módulos.
class LinkArt:
	extends Node2D
	var a: Vector2
	var b: Vector2
	var base: float = 140.0
	var col: Color
	var walk: bool = false

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		var y: float = maxf(a.y, b.y) + 40.0
		D.pipe_rack(self, a.x - 20.0, b.x + 20.0, y, base, col.lightened(0.03), 2)
		if walk:
			var wy: float = minf(a.y, b.y) - 20.0
			D.hanging_walk(self, a.x - 30.0, b.x + 30.0, wy, wy - 160.0, col.lightened(0.08))


## Lo animado de una capa: vapor iluminado desde abajo sobre las chimeneas,
## balizas rojas de aviación y focos de sodio.
class PlantFX:
	extends Node2D
	var stacks: Array = []
	var lamps: Array = []
	var detail: float = 1.0
	var _t: float = 0.0
	var _low: bool = false
	var _acc: float = 0.0

	func _ready() -> void:
		_low = GameState.low_gfx()

	func _process(delta: float) -> void:
		_t += delta
		_acc += delta
		if not _low or _acc >= 0.1:
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		var puffs: int = 3 if _low else int(4 + 2 * detail)
		var view: Rect2 = D.view_rect(self, 500.0)
		for i in stacks.size():
			var top: Vector2 = stacks[i]
			if top.x < view.position.x or top.x > view.end.x:
				continue
			D.steam(self, top, _t, puffs, i * 0.37)
		for l in lamps:
			var lp: Vector2 = l
			if not view.has_point(lp):
				continue
			draw_rect(Rect2(lp - Vector2(3, 3), Vector2(6, 6)), Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.9))
			if not _low:
				D.puff(self, lp, 34.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.25))


## El cartel de ACE CHEMICALS: letras de neón sobre una celosía, con focos de
## sodio que lo iluminan desde abajo. Origen: centro de su base.
class AceSign:
	extends Node2D
	var scale_k: float = 1.0
	var hacked: bool = false     # una «?» verde de Enygma junto al rótulo
	var _t: float = 0.0
	var _acc: float = 0.0
	var _low: bool = false
	const TEXT := "ACE CHEMICALS"

	func _ready() -> void:
		_low = GameState.low_gfx()
		light_mask = 0

	func _process(delta: float) -> void:
		_t += delta
		_acc += delta
		if not _low or _acc >= 0.1:
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		var tf: Font = UIKit.title_font()
		var fs: int = int(118 * scale_k)
		var tw: float = tf.get_string_size(TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var w: float = tw + 120.0 * scale_k
		var h: float = 210.0 * scale_k
		var dark := Color("#12161c")
		# celosía portante
		for k in 5:
			var x: float = -w * 0.5 + 40.0 + k * (w - 80.0) / 4.0
			draw_line(Vector2(x, 0), Vector2(x, -h - 40.0), dark, 6.0)
		D.truss(self, Vector2(-w * 0.5, -h * 0.35), Vector2(w * 0.5, -h * 0.35), 30.0, dark, 60.0)
		D.truss(self, Vector2(-w * 0.5, -h - 20.0), Vector2(w * 0.5, -h - 20.0), 24.0, dark, 60.0)
		# focos de sodio que barren la fachada del rótulo desde abajo
		for k in 4:
			var lx: float = -w * 0.5 + 100.0 + k * (w - 200.0) / 3.0
			var cone := PackedVector2Array([Vector2(lx - 8, -10), Vector2(lx + 8, -10), Vector2(lx + 90, -h - 30), Vector2(lx - 90, -h - 30)])
			draw_colored_polygon(cone, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.06))
			draw_rect(Rect2(lx - 10, -14, 20, 10), Color("#2a2e34"))
		# letras: halo y tubo de neón (con un parpadeo de mala conexión)
		var flick: bool = int(_t * 9.0) % 17 != 0
		var dead_letter: int = 5 if int(_t * 0.7) % 5 == 0 else -1
		var x0: float = -tw * 0.5
		var base_y: float = -h * 0.55
		var x: float = x0
		for i in TEXT.length():
			var ch: String = TEXT[i]
			var cw: float = tf.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var on: bool = flick and i != dead_letter
			var a: float = 0.95 if on else 0.2
			if not _low:
				draw_string(tf, Vector2(x - 3, base_y + 3), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(NEON.r, NEON.g, NEON.b, 0.18 * a))
			draw_string(tf, Vector2(x, base_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(NEON.r, NEON.g, NEON.b, a))
			x += cw
		# reflejo del neón en la cubierta
		draw_rect(Rect2(-w * 0.5, -6, w, 6), Color(NEON.r, NEON.g, NEON.b, 0.25))
		if hacked:
			draw_string(tf, Vector2(tw * 0.5 + 20.0, base_y + 10.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 1.2), Color(GREEN.r, GREEN.g, GREEN.b, 0.55 + 0.3 * sin(_t * 3.0)))


## La Batseñal proyectada sobre las nubes: casi fija en el cielo (scroll muy
## bajo) y siempre a la misma altura de pantalla.
class BatSignalSky:
	extends Node2D
	var scroll: float = 0.03
	var offset := Vector2(-420.0, -400.0)   # lejos de la luna (sky.gdshader la pone a la derecha)
	var _t: float = 0.0

	func _ready() -> void:
		light_mask = 0
		z_index = -10   # delante del skyline lejano (mismo z, añadida después), detrás de la planta
		queue_redraw()

	func update_scroll(cam_center: Vector2) -> void:
		position = Vector2(cam_center.x * (1.0 - scroll), cam_center.y) + offset

	func _draw() -> void:
		# haz desde la ciudad (abajo a la izquierda)
		draw_colored_polygon(PackedVector2Array([Vector2(-640, 900), Vector2(-600, 900), Vector2(90, 60), Vector2(-90, -60)]), Color(0.9, 0.92, 1.0, 0.07))
		# óvalo luminoso sobre las nubes
		for k in 4:
			var f: float = 1.0 - k * 0.12
			var pts := PackedVector2Array()
			for i in 32:
				var a: float = TAU * i / 32.0
				pts.append(Vector2(cos(a) * 190.0 * f, sin(a) * 105.0 * f))
			draw_colored_polygon(pts, Color(1.0, 1.0, 0.86, 0.1 + k * 0.07))
		# murciélago recortado
		var bat: PackedVector2Array = Batarang.shape(6.5)
		draw_colored_polygon(bat, Color(0.03, 0.035, 0.05, 0.85))
