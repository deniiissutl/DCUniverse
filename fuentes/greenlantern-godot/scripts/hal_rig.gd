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
## Casco de vuelo y máscara de oxígeno (Hal en la cabina del caza): cambia la cabeza por
## `head__casco.png` (`herramientas/casco_hal.py`, que da las anclas); sin PNG, casco vectorial.
var casco: bool = false
const CASCO := [Vector2(65.8, 148.5), Vector2(65.8, 301.8)]
var hand_col := SKIN
var _t: float = 0.0
## Cuánto baja la cabeza PNG respecto a la articulación (unidades de juego); la figura
## de Gemini ya trae el cuello en su sitio.
const NECK_DROP := 0.0
## Con piezas, el hombro va hacia la espalda para dejar ver el emblema (como en el
## montaje de referencia); se mueve la articulación, así las construcciones salen del puño.
const SHOULDER_BACK := 9.0
## Montaje a mano de las piezas (`PiezasLanterns.MONTAJE`), en unidades (x hacia delante,
## y hacia abajo): desfase de los hombros, del hombro de atrás respecto al de delante, de
## las caderas y de la cadera de atrás; si la cabeza y la pierna de delante van encima del
## torso, y el orden de las piezas de cada miembro.
var hombro_off := Vector2.ZERO
var hombro_atras := Vector2.ZERO
var cadera_off := Vector2.ZERO
var cadera_atras := Vector2.ZERO
var cabeza_encima := false
var pierna_encima := false
## Orden de dibujo de las piezas dentro de cada miembro (la última, encima).
var orden_pierna: Array = ["thigh", "shin", "boot"]
var orden_brazo: Array = ["upper_arm", "forearm"]
var orden_brazo_l: Array = ["upper_arm", "forearm"]
## Usa las piezas PNG del traje de Hal (las subclases con otro aspecto lo apagan).
var piezas: bool = true
## Sin traje, usa las piezas PNG del mono de piloto (`assets/art/hal_piloto/`); los civiles,
## que visten otros colores, lo apagan y siguen en vectores.
var ropa_png: bool = true
const ROPA := "hal_piloto"
## Carpeta de piezas propias del personaje (`assets/art/<carpeta>/`). Solo las piezas que
## están en `anclas_propias` (y tienen PNG) salen de ahí; el resto usa las de Hal.
var carpeta: String = "hal"
var anclas_propias: Dictionary = {}
## Variante de la cabeza PNG (`head__<expresion>.png`, mismas anclas que `head.png`), p. ej.
## "blink" o "talk"; vacía, o sin ese PNG, usa la cabeza normal.
var expresion: String = ""
## Halo del anillo con la silueta de las piezas (nodo hijo con `halo_piezas.gdshader`).
var _halo: HaloPiezas
var _halo_a: float = 0.0
## El halo usa las auras PNG (perfil bajo) en vez del shader.
var _halo_bajo: bool = false
## Auras PNG ya buscadas, por pieza (se vacía si cambia `carpeta`).
var _halo_tex: Dictionary = {}
var _halo_tex_dir: String = ""
## Pieza de un lado ("thigh_l", "forearm_r"…) → [a, b]: dónde caen sus anclas cuando no son las
## articulaciones de `J` (`LanternRig.ARTICULA`). Vacío: las de `J`.
var _tramos: Dictionary = {}
## Pieza → 0..1: cuánto se usa su versión de flexión (`<pieza>__flex.png`).
var _flex: Dictionary = {}
const HALO_MARGEN := 28.0  # texels de margen alrededor de cada pieza para que quepa el halo
## Brillo de las auras PNG (perfil bajo) frente al del shader: su contorno de neón ya es
## intenso, así que el alfa del halo se multiplica por esto (ajustable a ojo).
const HALO_PNG_K := 2.6

## Piezas del traje en `assets/art/hal/` (`herramientas/hal_piezas.py`: cabeza, torso y
## brazo de la figura montada por Gemini; antebrazo, piernas y botas de la hoja de
## SpriteCook): dos
## anclas en píxeles del PNG que caen sobre dos puntos del esqueleto. Sin PNG, o en la
## pasada del halo, se dibuja la versión vectorial.
const PIEZAS := {
	"head": [Vector2(42, 86), Vector2(42, 160)],       # cabeza → un radio abajo
	"torso": [Vector2(89, 63), Vector2(89, 360)],      # pecho → pelvis
	"upper_arm": [Vector2(55, 45), Vector2(50, 192)],  # hombro → codo
	"forearm": [Vector2(57, 40), Vector2(88, 224)],    # codo → mano (puño), con el anillo
	# brazo izquierdo (el de atrás), dibujado aparte: guante sin anillo y puño propio
	"upper_arm_l": [Vector2(43, 43), Vector2(65, 173)],
	"forearm_l": [Vector2(33, 33), Vector2(67, 187)],
	"thigh": [Vector2(72, 55), Vector2(72, 335)],      # cadera → rodilla
	"shin": [Vector2(57, 45), Vector2(57, 361)],       # rodilla → pie
	"boot": [Vector2(68, 59), Vector2(68, 126)],       # 10 unidades sobre la suela → suela
}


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
	# las piezas PNG se reducen mucho en pantalla: mipmaps para que no se pixelen
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _compute_joints() -> void:
	super._compute_joints()
	var fw: Vector2 = J["fwd"]
	var dn: Vector2 = -(J["up"] as Vector2)
	if piezas and (_ps(0.12) or _ropa()):
		var off: Vector2 = -fw * SHOULDER_BACK + fw * hombro_off.x + dn * hombro_off.y
		for k in ["shoulder", "l_elbow", "l_hand", "r_elbow", "r_hand"]:
			J[k] = (J[k] as Vector2) + off
	# hombro y caderas de cada lado (con piezas montadas a mano, el lado de atrás puede ir
	# desplazado: figura de 3/4)
	var hb: Vector2 = Vector2.ZERO
	var cd: Vector2 = Vector2.ZERO
	var cb: Vector2 = Vector2.ZERO
	if piezas:
		hb = fw * hombro_atras.x + dn * hombro_atras.y
		cd = fw * cadera_off.x + dn * cadera_off.y
		cb = cd + fw * cadera_atras.x + dn * cadera_atras.y
	J["hombro_l"] = (J["shoulder"] as Vector2) + hb
	J["l_elbow"] = (J["l_elbow"] as Vector2) + hb
	J["l_hand"] = (J["l_hand"] as Vector2) + hb
	J["cadera_r"] = (J["pelvis"] as Vector2) + cd
	J["cadera_l"] = (J["pelvis"] as Vector2) + cb
	for k in ["r_knee", "r_foot"]:
		J[k] = (J[k] as Vector2) + cd
	for k in ["l_knee", "l_foot"]:
		J[k] = (J[k] as Vector2) + cb


func _update_extra(delta: float) -> void:
	_t += delta
	ring_glow = maxf(0.0, ring_glow - delta * 2.5)
	if suited:
		outline.a = (0.16 + 0.06 * sin(_t * 5.0) + ring_glow * 0.2) * aura
	else:
		outline.a = ring_glow * 0.3 if wears_ring else 0.0
	_update_halo()


## Con el traje completo de piezas, el halo vectorial (cápsulas del esqueleto) se cambia por
## uno con la silueta real de las piezas, tenue en reposo y que crece con el anillo.
## En el perfil de rendimiento bajo no se usa el shader: cada pieza dibuja su aura ya hecha
## (`<pieza>__halo.png`, `herramientas/halo_piezas.py`) en modo aditivo, igual de barata.
func _update_halo() -> void:
	var on: bool = piezas and suited and suit_k >= 1.0 and is_inside_tree()
	var bajo: bool = on and Game.perf() >= 2
	if bajo and _tex_halo("torso") == null:
		on = false  # sin auras PNG, el perfil bajo vuelve al halo vectorial
	if not on:
		if _halo != null:
			_halo.visible = false
		return
	if _halo == null:
		_halo = HaloPiezas.new()
		_halo.rig = self
		_halo.show_behind_parent = true
		_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_halo)
	if _halo.material == null or _halo_bajo != bajo:
		_halo_bajo = bajo
		if bajo:
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_halo.material = add
		else:
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/halo_piezas.gdshader")
			_halo.material = mat
	_halo_a = (0.1 + 0.04 * sin(_t * 5.0) + ring_glow * 0.45) * aura
	outline.a = 0.0
	_halo.visible = true
	_halo.queue_redraw()


func _draw_back_layer() -> void:
	# halo aditivo detrás del cuerpo
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null or (not suited and ring_glow <= 0.01):
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -110)) as Vector2)
	var a: float = (0.16 + ring_glow * 0.25) * aura
	draw_texture_rect(g, Rect2(c - Vector2(120, 140), Vector2(240, 280)), false, Color(0.3, 1.0, 0.5, a))


func _draw_body() -> void:
	_leg(J["cadera_l"], J["l_knee"], J["l_foot"], true)
	_arm(J["hombro_l"], J["l_elbow"], J["l_hand"], true)
	# con piezas, cabeza y pierna delantera van debajo del torso: el cuello del traje
	# tapa el corte del cuello del PNG y la cadera, la parte alta del muslo (salvo que el
	# montaje a mano las ponga encima)
	var ropa: bool = _ropa()
	var con: bool = piezas and (_ps(0.86) or ropa)
	var cabeza_bajo: bool = con and not cabeza_encima
	var pierna_bajo: bool = con and not pierna_encima
	if cabeza_bajo:
		_head()
	if pierna_bajo:
		_leg(J["cadera_r"], J["r_knee"], J["r_foot"], false)
	_torso()
	if not pierna_bajo:
		_leg(J["cadera_r"], J["r_knee"], J["r_foot"], false)
	if not cabeza_bajo:
		_head()
	_arm(J["shoulder"], J["r_elbow"], J["r_hand"], false)


## ¿Esta parte del cuerpo lleva ya el traje? (umbral de formación 0..1)
func _ps(th: float) -> bool:
	return suited and suit_k >= th


## ¿Lo que aún no lleva el traje se dibuja con las piezas del mono de piloto?
func _ropa() -> bool:
	return piezas and ropa_png and RigBase.sprite("res://assets/art/%s/torso.png" % ROPA) != null


func _con_piezas() -> bool:
	return piezas and (_ps(0.86) or _ropa())


func _c(col: Color, back: bool) -> Color:
	return col.darkened(0.32) if back else col


func _leg(P: Vector2, K: Vector2, F: Vector2, back: bool) -> void:
	if not _ps(0.68 if back else 0.58):
		if _ropa() and not outline_pass:
			var dc: float = back_dark if back else 0.0
			_pieza("thigh", P, K, dc, ROPA)
			_pieza("shin", K, F, dc, ROPA)
			_pieza("boot", F - (F - K).normalized() * 10.0, F, dc, ROPA)
			return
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
	var dk: float = back_dark if back else 0.0
	if piezas and not outline_pass and _tex_pieza("thigh") != null:
		var tramos := {"thigh": [P, K], "shin": [K, F], "boot": [F - (F - K).normalized() * 10.0, F]}
		for n: String in _orden_pierna(back):
			_flex[n] = _flex.get(n + ("_l" if back else "_r"), 0.0)
			var tr: Array = _tramos.get(n + ("_l" if back else "_r"), tramos[n])
			_pieza(n, tr[0], tr[1], dk)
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


func _orden_pierna(_back: bool) -> Array:
	return orden_pierna


func _arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	if not _ps(0.3 if back else 0.12):
		var dd: Vector2 = (Hd - E).normalized()
		var nn: Vector2 = dd.orthogonal()
		if _ropa() and not outline_pass:
			var ld: String = "_l" if back else ""
			var dc: float = back_dark if back else 0.0
			_pieza("upper_arm" + ld, S, E, dc, ROPA)
			_pieza("forearm" + ld, E, Hd, dc, ROPA)
		else:
			cap(S, E, 10.5, 9.0, _c(cloth, back))
			cap(E, Hd, 9.0, 7.5, _c(cloth, back))
			if patch_on and not back and not outline_pass:
				# parche naranja del hombro
				draw_circle(S.lerp(E, 0.3) + nn * 2.0, 5.0, shade(PATCH))
			draw_hand(Hd, dd, 8.0, _c(hand_col, back))
		if wears_ring and not back and not outline_pass:
			var rq: Vector2 = Hd + dd * 6.0 + nn * 3.0
			draw_circle(rq, 4.2 + ring_glow * 3.0, Color(RING, 0.3 + ring_glow * 0.6))
			draw_circle(rq, 2.4, shade(Color("#1d7a3c")))
		return
	# el anillo solo va en la mano derecha (la delantera); la izquierda es otra pieza
	var lado: String = "_l" if back else ""
	if piezas and not outline_pass and _tex_pieza("upper_arm" + lado) != null:
		var tramos := {"upper_arm": [S, E], "forearm": [E, Hd]}
		for n: String in (orden_brazo_l if back else orden_brazo):
			var tr: Array = _tramos.get(n + ("_l" if back else "_r"), tramos[n])
			_pieza(n + lado, tr[0], tr[1], back_dark if back else 0.0)
		if not back and ring_glow > 0.01:
			# el anillo ya brilla en el PNG; con construcciones activas, halo extra
			draw_circle(Hd + (Hd - E).normalized() * 5.0, 3.0 + ring_glow * 4.0, Color(RING, 0.15 + ring_glow * 0.55))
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
		if _ropa() and _pieza("torso", C, P, 0.0, ROPA):
			return
		poly(body, cloth)
		if outline_pass:
			return
		# cremallera, cinturón y bolsillo del pecho del mono de vuelo
		line(C + fw * 15.0 + up * 4.0, P + fw * 12.0 + up * 8.0, cloth_dk, 2.0)
		line(P + fw * 13.0 + up * 6.0, P - fw * 13.0 + up * 6.0, belt, 5.0)
		draw_rect(Rect2(C + fw * 4.0 - up * 8.0, Vector2(9, 7)), shade(cloth_hi))
		line(C - fw * 14.0 - up * 6.0, C + fw * 10.0 + up * 6.0, cloth_hi, 1.5)
		return
	if _pieza("torso", C, P):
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


## Casco blanco con franja naranja, visera subida, auricular y barbuquejo: deja la cara libre.
func _casco(H: Vector2, hu: Vector2, hf: Vector2, r: float) -> void:
	var q := func(x: float, y: float) -> Vector2: return H + (hf * x + hu * y) * r
	var shell := PackedVector2Array()
	# de la frente a la nuca por arriba, y vuelta por delante de la oreja
	for i in 13:
		var a: float = lerpf(0.42, PI + 0.55, i / 12.0)
		shell.append(q.call(-0.1 + cos(a) * 1.2, 0.22 + sin(a) * 1.18))
	shell.append(q.call(-0.35, -0.62))
	shell.append(q.call(0.12, -0.3))
	shell.append(q.call(0.2, 0.4))
	poly(shell, Color("#dfe3e2"))
	line(q.call(-0.95, 0.95), q.call(0.35, 1.28), PATCH, 3.0)
	poly(PackedVector2Array([q.call(0.3, 1.22), q.call(0.85, 0.98), q.call(1.1, 0.62), q.call(0.45, 0.7)]), Color("#27333c"))
	draw_circle(q.call(-0.12, 0.0), r * 0.34, shade(Color("#3a444b")))
	line(q.call(0.0, -0.35), q.call(0.5, -0.85), Color("#3a444b"), 2.0)


func _head() -> void:
	var C: Vector2 = J["chest"]
	var hu: Vector2 = J["head_up"]
	var H: Vector2 = J["head"]
	if piezas and (_ps(0.86) or _ropa()):
		# la cabeza PNG trae su propio cuello: se baja para que asiente en el cuello
		# del traje (también el halo, para que lo siga)
		H -= hu * NECK_DROP
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	if _ps(0.86) and _pieza("head", H, H - hu * r):
		return
	if casco and not _ps(0.86) and _ropa() and _pieza("head__casco", H, H - hu * r, 0.0, ROPA):
		return
	if not _ps(0.86) and _ropa() and _pieza("head", H, H - hu * r, 0.0, ROPA):
		if casco:
			_casco(H, hu, hf, r)
		return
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


## Dibuja una pieza del traje haciendo coincidir sus dos anclas con `a` y `b`.
## Devuelve false si no hay que usarla (pasada del halo vectorial o PNG ausente).
## `ropa` = carpeta del mono de piloto, en vez de las piezas del traje.
func _pieza(part: String, a: Vector2, b: Vector2, darken: float = 0.0, ropa: String = "") -> bool:
	if outline_pass or not piezas:
		return false
	var t: Texture2D = _tex_pieza(part) if ropa == "" else RigBase.sprite("res://assets/art/%s/%s.png" % [ropa, part])
	if t == null:
		return false
	var xf: Transform2D = _xf_pieza(part, a, b, ropa)
	draw_set_transform_matrix(xf)
	var fl: float = _flex.get(part, 0.0) if ropa == "" else 0.0
	var tf: Texture2D = _tex_pieza(part + "__flex") if fl > 0.0 else null
	if tf != null:   # debajo, la de flexión; encima, la normal, que se apaga al doblar
		draw_texture(tf, Vector2.ZERO, _tex_mod(darken))
		_puestas.append([tf, xf])
	if tf == null or fl < 1.0:
		var m: Color = _tex_mod(darken)
		if tf != null:
			m.a *= 1.0 - fl
		draw_texture(t, Vector2.ZERO, m)
	if tf == null:
		_puestas.append([t, xf])
	draw_set_transform_matrix(body_xf)
	return true


func _tex_pieza(part: String) -> Texture2D:
	var dir: String = _carpeta_de(part)
	if part == "head" and expresion != "":
		var v: Texture2D = RigBase.sprite("res://assets/art/%s/head__%s.png" % [dir, expresion])
		if v != null:
			return v
	if part == "forearm" and not wears_ring:
		# el anillo ya no está en su mano (Abin Sur, cuando busca a Hal)
		var sin: Texture2D = RigBase.sprite("res://assets/art/%s/forearm__sin.png" % dir)
		if sin != null:
			return sin
	return RigBase.sprite("res://assets/art/%s/%s.png" % [dir, part])


## Carpeta de la que sale una pieza: la del personaje si la tiene, si no la de Hal.
func _carpeta_de(part: String) -> String:
	if carpeta != "hal" and anclas_propias.has(part.trim_suffix("__flex")) \
			and RigBase.sprite("res://assets/art/%s/%s.png" % [carpeta, part]) != null:
		return carpeta
	return "hal"


func _xf_pieza(part: String, a: Vector2, b: Vector2, ropa: String = "") -> Transform2D:
	part = part.trim_suffix("__flex")
	var anc: Array
	if part == "head__casco":
		anc = CASCO
	elif ropa != "":
		anc = PiezasLanterns.ANCLAS[ropa][part]
	else:
		anc = anclas_propias[part] if _carpeta_de(part) != "hal" else PIEZAS[part]
	var pa: Vector2 = anc[0]
	var pb: Vector2 = anc[1]
	var ds: Vector2 = pb - pa
	var dt: Vector2 = b - a
	var s: float = dt.length() / ds.length()
	return body_xf * Transform2D(dt.angle() - ds.angle(), Vector2(s, s), 0.0, a) * Transform2D(0.0, -pa)


## Piezas que lleva el traje completo y dónde van: [pieza, a, b] (para el halo).
func piezas_colocadas() -> Array:
	var P: Vector2 = J["pelvis"]
	var hu: Vector2 = J["head_up"]
	var H: Vector2 = (J["head"] as Vector2) - hu * NECK_DROP
	var out: Array = []
	for side in ["l", "r"]:
		var K: Vector2 = J[side + "_knee"]
		var F: Vector2 = J[side + "_foot"]
		var lado: String = "_l" if side == "l" else ""
		for e: Array in [["thigh", J["cadera_" + side], K], ["shin", K, F], ["boot", F - (F - K).normalized() * 10.0, F],
				["upper_arm" + lado, J["hombro_l"] if side == "l" else J["shoulder"], J[side + "_elbow"]],
				["forearm" + lado, J[side + "_elbow"], J[side + "_hand"]]]:
			var tr: Array = _tramos.get(String(e[0]).trim_suffix("_l") + "_" + side, [e[1], e[2]])
			out.append([_con_flex(e[0], String(e[0]) + "_" + side if e[0] in ["thigh", "shin", "boot"] else String(e[0])), tr[0], tr[1]])
	out.append([_con_flex("torso", "torso"), J["chest"], P])
	out.append(["head", H, H - hu * head_r])
	return out


func _con_flex(part: String, clave: String) -> String:
	return part + "__flex" if float(_flex.get(clave, 0.0)) > 0.5 and _tex_pieza(part + "__flex") != null else part


## Dibuja el halo en `ci` (el nodo del halo): cada pieza con margen, para que el shader
## pueda dilatar su silueta más allá del borde del PNG.
func dibujar_halo(ci: CanvasItem) -> void:
	if J.is_empty():
		return
	var m := Color(0.3, 1.0, 0.5, _halo_a)
	var g: float = HALO_MARGEN
	for e in piezas_colocadas():
		if _halo_bajo:
			var part: String = e[0]
			var th: Texture2D = _tex_halo(part)
			if th != null:
				ci.draw_set_transform_matrix(_xf_pieza(e[0], e[1], e[2]))
				ci.draw_texture(th, Vector2(-g, -g), Color(1, 1, 1, minf(_halo_a * HALO_PNG_K, 1.0)))
			continue
		var t: Texture2D = _tex_pieza(e[0])
		if t == null:
			continue
		var r := Rect2(-g, -g, t.get_width() + g * 2.0, t.get_height() + g * 2.0)
		ci.draw_set_transform_matrix(_xf_pieza(e[0], e[1], e[2]))
		ci.draw_texture_rect_region(t, r, r, m)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Aura ya hecha de una pieza (`<pieza>__halo.png`, en la misma carpeta que la pieza y con
## HALO_MARGEN de margen por lado), o null si no la hay.
func _tex_halo(part: String) -> Texture2D:
	if _halo_tex_dir != carpeta:
		_halo_tex.clear()
		_halo_tex_dir = carpeta
	if not _halo_tex.has(part):
		_halo_tex[part] = RigBase.sprite("res://assets/art/%s/%s__halo.png" % [_carpeta_de(part), part])
	return _halo_tex[part]


## Nodo hijo que dibuja el halo detrás de Hal con `halo_piezas.gdshader`.
class HaloPiezas extends Node2D:
	var rig: HalRig

	func _draw() -> void:
		if rig != null:
			rig.dibujar_halo(self)
