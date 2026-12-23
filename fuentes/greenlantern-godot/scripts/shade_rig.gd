class_name ShadeRig
extends SoldierRig
## Proyecciones del miedo con las que el anillo pone a prueba a Hal en el
## lugar del impacto (Capítulo 1). Siluetas de humo oscuro con bordes y ojos
## ámbar, que parpadean y se deshacen en jirones; no son personajes reales.
##   form: "shade"  (garras, cuerpo a cuerpo)
##         "caster" (lanza descargas de miedo a distancia)
##         "brute"  (corpulenta, con guardia frontal)
##         "boss"   (la Gran Sombra: el miedo más grande de Hal)

const SMOKE := Color("#0d0a12")
const SMOKE_HI := Color("#2a1f2e")
const EMBER := Color("#ffb43a")
const EMBER_DK := Color("#b3561a")

var form: String = "shade"
var _wisps: Array = []


func _init() -> void:
	super()
	rifle = false
	outline = Color(1.0, 0.62, 0.18, 0.45)
	contra_on = false   # un miedo no recibe luz: la trae puesta
	for i in 6:
		_wisps.append(randf() * TAU)


func _update_extra(delta: float) -> void:
	super(delta)
	jitter = maxf(jitter, 0.8 + (1.4 if form == "boss" else 0.0))
	outline.a = 0.35 + 0.15 * sin(_t * 6.0) + holo * 0.3


func _c2(col: Color, back: bool) -> Color:
	return col.darkened(0.4) if back else col


func _draw_back_layer() -> void:
	# halo ámbar tenue detrás de la figura
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null:
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -110)) as Vector2)
	var s: float = 1.0 if form != "boss" else 1.8
	draw_texture_rect(g, Rect2(c - Vector2(130, 150) * s * size_mul, Vector2(260, 300) * s * size_mul), false, Color(1.0, 0.5, 0.15, 0.12 + 0.05 * sin(_t * 3.0)))


func _draw_body() -> void:
	var P: Vector2 = J["pelvis"]
	var w: float = 1.45 if form in ["brute", "boss"] else 1.0
	_sleg(P, J["l_knee"], J["l_foot"], true, w)
	_sarm(J["shoulder"], J["l_elbow"], J["l_hand"], true, w)
	_storso(w)
	_sleg(P, J["r_knee"], J["r_foot"], false, w)
	_shead(w)
	_sarm(J["shoulder"], J["r_elbow"], J["r_hand"], false, w)
	if heavy and guard > 0.05:
		_shield()


func _sleg(P: Vector2, K: Vector2, F: Vector2, back: bool, w: float) -> void:
	cap(P, K, 11.0 * w, 8.0 * w, _c2(SMOKE, back))
	# la pierna se deshace en humo cerca del suelo
	cap(K, K.lerp(F, 0.8), 8.0 * w, 3.0 * w, _c2(SMOKE, back))
	if not outline_pass and not back:
		var d: Vector2 = (F - K).normalized()
		line(K + d.orthogonal() * 7.0 * w, K.lerp(F, 0.6) + d.orthogonal() * 4.0 * w, EMBER_DK, 1.5)


func _sarm(S: Vector2, E: Vector2, Hd: Vector2, back: bool, w: float) -> void:
	cap(S, E, 9.0 * w, 7.0 * w, _c2(SMOKE, back))
	cap(E, Hd, 7.0 * w, 5.0 * w, _c2(SMOKE_HI, back))
	var d: Vector2 = (Hd - E).normalized()
	var n: Vector2 = d.orthogonal()
	# garras
	for k in 3:
		var o: float = (float(k) - 1.0) * 4.0 * w
		var a: Vector2 = Hd + n * o
		var b: Vector2 = Hd + d * 14.0 * w + n * o * 1.6
		if outline_pass:
			draw_line(a, b, outline, 5.0)
		else:
			draw_line(a, b, shade(_c2(SMOKE_HI, back)), 3.0, true)
			if not back:
				draw_circle(b, 1.6, Color(EMBER, 0.8))
	if form == "caster" and not back and not outline_pass:
		var g: float = 0.5 + 0.5 * sin(_t * 9.0)
		draw_circle(Hd + d * 6.0, 7.0 + g * 3.0, Color(EMBER, 0.35 + holo * 0.4))
		draw_circle(Hd + d * 6.0, 3.5, Color(1.0, 0.9, 0.6, 0.9))


func _storso(w: float) -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var body := PackedVector2Array([
		P - fw * 12.0 * w, P + fw * 12.0 * w, P + fw * 15.0 * w + up * 24.0,
		C + fw * 19.0 * w - up * 12.0, C + fw * 14.0 * w + up * 6.0, C - fw * 12.0 * w + up * 8.0,
		C - fw * 20.0 * w - up * 10.0, P - fw * 15.0 * w + up * 26.0])
	poly(body, SMOKE)
	if outline_pass:
		return
	# grietas de luz ámbar en el pecho
	var g: float = 0.6 + 0.4 * sin(_t * 4.0 + 1.0)
	line(C + fw * 4.0 - up * 6.0, C + fw * 9.0 * w - up * 22.0, Color(EMBER, g), 2.0)
	line(C + fw * 9.0 * w - up * 22.0, C + fw * 3.0 - up * 34.0, Color(EMBER_DK, g), 1.6)
	# jirones de humo que se desprenden de la espalda
	for i in _wisps.size():
		var ph: float = float(_wisps[i]) + _t * (1.4 + i * 0.2)
		var base: Vector2 = C.lerp(P, float(i) / float(_wisps.size())) - fw * 16.0 * w
		var tip: Vector2 = base - fw * (16.0 + 10.0 * sin(ph)) * w + up * (8.0 + 6.0 * cos(ph))
		draw_line(base, tip, Color(SMOKE_HI, 0.55), 5.0 * w, true)
	if form == "boss":
		# corona de púas
		var S: Vector2 = J["shoulder"]
		for k in 4:
			var a: Vector2 = S - fw * (14.0 - k * 9.0) * w + up * 6.0
			draw_colored_polygon(PackedVector2Array([a - fw * 4.0, a + fw * 4.0, a + up * (20.0 + k * 4.0) - fw * 6.0]), shade(SMOKE))


func _shead(w: float) -> void:
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r * (1.25 if form in ["brute", "boss"] else 1.05)
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	# cabeza encapuchada y alargada, sin rostro
	var hood := PackedVector2Array([Pf.call(-1.1, -0.6), Pf.call(-1.15, 0.5), Pf.call(-0.6, 1.25), Pf.call(0.2, 1.4),
		Pf.call(0.9, 0.9), Pf.call(1.2, 0.2), Pf.call(1.05, -0.5), Pf.call(0.6, -1.0), Pf.call(-0.4, -0.9)])
	poly(hood, SMOKE)
	if outline_pass:
		return
	if form == "boss" or form == "brute":
		for s in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.3 + s * 0.3, 0.9), Pf.call(0.1 + s * 0.3, 1.0), Pf.call(-0.5 + s * 0.4, 2.0)]), shade(SMOKE_HI))
	# ojos ámbar (sin pupila)
	var gl: float = 0.75 + 0.25 * sin(_t * 7.0)
	var eye := PackedVector2Array([Pf.call(0.45, 0.2), Pf.call(0.95, 0.3), Pf.call(1.0, 0.12), Pf.call(0.5, 0.06)])
	draw_colored_polygon(eye, Color(EMBER, gl))
	draw_circle(Pf.call(0.78, 0.18), r * 0.5, Color(1.0, 0.6, 0.15, 0.15 * gl))
	if form == "boss":
		# boca de luz que se abre al atacar
		draw_line(Pf.call(0.55, -0.45), Pf.call(1.0, -0.38), Color(EMBER, 0.5 + holo * 0.5), 3.0, true)
