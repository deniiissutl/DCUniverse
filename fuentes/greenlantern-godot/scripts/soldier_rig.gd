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


func _update_extra(delta: float) -> void:
	_t += delta
	holo = maxf(0.0, holo - delta * 3.0)
	jitter = holo * 6.0


func _draw_body() -> void:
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
	circ(K, 7.5 * w, _c(YELLOW_DK, back))
	var sole := PackedVector2Array([F + Vector2(-9, -11), F + Vector2(6, -11), F + Vector2(16, -4), F + Vector2(17, 0), F + Vector2(-10, 0)])
	poly(sole, _c(ARMOR, back))


func _arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	var w: float = 1.25 if heavy else 1.0
	cap(S, E, 9.5 * w, 8.0 * w, _c(ARMOR, back))
	cap(E, Hd, 8.0 * w, 7.0 * w, _c(PLATE, back))
	draw_hand(Hd, (Hd - E).normalized(), 7.5 * w, _c(Color("#22242a"), back))
	if not back and not outline_pass:
		var d: Vector2 = (Hd - E).normalized()
		line(E.lerp(Hd, 0.3) + d.orthogonal() * 7.0, E.lerp(Hd, 0.7) + d.orthogonal() * 6.0, YELLOW, 2.5)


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
	poly(plate, YELLOW_DK)
	poly(PackedVector2Array([C + fw * 6.0, C + fw * 14.0 * w, C + fw * 15.0 * w - up * 12.0, C + fw * 6.0 - up * 16.0]), YELLOW)
	line(P + fw * 14.0 * w + up * 8.0, P - fw * 14.0 * w + up * 8.0, YELLOW_DK, 5.0)
	if heavy:
		# hombrera pesada
		var S: Vector2 = J["shoulder"]
		poly(PackedVector2Array([S - fw * 16.0 + up * 10.0, S + fw * 16.0 + up * 10.0, S + fw * 20.0 - up * 10.0, S - fw * 18.0 - up * 12.0]), PLATE)
		line(S - fw * 16.0 + up * 9.0, S + fw * 16.0 + up * 9.0, YELLOW, 3.0)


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
	draw_line(Pf.call(-0.6, 0.95), Pf.call(0.6, 1.02), shade(YELLOW_DK), r * 0.18, true)
	var visor := PackedVector2Array([Pf.call(0.3, 0.32), Pf.call(1.1, 0.26), Pf.call(1.1, 0.02), Pf.call(0.35, 0.08)])
	var vc: Color = VISOR if not surrender else VISOR.darkened(0.5)
	draw_colored_polygon(visor, shade(vc))
	draw_circle(Pf.call(0.85, 0.16), r * 0.35, Color(1.0, 0.85, 0.2, 0.18))


func _rifle() -> void:
	var Hd: Vector2 = J["r_hand"]
	var E: Vector2 = J["r_elbow"]
	var d: Vector2 = (Hd - E).normalized()
	var aim: Vector2 = d.rotated(-0.25) if not heavy else d
	var a: Vector2 = Hd - aim * 16.0
	var b: Vector2 = Hd + aim * 46.0
	cap(a, b, 5.0, 4.0, Color("#2b2d33"))
	if not outline_pass:
		line(Hd + aim * 30.0, b + aim * 4.0, YELLOW, 2.0)
		draw_circle(b + aim * 3.0, 3.0, shade(VISOR))


func _shield() -> void:
	if outline_pass:
		return
	var Hd: Vector2 = J["l_hand"].lerp(J["r_hand"], 0.5) + J["fwd"] * 18.0
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var g: float = guard
	var flick: float = 1.0 if guard_broken <= 0.0 else (0.3 + 0.7 * float(int(_t * 30.0) % 2))
	var c := Color(1.0, 0.82, 0.2, 0.32 * g * flick)
	var pts := PackedVector2Array()
	for i in 13:
		var a: float = lerpf(-1.1, 1.1, float(i) / 12.0)
		pts.append(Hd + fw * cos(a) * 18.0 * g + up * sin(a) * 78.0)
	pts.append(Hd - fw * 4.0 + up * 70.0)
	pts.append(Hd - fw * 4.0 - up * 70.0)
	draw_colored_polygon(pts, c)
	draw_polyline(pts, Color(1.0, 0.9, 0.4, 0.8 * g * flick), 3.0, true)
