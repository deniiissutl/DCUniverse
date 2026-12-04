class_name SmokeCloud
extends Node2D
## Granada de humo: ciega a los enemigos y oculta al jugador.

var t: float = 0.0
var duration: float = 6.0
var radius: float = 30.0
var puffs: Array = []


func _ready() -> void:
	add_to_group("smoke")
	z_index = 20
	var r := RandomNumberGenerator.new()
	for i in 34:
		puffs.append([Vector2(r.randf_range(-1, 1), r.randf_range(-1, 0.2)), r.randf_range(0.5, 1.0), r.randf() * TAU])
	AudioManager.play("smoke", global_position)
	FX.burst(get_parent(), global_position, Color(0.6, 0.65, 0.7, 0.6), 24, 300.0, 1.0, 14.0, -50.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		var en: Node2D = e
		if en.global_position.distance_to(global_position) < 380.0 and en.call("is_in_combat"):
			en.set("lost_timer", 99.0)
			en.call("stun", 0.8)


func contains(p: Vector2) -> bool:
	return t < duration - 0.5 and p.distance_to(global_position + Vector2(0, -90)) < radius


func _process(delta: float) -> void:
	t += delta
	radius = lerpf(radius, 230.0, delta * 3.0)
	if t > duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fade: float = clampf((duration - t) / 1.5, 0.0, 1.0)
	for p in puffs:
		var dir: Vector2 = p[0]
		var s: float = p[1]
		var ph: float = p[2]
		var c: Vector2 = Vector2(dir.x * radius * 0.9, -90.0 + dir.y * radius * 0.8) + Vector2(sin(t * 0.7 + ph) * 12.0, cos(t * 0.5 + ph) * 8.0)
		var rr: float = radius * 0.42 * s
		draw_circle(c, rr, Color(0.42, 0.46, 0.52, 0.11 * fade))
		draw_circle(c, rr * 0.6, Color(0.55, 0.6, 0.66, 0.1 * fade))
