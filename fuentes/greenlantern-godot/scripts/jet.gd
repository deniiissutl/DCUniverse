class_name Jet
extends Actor
## Prototipo de caza que pilota Hal en el vuelo de pruebas del Capítulo 1
## (vista lateral, vectores 2D). Mientras `pilot` existe, sigue su posición
## del vuelo guiado: cabeceo según la velocidad vertical y tonel al esquivar.
## `trouble` (0..1) añade humo y chispas cuando fallan los instrumentos.
## Sin piloto queda aparcado en tierra con la cabina abierta.

const BODY := Color("#b9c2c8")
const BODY_DK := Color("#7b858d")
const BODY_HI := Color("#e8eef2")
const GLASS := Color("#2a4a5e")
const STRIPE := Color("#c8792e")
## Tamaño del dibujo respecto al trazado original (que quedaba enano junto a Hal).
const SIZE := 2.0
## Elevación del fuselaje para que el ala no se hunda en el suelo al aparcar.
const LIFT := -26.0
## Escalerilla de embarque (aparcado): pie y cima en coordenadas del dibujo
## (sin escalar), y número de tramos entre peldaños.
const LADDER_FOOT := Vector2(30, 42)
const LADDER_TOP := Vector2(44, -14)
const RUNGS := 7
## Borde de la cabina por donde entra Hal y marco del parabrisas donde se agarra.
const RIM := Vector2(56, -19)
const FRAME := Vector2(80, -36)
## Asiento: dónde cae la cadera del piloto y su escala respecto al dibujo (la que iguala
## su tamaño con el de Hal de pie junto al caza).
const SEAT := Vector2(54, 4.5)
const PILOT_K := 0.53
## Postura del piloto sentado, con las manos en los mandos.
const SEATED := {"lean": -0.06, "head": 0.04, "l_sh": 0.55, "l_el": 1.0, "r_sh": 0.45, "r_el": 1.05,
	"l_hip": 1.7, "l_knee": 0.12, "r_hip": 1.75, "r_knee": 0.12, "drop": 0.0}

var pilot: Hal = null
var trouble: float = 0.0
var canopy_open: float = 0.0
## Motor encendido sin piloto que lo guíe (despegue de la introducción).
var engine_on: bool = false
## Hal sentado en la cabina aunque el caza no siga su posición.
var seated: bool = false
## Escalerilla puesta junto a la cabina (introducción).
var ladder: bool = false
## 1 = escalerilla desplegada; 0 = recogida en el fuselaje.
var ladder_k: float = 1.0
## Hal dentro de la cabina: el mismo personaje (con casco), dibujado detrás del fuselaje.
var piloto: HalRig
## Orden de dibujo: el caza de Hal va delante de todo; los aparcados de la
## base, detrás de los personajes.
var layer_z: int = 200
var t: float = 0.0
var _pitch: float = 0.0
var _roll: float = 0.0
var _smoke: Array = []


func _ready() -> void:
	shadow_r = 90.0 * SIZE
	shadow_alpha = 0.3
	z_index = layer_z
	piloto = HalRig.new()
	piloto.suited = false
	piloto.wears_ring = false
	piloto.casco = true
	piloto.show_behind_parent = true
	piloto.set_pose(SEATED)
	piloto.snap_pose()
	piloto.visible = false
	add_child(piloto)


func _process(delta: float) -> void:
	t += delta
	if pilot != null and is_instance_valid(pilot):
		wx = pilot.wx + 40.0
		wz = pilot.wz
		alt = pilot.alt + 70.0
		_pitch = lerpf(_pitch, clampf(-pilot.valt / 1400.0, -0.35, 0.35), clampf(delta * 6.0, 0.0, 1.0))
		_roll = pilot.st_t / 0.4 * TAU if pilot.state == "dodge" else 0.0
	elif not engine_on:
		_pitch = lerpf(_pitch, 0.0, clampf(delta * 3.0, 0.0, 1.0))
		_roll = 0.0
	# humo de avería: puntos que quedan atrás
	if trouble > 0.05 and Game.perf() < 2:
		if randf() < trouble * 0.9:
			_smoke.append([Vector2(-150, -6 + randf_range(-6, 6)) * SIZE + Vector2(0, LIFT), randf_range(14, 26) * SIZE * (0.6 + trouble), 0.0])
	for s in _smoke:
		s[0] += Vector2(-900.0 * delta if (pilot != null or engine_on) else -40.0 * delta, -30.0 * delta)
		s[2] += delta
	_smoke = _smoke.filter(func(s): return s[2] < 1.2)
	sync_pos()
	z_index = layer_z
	piloto.visible = pilot != null or seated
	if piloto.visible:
		piloto.transform = _xf() * Transform2D(0.0, Vector2(PILOT_K, PILOT_K), 0.0, SEAT)


## Transformación del dibujo: elevación, cabeceo, tamaño y tonel.
func _xf() -> Transform2D:
	var sy: float = cos(_roll)
	if absf(sy) <= 0.15:
		sy = 0.15 * signf(sy if sy != 0.0 else 1.0)
	return Transform2D(_pitch, Vector2(SIZE, SIZE * sy), 0.0, Vector2(0, LIFT))


## Punto del dibujo (sin escalar) en coordenadas del mundo.
func punto(v: Vector2) -> Vector2:
	return position + (_xf() * v) * depth_scale()


## Lo que refleja la chapa: tierra encendida al ocaso, arena azulada de noche.
func _k_noche() -> float:
	var v: Variant = level.get("_night_k") if level != null and is_instance_valid(level) else null
	return clampf(float(v), 0.0, 1.0) if v != null else 0.0


func _rebote() -> Color:
	return Color(0.56, 0.36, 0.29).lerp(Color(0.2, 0.25, 0.36), _k_noche())


func _cielo() -> Color:
	return Color(1.0, 0.76, 0.66).lerp(Color(0.6, 0.72, 0.96), _k_noche())


func _draw() -> void:
	super()
	for s in _smoke:
		var k: float = float(s[2]) / 1.2
		RigBase.mancha(self, s[0], float(s[1]) * (1.1 + k * 1.6), Color(0.15, 0.14, 0.16, 0.6 * (1.0 - k)))
	draw_set_transform_matrix(_xf())
	# llama del motor
	if pilot != null or engine_on:
		var fl: float = 0.8 + 0.2 * sin(t * 40.0)
		RigBase.mancha(self, Vector2(-176, 0), 62.0 * fl, Color(1.0, 0.56, 0.24, 0.42))
		var fuego := Color(1.0, 0.62, 0.26, 0.85)
		var nada := Color(1.0, 0.4, 0.16, 0.0)
		draw_polygon(PackedVector2Array([Vector2(-150, -10), Vector2(-150 - 96 * fl, 0), Vector2(-150, 10)]), PackedColorArray([fuego, nada, fuego]))
		draw_polygon(PackedVector2Array([Vector2(-150, -6), Vector2(-150 - 54 * fl, 0), Vector2(-150, 6)]), PackedColorArray([Color(1.0, 0.96, 0.84), Color(1.0, 0.8, 0.5, 0.0), Color(1.0, 0.96, 0.84)]))
		for r in 3:   # diamantes de choque
			RigBase.mancha(self, Vector2(-162.0 - r * 17.0 * fl, 0), 7.0 - r * 1.6, Color(1.0, 0.95, 0.8, 0.7 - r * 0.18))
	# ala trasera (lado lejano)
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -4), Vector2(-90, -34), Vector2(-120, -34), Vector2(-70, -4)]), BODY_DK.darkened(0.2))
	# respaldo del asiento, asomando tras el piloto
	draw_colored_polygon(PackedVector2Array([Vector2(33, -14), Vector2(34, -34), Vector2(37, -37), Vector2(42, -36), Vector2(43, -14)]), Color("#23292e"))
	# fuselaje
	# chapa pulida: cielo arriba, línea de horizonte en el costado y el suelo reflejado en la panza
	var rebote: Color = _rebote()
	var alto: Color = BODY_HI.lerp(_cielo(), 0.32)
	var perfil := [[170.0, 4.0, 4.0], [120.0, -12.0, 10.5], [40.0, -20.0, 16.0], [-60.0, -18.0, 16.0], [-150.0, -12.0, 12.0]]
	for i in perfil.size() - 1:
		var p0: Array = perfil[i]
		var p1: Array = perfil[i + 1]
		var y0: float = lerpf(p0[1], p0[2], 0.52)
		var y1: float = lerpf(p1[1], p1[2], 0.52)
		draw_polygon(PackedVector2Array([Vector2(p0[0], p0[1]), Vector2(p1[0], p1[1]), Vector2(p1[0], y1), Vector2(p0[0], y0 + 0.1)]), PackedColorArray([alto, alto, BODY.darkened(0.16), BODY.darkened(0.16)]))
		draw_polygon(PackedVector2Array([Vector2(p0[0], y0), Vector2(p1[0], y1), Vector2(p1[0], p1[2]), Vector2(p0[0], p0[2] + 0.1)]), PackedColorArray([BODY_DK, BODY_DK, rebote, rebote]))
	for jx: float in [96.0, 8.0, -38.0, -104.0]:   # juntas
		draw_line(Vector2(jx, -13), Vector2(jx - 3, 12), Color(0.05, 0.07, 0.1, 0.28), 1.2, true)
	draw_line(Vector2(120, -12), Vector2(-150, -10), BODY_HI, 2.0, true)
	# deriva y estabilizador
	draw_polygon(PackedVector2Array([Vector2(-100, -16), Vector2(-140, -72), Vector2(-158, -72), Vector2(-150, -12)]), PackedColorArray([BODY.darkened(0.2), alto, BODY, BODY_DK]))
	draw_line(Vector2(-140, -70), Vector2(-104, -18), STRIPE, 4.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-110, 4), Vector2(-160, 22), Vector2(-170, 22), Vector2(-150, 2)]), BODY_DK)
	# ala cercana
	draw_polygon(PackedVector2Array([Vector2(40, 9), Vector2(-60, 47), Vector2(-96, 47), Vector2(-40, 7)]), PackedColorArray([Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.3)]))
	draw_polygon(PackedVector2Array([Vector2(40, 6), Vector2(-60, 42), Vector2(-96, 42), Vector2(-40, 4)]), PackedColorArray([alto, BODY, BODY.lerp(rebote, 0.5), BODY_DK]))
	draw_line(Vector2(36, 7), Vector2(-62, 42), BODY_HI, 1.5, true)
	# toma de aire y franja naranja
	draw_colored_polygon(PackedVector2Array([Vector2(60, -2), Vector2(20, -6), Vector2(20, 10), Vector2(60, 8)]), Color("#3a4248"))
	draw_line(Vector2(150, 2), Vector2(-140, 0), Color(STRIPE, 0.8), 3.0, true)
	if ladder and ladder_k > 0.02 and pilot == null:
		_draw_ladder()
	# borde de la cabina
	draw_line(Vector2(16, -19), Vector2(82, -16), Color("#2b3238"), 2.5, true)
	# cabina: burbuja que se desliza hacia atrás sobre el lomo y parabrisas fijo
	var glass := Color(GLASS, 0.2)
	var d := Vector2(-60.0, -2.0) * canopy_open
	var hood := PackedVector2Array([Vector2(16, -19), Vector2(24, -32), Vector2(36, -41), Vector2(50, -45), Vector2(64, -44),
		Vector2(80, -37), Vector2(80, -16)])
	for i in hood.size():
		hood[i] += d
	draw_colored_polygon(hood, glass)
	draw_polyline(hood, BODY_DK, 1.8, true)
	draw_line(Vector2(38, -38) + d, Vector2(62, -41) + d, Color(1, 1, 1, 0.45), 1.8, true)
	draw_colored_polygon(PackedVector2Array([Vector2(80, -37), Vector2(94, -26), Vector2(112, -12), Vector2(80, -16)]), glass)
	draw_line(Vector2(80, -37), Vector2(112, -12), BODY_DK, 1.8, true)
	draw_line(Vector2(80, -37), Vector2(80, -16), BODY_DK, 2.2, true)
	# luces de navegación
	var blink: float = 1.0 if int(t * 2.0) % 2 == 0 else 0.25
	draw_circle(Vector2(-96, 42), 3.0, Color(0.3, 1.0, 0.4, blink))
	draw_circle(Vector2(-158, -72), 3.0, Color(1.0, 0.3, 0.3, blink))
	if trouble > 0.3 and int(t * 12.0) % 3 == 0:
		draw_circle(Vector2(-120 + randf_range(-20, 20), randf_range(-10, 10)), 6.0, Color(1.0, 0.8, 0.3, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Escalerilla amarilla apoyada en el borde de la cabina, con peldaños.
func _draw_ladder() -> void:
	var col := Color("#d9b23a")
	var dk := Color("#8a6d1f")
	var side := Vector2(7, 0)
	var a: Vector2 = LADDER_TOP
	var b: Vector2 = LADDER_TOP.lerp(LADDER_FOOT, ladder_k)
	draw_line(a - side, b - side, dk, 2.5, true)
	for i in range(1, RUNGS):
		var k: float = float(i) / RUNGS
		draw_line(a.lerp(b, k) - side, a.lerp(b, k) + side, col, 2.0, true)
	draw_line(a + side, b + side, col, 2.5, true)
	draw_line(a - side + Vector2(-2, 0), a + side + Vector2(4, 0), dk, 3.0, true)
