class_name Interactable
extends Node2D
## Base de objetos interactuables (tecla de interacción). Algunos requieren
## mantener pulsado (hold) o tener activo el modo detective.

signal used

var label: String = "Interactuar"
var hold: float = 0.0
var reach: float = 110.0
var needs_detective: bool = false
var enabled: bool = true
var anchor: Vector2 = Vector2.ZERO
var _t: float = 0.0


func _ready() -> void:
	add_to_group("interactables")


func can_interact(p: Node2D) -> bool:
	if not enabled:
		return false
	if needs_detective and not GameState.detective_mode:
		return false
	return (global_position + anchor).distance_to(p.global_position) < reach


func get_label() -> String:
	return label


func get_hold() -> float:
	return hold


func interact(_p: Node2D) -> void:
	used.emit()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
