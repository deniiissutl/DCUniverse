class_name HalRig
extends RigBase
## Hal Jordan / Green Lantern dibujado en vectores 2D (vista lateral).
## Traje clásico de la referencia: pecho verde con emblema blanco, costados,
## brazos y muslos negros, guantes blancos, botas verdes, antifaz verde con
## ojos blancos y pelo castaño. Halo verde de energía del anillo alrededor.

const GREEN := Color("#1ea84b")
const GREEN_HI := Color("#4fdc78")
const GREEN_DK := Color("#127a35")
const BLACK := Color("#16191d")
const WHITE := Color("#eef3ef")
const SKIN := Color("#e2a883")
const HAIR_COL := Color("#7b4826")
const RING := Color("#7dffa2")
# mono de piloto de pruebas (antes de la transformación)
const FLIGHT := Color("#5f6b4c")
const FLIGHT_DK := Color("#46503a")
const FLIGHT_HI := Color("#7d8a66")
const LEATHER := Color("#4a3426")
const PATCH := Color("#c8792e")

## 0..1 intensidad del brillo del anillo (construcciones activas).
var ring_glow: float = 0.0
## Hal golpeado: el halo parpadea.
var aura: float = 1.0
## false = Hal con su mono de piloto (sin traje ni antifaz).
var suited: bool = true
## Lleva el anillo en la mano (aunque aún no se haya transformado).
var wears_ring: bool = true
## 0..1 cuánto del traje se ha formado (transformación del juramento): la
## luz lo construye desde la mano del anillo hacia el resto del cuerpo.
var suit_k: float = 1.0
## Ropa sin traje: por defecto, el mono de piloto de Hal; los civiles cambian
## estos colores (y `hand_col`, el color de las manos) para vestir distinto.
var cloth := FLIGHT
var cloth_dk := FLIGHT_DK
var cloth_hi := FLIGHT_HI
var belt := LEATHER
var patch_on: bool = true
var hand_col := SKIN
var _t: float = 0.0


func _init() -> void:
	super()
	torso_len = 58.0
	neck_len = 8.0
	head_r = 14.5
	upper_arm = 32.0
	fore_arm = 30.0
	thigh = 45.0
	shin = 44.0
	outline = Color(0.3, 1.0, 0.5, 0.2)
	cull_offscreen = false


func _update_extra(delta: float) -> void:
	_t += delta
	ring_glow = maxf(0.0, ring_glow - delta * 2.5)
	if suited:
		outline.a = (0.16 + 0.06 * sin(_t * 5.0) + ring_glow * 0.2) * aura
	else:
		outline.a = ring_glow * 0.3 if wears_ring else 0.0


func _draw_back_layer() -> void:
	# halo aditivo detrás del cuerpo
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null or (not suited and ring_glow <= 0.01):
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -110)) as Vector2)
	var a: float = (0.16 + ring_glow * 0.25) * aura
	draw_texture_rect(g, Rect2(c - Vector2(120, 140), Vector2(240, 280)), false, Color(0.3, 1.0, 0.5, a))


func _draw_body() -> void:
	var P: Vector2 = J["pelvis"]
	_leg(P, J["l_knee"], J["l_foot"], true)
	_arm(J["shoulder"], J["l_elbow"], J["l_hand"], true)
	_torso()
	_leg(P, J["r_knee"], J["r_foot"], false)
	_head()
	_arm(J["shoulder"], J["r_elbow"], J["r_hand"], false)


## ¿Esta parte del cuerpo lleva ya el traje? (umbral de formación 0..1)
func _ps(th: float) -> bool:
	return suited and suit_k >= th


func _c(col: Color, back: bool) -> Color:
	return col.darkened(0.32) if back else col


func _leg(P: Vector2, K: Vector2, F: Vector2, back: bool) -> void:
	if not _ps(0.68 if back else 0.58):
		cap(P, K, 12.0, 9.5, _c(cloth, back))
		cap(K, F, 9.5, 7.5, _c(cloth, back))
		var bt: Vector2 = K.lerp(F, 0.62)
		cap(bt, F, 8.5, 7.5, _c(belt, back))
		poly(PackedVector2Array([F + Vector2(-8, -9), F + Vector2(5, -10), F + Vector2(16, -5), F + Vector2(18, 0), F + Vector2(-9, 0)]), _c(belt.darkened(0.3), back))
		if not outline_pass:
			# bolsillo del muslo
			var dd: Vector2 = (K - P).normalized()
			var nn: Vector2 = dd.orthogonal()
			line(P.lerp(K, 0.45) + nn * 6.0, P.lerp(K, 0.75) + nn * 6.0, _c(cloth_dk, back), 3.0)
		return
	cap(P, K, 11.5, 9.0, _c(BLACK, back))
	cap(K, F, 9.0, 7.0, _c(BLACK, back))
	# bota verde desde media pierna
	var b0: Vector2 = K.lerp(F, 0.38)
	cap(b0, F, 9.0, 7.5, _c(GREEN, back))
	var sole := PackedVector2Array([F + Vector2(-8, -9), F + Vector2(5, -10), F + Vector2(15, -5), F + Vector2(18, 0), F + Vector2(-9, 0)])
	poly(sole, _c(GREEN_DK, back))
	if not outline_pass:
		# borde superior de la bota
		var d: Vector2 = (F - K).normalized()
		var n: Vector2 = d.orthogonal()
		line(b0 + n * 9.0, b0 - n * 9.0, _c(GREEN_HI, back), 2.0)


func _arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	if not _ps(0.3 if back else 0.12):
		cap(S, E, 10.5, 9.0, _c(cloth, back))
		cap(E, Hd, 9.0, 7.5, _c(cloth, back))
		var dd: Vector2 = (Hd - E).normalized()
		var nn: Vector2 = dd.orthogonal()
		if patch_on and not back and not outline_pass:
			# parche naranja del hombro
			draw_circle(S.lerp(E, 0.3) + nn * 2.0, 5.0, shade(PATCH))
		draw_hand(Hd, dd, 8.0, _c(hand_col, back))
		if wears_ring and not back and not outline_pass:
			var rq: Vector2 = Hd + dd * 6.0 + nn * 3.0
			draw_circle(rq, 4.2 + ring_glow * 3.0, Color(RING, 0.3 + ring_glow * 0.6))
			draw_circle(rq, 2.4, shade(Color("#1d7a3c")))
		return
	cap(S, E, 10.0, 8.5, _c(BLACK, back))
	cap(E, Hd, 8.5, 7.0, _c(BLACK, back))
	# guante blanco con puño acampanado
	var g0: Vector2 = E.lerp(Hd, 0.45)
	var d: Vector2 = (Hd - E).normalized()
	var n: Vector2 = d.orthogonal()
	cap(g0, Hd, 9.5, 7.8, _c(WHITE, back))
	if not outline_pass:
		poly(PackedVector2Array([g0 + n * 11.0, g0 - n * 11.0, g0 + d * 7.0 - n * 8.5, g0 + d * 7.0 + n * 8.5]), _c(WHITE, back))
	draw_hand(Hd, d, 8.5, _c(WHITE, back))
	if not back and not outline_pass:
		# anillo de poder en el dedo
		var rp: Vector2 = Hd + d * 6.0 + n * 3.0
		draw_circle(rp, 4.2 + ring_glow * 2.0, Color(RING, 0.35 + ring_glow * 0.5))
		draw_circle(rp, 2.6, shade(Color("#1d7a3c")))
		draw_circle(rp, 1.5, shade(RING))


func _torso() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var body := PackedVector2Array([
		P - fw * 13.0 + up * 2.0, P + fw * 12.0 + up * 2.0, P + fw * 13.0 + up * 22.0,
		C + fw * 17.0 - up * 16.0, C + fw * 15.0 + up * 2.0, C + fw * 8.0 + up * 8.0,
		C - fw * 10.0 + up * 7.0, C - fw * 16.0 - up * 8.0, P - fw * 14.0 + up * 26.0])
	if not _ps(0.42):
		poly(body, cloth)
		if outline_pass:
			return
		# cremallera, cinturón y bolsillo del pecho del mono de vuelo
		line(C + fw * 15.0 + up * 4.0, P + fw * 12.0 + up * 8.0, cloth_dk, 2.0)
		line(P + fw * 13.0 + up * 6.0, P - fw * 13.0 + up * 6.0, belt, 5.0)
		draw_rect(Rect2(C + fw * 4.0 - up * 8.0, Vector2(9, 7)), shade(cloth_hi))
		line(C - fw * 14.0 - up * 6.0, C + fw * 10.0 + up * 6.0, cloth_hi, 1.5)
		return
	poly(body, BLACK)
	if outline_pass:
		return
	# panel verde del pecho y el vientre (frente del traje)
	var panel := PackedVector2Array([
		P + fw * 12.0 + up * 3.0, P - fw * 4.0 + up * 3.0, C - fw * 5.0 - up * 8.0, C + fw * 4.0 + up * 8.0,
		C + fw * 14.0 + up * 2.0, C + fw * 17.0 - up * 16.0, P + fw * 13.0 + up * 22.0])
	poly(panel, GREEN)
	# cinturón verde oscuro
	line(P + fw * 13.0 + up * 6.0, P - fw * 13.0 + up * 6.0, GREEN_DK, 5.0)
	# emblema blanco del Cuerpo en el pecho (de perfil: elipse)
	var ec: Vector2 = C + fw * 9.5 - up * 12.0
	draw_set_transform_matrix(body_xf * Transform2D(up.angle() + PI * 0.5, ec) * Transform2D(0.0, Vector2(0.62, 1.0), 0.0, Vector2.ZERO))
	draw_circle(Vector2.ZERO, 8.5, shade(WHITE))
	draw_arc(Vector2.ZERO, 4.3, 0, TAU, 16, shade(GREEN), 2.6, true)
	draw_line(Vector2(-6, -6.2), Vector2(6, -6.2), shade(GREEN), 1.8)
	draw_line(Vector2(-6, 6.2), Vector2(6, 6.2), shade(GREEN), 1.8)
	draw_set_transform_matrix(body_xf)
	# brillo del pecho
	line(C + fw * 15.0 - up * 2.0, C + fw * 16.5 - up * 14.0, GREEN_HI, 2.0)


func _head() -> void:
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	# cuello
	cap(C + J["up"] * 2.0, H - hu * r * 0.6, 6.5, 6.0, SKIN)
	draw_profile_head(H, hu, hf, r, SKIN, HAIR_COL, 1.12)
	draw_hair(H, hu, hf, r, "parted", HAIR_COL)
	if outline_pass:
		return
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	if not _ps(0.86):
		# rostro sin antifaz: ceja y ojo
		draw_line(Pf.call(0.55, 0.42), Pf.call(0.92, 0.36), shade(HAIR_COL.darkened(0.3)), 2.2, true)
		draw_colored_polygon(PackedVector2Array([Pf.call(0.62, 0.24), Pf.call(0.76, 0.3), Pf.call(0.88, 0.24), Pf.call(0.75, 0.18)]), shade(Color(0.97, 0.97, 0.95)))
		draw_circle(Pf.call(0.8, 0.24), r * 0.08, shade(Color("#3d5a3a")))
		draw_line(Pf.call(0.86, -0.47), Pf.call(0.99, -0.46), shade(SKIN.darkened(0.45)), 1.2, true)
		return
	# antifaz verde
	var mask := PackedVector2Array([Pf.call(0.12, 0.3), Pf.call(0.5, 0.46), Pf.call(0.98, 0.38), Pf.call(1.08, 0.16),
		Pf.call(0.98, 0.02), Pf.call(0.7, -0.02), Pf.call(0.42, 0.04), Pf.call(0.16, 0.12)])
	draw_colored_polygon(mask, shade(Color("#18a046")))
	draw_polyline(PackedVector2Array([Pf.call(0.5, 0.46), Pf.call(0.98, 0.38), Pf.call(1.08, 0.16)]), shade(GREEN_HI), 1.2, true)
	# ojo blanco luminoso
	var eye := PackedVector2Array([Pf.call(0.55, 0.2), Pf.call(0.72, 0.3), Pf.call(0.9, 0.22), Pf.call(0.74, 0.12)])
	draw_colored_polygon(eye, shade(Color(1, 1, 1)))
	draw_circle(Pf.call(0.74, 0.21), r * 0.16, Color(0.6, 1.0, 0.7, 0.25 + ring_glow * 0.3))
	# mandíbula firme (sin sonrisa)
	draw_line(Pf.call(0.86, -0.47), Pf.call(0.99, -0.46), shade(SKIN.darkened(0.45)), 1.2, true)
