class_name GameCamera
extends Camera2D
## Cámara cinematográfica: anticipación según la orientación, suavizado,
## temblor y paneos para escenas.

var target: Node2D = null
var look_ahead: float = 170.0
var y_offset: float = -190.0
var cinematic: bool = false
## Control manual (CinematicManager mueve la posición y el zoom con tweens).
var manual: bool = false
var cine_pos: Vector2 = Vector2.ZERO
var _shake: float = 0.0
var _shake_t: float = 0.0
var _ahead: float = 0.0


func _ready() -> void:
	limit_smoothed = true


func shake(amount: float, duration: float) -> void:
	_shake = maxf(_shake, amount)
	_shake_t = maxf(_shake_t, duration)


func snap_to_target() -> void:
	if target != null:
		global_position = target.global_position + Vector2(0, y_offset)
		reset_smoothing()


func _process(delta: float) -> void:
	var goal: Vector2
	if manual:
		pass
	elif cinematic:
		goal = cine_pos
		global_position = global_position.lerp(goal, clampf(delta * 1.6, 0.0, 1.0))
	elif target != null:
		var f: float = float(target.get("facing")) if target.get("facing") != null else 1.0
		_ahead = lerpf(_ahead, f * look_ahead, clampf(delta * 1.8, 0.0, 1.0))
		goal = target.global_position + Vector2(_ahead, y_offset)
		var k: float = clampf(delta * 5.0, 0.0, 1.0)
		global_position = Vector2(lerpf(global_position.x, goal.x, k), lerpf(global_position.y, goal.y, clampf(delta * 3.5, 0.0, 1.0)))
	if _shake_t > 0.0:
		_shake_t -= delta
		offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
		_shake = lerpf(_shake, 0.0, clampf(delta * 6.0, 0.0, 1.0))
	else:
		offset = Vector2.ZERO
