class_name Vuelo
extends RefCounted
## Sistema de VUELO: circuitos con maniobras (Prioridad 1).
## Un circuito es una serie de puertas en el espacio 2.5D que se cruzan en
## orden y contra reloj. Cada puerta pide una maniobra:
##   "aro"   · atravesarlo en pantalla (cuerpo de Hal contra el aro), a cualquier profundidad.
##   "bajo"  · pasar por DEBAJO de una barrera (alt < altura de la puerta).
##   "alto"  · pasar por ENCIMA de un muro (alt > altura de la puerta).
## Cruzar una puerta sin la maniobra correcta cuenta como fallo de esa puerta
## (hay que volver a pasarla). Si se acaba el tiempo, el circuito se reinicia.

const VERDE := Color(0.5, 1.0, 0.7)
const CUERPO := 90.0          # centro del cuerpo de Hal sobre sus pies
# cuánto puede quedar el centro del cuerpo por debajo / por encima del centro del aro
const ARO_DEBAJO := 150.0     # radio del aro (110) más lo que asoma el cuerpo
const ARO_ENCIMA := 200.0     # los pies llegan hasta el borde de arriba


## `gates`: [[x, z, alt, tipo], ...]. `limit` = segundos (0 = sin límite).
static func circuito(level: Node, gates: Array, limit: float = 0.0) -> Circuito:
	var c := Circuito.new()
	c.level = level
	c.limit = limit
	level.world.add_child(c)
	level._decor.append(c)  # clear_stage lo libera al cambiar de fase
	for g in gates:
		var p := Puerta.new()
		p.level = level
		p.wx = float(g[0])
		p.wz = float(g[1])
		p.alt = float(g[2])
		p.kind = String(g[3]) if g.size() > 3 else "aro"
		level.world.add_child(p)
		level._decor.append(p)  # clear_stage lo libera al cambiar de fase
		c.gates.append(p)
	c.reset()
	return c


class Circuito extends Node:
	var level: Node
	var gates: Array = []
	var limit: float = 0.0
	var left: float = 0.0
	var idx: int = 0
	var running: bool = false
	var done: bool = false
	var fails: int = 0
	var on_gate: Callable = Callable()   # (i)
	var on_miss: Callable = Callable()   # (puerta)
	var on_fail: Callable = Callable()   # tiempo agotado
	var on_done: Callable = Callable()
	var _px: float = 0.0

	func reset() -> void:
		idx = 0
		running = false
		left = limit
		for i in gates.size():
			gates[i].state = "next" if i == 0 else "wait"
		if level != null and level.hal != null:
			_px = level.hal.wx

	func _process(delta: float) -> void:
		if done or level.cine.active or gates.is_empty():
			return
		var h: Actor = level.hal
		if running and limit > 0.0:
			left -= delta
			if left <= 0.0:
				fails += 1
				reset()
				if on_fail.is_valid():
					on_fail.call()
				return
		var g: Puerta = gates[idx]
		# cruce del plano de la puerta (en cualquier sentido). En el aro no se mira la
		# profundidad: manda lo que se ve en pantalla (ver Puerta.accepts)
		var aro: bool = g.kind == "aro"
		if signf(_px - g.wx) != signf(h.wx - g.wx) and (aro or absf(h.wz - g.wz) < 110.0):
			if g.accepts(h):
				g.state = "done"
				g.flash = 1.0
				level.burst("ring", g.wx, g.wz, g.alt, VERDE, 1.2)
				Sfx.play("ui_ok", -8.0)
				level.add_score("flight", 120)
				running = true
				if on_gate.is_valid():
					on_gate.call(idx)
				idx += 1
				if idx >= gates.size():
					done = true
					if on_done.is_valid():
						on_done.call()
				else:
					gates[idx].state = "next"
			elif absf(g.desvio(h) if aro else h.alt - g.alt) < 420.0:
				g.flash = 1.0
				g.state = "miss"
				Sfx.play("hurt", -10.0, 0.1, 1.3)
				if on_miss.is_valid():
					on_miss.call(g)
		_px = h.wx

	## Fracción de tiempo restante (para el HUD).
	func time_k() -> float:
		return 1.0 if limit <= 0.0 else clampf(left / limit, 0.0, 1.0)


## Puerta del circuito. `state`: wait · next · miss · done.
class Puerta extends Actor:
	var kind: String = "aro"
	var state: String = "wait"
	var flash: float = 0.0
	var _t: float = 0.0

	func accepts(h: Actor) -> bool:
		match kind:
			"bajo":
				return h.alt < alt
			"alto":
				return h.alt > alt
		var d: float = desvio(h)
		return d > -ARO_DEBAJO and d < ARO_ENCIMA

	## Cuánto queda en pantalla el cuerpo de Hal por encima del centro de la puerta.
	func desvio(h: Actor) -> float:
		return Actor.screen_y(wz, alt) - Actor.screen_y(h.wz, h.alt + CUERPO)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 2.0)
		if state == "miss" and flash <= 0.0:
			state = "next"
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var c: Color
		match state:
			"next":
				c = Color(0.6, 1.0, 0.75, 0.9)
			"done":
				c = Color(0.5, 1.0, 0.7, 0.25)
			"miss":
				c = Color(1.0, 0.45, 0.3, 0.9)
			_:
				c = Color(0.5, 0.8, 0.7, 0.35)
		var pulse: float = 0.5 + 0.5 * sin(_t * 4.0)
		var w: float = 3.0 + flash * 5.0 + (2.0 * pulse if state == "next" else 0.0)
		match kind:
			"aro":
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.38, 1.0))
				draw_arc(Vector2.ZERO, 110.0, 0.0, TAU, 40, c, w * 2.2, true)
				draw_arc(Vector2.ZERO, 92.0, 0.0, TAU, 40, Color(c, c.a * 0.3), 3.0, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"bajo":
				# barrera de energía desde la altura de la puerta hacia arriba
				draw_rect(Rect2(-14, -520, 28, 520), Color(c, c.a * 0.25))
				for i in 6:
					var y: float = -i * 90.0
					draw_line(Vector2(-40, y), Vector2(40, y - 40), Color(c, c.a * 0.6), 3.0)
				draw_line(Vector2(-60, 0), Vector2(60, 0), c, w, true)
				_arrow(Vector2(0, 60), 1.0, c)
			"alto":
				# muro desde el suelo hasta la altura de la puerta
				var floor_y: float = alt / maxf(depth_scale(), 0.01)
				draw_rect(Rect2(-18, 0, 36, floor_y), Color(c, c.a * 0.3))
				for i in int(floor_y / 90.0):
					draw_line(Vector2(-18, i * 90.0), Vector2(18, i * 90.0 + 40.0), Color(c, c.a * 0.6), 3.0)
				draw_line(Vector2(-60, 0), Vector2(60, 0), c, w, true)
				_arrow(Vector2(0, -60), -1.0, c)

	func _arrow(at: Vector2, dir: float, c: Color) -> void:
		var d: float = dir * 18.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(-16, -d), at + Vector2(16, -d), at + Vector2(0, d)]), Color(c, c.a * 0.8))
