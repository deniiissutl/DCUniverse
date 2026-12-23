class_name ConstructFx
extends Actor
## Construcción de luz verde del anillo (forma sólida translúcida con borde
## brillante). Tipos: fist, hammer, blade, lance, shield, bash, cannon,
## platform, hook, jet, y los impactos imp_golpe, imp_corte, imp_escudo.
## Las que siguen a Hal usan «follow».
##
## Ranuras de arte: si existe `assets/art/constructos/<ranura>.png` se dibuja esa imagen
## (pivote y tamaño en el mundo según ARTE) en lugar de la forma vectorial, sin tocar la
## lógica, los tiempos ni las cajas de golpe. Prompts de cada PNG: docs/PROMPTS_CONSTRUCTOS.md;
## la imagen generada se pasa a su ranura con `herramientas/constructos_png.py`.

const FILL := Color(0.25, 1.0, 0.45, 0.32)
const EDGE := Color(0.62, 1.0, 0.74, 0.95)
const CORE := Color(0.85, 1.0, 0.9, 0.9)
const ARTE_DIR := "res://assets/art/constructos/%s.png"
## Ranuras de arte: pivote (fracción del PNG que cae en el punto de anclaje). El giro y la
## caja que ocupa lo pone cada constructo al dibujarse (ver `_draw`); la imagen conserva su
## proporción dentro de esa caja salvo las de ESTIRAR, que la llenan entera.
const ARTE := {
	# armas empuñadas (v2): pivote en el punto de agarre, que se coloca en la mano del anillo
	"puno": Vector2(0.72, 0.47),        # puño con cola de energía: centro del puño (la cola va detrás)
	"martillo": Vector2(0.17, 0.5),     # mango horizontal: anillo de agarre (cabeza al 86 %)
	"espada": Vector2(0.17, 0.5),       # hoja horizontal: empuñadura entre pomo y guarda (punta al 98 %)
	"lanza": Vector2(0.10, 0.383),      # lanza horizontal: final del asta (eje del asta al 38 % del alto)
	"escudo": Vector2(0.5, 0.81),       # cúpula: centro de la elipse de su base (apoya en los pies)
	"esfera": Vector2(0.5, 0.5),        # escudo en vuelo: centro de la esfera
	"embestida": Vector2(0.5, 0.5),     # muro-ariete vertical
	"canon": Vector2(0.10, 0.5),        # cañón horizontal: collar de la culata (boca al 95 %)
	"plataforma": Vector2(0.5, 0.45),   # losa en 2.5D: pivote en el centro de la cara de arriba
	"gancho": Vector2(0.08, 0.5),       # garra mirando a la derecha: pivote en el casquillo
	"propulsor": Vector2(0.5, 0.5),     # reactor envolvente
	"impacto_golpe": Vector2(0.5, 0.5),
	"impacto_corte": Vector2(0.5, 0.5),
	"impacto_escudo": Vector2(0.5, 0.5),
	# efectos de apoyo
	"estela_espada": Vector2(0.464, 0.254), # centro de curvatura del tajo (radio 0,314 anchos, parte gruesa a 170°)
	"estela_puno": Vector2(0.93, 0.53),     # cabeza de la estela: va pegada a la espalda del puño
	"disparo_ligero": Vector2(0.9, 0.47),   # cabeza del rayo (la cola queda detrás)
	"disparo_fuerte": Vector2(0.56, 0.5),   # centro de la esfera
	"fogonazo": Vector2(0.31, 0.55),        # núcleo del destello: en la boca del cañón
	"carga_canon": Vector2(0.5, 0.5),       # remolino centrado en la boca
	"onda_suelo": Vector2(0.5, 0.53),       # centro de la elipse de la onda
}
## Estela de la espada: radio del arco (en anchos del PNG) y ángulo de su parte gruesa.
const ESTELA_R := 0.314
const ESTELA_FRENTE := 2.967
## Cúpula: semiancho de la elipse de la base (en anchos del PNG / 2) y su aplastamiento.
const ESCUDO_BASE := 0.947
const ESCUDO_APLASTA := 0.233
## Esfera: diámetro del borde (en anchos del PNG).
const ESFERA_BORDE := 0.9
## Ranuras que se estiran a la caja (la plataforma tiene que cubrir su huella de colisión).
const ESTIRAR := ["plataforma"]
## Fuerza las formas vectoriales (comparativas y pruebas: ejecutor con sin_arte=1).
static var solo_vector := false
## Opacidad propia de las que envuelven a Hal (que se le vea dentro).
const ALFA_ARTE := {"propulsor": 0.55, "escudo": 0.72, "esfera": 0.72}

var kind: String = "fist"
## Escudo: 0 = cúpula apoyada en el suelo, 1 = esfera completa en vuelo.
var esfera: float = -1.0
var t: float = 0.0
var life: float = 0.25
var facing: int = 1
var follow: Node2D = null
var off := Vector2.ZERO       # (x, alt) respecto a Hal
var size: float = 1.0
var target_pos := Vector2.ZERO  # gancho: punto final (local)
## gancho: objetivo enganchado (la punta lo sigue) y altura de su centro
var target: Node2D = null
var target_off: float = 0.0
## gancho: cuerda de energía simulada (Verlet) en coordenadas del mundo
const ROPE_N := 16
const HOOK_LAUNCH := 0.13
var _rope: PackedVector2Array = PackedVector2Array()
var _rope_prev: PackedVector2Array = PackedVector2Array()
var _end_w := Vector2.ZERO
var _rest: float = 0.0
var vel: float = 0.0
## plataforma: anchura en x y profundidad
var plat_w: float = 230.0
var plat_d: float = 120.0
## Quien lanza el constructo (Hal): de su rig salen el codo y la mano del anillo, que
## anclan las armas empuñadas (martillo, espada, lanza, cañón, embestida y gancho).
var emisor: Hal = null
## Codo y mano del anillo en el espacio local de dibujo (x hacia donde mira), por fotograma.
var _codo := Vector2.ZERO
var _mano := Vector2.ZERO
var _hay_brazo: bool = false
## Cañón: puntería (radianes, 0 = al frente) y momento del disparo (-1 = aún sin disparar).
var apunte: float = 0.0
var disparo_t: float = -1.0
## Espada: estela real del tajo (mano y ángulo de la hoja en los últimos fotogramas).
var _estela: Array[Vector3] = []
const ESTELA_N := 7
## Longitud del cañón en el dibujo (la boca está a esta distancia de la mano).
const CANON_L := 118.0


func _ready() -> void:
	draw_shadow = kind == "platform" or kind == "fist"
	shadow_r = 90.0 if kind == "platform" else 30.0
	if kind == "platform":
		shadow_alpha = 0.3
	elif kind == "fist":
		shadow_alpha = 0.22


func _process(delta: float) -> void:
	t += delta
	if follow != null and is_instance_valid(follow):
		var a: Actor = follow as Actor
		wx = a.wx + off.x * facing
		wz = a.wz + 1.0
		alt = a.alt + off.y
	wx += vel * facing * delta
	if t >= life:
		queue_free()
		return
	sync_pos()
	if kind == "shield":
		var vuela: float = 1.0 if Hal.escudo_esfera(alt) else 0.0
		esfera = vuela if esfera < 0.0 else move_toward(esfera, vuela, delta * 6.0)
	_leer_brazo()
	if kind == "blade" and _hay_brazo:
		_estela.push_front(Vector3(_mano.x, _mano.y, (_mano - _codo).angle()))
		if _estela.size() > ESTELA_N:
			_estela.pop_back()
	if kind == "hook":
		_rope_step(delta)
		queue_redraw()
	if kind == "platform":
		z_index = clampi(int(wz - plat_d * 0.5), -100, 4000)
	elif kind.begins_with("imp_"):
		# el destello cae sobre el enemigo golpeado, que puede estar algo más al frente
		z_index = mini(z_index + 60, 4000)


## Codo y mano del anillo del emisor, pasados al espacio local de dibujo.
func _leer_brazo() -> void:
	_hay_brazo = false
	if emisor == null or not is_instance_valid(emisor) or emisor.rig == null:
		return
	var c: Vector2 = to_local(emisor.rig.joint_global("r_elbow"))
	var m: Vector2 = to_local(emisor.rig.joint_global("r_hand"))
	_codo = Vector2(c.x * facing, c.y)
	_mano = Vector2(m.x * facing, m.y)
	_hay_brazo = true


## Dirección del antebrazo del anillo (codo → mano) o `def` si no hay emisor.
func _ang_brazo(def: float) -> float:
	return (_mano - _codo).angle() if _hay_brazo else def


## Boca del cañón en coordenadas de juego (x, profundidad, altura): de ahí sale el disparo.
func boca_mundo() -> Vector3:
	_leer_brazo()
	var base: Vector2 = _mano if _hay_brazo else Vector2(20, -118)
	var p: Vector2 = base + Vector2.from_angle(apunte) * CANON_L
	var g: Vector2 = get_parent().to_local(to_global(Vector2(p.x * facing, p.y)))
	return Vector3(g.x, wz, screen_y(wz, 0.0) - g.y)


## Sombra alargada en el suelo bajo un constructo (centro x local y semiancho).
func _sombra(cx: float, ancho: float, a: float) -> void:
	var s: float = maxf(depth_scale(), 0.01)
	var lejos: float = clampf(1.0 - alt / 700.0, 0.15, 1.0)
	draw_set_transform(Vector2(cx * facing, alt / s), 0.0, Vector2(maxf(ancho, 4.0) / 40.0, 0.22))
	draw_circle(Vector2.ZERO, 40.0, Color(0.0, 0.05, 0.02, 0.28 * a * lejos))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))


## Contacto de luz en el suelo (anillo verde aplastado) para lo que apoya o golpea abajo.
func _contacto(cx: float, r: float, a: float, aplasta: float = 0.26) -> void:
	if alt > 420.0:
		return
	var s: float = maxf(depth_scale(), 0.01)
	var k0: float = clampf(1.0 - alt / 420.0, 0.0, 1.0)
	draw_set_transform(Vector2(cx * facing, alt / s), 0.0, Vector2(1.0, aplasta))
	draw_circle(Vector2.ZERO, r, Color(FILL, FILL.a * 0.6 * a * k0))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(EDGE, 0.55 * a * k0), 5.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))


func k() -> float:
	return clampf(t / life, 0.0, 1.0)


## Alfa de aparición/desaparición.
func fade() -> float:
	var a: float = clampf(t / 0.06, 0.0, 1.0)
	var rest: float = life - t
	return a * clampf(rest / 0.12, 0.0, 1.0)


func _draw() -> void:
	super()
	var a: float = fade()
	var f := float(facing)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(f, 1.0))
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	match kind:
		"fist":
			var s: float = 34.0 * size * (0.8 + 0.3 * k())
			_glow(g, Vector2(0, -s * 0.2), s * 3.0, a * 0.5)
			# estela de velocidad detrás del puño (su cabeza pegada a la espalda del puño)
			_arte("estela_puno", Vector2(-s * 0.9, 0.0), 0.0, Vector2(s * 4.2, s * 4.2), a * 0.7)
			# el PNG trae su propia cola: la caja es más ancha que el puño (el puño ocupa ~40 %)
			if _arte("puno", Vector2.ZERO, 0.0, Vector2(s * 5.4, s * 3.3), a):
				_fin()
				return
			var pts := PackedVector2Array([Vector2(-s, -s * 0.8), Vector2(s * 0.6, -s * 0.9), Vector2(s * 1.05, -s * 0.5),
				Vector2(s * 1.05, s * 0.5), Vector2(s * 0.6, s * 0.85), Vector2(-s, s * 0.8), Vector2(-s * 1.6, s * 0.45), Vector2(-s * 1.6, -s * 0.45)])
			_shape(pts, a)
			for i in 3:
				var y: float = -s * 0.45 + i * s * 0.45
				draw_line(Vector2(s * 0.2, y), Vector2(s * 1.0, y), Color(EDGE, a * 0.7), 2.5, true)
			draw_line(Vector2(-s * 0.2, -s * 0.85), Vector2(-s * 0.2, s * 0.8), Color(EDGE, a * 0.5), 2.0, true)
		"hammer":
			# martillo: el mango prolonga el antebrazo del anillo, así que la cabeza traza el
			# mismo arco que el brazo (alzar → golpe). Sin emisor, el arco de antes.
			var ang: float = _ang_brazo(lerpf(-1.9, 0.45, ease(k() * 1.6, 0.4)) if k() < 0.62 else 0.45)
			var L: float = 190.0 * size
			var hand: Vector2 = _mano if _hay_brazo else Vector2(10, -150)
			var dir := Vector2.from_angle(ang)
			var head: Vector2 = hand + dir * L
			# sombra de la cabeza en el suelo: se concentra y oscurece al bajar
			var suelo: float = alt / maxf(depth_scale(), 0.01)
			var cerca: float = clampf(1.0 - (suelo - head.y) / 300.0, 0.0, 1.0)
			_sombra(head.x, 34.0 + 46.0 * cerca, a * (0.35 + 0.65 * cerca))
			_glow(g, head, 260.0, a * 0.55)
			var n: Vector2 = dir.orthogonal()
			var hw: float = 70.0 * size
			var hl: float = 46.0 * size
			# del agarre (17 %) al centro de la cabeza (86 %) hay L: ancho del PNG = L / 0,69
			if not _arte("martillo", hand, ang, Vector2(L / 0.69, L), a):
				draw_line(hand, head, Color(EDGE, a), 10.0, true)
				_shape(PackedVector2Array([head + n * hw - dir * hl * 0.5, head + n * hw + dir * hl * 0.5, head - n * hw + dir * hl * 0.5, head - n * hw - dir * hl * 0.5]), a)
			if k() > 0.6:
				# onda en el suelo bajo la cabeza, que se abre y se apaga
				var w: float = (k() - 0.6) / 0.4
				var sy: float = alt / maxf(depth_scale(), 0.01)
				if not _arte("onda_suelo", Vector2(head.x, sy), 0.0, Vector2(140.0 + w * 460.0, 400.0), (1.0 - w) * 0.95):
					draw_set_transform(Vector2(0, sy), 0.0, Vector2(f, 0.3))
					draw_arc(Vector2(head.x, 0), 60.0 + w * 220.0, 0, TAU, 40, Color(EDGE, (1.0 - w) * 0.8), 8.0, true)
		"blade":
			var r: float = 120.0 * size
			if _hay_brazo and not _estela.is_empty():
				_hoja(g, r, a)
				_fin()
				return
			var a0: float = lerpf(-2.0, -0.2, k())
			var pts2 := PackedVector2Array()
			for i in 9:
				var aa: float = lerpf(a0 - 1.3, a0, float(i) / 8.0)
				pts2.append(Vector2(cos(aa), sin(aa)) * r + Vector2(0, -110))
			for i in 9:
				var aa: float = lerpf(a0, a0 - 1.3, float(i) / 8.0)
				pts2.append(Vector2(cos(aa), sin(aa)) * r * 0.72 + Vector2(0, -110))
			_shape(pts2, a * 0.8)
			var tip := Vector2(cos(a0), sin(a0)) * r + Vector2(0, -110)
			# la estela del tajo sigue siendo vectorial; la hoja puede ser imagen
			if not _arte("espada", Vector2(0, -110), a0, Vector2(r / 0.81, r), a):
				draw_line(Vector2(0, -110), tip, Color(CORE, a), 5.0, true)
			_glow(g, tip, 120.0, a * 0.5)
		"lance":
			# la lanza sale del puño del anillo en la dirección del antebrazo (estocada)
			var L2: float = maxf(70.0, 300.0 * size * minf(1.0, k() * 4.0))
			var hand2: Vector2 = _mano if _hay_brazo else Vector2(10, -115)
			# estocada casi horizontal (su golpe es un carril recto): el brazo aún puede venir
			# del tajo alto, así que solo se le sigue unos grados
			var ang2: float = clampf(_ang_brazo(0.0), -0.1, 0.1)
			var dir2 := Vector2.from_angle(ang2)
			_sombra(hand2.x + dir2.x * L2 * 0.5, L2 * 0.5, a * 0.8)
			_glow(g, hand2 + dir2 * L2 * 0.5, L2 * 1.2, a * 0.4)
			# del agarre (10 %) a la punta (99 %) hay L2 + 30: ancho del PNG = (L2 + 30) / 0,89
			if not _arte("lanza", hand2, ang2, Vector2((L2 + 30.0) / 0.89, 400.0), a):
				draw_set_transform_matrix(Transform2D(0.0, Vector2(f, 1.0), 0.0, Vector2.ZERO) * Transform2D(ang2, hand2))
				_shape(PackedVector2Array([Vector2(10, -11), Vector2(L2 - 10, -3), Vector2(L2 + 30, 0), Vector2(L2 - 10, 3), Vector2(10, 11)]), a)
				draw_line(Vector2(0, -15), Vector2(0, 15), Color(EDGE, a), 6.0, true)
		"shield":
			# cúpula que envuelve a Hal entero (cabeza incluida) con la base en el suelo;
			# su tamaño es el de la zona de bloqueo (Hal.SHIELD_RX / SHIELD_RY)
			var rx: float = Hal.SHIELD_RX * size
			var ry: float = Hal.SHIELD_RY * size
			var pulse: float = 1.0 + 0.03 * sin(t * 20.0)
			if esfera > 0.0:
				# en vuelo se cierra por debajo: nace con el centro y el radio de la cúpula y se ciñe
				var r_e: float = lerpf(rx * ESCUDO_BASE, Hal.ESFERA_R * size, esfera) * pulse
				var c_e := Vector2(0, -Hal.esfera_centro(alt) * esfera)
				_glow(g, c_e, r_e * 2.6, a * esfera * 0.14)
				if not _arte("esfera", c_e, 0.0, Vector2.ONE * r_e * 2.0 / ESFERA_BORDE, a * esfera):
					draw_circle(c_e, r_e, Color(FILL, FILL.a * a * esfera * 0.7))
					draw_arc(c_e, r_e, 0.0, TAU, 48, Color(EDGE, a * esfera), 4.0, true)
				a *= 1.0 - esfera
				if a < 0.01:
					_fin()
					return
			# la cúpula apoya en el suelo: anillo de contacto bajo Hal (se apaga al volar alto)
			# mismo ancho y aplastamiento que la elipse de la base del PNG (ESCUDO_BASE / _APLASTA)
			_contacto(0.0, rx * ESCUDO_BASE * pulse, a, ESCUDO_APLASTA)
			_glow(g, Vector2(0, -ry * 0.45), rx * 2.4, a * 0.35)
			if _arte("escudo", Vector2.ZERO, 0.0, Vector2(rx * 2.0, ry * 1.04) * pulse, a):
				_fin()
				return
			var pts3 := PackedVector2Array()
			for i in 33:
				var aa: float = PI + PI * float(i) / 32.0
				pts3.append(Vector2(cos(aa) * rx, sin(aa) * ry) * pulse)
			draw_colored_polygon(pts3, Color(FILL, FILL.a * a * 0.7))
			draw_polyline(pts3, Color(EDGE, a), 4.0, true)
			for i in 6:
				var yy: float = -30.0 - i * ry / 6.5
				var hw2: float = sqrt(maxf(0.0, 1.0 - pow(yy / ry, 2.0))) * rx
				draw_line(Vector2(-hw2, yy), Vector2(hw2, yy), Color(EDGE, a * 0.25), 2.0, true)
		"bash":
			# el muro sale de la mano del anillo y avanza; su base toca el suelo
			var push: float = (_mano.x if _hay_brazo else 30.0) + 50.0 * k()
			var cy: float = _mano.y if _hay_brazo else -110.0
			_sombra(push + 6.0, 34.0, a)
			_glow(g, Vector2(push, cy), 220.0, a * 0.4)
			if not _arte("embestida", Vector2(push + 6.0, cy), 0.0, Vector2(44, 170), a):
				_shape(PackedVector2Array([Vector2(push, cy - 80), Vector2(push + 22, cy - 60), Vector2(push + 22, cy + 60), Vector2(push, cy + 80), Vector2(push - 10, cy)]), a)
		"cannon":
			_canon(g, a)
		"platform":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var hw3: float = plat_w * 0.5
			var hd: float = plat_d * 0.5
			var top := PackedVector2Array([Vector2(-hw3, -hd), Vector2(hw3, -hd), Vector2(hw3, hd), Vector2(-hw3, hd)])
			var blink: float = 1.0 if life - t > 1.2 else (0.4 + 0.6 * float(int(t * 12.0) % 2))
			if _arte("plataforma", Vector2.ZERO, 0.0, Vector2(plat_w, plat_d + 18.0), a * blink, false):
				_fin()
				return
			draw_colored_polygon(top, Color(FILL, 0.45 * a * blink))
			draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), Color(EDGE, a * blink), 4.0, true)
			draw_rect(Rect2(Vector2(-hw3, hd), Vector2(plat_w, 18)), Color(0.2, 0.9, 0.4, 0.5 * a * blink))
			for i in 4:
				var x: float = -hw3 + plat_w * (i + 0.5) / 4.0
				draw_line(Vector2(x, -hd), Vector2(x, hd), Color(EDGE, a * 0.3 * blink), 2.0)
		"hook":
			_draw_rope(g, a)
		"jet":
			_glow(g, Vector2(0, -110), 340.0, a * 0.45)
			var pts4 := PackedVector2Array() if _arte("propulsor", Vector2(-2, -115), 0.0, Vector2(345, 210), a) else PackedVector2Array([Vector2(170, -112), Vector2(60, -150), Vector2(-20, -220), Vector2(-60, -220),
				Vector2(-30, -140), Vector2(-120, -138), Vector2(-150, -170), Vector2(-175, -170), Vector2(-160, -110),
				Vector2(-175, -55), Vector2(-150, -55), Vector2(-120, -86), Vector2(-30, -84), Vector2(-60, -10),
				Vector2(-20, -10), Vector2(60, -76)])
			if not pts4.is_empty():
				_shape(pts4, a * 0.85)
			for i in 4:
				draw_line(Vector2(-175 - i * 40, -112 + randf_range(-8, 8)), Vector2(-120 - i * 40, -112), Color(EDGE, a * 0.6), 4.0, true)
		"imp_golpe", "imp_corte", "imp_escudo":
			_impacto(g, a)
	_fin()


func _fin() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Espada empuñada: la hoja prolonga el antebrazo del anillo y deja una estela con las
## posiciones reales de los últimos fotogramas (sigue al tajo de verdad, no a un arco fijo).
func _hoja(g: Texture2D, r: float, a: float) -> void:
	var ang: float = _ang_brazo(0.0)
	# estela ilustrada: arco con centro en la mano y su parte gruesa en la hoja; aparece a
	# medida que el brazo barre (sin barrido aún no hay estela que enseñar)
	var barrido: float = clampf(angle_difference(_estela[_estela.size() - 1].z, ang) / 1.1, 0.0, 1.0)
	if _arte("estela_espada", _mano, ang - ESTELA_FRENTE, Vector2(r * 1.05 / ESTELA_R, r * 20.0), a * 0.9 * barrido):
		_dibujar_hoja(g, r, a, ang)
		return
	var uv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var n: int = _estela.size()
	for i in n - 1:
		var e0: Vector3 = _estela[i]
		var e1: Vector3 = _estela[i + 1]
		var h0 := Vector2(e0.x, e0.y)
		var h1 := Vector2(e1.x, e1.y)
		var d0 := Vector2.from_angle(e0.z)
		var d1 := Vector2.from_angle(e1.z)
		var a0: float = a * 0.6 * (1.0 - float(i) / float(ESTELA_N))
		var a1: float = a * 0.6 * (1.0 - float(i + 1) / float(ESTELA_N))
		draw_primitive(PackedVector2Array([h0 + d0 * r * 0.35, h0 + d0 * r, h1 + d1 * r, h1 + d1 * r * 0.35]),
			PackedColorArray([Color(FILL, a0 * 0.5), Color(EDGE, a0), Color(EDGE, a1), Color(FILL, a1 * 0.5)]), uv)
	_dibujar_hoja(g, r, a, ang)


## La hoja de la espada desde la mano (del agarre, 17 %, a la punta, 98 %, hay r).
func _dibujar_hoja(g: Texture2D, r: float, a: float, ang: float) -> void:
	var tip: Vector2 = _mano + Vector2.from_angle(ang) * r
	if not _arte("espada", _mano, ang, Vector2(r / 0.81, r), a):
		draw_line(_mano, tip, Color(CORE, a), 5.0, true)
	_glow(g, tip, 120.0, a * 0.5)


## Cañón empuñado: culata en la mano del anillo, girado hacia el objetivo (`apunte`).
## Antes del disparo fuerte se ve la carga en la boca; al disparar retrocede y da un
## fogonazo, y el proyectil sale de la boca (ver `boca_mundo`).
func _canon(g: Texture2D, a: float) -> void:
	var f := float(facing)
	var hand: Vector2 = _mano if _hay_brazo else Vector2(20, -118)
	var dir := Vector2.from_angle(apunte)
	var desde: float = t - disparo_t
	var rec: float = 16.0 * clampf(1.0 - desde / 0.14, 0.0, 1.0) if disparo_t >= 0.0 else 0.0
	var base: Vector2 = hand - dir * rec
	var boca: Vector2 = base + dir * CANON_L
	_sombra(base.x + dir.x * CANON_L * 0.5, CANON_L * 0.5, a * 0.6)
	var carga: bool = disparo_t < 0.0 and size > 1.1
	if carga:
		var c: float = clampf(t / 0.32, 0.0, 1.0)
		_glow(g, boca, 60.0 + 170.0 * c, a * (0.3 + 0.5 * c))
	else:
		_glow(g, boca - dir * 30.0, 140.0, a * 0.5)
	# del collar de la culata (10 %) a la boca (95 %) hay CANON_L: ancho del PNG = CANON_L / 0,85
	if not _arte("canon", base, apunte, Vector2(CANON_L / 0.85, CANON_L), a):
		draw_set_transform_matrix(Transform2D(0.0, Vector2(f, 1.0), 0.0, Vector2.ZERO) * Transform2D(apunte, base))
		_shape(PackedVector2Array([Vector2(0, -18), Vector2(CANON_L - 8, -14), Vector2(CANON_L, -6), Vector2(CANON_L, 6), Vector2(CANON_L - 8, 14), Vector2(0, 18)]), a)
		draw_arc(Vector2(CANON_L, 0), 16.0, -PI * 0.5, PI * 0.5, 10, Color(CORE, a), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(f, 1.0))
	if carga and _arte("carga_canon", boca, t * 6.0, Vector2.ONE * (60.0 + 130.0 * clampf(t / 0.32, 0.0, 1.0)), a * (0.5 + 0.5 * clampf(t / 0.32, 0.0, 1.0))):
		pass
	elif disparo_t >= 0.0 and desde < 0.12 and _arte("fogonazo", boca, apunte, Vector2(1.38, 1.0) * (90.0 + 70.0 * (1.0 - desde / 0.12)) * size, a * (1.0 - desde / 0.12)):
		pass
	elif carga:
		# energía que converge en la boca mientras se carga
		var c2: float = clampf(t / 0.32, 0.0, 1.0)
		for i in 6:
			var ai: float = t * 7.0 + float(i) * TAU / 6.0
			var u: float = fposmod(t * 3.2 + float(i) * 0.17, 1.0)
			var rr: float = lerpf(80.0, 12.0, u)
			var dd := Vector2.from_angle(ai)
			draw_line(boca + dd * rr, boca + dd * rr * 0.55, Color(CORE, a * 0.8 * u), 3.0, true)
		draw_circle(boca, 5.0 + 12.0 * c2, Color(CORE, a * 0.9))
	elif disparo_t >= 0.0 and desde < 0.12:
		var fl: float = 1.0 - desde / 0.12
		_glow(g, boca, 80.0 + 240.0 * size * fl, a * fl)
		draw_circle(boca, 22.0 * size * fl, Color(1, 1, 1, a * fl))
		for i in 6:
			var aa: float = apunte + (float(i) - 2.5) * 0.32
			draw_line(boca, boca + Vector2.from_angle(aa) * (30.0 + 60.0 * (1.0 - fl)) * size, Color(CORE, a * fl), 4.0, true)


## Dibuja la ranura de arte `ranura` con su pivote en `pos`, girada `rot` y del tamaño
## `tam` (unidades del mundo, ya volteadas según `facing`). Devuelve false si no hay PNG,
## y entonces el constructo se dibuja con vectores. `voltear` = false para las piezas
## que no deben reflejarse (la plataforma).
func _arte(ranura: String, pos: Vector2, rot: float, tam: Vector2, a: float, voltear: bool = true) -> bool:
	var f: float = float(facing) if voltear else 1.0
	return pintar(self, ranura, Transform2D(0.0, Vector2(f, 1.0), 0.0, Vector2.ZERO), pos, rot, tam, a)


## Carga todas las ranuras de arte de una vez (Hal lo llama al entrar en un nivel): sin
## esto, la primera vez que sale cada constructo su PNG se cargaba en pleno dibujo y
## congelaba el juego ~0,13 s justo en el golpe.
static func precargar() -> void:
	if solo_vector:
		return
	for ranura in ARTE.keys():
		RigBase.sprite(ARTE_DIR % ranura)


## Dibuja una ranura de arte en cualquier CanvasItem (también los proyectiles): pivote de
## ARTE en `pos`, girada `rot`, dentro de la caja `tam`, sobre la transformación `base`
## (que queda puesta al terminar). Devuelve false si no hay PNG (o en modo solo_vector).
static func pintar(ci: CanvasItem, ranura: String, base: Transform2D, pos: Vector2, rot: float, tam: Vector2, a: float) -> bool:
	var tx: Texture2D = null if solo_vector else RigBase.sprite(ARTE_DIR % ranura)
	if tx == null:
		return false
	ci.draw_set_transform_matrix(base * Transform2D(rot, pos))
	var piv: Vector2 = ARTE.get(ranura, Vector2(0.5, 0.5))
	var ts := Vector2(tx.get_width(), tx.get_height())
	var caja: Vector2 = tam if ranura in ESTIRAR else ts * minf(tam.x / ts.x, tam.y / ts.y)
	ci.draw_texture_rect(tx, Rect2(-piv * caja, caja), false, Color(1, 1, 1, a * float(ALFA_ARTE.get(ranura, 1.0))))
	ci.draw_set_transform_matrix(base)
	return true


## Impactos: duran poco y se expanden. Cada uno se lee distinto: golpe (onda y rayos),
## corte (dos tajos cruzados) y escudo (onda vertical que empuja).
func _impacto(g: Texture2D, a: float) -> void:
	var kk: float = k()
	var e: float = ease(kk, 0.35)
	var s: float = size
	var ranura: String = "impacto_" + kind.substr(4)
	_glow(g, Vector2.ZERO, 200.0 * s * (0.6 + e), a * 0.6 * (1.0 - kk))
	if _arte(ranura, Vector2.ZERO, 0.0, Vector2(230, 230) * s * (0.55 + 0.6 * e), a * (1.0 - kk * 0.7)):
		return
	match kind:
		"imp_golpe":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 0.75))
			draw_arc(Vector2.ZERO, 30.0 * s + 90.0 * s * e, 0, TAU, 28, Color(EDGE, a * (1.0 - kk)), 6.0 * (1.0 - kk) + 1.0, true)
			for i in 7:
				var ang: float = -1.1 + i * 0.37
				var d := Vector2(cos(ang), sin(ang))
				draw_line(d * (24.0 + 60.0 * e) * s, d * (60.0 + 110.0 * e) * s, Color(CORE, a * (1.0 - kk)), 4.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
		"imp_corte":
			for sgn in [-1.0, 1.0]:
				var d2 := Vector2(1.0, 0.55 * sgn).normalized()
				var L: float = (60.0 + 90.0 * e) * s
				draw_line(-d2 * L, d2 * L, Color(CORE, a * (1.0 - kk)), 7.0 * (1.0 - kk) + 1.5, true)
				draw_line(-d2 * L * 1.2, d2 * L * 1.2, Color(EDGE, a * 0.4 * (1.0 - kk)), 2.0, true)
		"imp_escudo":
			var x: float = 20.0 + 70.0 * e * s
			for i in 3:
				var xx: float = x - i * 18.0
				draw_arc(Vector2(xx - 60.0, 0), 80.0 * s, -0.9, 0.9, 14, Color(EDGE, a * (1.0 - kk) * (1.0 - i * 0.3)), 5.0 - i, true)


# ---------------------------------------------------------------- gancho

## Mano de Hal (origen de la cuerda) en coordenadas del mundo.
func _hand_w() -> Vector2:
	if emisor != null and is_instance_valid(emisor) and emisor.rig != null:
		return get_parent().to_local(emisor.rig.joint_global("r_hand"))
	return position + Vector2(30.0 * facing, -125.0) * scale


## Punta: sigue al objetivo si lo hay (un resto que vuela a la orilla tira de
## la cuerda); si no, se queda donde se lanzó.
func _tip_w() -> Vector2:
	if target != null and is_instance_valid(target):
		_end_w = target.position + Vector2(0.0, target_off)
	return _end_w


func _rope_init() -> void:
	_end_w = position + Vector2(target_pos.x * facing, target_pos.y) * scale
	var h: Vector2 = _hand_w()
	_rest = h.distance_to(_tip_w())
	_rope.resize(ROPE_N)
	for i in ROPE_N:
		_rope[i] = h
	_rope_prev = _rope.duplicate()


## Lanzamiento: la punta sale disparada con un latigazo que se amortigua.
## Enganche: la cuerda tiene holgura, cae por su peso y se va tensando (la
## longitud de reposo se acorta) con un rebote; al final se suelta y afloja.
func _rope_step(delta: float) -> void:
	if _rope.is_empty():
		_rope_init()
	var h: Vector2 = _hand_w()
	var e: Vector2 = _tip_w()
	var span: float = h.distance_to(e)
	if t < HOOK_LAUNCH:
		var k0: float = 1.0 - pow(1.0 - t / HOOK_LAUNCH, 3.0)
		var head: Vector2 = h.lerp(e, k0)
		var dir: Vector2 = (head - h)
		var nrm: Vector2 = dir.orthogonal().normalized() if dir.length() > 1.0 else Vector2.UP
		for i in ROPE_N:
			var u: float = float(i) / float(ROPE_N - 1)
			var whip: float = sin(u * PI * 2.0 - t * 70.0) * 26.0 * (1.0 - k0) * sin(u * PI)
			_rope[i] = h.lerp(head, u) + nrm * whip
		_rope_prev = _rope.duplicate()
		return
	var hold: float = clampf((t - HOOK_LAUNCH) / maxf(life - HOOK_LAUNCH - 0.12, 0.01), 0.0, 1.0)
	# holgura inicial que se recoge (tensión) y se suelta al final
	var slack: float = lerpf(1.22, 0.96, minf(hold * 1.6, 1.0))
	if life - t < 0.12:
		slack = 1.3
	_rest = maxf(span * slack, 1.0)
	var seg: float = _rest / float(ROPE_N - 1)
	var dt: float = minf(delta, 1.0 / 30.0)
	var grav := Vector2(0.0, 2600.0) * scale.y
	for i in range(1, ROPE_N - 1):
		var cur: Vector2 = _rope[i]
		var vel_i: Vector2 = (cur - _rope_prev[i]) * 0.94
		_rope_prev[i] = cur
		_rope[i] = cur + vel_i + grav * dt * dt
	for _it in 8:
		_rope[0] = h
		_rope[ROPE_N - 1] = e
		for i in ROPE_N - 1:
			var p0: Vector2 = _rope[i]
			var p1: Vector2 = _rope[i + 1]
			var d: Vector2 = p1 - p0
			var l: float = d.length()
			if l < 0.001:
				continue
			# solo corrige el estiramiento: una cuerda se pliega, no empuja
			if l < seg:
				continue
			var corr: Vector2 = d * (l - seg) / l * 0.5
			if i > 0:
				_rope[i] = p0 + corr
			if i + 1 < ROPE_N - 1:
				_rope[i + 1] = p1 - corr
	_rope[0] = h
	_rope[ROPE_N - 1] = e


func _draw_rope(g: Texture2D, a: float) -> void:
	if _rope.size() < 2:
		return
	# del mundo al espacio local (que el dibujo invierte en x según facing)
	var pts := PackedVector2Array()
	var sx: float = maxf(scale.x, 0.01)
	for w in _rope:
		var l: Vector2 = (w - position) / sx
		pts.append(Vector2(l.x * facing, l.y))
	var tense: float = clampf(1.0 - (_rest / maxf(_rope[0].distance_to(_rope[_rope.size() - 1]), 1.0) - 0.96) / 0.26, 0.0, 1.0)
	var low: bool = Game.perf() >= 2
	if not low:
		draw_polyline(pts, Color(0.25, 1.0, 0.45, 0.22 * a), 16.0, true)
	draw_polyline(pts, Color(EDGE, a), lerpf(6.0, 4.0, tense), true)
	draw_polyline(pts, Color(CORE, a * (0.5 + 0.5 * tense)), 1.8, true)
	# pulsos de energía que corren de la mano a la punta
	if not low:
		for k in 3:
			var u: float = fposmod(t * 2.6 + k / 3.0, 1.0)
			var fi: float = u * float(pts.size() - 1)
			var i0: int = int(fi)
			var pp: Vector2 = pts[i0].lerp(pts[mini(i0 + 1, pts.size() - 1)], fi - float(i0))
			draw_circle(pp, 5.0, Color(CORE, a * 0.9))
	var hand: Vector2 = pts[0]
	draw_arc(hand, 14.0, 0.0, TAU, 18, Color(EDGE, a * 0.8), 3.0, true)
	_claw(g, pts[pts.size() - 1], pts[pts.size() - 1] - pts[pts.size() - 2], a)


## Garra de tres dedos: abierta al volar, se cierra al enganchar.
func _claw(g: Texture2D, e: Vector2, along: Vector2, a: float) -> void:
	var dd: Vector2 = along.normalized() if along.length() > 0.5 else Vector2.RIGHT
	var nn: Vector2 = dd.orthogonal()
	var open: float = 1.0 - clampf((t - HOOK_LAUNCH) / 0.08, 0.0, 1.0)
	var spread: float = lerpf(10.0, 26.0, open)
	_glow(g, e, 120.0, a * (0.45 + 0.3 * (1.0 - open)))
	if _arte("gancho", e, dd.angle(), Vector2(64, 64) * lerpf(0.85, 1.1, open), a):
		return
	draw_circle(e - dd * 6.0, 9.0, Color(FILL, FILL.a * a * 1.6))
	draw_arc(e - dd * 6.0, 9.0, 0.0, TAU, 16, Color(EDGE, a), 3.0, true)
	for sgn in [-1.0, 0.0, 1.0]:
		var base: Vector2 = e - dd * 4.0 + nn * sgn * 6.0
		var mid: Vector2 = e + dd * 14.0 + nn * sgn * spread
		var tip: Vector2 = e + dd * 26.0 + nn * sgn * (spread * 0.35)
		draw_polyline(PackedVector2Array([base, mid, tip]), Color(EDGE, a), 4.0, true)


func _shape(pts: PackedVector2Array, a: float) -> void:
	draw_colored_polygon(pts, Color(FILL, FILL.a * a))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(EDGE, a), 4.0, true)


func _glow(g: Texture2D, c: Vector2, s: float, a: float) -> void:
	if g == null or Game.perf() >= 2:
		return
	draw_texture_rect(g, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(0.3, 1.0, 0.5, a))


## Caja que ocupa la plataforma (para apoyar a Hal en el foso).
func supports(x: float, z: float) -> bool:
	return kind == "platform" and absf(x - wx) <= plat_w * 0.5 and absf(z - wz) <= plat_d * 0.5 + 8.0 and t < life - 0.05
