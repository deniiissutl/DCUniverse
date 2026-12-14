class_name LanternRig
extends HalRig
## Miembro del Cuerpo de Green Lantern en el mundo (Capítulo 2 en adelante):
## mismo uniforme y anillo que Hal, con la cabeza y la complexión de cada uno.
##   look = "sinestro": korugariano, piel magenta rojiza, pelo negro peinado
##          hacia atrás con entradas y bigote fino; sin antifaz.
##   look = "kilowog":  bolovaxiano enorme, piel rosácea grisácea, cráneo
##          ancho y calvo, mandíbula de bulldog y antifaz.
##   look = "alien":    Linterna de fondo (piel, cresta y antifaz configurables).

var look: String = "alien"
var skin := Color("#8fb0c8")
var skin_dk := Color("#4d6a80")
var hair := Color("#121215")
var masked: bool = true
var crest: bool = false


func _init() -> void:
	super()
	suited = true
	suit_k = 1.0
	wears_ring = true


## Configura un personaje del reparto.
func setup(kind: String) -> LanternRig:
	look = kind
	match kind:
		"sinestro":
			skin = Color("#b5455d")
			skin_dk = Color("#6e1f33")
			hair = Color("#101014")
			masked = false
			head_r = 14.8
			torso_len = 61.0
			thigh = 47.0
			shin = 46.0
		"kilowog":
			# bolovaxiano: torso de barril, sin cuello (la cabeza, pequeña, se
			# hunde entre trapecios enormes), brazos largos y gruesos que llegan
			# a las rodillas y piernas cortas y macizas
			skin = Color("#c08868")
			skin_dk = Color("#7e4f3a")
			masked = true
			head_r = 17.0
			neck_len = -7.0
			torso_len = 74.0
			upper_arm = 42.0
			fore_arm = 40.0
			thigh = 34.0
			shin = 31.0
			size_mul = 1.45
	return self


## Kilowog: la cabeza sale hacia delante y algo baja, por encima del pecho
## (no centrada sobre la espalda), y el hombro se adelanta con el pecho.
func _compute_joints() -> void:
	super._compute_joints()
	if look != "kilowog":
		return
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	J["head"] = (J["head"] as Vector2) + fw * 18.0 + up * 6.0
	var dsh: Vector2 = fw * 8.0
	for k in ["shoulder", "l_elbow", "l_hand", "r_elbow", "r_hand"]:
		J[k] = (J[k] as Vector2) + dsh


func _draw_body() -> void:
	if look != "kilowog":
		super._draw_body()
		return
	var P: Vector2 = J["pelvis"]
	_kw_leg(P, J["l_knee"], J["l_foot"], true)
	_kw_arm(J["shoulder"], J["l_elbow"], J["l_hand"], true)
	_kw_torso()
	_kw_leg(P, J["r_knee"], J["r_foot"], false)
	_kw_arm(J["shoulder"], J["r_elbow"], J["r_hand"], false)
	_head()


func _kw_leg(P: Vector2, K: Vector2, F: Vector2, back: bool) -> void:
	cap(P, K, 19.0, 16.0, _c(BLACK, back))
	cap(K, F, 16.0, 12.5, _c(BLACK, back))
	var b0: Vector2 = K.lerp(F, 0.35)
	cap(b0, F, 15.0, 12.5, _c(GREEN, back))
	var sole := PackedVector2Array([F + Vector2(-13, -13), F + Vector2(8, -15), F + Vector2(24, -8), F + Vector2(27, 0), F + Vector2(-14, 0)])
	poly(sole, _c(GREEN_DK, back))
	if not outline_pass:
		var n: Vector2 = (F - K).normalized().orthogonal()
		line(b0 + n * 15.0, b0 - n * 15.0, _c(GREEN_HI, back), 2.5)


func _kw_arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	# hombro como una bola de músculo y brazo de gorila
	circ(S, 21.0, _c(BLACK, back))
	cap(S, E, 19.0, 16.0, _c(BLACK, back))
	cap(E, Hd, 16.5, 13.0, _c(BLACK, back))
	var g0: Vector2 = E.lerp(Hd, 0.42)
	var d: Vector2 = (Hd - E).normalized()
	var n: Vector2 = d.orthogonal()
	cap(g0, Hd, 17.0, 13.5, _c(WHITE, back))
	if not outline_pass:
		poly(PackedVector2Array([g0 + n * 19.0, g0 - n * 19.0, g0 + d * 10.0 - n * 15.0, g0 + d * 10.0 + n * 15.0]), _c(WHITE, back))
	draw_hand(Hd, d, 14.0, _c(WHITE, back))
	if not back and not outline_pass:
		var rp: Vector2 = Hd + d * 10.0 + n * 5.0
		draw_circle(rp, 5.5 + ring_glow * 2.0, Color(RING, 0.35 + ring_glow * 0.5))
		draw_circle(rp, 3.4, shade(Color("#1d7a3c")))
		draw_circle(rp, 2.0, shade(RING))


## Torso de barril: pecho y vientre muy adelantados, espalda curvada y
## trapecios que suben hasta la mitad de la cabeza (sin cuello visible).
func _kw_torso() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	# trapecios: suben por detrás de la cabeza (adelantada) hasta la altura de
	# las orejas; el pecho apenas asoma por delante de la barbilla
	var body := PackedVector2Array([
		P - fw * 24.0 + up * 2.0, P + fw * 24.0 + up * 2.0, P + fw * 33.0 + up * 26.0,
		C + fw * 36.0 - up * 16.0, C + fw * 30.0 + up * 2.0, C + fw * 10.0 + up * 14.0,
		C - fw * 6.0 + up * 24.0, C - fw * 26.0 + up * 10.0, C - fw * 34.0 - up * 22.0, P - fw * 28.0 + up * 30.0])
	# como en la referencia: torso entero verde; brazos y piernas negros
	poly(body, GREEN)
	if outline_pass:
		return
	# espalda en sombra
	poly(PackedVector2Array([P - fw * 24.0 + up * 2.0, P - fw * 6.0 + up * 2.0, C - fw * 14.0 - up * 10.0, C - fw * 8.0 + up * 20.0,
		C - fw * 26.0 + up * 10.0, C - fw * 34.0 - up * 22.0, P - fw * 28.0 + up * 30.0]), GREEN_DK)
	# separación de pectorales y abdominales sobre el panel verde
	line(C + fw * 37.0 - up * 18.0, C + fw * 18.0 - up * 24.0, GREEN_DK, 2.5)
	for k in 3:
		var y: float = 0.28 + 0.16 * float(k)
		line(P.lerp(C, y) + fw * 30.0, P.lerp(C, y) + fw * 16.0, Color(GREEN_DK, 0.7), 2.0)
	line(P + fw * 24.0 + up * 8.0, P - fw * 24.0 + up * 8.0, GREEN_DK, 7.0)
	# emblema grande del Cuerpo
	var ec: Vector2 = C + fw * 30.0 - up * 16.0
	draw_set_transform_matrix(body_xf * Transform2D(up.angle() + PI * 0.5, ec) * Transform2D(0.0, Vector2(0.62, 1.0), 0.0, Vector2.ZERO))
	draw_circle(Vector2.ZERO, 13.0, shade(WHITE))
	draw_arc(Vector2.ZERO, 6.5, 0, TAU, 18, shade(GREEN), 3.6, true)
	draw_line(Vector2(-9, -9.4), Vector2(9, -9.4), shade(GREEN), 2.6)
	draw_line(Vector2(-9, 9.4), Vector2(9, 9.4), shade(GREEN), 2.6)
	draw_set_transform_matrix(body_xf)
	line(C + fw * 31.0 + up * 0.0, C + fw * 36.0 - up * 14.0, GREEN_HI, 2.5)
	# masa del trapecio en la espalda (sombra de volumen)
	line(C - fw * 24.0 + up * 10.0, C - fw * 6.0 + up * 23.0, Color(GREEN_HI, 0.18), 2.0)


## Silueta de perfil de Kilowog (unidades del radio, mirando a +x): cráneo
## ancho, ceja saliente, hocico chato de bulldog y papada; sin labios ni boca.
const KW_PROFILE: Array[Vector2] = [
	Vector2(-0.95, 0.1), Vector2(-0.9, 0.55), Vector2(-0.55, 0.92), Vector2(-0.05, 1.02), Vector2(0.45, 0.92),
	Vector2(0.8, 0.66), Vector2(0.98, 0.36), Vector2(0.92, 0.18), Vector2(1.04, 0.02), Vector2(1.16, -0.1),
	Vector2(1.18, -0.3), Vector2(1.06, -0.4), Vector2(1.1, -0.56), Vector2(1.0, -0.78), Vector2(0.78, -0.92),
	Vector2(0.38, -0.96), Vector2(0.02, -0.86), Vector2(-0.32, -0.62), Vector2(-0.72, -0.42), Vector2(-0.92, -0.16),
]


func _kw_head(H: Vector2, hu: Vector2, hf: Vector2, r: float) -> void:
	var Pk := func(x: float, y: float) -> Vector2: return H + hf * x * r * 1.12 + hu * y * r
	var shape := PackedVector2Array()
	for v in KW_PROFILE:
		shape.append(Pk.call(v.x, v.y))
	poly(shape, skin)
	if outline_pass:
		return
	# plano inferior en sombra (mejilla y papada) y ceja pesada
	draw_colored_polygon(PackedVector2Array([Pk.call(0.1, -0.2), Pk.call(0.8, -0.36), Pk.call(1.02, -0.74), Pk.call(0.5, -0.92),
		Pk.call(0.05, -0.82), Pk.call(-0.18, -0.52)]), Color(lit(skin, -KEY_LIGHT), 0.38))
	draw_line(Pk.call(0.5, 0.42), Pk.call(0.98, 0.34), shade(skin_dk), maxf(1.6, r * 0.14), true)
	# hocico: fosa nasal frontal y arruga que lo separa de la mejilla
	draw_circle(Pk.call(1.1, -0.2), r * 0.06, shade(Color("#2a120a")))
	draw_polyline(PackedVector2Array([Pk.call(0.84, 0.02), Pk.call(0.9, -0.18), Pk.call(0.98, -0.36)]), shade(skin_dk), maxf(1.0, r * 0.07), true)
	# pliegue de la papada
	draw_polyline(PackedVector2Array([Pk.call(0.72, -0.42), Pk.call(0.86, -0.62), Pk.call(0.8, -0.82)]), Color(shade(skin_dk), 0.7), maxf(1.0, r * 0.06), true)
	# luz de contorno en el cráneo y la frente
	draw_polyline(PackedVector2Array([Pk.call(-0.05, 1.02), Pk.call(0.45, 0.92), Pk.call(0.8, 0.66), Pk.call(0.98, 0.36)]), Color(1.0, 0.92, 0.82, 0.18), maxf(1.0, r * 0.08), true)


func _head() -> void:
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	var big: bool = look == "kilowog"
	var jaw: float = {"sinestro": 1.0, "kilowog": 1.4}.get(look, 1.08)
	if big:
		# Kilowog: cuello alto del uniforme (verde con ribete negro) en vez de
		# piel, para que no asome carne entre el hombro y la cabeza adelantada
		cap(C + J["up"] * 4.0, H - hu * r * 0.45, 15.0, 13.0, GREEN_DK)
		if not outline_pass:
			line(H - hu * r * 0.62 - hf * r * 0.5, H - hu * r * 0.7 + hf * r * 0.55, BLACK, 4.0)
	else:
		cap(C + J["up"] * 2.0, H - hu * r * 0.6, 6.5, 6.0, skin)
	if big:
		_kw_head(H, hu, hf, r)
	else:
		draw_profile_head(H, hu, hf, r, skin, hair if look == "sinestro" else skin_dk.darkened(0.3), jaw)
	if look == "sinestro":
		draw_hair(H, hu, hf, r, "slick", hair)
	if outline_pass:
		return
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	match look:
		"sinestro":
			# oreja korugariana: forma humana a su altura, pegada al cráneo,
			# con la punta superior estirada hacia arriba y algo hacia atrás
			draw_colored_polygon(PackedVector2Array([Pf.call(0.06, -0.28), Pf.call(-0.16, -0.2), Pf.call(-0.24, 0.12),
				Pf.call(-0.3, 0.62), Pf.call(-0.08, 0.36), Pf.call(0.1, 0.16)]), shade(skin))
			draw_line(Pf.call(-0.06, -0.12), Pf.call(-0.16, 0.36), shade(skin_dk), maxf(1.0, r * 0.06), true)
			# entradas marcadas (pico de viuda), ceja recta y bigote fino
			draw_colored_polygon(PackedVector2Array([Pf.call(0.42, 1.02), Pf.call(0.76, 0.74), Pf.call(0.5, 0.66), Pf.call(0.3, 0.8)]), shade(skin))
			draw_line(Pf.call(0.82, -0.36), Pf.call(1.04, -0.33), shade(hair), maxf(1.2, r * 0.07), true)
			draw_line(Pf.call(0.46, 0.4), Pf.call(0.9, 0.3), shade(hair), maxf(1.6, r * 0.13), true)
		"kilowog":
			# orejas cortas en punta en lo alto del cráneo
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.42, 0.86), Pf.call(-0.3, 1.32), Pf.call(-0.02, 0.98)]), shade(skin_dk))
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.34, 0.9), Pf.call(-0.28, 1.18), Pf.call(-0.12, 0.96)]), shade(skin.darkened(0.35)))
			# pliegue del cráneo
			draw_polyline(PackedVector2Array([Pf.call(-0.4, 0.86), Pf.call(0.1, 1.0), Pf.call(0.5, 0.88)]), shade(skin_dk), 2.0, true)
		_:
			if crest:
				draw_colored_polygon(PackedVector2Array([Pf.call(-0.7, 0.7), Pf.call(-0.2, 1.3), Pf.call(0.3, 1.02), Pf.call(-0.1, 0.9)]), shade(skin_dk))
	if masked:
		var mask := PackedVector2Array([Pf.call(0.12, 0.3), Pf.call(0.5, 0.46), Pf.call(0.98, 0.38), Pf.call(1.08, 0.16),
			Pf.call(0.98, 0.02), Pf.call(0.7, -0.02), Pf.call(0.42, 0.04), Pf.call(0.16, 0.12)])
		draw_colored_polygon(mask, shade(Color("#18a046")))
		var eye := PackedVector2Array([Pf.call(0.55, 0.2), Pf.call(0.72, 0.3), Pf.call(0.9, 0.22), Pf.call(0.74, 0.12)])
		draw_colored_polygon(eye, shade(Color(1, 1, 1)))
