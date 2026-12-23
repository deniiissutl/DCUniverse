class_name SoldierRig
extends RigBase
## Soldado del ejército de Korugar (recreado por el simulador de Oa): armadura
## negra con placas amarillas, casco cerrado con visor amarillo y fusil de
## energía. «heavy» = soldado pesado con hombreras y escudo energético frontal.

const ARMOR := Color("#17181c")
const PLATE := Color("#2a2b31")
const YELLOW := Color("#f2c230")
const YELLOW_DK := Color("#a37a12")
const VISOR := Color("#ffe15c")

var heavy: bool = false
var guard: float = 0.0          # 0..1 escudo frontal desplegado (pesado)
var guard_broken: float = 0.0   # parpadeo al romperse
var rifle: bool = true
var holo: float = 0.0           # interferencia del simulador
var surrender: bool = false
var acento: Color = YELLOW
var acento_dk: Color = YELLOW_DK
var visor_c: Color = VISOR
var piezas: bool = false
var campo := Color(0.62, 0.78, 1.0)   # energía del escudo
var _hombro_r: float = -3.5       # el hombro cercano, atrás; el lejano, delante: el cuerpo gana fondo
var _hombro_l: float = 6.5
var _ancho: float = 1.16          # grosor del cuerpo del pesado
var _dos_hombreras: bool = false
var _deriva: float = 0.25         # ángulo del arma respecto al antebrazo cuando manda la pose
var _hombrera: float = 15.0      # tamaño de la hombrera del pesado
var _cache: Dictionary = {}      # pieza -> [textura, anclas]
var _t: float = 0.0


func _init() -> void:
	super()
	torso_len = 56.0
	neck_len = 6.0
	head_r = 15.0
	upper_arm = 31.0
	fore_arm = 29.0
	thigh = 44.0
	shin = 43.0
	outline = Color(0.05, 0.04, 0.0, 0.55)


## Uniforme del Korugar real (Capítulo 6): acero frío y visor carmín, sin nada amarillo. Lleva piezas
## PNG (`herramientas/soldado_piezas.py`); si faltan, se queda el dibujo vectorial.
func uniforme_korugar() -> void:
	piezas = _admite_piezas() and RigBase.sprite(PiezasSoldado.CARPETA + "torso.png") != null
	if piezas:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		self_modulate = Color(0.68, 0.655, 0.6)   # compensa `Vigilancia.FRIO`, pensado para el vector oscuro
	acento = Color("#8d9cb8")
	acento_dk = Color("#4a566c")
	visor_c = Color("#ff6a58")


func _update_extra(delta: float) -> void:
	_t += delta
	holo = maxf(0.0, holo - delta * 3.0)
	jitter = holo * 6.0


func _admite_piezas() -> bool:
	return true


func _con_piezas() -> bool:
	return piezas


# ---------------------------------------------------------------- cuerpo por piezas

## Agarre del fusil según lo levantado que está el brazo: [r_sh, empuñadura desde el hombro, ángulo]
## (quien lleve otra arma cambia `_agarre`)
const AGARRE := [[0.3, Vector2(9.0, 31.0), 0.95], [1.2, Vector2(17.0, 21.0), 0.3], [1.55, Vector2(22.0, 6.0), 0.0]]
const CADERA_R := Vector2(-3.0, 0.0)
const CADERA_L := Vector2(4.0, -3.0)
const TINTA_ESCUDO := Color(0.03, 0.04, 0.06)
const APOYO := 25.0          # de la empuñadura a la mano de apoyo


func _pon(part: String, a: Vector2, b: Vector2, luz: float = 1.0, ancho: float = 1.0, alfa: float = 1.0) -> void:
	if not _cache.has(part):
		_cache[part] = _pieza(part)
	var pz: Array = _cache[part]
	if pz.is_empty():
		return
	var t: Texture2D = pz[0]
	var anc: Array = pz[1]
	var ds: Vector2 = anc[1] - anc[0]
	var dt: Vector2 = b - a
	var s: float = dt.length() / ds.length()
	var xf: Transform2D = body_xf * Transform2D(dt.angle() - ds.angle(), Vector2(s * ancho, s), 0.0, a) * Transform2D(0.0, -(anc[0] as Vector2))
	draw_set_transform_matrix(xf)
	draw_texture(t, Vector2.ZERO, Color(_tex_mod(1.0 - luz), alfa))
	if alfa >= 1.0:   # lo translúcido (luces) no recorta la luz de contorno
		_puestas.append([t, xf])
	draw_set_transform_matrix(body_xf)


## [textura, [ancla a, ancla b]] de una pieza, o vacío si no existe.
func _pieza(part: String) -> Array:
	var t: Texture2D = RigBase.sprite(PiezasSoldado.CARPETA + part + ".png")
	return [] if t == null else [t, PiezasSoldado.ANCLAS[part]]


## Dónde va el arma: [mano desde el hombro, ángulo, cuánto corre el asta por la mano, 0..1 mano de
## apoyo, distancia entre manos].
func _agarre(r: float) -> Array:
	var x: float = clampf(r, AGARRE[0][0], AGARRE[2][0])
	var i: int = 0 if x <= float(AGARRE[1][0]) else 1
	var t: float = inverse_lerp(AGARRE[i][0], AGARRE[i + 1][0], x)
	return [(AGARRE[i][1] as Vector2).lerp(AGARRE[i + 1][1], t), lerpf(AGARRE[i][2], AGARRE[i + 1][2], t), 0.0, 1.0, APOYO]


## 1: los brazos van al arma · 0: tumbado, herido o golpeando con ella por delante, mandan los de la pose.
func _peso_arma(r: float) -> float:
	var golpe: float = smoothstep(0.25, 0.4, float(pose["lean"])) * (1.0 - smoothstep(0.2, 0.5, float(pose["r_el"])))
	return smoothstep(0.0, 0.15, r) * (1.0 - smoothstep(1.7, 2.0, r)) * (1.0 - golpe)


## Montaje en tres cuartos. Los brazos van a donde está el arma, no al revés; los pies apoyan planos.
## `J` no se toca: es solo dibujo.
func _cuerpo_piezas() -> void:
	var w: float = _ancho if heavy else 1.0
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var S: Vector2 = J["shoulder"]
	var sr: Vector2 = S + fw * _hombro_r
	var sl: Vector2 = S + fw * _hombro_l - up * 0.5
	var armado: bool = rifle and not surrender
	var r: float = pose["r_sh"]
	var k: float = _peso_arma(r) if armado else 0.0
	var ag: Array = _agarre(r)
	var ang: float = lerp_angle(((J["r_hand"] as Vector2) - (J["r_elbow"] as Vector2)).angle() - _deriva, ag[1], k)
	var e := Vector2.from_angle(ang)
	var br: Array[Vector2] = dos_huesos(sr, ((J["r_hand"] as Vector2) + fw * _hombro_r).lerp(S + (ag[0] as Vector2), k), upper_arm, fore_arm)
	var ml: Vector2 = (J["l_hand"] as Vector2) + fw * _hombro_l
	var con_escudo: float = guard if heavy else 0.0
	var ap: float = ag[3]
	var otra: Vector2 = br[1] + e * float(ag[4]) + e.orthogonal() * -3.4
	ml = ml.lerp(otra.lerp(S + fw * _hombro_l + Vector2(1.0, 57.0), 1.0 - ap), maxf(k, _dos_manos(r) if armado else 0.0))
	ml = ml.lerp(S + fw * 38.0 - up * 22.0, con_escudo)
	var bl: Array[Vector2] = dos_huesos(sl, ml, upper_arm, fore_arm)
	_pon("upper_arm", sl, bl[0], 0.62, w)
	_pon("forearm_l", bl[0], bl[1], 0.66, w)
	if _dos_hombreras:
		_pon("hombrera", sl, sl - up * _hombrera, 0.6)
	_pierna(CADERA_L, J["l_knee"], J["l_foot"], 0.64, w)
	_pierna(CADERA_R, J["r_knee"], J["r_foot"], 0.94, w)
	_pon("head__sin" if surrender else "head", J["head"], (J["head"] as Vector2) - (J["head_up"] as Vector2) * head_r)
	_pon("torso", J["chest"], J["pelvis"], 1.0, w)
	_sobre_torso(w)
	if armado:
		var asta: Vector2 = br[1] - e * float(ag[2]) * k
		_pon(_arma(), asta, asta + e * 46.0)
		if k * ap > 0.6 and con_escudo < 0.3:
			var p: Vector2 = br[1] + e * float(ag[4])
			_pon("dedos", p - e.orthogonal(), p - e.orthogonal() * 6.0, 0.8)
	_pon("upper_arm", sr, br[0], 1.0, w)
	_pon("forearm", br[0], br[1], 1.0, w)
	if heavy:
		_pon("hombrera", sr, sr - up * _hombrera)
		if guard > 0.05:
			_escudo_antidisturbios(bl[1])


## Escudo de energía de canto, con marco de acero y banda carmín, en la mano lejana. Parpadea al romperse.
func _escudo_antidisturbios(mano: Vector2) -> void:
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var c: Vector2 = mano + fw * 7.0
	var g: float = guard
	var brilla: float = 1.0 if guard_broken <= 0.0 else (0.3 + 0.7 * float(int(_t * 30.0) % 2))
	var cara := PackedVector2Array()
	var tonos := PackedColorArray()
	var canto := PackedVector2Array()
	for i in 13:
		var a: float = lerpf(-1.0, 1.0, float(i) / 12.0)
		canto.append(c + fw * cos(a * 1.1) * 17.0 * g + up * a * 74.0 * g)
	for i in 13:
		cara.append(canto[i])
		tonos.append(Color(campo, 0.34 * g * brilla))
	for a: float in [1.0, -1.0]:
		cara.append(c - fw * 3.0 + up * a * 68.0 * g)
		tonos.append(Color(campo * 0.6, 0.1 * g * brilla))
	draw_polygon(cara, tonos)
	for a: float in [-0.56, -0.18, 0.2, 0.58]:   # nervios del campo
		draw_line(c + fw * -2.0 + up * a * 70.0 * g, c + fw * cos(a * 1.1) * 17.0 * g + up * a * 74.0 * g, Color(campo.lightened(0.2), 0.22 * g * brilla), 1.2, true)
	draw_polyline(canto, Color(TINTA_ESCUDO, 0.9 * g), 5.0, true)
	draw_polyline(canto, Color(0.6, 0.72, 0.9, g), 2.6, true)
	draw_polyline(canto.slice(5, 8), Color(0.86, 0.2, 0.25, g * brilla), 3.4, true)
	draw_line(c - fw * 5.0 - up * 11.0, c - fw * 5.0 + up * 11.0, Color(0.13, 0.16, 0.22, g), 4.0, true)   # asa


## Peso de la segunda mano sobre el arma cuando los brazos no van a ella (alzarla a dos manos).
func _dos_manos(_r: float) -> float:
	return 0.0


func _sobre_torso(_w: float) -> void:
	pass


func _arma() -> String:
	return "fusil"


func _pierna(off: Vector2, K: Vector2, F: Vector2, luz: float, w: float) -> void:
	K += off
	F += off
	var d: Vector2 = F - K
	var a: float = atan2(d.x, d.y)
	# en el suelo, la bota apoya; en el aire o de rodillas, sigue a la espinilla
	var giro: float = a * maxf(0.28, maxf(smoothstep(3.0, 16.0, -F.y - 3.0), smoothstep(0.9, 1.3, absf(a))))
	_pon("thigh", (J["pelvis"] as Vector2) + off, K, luz, w)
	_pon("shin", K, F, luz * 0.95, w)
	_pon("boot", F - limb_dir(giro) * 10.0, F, luz * 0.95)


# ---------------------------------------------------------------- cuerpo vectorial

func _draw_body() -> void:
	if piezas:
		if not outline_pass:   # la tinta ya va en las piezas
			_cuerpo_piezas()
		return
	var P: Vector2 = J["pelvis"]
	_leg(P, J["l_knee"], J["l_foot"], true)
	_arm(J["shoulder"], J["l_elbow"], J["l_hand"], true)
	_torso()
	_leg(P, J["r_knee"], J["r_foot"], false)
	_helmet()
	if rifle and not surrender:
		_rifle()
	_arm(J["shoulder"], J["r_elbow"], J["r_hand"], false)
	if heavy and guard > 0.05:
		_shield()


func _c(col: Color, back: bool) -> Color:
	return col.darkened(0.35) if back else col


func _leg(P: Vector2, K: Vector2, F: Vector2, back: bool) -> void:
	var w: float = 1.25 if heavy else 1.0
	cap(P, K, 11.0 * w, 9.0 * w, _c(ARMOR, back))
	cap(K, F, 9.0 * w, 7.5 * w, _c(PLATE, back))
	circ(K, 7.5 * w, _c(acento_dk, back))
	var sole := PackedVector2Array([F + Vector2(-9, -11), F + Vector2(6, -11), F + Vector2(16, -4), F + Vector2(17, 0), F + Vector2(-10, 0)])
	poly(sole, _c(ARMOR, back))


func _arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	var w: float = 1.25 if heavy else 1.0
	cap(S, E, 9.5 * w, 8.0 * w, _c(ARMOR, back))
	cap(E, Hd, 8.0 * w, 7.0 * w, _c(PLATE, back))
	draw_hand(Hd, (Hd - E).normalized(), 7.5 * w, _c(Color("#22242a"), back))
	if not back and not outline_pass:
		var d: Vector2 = (Hd - E).normalized()
		line(E.lerp(Hd, 0.3) + d.orthogonal() * 7.0, E.lerp(Hd, 0.7) + d.orthogonal() * 6.0, acento, 2.5)


func _torso() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var w: float = 1.3 if heavy else 1.0
	var body := PackedVector2Array([
		P - fw * 14.0 * w, P + fw * 13.0 * w, P + fw * 15.0 * w + up * 24.0,
		C + fw * 18.0 * w - up * 14.0, C + fw * 15.0 * w + up * 4.0, C - fw * 12.0 * w + up * 6.0,
		C - fw * 18.0 * w - up * 10.0, P - fw * 15.0 * w + up * 26.0])
	poly(body, ARMOR)
	if outline_pass:
		return
	# coraza amarilla y cinturón
	var plate := PackedVector2Array([C + fw * 2.0 + up * 2.0, C + fw * 15.0 * w + up * 1.0, C + fw * 17.0 * w - up * 16.0,
		P + fw * 13.0 * w + up * 30.0, P + fw * 2.0 + up * 30.0])
	poly(plate, acento_dk)
	poly(PackedVector2Array([C + fw * 6.0, C + fw * 14.0 * w, C + fw * 15.0 * w - up * 12.0, C + fw * 6.0 - up * 16.0]), acento)
	line(P + fw * 14.0 * w + up * 8.0, P - fw * 14.0 * w + up * 8.0, acento_dk, 5.0)
	if heavy:
		# hombrera pesada
		var S: Vector2 = J["shoulder"]
		poly(PackedVector2Array([S - fw * 16.0 + up * 10.0, S + fw * 16.0 + up * 10.0, S + fw * 20.0 - up * 10.0, S - fw * 18.0 - up * 12.0]), PLATE)
		line(S - fw * 16.0 + up * 9.0, S + fw * 16.0 + up * 9.0, acento, 3.0)


func _helmet() -> void:
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r * (1.12 if heavy else 1.0)
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	var helm := PackedVector2Array([Pf.call(-0.95, -0.6), Pf.call(-1.0, 0.4), Pf.call(-0.55, 0.95), Pf.call(0.2, 1.08),
		Pf.call(0.85, 0.75), Pf.call(1.08, 0.25), Pf.call(1.12, -0.35), Pf.call(0.8, -0.9), Pf.call(-0.3, -0.95)])
	poly(helm, ARMOR)
	if outline_pass:
		return
	# cresta y visor
	draw_line(Pf.call(-0.6, 0.95), Pf.call(0.6, 1.02), shade(acento_dk), r * 0.18, true)
	var visor := PackedVector2Array([Pf.call(0.3, 0.32), Pf.call(1.1, 0.26), Pf.call(1.1, 0.02), Pf.call(0.35, 0.08)])
	var vc: Color = visor_c if not surrender else visor_c.darkened(0.5)
	draw_colored_polygon(visor, shade(vc))
	draw_circle(Pf.call(0.85, 0.16), r * 0.35, Color(visor_c, 0.18))


func _rifle() -> void:
	var Hd: Vector2 = J["r_hand"]
	var E: Vector2 = J["r_elbow"]
	var d: Vector2 = (Hd - E).normalized()
	var aim: Vector2 = d.rotated(-0.25) if not heavy else d
	var a: Vector2 = Hd - aim * 16.0
	var b: Vector2 = Hd + aim * 46.0
	cap(a, b, 5.0, 4.0, Color("#2b2d33"))
	if not outline_pass:
		line(Hd + aim * 30.0, b + aim * 4.0, acento, 2.0)
		draw_circle(b + aim * 3.0, 3.0, shade(visor_c))


func _shield() -> void:
	if outline_pass:
		return
	var Hd: Vector2 = J["l_hand"].lerp(J["r_hand"], 0.5) + J["fwd"] * 18.0
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var g: float = guard
	var flick: float = 1.0 if guard_broken <= 0.0 else (0.3 + 0.7 * float(int(_t * 30.0) % 2))
	var c := Color(acento.lightened(0.15), 0.32 * g * flick)
	var pts := PackedVector2Array()
	for i in 13:
		var a: float = lerpf(-1.1, 1.1, float(i) / 12.0)
		pts.append(Hd + fw * cos(a) * 18.0 * g + up * sin(a) * 78.0)
	pts.append(Hd - fw * 4.0 + up * 70.0)
	pts.append(Hd - fw * 4.0 - up * 70.0)
	draw_colored_polygon(pts, c)
	draw_polyline(pts, Color(acento.lightened(0.35), 0.8 * g * flick), 3.0, true)
