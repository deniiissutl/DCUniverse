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
## (sin escalar). LADDER_H es la altura que sube Hal; SEAT_DX, la x del asiento.
const LADDER_FOOT := Vector2(30, 42)
const LADDER_TOP := Vector2(44, -14)
const LADDER_H := (LADDER_FOOT.y - LADDER_TOP.y) * SIZE
const SEAT_DX := 56.0 * SIZE

var pilot: Hal = null
var trouble: float = 0.0
var canopy_open: float = 0.0
## Motor encendido sin piloto que lo guíe (despegue de la introducción).
var engine_on: bool = false
## Hal sentado en la cabina aunque el caza no siga su posición.
var seated: bool = false
## Escalerilla puesta junto a la cabina (introducción).
var ladder: bool = false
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


func _draw() -> void:
	super()
	for s in _smoke:
		var k: float = float(s[2]) / 1.2
		draw_circle(s[0], float(s[1]) * (1.0 + k * 1.5), Color(0.15, 0.14, 0.16, 0.45 * (1.0 - k)))
	var sy: float = cos(_roll)
	draw_set_transform(Vector2(0, LIFT), _pitch, Vector2(SIZE, SIZE * (sy if absf(sy) > 0.15 else 0.15 * signf(sy if sy != 0.0 else 1.0))))
	# llama del motor
	if pilot != null or engine_on:
		var fl: float = 0.8 + 0.2 * sin(t * 40.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-150, -10), Vector2(-150 - 70 * fl, 0), Vector2(-150, 10)]), Color(1.0, 0.7, 0.3, 0.7))
		draw_colored_polygon(PackedVector2Array([Vector2(-150, -5), Vector2(-150 - 36 * fl, 0), Vector2(-150, 5)]), Color(1.0, 0.95, 0.8, 0.9))
	# ala trasera (lado lejano)
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -4), Vector2(-90, -34), Vector2(-120, -34), Vector2(-70, -4)]), BODY_DK.darkened(0.2))
	# fuselaje
	var body := PackedVector2Array([Vector2(170, 4), Vector2(120, -12), Vector2(40, -20), Vector2(-60, -18), Vector2(-150, -12),
		Vector2(-150, 12), Vector2(-60, 16), Vector2(60, 16), Vector2(130, 10)])
	draw_colored_polygon(body, BODY)
	draw_colored_polygon(PackedVector2Array([Vector2(170, 4), Vector2(130, 10), Vector2(60, 16), Vector2(-60, 16), Vector2(-150, 12), Vector2(-150, 4), Vector2(60, 6)]), BODY_DK)
	draw_line(Vector2(120, -12), Vector2(-150, -10), BODY_HI, 2.0, true)
	# deriva y estabilizador
	draw_colored_polygon(PackedVector2Array([Vector2(-100, -16), Vector2(-140, -72), Vector2(-158, -72), Vector2(-150, -12)]), BODY)
	draw_line(Vector2(-140, -70), Vector2(-104, -18), STRIPE, 4.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-110, 4), Vector2(-160, 22), Vector2(-170, 22), Vector2(-150, 2)]), BODY_DK)
	# ala cercana
	draw_colored_polygon(PackedVector2Array([Vector2(40, 6), Vector2(-60, 42), Vector2(-96, 42), Vector2(-40, 4)]), BODY)
	draw_line(Vector2(36, 7), Vector2(-62, 42), BODY_HI, 1.5, true)
	# toma de aire y franja naranja
	draw_colored_polygon(PackedVector2Array([Vector2(60, -2), Vector2(20, -6), Vector2(20, 10), Vector2(60, 8)]), Color("#3a4248"))
	draw_line(Vector2(150, 2), Vector2(-140, 0), Color(STRIPE, 0.8), 3.0, true)
	if ladder and pilot == null and not seated:
		_draw_ladder()
	# cabina
	var lift: float = canopy_open * 24.0
	draw_colored_polygon(PackedVector2Array([Vector2(110, -12), Vector2(80, -30 - lift), Vector2(40, -32 - lift), Vector2(20, -20), Vector2(40, -18)]), GLASS)
	draw_line(Vector2(80, -28 - lift), Vector2(44, -30 - lift), Color(1, 1, 1, 0.5), 2.0, true)
	if pilot != null or seated:
		# casco del piloto dentro de la cabina
		draw_circle(Vector2(56, -24), 8.0, Color("#d8d8d0"))
		draw_rect(Rect2(Vector2(58, -27), Vector2(9, 5)), Color("#20303a"))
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
	var b: Vector2 = LADDER_FOOT
	draw_line(a - side, b - side, dk, 2.5, true)
	for i in range(1, 7):
		var k: float = float(i) / 7.0
		draw_line(a.lerp(b, k) - side, a.lerp(b, k) + side, col, 2.0, true)
	draw_line(a + side, b + side, col, 2.5, true)
	draw_line(a - side + Vector2(-2, 0), a + side + Vector2(4, 0), dk, 3.0, true)
