class_name ConstructFx
extends Actor
## Construcción de luz verde del anillo (forma sólida translúcida con borde
## brillante). Tipos: fist, hammer, blade, lance, shield, bash, cannon,
## platform, hook, jet. Las que siguen a Hal usan «follow».

const FILL := Color(0.25, 1.0, 0.45, 0.32)
const EDGE := Color(0.62, 1.0, 0.74, 0.95)
const CORE := Color(0.85, 1.0, 0.9, 0.9)

var kind: String = "fist"
var t: float = 0.0
var life: float = 0.25
var facing: int = 1
var follow: Node2D = null
var off := Vector2.ZERO       # (x, alt) respecto a Hal
var size: float = 1.0
var target_pos := Vector2.ZERO  # gancho: punto final (local)
var vel: float = 0.0
## plataforma: anchura en x y profundidad
var plat_w: float = 230.0
var plat_d: float = 120.0
var fading: bool = false


func _ready() -> void:
	draw_shadow = kind == "platform"
	shadow_r = 90.0
	if kind == "platform":
		shadow_alpha = 0.3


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
	if kind == "platform":
		z_index = clampi(int(wz - plat_d * 0.5), -100, 4000)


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
			var pts := PackedVector2Array([Vector2(-s, -s * 0.8), Vector2(s * 0.6, -s * 0.9), Vector2(s * 1.05, -s * 0.5),
				Vector2(s * 1.05, s * 0.5), Vector2(s * 0.6, s * 0.85), Vector2(-s, s * 0.8), Vector2(-s * 1.6, s * 0.45), Vector2(-s * 1.6, -s * 0.45)])
			_shape(pts, a)
			for i in 3:
				var y: float = -s * 0.45 + i * s * 0.45
				draw_line(Vector2(s * 0.2, y), Vector2(s * 1.0, y), Color(EDGE, a * 0.7), 2.5, true)
			draw_line(Vector2(-s * 0.2, -s * 0.85), Vector2(-s * 0.2, s * 0.8), Color(EDGE, a * 0.5), 2.0, true)
		"hammer":
			# martillo: mango desde la mano hasta la cabeza, que cae en arco
			var ang: float = lerpf(-1.9, 0.45, ease(k() * 1.6, 0.4)) if k() < 0.62 else 0.45
			var L: float = 190.0 * size
			var hand := Vector2(10, -150)
			var dir := Vector2(cos(ang), sin(ang))
			var head: Vector2 = hand + dir * L
			_glow(g, head, 260.0, a * 0.55)
			draw_line(hand, head, Color(EDGE, a), 10.0, true)
			var n: Vector2 = dir.orthogonal()
			var hw: float = 70.0 * size
			var hl: float = 46.0 * size
			_shape(PackedVector2Array([head + n * hw - dir * hl * 0.5, head + n * hw + dir * hl * 0.5, head - n * hw + dir * hl * 0.5, head - n * hw - dir * hl * 0.5]), a)
			if k() > 0.6:
				var w: float = (k() - 0.6) / 0.4
				draw_set_transform(Vector2(0, alt / maxf(depth_scale(), 0.01)), 0.0, Vector2(f, 0.3))
				draw_arc(Vector2(head.x, 0), 60.0 + w * 220.0, 0, TAU, 40, Color(EDGE, (1.0 - w) * 0.8), 8.0, true)
		"blade":
			var r: float = 120.0 * size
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
			draw_line(Vector2(0, -110), tip, Color(CORE, a), 5.0, true)
			_glow(g, tip, 120.0, a * 0.5)
		"lance":
			var L2: float = maxf(70.0, 300.0 * size * minf(1.0, k() * 4.0))
			_glow(g, Vector2(L2 * 0.5, -115), L2 * 1.2, a * 0.4)
			_shape(PackedVector2Array([Vector2(20, -126), Vector2(L2, -118), Vector2(L2 + 40, -115), Vector2(L2, -112), Vector2(20, -104)]), a)
			draw_line(Vector2(10, -130), Vector2(10, -100), Color(EDGE, a), 6.0, true)
		"shield":
			var rr: float = 150.0 * size
			var pulse: float = 1.0 + 0.04 * sin(t * 20.0)
			_glow(g, Vector2(0, -100), rr * 2.6, a * 0.35)
			var pts3 := PackedVector2Array()
			for i in 33:
				var aa: float = PI + PI * float(i) / 32.0
				pts3.append(Vector2(cos(aa) * rr * 0.85, sin(aa) * rr * 1.05) * pulse + Vector2(0, -20))
			draw_colored_polygon(pts3, Color(FILL, FILL.a * a * 0.7))
			draw_polyline(pts3, Color(EDGE, a), 4.0, true)
			for i in 5:
				var yy: float = -40.0 - i * 34.0
				var hw2: float = sqrt(maxf(0.0, 1.0 - pow((yy + 20.0) / (rr * 1.05), 2.0))) * rr * 0.85
				draw_line(Vector2(-hw2, yy), Vector2(hw2, yy), Color(EDGE, a * 0.25), 2.0, true)
		"bash":
			var push: float = 30.0 + 50.0 * k()
			_glow(g, Vector2(push, -110), 220.0, a * 0.4)
			_shape(PackedVector2Array([Vector2(push, -190), Vector2(push + 22, -170), Vector2(push + 22, -50), Vector2(push, -30), Vector2(push - 10, -110)]), a)
		"cannon":
			_glow(g, Vector2(90, -120), 140.0, a * 0.5)
			_shape(PackedVector2Array([Vector2(20, -136), Vector2(110, -132), Vector2(118, -124), Vector2(118, -112), Vector2(110, -104), Vector2(20, -100)]), a)
			draw_arc(Vector2(118, -118), 16.0, -PI * 0.5, PI * 0.5, 10, Color(CORE, a), 3.0, true)
		"platform":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var hw3: float = plat_w * 0.5
			var hd: float = plat_d * 0.5
			var top := PackedVector2Array([Vector2(-hw3, -hd), Vector2(hw3, -hd), Vector2(hw3, hd), Vector2(-hw3, hd)])
			var blink: float = 1.0 if life - t > 1.2 else (0.4 + 0.6 * float(int(t * 12.0) % 2))
			draw_colored_polygon(top, Color(FILL, 0.45 * a * blink))
			draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), Color(EDGE, a * blink), 4.0, true)
			draw_rect(Rect2(Vector2(-hw3, hd), Vector2(plat_w, 18)), Color(0.2, 0.9, 0.4, 0.5 * a * blink))
			for i in 4:
				var x: float = -hw3 + plat_w * (i + 0.5) / 4.0
				draw_line(Vector2(x, -hd), Vector2(x, hd), Color(EDGE, a * 0.3 * blink), 2.0)
		"hook":
			var e: Vector2 = target_pos
			draw_line(Vector2(30, -125), e, Color(EDGE, a), 5.0, true)
			var dd: Vector2 = (e - Vector2(30, -125)).normalized()
			var nn: Vector2 = dd.orthogonal()
			_shape(PackedVector2Array([e + dd * 24.0, e + nn * 22.0 - dd * 6.0, e - dd * 4.0, e - nn * 22.0 - dd * 6.0]), a)
			_glow(g, e, 110.0, a * 0.5)
		"jet":
			_glow(g, Vector2(0, -110), 340.0, a * 0.45)
			var pts4 := PackedVector2Array([Vector2(170, -112), Vector2(60, -150), Vector2(-20, -220), Vector2(-60, -220),
				Vector2(-30, -140), Vector2(-120, -138), Vector2(-150, -170), Vector2(-175, -170), Vector2(-160, -110),
				Vector2(-175, -55), Vector2(-150, -55), Vector2(-120, -86), Vector2(-30, -84), Vector2(-60, -10),
				Vector2(-20, -10), Vector2(60, -76)])
			_shape(pts4, a * 0.85)
			for i in 4:
				draw_line(Vector2(-175 - i * 40, -112 + randf_range(-8, 8)), Vector2(-120 - i * 40, -112), Color(EDGE, a * 0.6), 4.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
