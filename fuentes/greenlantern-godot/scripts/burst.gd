class_name Burst
extends Actor
## Efectos breves: chispas de impacto, explosiones, ondas y textos flotantes.

var kind: String = "spark"     # spark, boom, ring, text, guard, anti
var color := Color(0.5, 1.0, 0.6)
var t: float = 0.0
var life: float = 0.35
var size: float = 1.0
var text: String = ""
var _parts: Array = []


func _ready() -> void:
	draw_shadow = false
	var n: int = int({"spark": 9, "boom": 22, "guard": 7, "anti": 16}.get(kind, 0) * Game.fx_mul())
	for i in n:
		var a: float = randf() * TAU
		var sp: float = randf_range(180.0, 520.0) * size * (1.4 if kind == "boom" else 1.0)
		_parts.append([Vector2.ZERO, Vector2(cos(a), sin(a) * 0.8) * sp, randf_range(2.0, 5.0) * size])
	sync_pos()
	z_index += 30


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	for p in _parts:
		p[0] += p[1] * delta
		p[1] *= 0.9
		p[1].y += 300.0 * delta
	queue_redraw()


func _draw() -> void:
	var k: float = t / life
	var a: float = 1.0 - k
	match kind:
		"text":
			var f: Font = ThemeDB.fallback_font
			var y: float = -40.0 * k
			draw_string_outline(f, Vector2(-300, y), text, HORIZONTAL_ALIGNMENT_CENTER, 600, int(30 * size), 6, Color(0, 0.08, 0.03, a))
			draw_string(f, Vector2(-300, y), text, HORIZONTAL_ALIGNMENT_CENTER, 600, int(30 * size), Color(color, a))
			return
		"ring":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, 30.0 + k * 260.0 * size, 0, TAU, 48, Color(color, a * 0.9), 10.0 * (1.0 - k) + 2.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		"boom":
			var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
			if g != null:
				var s: float = (120.0 + 260.0 * k) * size
				draw_texture_rect(g, Rect2(Vector2(-s, -s) * 0.5, Vector2(s, s)), false, Color(color, a))
				draw_texture_rect(g, Rect2(Vector2(-s, -s) * 0.25, Vector2(s, s) * 0.5), false, Color(1, 1, 0.9, a))
			draw_arc(Vector2.ZERO, 40.0 + k * 160.0 * size, 0, TAU, 32, Color(color, a), 6.0, true)
	for p in _parts:
		var v: Vector2 = p[1]
		draw_line(p[0], p[0] - v * 0.03, Color(color, a), p[2], true)
	if kind == "spark" or kind == "guard" or kind == "anti":
		draw_circle(Vector2.ZERO, 26.0 * size * (1.0 - k), Color(1, 1, 1, a * 0.8))
