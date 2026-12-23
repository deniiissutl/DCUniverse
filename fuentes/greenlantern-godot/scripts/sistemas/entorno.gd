class_name Entorno
extends RefCounted
## Sistema de INTERACCIÓN con el entorno: puzles ambientales (Prioridad 1).
## Un `Nodo` es un elemento del escenario que solo responde a ciertas
## construcciones (su símbolo lo dice): un relé que pide CAÑÓN, una válvula que
## pide GANCHO, un emisor que hay que cubrir con ESCUDO... Un `Puzle` agrupa
## nodos y se resuelve en dos modos:
##   "todos" · todos encendidos a la vez (los nodos con `hold` se apagan solos).
##   "orden" · en el orden dado; uno fuera de turno apaga todos.

const VERDE := Color(0.5, 1.0, 0.7)
## Construcciones de Hal (índices de `Hal.construct`).
const PUNO := 0
const ESPADA := 1
const ESCUDO := 2
const CANON := 3
const GANCHO := 4      # PLATAFORMA cargada
const PROPULSOR := 5


## `nodes`: [[x, z, alt, [construcciones], hold], ...].
static func puzle(level: Node, nodes: Array, mode: String = "todos") -> Puzle:
	var pz := Puzle.new()
	pz.level = level
	pz.mode = mode
	level.world.add_child(pz)
	level._decor.append(pz)  # clear_stage lo libera al cambiar de fase
	for i in nodes.size():
		var d: Array = nodes[i]
		var n := Nodo.new()
		n.level = level
		n.wx = float(d[0])
		n.wz = float(d[1])
		n.alt = float(d[2])
		n.accepts = d[3]
		n.hold = float(d[4]) if d.size() > 4 else 0.0
		n.puzle = pz
		n.order = i
		level.world.add_child(n)
		level._decor.append(n)  # clear_stage lo libera al cambiar de fase
		level.targets.append(n)
		pz.nodes.append(n)
	return pz


class Puzle extends Node:
	var level: Node
	var mode: String = "todos"
	var nodes: Array = []
	var step: int = 0
	var done: bool = false
	var resets: int = 0
	var on_node: Callable = Callable()    # (nodo)
	var on_reset: Callable = Callable()
	var on_done: Callable = Callable()

	func lit_count() -> int:
		var n: int = 0
		for x in nodes:
			if is_instance_valid(x) and x.lit:
				n += 1
		return n

	## Lo llama el nodo al encenderse. Devuelve false si lo rechaza (orden).
	func _try(n: Nodo) -> bool:
		if done:
			return false
		if mode == "orden" and n.order != step:
			resets += 1
			step = 0
			for x in nodes:
				x.off(true)
			level.shake(6.0)
			Sfx.play("hurt", -8.0, 0.1, 0.8)
			if on_reset.is_valid():
				on_reset.call()
			return false
		if mode == "orden":
			step += 1
		if on_node.is_valid():
			on_node.call(n)
		return true

	func _process(_delta: float) -> void:
		if done or nodes.is_empty():
			return
		if lit_count() >= nodes.size():
			done = true
			for x in nodes:
				x.hold = 0.0
				level.targets.erase(x)
			level.add_score("objectives", 400)
			level.burst("ring", nodes[0].wx, nodes[0].wz, 80.0, VERDE, 1.6)
			Sfx.play("construct", -2.0, 0.0, 0.7)
			if on_done.is_valid():
				on_done.call()


class Nodo extends Actor:
	var puzle: Puzle
	var accepts: Array = [CANON]
	var hold: float = 0.0          # 0 = se queda encendido
	var order: int = 0
	var lit: bool = false
	var left: float = 0.0
	var flash: float = 0.0
	var wrong: float = 0.0
	var _t: float = 0.0
	## Centro del emisor respecto al pie: de ahí nacen las vigas y ahí muerde el gancho.
	const EMISOR := Vector2(0.0, -150.0)
	## Tras un rechazo por orden, el ESCUDO no reintenta hasta que Hal lo retire.
	var _shield_wait: bool = false

	func is_target() -> bool:
		return not lit

	func box() -> Array:
		return [wx - 50.0, wx + 50.0, wz, 50.0, alt, alt + 160.0]

	func take_hit(info: Dictionary) -> bool:
		if lit:
			return false
		var c: int = int(info.get("c", -1))
		if c == GANCHO and not bool(info.get("heavy", false)):
			c = -1
		if accepts.has(c):
			turn_on()
		else:
			wrong = 1.0
		return true

	func altura_gancho() -> float:
		return -EMISOR.y * depth_scale()

	func pulled(_by: Actor) -> void:
		if not lit and accepts.has(GANCHO):
			turn_on()

	func turn_on() -> void:
		if lit:
			return
		if puzle != null and not puzle._try(self):
			wrong = 1.0
			_shield_wait = true
			return
		lit = true
		left = hold
		flash = 1.0
		level.burst("spark", wx, wz, alt + 120.0, VERDE, 0.8)
		Sfx.play("ui_ok", -8.0, 0.0, 1.2)

	func off(silent: bool = false) -> void:
		if not lit:
			return
		lit = false
		if not silent:
			Sfx.play("whoosh", -12.0, 0.0, 0.6)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 2.0)
		wrong = maxf(0.0, wrong - delta * 2.5)
		if lit and hold > 0.0 and not level.cine.active:
			left -= delta
			if left <= 0.0:
				off()
		# ESCUDO: se enciende al cubrirlo con el escudo mantenido
		if not lit and accepts.has(ESCUDO) and not level.cine.active:
			var h: Actor = level.hal
			var covered: bool = bool(h.get("shielding")) and absf(h.wx - wx) < 180.0 and absf(h.wz - wz) < 110.0
			if not covered:
				_shield_wait = false
			elif not _shield_wait:
				turn_on()
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		super()
		var on := VERDE
		var offc := Color(0.35, 0.45, 0.5)
		var c: Color = on if lit else offc.lerp(Color(1.0, 0.45, 0.3), wrong)
		# pedestal y emisor
		draw_rect(Rect2(-34, -30, 68, 30), Color(0.13, 0.14, 0.17))
		draw_line(Vector2(-22, -30), Vector2(-12, -130), Color(0.2, 0.22, 0.26), 8.0)
		draw_line(Vector2(22, -30), Vector2(12, -130), Color(0.2, 0.22, 0.26), 8.0)
		var y: float = EMISOR.y
		draw_circle(Vector2(0, y), 40.0 + flash * 20.0, Color(c, 0.12 + 0.15 * flash))
		draw_circle(Vector2(0, y), 26.0, Color(0.08, 0.09, 0.11))
		draw_arc(Vector2(0, y), 26.0, 0.0, TAU, 28, c, 4.0, true)
		# temporizador de los nodos que se apagan solos
		if lit and hold > 0.0:
			draw_arc(Vector2(0, y), 34.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / hold, 0.0, 1.0), 28, Color(on, 0.8), 4.0, true)
		# número de orden
		if puzle != null and puzle.mode == "orden":
			for i in order + 1:
				draw_circle(Vector2(-12 + i * 12 - order * 6, -12), 4.0, Color(c, 0.9))
		# símbolo de la construcción que pide
		_glyph(int(accepts[0]) if not accepts.is_empty() else -1, Vector2(0, y), c)

	func _glyph(k: int, at: Vector2, c: Color) -> void:
		match k:
			PUNO:
				draw_rect(Rect2(at + Vector2(-10, -8), Vector2(20, 16)), c)
			ESPADA:
				draw_line(at + Vector2(-12, 12), at + Vector2(12, -12), c, 4.0, true)
			ESCUDO:
				draw_colored_polygon(PackedVector2Array([at + Vector2(-11, -11), at + Vector2(11, -11), at + Vector2(9, 4), at + Vector2(0, 13), at + Vector2(-9, 4)]), c)
			CANON:
				draw_rect(Rect2(at + Vector2(-12, -4), Vector2(16, 8)), c)
				draw_circle(at + Vector2(8, 0), 6.0, c)
			GANCHO:
				draw_arc(at + Vector2(0, 2), 9.0, 0.0, PI, 12, c, 4.0, true)
				draw_line(at + Vector2(-9, 2), at + Vector2(-9, -12), c, 4.0)
			PROPULSOR:
				draw_colored_polygon(PackedVector2Array([at + Vector2(-12, -8), at + Vector2(12, 0), at + Vector2(-12, 8), at + Vector2(-6, 0)]), c)
