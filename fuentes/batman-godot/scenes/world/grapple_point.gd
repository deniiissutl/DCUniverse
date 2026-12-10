class_name GrapplePoint
extends Node2D
## Saliente de azotea: el gancho te deja de pie sobre la cornisa.


func _ready() -> void:
	add_to_group("grapple_points")


func land_position() -> Vector2:
	return global_position + Vector2(0, -2)


func is_perch() -> bool:
	return false


var _last_det: bool = false


func _process(_delta: float) -> void:
	if GameState.detective_mode or _last_det:
		queue_redraw()
	_last_det = GameState.detective_mode


func _draw() -> void:
	draw_rect(Rect2(-6, -6, 12, 8), Color("#2f343c"))
	if GameState.detective_mode:
		draw_arc(Vector2(0, -2), 14.0, 0, TAU, 20, DetVision.hi(DetVision.AMBER, 0.6), 2.0, true)
