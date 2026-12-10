class_name OneWayPlatform
extends StaticBody2D
## Plataforma atravesable desde abajo (azoteas, escaleras de incendios, pasarelas).
## Origen: esquina superior izquierda. Pulsa ↓ (o ↓ + saltar) para dejarte caer.

var width: float = 200.0
var style: String = "metal"


func _ready() -> void:
	collision_layer = 0
	set_collision_layer_value(5, true)
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 14.0)
	cs.shape = r
	cs.position = Vector2(width * 0.5, 7.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 12.0
	add_child(cs)
	z_index = -1 if style == "roof" else 1


func _draw() -> void:
	match style:
		"none":
			pass   # peldaños y apoyos que dibuja otra pieza (p. ej. una escalera)
		"roof":
			draw_rect(Rect2(0, 0, width, 10), Color("#262a33"))
			draw_line(Vector2(0, 0), Vector2(width, 0), Color(0.56, 0.7, 0.77, 0.25), 2.0)
		"catwalk":
			draw_rect(Rect2(0, 0, width, 8), Color("#2b3038"))
			var x: float = 0.0
			while x <= width:
				draw_line(Vector2(x, 0), Vector2(x, -46), Color("#2b3038"), 3.0)
				x += 80.0
			draw_line(Vector2(0, -46), Vector2(width, -46), Color("#2b3038"), 3.0)
			draw_line(Vector2(0, -22), Vector2(width, -22), Color("#22262d"), 2.0)
			draw_line(Vector2(0, 0), Vector2(width, 0), Color(0.56, 0.7, 0.77, 0.2), 1.5)
		"billboard":
			draw_rect(Rect2(0, 0, width, 10), Color("#2a2a2a"))
			draw_rect(Rect2(10, -230, width - 20, 220), Color("#191a1e"))
			draw_rect(Rect2(10, -230, width - 20, 220), Color("#3a3a33"), false, 3.0)
			draw_string(UIKit.title_font(), Vector2(30, -150), "HOLLIS", HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0.75, 0.6, 0.32, 0.55))
			draw_string(UIKit.body_font(), Vector2(32, -110), "Seguros · Desde 1931", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.6, 0.6, 0.6, 0.45))
			draw_line(Vector2(width * 0.3, 10), Vector2(width * 0.3, 400), Color("#1e1f22"), 8.0)
			draw_line(Vector2(width * 0.7, 10), Vector2(width * 0.7, 400), Color("#1e1f22"), 8.0)
		_:
			draw_rect(Rect2(0, 0, width, 6), Color("#2e333b"))
			var x2: float = 0.0
			while x2 <= width:
				draw_line(Vector2(x2, 0), Vector2(x2 + 10, 6), Color("#1d2026"), 2.0)
				x2 += 14.0
			draw_line(Vector2(0, -38), Vector2(width, -38), Color("#2e333b"), 2.0)
			draw_line(Vector2(0, 0), Vector2(0, -38), Color("#2e333b"), 2.0)
			draw_line(Vector2(width, 0), Vector2(width, -38), Color("#2e333b"), 2.0)
