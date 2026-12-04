class_name StoryPoint
extends Interactable
## Punto de interés narrativo (retrato, periódico, puerta, informante…):
## marcador dorado que late sobre el objeto mientras no se haya usado.
## Al interactuar emite «used»; si one_shot, se desactiva solo.

var one_shot: bool = true
var marker_offset: Vector2 = Vector2(0, -150)
var marker_color: Color = Color("#C9A24B")
var done: bool = false


func _ready() -> void:
	super._ready()
	z_index = 6


func interact(p: Node2D) -> void:
	if not enabled:
		return
	if one_shot:
		done = true
		enabled = false
	super.interact(p)


func _draw() -> void:
	if done or not enabled:
		return
	var k: float = 0.5 + 0.5 * sin(_t * 3.2)
	var c: Vector2 = anchor + marker_offset + Vector2(0, -6.0 * k)
	var col := Color(marker_color.r, marker_color.g, marker_color.b, 0.55 + 0.45 * k)
	var d := PackedVector2Array([c + Vector2(0, -11), c + Vector2(9, 0), c + Vector2(0, 11), c + Vector2(-9, 0)])
	draw_colored_polygon(d, col)
	draw_arc(c, 18.0 + 4.0 * k, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.35 * (1.0 - k)), 2.0, true)
