class_name Rescate
extends RefCounted
## Sistema de RESCATE en el espacio (Prioridad 1).
##   Senal      · ecos de una señal de socorro: el anillo late y señala de dónde llegan.
##   Nave       · nave averiada que gira sin control hasta que se estabiliza (`giro` 1 → 0).
##   Fragmento  · roca en rumbo de colisión: se parte, se desvía con el GANCHO o con el ESCUDO.
##   Lluvia     · tanda de fragmentos contra una nave, con su trayectoria a la vista.
##   Armazon    · vigas de luz entre los amarres encendidos de un `Entorno.Puzle` y la nave.
## Cada componente avisa con Callables (`on_*`). `clear_stage` los libera (`_decor`).

const VERDE := Color(0.5, 1.0, 0.7)
const AMBAR := Color(1.0, 0.72, 0.36)


static func _anade(level: Node, n: Node) -> void:
	level.world.add_child(n)
	level._decor.append(n)


## `fuentes`: [[x, alt, radio de hallazgo], ...]. `on_eco(i)` al llegar a cada una.
static func senal(level: Node, fuentes: Array) -> Senal:
	var s := Senal.new()
	s.level = level
	for f: Array in fuentes:
		s.fuentes.append({"x": float(f[0]), "alt": float(f[1]), "r": float(f[2]) if f.size() > 2 else 300.0, "found": false})
	_anade(level, s)
	return s


static func nave(level: Node, x: float, z: float, a: float) -> Nave:
	var n := Nave.new()
	n.level = level
	n.wx = x
	n.wz = z
	n.alt = a
	_anade(level, n)
	return n


## `plan`: [[segundo, lado (-1 izquierda, 1 derecha), altura, grande], ...].
static func lluvia(level: Node, objetivo: Nave, plan: Array, vel: float = 250.0) -> Lluvia:
	var l := Lluvia.new()
	l.level = level
	l.nave = objetivo
	l.plan = plan
	l.vel = vel
	_anade(level, l)
	return l


## `puntos`: dónde muerde cada viga, uno por nodo y en su orden, en píxeles del casco (centro de la
## nave = 0,0). Tienen que caer sobre el dibujo de la nave.
static func armazon(level: Node, objetivo: Nave, pz: Entorno.Puzle, puntos: Array) -> Armazon:
	var a := Armazon.new()
	a.level = level
	a.nave = objetivo
	for p: Vector2 in puntos:
		objetivo.mordazas.append({"p": p, "k": 0.0})
	a.puzle = pz
	a.z_index = 90
	_anade(level, a)
	return a


## Asteroide dibujado con luz lateral: la misma `semilla` da siempre la misma roca.
static func roca(ci: CanvasItem, c: Vector2, r: float, semilla: int, rot: float, tono: Color, bajo: bool = false) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = semilla
	var n: int = 10 if bajo else 15
	var luz := Vector2(-0.62, -0.78)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var aplasta: float = g.randf_range(0.72, 0.95)
	for i in n:
		var a: float = i * TAU / n
		var rr: float = r * g.randf_range(0.8, 1.06)
		var p := Vector2(cos(a) * rr, sin(a) * rr * aplasta).rotated(rot)
		pts.append(c + p)
		var k: float = clampf(p.normalized().dot(luz) * 0.5 + 0.5, 0.0, 1.0)
		cols.append(tono.darkened(0.72).lerp(tono.lightened(0.16), k * k))
	ci.draw_polygon(pts, cols)
	if bajo:
		return
	for i in 4:
		var q: Vector2 = Vector2(g.randf_range(-0.5, 0.5), g.randf_range(-0.4, 0.4)).rotated(rot) * r
		var cr: float = r * g.randf_range(0.09, 0.2)
		ci.draw_circle(c + q, cr, Color(tono.darkened(0.62), 0.8))
		ci.draw_arc(c + q, cr, rot + 0.5, rot + 2.6, 10, Color(tono.lightened(0.12), 0.45), maxf(1.0, r * 0.02), true)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(tono.darkened(0.8), 0.9), maxf(1.5, r * 0.02), true)


## Goniómetro del anillo: late y dibuja, alrededor de Hal, un arco hacia cada eco por
## encontrar. Cuanto más cerca, más ancho, más brillante y más rápido.
class Senal extends Actor:
	const ALCANCE := 3200.0
	var fuentes: Array = []
	var on_eco: Callable = Callable()     # (índice)
	var onda: float = -1.0
	var _t: float = 0.0

	func _ready() -> void:
		draw_shadow = false

	func distancia(f: Dictionary) -> float:
		return Vector2(float(f["x"]) - level.hal.wx, float(f["alt"]) - level.hal.alt).length()

	func quedan() -> int:
		var n: int = 0
		for f: Dictionary in fuentes:
			if not bool(f["found"]):
				n += 1
		return n

	func _process(delta: float) -> void:
		var h: Actor = level.hal
		wx = h.wx
		wz = h.wz
		alt = h.alt + 90.0
		if onda >= 0.0:
			onda += delta * 1.5
			if onda > 1.0:
				onda = -1.0
		if not level.cine.active and quedan() > 0:
			_busca(delta, h)
		sync_pos()
		z_index = 3000

	func _busca(delta: float, h: Actor) -> void:
		var cerca: float = INF
		for i in fuentes.size():
			var f: Dictionary = fuentes[i]
			if bool(f["found"]):
				continue
			var d: float = distancia(f)
			if d < float(f["r"]):
				f["found"] = true
				level.burst("ring", float(f["x"]), h.wz, float(f["alt"]), Color(0.6, 1.0, 0.8), 1.4)
				if on_eco.is_valid():
					on_eco.call(i)
				# el aviso puede cambiar de fase y liberar este nodo
				if is_queued_for_deletion():
					return
			else:
				cerca = minf(cerca, d)
		_t -= delta
		if _t <= 0.0 and cerca < INF:
			var k: float = clampf(1.0 - cerca / ALCANCE, 0.0, 1.0)
			_t = lerpf(1.9, 0.6, k)
			onda = 0.0
			Sfx.play("ui_move", lerpf(-20.0, -9.0, k), 0.0, lerpf(0.7, 1.5, k))

	func _draw() -> void:
		if level.cine.active:
			return
		var vivo: float = 0.35 + (0.65 * (1.0 - onda) if onda >= 0.0 else 0.0)
		for f: Dictionary in fuentes:
			if bool(f["found"]):
				continue
			# en pantalla la altura crece hacia arriba
			var d := Vector2(float(f["x"]) - wx, alt - 90.0 - float(f["alt"]))
			var k: float = clampf(1.0 - d.length() / ALCANCE, 0.08, 1.0)
			var a: float = d.angle()
			var ancho: float = lerpf(0.16, 0.5, k)
			draw_arc(Vector2.ZERO, 170.0, a - ancho, a + ancho, 18, Color(VERDE, (0.25 + 0.7 * k) * vivo), 5.0 + 5.0 * k, true)
			if onda >= 0.0:
				draw_arc(Vector2.ZERO, 170.0 + 130.0 * onda, a - ancho, a + ancho, 18, Color(VERDE, 0.5 * k * (1.0 - onda)), 3.0, true)


## Nave civil averiada. `giro` 1 = fuera de control; al bajar a 0 queda quieta.
class Nave extends Actor:
	const SPRITE := preload("res://assets/art/capsula_civil.png")
	const ANCHO := 760.0
	var hp: float = 100.0
	var max_hp: float = 100.0
	var giro: float = 1.0
	var giro_meta: float = 1.0
	var averiada: bool = true
	var barra: bool = false
	var perdida: bool = false
	var on_lost: Callable = Callable()
	var flash: float = 0.0
	var sacudida: float = 0.0
	## Anclajes del armazón: [{p: punto del casco, k: 0 abierta .. 1 cerrada}].
	var mordazas: Array = []
	## Postura del casco en este fotograma (vaivén, giro y sacudida). La comparten el dibujo, las
	## mordazas y `en_mundo`: lo que se ancla a la nave no se separa de ella.
	var postura := Transform2D.IDENTITY
	var _t: float = 2.0

	func _ready() -> void:
		draw_shadow = false
		_coloca()

	func _coloca() -> void:
		sync_pos()
		postura = Transform2D(angulo() + sin(_t * 40.0) * 0.012 * sacudida, Vector2(0, sin(_t * 1.1) * 10.0))

	func angulo() -> float:
		return (sin(_t * 0.85) * 0.2 + sin(_t * 1.9) * 0.05) * giro

	func golpe(dano: float) -> void:
		if perdida:
			return
		hp = maxf(0.0, hp - dano)
		flash = 1.0
		sacudida = 1.0
		level.shake(9.0)
		Sfx.play("explode", -7.0, 0.1, 0.8)
		if hp <= 0.0:
			perdida = true
			if on_lost.is_valid():
				on_lost.call()

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 3.0)
		sacudida = maxf(0.0, sacudida - delta * 2.0)
		giro = move_toward(giro, giro_meta, delta * 0.35)
		_coloca()

	## Punto del casco (píxeles desde el centro de la nave) en coordenadas del mundo.
	func en_mundo(p: Vector2) -> Vector2:
		return transform * (postura * p)

	func _draw() -> void:
		var h: float = ANCHO * SPRITE.get_height() / SPRITE.get_width()
		draw_set_transform_matrix(postura)
		var tono := Color(1, 1, 1).lerp(Color(1.0, 0.6, 0.45), flash * 0.7)
		draw_texture_rect(SPRITE, Rect2(-ANCHO * 0.5, -h * 0.5, ANCHO, h), false, tono)
		if averiada:
			_averia()
		for m: Dictionary in mordazas:
			if float(m["k"]) > 0.01:
				_mordaza(m["p"], float(m["k"]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if barra:
			var w: float = 300.0
			var y: float = -h * 0.5 - 96.0
			draw_rect(Rect2(-w * 0.5, y, w, 14), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(-w * 0.5 + 2, y + 2, (w - 4.0) * hp / max_hp, 10), Color(0.4, 1.0, 0.6) if hp > max_hp * 0.35 else Color(1.0, 0.5, 0.3))

	## Abrazadera de luz soldada al casco: tapa la punta de la viga y gira con la nave.
	func _mordaza(p: Vector2, k: float) -> void:
		RigBase.mancha(self, p, 62.0 * k, Color(VERDE, 0.45 * k))
		draw_circle(p, 21.0 * k, Color(0.05, 0.2, 0.13, 0.95))
		draw_arc(p, 21.0 * k, 0.0, TAU, 28, Color(0.8, 1.0, 0.88, 0.95), 5.0, true)
		for i in 3:
			var d := Vector2.from_angle(i * TAU / 3.0 - PI * 0.5)
			draw_line(p + d * 20.0 * k, p + d * 34.0 * k, Color(0.8, 1.0, 0.88, 0.95), 7.0, true)
		draw_circle(p, 8.0 * k, Color(0.92, 1.0, 0.95))

	## Desgarro en la popa: metal abierto, aire que se escapa y chispas.
	func _averia() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(150, -34), Vector2(196, -58), Vector2(236, -26), Vector2(262, -40), Vector2(250, 12), Vector2(206, 30), Vector2(170, 8)]), Color(0.05, 0.05, 0.07))
		draw_polyline(PackedVector2Array([Vector2(150, -34), Vector2(196, -58), Vector2(236, -26), Vector2(262, -40), Vector2(250, 12)]), Color(1.0, 0.6, 0.3, 0.55 + 0.3 * sin(_t * 9.0)), 3.0, true)
		for i in 7:
			var k: float = fposmod(_t * 0.55 + i / 7.0, 1.0)
			RigBase.mancha(self, Vector2(220.0 + k * 210.0, -30.0 - k * (60.0 + i * 11.0)), 16.0 + k * 46.0, Color(0.75, 0.85, 0.95, 0.2 * (1.0 - k)))
		if sin(_t * 13.0) > 0.55:
			draw_line(Vector2(206, -10), Vector2(236, -34), Color(1.0, 0.95, 0.7), 3.0, true)
			draw_line(Vector2(236, -34), Vector2(228, -62), Color(1.0, 0.95, 0.7), 2.0, true)


## Roca que vuela recta hacia la nave.
class Fragmento extends Actor:
	var nave: Nave
	var lluvia: Lluvia
	var grande: bool = false
	var hp: float = 8.0
	var r: float = 46.0
	var vel := Vector2.ZERO        # (x, altura) en px/s
	var fuera: bool = false        # partido o desviado: ya no amenaza
	var desviado: bool = false
	var semilla: int = 1
	var flash: float = 0.0
	var _rot: float = 0.0
	var _vida: float = 2.2

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func is_target() -> bool:
		return not fuera

	func box() -> Array:
		# profundidad generosa: en el espacio no hay suelo que la indique
		return [wx - r, wx + r, wz, 170.0, alt - r, alt + r]

	func take_hit(info: Dictionary) -> bool:
		if fuera:
			return false
		hp -= float(info.get("dmg", 8.0)) * (2.0 if bool(info.get("heavy", false)) else 1.0)
		flash = 1.0
		level.burst("spark", wx, wz, alt, Color(1.0, 0.85, 0.6), 0.8)
		if hp <= 0.0:
			fuera = true
			level.burst("boom", wx, wz, alt, Color(0.85, 0.75, 0.6), 1.5 if grande else 0.9)
			Sfx.play("explode", -11.0, 0.15, 1.2)
			_cuenta("combat", 80 if grande else 40)
			queue_free()
		return true

	func pulled(_por: Actor) -> void:
		_desvia(1.0)

	func _desvia(k: float) -> void:
		if fuera:
			return
		fuera = true
		desviado = true
		vel = Vector2(-vel.x * 0.9, 330.0 * k)
		flash = 1.0
		level.burst("ring", wx, wz, alt, VERDE, 0.9)
		Sfx.play("shield", -8.0, 0.1, 1.2)
		_cuenta("constructs", 90)

	func _cuenta(cat: String, v: int) -> void:
		level.targets.erase(self)
		level.add_score(cat, v)
		if is_instance_valid(lluvia):
			lluvia.resueltos += 1

	func _process(delta: float) -> void:
		flash = maxf(0.0, flash - delta * 4.0)
		_rot += delta * (0.7 if grande else 1.5)
		if level.cine.active and not fuera:
			sync_pos()
			return
		wx += vel.x * delta
		alt += vel.y * delta
		if fuera:
			_vida -= delta
			modulate.a = clampf(_vida, 0.0, 1.0)
			if _vida <= 0.0:
				queue_free()
				return
		elif is_instance_valid(nave) and _choca():
			return
		sync_pos()

	## Escudo de Hal o casco de la nave. Devuelve true si la roca se destruye.
	func _choca() -> bool:
		var h: Actor = level.hal
		if bool(h.get("shielding")) and absf(h.wx - wx) < 230.0 + r and absf(h.alt + 120.0 - alt) < 230.0 + r:
			_desvia(-1.0 if alt < h.alt + 60.0 else 1.0)
			return false
		if absf(wx - nave.wx) < Nave.ANCHO * 0.42 and absf(alt - nave.alt) < 100.0 + r * 0.5:
			fuera = true
			level.burst("boom", wx, wz, alt, Color(1.0, 0.6, 0.35), 1.8 if grande else 1.2)
			_cuenta("combat", 0)
			if is_instance_valid(lluvia):
				lluvia.impactos += 1
			nave.golpe(20.0 if grande else 11.0)
			queue_free()
			return true
		return false

	func _draw() -> void:
		if not fuera and is_instance_valid(nave):
			# trayectoria a trazos: se ve de dónde viene y dónde va a dar
			var fin: Vector2 = Vector2(nave.wx - wx, alt - nave.alt) / maxf(depth_scale(), 0.01)
			var largo: float = maxf(0.0, fin.length() - Nave.ANCHO * 0.4)
			var dir: Vector2 = fin.normalized()
			var d: float = r + 20.0
			while d < largo:
				draw_line(dir * d, dir * minf(d + 26.0, largo), Color(AMBAR, 0.4), 3.0, true)
				d += 62.0
			RigBase.mancha(self, Vector2.ZERO, r * 1.7, Color(AMBAR, 0.16))
		Rescate.roca(self, Vector2.ZERO, r, semilla, _rot, Color(0.62, 0.55, 0.5).lerp(Color.WHITE, flash * 0.6), Game.perf() >= 2)
		if desviado:
			draw_arc(Vector2.ZERO, r + 14.0, 0.0, TAU, 28, Color(VERDE, 0.7), 4.0, true)


## Reparte los fragmentos de `plan`. Acaba (`on_done`) cuando no queda ninguno por resolver.
class Lluvia extends Node:
	const LEJOS := 1500.0
	var level: Node
	var nave: Nave
	var plan: Array = []
	var vel: float = 250.0
	var i: int = 0
	var resueltos: int = 0
	var impactos: int = 0
	var done: bool = false
	var on_done: Callable = Callable()
	var _t: float = 0.0

	func total() -> int:
		return plan.size()

	func _process(delta: float) -> void:
		if done or level.cine.active or not is_instance_valid(nave) or nave.perdida:
			return
		_t += delta
		while i < plan.size() and _t >= float(plan[i][0]):
			_lanza(plan[i])
			i += 1
		if resueltos >= plan.size():
			done = true
			if on_done.is_valid():
				on_done.call()

	func _lanza(p: Array) -> void:
		var lado: float = float(p[1])
		var f := Fragmento.new()
		f.level = level
		f.nave = nave
		f.lluvia = self
		f.grande = bool(p[3])
		f.r = 86.0 if f.grande else 46.0
		f.hp = 34.0 if f.grande else 8.0
		f.semilla = 31 + i * 17
		f.wx = nave.wx + lado * LEJOS
		f.wz = nave.wz
		f.alt = float(p[2])
		var dur: float = LEJOS / (vel * (0.75 if f.grande else 1.0))
		f.vel = Vector2(-lado * LEJOS / dur, (nave.alt - f.alt) / dur)
		level.world.add_child(f)
		level._decor.append(f)
		level.targets.append(f)
		Sfx.play("alarm", -16.0, 0.0, 1.3)


## Celosía de luz que une cada amarre encendido con el casco: es el «sistema de
## estabilización», que se ve crecer a medida que Hal lo construye. La viga nace en el emisor del
## amarre y muere en la mordaza del casco. Se dibuja por detrás de los dos, que tapan sus puntas.
class Armazon extends Node2D:
	const TRAMO := 62.0
	var level: Node
	var nave: Nave
	var puzle: Entorno.Puzle
	var _k: Dictionary = {}          # orden del nodo → 0..1 de viga tendida
	var _pasos: Dictionary = {}      # orden del nodo → travesaños (fijos: si cambian al girar, saltan)
	var _t: float = 0.0

	func desde(n: Entorno.Nodo) -> Vector2:
		return n.position + Entorno.Nodo.EMISOR * n.scale

	func hasta(n: Entorno.Nodo) -> Vector2:
		return nave.en_mundo(nave.mordazas[n.order]["p"])

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(puzle) or not is_instance_valid(nave):
			return
		for n: Variant in puzle.nodes:
			if is_instance_valid(n) and n.order < nave.mordazas.size():
				_tiende(n, delta)
		queue_redraw()

	## Tiende la viga y, cuando toca el casco, cierra la mordaza. Al apagarse el nodo, al revés.
	func _tiende(n: Entorno.Nodo, delta: float) -> void:
		var m: Dictionary = nave.mordazas[n.order]
		var antes: float = float(_k.get(n.order, 0.0))
		if n.lit:
			_k[n.order] = move_toward(antes, 1.0, delta * 1.8)
			if antes < 1.0 and float(_k[n.order]) >= 1.0:
				level.shake(5.0)
				Sfx.play("shield", -7.0, 0.05, 0.8)
		elif float(m["k"]) <= 0.0:
			_k[n.order] = move_toward(antes, 0.0, delta * 1.8)
		m["k"] = move_toward(float(m["k"]), 1.0 if n.lit and float(_k.get(n.order, 0.0)) >= 1.0 else 0.0, delta * 5.0)

	func _draw() -> void:
		if not is_instance_valid(nave) or not is_instance_valid(puzle):
			return
		for n: Variant in puzle.nodes:
			if is_instance_valid(n) and float(_k.get(n.order, 0.0)) > 0.01:
				_viga(n, float(_k[n.order]))

	func _viga(n: Entorno.Nodo, k: float) -> void:
		var a: Vector2 = desde(n)
		var b: Vector2 = hasta(n)
		if not _pasos.has(n.order):
			_pasos[n.order] = maxi(2, roundi(a.distance_to(b) / TRAMO))
		var pasos: int = _pasos[n.order]
		var lado: Vector2 = (b - a).orthogonal().normalized()
		# se estrecha hacia el casco para que los dos largueros acaben dentro de la mordaza
		var borde := func(u: float, s: float) -> Vector2: return a.lerp(b, u) + lado * s * lerpf(22.0, 10.0, u)
		for s: float in [-1.0, 1.0]:
			draw_line(borde.call(0.0, s), borde.call(k, s), Color(VERDE, 0.2), 14.0, true)
			draw_line(borde.call(0.0, s), borde.call(k, s), Color(0.75, 1.0, 0.85, 0.85), 4.0, true)
		for i in pasos:
			var u0: float = float(i) / pasos
			if u0 >= k:
				break
			var u1: float = float(i + 1) / pasos
			var s0: float = 1.0 if i % 2 == 0 else -1.0
			var p0: Vector2 = borde.call(u0, s0)
			draw_line(p0, p0.lerp(borde.call(u1, -s0), clampf((k - u0) / (u1 - u0), 0.0, 1.0)), Color(0.6, 1.0, 0.78, 0.55), 3.0, true)
		if k < 1.0:
			# punta que avanza hacia el casco
			var q: Vector2 = a.lerp(b, k)
			RigBase.mancha(self, q, 46.0, Color(VERDE, 0.6))
			draw_circle(q, 9.0, Color(0.92, 1.0, 0.95))
		else:
			draw_circle(a.lerp(b, fposmod(_t * 0.7, 1.0)), 6.0, Color(0.92, 1.0, 0.95, 0.9))
