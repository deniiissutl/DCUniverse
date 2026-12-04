class_name StreetLamp
extends Node2D
## Farola / lámpara colgante. Ilumina con sombras dinámicas, define zonas de
## luz para el sigilo y puede romperse con un disco o apagarse desde un fusible.

var radius: float = 430.0
var hanging: bool = false
var pole_height: float = 360.0
var color: Color = Color(1.0, 0.8, 0.52)
var energy: float = 1.35
var powered: bool = true
var broken: bool = false
var faulty: bool = false
var light: PointLight2D
var _flick: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	add_to_group("lights")
	z_index = -1
	light = PointLight2D.new()
	light.texture = FX.radial_texture()
	light.texture_scale = radius / 128.0
	light.energy = energy
	light.color = color
	light.position = head_pos() + Vector2(0, 14)
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_color = Color(0, 0, 0, 0.85)
	add_child(light)


func head_pos() -> Vector2:
	if hanging:
		return Vector2(0, 0)
	return Vector2(46, -pole_height)


func is_lit() -> bool:
	return powered and not broken


func light_at(p: Vector2) -> float:
	if not is_lit():
		return 0.0
	var h: Vector2 = global_position + head_pos()
	var d: float = h.distance_to(p)
	var v: float = clampf(1.0 - d / (radius * 0.72), 0.0, 1.0)
	if p.y < h.y - 30.0:
		v *= 0.35
	return v * (0.6 + 0.4 * light.energy / energy)


func hit_by_disc(a: Vector2, b: Vector2) -> bool:
	if broken:
		return false
	var h: Vector2 = global_position + head_pos()
	if Geometry2D.get_closest_point_to_segment(h, a, b).distance_to(h) < 30.0:
		break_lamp()
		return true
	return false


func break_lamp() -> void:
	if broken:
		return
	broken = true
	light.enabled = false
	FX.sparks(get_parent(), global_position + head_pos())
	AudioManager.play("glass", global_position + head_pos())
	GameState.make_noise(global_position + head_pos(), 480.0, "cristal")
	queue_redraw()


func set_powered(on: bool) -> void:
	powered = on
	light.enabled = is_lit()
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if not is_lit():
		return
	var e: float = energy
	if faulty:
		_flick -= delta
		if _flick <= 0.0:
			_flick = randf_range(0.05, 3.5)
		if _flick < 0.12:
			e *= 0.15
	e *= 0.96 + sin(_t * 23.0) * 0.02
	light.energy = e
	if faulty:
		queue_redraw()


func _draw() -> void:
	var lit: bool = is_lit() and light.energy > energy * 0.5
	var bulb := Color(1.0, 0.86, 0.6) if lit else Color(0.15, 0.15, 0.17)
	if hanging:
		draw_line(Vector2(0, -400), Vector2(0, -10), Color("#16181c"), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-30, 8), Vector2(-12, -12), Vector2(12, -12), Vector2(30, 8)]), Color("#2a2e35"))
		draw_circle(Vector2(0, 10), 8.0, bulb)
		if lit:
			draw_colored_polygon(PackedVector2Array([Vector2(-26, 10), Vector2(26, 10), Vector2(110, 380), Vector2(-110, 380)]), Color(1.0, 0.85, 0.55, 0.035))
		return
	var pole := Color("#15171b")
	draw_rect(Rect2(-6, -pole_height, 12, pole_height), pole)
	draw_rect(Rect2(-12, -30, 24, 30), pole)
	draw_line(Vector2(0, -pole_height + 6), Vector2(40, -pole_height - 6), pole, 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(24, -pole_height - 6), Vector2(68, -pole_height - 6), Vector2(60, -pole_height + 10), Vector2(32, -pole_height + 10)]), Color("#22252b"))
	if broken:
		draw_line(Vector2(36, -pole_height + 10), Vector2(50, -pole_height + 16), Color(0.5, 0.55, 0.6), 1.5)
	else:
		draw_rect(Rect2(34, -pole_height + 8, 24, 6), bulb)
		if lit:
			draw_colored_polygon(PackedVector2Array([Vector2(32, -pole_height + 14), Vector2(60, -pole_height + 14), Vector2(170, -10), Vector2(-80, -10)]), Color(1.0, 0.85, 0.55, 0.04))
