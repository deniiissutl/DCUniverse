class_name Investigacion
extends RefCounted
## Sistema de INVESTIGACIÓN: escáner del anillo (Prioridad 1).
## Los rastros están ocultos (apenas un brillo de cerca). Si Hal se queda
## quieto un momento, el anillo lanza un pulso que revela los rastros que
## alcanza; después hay que acercarse a cada uno para analizarlo. Cada rastro
## puede señalar al siguiente (pista encadenada) para guiar sin flechas de HUD.

const VERDE := Color(0.5, 1.0, 0.7)


## `points`: [[x, z, etiqueta], ...]. Encadena cada rastro con el siguiente.
static func pista(level: Node, points: Array, radius: float = 700.0) -> Rastreo:
	var r := Rastreo.new()
	r.level = level
	level.world.add_child(r)
	level._decor.append(r)  # clear_stage lo libera al cambiar de fase
	var sc := Escaner.new()
	sc.level = level
	sc.radius = radius
	sc.rastreo = r
	level.world.add_child(sc)
	level._decor.append(sc)  # clear_stage lo libera al cambiar de fase
	r.scanner = sc
	var prev: Rastro = null
	for p in points:
		var t := Rastro.new()
		t.level = level
		t.wx = float(p[0])
		t.wz = float(p[1])
		t.label = String(p[2]) if p.size() > 2 else ""
		t.rastreo = r
		level.world.add_child(t)
		level._decor.append(t)  # clear_stage lo libera al cambiar de fase
		r.traces.append(t)
		if prev != null:
			prev.next = t
		prev = t
	return r


class Rastreo extends Node:
	var level: Node
	var scanner: Escaner
	var traces: Array = []
	var found: int = 0
	var done: bool = false
	var on_reveal: Callable = Callable()   # (rastro)
	var on_found: Callable = Callable()    # (rastro)
	var on_done: Callable = Callable()

	func total() -> int:
		return traces.size()

	func _found(t: Rastro) -> void:
		found += 1
		level.pois_found += 1
		level.add_score("explore", 180)
		if on_found.is_valid():
			on_found.call(t)
		if found >= traces.size() and not done:
			done = true
			if is_instance_valid(scanner):
				scanner.queue_free()
			if on_done.is_valid():
				on_done.call()

	## Pulso del escáner: revela lo que esté dentro de `r` alrededor de (x, z).
	func pulse(x: float, z: float, r: float) -> int:
		var n: int = 0
		for t in traces:
			if is_instance_valid(t) and not t.revealed and Vector2(t.wx - x, (t.wz - z) * 2.0).length() <= r:
				t.revealed = true
				t.flash = 1.0
				n += 1
				if on_reveal.is_valid():
					on_reveal.call(t)
		return n


## Sigue a Hal. Carga mientras está quieto (`charge` s) y lanza el pulso.
class Escaner extends Actor:
	var rastreo: Rastreo
	var radius: float = 700.0
	var charge: float = 1.0
	var k: float = 0.0
	var wave: float = -1.0      # 0..1 mientras el pulso se expande
	var _cd: float = 0.0
	var _last := Vector3.ZERO

	func still() -> bool:
		var h: Actor = level.hal
		var now := Vector3(h.wx, h.wz, h.alt)
		var s: bool = now.distance_to(_last) < 2.0
		_last = now
		return s

	func _process(delta: float) -> void:
		var h: Actor = level.hal
		wx = h.wx
		wz = h.wz
		alt = 0.0
		_cd = maxf(0.0, _cd - delta)
		if wave >= 0.0:
			wave += delta / 0.8
			if wave >= 1.0:
				wave = -1.0
		var s: bool = still()
		if not level.cine.active and _cd <= 0.0 and s:
			k = minf(1.0, k + delta / charge)
			if k >= 1.0:
				fire()
		else:
			k = maxf(0.0, k - delta * 2.0)
		sync_pos()
		queue_redraw()

	func fire() -> void:
		k = 0.0
		_cd = 1.5
		wave = 0.0
		Sfx.play("ui_ok", -10.0, 0.0, 0.7)
		if rastreo != null:
			rastreo.pulse(wx, wz, radius)

	func _draw() -> void:
		var c := Color(0.5, 1.0, 0.7)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		if k > 0.02:
			draw_arc(Vector2.ZERO, 70.0, -PI * 0.5, -PI * 0.5 + TAU * k, 32, Color(c, 0.8), 5.0, true)
		if wave >= 0.0:
			var r: float = radius * wave
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(c, 0.7 * (1.0 - wave)), 6.0, true)
			draw_circle(Vector2.ZERO, r, Color(c, 0.05 * (1.0 - wave)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Rastro oculto. `revealed` tras un pulso; `found` tras analizarlo de cerca.
class Rastro extends Actor:
	var rastreo: Rastreo
	var label: String = ""
	var revealed: bool = false
	var found: bool = false
	var read: float = 1.2
	var p: float = 0.0
	var flash: float = 0.0
	var next: Rastro = null
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 2.0)
		if revealed and not found and not level.cine.active:
			var h: Actor = level.hal
			if absf(h.wx - wx) < 110.0 and absf(h.wz - wz) < 90.0 and h.alt < 220.0:
				p = minf(1.0, p + delta / read)
				level.hud.prompt = "Analizando: %s" % label
				if p >= 1.0:
					found = true
					flash = 1.0
					level.hud.prompt = ""
					level.burst("ring", wx, wz, 30.0, Color(0.6, 1.0, 0.8), 1.2)
					rastreo._found(self)
			else:
				p = maxf(0.0, p - delta * 0.5)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.0 + wx * 0.01)
		if not revealed:
			# apenas un destello: se intuye, no se ve
			draw_circle(Vector2(0, -6), 6.0 + pulse * 3.0, Color(0.7, 1.0, 0.85, 0.08 + 0.06 * pulse))
			return
		var c := Color(0.5, 1.0, 0.7) if not found else Color(0.5, 1.0, 0.7, 0.35)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 32, Color(c, 0.5 + 0.3 * pulse), 3.0, true)
		if p > 0.0 and not found:
			draw_arc(Vector2.ZERO, 76.0, -PI * 0.5, -PI * 0.5 + TAU * p, 32, Color(0.9, 1.0, 0.95), 7.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# huella: rombo flotante
		var y: float = -70.0 - pulse * 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 18), Vector2(12, y), Vector2(0, y + 18), Vector2(-12, y)]), Color(c, 0.85))
		draw_circle(Vector2(0, y), 26.0 + flash * 30.0, Color(c, 0.1 + 0.2 * flash))
		# la pista apunta al siguiente rastro
		if found and next != null and is_instance_valid(next) and not next.found:
			var d: float = signf(next.wx - wx)
			for i in 3:
				var x: float = d * (90.0 + i * 46.0 + fmod(_t * 60.0, 46.0))
				draw_colored_polygon(PackedVector2Array([Vector2(x, -12), Vector2(x + d * 20.0, 0), Vector2(x, 12)]), Color(0.6, 1.0, 0.8, 0.5 - i * 0.12))
