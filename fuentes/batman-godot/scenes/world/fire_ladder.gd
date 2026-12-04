class_name FireLadder
extends Interactable
## Escalera de incendios (parkour sin Batgarra): al interactuar desde abajo,
## Bruce trepa hasta el rellano; desde arriba, baja hasta la calle.
## Origen: pie de la escalera a nivel del suelo.

var height: float = 300.0
var top_offset: float = 60.0   # desplazamiento horizontal del punto de salida arriba


func _ready() -> void:
	super._ready()
	label = "Trepar"
	reach = 90.0
	z_index = -1


func can_interact(p: Node2D) -> bool:
	if not enabled:
		return false
	var top: Vector2 = global_position + Vector2(top_offset, -height)
	var at_bottom: bool = absf(p.global_position.x - global_position.x) < reach and absf(p.global_position.y - global_position.y) < 40.0
	var at_top: bool = absf(p.global_position.x - top.x) < reach and absf(p.global_position.y - top.y) < 40.0
	label = "Bajar" if at_top else "Trepar"
	return at_bottom or at_top


func interact(p: Node2D) -> void:
	if not p.has_method("climb_to"):
		return
	var top: Vector2 = global_position + Vector2(top_offset, -height)
	var going_up: bool = absf(p.global_position.y - global_position.y) < 40.0
	var path := PackedVector2Array()
	if going_up:
		path.append(Vector2(global_position.x, p.global_position.y))
		path.append(Vector2(global_position.x, top.y + 8.0))
		path.append(top)
	else:
		path.append(Vector2(global_position.x, top.y + 8.0))
		path.append(global_position)
	var wounded: bool = p.get("wounded") == true
	p.call("climb_to", path, height / (260.0 if not wounded else 140.0), true)
	AudioManager.play("step", global_position, -12.0)
	used.emit()


func _draw() -> void:
	var rail := Color("#2b2f36")
	draw_line(Vector2(-16, 0), Vector2(-16, -height), rail, 4.0)
	draw_line(Vector2(16, 0), Vector2(16, -height), rail, 4.0)
	var y: float = -18.0
	while y > -height:
		draw_line(Vector2(-16, y), Vector2(16, y), Color("#23272d"), 3.0)
		y -= 26.0
	# indicador sutil para que la ruta de parkour se lea en la oscuridad
	var k: float = 0.5 + 0.5 * sin(_t * 2.5)
	draw_line(Vector2(-16, -height), Vector2(16, -height), Color(0.79, 0.63, 0.29, 0.25 + 0.3 * k), 2.0)
