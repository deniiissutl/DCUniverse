class_name Vigilancia
extends RefCounted
## Sistema de VIGILANCIA: infiltración sin combate (nació en el Capítulo 6).
## Una `Red` junta los ojos de una zona. Lo que ve cada ojo es exactamente su haz de luz en
## pantalla. Mientras alguno ve a Hal sube la sospecha; fuera de su vista, baja. Llena, salta
## la alarma (`on_alarma`) y el nivel decide qué pasa (lo normal: volver al último punto).
##   camara    gira entre dos ángulos · se apaga con un golpe o con el gancho
##   sensor    cortina de luz que se enciende y se apaga · se cruza a tiempo o se apaga
##   patrulla  soldado con linterna · por la espalda queda contenido, sin herirlo; de frente
##             da el aviso. Si un compañero lo encuentra, lo suelta
##   dron      va y viene con un foco hacia abajo
## Con `red.ruido` > 0, apagar algo a golpes (PUÑO, CAÑÓN o PROPULSOR) se oye: sube la sospecha.
## La ESPADA y el gancho no hacen ruido.
## El gancho sale solo con el golpe fuerte (clic derecho o K): los ojos tienen `pide_gancho`.

const AMBAR := Color(1.0, 0.74, 0.36)
const ROJO := Color(1.0, 0.24, 0.2)
const VERDE := Color(0.5, 1.0, 0.7)
## Construcciones que se oyen (índices de `Hal.construct`).
const RUIDOSAS := [0, 3, 5]
const FRIO := Color(1.3, 1.42, 1.65)   # luz fría de la ciudad sobre el uniforme de Korugar


static func red(level: ChapterBase) -> Red:
	var r := Red.new()
	r.level = level
	r.z_index = 3900
	level.world.add_child(r)
	level._decor.append(r)  # clear_stage lo libera al cambiar de fase
	return r


class Red extends Node2D:
	const BAJA := 0.32              # sospecha que se pierde por segundo fuera de la vista
	var level: ChapterBase
	var ojos: Array = []
	var sospecha: float = 0.0
	var alarmas: int = 0
	var activa: bool = true
	var tolerancia: float = 1.0     # >1: tarda más en descubrir a Hal
	var on_alarma: Callable = Callable()
	var on_apagado: Callable = Callable()   # (ojo)
	var ruido: float = 0.0          # sospecha que levanta cada golpe ruidoso (0 = no se oyen)
	var on_ruido: Callable = Callable()
	var otros: Callable = Callable()        # () -> Array de Actor que también delatan si los ven
	var _gracia: float = 1.0
	var _t: float = 0.0
	var _aviso: bool = false

	func camara(x: float, z: float, a: float, desde: float, hasta: float, giro: float = 4.4, alcance: float = 620.0) -> Camara:
		var c := Camara.new()
		c.desde = desde
		c.hasta = hasta
		c.giro = giro
		c.alcance = alcance
		_pon(c, x, z, a)
		return c

	## Cortina entre las alturas `a0` y `a1`; `encendida` y `apagada`, en segundos.
	func sensor(x: float, a0: float, a1: float, encendida: float = 1.8, apagada: float = 1.5, desfase: float = 0.0) -> Sensor:
		var s := Sensor.new()
		s.bajo = a0
		s.encendida = encendida
		s.apagada = apagada
		s.reloj = desfase
		_pon(s, x, 60.0, a1)
		return s

	func patrulla(x0: float, x1: float, z: float, vel: float = 120.0, pausa: float = 1.6) -> Patrulla:
		var p := Patrulla.new()
		p.x0 = x0
		p.x1 = x1
		p.vel = vel
		p.pausa = pausa
		_pon(p, x0, z, 0.0)
		return p

	func dron(x0: float, x1: float, z: float, a: float, vel: float = 170.0) -> Dron:
		var d := Dron.new()
		d.x0 = x0
		d.x1 = x1
		d.vel = vel
		_pon(d, x0, z, a)
		return d

	func _pon(o: Ojo, x: float, z: float, a: float) -> void:
		o.level = level
		o.red = self
		o.wx = x
		o.wz = z
		o.alt = a
		level.world.add_child(o)
		level._decor.append(o)
		level.targets.append(o)
		ojos.append(o)

	func en_pausa() -> bool:
		return not activa or level.cine.active or level._blacking or level.hal.state in ["dead", "cutscene"]

	func apagados() -> int:
		var n: int = 0
		for o: Variant in ojos:
			if is_instance_valid(o) and (o as Ojo).apagado:
				n += 1
		return n

	## Algo llama la atención sin que un haz toque a Hal (cruzar un sensor, golpear de frente).
	func sospechar(k: float) -> void:
		if not en_pausa() and _gracia <= 0.0:
			sospecha = minf(1.0, sospecha + k)

	## Un golpe contra algo vigilado: según con qué, se oye.
	func suena(info: Dictionary) -> void:
		if ruido <= 0.0 or int(info.get("c", -1)) not in RUIDOSAS or en_pausa():
			return
		sospechar(ruido)
		if on_ruido.is_valid():
			on_ruido.call()

	## Tras una alarma: sospecha a cero y las rondas vuelven a empezar. Lo apagado, apagado queda.
	func reinicia() -> void:
		sospecha = 0.0
		_gracia = 1.4
		_aviso = false
		for o: Variant in ojos:
			if is_instance_valid(o):
				(o as Ojo).reinicia()

	func _process(delta: float) -> void:
		_t += delta
		_gracia = maxf(0.0, _gracia - delta)
		var visto: float = 0.0
		var pausa: bool = en_pausa()
		var acompanan: Array = otros.call() if otros.is_valid() and not pausa else []
		for v: Variant in ojos:
			if not is_instance_valid(v):
				continue
			var o: Ojo = v
			var k: float = 0.0 if pausa or o.apagado else o.ve(level.hal)
			if not pausa and not o.apagado:
				for a: Actor in acompanan:
					k = maxf(k, o.ve(a) * 0.8)   # dudan un poco más que con un Green Lantern
			o.viendo = k > 0.0
			visto = maxf(visto, k)
		if visto > 0.0 and _gracia <= 0.0:
			# de cerca descubren a Hal en poco más de un segundo; en el borde del haz, en más de dos
			sospecha = minf(1.0, sospecha + delta * visto * (0.62 + 0.13 * Game.diff()) / tolerancia)
			if not _aviso:
				_aviso = true
				Sfx.play("ui_move", -4.0, 0.0, 0.6)
		elif not pausa and sospecha < 1.0:
			# con el ojo lleno no baja: cruzar sensores o golpear de frente también da la alarma
			sospecha = maxf(0.0, sospecha - BAJA * delta)
			if sospecha <= 0.0:
				_aviso = false
		if sospecha >= 1.0 and not pausa:
			alarmas += 1
			sospecha = 0.0
			_gracia = 2.0
			if on_alarma.is_valid():
				on_alarma.call()
		position = Vector2(level.hal.wx, Actor.screen_y(level.hal.wz, level.hal.alt) - 236.0)
		queue_redraw()

	## Ojo sobre Hal: se llena con la sospecha. Sin sospecha no hay nada en pantalla.
	func _draw() -> void:
		if sospecha <= 0.01:
			return
		var c: Color = AMBAR.lerp(ROJO, clampf(sospecha * 1.3 - 0.3, 0.0, 1.0))
		var a: float = clampf(sospecha * 5.0, 0.0, 1.0)
		var borde := PackedVector2Array()
		for i in 25:
			var k: float = float(i) / 24.0
			borde.append(Vector2(lerpf(-30.0, 30.0, k), -sin(k * PI) * 17.0))
		for i in range(23, 0, -1):
			var k2: float = float(i) / 24.0
			borde.append(Vector2(lerpf(-30.0, 30.0, k2), sin(k2 * PI) * 17.0))
		draw_colored_polygon(borde, Color(0.03, 0.02, 0.03, 0.72 * a))
		borde.append(borde[0])
		draw_polyline(borde, Color(c, a), 3.0, true)
		draw_circle(Vector2.ZERO, 4.0 + 10.0 * sospecha, Color(c, a))
		draw_arc(Vector2.ZERO, 40.0, -PI * 0.5, -PI * 0.5 + TAU * sospecha, 40, Color(c, a * 0.9), 4.0, true)


## Base: un haz con vértice en `foco()`, dirección `rumbo` y semiángulo `apertura`, en pantalla.
class Ojo extends Actor:
	const CUERPO := 90.0            # centro del cuerpo de Hal sobre sus pies
	const TALLA := 46.0             # asomar un brazo no cuenta; asomar el torso, sí
	var red: Red
	var rumbo: float = PI * 0.5
	var apertura: float = 0.3
	var alcance: float = 600.0
	var apagado: bool = false
	var viendo: bool = false
	var flash: float = 0.0
	var _luz: float = 1.0
	var _t: float = 0.0

	func _ready() -> void:
		sync_pos()

	func foco() -> Vector2:
		return Vector2(wx, Actor.screen_y(wz, alt))

	## 0 = no ve a Hal; hasta 1, más claro cuanto más cerca.
	func ve(h: Actor) -> float:
		var d: Vector2 = Vector2(h.wx, Actor.screen_y(h.wz, h.alt + CUERPO)) - foco()
		var dist: float = d.length()
		if dist > alcance or dist < 1.0:
			return 0.0
		if absf(angle_difference(rumbo, d.angle())) > apertura + atan(TALLA * 0.5 / dist):
			return 0.0
		return lerpf(1.0, 0.45, dist / alcance)

	func is_target() -> bool:
		return not apagado

	func pide_gancho() -> bool:
		return not apagado

	func take_hit(info: Dictionary) -> bool:
		if apagado:
			return false
		red.suena(info)
		apaga()
		return true

	func pulled(_por: Actor) -> void:
		apaga()

	func apaga() -> void:
		if apagado:
			return
		apagado = true
		viendo = false
		flash = 1.0
		level.burst("spark", wx, wz, alt, VERDE, 1.1)
		Sfx.play("ui_ok", -6.0, 0.0, 0.7)
		level.add_score("constructs", 60)
		if red.on_apagado.is_valid():
			red.on_apagado.call(self)

	func reinicia() -> void:
		viendo = false

	func _mueve(_delta: float) -> void:
		pass

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 3.0)
		_luz = move_toward(_luz, 0.0 if apagado else 1.0, delta * 3.0)
		if not red.en_pausa():
			_mueve(delta)
		position = Vector2(wx, Actor.screen_y(wz, alt))
		var s: float = depth_scale()
		scale = Vector2(s, s)
		z_index = clampi(int(wz) + 10, -100, 4000)
		if Hub.a_la_vista(self, wx, 1500.0):
			queue_redraw()

	## El haz, en unidades de pantalla (la escala del actor no lo encoge).
	func _haz() -> void:
		if _luz <= 0.01:
			return
		var c: Color = AMBAR
		if viendo:
			c = AMBAR.lerp(ROJO, clampf(0.35 + red.sospecha, 0.0, 1.0))
		draw_set_transform((foco() - position) / scale, 0.0, Vector2.ONE / scale)
		var pts := PackedVector2Array([Vector2.ZERO])
		var cols := PackedColorArray([Color(c, 0.42 * _luz)])
		for i in 11:
			pts.append(Vector2.from_angle(rumbo + lerpf(-apertura, apertura, i / 10.0)) * alcance)
			cols.append(Color(c, 0.035 * _luz))
		draw_polygon(pts, cols)
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2.ZERO, Vector2.from_angle(rumbo + apertura * s) * alcance, Color(c, (0.5 if viendo else 0.24) * _luz), 2.0, true)
		RigBase.mancha(self, Vector2.ZERO, 26.0, Color(c, 0.7 * _luz))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Cámara en un soporte de pared. Se detiene un momento en cada extremo del barrido.
class Camara extends Ojo:
	var desde: float = 1.0
	var hasta: float = 2.1
	var giro: float = 4.4           # segundos de ida
	var _reloj: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		rumbo = desde
		_reloj = fposmod(wx * 0.0021, 1.0) * giro
		super()

	func box() -> Array:
		return [wx - 46.0, wx + 46.0, wz, 150.0, alt - 50.0, alt + 50.0]

	func _mueve(delta: float) -> void:
		# al ver a Hal se queda clavada mientras decide
		if apagado or viendo:
			return
		_reloj += delta
		rumbo = lerpf(desde, hasta, smoothstep(0.12, 0.88, pingpong(_reloj / giro, 1.0)))

	func _draw() -> void:
		_haz()
		draw_line(Vector2(0, -64), Vector2(0, -14), Color(0.17, 0.19, 0.23), 12.0)
		draw_line(Vector2(-3, -64), Vector2(-3, -14), Color(0.42, 0.47, 0.55, 0.6), 2.0)
		draw_rect(Rect2(-30, -76, 60, 14), Color(0.12, 0.135, 0.165))
		# apagada, la cabeza cuelga
		draw_set_transform(Vector2.ZERO, lerp_angle(PI * 0.5, rumbo, _luz), Vector2.ONE)
		var cuerpo := PackedVector2Array([Vector2(-34, -17), Vector2(24, -17), Vector2(36, -11), Vector2(36, 11), Vector2(24, 17), Vector2(-34, 17)])
		draw_polygon(cuerpo, PackedColorArray([Color("#171a21"), Color("#2b303b"), Color("#3a414f"), Color("#262b35"), Color("#171a21"), Color("#101218")]))
		draw_polyline(cuerpo, Color(0.55, 0.62, 0.72, 0.5), 2.0, true)
		draw_rect(Rect2(34, -9, 8, 18), Color(0.05, 0.05, 0.07))
		draw_circle(Vector2(38, 0), 6.0, Color(ROJO if viendo else AMBAR, 0.25 + 0.75 * _luz))
		draw_circle(Vector2(-26, -10), 2.6, Color(ROJO, 0.9 * _luz * float(fmod(_t, 1.4) < 0.7)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if flash > 0.0:
			RigBase.mancha(self, Vector2.ZERO, 70.0 * flash, Color(VERDE, 0.6 * flash))


## Cortina de luz. El emisor cuelga en `alt`; la luz llega hasta `bajo`.
class Sensor extends Ojo:
	const AVISA := 0.55             # parpadeo antes de encenderse
	var bajo: float = 0.0
	var encendida: float = 1.8
	var apagada: float = 1.5
	var reloj: float = 0.0
	var _px: Dictionary = {}        # actor -> x del fotograma anterior

	func _ready() -> void:
		draw_shadow = false
		super()

	func box() -> Array:
		return [wx - 44.0, wx + 44.0, wz, 160.0, alt - 60.0, alt + 40.0]

	func luce() -> bool:
		return not apagado and fposmod(reloj, encendida + apagada) < encendida

	func _avisa() -> bool:
		return not apagado and fposmod(reloj, encendida + apagada) > encendida + apagada - AVISA

	func ve(h: Actor) -> float:
		var antes: float = _px.get(h.get_instance_id(), INF)
		_px[h.get_instance_id()] = h.wx
		if not luce() or h.alt > alt or h.alt + 170.0 < bajo:
			return 0.0
		# cruzar deprisa también cuenta: entre dos fotogramas ha pasado al otro lado
		# (un salto mayor es un cambio de sitio, no un cruce)
		if absf(h.wx - antes) < 400.0 and signf(antes - wx) != signf(h.wx - wx):
			red.sospechar(0.5)
			level.burst("spark", wx, h.wz, h.alt + 90.0, ROJO, 1.0)
			Sfx.play("hurt", -8.0, 0.0, 1.4)
			return 1.0
		return 1.0 if absf(h.wx - wx) < 30.0 else 0.0

	func _mueve(delta: float) -> void:
		reloj += delta

	func _draw() -> void:
		var largo: float = (alt - bajo) / scale.x
		draw_rect(Rect2(-34, -40, 68, 40), Color("#1b1f27"))
		draw_rect(Rect2(-34, -40, 68, 40), Color(0.5, 0.57, 0.68, 0.45), false, 2.0)
		draw_rect(Rect2(-22, -10, 44, 8), Color(ROJO if luce() else AMBAR, 0.2 + 0.7 * _luz))
		draw_rect(Rect2(-34, largo - 6.0, 68, 12), Color("#1b1f27"))
		if luce():
			draw_rect(Rect2(-26, 0, 52, largo), Color(ROJO, 0.10 * _luz))
			for i in 5:
				var x: float = -24.0 + i * 12.0
				draw_line(Vector2(x, 0), Vector2(x, largo), Color(ROJO, (0.55 + 0.25 * sin(_t * 9.0 + i * 1.7)) * _luz), 2.0)
		elif _avisa() and fmod(_t, 0.16) < 0.09:
			draw_line(Vector2.ZERO, Vector2(0, largo), Color(AMBAR, 0.7), 2.0)


## Dron con foco hacia abajo.
class Dron extends Ojo:
	var x0: float = 0.0
	var x1: float = 600.0
	var vel: float = 170.0
	var _dir: int = 1
	var _base: float = 0.0
	var _espera: float = 0.0
	var _incl: float = 0.0          # solo aspecto

	func _ready() -> void:
		apertura = 0.36
		alcance = 640.0
		shadow_r = 26.0
		_base = alt
		super()

	func box() -> Array:
		return [wx - 48.0, wx + 48.0, wz, 120.0, alt - 44.0, alt + 44.0]

	func reinicia() -> void:
		super()
		if not apagado:
			wx = x0
			_dir = 1

	func _mueve(delta: float) -> void:
		var hacia: float = 0.0 if viendo or _espera > 0.0 else 0.13 * _dir
		_incl = lerpf(_incl, 0.4 if apagado else hacia, minf(1.0, delta * 5.0))
		if apagado:
			alt = maxf(18.0, alt - 520.0 * delta)
			return
		alt = _base + sin(_t * 1.7) * 9.0
		if viendo:
			return
		_espera = maxf(0.0, _espera - delta)
		if _espera > 0.0:
			return
		wx += vel * _dir * delta
		if (_dir > 0 and wx >= x1) or (_dir < 0 and wx <= x0):
			wx = clampf(wx, x0, x1)
			_dir = -_dir
			_espera = 0.9

	func _draw() -> void:
		super()
		_haz()
		DronKorugar.vigilancia(self, _incl, rumbo, ROJO if viendo else AMBAR, _luz, flash, _t)


## Soldado de ronda con linterna.
##   ronda · alerta (ve a Hal) · contenido (celda de luz) · rescata (suelta a un compañero)
class Patrulla extends Ojo:
	const SOLTAR := 2.6
	var x0: float = 0.0
	var x1: float = 600.0
	var vel: float = 120.0
	var pausa: float = 1.6
	var facing: int = 1
	var estado: String = "ronda"
	var rig: SoldierRig
	var tinte: Color = FRIO
	var rescates: int = 0
	var _espera: float = 0.0
	var _paso: float = 0.0
	var _con: Patrulla = null
	var _suelta: float = 0.0

	func _ready() -> void:
		apertura = 0.27
		alcance = 560.0
		shadow_r = 38.0
		rumbo = 0.05
		rig = SoldierRig.new()
		rig.uniforme_korugar()
		rig.size_mul = 1.1
		rig.modulate = tinte
		add_child(rig)
		rig.set_pose(Enemy.POSES["idle"], 100.0)
		rig.snap_pose()
		super()

	func box() -> Array:
		return [wx - 32.0, wx + 32.0, wz, 60.0, alt, alt + 185.0]

	func foco() -> Vector2:
		return Vector2(wx + facing * 34.0, Actor.screen_y(wz, alt + 118.0))

	func _de_frente() -> bool:
		return signf(level.hal.wx - wx) == float(facing)

	## Por la espalda queda contenido; de frente se cubre y da el aviso.
	func take_hit(info: Dictionary) -> bool:
		if apagado:
			return false
		red.suena(info)
		_recibe()
		return true

	func pulled(_por: Actor) -> void:
		if not apagado:
			_recibe()

	func _recibe() -> void:
		if not _de_frente():
			apaga()
			return
		flash = 1.0
		level.burst("guard", wx + facing * 36.0, wz, 120.0, AMBAR, 0.8)
		Sfx.play("block", -5.0, 0.05)
		red.sospechar(0.4)

	func apaga() -> void:
		if apagado:
			return
		super()
		estado = "contenido"
		_con = null
		rig.surrender = true
		Sfx.play("construct", -6.0, 0.0, 0.7)
		level.add_score("combat", 200)

	func libera() -> void:
		apagado = false
		estado = "ronda"
		rig.surrender = false
		_espera = 1.2

	func reinicia() -> void:
		super()
		if not apagado:
			estado = "ronda"
			wx = x0
			facing = 1
			_con = null
			_espera = 0.4

	## ¿Tiene delante a un compañero encerrado?
	func _ve_compa() -> Patrulla:
		for v: Variant in red.ojos:
			if not is_instance_valid(v) or not v is Patrulla or v == self:
				continue
			var p: Patrulla = v
			var d: float = (p.wx - wx) * facing
			if p.estado == "contenido" and d > 0.0 and d < alcance and absf(p.wz - wz) < 120.0:
				return p
		return null

	func _mueve(delta: float) -> void:
		match estado:
			"contenido":
				rig.set_pose(Enemy.POSES["surrender"], 6.0)
			"rescata":
				_rescata(delta)
			_:
				if viendo:
					estado = "alerta"
					rig.set_pose(Enemy.POSES["aim"], 12.0)
				elif estado == "alerta":
					estado = "ronda"
					_espera = 0.7
				else:
					_ronda(delta)
		rumbo = 0.05 if facing > 0 else PI - 0.05

	func _rescata(delta: float) -> void:
		if not is_instance_valid(_con) or _con.estado != "contenido":
			estado = "ronda"
		elif absf(_con.wx - wx) > 70.0:
			_anda(_con.wx, 190.0, delta)
		else:
			_suelta += delta
			rig.set_pose(ChapterBase.ACTS["push"], 8.0)
			if _suelta >= SOLTAR:
				_con.libera()
				rescates += 1
				estado = "ronda"

	func _ronda(delta: float) -> void:
		_con = _ve_compa()
		if _con != null:
			estado = "rescata"
			_suelta = 0.0
			level.say_once("compa", "SOLDADO", "¡Aquí! ¡Han retenido a uno de los nuestros!", 2.4)
			return
		_espera = maxf(0.0, _espera - delta)
		if _espera > 0.0:
			rig.set_pose(Enemy.POSES["idle"], 8.0)
			return
		var meta: float = x1 if facing > 0 else x0
		if absf(meta - wx) < 6.0:
			facing = -facing
			_espera = pausa
			return
		_anda(meta, vel, delta)

	func _anda(x: float, v: float, delta: float) -> void:
		facing = 1 if x > wx else -1
		wx = move_toward(wx, x, v * delta)
		_paso += delta * (4.5 + v / 60.0)
		var s: float = sin(_paso)
		var p: Dictionary = (Enemy.POSES["idle"] as Dictionary).duplicate()
		p["l_hip"] = -s * 0.42
		p["r_hip"] = s * 0.42
		p["l_knee"] = 0.2 + maxf(0.0, s) * 0.65
		p["r_knee"] = 0.2 + maxf(0.0, -s) * 0.65
		rig.set_pose(p, 14.0)

	func _process(delta: float) -> void:
		super(delta)
		rig.facing = facing
		rig.modulate = tinte.lerp(Color(1.7, 1.7, 1.7), flash)

	func _draw() -> void:
		super()
		if estado == "contenido":
			RigBase.mancha(self, Vector2(0, -100), 120.0, Color(VERDE, 0.20 + 0.04 * sin(_t * 2.4)))
			draw_set_transform(Vector2(0, -98), 0.0, Vector2(0.72, 1.0))
			draw_arc(Vector2.ZERO, 122.0, 0.0, TAU, 48, Color(VERDE, 0.75), 4.0, true)
			draw_arc(Vector2.ZERO, 114.0, _t * 0.7, _t * 0.7 + 1.3, 20, Color(0.92, 1.0, 0.95, 0.8), 3.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		_haz()
		if estado == "rescata" and _suelta > 0.0:
			draw_arc(Vector2(0, -232), 18.0, -PI * 0.5, -PI * 0.5 + TAU * _suelta / SOLTAR, 28, AMBAR, 5.0, true)
