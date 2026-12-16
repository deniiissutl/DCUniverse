class_name Construcciones
extends RefCounted
## Sistema de CONSTRUCCIONES funcionales y estructurales (Prioridad 1).
## Componentes reutilizables que piden una construcción concreta para resolver
## un problema físico, no para pegar:
##   Brecha      · PLATAFORMA sobre un abismo → los atrapados cruzan.
##   Contencion  · ESCUDO mantenido junto a algo inestable → se estabiliza.
##   Ancla       · GANCHO sobre algo que deriva hacia un peligro → queda sujeto.
## (Sostener estructuras ya existe en ChapterBase: `add_strut`.)
## Cada componente avisa con Callables (`on_*`), así no depende del capítulo.

const VERDE := Color(0.5, 1.0, 0.7)


## Abismo con `n` atrapados en la orilla lejana. Mientras haya una plataforma
## de Hal sobre el hueco, cruzan de uno en uno hasta la orilla de Hal.
static func brecha(level: Node, x0: float, x1: float, n: int, every: float = 1.3) -> Brecha:
	var b := Brecha.new()
	b.level = level
	b.gap = Vector2(x0, x1)
	b.every = every
	level.pits.append(b.gap)
	for i in n:
		var c: Node2D = level.add_civ(x1 + 260.0 + i * 110.0, 90.0 + (i % 3) * 55.0, false, true)
		c.set("state", "trapped")
		b.people.append(c)
	level.world.add_child(b)
	level._decor.append(b)  # clear_stage lo libera al cambiar de fase
	return b


static func contencion(level: Node, x: float, z: float, need: float = 4.5, fuse: float = 14.0) -> Contencion:
	var c := Contencion.new()
	c.level = level
	c.wx = x
	c.wz = z
	c.need = need
	c.fuse_max = fuse
	c.fuse = fuse
	level.world.add_child(c)
	level._decor.append(c)  # clear_stage lo libera al cambiar de fase
	return c


## Objeto a la deriva hacia `hazard_x` (dirección según el lado). Golpearlo lo
## empuja hacia el peligro; el GANCHO lo ancla y vuela a `bank`.
static func ancla(level: Node, x: float, z: float, a: float, hazard_x: float, speed: float = 40.0) -> Ancla:
	var s := Ancla.new()
	s.level = level
	s.wx = x
	s.wz = z
	s.alt = a
	s.hazard_x = hazard_x
	s.speed = speed
	level.world.add_child(s)
	level._decor.append(s)  # clear_stage lo libera al cambiar de fase
	level.targets.append(s)
	return s


class Brecha extends Node:
	var level: Node
	var gap := Vector2.ZERO
	var every: float = 1.3
	var people: Array = []
	var crossed: int = 0
	var on_cross: Callable = Callable()   # (civ)
	var on_done: Callable = Callable()
	var _t: float = 0.0
	var _done: bool = false

	func total() -> int:
		return people.size()

	## Hay una plataforma de luz sobre el hueco.
	func bridged() -> bool:
		for p in level.platforms:
			if is_instance_valid(p) and float(p.get("wx")) > gap.x - 70.0 and float(p.get("wx")) < gap.y + 70.0:
				return true
		return false

	func _process(delta: float) -> void:
		if _done or level.cine.active:
			return
		_t = maxf(0.0, _t - delta)
		if _t > 0.0 or not bridged():
			return
		for c in people:
			if is_instance_valid(c) and c.get("state") == "trapped":
				_cross(c)
				_t = every
				break

	func _cross(c: Node2D) -> void:
		c.set("state", "safe")
		c.set("moving", true)
		c.set("wz", clampf(level.hal.wz, 30.0, 230.0))
		# la lambda solo captura el civil y el nivel: la brecha puede liberarse
		# (cambio de sección) mientras el civil aún camina
		var lv: Node = level
		var tw := c.create_tween()
		tw.tween_property(c, "wx", gap.x - 260.0 - crossed * 70.0, 2.0)
		tw.tween_callback(func() -> void:
			c.set("moving", false)
			lv.burst("ring", c.get("wx"), c.get("wz"), 40.0, Color(0.5, 1.0, 0.7), 0.8))
		crossed += 1
		level.saved += 1
		level.add_score("objectives", 200)
		if on_cross.is_valid():
			on_cross.call(c)
		if crossed >= people.size():
			_done = true
			if on_done.is_valid():
				on_done.call()


## Núcleo inestable: golpearlo no sirve; hay que mantener el ESCUDO a su lado
## (`k` sube hasta 1). Si la mecha llega a 0, estalla (`on_blast`) y se reinicia.
class Contencion extends Actor:
	var need: float = 4.5
	var fuse_max: float = 14.0
	var fuse: float = 14.0
	var k: float = 0.0
	var done: bool = false
	var on_blast: Callable = Callable()   # (self)
	var on_done: Callable = Callable()
	var _t: float = 0.0

	func _ready() -> void:
		shadow_r = 70.0
		sync_pos()

	## Hal está lo bastante cerca para envolverlo.
	func covering() -> bool:
		var h: Actor = level.hal
		return absf(h.wx - wx) < 260.0 and absf(h.wz - wz) < 140.0 and h.alt < 260.0 and bool(h.get("shielding"))

	func _process(delta: float) -> void:
		_t += delta
		if not done and not level.cine.active:
			if covering():
				k = minf(1.0, k + delta / need)
				fuse = minf(fuse_max, fuse + delta * 0.5)
			else:
				k = maxf(0.0, k - delta * 0.12)
				fuse -= delta * (1.15 if Game.diff() >= 3 else 1.0)
			if k >= 1.0:
				done = true
				level.burst("ring", wx, wz, 150.0, Color(0.6, 1.0, 0.75), 2.0)
				Sfx.play("construct", -2.0, 0.0, 0.6)
				if on_done.is_valid():
					on_done.call()
			elif fuse <= 0.0:
				level.strike_at(wx, wz, 0.0, 380.0, 18.0, Color(1.0, 0.6, 0.3))
				level.shake(20.0)
				if on_blast.is_valid():
					on_blast.call(self)
				fuse = fuse_max
				k = 0.0
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		super()
		var danger: float = 0.0 if done else 1.0 - clampf(fuse / fuse_max, 0.0, 1.0)
		var beat: float = 0.5 + 0.5 * sin(_t * (3.0 + danger * 14.0))
		var y: float = -150.0
		draw_rect(Rect2(-60, -40, 120, 40), Color(0.12, 0.13, 0.15))
		draw_line(Vector2(-60, -40), Vector2(60, -40), Color(0.5, 0.6, 0.7, 0.5), 3.0)
		draw_line(Vector2(-30, -40), Vector2(-18, y + 40), Color(0.2, 0.22, 0.25), 10.0)
		draw_line(Vector2(30, -40), Vector2(18, y + 40), Color(0.2, 0.22, 0.25), 10.0)
		var hot := Color(1.0, 0.55, 0.2).lerp(Color(1.0, 0.25, 0.15), danger)
		var col: Color = VERDE if done else hot.lerp(VERDE, k)
		var r: float = 40.0 if done else 46.0 + beat * 10.0 * (1.0 - k)
		draw_circle(Vector2(0, y), r + 26.0, Color(col, 0.12 + 0.1 * beat))
		draw_circle(Vector2(0, y), r, Color(col, 0.85))
		draw_circle(Vector2(0, y), r * 0.45, Color(1, 1, 0.9, 0.9))
		if danger > 0.4:
			for i in 5:
				var a: float = i * TAU / 5.0 + _t * 0.6
				var d := Vector2(cos(a), sin(a))
				draw_line(Vector2(0, y) + d * r, Vector2(0, y) + d * (r + 30.0 * danger * beat), Color(hot, 0.8), 3.0)
		if k > 0.01 or done:
			draw_circle(Vector2(0, y), 150.0, Color(0.4, 1.0, 0.6, 0.08 + 0.12 * k))
			draw_arc(Vector2(0, y), 150.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 if done else k), 48, Color(0.7, 1.0, 0.8, 0.85), 6.0, true)
		if not done:
			draw_arc(Vector2(0, y - 110.0), 20.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - danger), 28, hot, 5.0, true)


## Resto a la deriva hacia un peligro (`hazard_x`). Los golpes lo empujan más
## (`on_push`); el GANCHO (`pulled`) lo ancla (`on_anchor`); si alcanza el
## peligro se pierde (`on_lost`, y se libera solo).
class Ancla extends Actor:
	var hazard_x: float = 2400.0
	var speed: float = 40.0
	var anchored: bool = false
	var lost: bool = false
	var flash: float = 0.0
	var on_push: Callable = Callable()     # (self)
	var on_anchor: Callable = Callable()   # (self)
	var on_lost: Callable = Callable()     # (self)
	var _t: float = 0.0
	var _spin: float = 0.0
	var _seed: float = 0.0
	# cable de luz al anclarse: punto de amarre en el suelo, longitud y balanceo
	var _moor_x: float = 0.0
	var _cable: float = 0.0
	var _sway: float = 0.0
	var _sway_v: float = 0.0
	var _last_x: float = 0.0
	var _tug: float = 0.0

	func _ready() -> void:
		shadow_r = 36.0
		_seed = randf() * 10.0
		sync_pos()

	func _dir() -> float:
		return 1.0 if hazard_x > wx else -1.0

	func is_target() -> bool:
		return not anchored and not lost

	func box() -> Array:
		return [wx - 66.0, wx + 66.0, wz, 60.0, alt - 60.0, alt + 60.0]

	func take_hit(_info: Dictionary) -> bool:
		if not is_target():
			return false
		flash = 1.0
		wx += _dir() * 120.0
		level.burst("spark", wx, wz, alt, Color(0.6, 0.9, 1.0), 0.6)
		if on_push.is_valid():
			on_push.call(self)
		return true

	func pulled(_by: Actor) -> void:
		if not is_target():
			return
		anchored = true
		flash = 1.0
		# amarre por defecto: justo debajo (moor() lo cambia a la orilla)
		_moor_x = wx
		_last_x = wx
		_cable = alt * 1.05
		_tug = 1.0
		level.targets.erase(self)
		level.add_score("constructs", 150)
		if on_anchor.is_valid():
			on_anchor.call(self)

	## Vuela a la orilla y queda sujeto allí.
	func moor(x: float, a: float) -> void:
		_moor_x = x
		_last_x = wx
		# el cable nace largo (de donde se enganchó a la orilla) y se recoge
		_cable = Vector2(x - wx, alt).length() * 1.1
		_tug = 1.0
		var tw := create_tween()
		tw.tween_property(self, "wx", x, 0.9).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(self, "alt", a, 0.9)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 3.0)
		if is_target() and not level.cine.active:
			var dist: float = absf(hazard_x - wx)
			var pull: float = 1.0 + clampf((700.0 - dist) / 700.0, 0.0, 1.2)
			wx += _dir() * speed * pull * delta
			alt += sin(_t * 1.4 + _seed) * 14.0 * delta
			_spin += delta * 0.8 * pull
			if dist < 70.0:
				lost = true
				level.targets.erase(self)
				level.burst("ring", wx, wz, alt, Color(0.6, 0.9, 1.0), 1.0)
				if on_lost.is_valid():
					on_lost.call(self)
				queue_free()
				return
		else:
			_spin += delta * 0.15
		if anchored:
			_cable_step(delta)
		sync_pos()
		queue_redraw()

	## Cable como muelle amortiguado: el arrastre lateral lo comba hacia
	## atrás, el tirón inicial lo hace vibrar y luego oscila suave con la deriva.
	func _cable_step(delta: float) -> void:
		var vxs: float = (wx - _last_x) / maxf(delta, 0.001)
		_last_x = wx
		_cable = lerpf(_cable, Vector2(_moor_x - wx, alt).length() * 1.04, clampf(delta * 2.5, 0.0, 1.0))
		_tug = maxf(0.0, _tug - delta * 1.2)
		var want: float = clampf(-vxs * 0.09, -90.0, 90.0) + sin(_t * 1.3 + _seed) * 10.0
		_sway_v += ((want - _sway) * 40.0 - _sway_v * 6.0) * delta
		_sway += _sway_v * delta

	func _draw_cable() -> void:
		var s: float = maxf(depth_scale(), 0.01)
		var a := Vector2.ZERO
		var b := Vector2((_moor_x - wx) / s, alt / s)
		var span: float = a.distance_to(b)
		var slack: float = maxf(0.0, _cable / s - span)
		var mid: Vector2 = (a + b) * 0.5
		var n: Vector2 = (b - a).orthogonal().normalized() if span > 1.0 else Vector2.RIGHT
		var vib: float = sin(_t * 38.0) * 14.0 * _tug
		var ctrl: Vector2 = mid + Vector2(_sway / s, slack * 0.9) + n * vib
		# la comba no baja del suelo: el punto más bajo de la curva queda a ras de la estaca
		ctrl.y = minf(ctrl.y, b.y)
		var pts := PackedVector2Array()
		for i in 13:
			var u: float = i / 12.0
			pts.append(a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u))
		var low: bool = Game.perf() >= 2
		if not low:
			draw_polyline(pts, Color(0.3, 1.0, 0.5, 0.18), 12.0, true)
		draw_polyline(pts, Color(0.55, 1.0, 0.72, 0.85), 4.0, true)
		draw_polyline(pts, Color(0.9, 1.0, 0.93, 0.7), 1.5, true)
		if not low:
			var u2: float = fposmod(_t * 0.8 + _seed, 1.0)
			var fi: float = u2 * 12.0
			draw_circle(pts[int(fi)].lerp(pts[mini(int(fi) + 1, 12)], fi - floorf(fi)), 4.0, Color(0.9, 1.0, 0.93, 0.8))
		# estaca de amarre en el suelo
		draw_set_transform(b, 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 20, Color(0.5, 1.0, 0.7, 0.7), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_line(b, b + Vector2(0, -26), Color(0.55, 1.0, 0.72, 0.9), 6.0, true)
		draw_circle(b + Vector2(0, -28), 6.0, Color(0.85, 1.0, 0.9))

	func _draw() -> void:
		super()
		if anchored and _cable > 0.0:
			_draw_cable()
		var pts := PackedVector2Array()
		for i in 6:
			var a: float = _spin + i * TAU / 6.0
			var r: float = 66.0 if i % 2 == 0 else 46.0
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.85))
		draw_circle(Vector2.ZERO, 90.0, Color(0.5, 1.0, 0.7, 0.08) if anchored else Color(0.6, 0.85, 1.0, 0.06))
		draw_colored_polygon(pts, Color(0.32, 0.36, 0.42).lerp(Color(1, 1, 1), flash * 0.5))
		var outl: PackedVector2Array = pts.duplicate()
		outl.append(pts[0])
		draw_polyline(outl, Color(0.5, 1.0, 0.7, 0.8) if anchored else Color(0.75, 0.85, 1.0, 0.7), 3.0, true)
		draw_circle(Vector2.ZERO, 8.0, Color(0.6, 0.9, 1.0, 0.6))
