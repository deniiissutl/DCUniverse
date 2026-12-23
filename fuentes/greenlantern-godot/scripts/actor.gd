class_name Actor
extends Node2D
## Entidad del mundo 2.5D. Coordenadas de juego:
##   wx  = posición horizontal (px de mundo)
##   wz  = profundidad en el suelo (0 = fondo, DEPTH = primer plano)
##   alt = altura sobre el suelo (vuelo)
## La posición en pantalla se deriva: y = FLOOR_Y + wz - alt. La escala crece
## un poco hacia el primer plano y el orden de dibujo sigue a la profundidad.
## Cada actor proyecta una sombra en el suelo, que indica su profundidad real
## aunque esté volando.

const FLOOR_Y := 700.0
const DEPTH := 260.0

var wx: float = 0.0
var wz: float = 130.0
var alt: float = 0.0
var level: Node = null
var shadow_r: float = 44.0
var shadow_alpha: float = 0.42
var draw_shadow: bool = true


static func screen_y(z: float, a: float) -> float:
	return FLOOR_Y + z - a


static func depth_scale_of(z: float) -> float:
	return 0.86 + 0.24 * clampf(z, -60.0, DEPTH + 60.0) / DEPTH


func depth_scale() -> float:
	return depth_scale_of(wz)


func sync_pos() -> void:
	position = Vector2(wx, screen_y(wz, alt))
	var s: float = depth_scale()
	scale = Vector2(s, s)
	z_index = clampi(int(wz) + 10, -100, 4000)
	queue_redraw()


func _draw() -> void:
	if not draw_shadow:
		return
	var s: float = maxf(depth_scale(), 0.01)
	var off: float = alt / s
	var fade: float = clampf(1.0 - alt / 900.0, 0.25, 1.0)
	var r: float = shadow_r * (0.7 + 0.3 * fade)
	# dos manchas de borde difuso: la amplia se va hacia donde la tira la luz del escenario y se
	# abre con la altura; la pequeña, bajo los pies, es la que pega el cuerpo al suelo
	var tira: Vector2 = Vector2.ZERO
	if level != null and is_instance_valid(level):
		var am: Ambiente = level.get("ambiente") as Ambiente
		if am != null:
			tira = am.sombra() * (0.35 + alt / 420.0)
	draw_set_transform(Vector2(tira.x, off), 0.0, Vector2(1.0, 0.26))
	RigBase.mancha(self, Vector2.ZERO, r * (1.35 + 0.35 * (1.0 - fade)), Color(0.0, 0.015, 0.02, shadow_alpha * fade * 1.25))
	if alt < 120.0:
		draw_set_transform(Vector2(0, off), 0.0, Vector2(1.0, 0.2))
		RigBase.mancha(self, Vector2.ZERO, r * 0.8, Color(0.0, 0.01, 0.015, minf(shadow_alpha * 1.5, 0.8) * (1.0 - alt / 120.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Caja de impacto en coordenadas de juego: [x0, x1, z, dz, a0, a1].
func box() -> Array:
	return [wx - 30.0, wx + 30.0, wz, 30.0, alt, alt + 160.0]


static func overlap(a: Array, b: Array) -> bool:
	if a[1] < b[0] or b[1] < a[0]:
		return false
	if absf(float(a[2]) - float(b[2])) > float(a[3]) + float(b[3]):
		return false
	if a[5] < b[4] or b[5] < a[4]:
		return false
	return true
