class_name Impulso
extends RefCounted
## Sistema de IMPULSO: columnas de luz que lanzan a Hal por encima de un cierre.
##
## Regla única: **columna verde encendida = entra en ella y te lanza hasta la siguiente**.
##   verde encendida   la que toca. Solo hay una a la vez; los galones marcan hacia dónde lanza
##   gris              todavía no toca
##   cortina carmín    cierre: no se cruza ni volando. Siempre está pegada detrás de su columna
##
## La columna no tiene colisión: se entra andando o volando, a cualquier profundidad. El único
## obstáculo es la cortina, y quien choca con ella ya está dentro del ancho de la columna: le
## basta con subir o bajar hasta la luz. Nunca hay que volver atrás.
##
## Reloj: arranca al usar la primera columna, se para mientras una columna carga y lanza, y si se
## agota se repite desde la última columna usada (`recoloca`), no desde el principio.

const VERDE := Color(0.5, 1.0, 0.7)
const APAGADA := Color(0.5, 0.58, 0.7)
const CIERRE := Color(1.0, 0.3, 0.32)
const ALTO := 340.0            # alto de la zona de entrada, desde la base
const SEMI := 84.0             # semiancho de la zona de entrada
const CUERPO := 90.0           # centro del cuerpo de Hal sobre sus pies
const MARGEN := 70.0           # cortesía por arriba y por abajo
const CARGA := 0.32            # segundos cargando
const VEL := 1250.0            # px/s del lanzamiento
const TRAS_CIERRE := 96.0      # de la columna a su cortina


## `columnas`: [[x, z, base, salida_x, salida_alt], ...], de izquierda a derecha.
## `limite`: segundos de vuelo propio. `por_columna`: segundos asegurados por cada una que quede.
static func red(level: ChapterBase, columnas: Array, limite: float, por_columna: float = 4.0) -> Red:
	var r := Red.new()
	r.level = level
	r.limite = limite
	r.left = limite
	r.por_columna = por_columna
	level.world.add_child(r)
	level._decor.append(r)
	for i in columnas.size():
		var d: Array = columnas[i]
		var c := Columna.new()
		c.level = level
		c.wx = float(d[0])
		c.wz = float(d[1])
		c.base = float(d[2])
		c.salida = Vector2(float(d[3]), float(d[4]))
		c.ultima = i == columnas.size() - 1
		var m := Cortina.new()
		m.level = level
		m.wx = c.wx + TRAS_CIERRE
		for n: Node in [m, c]:
			level.world.add_child(n)
			level._decor.append(n)
		level.walls.append(m)
		c.cortina = m
		r.columnas.append(c)
	r.columnas[0].estado = "lista"
	return r


## Altura de la curva del lanzamiento: sale recto hacia arriba y cae hacia la salida.
static func curva(a: Vector2, b: Vector2, k: float) -> Vector2:
	var alto: float = maxf(a.y, b.y) + 210.0
	var p1 := Vector2(lerpf(a.x, b.x, 0.12), alto)
	var p2 := Vector2(lerpf(a.x, b.x, 0.62), alto)
	return a.bezier_interpolate(p1, p2, b, k)


class Red extends Node:
	var level: ChapterBase
	var columnas: Array[Columna] = []
	var limite: float = 0.0
	var left: float = 0.0
	var por_columna: float = 4.0
	var idx: int = 0                       # columna que toca
	var corre: bool = false                # el reloj ya ha arrancado
	var done: bool = false
	var fails: int = 0
	var on_columna: Callable = Callable()  # (i) al lanzar
	var on_fail: Callable = Callable()     # tiempo agotado: el nivel funde y llama a `recoloca`
	var _marca: float = 0.0                # reloj al usar la última columna
	var _espera: bool = false              # agotado, hasta que el nivel recoloca
	var _fase: String = ""                 # "" · carga · vuelo
	var _k: float = 0.0
	var _dur: float = 1.0
	var _de := Vector2.ZERO

	func lanzando() -> bool:
		return _fase != ""

	func _process(delta: float) -> void:
		if done or _espera or level.cine.active:
			return
		var h: Hal = level.hal
		if h.state == "dead":
			return
		if _fase != "":
			_lanza(delta, h)
			return
		if corre:
			left -= delta
			if left <= 0.0:
				left = 0.0
				fails += 1
				_espera = true
				if on_fail.is_valid():
					on_fail.call()
				return
		var c: Columna = columnas[idx]
		if c.dentro(h):
			_fase = "carga"
			_k = 0.0
			corre = true
			_marca = left
			c.estado = "carga"
			h.reset_motion()
			h.facing = 1
			h.state = "cutscene"           # el nivel no lo mueve mientras la columna lo lleva
			Sfx.play("ring", -6.0, 0.0, 1.25)

	func _lanza(delta: float, h: Hal) -> void:
		# algo ajeno lo ha soltado (reintento, cambio de fase): la columna vuelve a esperar
		if h.state != "cutscene":
			_fase = ""
			columnas[idx].estado = "lista"
			return
		h.invuln = maxf(h.invuln, 0.4)
		var c: Columna = columnas[idx]
		if _fase == "carga":
			_k = minf(1.0, _k + delta / CARGA)
			c.carga = _k
			h.wx = lerpf(h.wx, c.wx, clampf(delta * 14.0, 0.0, 1.0))
			h.alt = lerpf(h.alt, clampf(h.alt, c.base + 30.0, c.base + ALTO - 60.0), clampf(delta * 10.0, 0.0, 1.0))
			h.rig.set_pose(Hal.POSES["raise"], 14.0)
			if _k >= 1.0:
				_fase = "vuelo"
				_k = 0.0
				_de = Vector2(h.wx, h.alt)
				_dur = maxf(0.45, _de.distance_to(c.salida) / VEL)
				c.estado = "hecha"
				c.cortina.cruza()
				level.burst("ring", c.wx, h.wz, h.alt + CUERPO, VERDE, 1.8)
				level.shake(4.0)
				level.add_score("flight", 150)
				Sfx.play("whoosh", 0.0, 0.0, 0.75)
				if on_columna.is_valid():
					on_columna.call(idx)
			return
		_k = minf(1.0, _k + delta / _dur)
		var p: Vector2 = Impulso.curva(_de, c.salida, _k)
		var v: Vector2 = Impulso.curva(_de, c.salida, minf(1.0, _k + 0.03)) - p
		h.wx = p.x
		h.alt = maxf(0.0, p.y)
		h.rig.set_pose(Hal.POSES["fly"], 14.0)
		h.rot_escena = lerp_angle(h.rot_escena, PI * 0.5 - clampf(v.angle(), -0.35, 1.4) if v.length() > 1.0 else 1.2, clampf(delta * 12.0, 0.0, 1.0))
		if _k >= 1.0:
			_suelta(h)

	## Fin del lanzamiento: Hal recupera el mando con la inercia puesta.
	func _suelta(h: Hal) -> void:
		_fase = ""
		h.state = "free"
		h.rot_escena = 0.0
		h.vx = Hal.CRUCERO_VEL * 0.8
		h.crucero = 0.7 if h.veterano else 0.0
		h.valt = 0.0
		level.burst("ring", h.wx, h.wz, h.alt + CUERPO, VERDE, 1.0)
		idx += 1
		if idx >= columnas.size():
			done = true
		else:
			columnas[idx].estado = "lista"
			Sfx.play("ui_ok", -8.0)

	## Tras agotarse el tiempo (con la pantalla en negro): Hal, a la salida de la última columna
	## usada, con el reloj que tenía entonces y nunca menos de lo que piden las que quedan.
	func recoloca(inicio: Vector2) -> void:
		if idx == 0:
			level.place_hal(inicio.x, inicio.y)
		else:
			var s: Vector2 = columnas[idx - 1].salida
			level.place_hal(s.x, columnas[idx].wz, s.y)
		left = maxf(_marca, por_columna * (columnas.size() - idx))
		_espera = false


## Columna de impulso. `estado`: gris · lista · carga · hecha.
class Columna extends Actor:
	const RUIDO := "res://assets/art/flashback/ruido.png"
	var base: float = 0.0
	var salida := Vector2.ZERO             # (x, altura) donde suelta a Hal
	var ultima: bool = false
	var estado: String = "gris"
	var carga: float = 0.0
	var cortina: Cortina = null
	var _luz: float = 0.0
	var _haz: ColorRect = null
	var _t: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		if Game.perf() < 2 and ResourceLoader.exists(RUIDO):
			_haz = ColorRect.new()
			_haz.size = Vector2(300, ALTO + 190.0)
			_haz.position = Vector2(-150, -ALTO - 190.0)
			_haz.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/haz_energia.gdshader")
			m.set_shader_parameter("ruido", load(RUIDO))
			m.set_shader_parameter("base", 0.24)
			m.set_shader_parameter("boca", 0.27)
			_haz.material = m
			_haz.modulate.a = 0.0
			add_child(_haz)
		alt = base
		sync_pos()

	## ¿Está Hal en la luz? Manda lo que se ve en pantalla: la profundidad no cuenta.
	func dentro(h: Actor) -> bool:
		if absf(h.wx - wx) > SEMI:
			return false
		var y: float = Actor.screen_y(h.wz, h.alt + CUERPO)
		return y < Actor.screen_y(wz, base) + MARGEN and y > Actor.screen_y(wz, base + ALTO) - MARGEN

	func _process(delta: float) -> void:
		_t += delta
		_luz = move_toward(_luz, {"gris": 0.0, "lista": 1.0, "carga": 1.0, "hecha": 0.16}[estado], delta * 2.6)
		if _haz != null:
			_haz.modulate.a = _luz * (0.85 + 0.1 * sin(_t * 5.0) + 0.9 * carga * float(estado == "carga"))
		sync_pos()

	func _draw() -> void:
		var c: Color = APAGADA.lerp(VERDE, _luz)
		var s: float = maxf(depth_scale(), 0.01)
		# emisor: mástil hasta el suelo si está en alto, y plato
		var suelo: float = base / s
		if suelo > 4.0:
			draw_rect(Rect2(-20, 0, 40, suelo), Color("#1b222e"))
			draw_rect(Rect2(-20, 0, 7, suelo), Color("#3a4557"))
			for i in int(suelo / 62.0):
				draw_line(Vector2(-20, 34.0 + i * 62.0), Vector2(20, 34.0 + i * 62.0), Color(0, 0, 0, 0.5), 5.0)
		draw_set_transform(Vector2(0, suelo), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 72.0, Color(0, 0.02, 0.03, 0.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2(0, 24), SEMI + 16.0, Color("#1b222e"))
		draw_circle(Vector2.ZERO, SEMI + 16.0, Color("#465267"))
		draw_circle(Vector2.ZERO, SEMI, Color("#0d1218").lerp(Color(VERDE, 1.0), 0.35 * _luz))
		draw_arc(Vector2.ZERO, SEMI, 0.0, TAU, 48, c, 7.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# zona de entrada: dos bordes que dicen dónde empieza y dónde acaba
		var a: float = 0.22 + 0.6 * _luz if estado != "hecha" else 0.14
		if _haz == null:
			draw_rect(Rect2(-SEMI, -ALTO, SEMI * 2.0, ALTO), Color(c, 0.2 * _luz))
		for lado: float in [-1.0, 1.0]:
			var x: float = lado * SEMI
			draw_polyline_colors(PackedVector2Array([Vector2(x, 0), Vector2(x, -ALTO * 0.7), Vector2(x, -ALTO)]),
				PackedColorArray([Color(c, a), Color(c, a * 0.8), Color(c, 0.0)]), 4.0, true)
		if estado == "carga":
			# el aro sube con la carga
			var y: float = -ALTO * carga
			draw_set_transform(Vector2(0, y), 0.0, Vector2(1.0, 0.26))
			draw_arc(Vector2.ZERO, SEMI, 0.0, TAU, 48, Color(0.92, 1.0, 0.95), 12.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if estado == "lista" or estado == "carga":
			_rumbo(s)

	## Galones sobre la trayectoria real y aro en el punto de salida.
	func _rumbo(s: float) -> void:
		var a := Vector2(wx, base + ALTO * 0.3)
		var loc := func(p: Vector2) -> Vector2: return Vector2(p.x - wx, base - p.y - CUERPO) / s
		var n: int = maxi(5, int(a.distance_to(salida) / 95.0))
		for i in n:
			var k: float = (float(i) + fposmod(_t * 1.6, 1.0)) / n
			if k < 0.1:
				continue
			var p: Vector2 = loc.call(Impulso.curva(a, salida, k))
			var d: Vector2 = ((loc.call(Impulso.curva(a, salida, minf(1.0, k + 0.02))) as Vector2) - (loc.call(Impulso.curva(a, salida, maxf(0.0, k - 0.02))) as Vector2)).normalized()
			var o: Vector2 = d.orthogonal()
			draw_polyline(PackedVector2Array([p - d * 13.0 + o * 15.0, p, p - d * 13.0 - o * 15.0]), Color(VERDE, 0.85 * _luz * sin(PI * k)), 6.0, true)
		var f: Vector2 = loc.call(salida)
		var r: float = (64.0 if ultima else 44.0) + 4.0 * sin(_t * 4.0)
		draw_set_transform(f, 0.0, Vector2(0.42, 1.0))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(VERDE, 0.8 * _luz), 6.0, true)
		if ultima:
			draw_arc(Vector2.ZERO, r + 20.0, 0.0, TAU, 40, Color(VERDE, 0.45 * _luz), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Cortina de cierre: de la acera al cielo, para que nadie busque cómo pasar por arriba.
## Está en `level.walls`: frena a Hal en seco, sin daño ni rebote.
class Cortina extends Actor:
	const ALTURA := 1500.0
	var dead: bool = false                 # lo mira `LevelBase.clamp_walls`
	var solida: bool = true
	var _paso: float = 0.0                 # hueco que abre el lanzamiento
	var _golpe: float = 0.0
	var _cae: float = 1.0
	var _t: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		wz = 0.0
		sync_pos()

	## Cae del cielo (para cerrar el paso a la vista del jugador).
	func cae() -> void:
		_cae = 0.0

	func cruza() -> void:
		_paso = 1.0

	func _process(delta: float) -> void:
		_t += delta
		_paso = maxf(0.0, _paso - delta * 1.1)
		_golpe = maxf(0.0, _golpe - delta * 1.6)
		_cae = minf(1.0, _cae + delta * 3.2)
		var h: Hal = level.hal
		if solida and _golpe <= 0.0 and h.state == "free" and absf(absf(h.wx - wx) - 48.0) < 1.0 and Input.is_action_pressed("move_right" if h.wx < wx else "move_left"):
			_golpe = 1.0
			level.burst("guard", wx, h.wz, h.alt + CUERPO, CIERRE, 0.7)
			Sfx.play("block", -12.0, 0.05, 0.7)
		sync_pos()

	func _draw() -> void:
		var a: float = (0.8 + 0.12 * sin(_t * 3.0)) * (1.0 - 0.75 * _paso)
		var s: float = maxf(depth_scale(), 0.01)
		var abajo: float = DEPTH / s
		var y0: float = -ALTURA
		var y1: float = lerpf(-ALTURA, abajo, _cae)
		RigBase.mancha(self, Vector2(0, abajo - 60.0), 120.0, Color(CIERRE, 0.2 * a))
		draw_rect(Rect2(-26, y0, 52, y1 - y0), Color(CIERRE, (0.12 + 0.3 * _golpe) * a))
		for k in 5:
			var x: float = -24.0 + k * 12.0
			draw_line(Vector2(x, y0), Vector2(x, y1), Color(CIERRE, (0.75 if k % 4 == 0 else 0.3) * a), 3.0 if k % 4 == 0 else 2.0)
		# barras que bajan: se lee como una persiana cerrada, no como una puerta
		var paso: float = 74.0
		var i0: float = fposmod(_t * 60.0, paso)
		var y: float = y0 + i0
		while y < y1:
			draw_line(Vector2(-24, y), Vector2(24, y), Color(1.0, 0.72, 0.7, 0.55 * a), 5.0)
			y += paso
		# zócalo en la calzada, de la acera a la cámara
		draw_rect(Rect2(-34, 0, 68, abajo), Color(0.05, 0.05, 0.07, 0.75))
		draw_rect(Rect2(-34, 0, 5, abajo), Color(CIERRE, 0.8 * a))
		draw_rect(Rect2(29, 0, 5, abajo), Color(CIERRE, 0.8 * a))
