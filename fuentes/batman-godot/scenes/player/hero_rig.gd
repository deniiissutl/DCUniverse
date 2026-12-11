class_name HeroRig
extends RigBase
## Batman — capucha blindada con orejas puntiagudas, lentes blancas, manto de cuello alto y gabardina-capa con física de tela (verlet).
## Traje definitivo (el de la vitrina): placas facetadas de grafito sobre Kevlar negro carbón,
## emblema con hilo dorado, cinturón dorado, guanteletes con 3 cuchillas y rodilleras hexagonales
## (piezas PNG de herramientas/traje_rig.py). El desgaste aumenta con el daño.

const SUIT := Color("#12151B")
const SUIT_DARK := Color("#0b0d11")
const PLATE := Color("#242A34")
const PLATE_HI := Color("#4A5566")
const RIM := Color("#8FB3C4")
const GOLD := Color("#C9A24B")
const BOOT := Color("#0a0d13")
const CAPE_TOP := Color("#10141B")
const CAPE_BOT := Color("#05070a")
const SKIN := Color("#5e4a40")

const CAPE_N := 11
const CAPE_SEG := 12.5
## Paso de tiempo máximo de la física de la capa y subpasos por fotograma.
const CAPE_MAX_DT := 1.0 / 30.0
const CAPE_MAX_SUBSTEPS := 4
const CAPE_ITERATIONS := 6
## Desplazamiento máximo por subpaso de cada punto de la tela (px).
const CAPE_MAX_SPEED := 16.0

## Distancia máxima entre dos puntos consecutivos de la capa.
var max_segment_length: float = CAPE_SEG * 1.02

var cape: PackedVector2Array = PackedVector2Array()
var cape_prev: PackedVector2Array = PackedVector2Array()
var glide: float = 0.0
## 0..1: postura de sigilo; la capa se pega a la espalda y envuelve los hombros.
var crouch: float = 0.0
var cape_wind: float = 0.0
var visor_glow: float = 1.0
## Fase de montaje del traje NS-9 (Cap 3B): 0 = arnés sin pintar sobre maniquí,
## 1 = + capucha con orejas, 2 = + capa, 3 = traje terminado (pintado, con el
## emblema de hilo dorado en el pecho y el cinturón dorado).
var build: int = 3
## Capucha retirada (Capítulo 8 y Modo Libre): se ve la cara de Bruce Wayne y la
## capucha cuelga plegada sobre el manto, a la espalda.
var unmasked: bool = false
var _last_anchor: Vector2 = Vector2.ZERO
var _time: float = 0.0


func _init() -> void:
	super()
	torso_len = 62.0
	neck_len = 9.0
	head_r = 15.0
	upper_arm = 36.0
	fore_arm = 34.0
	thigh = 49.0
	shin = 48.0


func reset_cape() -> void:
	cape = PackedVector2Array()
	cape_prev = PackedVector2Array()


func _update_extra(delta: float) -> void:
	_time += delta
	if not J.has("chest"):
		return
	var anchor: Vector2 = to_global(body_xf * ((J["chest"] as Vector2) + Vector2(-10.0, 5.0)))
	if cape.is_empty() or anchor.distance_to(_last_anchor) > 260.0:
		cape = PackedVector2Array()
		cape_prev = PackedVector2Array()
		for i in CAPE_N:
			var p: Vector2 = anchor + Vector2(-facing * 2.0 * i, i * CAPE_SEG)
			cape.append(p)
			cape_prev.append(p)
		_last_anchor = anchor
	# Con FPS bajos (10–20) un fotograma mueve el anclaje 30–60 px de golpe: se
	# reparte en subpasos con el anclaje interpolado y cada subpaso usa un paso
	# de tiempo acotado, para que la tela no reciba un tirón ni se estire.
	var steps: int = clampi(ceili(delta / CAPE_MAX_DT), 1, CAPE_MAX_SUBSTEPS)
	var sim_delta: float = minf(delta / steps, CAPE_MAX_DT)
	var from: Vector2 = _last_anchor
	for s in steps:
		_simulate_cape(from.lerp(anchor, float(s + 1) / steps), sim_delta)
	_last_anchor = anchor


## Un paso de Verlet de la capa con el anclaje fijo en los hombros.
func _simulate_cape(anchor: Vector2, sim_delta: float) -> void:
	var grav := Vector2(0.0, 1400.0)
	var gust: float = (sin(_time * 1.3) * 70.0 + sin(_time * 3.7) * 30.0 - 60.0) * (1.0 - crouch * 0.75) + cape_wind
	if glide > 0.01:
		grav = grav.lerp(Vector2(-facing * 2400.0, -250.0), glide)
	for i in range(1, CAPE_N):
		var p: Vector2 = cape[i]
		# velocidad implícita acotada: un cambio brusco de dirección no la lanza
		var v: Vector2 = ((p - cape_prev[i]) * 0.96).limit_length(CAPE_MAX_SPEED)
		cape_prev[i] = p
		var w: float = float(i) / CAPE_N
		cape[i] = p + v + (grav + Vector2(gust * w, 0.0)) * sim_delta * sim_delta
	cape[0] = anchor
	cape_prev[0] = anchor
	for _it in CAPE_ITERATIONS:
		for i in range(1, CAPE_N):
			var a: Vector2 = cape[i - 1]
			var b: Vector2 = cape[i]
			var d: Vector2 = b - a
			var ln: float = d.length()
			if ln > 0.001:
				var diff: float = (ln - CAPE_SEG) / ln
				if i == 1:
					cape[i] = b - d * diff
				else:
					cape[i - 1] = a + d * diff * 0.5
					cape[i] = b - d * diff * 0.5
		# la tela no atraviesa el torso hacia delante
		for i in range(1, CAPE_N):
			var rel: float = (cape[i].x - anchor.x) * facing
			var lim: float = 3.0 + i * 1.2
			if rel > lim:
				var q: Vector2 = cape[i]
				q.x = anchor.x + facing * lim
				cape[i] = q
		if crouch > 0.01:
			_drape_constraint(anchor)
	_enforce_cape_length(anchor)


## Restricción estricta final (sigue-al-líder desde el hombro): ningún tramo
## supera «max_segment_length», así que la capa nunca pasa de su longitud
## anatómica, por mucho que caigan los FPS o Batman cambie de sentido.
func _enforce_cape_length(anchor: Vector2) -> void:
	cape[0] = anchor
	for i in range(1, CAPE_N):
		var d: Vector2 = cape[i] - cape[i - 1]
		var ln: float = d.length()
		if ln > max_segment_length:
			cape[i] = cape[i - 1] + d * (max_segment_length / ln)


## Longitud total actual de la capa (para las pruebas).
func cape_length() -> float:
	var total: float = 0.0
	for i in range(1, cape.size()):
		total += cape[i].distance_to(cape[i - 1])
	return total


## Agazapado: la capa cae pegada a la espalda (por detrás del eje del torso,
## prolongado hasta el suelo) y se arremolina sobre el suelo en vez de
## atravesarlo.
func _drape_constraint(anchor: Vector2) -> void:
	var pel: Vector2 = joint_global("pelvis")
	var che: Vector2 = joint_global("chest")
	var axis: Vector2 = che - pel
	if axis.length_squared() < 1.0:
		return
	axis = axis.normalized()
	var back := Vector2(axis.y, -axis.x)
	if back.x * facing > 0.0:
		back = -back
	var margin: float = 18.0 * crouch
	var floor_y: float = global_position.y - 3.0
	for i in range(1, CAPE_N):
		var q: Vector2 = cape[i]
		if (q - pel).dot(axis) < (che - pel).length():
			var dist: float = (q - pel).dot(back)
			if dist < margin:
				q += back * (margin - dist)
		# la tela se dibuja con grosor: su eje queda por encima del suelo
		var lim_y: float = floor_y - lerpf(12.0, 30.0, float(i) / (CAPE_N - 1)) * 0.85
		if q.y > lim_y:
			q.y = lerpf(q.y, lim_y, crouch)
		cape[i] = q
	cape[0] = anchor


func _draw_back_layer() -> void:
	if cape.size() < 2 or build < 2:
		return
	var pts := PackedVector2Array()
	for p in cape:
		pts.append(to_local(p))
	var spread: float = 1.0 + glide * 0.7
	_draw_wings(pts)
	var lefts := PackedVector2Array()
	var rights := PackedVector2Array()
	for i in pts.size():
		var t: float = float(i) / (pts.size() - 1)
		var dir: Vector2
		if i < pts.size() - 1:
			dir = (pts[i + 1] - pts[i])
		else:
			dir = (pts[i] - pts[i - 1])
		if dir.length_squared() < 0.001:
			dir = Vector2(0, 1)
		var n: Vector2 = dir.normalized().orthogonal()
		var w: float = lerpf(12.0 + crouch * 8.0, 30.0 + crouch * 4.0, t) * spread
		lefts.append(pts[i] + n * w)
		rights.append(pts[i] - n * w)
	var cape_tex: Texture2D = RigBase.sprite("res://assets/sprites/batman/cape.png")
	for i in pts.size() - 1:
		var t: float = float(i) / (pts.size() - 1)
		var t2: float = float(i + 1) / (pts.size() - 1)
		var quad := PackedVector2Array([lefts[i], lefts[i + 1], rights[i + 1], rights[i]])
		if cape_tex != null:
			# tela con pliegues: la textura sigue a la física de la capa
			var ca: Color = shade(Color(1, 1, 1).lerp(Color(0.55, 0.55, 0.6), t))
			var cb: Color = shade(Color(1, 1, 1).lerp(Color(0.55, 0.55, 0.6), t2))
			draw_primitive(quad, PackedColorArray([ca, cb, cb, ca]), PackedVector2Array([Vector2(1, t), Vector2(1, t2), Vector2(0, t2), Vector2(0, t)]), cape_tex)
		else:
			var c1: Color = shade(CAPE_TOP.lerp(CAPE_BOT, t))
			draw_primitive(quad, PackedColorArray([c1, c1, c1, c1]), PackedVector2Array())
	# dobladillo desgarrado
	var last: int = pts.size() - 1
	var tear: float = 1.0 - float(GameState.health) / float(GameState.max_health)
	for k in 4:
		var f: float = (float(k) + 0.5) / 4.0
		var base_a: Vector2 = lefts[last].lerp(rights[last], f - 0.12)
		var base_b: Vector2 = lefts[last].lerp(rights[last], f + 0.12)
		var tip: Vector2 = lefts[last].lerp(rights[last], f) + (pts[last] - pts[last - 1]).normalized() * (10.0 + 6.0 * (k % 2) + tear * 8.0)
		var cb: Color = shade(CAPE_BOT)
		draw_primitive(PackedVector2Array([base_a, base_b, tip]), PackedColorArray([cb, cb, cb]), PackedVector2Array())
	# luz de contorno de la ciudad
	draw_polyline(lefts, Color(RIM.r, RIM.g, RIM.b, 0.34), 2.0, true)


## Planeo: cada mano sujeta un extremo de la capa y la abre en ala de
## murciélago (borde de salida festoneado hasta la punta de la tela). Se pinta
## en abanico desde el anclaje para no depender de la triangulación.
func _draw_wings(pts: PackedVector2Array) -> void:
	if glide < 0.05 or build < 2 or pts.size() < 3 or not J.has("l_hand"):
		return
	var root: Vector2 = pts[0]
	var tip: Vector2 = pts[pts.size() - 1]
	var sh: Vector2 = body_xf * (J["shoulder"] as Vector2)
	for side in [["l_hand", 0.55], ["r_hand", 1.0]]:
		var hand: Vector2 = body_xf * (J[String(side[0])] as Vector2)
		var lit: float = float(side[1])
		var claw: Vector2 = hand + (hand - sh).normalized() * 16.0
		var edge := PackedVector2Array([sh, hand, claw])
		var n: int = 6
		for j in range(1, n + 1):
			var p: Vector2 = claw.lerp(tip, float(j) / n)
			if j % 2 == 1 and j < n:
				p = p.lerp(root, 0.16)
			edge.append(p)
		var top: Color = shade(CAPE_TOP.lerp(PLATE, 0.25 * lit))
		var bot: Color = shade(CAPE_BOT)
		top.a = glide
		bot.a = glide
		var dark := Color(1.0 - 0.35 * (1.0 - lit), 1.0 - 0.35 * (1.0 - lit), 1.0 - 0.35 * (1.0 - lit), 1.0)
		for k in edge.size() - 1:
			var ca: Color = top.lerp(bot, float(k) / edge.size()) * dark
			var cb: Color = top.lerp(bot, float(k + 1) / edge.size()) * dark
			ca.a = glide
			cb.a = glide
			draw_primitive(PackedVector2Array([root, edge[k], edge[k + 1]]), PackedColorArray([top * dark, ca, cb]), PackedVector2Array())
		# varillas del ala y luz de contorno en el borde de ataque
		for j in [1, 3, 5]:
			draw_line(root.lerp(sh, 0.4), claw.lerp(tip, float(j + 1) / n), Color(0, 0, 0, 0.25 * glide), 1.5, true)
		draw_polyline(PackedVector2Array([sh, hand, claw]), Color(RIM.r, RIM.g, RIM.b, 0.3 * glide * lit), 2.0, true)


## Agazapado: la capa envuelve los hombros y la espalda (encima de la
## hombrera, debajo del brazo delantero) para fundirse con las sombras.
func _draw_drape(P: Vector2, C: Vector2, u: Vector2, f: Vector2, S: Vector2) -> void:
	if crouch < 0.05 or build < 2:
		return
	var a: float = clampf(crouch * 1.4, 0.0, 1.0)
	var col: Color = CAPE_TOP.lerp(CAPE_BOT, 0.35)
	col.a = a
	var drape := PackedVector2Array([
		C + u * 8.0 - f * 6.0,
		S + u * 6.0 + f * 10.0,
		S - u * 16.0 + f * 14.0,
		S - u * 30.0 + f * 2.0,
		P + u * 14.0 - f * 20.0,
		C - u * 4.0 - f * 26.0,
	])
	poly(drape, col)
	if not outline_pass:
		var rim := Color(RIM.r, RIM.g, RIM.b, 0.28 * a)
		draw_polyline(PackedVector2Array([drape[0], drape[1], drape[2]]), rim, 1.5, true)
		var fold := Color(0, 0, 0, 0.35 * a)
		draw_line(S + u * 2.0 + f * 4.0, S - u * 24.0 + f * 4.0, fold, 2.0, true)
		draw_line(C - u * 2.0 - f * 14.0, P + u * 18.0 - f * 12.0, fold, 2.0, true)


## Orientación de la bota: plana en el suelo; en el planeo, la punta sigue a
## la espinilla (pie en punta, suela hacia arriba).
func _boot_down(k: Vector2, ft: Vector2) -> Vector2:
	if glide < 0.01:
		return Vector2.DOWN
	var d: Vector2 = (ft - k).normalized().rotated(PI * 0.5)
	var v: Vector2 = Vector2.DOWN.lerp(d, glide)
	return v.normalized() if v.length_squared() > 0.0001 else d


## Traje con piezas PNG (Capítulo 3 en adelante). Si faltan, se usa el vectorial.
static func textured() -> bool:
	return RigBase.sprite("res://assets/sprites/batman/torso.png") != null


func _draw_body() -> void:
	if not outline_pass and textured():
		_draw_body_tex()
		return
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var u: Vector2 = J["up"]
	var f: Vector2 = J["fwd"]
	var hu: Vector2 = J["head_up"]
	var hf: Vector2 = Vector2(-hu.y, hu.x)
	var S: Vector2 = J["shoulder"]

	# brazo trasero
	_arm(S + f * -3.0, J["l_elbow"], J["l_hand"], true)
	# pierna trasera
	_leg(P, J["l_knee"], J["l_foot"], true)

	# torso blindado
	var torso := PackedVector2Array([
		P - f * 15.0,
		P + f * 15.0,
		P + u * 26.0 + f * 17.0,
		C - u * 2.0 + f * 24.0,
		C + u * 7.0 + f * 14.0,
		C + u * 7.0 - f * 17.0,
		C - u * 6.0 - f * 22.0,
		P + u * 26.0 - f * 17.0,
	])
	poly(torso, SUIT)
	if not outline_pass:
		var plate := PackedVector2Array([
			C - u * 22.0 + f * 19.0,
			C - u * 1.0 + f * 22.0,
			C + u * 5.0 + f * 12.0,
			C + u * 4.0 - f * 12.0,
			C - u * 4.0 - f * 18.0,
			C - u * 24.0 - f * 12.0,
		])
		poly(plate, PLATE)
		# emblema del murciélago
		var ec: Vector2 = C - u * 13.0 + f * 6.0
		var bat := Batarang.shape(0.75)
		var emb := PackedVector2Array()
		for bp in bat:
			emb.append(ec + f * bp.x + u * -bp.y)
		draw_colored_polygon(emb, shade(Color("#06080c")))
		line(C - u * 22.0 + f * 19.0, C - u * 1.0 + f * 22.0, PLATE_HI, 2.0)
		line(C + u * 3.0 - f * 2.0, C - u * 20.0 + f * 1.0, Color(RIM.r, RIM.g, RIM.b, 0.35), 1.5)
		for k in 3:
			var y: float = 4.0 + k * 7.0
			line(P + u * y - f * 11.0, P + u * y + f * 13.0, SUIT_DARK, 2.0)
		# desgaste del traje
		var dmg: float = 1.0 - float(GameState.health) / float(GameState.max_health)
		if dmg > 0.35:
			line(C - u * 10.0 + f * 4.0, C - u * 18.0 + f * 15.0, Color(0.6, 0.65, 0.72, 0.55), 1.5)
		if dmg > 0.6:
			line(C - u * 4.0 - f * 8.0, C - u * 14.0 + f * 2.0, Color(0.6, 0.65, 0.72, 0.55), 1.5)
			line(P + u * 18.0 + f * 6.0, P + u * 24.0 + f * 14.0, Color(0.5, 0.1, 0.1, 0.6), 2.0)
	# cinturón táctico
	cap(P + u * 3.0 - f * 15.0, P + u * 3.0 + f * 15.0, 5.5, 5.5, GOLD.darkened(0.5))
	if not outline_pass:
		for k in 3:
			var bp: Vector2 = P + u * 3.0 + f * (-11.0 + k * 7.0)
			draw_rect(Rect2(bp - Vector2(3, 4), Vector2(6, 8)), shade(GOLD.darkened(0.3)))
		draw_circle(P + u * 3.0 + f * 13.0, 3.5, shade(GOLD))

	# pierna delantera
	_leg(P, J["r_knee"], J["r_foot"], false)

	# manto de cuello alto
	var mantle := PackedVector2Array([
		H - hf * 12.0 - hu * 6.0,
		H + hf * 5.0 - hu * 13.0,
		C + u * 4.0 + f * 16.0,
		C - u * 4.0 + f * 10.0,
		C - u * 6.0 - f * 20.0,
	])
	poly(mantle, CAPE_TOP)

	# cabeza: capucha blindada con orejas puntiagudas
	var cowl := Color("#0e131c")
	var r: float = head_r + 1.0
	if unmasked:
		_draw_bare_head(H, hu, hf, cowl)
		_shoulder_pad(S, u, f)
		_draw_drape(P, C, u, f, S)
		_arm(S, J["r_elbow"], J["r_hand"], false)
		return
	var F := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	# mandíbula descubierta (cabeza de perfil completa debajo de la capucha)
	poly(head_shape(H, hu, hf, r, 1.16), SKIN)
	var ear_f := PackedVector2Array([H + hu * 10.0 + hf * 2.0, H + hu * 13.0 + hf * 9.0, H + hu * 29.0 + hf * 6.5])
	var ear_b := PackedVector2Array([H + hu * 10.0 - hf * 9.0, H + hu * 13.0 - hf * 2.0, H + hu * 28.0 - hf * 5.0])
	poly(ear_b, cowl)
	# capucha blindada: cráneo, frente y nariz cubiertos; boca y barbilla al aire
	var mask := PackedVector2Array([F.call(-1.02, -0.7), F.call(-1.04, 0.5), F.call(-0.64, 0.96), F.call(-0.1, 1.1), F.call(0.46, 1.02),
		F.call(0.84, 0.74), F.call(0.98, 0.42), F.call(1.02, 0.2), F.call(1.1, 0.08), F.call(1.26, -0.15), F.call(1.12, -0.24),
		F.call(0.7, -0.22), F.call(0.34, -0.3), F.call(0.14, -0.62), F.call(-0.18, -0.92), F.call(-0.7, -0.96)])
	poly(mask, cowl)
	poly(ear_f, cowl)
	# nuca de la capucha fundiéndose con la capa
	poly(PackedVector2Array([H - hf * 14.0 + hu * 4.0, H - hf * 6.0 - hu * 14.0, H - hf * 18.0 - hu * 12.0]), cowl)
	if not outline_pass:
		# sombra bajo el borde de la máscara y boca
		draw_polyline(PackedVector2Array([F.call(1.12, -0.24), F.call(0.7, -0.22), F.call(0.34, -0.3), F.call(0.14, -0.62)]), Color(0, 0, 0, 0.45), 2.0, true)
		draw_line(F.call(0.86, -0.47), F.call(1.0, -0.46), shade(Color("#2a211d")), 1.5, true)
		# lentes blancas de la máscara
		var g: float = visor_glow * (0.88 + 0.12 * sin(_time * 3.0))
		var eye := PackedVector2Array([F.call(0.42, 0.3), F.call(0.9, 0.24), F.call(0.86, 0.13), F.call(0.46, 0.17)])
		draw_colored_polygon(eye, Color(0.92, 0.95, 1.0, g))
		draw_line(F.call(0.42, 0.24), F.call(0.9, 0.19), Color(0.75, 0.85, 1.0, 0.25 * g), 6.0, true)
		# brillo de la placa frontal de la capucha
		draw_polyline(PackedVector2Array([F.call(-0.6, 0.94), F.call(-0.1, 1.08), F.call(0.46, 1.0), F.call(0.84, 0.72)]), Color(RIM.r, RIM.g, RIM.b, 0.3), 1.5, true)
		# luz de contorno en orejas y capucha
		draw_line(ear_f[1], ear_f[2], Color(RIM.r, RIM.g, RIM.b, 0.45), 1.5, true)

	# hombrera delantera
	_shoulder_pad(S, u, f)
	_draw_drape(P, C, u, f, S)

	# brazo delantero
	_arm(S, J["r_elbow"], J["r_hand"], false)


## Cabeza de Bruce Wayne sin capucha: rostro de perfil, pelo oscuro peinado
## hacia atrás y la capucha plegada que cuelga tras la nuca.
func _draw_bare_head(H: Vector2, hu: Vector2, hf: Vector2, cowl: Color) -> void:
	var r: float = head_r + 0.5
	# capucha retirada: bulto plegado con las orejas caídas detrás del cuello
	poly(PackedVector2Array([H - hf * 6.0 - hu * 10.0, H - hf * 22.0 - hu * 6.0, H - hf * 26.0 - hu * 22.0,
		H - hf * 14.0 - hu * 30.0, H - hf * 2.0 - hu * 22.0]), cowl)
	poly(PackedVector2Array([H - hf * 22.0 - hu * 8.0, H - hf * 33.0 - hu * 4.0, H - hf * 26.0 - hu * 14.0]), cowl)
	var skin := Color("#c09478")
	soft_face = false
	draw_profile_head(H, hu, hf, r, skin, Color("#1e1612").darkened(0.2), 1.12, false)
	if outline_pass:
		return
	draw_hair(H, hu, hf, r, "slick", Color("#1e1612"))
	# luz fría de la cueva sobre el pómulo
	draw_line(H + hf * 0.5 * r + hu * 0.1 * r, H + hf * 0.86 * r - hu * 0.5 * r, Color(RIM.r, RIM.g, RIM.b, 0.25), 1.5, true)


func _draw_body_tex() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var u: Vector2 = J["up"]
	var f: Vector2 = J["fwd"]
	var hu: Vector2 = J["head_up"]
	var hf: Vector2 = Vector2(-hu.y, hu.x)
	var S: Vector2 = J["shoulder"]
	var B: String = "batman" if build >= 3 else "batman_raw"
	# brazo y pierna traseros, en sombra
	tex_limb(B, "upper_arm", S - f * 3.0, J["l_elbow"], 0.42)
	tex_limb(B, "forearm", J["l_elbow"], J["l_hand"], 0.42)
	tex_limb(B, "thigh", P, J["l_knee"], 0.4)
	tex_limb(B, "shin", J["l_knee"], J["l_foot"], 0.4)
	tex_part(B, "boot", J["l_foot"], _boot_down(J["l_knee"], J["l_foot"]), Rect2(-14, -24, 40, 28), 0.4)
	# torso blindado (pelvis en el origen del PNG, pecho hacia arriba)
	var sy: float = torso_len / 62.0
	tex_part(B, "torso", P, -u, Rect2(-30, -84 * sy, 64, 96 * sy))
	_suit_wear(P, C, u, f)
	# pierna delantera
	tex_limb(B, "thigh", P, J["r_knee"])
	tex_limb(B, "shin", J["r_knee"], J["r_foot"])
	tex_part(B, "boot", J["r_foot"], _boot_down(J["r_knee"], J["r_foot"]), Rect2(-14, -24, 40, 28))
	# manto de cuello alto que une la capa con la capucha
	var mantle := PackedVector2Array([
		H - hf * 12.0 - hu * 6.0,
		H + hf * 5.0 - hu * 13.0,
		C + u * 4.0 + f * 16.0,
		C - u * 4.0 + f * 10.0,
		C - u * 6.0 - f * 20.0,
	])
	if build >= 2:
		poly(mantle, CAPE_TOP)
	# capucha con orejas y lentes (PNG de radio 16 centrado en la cabeza);
	# sin capucha todavía, cabeza lisa de maniquí
	var k: float = (head_r + 1.0) / 16.0
	if unmasked:
		_draw_bare_head(H, hu, hf, CAPE_TOP)
	else:
		tex_part("batman" if build >= 1 else "droid", "head", H, -hu, Rect2(-24 * k, -42 * k, 52 * k, 70 * k), 0.0 if build >= 1 else 0.6)
	# lentes: brillo vivo encima del PNG (visión detective)
	var r: float = head_r + 1.0
	var g: float = visor_glow * (0.88 + 0.12 * sin(_time * 3.0))
	if g > 1.05 and build >= 1 and not unmasked:
		draw_line(H + hf * 0.42 * r + hu * 0.22 * r, H + hf * 0.9 * r + hu * 0.18 * r, Color(0.6, 0.85, 1.0, 0.45 * (g - 1.0) * 2.0), 7.0, true)
	# hombrera delantera
	_shoulder_pad(S, u, f)
	_draw_drape(P, C, u, f, S)
	# brazo delantero
	tex_limb(B, "upper_arm", S, J["r_elbow"])
	tex_limb(B, "forearm", J["r_elbow"], J["r_hand"])


## Hombrera segmentada y facetada (dos láminas de grafito) sobre el hombro
## delantero; el PNG del brazo monta su propia lámina encima.
func _shoulder_pad(S: Vector2, u: Vector2, f: Vector2) -> void:
	var outer := PackedVector2Array([S + u * 9.0 - f * 13.0, S + u * 14.0 + f * 1.0, S + u * 9.0 + f * 14.0,
		S - u * 4.0 + f * 15.0, S - u * 7.0 - f * 12.0])
	var lower := PackedVector2Array([S - u * 2.0 - f * 13.0, S - u * 1.0 + f * 15.0, S - u * 9.0 + f * 13.0, S - u * 10.0 - f * 11.0])
	poly(lower, PLATE.darkened(0.2))
	poly(outer, PLATE)
	if outline_pass:
		return
	var ink := Color(0.0, 0.0, 0.0, 0.7)
	var closed: PackedVector2Array = outer.duplicate()
	closed.append(outer[0])
	draw_polyline(closed, ink, 1.0, true)
	# filo de luz en la arista superior y contraluz acero detrás
	draw_polyline(PackedVector2Array([outer[0], outer[1], outer[2]]), shade(Color(PLATE_HI.r, PLATE_HI.g, PLATE_HI.b, 0.9)), 1.5, true)
	draw_line(outer[4], outer[0], Color(RIM.r, RIM.g, RIM.b, 0.35), 1.2, true)


## Arañazos y cortes en el blindaje según el daño recibido.
func _suit_wear(P: Vector2, C: Vector2, u: Vector2, f: Vector2) -> void:
	var dmg: float = 1.0 - float(GameState.health) / float(GameState.max_health)
	if dmg > 0.35:
		line(C - u * 10.0 + f * 4.0, C - u * 18.0 + f * 15.0, Color(0.7, 0.75, 0.82, 0.6), 1.5)
	if dmg > 0.6:
		line(C - u * 4.0 - f * 8.0, C - u * 14.0 + f * 2.0, Color(0.7, 0.75, 0.82, 0.6), 1.5)
		line(P + u * 18.0 + f * 6.0, P + u * 24.0 + f * 14.0, Color(0.5, 0.1, 0.1, 0.7), 2.0)


func _arm(s: Vector2, e: Vector2, h: Vector2, back: bool) -> void:
	var k: float = 0.62 if back else 1.0
	var suit: Color = SUIT.darkened(1.0 - k) if back else SUIT
	var plate: Color = PLATE.darkened(0.4) if back else PLATE
	cap(s, e, 10.0, 8.5, suit)
	cap(e, h, 9.0, 10.5, plate)
	circ(h, 9.0, plate)
	if not outline_pass and not back:
		var d: Vector2 = (h - e).normalized()
		var n: Vector2 = d.orthogonal()
		line(e + d * 14.0 + n * 9.0, e + d * 14.0 - n * 9.0, PLATE_HI, 1.5)
		line(e + d * 22.0 + n * 10.0, e + d * 22.0 - n * 10.0, PLATE_HI, 1.5)


func _leg(p: Vector2, k: Vector2, ft: Vector2, back: bool) -> void:
	var suit: Color = SUIT.darkened(0.38) if back else SUIT
	var plate: Color = PLATE.darkened(0.4) if back else PLATE
	cap(p, k, 13.0, 10.0, suit)
	cap(k, ft + (k - ft).normalized() * 6.0, 10.5, 9.0, plate)
	circ(k, 8.5, plate)
	var br: float = _boot_down(k, ft).angle() - PI * 0.5
	var boot := PackedVector2Array([
		ft + Vector2(-9.0, -18.0).rotated(br),
		ft + Vector2(10.0, -15.0).rotated(br),
		ft + Vector2(21.0, -2.0).rotated(br),
		ft + Vector2(-10.0, 1.0).rotated(br),
	])
	poly(boot, BOOT.darkened(0.3) if back else BOOT)
	if not outline_pass and not back:
		line(k + Vector2(-6, -2), k + Vector2(7, -3), PLATE_HI, 1.5)
