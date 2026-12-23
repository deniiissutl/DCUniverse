class_name GuardianRig
extends RigBase
## Guardián del Universo (Cámara de los Guardianes, Oa) en vista FRONTAL: mira
## a la cámara desde su podio, no de perfil. Figura pequeña de piel azul y
## cráneo grande y calvo; túnica roja con pechera blanca y el emblema verde del
## Cuerpo, cuello rojo alto y las manos juntas ante el vientre. El anciano
## (`elder`) lleva melena blanca larga a los lados. Flota sobre su podio.
## Es simétrico: `facing` no cambia el dibujo.

const SKIN := Color("#5f86c4")
const SKIN_DK := Color("#33508a")
const SKIN_HI := Color("#9cc0ee")
const ROBE := Color("#a3242c")
const ROBE_DK := Color("#6d151c")
const TABARD := Color("#e8ece6")
const EMBLEM := Color("#1d9a48")
const WHITE_HAIR := Color("#e9ecef")
## Figuras ilustradas de frente; sin PNG se dibuja la versión vectorial.
const FIGURA := "res://assets/art/guardianes/guardian.png"
const FIGURA_ANCIANO := "res://assets/art/guardianes/anciano.png"
const CRANEO := 1.35  # lo alto del cráneo sobre el centro de la cabeza, en radios
const SUELO := 2.0    # bajo de la túnica (y del esqueleto)

## Guardián anciano del centro, con melena blanca (como en la referencia).
var elder: bool = false
var _t: float = 0.0


func _init() -> void:
	super()
	contra_on = false
	torso_len = 44.0
	neck_len = 6.0
	head_r = 16.0
	upper_arm = 24.0
	fore_arm = 22.0
	thigh = 30.0
	shin = 30.0
	size_mul = 0.95
	outline = Color(0.5, 0.8, 1.0, 0.12)
	cull_offscreen = false
	# la figura PNG se reduce mucho en pantalla: mipmaps para que no se pixele
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _update_extra(delta: float) -> void:
	_t += delta
	root_offset = Vector2(0.0, sin(_t * 1.4) * 3.0)


func _draw_back_layer() -> void:
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null:
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -80)) as Vector2)
	draw_texture_rect(g, Rect2(c - Vector2(90, 100), Vector2(180, 200)), false, Color(0.45, 0.75, 1.0, 0.12))


## Espejo horizontal de una lista de puntos (mitad derecha → figura completa).
static func _sym(half: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in half:
		out.append(p)
	for i in range(half.size() - 1, -1, -1):
		var q: Vector2 = half[i]
		if absf(q.x) > 0.01:
			out.append(Vector2(-q.x, q.y))
	return out


func _draw_body() -> void:
	# vista frontal: solo se usan las alturas del esqueleto, centrado en x = 0
	var cy: float = (J["chest"] as Vector2).y
	var hy: float = (J["head"] as Vector2).y
	var r: float = head_r
	var t: Texture2D = RigBase.sprite(FIGURA_ANCIANO if elder else FIGURA)
	if t != null:
		# figura ilustrada (Gemini, `herramientas/guardianes_png.py`): de lo alto del cráneo al
		# bajo de la túnica, que roza el suelo; su propio contorno hace de halo
		if outline_pass:
			return
		var top: float = hy - r * CRANEO
		var h: float = SUELO - top
		var w: float = h * t.get_width() / t.get_height()
		draw_texture_rect(t, Rect2(-w * 0.5, top, w, h), false, _tex_mod(0.0))
		return
	if elder:
		_long_hair(hy, r, true)
	# túnica roja de los hombros al suelo, con vuelo en el bajo
	poly(_sym([Vector2(0, cy - 3), Vector2(14, cy - 2), Vector2(19, cy + 6), Vector2(22, cy + 40),
		Vector2(28, -8), Vector2(31, 0), Vector2(0, 2)]), ROBE)
	if not outline_pass:
		# pechera blanca y pliegues
		flat(_sym([Vector2(0, cy + 2), Vector2(8, cy + 2), Vector2(11, cy + 40), Vector2(14, -1), Vector2(0, 1)]), TABARD)
		for s in [-1.0, 1.0]:
			line(Vector2(s * 20.0, cy + 44), Vector2(s * 25.0, -4), ROBE_DK, 2.0)
			line(Vector2(s * 9.0, cy + 6), Vector2(s * 12.5, -2), Color(0.75, 0.78, 0.74), 1.2)
		# emblema del Cuerpo en la pechera
		var ec := Vector2(0, cy + 17)
		draw_circle(ec, 5.6, shade(TABARD.darkened(0.08)))
		draw_arc(ec, 3.2, 0, TAU, 16, shade(EMBLEM), 1.8, true)
		draw_line(ec + Vector2(-4.2, -4.4), ec + Vector2(4.2, -4.4), shade(EMBLEM), 1.4)
		draw_line(ec + Vector2(-4.2, 4.4), ec + Vector2(4.2, 4.4), shade(EMBLEM), 1.4)
	# mangas que bajan y se juntan ante el vientre; manos unidas
	for s in [-1.0, 1.0]:
		cap(Vector2(s * 16.0, cy + 2), Vector2(s * 14.0, cy + 28), 5.5, 7.0, ROBE.darkened(0.08))
		cap(Vector2(s * 14.0, cy + 28), Vector2(s * 4.5, cy + 36), 7.0, 6.5, ROBE)
	circ(Vector2(-2.5, cy + 37), 4.6, SKIN)
	circ(Vector2(2.5, cy + 37.5), 4.6, SKIN)
	# cuello rojo alto que enmarca la cabeza
	poly(_sym([Vector2(0, cy + 4), Vector2(8, cy + 1), Vector2(13, cy - 6), Vector2(12, cy - 14), Vector2(7, cy - 6), Vector2(0, cy - 2)]), ROBE.darkened(0.12))
	_head(hy, r)


## Cabeza frontal: cúpula craneal ancha, rostro estrecho y serio, orejas
## pequeñas, cejas y ojos hundidos.
func _head(hy: float, r: float) -> void:
	var cy: float = (J["chest"] as Vector2).y
	cap(Vector2(0, cy + 1), Vector2(0, hy + r * 0.7), 5.0, 4.5, SKIN)
	var pts := PackedVector2Array()
	for i in 13:
		var a: float = PI + PI * float(i) / 12.0
		pts.append(Vector2(cos(a) * r * 1.08, hy - r * 0.15 + sin(a) * r * 1.2))
	pts.append(Vector2(r * 0.98, hy + r * 0.25))
	pts.append(Vector2(r * 0.78, hy + r * 0.68))
	pts.append(Vector2(r * 0.42, hy + r * 0.98))
	pts.append(Vector2(0, hy + r * 1.08))
	pts.append(Vector2(-r * 0.42, hy + r * 0.98))
	pts.append(Vector2(-r * 0.78, hy + r * 0.68))
	pts.append(Vector2(-r * 0.98, hy + r * 0.25))
	for s in [-1.0, 1.0]:
		circ(Vector2(s * r * 1.02, hy + r * 0.2), r * 0.2, SKIN_DK)
	poly(pts, SKIN)
	if outline_pass:
		return
	# volumen de la cúpula (luz arriba a la izquierda) y sombra bajo los pómulos
	draw_circle(Vector2(-r * 0.32, hy - r * 0.62), r * 0.42, Color(shade(SKIN_HI), 0.35))
	draw_circle(Vector2(-r * 0.4, hy - r * 0.72), r * 0.18, Color(shade(Color.WHITE), 0.18))
	for s in [-1.0, 1.0]:
		draw_line(Vector2(s * r * 0.62, hy + r * 0.45), Vector2(s * r * 0.4, hy + r * 0.8), Color(shade(SKIN_DK), 0.6), 1.4, true)
		# ceja gruesa y ojo hundido
		draw_line(Vector2(s * r * 0.12, hy + r * 0.02), Vector2(s * r * 0.62, hy - r * 0.08), shade(SKIN_DK), 2.2, true)
		draw_colored_polygon(PackedVector2Array([Vector2(s * r * 0.16, hy + r * 0.16), Vector2(s * r * 0.36, hy + r * 0.1),
			Vector2(s * r * 0.56, hy + r * 0.15), Vector2(s * r * 0.36, hy + r * 0.24)]), shade(Color("#e6f0ff")))
		draw_circle(Vector2(s * r * 0.34, hy + r * 0.17), r * 0.07, shade(Color("#13203a")))
	# ceño, nariz y boca firme
	draw_line(Vector2(0, hy - r * 0.02), Vector2(0, hy - r * 0.3), Color(shade(SKIN_DK), 0.7), 1.2, true)
	draw_line(Vector2(0, hy + r * 0.2), Vector2(-r * 0.06, hy + r * 0.48), shade(SKIN_DK), 1.4, true)
	draw_line(Vector2(-r * 0.13, hy + r * 0.53), Vector2(r * 0.1, hy + r * 0.53), Color(shade(SKIN_DK), 0.9), 1.3, true)
	draw_line(Vector2(-r * 0.26, hy + r * 0.73), Vector2(r * 0.26, hy + r * 0.73), shade(SKIN_DK.darkened(0.2)), 1.6, true)
	# arrugas de la frente
	for k in 2:
		var y: float = hy - r * (0.42 + 0.16 * k)
		draw_line(Vector2(-r * 0.4, y), Vector2(r * 0.4, y), Color(shade(SKIN_DK), 0.35), 1.0, true)
	if elder:
		_long_hair(hy, r, false)


## Melena blanca larga del anciano: detrás de los hombros (back) y mechones
## que caen junto a las mejillas (delante).
func _long_hair(hy: float, r: float, back: bool) -> void:
	if back:
		poly(_sym([Vector2(0, hy - r * 0.6), Vector2(r * 1.1, hy - r * 0.5), Vector2(r * 1.5, hy + r * 0.6),
			Vector2(r * 1.55, hy + r * 2.6), Vector2(r * 0.9, hy + r * 2.3), Vector2(0, hy + r * 1.2)]), WHITE_HAIR.darkened(0.15))
		return
	for s in [-1.0, 1.0]:
		flat(PackedVector2Array([Vector2(s * r * 0.98, hy - r * 0.35), Vector2(s * r * 1.22, hy + r * 0.2),
			Vector2(s * r * 1.3, hy + r * 1.6), Vector2(s * r * 1.02, hy + r * 1.9), Vector2(s * r * 0.9, hy + r * 0.8)]), WHITE_HAIR)
		for k in 3:
			var x: float = s * r * (1.0 + 0.1 * k)
			draw_line(Vector2(x, hy), Vector2(x + s * 2.0, hy + r * (1.3 + 0.15 * k)), Color(shade(Color("#aeb6bd")), 0.7), 1.0, true)
