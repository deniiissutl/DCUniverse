class_name GuardiaSinestro
extends Enemy
## Guardia de Sinestro: la unidad personal del protector de Korugar (Capítulo 6).
## Pelea como el soldado pesado (guardia frontal que rompen los golpes pesados), pero además
## tiene lanza: de lejos dispara, y mientras dispara baja la guardia. Todavía obedecen a un
## Green Lantern: nada amarillo en ellos.
##
## El uniforme (`Rig`) lleva piezas PNG (`herramientas/guardia_piezas.py`); sin ellas, dibujo vectorial.

const DISTANCIA := 420.0            # desde aquí prefiere la lanza


func _ready() -> void:
	kind = "heavy"
	super()
	max_hp *= 0.85
	hp = max_hp
	points = 320
	rig.queue_free()
	var r := Rig.new()
	r.heavy = true
	r.size_mul = 1.24
	rig = r
	add_child(rig)
	rig.set_pose(POSES["guard"], 100.0)
	rig.snap_pose()


func _approach(delta: float, hal: Actor, react: float) -> void:
	var dist: float = absf(hal.wx - wx)
	if cd <= 0.0 and st_t > react and dist > DISTANCIA and dist < 1000.0 and absf(hal.wz - wz) < 110.0 and level.request_token(self):
		_begin("shoot", 0.75 * (0.5 + react))
		return
	super(delta, hal, react)


class Rig extends SoldierRig:
	const TELA := Color("#6e1420")
	const TELA_DK := Color("#3a0a12")
	const CHAPA := Color("#4c586c")
	const FILO := Color("#c3d2ea")
	const OJO := Color("#ff5a4c")
	var mando: bool = false         # comandante: penacho y capa larga
	var general: bool = false:      # Orvak: blindaje pesado, dos hombreras y mazo
		set(v):
			general = v
			_cache.clear()
			_ancho = 1.24 if v else 1.16
			_dos_hombreras = v
			_hombrera = 12.4 if v else 12.6
			_hombro_r = -8.5 if v else -3.5
			_hombro_l = 10.0 if v else 6.5
			_deriva = 0.75 if v else 0.25
	var calor: float = 0.0          # 0..1: rejillas del general abiertas, soltando calor

	# ---- piezas PNG
	const CAPA_N := 9               # tramos de la capa
	var _capa_a := PackedFloat32Array()   # ángulo de cada tramo: 0 cuelga, positivo hacia atrás
	var _antes := Vector2.INF
	var _vel: float = 0.0

	func _init() -> void:
		super()
		_capa_a.resize(CAPA_N)
		_hombrera = 12.6
		piezas = RigBase.sprite(PiezasGuardia.CARPETA + "torso.png") != null
		if piezas:
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			self_modulate = Color(0.88, 0.92, 0.99)   # luz fría de Korugar; con `FRIO` la ajusta `uniforme_korugar`

	func _admite_piezas() -> bool:
		return piezas

	## Las suyas; las del comandante, con `__dren`, y las del general, con `__orvak`; lo que falte, del soldado.
	func _pieza(part: String) -> Array:
		for n: String in ([part + "__orvak", part] if general else ([part + "__dren", part] if mando else [part])):
			if PiezasGuardia.ANCLAS.has(n):
				var t: Texture2D = RigBase.sprite(PiezasGuardia.CARPETA + n + ".png")
				if t != null:
					return [t, PiezasGuardia.ANCLAS[n]]
		return super(part)

	func _arma() -> String:
		return "mazo" if general else "lanza"

	## Firme, la lanza se planta en el suelo; en guardia sale por debajo del escudo; al apuntar va a dos manos.
	func _agarre(r: float) -> Array:
		if general:
			return _agarre_mazo(r)
		var alto: float = smoothstep(1.3, 1.5, r)
		var baja := Vector2(5.0, 33.0).lerp(Vector2(15.0, 14.0), alto)
		var firme: float = (1.0 - smoothstep(1.21, 1.29, r)) * (1.0 - smoothstep(0.06, 0.11, absf(pose["lean"]))) * (1.0 - guard)
		var planta := Vector2(31.0, 22.0)
		var suelo: float = -((J["shoulder"] as Vector2).y + planta.y) - 54.0   # el regatón toca el suelo
		return [baja.lerp(planta, firme), lerpf(lerpf(-0.1, 0.0, alto), -PI * 0.5 + 0.02, firme), suelo * firme, 1.0 - firme, APOYO]

	## Mazo: en reposo, la cabeza en el suelo y las dos manos en el pomo; en guardia, terciado; al apuntar,
	## horizontal como un cañón; al golpear baja hasta el suelo. Aturdido, se apoya en él.
	func _agarre_mazo(r: float) -> Array:
		var lean: float = pose["lean"]
		var hombro: float = (J["shoulder"] as Vector2).y
		var alto: float = smoothstep(1.35, 1.5, r)
		var carga: float = smoothstep(0.3, 0.5, lean)
		var pos: Vector2 = Vector2(5.0, 35.0).lerp(Vector2(13.0, 17.0), alto).lerp(Vector2(10.0, 28.0), carga * (1.0 - alto))
		var ang: float = lerpf(-0.5, 0.0, maxf(alto, carga))
		var corre: float = 0.0
		var sep: float = APOYO
		var golpe: float = carga * (1.0 - smoothstep(0.2, 0.5, float(pose["r_el"]))) * smoothstep(0.6, 0.9, r)
		var suelo: float = -hombro - 46.0   # de la mano al suelo al golpear
		pos = pos.lerp(Vector2(33.0, 46.0), golpe)
		ang = lerpf(ang, asin(clampf((suelo - 11.0) / 73.0, 0.0, 1.0)), golpe)
		sep = lerpf(sep, -14.0, golpe)
		var firme: float = (1.0 - smoothstep(1.21, 1.29, r)) * (1.0 - smoothstep(0.06, 0.11, absf(lean)))
		var caido: float = smoothstep(0.55, 0.7, lean) * (1.0 - smoothstep(0.4, 0.8, r))
		var planta: float = maxf(firme, caido)
		var pt: Vector2 = Vector2(29.0, 30.0).lerp(Vector2(34.0, 12.0), caido)
		pos = pos.lerp(pt, planta)
		ang = lerpf(ang, PI * 0.5 - 0.03, planta)
		corre = (90.0 + hombro + pt.y) * planta
		sep = lerpf(sep, -4.0, planta)
		return [pos, ang, corre, 1.0, sep]

	func _peso_arma(r: float) -> float:
		if not general:
			return super(r)
		return smoothstep(-0.12, 0.08, r) * (1.0 - smoothstep(1.7, 2.2, r))

	func _dos_manos(r: float) -> float:
		return smoothstep(1.7, 2.2, r) if general else 0.0

	func _sobre_torso(w: float) -> void:
		if general:   # brasa de las rejillas: rescoldo siempre, llama al purgar
			var a: float = lerpf(0.3 + 0.08 * sin(_t * 2.2), 0.92 + 0.07 * sin(_t * 17.0), calor)
			_pon("brasa", J["chest"], J["pelvis"], 1.0, w, a)
			if calor > 0.02:
				var c: Vector2 = (J["chest"] as Vector2) - (J["up"] as Vector2) * 18.0
				RigBase.mancha(self, c + (J["fwd"] as Vector2) * 19.0, 30.0, Color(1.0, 0.36, 0.24, 0.5 * calor))

	func _update_extra(delta: float) -> void:
		super(delta)
		if not piezas:
			return
		var p: Vector2 = global_position
		if _antes != Vector2.INF and delta > 0.0:
			var v: float = (p.x - _antes.x) / delta * signf(facing) / maxf(size_mul, 0.1)
			_vel = lerpf(_vel, clampf(v, -700.0, 700.0) if absf(v) < 4000.0 else 0.0, minf(delta * 10.0, 1.0))
		_antes = p
		for i in CAPA_N:
			var f: float = float(i) / CAPA_N
			var meta: float = 0.1 + 0.05 * f + _vel * 0.0017 + sin(_t * 1.7 - f * 2.6) * (0.03 + 0.05 * f) + sin(_t * 3.1 - f * 4.0) * 0.02 * f
			if f < 0.5:   # la tela descansa en la espalda, no la atraviesa
				meta = maxf(meta, float(pose["lean"]) * 1.1 + 0.04)
			_capa_a[i] = lerpf(_capa_a[i], clampf(meta, -0.3, 1.3), minf(delta * (13.0 - 9.0 * f), 1.0))

	func _cuerpo_piezas() -> void:
		if surrender and rifle and mando:   # la lanza, en el suelo
			_pon("lanza", Vector2(4.0, 7.0), Vector2(50.0, 9.0), 0.8)
		elif general and not rifle:
			_pon("mazo", Vector2(2.0, 3.0), Vector2(47.7, -3.0), 0.8)
		_capa_piezas()
		super()

	## Tela con malla: cada tramo sigue al anterior con retraso y se recoge al llegar al suelo.
	func _capa_piezas() -> void:
		if not _cache.has("capa"):
			_cache["capa"] = _pieza("capa")
		var pz: Array = _cache["capa"]
		if pz.is_empty():
			return
		var up: Vector2 = J["up"]
		var fw: Vector2 = J["fwd"]
		var tramo: float = (122.0 if general else (118.0 if mando else 66.0)) / CAPA_N
		var ancho: Vector2 = Vector2(32.0, 62.0) if general else Vector2(23.0, 50.0) if mando else Vector2(21.0, 36.0)
		var p: Vector2 = (J["chest"] as Vector2) - fw * (12.0 if general else 9.0) + up * 2.0
		var de_pie: bool = absf(root_rot) < 0.4
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var ind := PackedInt32Array()
		var luz: Color = _tex_mod(0.12)
		var n := -fw
		for i in CAPA_N + 1:
			var f: float = float(i) / CAPA_N
			var w: float = lerpf(ancho.x, ancho.y, pow(f, 0.7))
			for k: float in [0.72, -0.28]:   # más tela hacia atrás: la de delante la tapa el cuerpo
				var q: Vector2 = p + n * w * k
				if de_pie and q.y > 2.0:
					q.y = 2.0
				pts.append(q)
				uvs.append(Vector2(0.72 - k, f))
				cols.append(luz)
			if i < CAPA_N:
				ind.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
				var a: float = _capa_a[i]
				var d := Vector2(-sin(a), cos(a))
				var sig: Vector2 = p + d * tramo
				if de_pie and sig.y > -1.0:   # se arrastra
					sig = Vector2(p.x - sqrt(maxf(tramo * tramo - pow(maxf(-1.0 - p.y, 0.0), 2.0), 0.0)) * 0.6, -1.0)
				p = sig
				n = n.lerp(Vector2(-d.y, d.x), 0.5).normalized()
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ind, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), (pz[0] as Texture2D).get_rid())

	## Campo carmín con marco de acero, en la mano lejana.
	func _escudo_antidisturbios(mano: Vector2) -> void:
		campo = Color(1.0, 0.42, 0.38)
		super(mano)

	func _draw_body() -> void:
		if not piezas:
			_capa()
		super()

	# ---- respaldo vectorial
	func _capa() -> void:
		var up: Vector2 = J["up"]
		var fw: Vector2 = J["fwd"]
		var S: Vector2 = J["chest"]
		var P: Vector2 = J["pelvis"]
		var largo: float = 78.0 if mando else 34.0
		var v: float = 5.0 * sin(_t * 2.1) + 3.0 * sin(_t * 3.7)
		var pts := PackedVector2Array([S + fw * 8.0 + up * 4.0, S - fw * 16.0 + up * 6.0, P - fw * 30.0 + up * 8.0,
			P + Vector2(-40.0 - v, largo * 0.62), P + Vector2(-34.0 - v * 1.5, largo), P + Vector2(-8.0 - v * 0.5, largo * 0.94), P + fw * 2.0])
		poly(pts, TELA_DK)
		if not outline_pass:
			line(pts[1], pts[2], TELA, 5.0)
			line(pts[2], pts[4], TELA, 4.0)

	func _torso() -> void:
		var P: Vector2 = J["pelvis"]
		var C: Vector2 = J["chest"]
		var up: Vector2 = J["up"]
		var fw: Vector2 = J["fwd"]
		poly(PackedVector2Array([P - fw * 17.0, P + fw * 16.0, P + fw * 18.0 + up * 24.0, C + fw * 23.0 - up * 14.0, C + fw * 18.0 + up * 5.0,
			C - fw * 15.0 + up * 7.0, C - fw * 22.0 - up * 10.0, P - fw * 19.0 + up * 26.0]), ARMOR)
		if outline_pass:
			return
		# peto de acero, banda carmín y faldón de placas
		poly(PackedVector2Array([C - fw * 2.0 + up * 3.0, C + fw * 17.0 + up * 3.0, C + fw * 21.0 - up * 15.0, P + fw * 15.0 + up * 26.0, P + fw * 0.0 + up * 26.0]), CHAPA)
		line(C + fw * 16.0 + up * 2.0, C + fw * 20.0 - up * 15.0, FILO, 2.5)
		line(C - fw * 13.0 + up * 5.0, P + fw * 15.0 + up * 20.0, TELA, 9.0)
		line(P + fw * 17.0 + up * 8.0, P - fw * 17.0 + up * 8.0, CHAPA, 6.0)
		for k in 3:
			var a: Vector2 = P + fw * (-12.0 + k * 11.0) + up * 4.0
			poly(PackedVector2Array([a - fw * 5.0, a + fw * 5.0, a + fw * 5.0 - up * 17.0, a - fw * 5.0 - up * 17.0]), PLATE.lightened(0.05 * k))
		var S: Vector2 = J["shoulder"]
		poly(PackedVector2Array([S - fw * 18.0 + up * 9.0, S - fw * 2.0 + up * 17.0, S + fw * 17.0 + up * 10.0, S + fw * 19.0 - up * 8.0, S - fw * 17.0 - up * 10.0]), CHAPA)
		line(S - fw * 17.0 + up * 9.0, S + fw * 17.0 + up * 10.0, FILO, 2.5)

	func _arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
		cap(S, E, 11.5, 9.5, _c(ARMOR, back))
		cap(E, Hd, 10.0, 8.5, _c(CHAPA, back))
		draw_hand(Hd, (Hd - E).normalized(), 9.0, _c(Color("#1d2027"), back))
		if not back and not outline_pass:
			var d: Vector2 = (Hd - E).normalized()
			line(E.lerp(Hd, 0.2) + d.orthogonal() * 8.0, E.lerp(Hd, 0.8) + d.orthogonal() * 7.0, FILO, 2.0)

	func _leg(P: Vector2, K: Vector2, F: Vector2, back: bool) -> void:
		cap(P, K, 13.0, 11.0, _c(ARMOR, back))
		cap(K, F, 11.0, 9.0, _c(CHAPA.darkened(0.25), back))
		circ(K, 8.5, _c(CHAPA, back))
		poly(PackedVector2Array([F + Vector2(-10, -12), F + Vector2(7, -12), F + Vector2(18, -4), F + Vector2(19, 0), F + Vector2(-11, 0)]), _c(ARMOR, back))

	func _helmet() -> void:
		var H: Vector2 = J["head"]
		var hu: Vector2 = J["head_up"]
		var hf := Vector2(-hu.y, hu.x)
		var r: float = head_r * 1.12
		var q := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
		if mando:
			# penacho de cepillo, de la frente a la nuca
			poly(PackedVector2Array([q.call(0.55, 1.0), q.call(0.1, 1.75), q.call(-0.7, 1.6), q.call(-1.35, 0.8), q.call(-1.45, -0.1), q.call(-0.95, 0.3), q.call(-0.5, 0.95)]), TELA)
		poly(PackedVector2Array([q.call(-0.9, -0.75), q.call(-1.0, 0.4), q.call(-0.55, 0.98), q.call(0.2, 1.12), q.call(0.88, 0.8),
			q.call(1.1, 0.2), q.call(1.02, -0.5), q.call(0.62, -1.05), q.call(-0.2, -0.95)]), CHAPA)
		if outline_pass:
			return
		# visor en T: una ranura para los ojos y otra para respirar
		poly(PackedVector2Array([q.call(0.18, 0.36), q.call(1.08, 0.3), q.call(1.08, -0.02), q.call(0.92, -0.04), q.call(0.8, -0.95), q.call(0.58, -0.98), q.call(0.62, -0.02), q.call(0.2, 0.06)]), Color("#0a0b0f"))
		line(q.call(0.45, 0.18), q.call(1.02, 0.15), OJO if not surrender else OJO.darkened(0.6), 3.0)
		line(q.call(-0.5, 0.95), q.call(0.8, 0.82), FILO, 2.0)

	## Lanza de energía en lugar de fusil.
	func _rifle() -> void:
		var Hd: Vector2 = J["r_hand"]
		var d: Vector2 = (Hd - (J["r_elbow"] as Vector2)).normalized()
		var eje: Vector2 = d.rotated(-0.12)
		cap(Hd - eje * 52.0, Hd + eje * 74.0, 3.6, 3.6, Color("#23272f"))
		if outline_pass:
			return
		var p: Vector2 = Hd + eje * 74.0
		var n: Vector2 = eje.orthogonal()
		poly(PackedVector2Array([p - n * 7.0, p + eje * 30.0, p + n * 7.0, p + eje * 6.0]), FILO)
		line(p + eje * 2.0, p + eje * 26.0, OJO, 2.5)

	func _shield() -> void:
		if outline_pass:
			return
		var c: Vector2 = (J["l_hand"] as Vector2).lerp(J["r_hand"], 0.5) + (J["fwd"] as Vector2) * 18.0
		var up: Vector2 = J["up"]
		var fw: Vector2 = J["fwd"]
		var k: float = guard * (1.0 if guard_broken <= 0.0 else 0.3 + 0.7 * float(int(_t * 30.0) % 2))
		var pts := PackedVector2Array([c + up * 84.0 - fw * 6.0, c + up * 62.0 + fw * 12.0, c - up * 62.0 + fw * 12.0, c - up * 84.0 - fw * 6.0])
		draw_colored_polygon(pts, Color(0.95, 0.35, 0.32, 0.24 * k))
		draw_polyline(pts, Color(1.0, 0.72, 0.68, 0.85 * k), 3.0, true)
		draw_line(c + up * 30.0 + fw * 9.0, c - up * 30.0 + fw * 9.0, Color(1.0, 0.8, 0.76, 0.5 * k), 2.0, true)
