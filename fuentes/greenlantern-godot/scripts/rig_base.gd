class_name RigBase
extends Node2D
## Esqueleto procedural 2D. Cada personaje se dibuja con vectores a partir de
## ángulos articulares (poses) que se interpolan suavemente. Esto da animación
## fluida en alta resolución sin hojas de sprites (sustituibles más adelante).
##
## Convención: espacio "cuerpo", +x = hacia delante, 0 rad = miembro colgando.

const POSE_KEYS: Array[String] = ["lean", "head", "l_sh", "l_el", "r_sh", "r_el", "l_hip", "l_knee", "r_hip", "r_knee", "drop"]

var facing: int = 1
var pose: Dictionary = _zero_pose()
var target_pose: Dictionary = _zero_pose()
var blend_speed: float = 16.0
var root_rot: float = 0.0
var root_offset: Vector2 = Vector2.ZERO
var outline: Color = Color(0, 0, 0, 0)
var flash: float = 0.0
var size_mul: float = 1.0
var jitter: float = 0.0
var tint: Color = Color(1, 1, 1, 1)

var torso_len: float = 60.0
## Ángulo máximo del hombro (rad; 3,14 = brazo recto arriba). Los personajes de cabeza grande lo
## bajan para que el brazo levantado pase por delante de la cabeza y no la tape.
var arm_max: float = 9.0
## Inclinación máxima de la cabeza hacia delante (rad): con la cabeza grande, al agacharse
## el hocico no baja sobre el puño.
var head_max: float = 9.0
## Oscurecido de las piezas de las extremidades de atrás (0 = sin oscurecer). Con el guante blanco
## un valor alto lo vuelve gris apagado.
var back_dark: float = 0.32
var neck_len: float = 10.0
var head_r: float = 15.0
var upper_arm: float = 34.0
var fore_arm: float = 32.0
var thigh: float = 46.0
var shin: float = 46.0

var J: Dictionary = {}
var body_xf: Transform2D = Transform2D.IDENTITY
var outline_pass: bool = false
var _jit: Vector2 = Vector2.ZERO
## Rasgos suaves (mujeres y niños): sin sombra marcada de mandíbula y con labios.
var soft_face: bool = false
## Fuera de pantalla no se recalcula el esqueleto ni se redibuja cada frame
## (solo 1 de cada 6, para que las manos sigan disponibles para disparos).
var cull_offscreen: bool = true
var _cull_n: int = 0
## Luz de contorno: el canto que da a la luz de la escena (`Ambiente.luz`). Se apaga en
## hologramas, miedos y figuras que ya traen su propia luz.
var contra_on: bool = true
const CONTRA := 1.5                # cuánto asoma (px): más, y el personaje parece una pegatina
const CONTRA_K := 0.5              # fuerza sobre `Ambiente.luz`
var _engorde: float = 3.5          # grosor del contorno en la pasada de silueta
var _puestas: Array = []           # [textura, transformación] de las piezas PNG de este fotograma
var _contra: Contra = null


static func _zero_pose() -> Dictionary:
	var d: Dictionary = {}
	for k in POSE_KEYS:
		d[k] = 0.0
	return d


func _init() -> void:
	for k in POSE_KEYS:
		if not pose.has(k):
			pose[k] = 0.0
		if not target_pose.has(k):
			target_pose[k] = 0.0


func set_pose(p: Dictionary, speed: float = 16.0) -> void:
	blend_speed = speed
	for k in p.keys():
		target_pose[k] = p[k]


func snap_pose() -> void:
	for k in POSE_KEYS:
		pose[k] = target_pose[k]


func _process(delta: float) -> void:
	var t: float = clampf(delta * blend_speed, 0.0, 1.0)
	for k in POSE_KEYS:
		pose[k] = lerpf(float(pose[k]), float(target_pose[k]), t)
	flash = maxf(0.0, flash - delta * 5.0)
	if _culled():
		return
	if jitter > 0.0:
		_jit = Vector2(randf_range(-jitter, jitter), randf_range(-jitter * 0.4, jitter * 0.4))
	else:
		_jit = Vector2.ZERO
	_compute_joints()
	_update_extra(delta)
	queue_redraw()


## Personaje lejos de la cámara (con margen): ahorra CPU en equipos modestos.
func _culled() -> bool:
	if not cull_offscreen or J.is_empty() or not is_inside_tree():
		return false
	var vr: Rect2 = get_viewport().get_visible_rect()
	var p: Vector2 = get_global_transform_with_canvas().origin
	var m: float = 420.0 * maxf(size_mul, 1.0)
	if vr.grow(m).has_point(p):
		_cull_n = 0
		return false
	_cull_n += 1
	return _cull_n % 6 != 0


static func limb_dir(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))


func _compute_joints() -> void:
	var lh: float = pose["l_hip"]
	var lk: float = pose["l_knee"]
	var rh: float = pose["r_hip"]
	var rk: float = pose["r_knee"]
	var lean: float = pose["lean"]
	var hd: float = minf(float(pose["head"]), head_max)
	var ext_l: float = thigh * cos(lh) + shin * cos(lh - lk)
	var ext_r: float = thigh * cos(rh) + shin * cos(rh - rk)
	var pelvis := Vector2(0.0, -maxf(ext_l, ext_r) + float(pose["drop"]))
	J["pelvis"] = pelvis
	J["l_knee"] = pelvis + limb_dir(lh) * thigh
	J["l_foot"] = J["l_knee"] + limb_dir(lh - lk) * shin
	J["r_knee"] = pelvis + limb_dir(rh) * thigh
	J["r_foot"] = J["r_knee"] + limb_dir(rh - rk) * shin
	var up := Vector2(sin(lean), -cos(lean))
	var chest: Vector2 = pelvis + up * torso_len
	J["up"] = up
	J["fwd"] = Vector2(-up.y, up.x)
	J["chest"] = chest
	J["head"] = chest + Vector2(sin(lean + hd), -cos(lean + hd)) * (neck_len + head_r)
	J["head_up"] = Vector2(sin(lean + hd), -cos(lean + hd))
	var sh: Vector2 = chest - up * 5.0
	J["shoulder"] = sh
	var la: float = minf(float(pose["l_sh"]) + lean, arm_max)
	var ra: float = minf(float(pose["r_sh"]) + lean, arm_max)
	J["l_elbow"] = sh + limb_dir(la) * upper_arm
	J["l_hand"] = J["l_elbow"] + limb_dir(la + float(pose["l_el"])) * fore_arm
	J["r_elbow"] = sh + limb_dir(ra) * upper_arm
	J["r_hand"] = J["r_elbow"] + limb_dir(ra + float(pose["r_el"])) * fore_arm
	var pivot := Vector2(0.0, -70.0 * size_mul)
	body_xf = Transform2D(0.0, root_offset + _jit) * Transform2D(0.0, pivot) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -pivot) * Transform2D(0.0, Vector2(facing * size_mul, size_mul), 0.0, Vector2.ZERO)


## Brazo de dos huesos: codo y mano para llegar de `s` a `t` (el codo cae abajo y atrás). Sirve para
## que una mano sujete algo en vez de quedar donde diga la pose.
static func dos_huesos(s: Vector2, t: Vector2, l1: float, l2: float) -> Array[Vector2]:
	var d: Vector2 = t - s
	var r: float = clampf(d.length(), absf(l1 - l2) + 0.5, l1 + l2 - 0.4)
	var u: Vector2 = d.normalized() if d.length_squared() > 0.01 else Vector2.DOWN
	var al: float = acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0))
	return [s + u.rotated(al) * l1, s + u * r]


## Posición de una articulación en coordenadas globales.
func joint_global(joint_name: String) -> Vector2:
	if not J.has(joint_name):
		return global_position
	return to_global(body_xf * (J[joint_name] as Vector2))


## Dónde quedará una articulación cuando acabe de llegar a la pose pedida, mirando hacia `lado`.
func joint_destino(joint_name: String, lado: int) -> Vector2:
	var p: Dictionary = pose
	pose = target_pose
	facing = lado
	_compute_joints()
	var g: Vector2 = joint_global(joint_name)
	pose = p
	_compute_joints()
	return g


func _update_extra(_delta: float) -> void:
	pass


func _draw() -> void:
	if J.is_empty():
		_compute_joints()
	_draw_back_layer()
	draw_set_transform_matrix(body_xf)
	if outline.a > 0.01:
		outline_pass = true
		_draw_body()
		outline_pass = false
	_puestas.clear()
	var luz: Color = _luz_contra()
	if luz.a > 0.01 and Game.perf() == 0 and not _con_piezas():   # repite el dibujo entero: solo en Alto
		_contra_vector(luz)
	_draw_body()
	if _contra != null or not _puestas.is_empty():
		_contra_piezas(luz)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_overlay()


func _draw_back_layer() -> void:
	pass


## ¿El cuerpo son piezas PNG? (`HalRig`); si no, la silueta sale del dibujo vectorial.
func _con_piezas() -> bool:
	return false


func _luz_contra() -> Color:
	var nada := Color(0, 0, 0, 0)
	if not contra_on or material != null or Ambiente.luz.a <= 0.01 or Game.perf() >= 2:
		return nada
	var p := get_parent() as CanvasItem
	var a: float = modulate.a * self_modulate.a * (p.modulate.a if p != null else 1.0)
	if a <= 0.94:
		return nada   # a medio transparentar se vería a través
	# el tinte del personaje no debe quemar el filo: es luz de la escena, no de su ropa
	var m: Color = modulate
	var l: Color = Ambiente.luz
	return Color(l.r / maxf(m.r, 1.0), l.g / maxf(m.g, 1.0), l.b / maxf(m.b, 1.0), l.a * CONTRA_K)


func _corrido(k: float = 1.0) -> Transform2D:
	return Transform2D(0.0, Ambiente.luz_dir * CONTRA * k * maxf(size_mul, 0.7))


func _contra_vector(luz: Color) -> void:
	var xf: Transform2D = body_xf
	var ol: Color = outline
	# los vectores no llevan suavizado en el canto: menos salto y menos fuerza que las piezas
	body_xf = _corrido(0.62) * body_xf
	outline = Color(luz, luz.a * 0.5)
	_engorde = 0.0
	outline_pass = true
	draw_set_transform_matrix(body_xf)
	_draw_body()
	outline_pass = false
	_engorde = 3.5
	outline = ol
	body_xf = xf
	draw_set_transform_matrix(body_xf)


func _contra_piezas(luz: Color) -> void:
	if _contra == null:
		_contra = Contra.new()
		_contra.show_behind_parent = true
		_contra.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/contorno.gdshader")
		_contra.material = m
		add_child(_contra)
	_puestas = _contra.poner(_puestas, _corrido(), luz)


## Silueta de las piezas, detrás del personaje. Se redibuja solo cuando lo hace él.
class Contra extends Node2D:
	var piezas: Array = []
	var corrido := Transform2D.IDENTITY
	var luz := Color(0, 0, 0, 0)

	## Se queda con la lista y devuelve la anterior para reutilizarla.
	func poner(p: Array, c: Transform2D, l: Color) -> Array:
		visible = l.a > 0.01 and not p.is_empty()
		if not visible:
			return p
		var libre: Array = piezas
		piezas = p
		corrido = c
		luz = l
		queue_redraw()
		return libre

	func _draw() -> void:
		for e: Array in piezas:
			draw_set_transform_matrix(corrido * (e[1] as Transform2D))
			draw_texture(e[0], Vector2.ZERO, luz)


func _draw_body() -> void:
	pass


func _draw_overlay() -> void:
	pass


# ---------------------------------------------------------------- piezas PNG

## Piezas recortables generadas con herramientas/generar_arte.py (sombreado
## neo-noir, Kevlar, carbono y luz de contorno). Cada extremidad se dibuja como
## una textura orientada de la articulación «a» a la «b».
static var _tex_cache: Dictionary = {}


static func sprite(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


## Mancha redonda de borde difuso (humo, resplandores): sustituye a draw_circle donde el
## borde duro cantaba. `r` es el radio aparente. Mezcla normal, no aditiva.
static func mancha(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var g: Texture2D = sprite("res://assets/art/glow.png")
	if g == null:
		ci.draw_circle(c, r, col)
		return
	var h: float = r * 1.8
	ci.draw_texture_rect(g, Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), false, col)


## Medidas en unidades de juego de cada PNG: [ancho, margen sobre la articulación].
const LIMB_TEX := {"upper_arm": [26.0, 11.0], "forearm": [30.0, 13.0], "thigh": [32.0, 13.0], "shin": [28.0, 10.0]}


func tex_limb(folder: String, part: String, a: Vector2, b: Vector2, darken: float = 0.0, w_mul: float = 1.0) -> void:
	var t: Texture2D = sprite("res://assets/sprites/%s/%s.png" % [folder, part])
	if t == null:
		return
	var d: Vector2 = b - a
	var ln: float = maxf(d.length(), 1.0)
	var w: float = float(LIMB_TEX[part][0]) * w_mul
	var pad: float = float(LIMB_TEX[part][1])
	draw_set_transform_matrix(body_xf * Transform2D(d.angle() - PI * 0.5, a))
	draw_texture_rect(t, Rect2(-w * 0.5, -pad, w, ln + pad * 2.0), false, _tex_mod(darken))
	draw_set_transform_matrix(body_xf)


## Pieza libre: «down» es la dirección hacia la que apunta el +y del PNG.
func tex_part(folder: String, part: String, origin: Vector2, down: Vector2, rect: Rect2, darken: float = 0.0) -> void:
	var t: Texture2D = sprite("res://assets/sprites/%s/%s.png" % [folder, part])
	if t == null:
		return
	draw_set_transform_matrix(body_xf * Transform2D(down.angle() - PI * 0.5, origin))
	draw_texture_rect(t, rect, false, _tex_mod(darken))
	draw_set_transform_matrix(body_xf)


func _tex_mod(darken: float) -> Color:
	var c: Color = shade(Color(1, 1, 1, 1))
	if darken > 0.0:
		c = Color(c.r * (1.0 - darken), c.g * (1.0 - darken), c.b * (1.0 - darken), c.a)
	return c


# ---------------------------------------------------------------- primitivas

func shade(base: Color) -> Color:
	var c: Color = base * tint
	c.a = base.a
	if flash > 0.0:
		c = c.lerp(Color(1, 1, 1, c.a), flash * 0.7)
	return c


## Luz principal en espacio cuerpo: desde arriba y ligeramente por delante.
## Cada pieza se sombrea por vértice (degradado) según hacia dónde mira su borde.
const KEY_LIGHT := Vector2(0.38, -0.925)


## Color de una superficie cuya normal apunta hacia «n».
func lit(col: Color, n: Vector2) -> Color:
	var k: float = n.dot(KEY_LIGHT)
	var c: Color = col.lightened(0.2 * k) if k > 0.0 else col.darkened(-0.36 * k)
	c.a = col.a
	return shade(c)


func cap(a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	if outline_pass:
		ra += _engorde
		rb += _engorde
	var d: Vector2 = b - a
	if d.length_squared() < 0.01:
		draw_circle(a, maxf(ra, rb), outline if outline_pass else shade(col))
		return
	var n: Vector2 = d.orthogonal().normalized()
	var pts := PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra])
	if outline_pass:
		draw_primitive(pts, PackedColorArray([outline, outline, outline, outline]), PackedVector2Array())
		draw_circle(a, ra, outline)
		draw_circle(b, rb, outline)
		return
	# extremos redondeados con el tono de su lado; cuerpo con degradado de luz a sombra
	var c1: Color = lit(col, n)
	var c2: Color = lit(col, -n)
	var mid: Color = c1.lerp(c2, 0.5)
	draw_circle(a, ra, mid)
	draw_circle(b, rb, mid)
	draw_primitive(pts, PackedColorArray([c1, c1, c2, c2]), PackedVector2Array())


func circ(p: Vector2, r: float, col: Color) -> void:
	if outline_pass:
		draw_circle(p, r + _engorde, outline)
	else:
		draw_circle(p, r, lit(col, Vector2.ZERO))
		if r >= 4.0:
			# volumen: sombra propia abajo-atrás y brillo arriba-delante
			draw_circle(p - KEY_LIGHT * r * 0.18, r * 0.84, Color(lit(col, -KEY_LIGHT), 0.35))
			draw_circle(p + KEY_LIGHT * r * 0.26, r * 0.6, Color(lit(col, KEY_LIGHT), 0.25))


func poly(pts: PackedVector2Array, col: Color) -> void:
	if outline_pass:
		var closed: PackedVector2Array = pts.duplicate()
		closed.append(pts[0])
		if _engorde < 3.0:
			draw_colored_polygon(pts, outline)
		if _engorde > 0.0:
			draw_polyline(closed, outline, _engorde * 2.0, true)
		return
	var ctr := Vector2.ZERO
	for v in pts:
		ctr += v
	ctr /= float(pts.size())
	var cols := PackedColorArray()
	for v in pts:
		var dv: Vector2 = v - ctr
		cols.append(lit(col, dv.normalized() if dv.length_squared() > 0.01 else Vector2.ZERO))
	if pts.size() == 3 or pts.size() == 4:
		draw_primitive(pts, cols, PackedVector2Array())
	else:
		draw_polygon(pts, cols)


## Pieza plana sin sombreado (detalles pequeños: botones, emblemas, costuras).
func flat(pts: PackedVector2Array, col: Color) -> void:
	if outline_pass:
		return
	draw_colored_polygon(pts, shade(col))


# ---------------------------------------------------------------- cabeza de perfil

## Silueta de cabeza humana de perfil (mirando a +x), en unidades del radio.
## Nuca, cráneo, frente, nariz, labios, barbilla y mandíbula.
const HEAD_PROFILE: Array[Vector2] = [
	Vector2(-0.94, 0.08), Vector2(-0.9, 0.48), Vector2(-0.6, 0.86), Vector2(-0.12, 1.02),
	Vector2(0.38, 0.95), Vector2(0.74, 0.7), Vector2(0.9, 0.42), Vector2(0.93, 0.2),
	Vector2(1.02, 0.1), Vector2(1.2, -0.16), Vector2(1.17, -0.24), Vector2(1.0, -0.29),
	Vector2(1.05, -0.39), Vector2(1.0, -0.47), Vector2(1.03, -0.56), Vector2(0.98, -0.72),
	Vector2(0.84, -0.86), Vector2(0.55, -0.92), Vector2(0.18, -0.84), Vector2(-0.12, -0.6),
	Vector2(-0.48, -0.5), Vector2(-0.82, -0.26),
]


func head_shape(H: Vector2, hu: Vector2, hf: Vector2, r: float, jaw: float = 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in HEAD_PROFILE:
		var x: float = v.x
		var y: float = v.y
		if y < -0.3:
			# mandíbula más ancha y cuadrada (jaw > 1) o más fina (jaw < 1)
			x = x * jaw + (jaw - 1.0) * 0.12
			y = y * (0.92 + jaw * 0.08)
		out.append(H + hf * x * r + hu * y * r)
	return out


## Cabeza completa: silueta sombreada, oreja, ojo, ceja, mejilla y boca.
func draw_profile_head(H: Vector2, hu: Vector2, hf: Vector2, r: float, skin_col: Color, brow_col: Color, jaw: float = 1.0, gaunt: bool = false, eye_open: float = 1.0) -> void:
	var shape: PackedVector2Array = head_shape(H, hu, hf, r, jaw)
	poly(shape, skin_col)
	if outline_pass:
		return
	var P := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	# sombra de la mejilla y la mandíbula (plano inferior de la cara)
	var cheek := PackedVector2Array([P.call(0.15, -0.2), P.call(0.72, -0.34), P.call(0.86 * jaw, -0.8), P.call(0.5, -0.9), P.call(0.12, -0.8), P.call(-0.12, -0.56)])
	draw_colored_polygon(cheek, Color(lit(skin_col, -KEY_LIGHT), 0.14 if soft_face else (0.32 if not gaunt else 0.6)))
	if gaunt:
		draw_line(P.call(0.38, -0.08), P.call(0.72, -0.44), Color(lit(skin_col.darkened(0.45), Vector2.ZERO), 0.8), maxf(1.2, r * 0.09), true)
	# oreja
	var ear_c: Vector2 = P.call(-0.16, 0.02)
	var ear := PackedVector2Array()
	for k in 10:
		var a: float = TAU * float(k) / 10.0
		ear.append(ear_c + hf * cos(a) * r * 0.17 + hu * sin(a) * r * 0.27)
	draw_colored_polygon(ear, lit(skin_col.darkened(0.12), Vector2.ZERO))
	draw_arc(ear_c, r * 0.13, -1.2, 1.9, 6, lit(skin_col.darkened(0.4), Vector2.ZERO), maxf(1.0, r * 0.06), true)
	# cuenca y ojo almendrado
	draw_circle(P.call(0.66, 0.2), r * 0.2, Color(lit(skin_col.darkened(0.3), Vector2.ZERO), 0.55))
	var eh: float = 0.09 * clampf(eye_open, 0.08, 1.0)
	var eye := PackedVector2Array([P.call(0.52, 0.2), P.call(0.68, 0.2 + eh), P.call(0.8, 0.21), P.call(0.68, 0.2 - eh * 0.8)])
	draw_colored_polygon(eye, shade(Color("#ece6dc")))
	draw_circle(P.call(0.72, 0.2), r * 0.075 * clampf(eye_open * 1.4, 0.3, 1.0), shade(Color("#1a1412")))
	# ceja
	draw_line(P.call(0.46, 0.38 - (0.06 if gaunt else 0.0)), P.call(0.88, 0.33 - (0.08 if gaunt else 0.0)), shade(brow_col), maxf(1.4, r * 0.12), true)
	# boca
	if soft_face:
		draw_line(P.call(0.9, -0.42), P.call(1.02, -0.43), shade(Color("#8a4a48")), maxf(1.2, r * 0.1), true)
	else:
		draw_line(P.call(0.88, -0.46), P.call(1.0, -0.45), lit(skin_col.darkened(0.42), Vector2.ZERO), maxf(1.0, r * 0.07), true)
	# luz de contorno en la frente y la nariz
	draw_polyline(PackedVector2Array([P.call(0.38, 0.95), P.call(0.74, 0.7), P.call(0.9, 0.42), P.call(0.93, 0.2), P.call(1.02, 0.1), P.call(1.2, -0.16)]), Color(1.0, 0.92, 0.82, 0.18), maxf(1.0, r * 0.08), true)


## Peinados en unidades del radio (mismo sistema que HEAD_PROFILE): cubren la
## nuca y la coronilla siguiendo el cráneo y dejan libre la oreja.
const HAIR := {
	"short": [Vector2(-0.99, -0.02), Vector2(-0.99, 0.5), Vector2(-0.68, 0.94), Vector2(-0.14, 1.12), Vector2(0.42, 1.04),
		Vector2(0.8, 0.78), Vector2(0.86, 0.6), Vector2(0.56, 0.66), Vector2(0.18, 0.7), Vector2(-0.12, 0.52),
		Vector2(-0.36, 0.34), Vector2(-0.52, 0.06), Vector2(-0.76, -0.1)],
	"slick": [Vector2(-0.99, 0.0), Vector2(-0.98, 0.52), Vector2(-0.66, 0.97), Vector2(-0.1, 1.13), Vector2(0.46, 1.03),
		Vector2(0.82, 0.74), Vector2(0.84, 0.64), Vector2(0.5, 0.74), Vector2(0.1, 0.74), Vector2(-0.14, 0.54),
		Vector2(-0.36, 0.34), Vector2(-0.5, 0.08), Vector2(-0.74, -0.08)],
	"parted": [Vector2(-1.0, -0.02), Vector2(-1.0, 0.52), Vector2(-0.7, 0.97), Vector2(-0.12, 1.16), Vector2(0.5, 1.06),
		Vector2(0.86, 0.76), Vector2(0.9, 0.58), Vector2(0.64, 0.7), Vector2(0.3, 0.86), Vector2(0.06, 0.72),
		Vector2(-0.14, 0.52), Vector2(-0.36, 0.34), Vector2(-0.52, 0.06), Vector2(-0.78, -0.12)],
	"boy": [Vector2(-1.02, -0.04), Vector2(-1.02, 0.56), Vector2(-0.7, 1.0), Vector2(-0.1, 1.18), Vector2(0.52, 1.1),
		Vector2(0.92, 0.8), Vector2(0.96, 0.5), Vector2(0.74, 0.58), Vector2(0.56, 0.44), Vector2(0.3, 0.6),
		Vector2(0.0, 0.56), Vector2(-0.2, 0.42), Vector2(-0.4, 0.3), Vector2(-0.54, 0.0), Vector2(-0.8, -0.16)],
	"updo": [Vector2(-1.0, 0.0), Vector2(-1.0, 0.54), Vector2(-0.68, 0.98), Vector2(-0.1, 1.14), Vector2(0.48, 1.04),
		Vector2(0.84, 0.74), Vector2(0.88, 0.56), Vector2(0.56, 0.62), Vector2(0.2, 0.74), Vector2(-0.14, 0.56),
		Vector2(-0.36, 0.36), Vector2(-0.5, 0.1), Vector2(-0.74, -0.04)],
	"buzz": [Vector2(-0.97, 0.0), Vector2(-0.97, 0.5), Vector2(-0.66, 0.92), Vector2(-0.14, 1.06), Vector2(0.4, 0.99),
		Vector2(0.76, 0.74), Vector2(0.54, 0.68), Vector2(0.16, 0.7), Vector2(-0.12, 0.52), Vector2(-0.36, 0.34),
		Vector2(-0.52, 0.06), Vector2(-0.76, -0.08)],
}


func hair_points(H: Vector2, hu: Vector2, hf: Vector2, r: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.append(H + hf * (v as Vector2).x * r + hu * (v as Vector2).y * r)
	return out


## Pelo sobre la cabeza de perfil, con brillo en la coronilla.
func draw_hair(H: Vector2, hu: Vector2, hf: Vector2, r: float, style: String, col: Color) -> void:
	if not HAIR.has(style):
		return
	poly(hair_points(H, hu, hf, r, HAIR[style]), col)
	if outline_pass:
		return
	draw_polyline(hair_points(H, hu, hf, r, [Vector2(-0.6, 0.86), Vector2(-0.12, 1.04), Vector2(0.36, 0.97)]), Color(1, 1, 1, 0.1), maxf(1.0, r * 0.1), true)
	if style == "updo":
		# moño en la nuca
		circ(H + hf * -0.86 * r + hu * 0.72 * r, r * 0.42, col)
	if style == "parted":
		draw_line(H + hf * 0.18 * r + hu * 1.1 * r, H + hf * 0.22 * r + hu * 0.82 * r, Color(lit(col, Vector2.ZERO).darkened(0.4), 0.8), 1.2, true)


## Mano con pulgar (puño relajado) orientada según el antebrazo.
func draw_hand(h: Vector2, d: Vector2, r: float, col: Color) -> void:
	var n: Vector2 = d.orthogonal()
	if outline_pass:
		draw_circle(h + d * r * 0.3, r + 3.0, outline)
		return
	var palm := PackedVector2Array([h - d * r * 0.6 + n * r * 0.75, h + d * r * 0.7 + n * r * 0.85, h + d * r * 1.25 + n * r * 0.2,
		h + d * r * 1.05 - n * r * 0.7, h - d * r * 0.5 - n * r * 0.8])
	poly(palm, col)
	draw_line(h + d * r * 0.1 - n * r * 0.55, h + d * r * 0.75 - n * r * 1.05, lit(col.darkened(0.08), -n), r * 0.55, true)
	draw_line(h + d * r * 0.75 + n * r * 0.1, h + d * r * 1.1 + n * r * 0.1, lit(col.darkened(0.35), Vector2.ZERO), maxf(1.0, r * 0.18), true)


## Zapato de vestir con suela y tacón.
func draw_shoe(ft: Vector2, col: Color, scale: float = 1.0) -> void:
	var sh := PackedVector2Array([ft + Vector2(-8, -10) * scale, ft + Vector2(3, -10) * scale, ft + Vector2(13, -6) * scale,
		ft + Vector2(17, -1) * scale, ft + Vector2(-9, 0) * scale])
	poly(sh, col)
	if outline_pass:
		return
	draw_line(ft + Vector2(-9, 0.5) * scale, ft + Vector2(17, 0.5) * scale, shade(col.darkened(0.6)), 2.5 * scale, true)
	draw_line(ft + Vector2(2, -9.5) * scale, ft + Vector2(12, -6) * scale, Color(1, 1, 1, 0.12), 1.5, true)


func line(a: Vector2, b: Vector2, col: Color, w: float = 2.0) -> void:
	if outline_pass:
		return
	draw_line(a, b, shade(col), w, true)
