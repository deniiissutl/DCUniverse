class_name Gargoyle
extends Node2D
## Atalaya: gárgola de piedra o viga colgante. Punto de enganche y escondite elevado.

var face: int = 1
var style: String = "gargoyle"


func _ready() -> void:
	add_to_group("grapple_points")
	add_to_group("perches")
	z_index = 0


func land_position() -> Vector2:
	if style == "beam":
		return global_position + Vector2(0, -10)
	return global_position + Vector2(face * 18.0, -62)


func is_perch() -> bool:
	return true


var _last_det: bool = false


func _process(_delta: float) -> void:
	if GameState.detective_mode or _last_det:
		queue_redraw()
	_last_det = GameState.detective_mode


func _draw() -> void:
	if style == "beam":
		draw_line(Vector2(-90, 0), Vector2(90, 0), Color("#24272d"), 12.0)
		draw_line(Vector2(-70, 0), Vector2(-70, -300), Color("#1b1d21"), 4.0)
		draw_line(Vector2(70, 0), Vector2(70, -300), Color("#1b1d21"), 4.0)
		draw_rect(Rect2(-14, -8, 28, 16), Color("#30343b"))
	else:
		var f: float = face
		var stone := Color("#2b2f37")
		var dark := Color("#1d2027")
		draw_rect(Rect2(-30, -16, 60, 16), dark)
		# cuerpo encorvado
		draw_colored_polygon(PackedVector2Array([
			Vector2(-22 * f, -16), Vector2(26 * f, -16), Vector2(40 * f, -40),
			Vector2(30 * f, -58), Vector2(-4 * f, -64), Vector2(-26 * f, -44),
		]), stone)
		# ala plegada
		draw_colored_polygon(PackedVector2Array([Vector2(-6 * f, -60), Vector2(-40 * f, -86), Vector2(-30 * f, -50), Vector2(-20 * f, -36)]), dark)
		# cabeza y hocico
		draw_circle(Vector2(42 * f, -56), 11.0, stone)
		draw_colored_polygon(PackedVector2Array([Vector2(48 * f, -60), Vector2(64 * f, -54), Vector2(50 * f, -48)]), stone)
		draw_colored_polygon(PackedVector2Array([Vector2(36 * f, -64), Vector2(32 * f, -80), Vector2(42 * f, -66)]), dark)
		draw_circle(Vector2(46 * f, -58), 2.0, Color(0.05, 0.05, 0.06))
		draw_line(Vector2(-22 * f, -18), Vector2(30 * f, -20), Color(0.56, 0.7, 0.77, 0.12), 2.0)
	if GameState.detective_mode:
		var lp: Vector2 = land_position() - global_position
		draw_arc(lp, 18.0, 0, TAU, 24, DetVision.hi(DetVision.AMBER, 0.6), 2.0, true)
		draw_line(lp + Vector2(0, -26), lp + Vector2(0, -10), DetVision.hi(DetVision.AMBER, 0.6), 2.0)
