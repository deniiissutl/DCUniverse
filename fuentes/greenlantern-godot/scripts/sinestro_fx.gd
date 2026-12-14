class_name SinestroFx
extends Actor
## Constructos de gran tamaño de Sinestro en el duelo del Capítulo 2:
##   maza:   un martillo de luz enorme cae del cielo donde está Hal
##   jaula:  barrotes de luz bajan y se cierran alrededor de Hal
##   onda:   onda de dominio (solo visual) al empezar la segunda fase
## Cada uno se anuncia con un círculo en el suelo durante `delay`; el golpe
## llega al terminar el aviso. Con dmg = 0 es solo escena (final del duelo).

const GREEN := Color(0.45, 1.0, 0.6)
const CORE := Color(0.88, 1.0, 0.92)

var kind: String = "maza"
var t: float = 0.0
var delay: float = 0.8
var life: float = 1.5
var dmg: float = 14.0
var radius: float = 120.0
var _hit: bool = false


func _ready() -> void:
	draw_shadow = false
	if kind in ["maza", "jaula"] and level != null:
		level.telegraph_world(wx, wz, 0.0, delay, GREEN)
	sync_pos()
	z_index += 20


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	if not _hit and t >= delay:
		_hit = true
		_impact()
	queue_redraw()


func _impact() -> void:
	if level == null or level.finished:
		return
	match kind:
		"maza":
			level.burst("boom", wx, wz, 20.0, GREEN, 1.3)
			level.burst("ring", wx, wz, 0.0, GREEN, 1.8)
			level.burst("ring", wx, wz, 0.0, CORE, 1.1)
			level.shake(18.0)
			Sfx.play("hammer", -1.0, 0.04, 0.75)
			Sfx.play("explode", -8.0, 0.05, 0.7)
		"jaula":
			level.burst("ring", wx, wz, 0.0, GREEN, 1.0)
			level.burst("guard", wx, wz, 120.0, GREEN, 1.4)
			level.shake(9.0)
			Sfx.play("stomp", -3.0, 0.05, 1.2)
		"onda":
			level.shake(14.0)
			for i in 3:
				level.burst("ring", wx, wz, 0.0, GREEN if i % 2 == 0 else CORE, 1.6 + i * 0.7)
			Sfx.play("blast", -4.0, 0.0, 0.7)
			return
	if dmg > 0.0 and level.hal != null:
		var h: Hal = level.hal
		level.enemy_attack_box([wx - radius, wx + radius, wz, radius * 0.45, 0.0, 230.0], null,
			{"dmg": dmg, "dir": 1 if h.wx > wx else -1})
		if kind == "maza":
			level.hitstop(0.06)


func _alpha() -> float:
	if t < delay:
		return clampf(t / 0.15, 0.0, 1.0)
	return clampf(1.0 - (t - delay) / maxf(0.01, life - delay), 0.0, 1.0)


## Rectángulo de luz sólida: halo, relleno translúcido y borde brillante.
func _light_rect(r: Rect2, a: float) -> void:
	draw_rect(r.grow(9.0), Color(GREEN, 0.16 * a))
	draw_rect(r, Color(GREEN, 0.55 * a))
	draw_rect(r.grow(-r.size.x * 0.22), Color(CORE, 0.22 * a))
	draw_rect(r, Color(CORE, 0.95 * a), false, 3.0)


func _draw() -> void:
	var a: float = _alpha()
	match kind:
		"maza":
			_draw_hammer(a)
		"jaula":
			_draw_cage(a)
		"onda":
			_draw_wave()


func _draw_hammer(a: float) -> void:
	var k: float = clampf(t / delay, 0.0, 1.0)
	var drop: float = 950.0 * (1.0 - k * k)
	var base := Vector2(0, -drop)
	# estela de caída
	if t < delay:
		for i in 5:
			var x: float = -70.0 + i * 35.0
			draw_line(base + Vector2(x, -110.0), base + Vector2(x, -110.0 - 260.0 * k), Color(GREEN, 0.35 * a * k), 3.0, true)
	# mango y cabeza (la cara de golpe hacia abajo)
	_light_rect(Rect2(base + Vector2(-11, -360), Vector2(22, 262)), a)
	_light_rect(Rect2(base + Vector2(-96, -110), Vector2(192, 110)), a)
	# emblema del Cuerpo en la cabeza
	var ec: Vector2 = base + Vector2(0, -55)
	draw_arc(ec, 22.0, 0, TAU, 28, Color(CORE, a), 4.0, true)
	draw_line(ec + Vector2(-26, -30), ec + Vector2(26, -30), Color(CORE, a), 4.0)
	draw_line(ec + Vector2(-26, 30), ec + Vector2(26, 30), Color(CORE, a), 4.0)
	# grietas de luz en el suelo tras el golpe
	if t >= delay:
		var g: float = clampf((t - delay) * 4.0, 0.0, 1.0)
		for i in 7:
			var ang: float = TAU * float(i) / 7.0 + 0.3
			var d := Vector2(cos(ang), sin(ang) * 0.3)
			draw_polyline(PackedVector2Array([Vector2.ZERO, d * 90.0 * g + d.orthogonal() * 8.0, d * 190.0 * g]), Color(GREEN, 0.8 * a), 3.0, true)


func _draw_cage(a: float) -> void:
	var k: float = clampf(t / delay, 0.0, 1.0)
	var drop: float = 520.0 * (1.0 - k * k)
	var h: float = 250.0
	var n: int = 9
	# barrotes en un óvalo alrededor del punto (los de atrás más tenues)
	for i in n:
		var ang: float = PI + PI * float(i) / float(n - 1)
		for back in [true, false]:
			var y_off: float = sin(ang) * radius * 0.32 * (1.0 if back else -1.0)
			var x: float = cos(ang) * radius
			var top := Vector2(x, y_off - h - drop)
			var bot := Vector2(x, y_off - drop)
			var col_a: float = a * (0.45 if back else 1.0)
			draw_line(top, bot, Color(GREEN, 0.35 * col_a), 12.0, true)
			draw_line(top, bot, Color(CORE, 0.9 * col_a), 3.5, true)
	# aros superior e inferior
	for y in [-h - drop, -drop]:
		draw_set_transform(Vector2(0, y), 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(GREEN, 0.6 * a), 8.0, true)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(CORE, 0.9 * a), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_wave() -> void:
	var k: float = clampf(t / life, 0.0, 1.0)
	var a: float = 1.0 - k
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g != null:
		var s: float = 300.0 + 900.0 * k
		draw_texture_rect(g, Rect2(Vector2(-s * 0.5, -s * 0.5 - 100.0), Vector2(s, s)), false, Color(GREEN, 0.5 * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	draw_arc(Vector2.ZERO, 60.0 + 900.0 * k, 0, TAU, 64, Color(CORE, a), 14.0 * a + 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
