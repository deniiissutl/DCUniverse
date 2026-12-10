class_name Gargoyle
extends Node2D
## Atalaya: gárgola de piedra o viga colgante. Punto de enganche y escondite elevado.

var face: int = 1
var style: String = "gargoyle"
## Altura del soporte bajo la gárgola hasta el tejado o muro que la sostiene
## (0 = sin soporte: la gárgola está empotrada en una cornisa existente).
## Se dibuja una chimenea de ladrillo con flejes de acero, ménsula de piedra
## bajo el pedestal y zapata anclada al tejado.
var support: float = 0.0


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
	if support > 0.0 and style != "beam":
		_draw_support()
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
		if support > 0.0:
			# Visión Detective: la estructura que sostiene la atalaya
			draw_rect(Rect2(-26, 0, 52, support), DetVision.hi(DetVision.AMBER, 0.18), false, 1.5)
		var lp: Vector2 = land_position() - global_position
		draw_arc(lp, 18.0, 0, TAU, 24, DetVision.hi(DetVision.AMBER, 0.6), 2.0, true)
		draw_line(lp + Vector2(0, -26), lp + Vector2(0, -10), DetVision.hi(DetVision.AMBER, 0.6), 2.0)


## Chimenea industrial de ladrillo que nace del tejado y sostiene la gárgola.
func _draw_support() -> void:
	var h: float = support
	var brick := Color("#1e2128")
	var mortar := Color("#15171c")
	var shade_c := Color("#14161b")
	var steel := Color("#2d323c")
	# zapata atornillada al tejado
	draw_rect(Rect2(-38, h - 10.0, 76, 10), steel.darkened(0.2))
	for bx in [-30.0, 30.0]:
		draw_circle(Vector2(bx, h - 5.0), 2.5, steel.lightened(0.15))
	# fuste de ladrillo
	draw_rect(Rect2(-26, 4, 52, h - 14.0), brick)
	draw_rect(Rect2(10, 4, 16, h - 14.0), shade_c)   # cara en sombra
	var y: float = 14.0
	var row: int = 0
	while y < h - 12.0:
		draw_line(Vector2(-26, y), Vector2(26, y), mortar, 1.0)
		var off: float = 0.0 if row % 2 == 0 else 13.0
		var x: float = -26.0 + off
		while x < 26.0:
			draw_line(Vector2(x, y - 10.0), Vector2(x, y), mortar, 1.0)
			x += 26.0
		y += 10.0
		row += 1
	# flejes de acero cada 70 px
	var b: float = 40.0
	while b < h - 24.0:
		draw_rect(Rect2(-29, b, 58, 5), steel)
		draw_line(Vector2(-29, b), Vector2(29, b), Color(0.56, 0.7, 0.77, 0.12), 1.0)
		b += 70.0
	# ménsula de piedra bajo el pedestal de la gárgola
	draw_colored_polygon(PackedVector2Array([Vector2(-38, 0), Vector2(38, 0), Vector2(28, 16), Vector2(-28, 16)]), Color("#2b2f37"))
	draw_line(Vector2(-38, 0), Vector2(38, 0), Color(0.56, 0.7, 0.77, 0.14), 2.0)
	# contorno de la ciudad en el borde iluminado
	draw_line(Vector2(-26, 16), Vector2(-26, h - 10.0), Color(0.56, 0.7, 0.77, 0.10), 2.0)
