class_name Prop
extends Actor
## Elementos del escenario del simulador:
##   barrier   barrera energética (solo cede a golpes pesados que demuelen)
##   generator generador del campo inhibidor (se apaga a distancia)
##   ring      anillo del circuito de vuelo
##   mine      mina de entrenamiento (obstáculo del circuito; se puede derribar)
##   crystal   cristal de memoria del Cuerpo (exploración)
## Capítulo 1 (la Tierra):
##   poi       punto de interés que Hal investiga (meta "look": metal, trail, glow)
##   rock      peñasco del cañón en el descenso de emergencia (radius; meta
##             "ground": true = sube desde el suelo, false = cuelga del techo)
##   wreck     la nave estrellada de Abin Sur
##   boulder   roca que corta el paso; solo cede a golpes pesados
##   debris    restos ardiendo de la nave (decorado)

var kind: String = "barrier"
var hp: float = 50.0
var dead: bool = false
var t: float = 0.0
var flash: float = 0.0
var taken: bool = false
var missed: bool = false
var hinted: bool = false
var radius: float = 90.0
var _seed: int = 0


func _ready() -> void:
	draw_shadow = kind in ["generator", "crystal", "mine", "poi", "boulder", "debris"]
	shadow_r = {"boulder": 120.0, "debris": 50.0}.get(kind, 40.0)
	if kind == "ring" or kind == "mine":
		draw_shadow = false
	_seed = randi()
	sync_pos()


func is_target() -> bool:
	return not dead and kind in ["barrier", "generator", "mine", "boulder"]


func box() -> Array:
	match kind:
		"barrier":
			return [wx - 34.0, wx + 34.0, wz, 160.0, 0.0, 900.0]
		"generator":
			return [wx - 45.0, wx + 45.0, wz, 60.0, alt + 120.0, alt + 330.0]
		"mine":
			return [wx - 40.0, wx + 40.0, wz, 60.0, alt - 40.0, alt + 40.0]
		"crystal":
			return [wx - 30.0, wx + 30.0, wz, 40.0, alt - 30.0, alt + 50.0]
		"boulder":
			return [wx - 70.0, wx + 70.0, wz, 160.0, 0.0, 420.0]
	return [wx - 20.0, wx + 20.0, wz, 40.0, alt - 120.0, alt + 120.0]


func take_hit(info: Dictionary) -> bool:
	if dead:
		return false
	flash = 1.0
	match kind:
		"barrier":
			var demolish: bool = bool(info.get("breaks_guard", false)) or (bool(info.get("heavy", false)) and int(info.get("c", -1)) == 5)
			if demolish:
				hp -= float(info.get("dmg", 10.0))
				level.burst("guard", wx, wz, 160.0, Color(0.5, 1.0, 0.7), 1.6)
				level.shake(10.0)
				if hp <= 0.0:
					dead = true
					level.on_barrier_broken(self)
			else:
				level.burst("guard", wx, wz, 140.0, Color(0.5, 1.0, 0.7), 0.6)
				Sfx.play("block", -6.0, 0.1, 0.8)
				if not hinted:
					hinted = true
					level.on_barrier_bounce()
		"boulder":
			if bool(info.get("heavy", false)):
				hp -= float(info.get("dmg", 10.0))
				level.burst("boom", wx, wz, 160.0, Color(0.9, 0.7, 0.45), 1.0)
				level.shake(9.0)
				Sfx.play("hammer", -4.0, 0.05, 0.7)
				if hp <= 0.0:
					dead = true
					level.burst("boom", wx, wz, 200.0, Color(0.85, 0.6, 0.4), 1.8)
					Sfx.play("explode", -2.0, 0.0, 0.7)
					if level.has_method("on_boulder_broken"):
						level.on_boulder_broken(self)
			else:
				level.burst("spark", wx - 60.0, wz, 150.0, Color(0.9, 0.8, 0.6), 0.6)
				Sfx.play("block", -8.0, 0.1, 0.6)
				if not hinted:
					hinted = true
					if level.has_method("on_boulder_bounce"):
						level.on_boulder_bounce()
		"generator", "mine":
			hp -= float(info.get("dmg", 10.0))
			level.burst("spark", wx, wz, alt + (200.0 if kind == "generator" else 0.0), Color(1.0, 0.85, 0.3), 1.0)
			if hp <= 0.0:
				dead = true
				level.burst("boom", wx, wz, alt + (220.0 if kind == "generator" else 0.0), Color(1.0, 0.75, 0.3), 1.2)
				Sfx.play("explode", -4.0)
				if kind == "generator":
					level.on_generator_down(self)
				else:
					level.add_score("flight", 60)
	return true


func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta * 4.0)
	if dead and kind not in ["barrier", "boulder"]:
		queue_free()
		return
	if dead and kind in ["barrier", "boulder"]:
		modulate.a = maxf(0.0, modulate.a - delta * 2.0)
		if modulate.a <= 0.0:
			queue_free()
	sync_pos()


func _draw() -> void:
	super()
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	match kind:
		"barrier":
			# muro de energía hexagonal que ocupa toda la profundidad (de lado)
			var top: float = -880.0
			var a: float = 0.55 + 0.15 * sin(t * 3.0)
			var pts := PackedVector2Array([Vector2(-30, -130), Vector2(30, 130), Vector2(30, top + 130), Vector2(-30, top - 130)])
			draw_colored_polygon(pts, Color(0.3, 1.0, 0.55, 0.16 * a + flash * 0.3))
			for i in 18:
				var y: float = -i * 50.0
				draw_line(Vector2(-30, y - 130), Vector2(30, y + 130), Color(0.6, 1.0, 0.75, 0.35 * a), 2.0, true)
			draw_line(Vector2(-30, -130), Vector2(-30, top - 130), Color(0.7, 1.0, 0.8, 0.9), 4.0, true)
			draw_line(Vector2(30, 130), Vector2(30, top + 130), Color(0.7, 1.0, 0.8, 0.9), 4.0, true)
			# pilones de los extremos
			for e in [Vector2(-30, -130), Vector2(30, 130)]:
				draw_rect(Rect2(e + Vector2(-16, -60), Vector2(32, 60)), Color("#0d2a1c"))
				draw_circle(e + Vector2(0, -62), 10.0, Color(0.6, 1.0, 0.75))
		"generator":
			var base := Vector2(0, -alt / maxf(depth_scale(), 0.01))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var p0 := Vector2(0, 0)
			draw_line(p0, p0 + Vector2(0, -alt - 120.0), Color("#1d2421"), 18.0)
			var c := Vector2(0, -alt - 230.0)
			draw_rect(Rect2(c + Vector2(-48, 70), Vector2(96, 40)), Color("#20262a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-40, 70), c + Vector2(40, 70), c + Vector2(24, -70), c + Vector2(-24, -70)]), Color("#2b3238").lerp(Color.WHITE, flash * 0.4))
			var pulse: float = 0.6 + 0.4 * sin(t * 7.0)
			draw_circle(c, 26.0, Color(1.0, 0.85, 0.3, pulse))
			draw_circle(c, 12.0, Color(1, 1, 0.9))
			if g != null:
				draw_texture_rect(g, Rect2(c - Vector2(110, 110), Vector2(220, 220)), false, Color(1.0, 0.85, 0.3, 0.5 * pulse))
			# barra de vida mínima
			var k: float = clampf(hp / 40.0, 0.0, 1.0)
			draw_rect(Rect2(c + Vector2(-40, -100), Vector2(80, 6)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(c + Vector2(-40, -100), Vector2(80 * k, 6)), Color(1.0, 0.85, 0.3))
			base = base
		"ring":
			var col := Color(0.55, 1.0, 0.7) if not taken else Color(1, 1, 1)
			var a2: float = 1.0 if not taken else clampf(1.0 - (t - float(get_meta("tt", t))) * 3.0, 0.0, 1.0)
			if missed:
				col = Color(1.0, 0.4, 0.35)
				a2 = 0.5
			var s2: float = 1.0 + (0.4 * (t - float(get_meta("tt", t))) if taken else 0.0)
			s2 *= float(get_meta("size", 1.0))
			if g != null and Game.perf() < 2:
				draw_texture_rect(g, Rect2(Vector2(-160, -160) * s2, Vector2(320, 320) * s2), false, Color(col, 0.25 * a2))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.4 * s2, 1.0 * s2))
			draw_arc(Vector2.ZERO, 120.0, 0, TAU, 40, Color(col, a2), 18.0, true)
			draw_arc(Vector2.ZERO, 120.0, 0, TAU, 40, Color(1, 1, 1, a2 * 0.8), 6.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mine":
			var r: float = 30.0
			for i in 8:
				var an: float = i * TAU / 8.0 + t
				draw_line(Vector2(cos(an), sin(an)) * r * 0.6, Vector2(cos(an), sin(an)) * r * 1.5, Color("#2a2a2e"), 6.0)
			draw_circle(Vector2.ZERO, r, Color("#18181c").lerp(Color.WHITE, flash * 0.5))
			draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 0.8, 0.2, 0.6 + 0.4 * sin(t * 9.0)))
			draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(1.0, 0.8, 0.2, 0.8), 3.0)
		"crystal":
			if taken:
				return
			var bob: float = sin(t * 2.5) * 8.0
			var c2 := Vector2(0, bob)
			if g != null:
				draw_texture_rect(g, Rect2(c2 - Vector2(90, 90), Vector2(180, 180)), false, Color(0.5, 1.0, 0.7, 0.5))
			var pts2 := PackedVector2Array([c2 + Vector2(0, -36), c2 + Vector2(18, 0), c2 + Vector2(0, 30), c2 + Vector2(-18, 0)])
			draw_colored_polygon(pts2, Color(0.6, 1.0, 0.75, 0.85))
			draw_polyline(pts2 + PackedVector2Array([pts2[0]]), Color(1, 1, 1, 0.9), 2.0, true)
			draw_line(c2 + Vector2(0, -36), c2 + Vector2(0, 30), Color(1, 1, 1, 0.6), 1.5)
		"poi":
			_draw_poi(g)
		"rock":
			_draw_rock()
		"wreck":
			_draw_wreck(g)
		"boulder":
			_draw_boulder()
		"debris":
			_draw_debris(g)


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = _seed
	return r


func _draw_poi(g: Texture2D) -> void:
	var look: String = String(get_meta("look", "metal"))
	match look:
		"metal":
			# fragmento retorcido de metal alienígena con vetas de luz verde
			var pts := PackedVector2Array([Vector2(-46, 0), Vector2(-30, -26), Vector2(4, -40), Vector2(36, -18), Vector2(50, 0)])
			draw_colored_polygon(pts, Color("#2b3034"))
			draw_polyline(PackedVector2Array([Vector2(-30, -26), Vector2(4, -40), Vector2(36, -18)]), Color("#6a7478"), 3.0, true)
			draw_line(Vector2(-20, -8), Vector2(18, -24), Color(0.4, 1.0, 0.6, 0.6 + 0.3 * sin(t * 4.0)), 3.0, true)
		"trail":
			# surco de tierra quemada y cristalizada
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
			for q: Array in [[-86.0, 78.0], [0.0, 112.0], [92.0, 84.0]]:
				RigBase.mancha(self, Vector2(q[0], 0), q[1], Color(0.02, 0.02, 0.025, 0.6))
			RigBase.mancha(self, Vector2(26, 0), 96.0, Color(0.2, 1.0, 0.5, 0.3 + 0.1 * sin(t * 3.0)))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for v in 9:   # esquirlas de arena vitrificada
				var ex: float = -96.0 + v * 26.0
				var eh: float = 7.0 + 5.0 * sin(v * 2.7)
				var ey: float = 9.0 * sin(v * 4.1)
				draw_colored_polygon(PackedVector2Array([Vector2(ex - 6, ey + 3), Vector2(ex - 1, ey - eh), Vector2(ex + 7, ey + 3)]), Color(0.42, 1.0, 0.66, 0.5 + 0.25 * sin(t * 3.0 + v)))
		"glow":
			if g != null:
				draw_texture_rect(g, Rect2(Vector2(-80, -110), Vector2(160, 160)), false, Color(0.4, 1.0, 0.6, 0.5 + 0.2 * sin(t * 5.0)))
	if not taken:
		# marcador: rombo flotante que palpita
		var y: float = -110.0 + sin(t * 3.0) * 8.0
		var a: float = 0.7 + 0.3 * sin(t * 5.0)
		var d := PackedVector2Array([Vector2(0, y - 16), Vector2(12, y), Vector2(0, y + 16), Vector2(-12, y)])
		draw_colored_polygon(d, Color(0.55, 1.0, 0.7, 0.35 * a))
		draw_polyline(d + PackedVector2Array([d[0]]), Color(0.8, 1.0, 0.85, a), 2.5, true)


func _draw_rock() -> void:
	var r := _rng()
	var ground: bool = bool(get_meta("ground", true))
	var s: float = maxf(depth_scale(), 0.01)
	# las del suelo llegan justo al terreno (+ un poco enterradas); las de arriba
	# son salientes del cañón que se ensanchan hacia el borde superior
	var reach: float = (alt + 26.0) / s if ground else 1400.0
	var dir: float = 1.0 if ground else -1.0
	var w: float = radius
	var flare: float = 0.35 if ground else 2.2
	var pts := PackedVector2Array()
	var n: int = 9
	for i in n + 1:
		var k: float = float(i) / n
		pts.append(Vector2(-w * (0.7 + 0.25 * r.randf()) * (1.0 + flare * k * k) + k * 10.0, lerpf(-w * dir, reach * dir, k)))
	for i in range(n, -1, -1):
		var k2: float = float(i) / n
		pts.append(Vector2(w * (0.7 + 0.25 * r.randf()) * (1.0 + flare * k2 * k2) - k2 * 10.0, lerpf(-w * dir, reach * dir, k2)))
	# cuerpo por franjas: claro del lado del sol, en sombra del otro, y más oscuro hacia la base
	var roca := Color("#5a3728")
	for i in n:
		var q := PackedVector2Array([pts[i], pts[pts.size() - 1 - i], pts[pts.size() - 2 - i], pts[i + 1]])
		var u0: float = 1.0 - 0.5 * float(i) / n
		var u1: float = 1.0 - 0.5 * float(i + 1) / n
		var osc := func(u: float, lado: float) -> Color: return Color(roca.r * u * lado, roca.g * u * lado, roca.b * u * lado)
		draw_polygon(q, PackedColorArray([osc.call(u0, 0.5), osc.call(u0, 1.15), osc.call(u1, 1.15), osc.call(u1, 0.5)]))
	# cara iluminada por el ocaso y estratos
	# la luz del ocaso entra por la derecha
	draw_polyline(PackedVector2Array([pts[pts.size() - 1], pts[pts.size() - 2], pts[pts.size() - 3], pts[pts.size() - 4], pts[pts.size() - 5]]), Color(1.0, 0.68, 0.42, 0.7), 4.0, true)
	for i in 5:
		var kk: float = (i + 0.5) / 6.0
		var y: float = lerpf(-w * dir, reach * dir, kk)
		var ww: float = w * 0.7 * (1.0 + flare * kk * kk)
		draw_line(Vector2(-ww, y), Vector2(ww, y + 8.0), Color(0.15, 0.08, 0.06, 0.5), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.9, -w * dir), Vector2(0, -w * 1.35 * dir), Vector2(w * 0.85, -w * 0.9 * dir), Vector2(w * 0.6, -w * 0.4 * dir), Vector2(-w * 0.7, -w * 0.5 * dir)]), Color("#4a3026"))
	if ground:
		# cascotes en la base, apoyados en el suelo
		var by: float = reach - 26.0 / s
		for i in 5:
			var cx: float = lerpf(-w * 1.6, w * 1.6, float(i) / 4.0) + r.randf_range(-10, 10)
			var cr: float = w * r.randf_range(0.22, 0.38)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - cr, by + 4), Vector2(cx - cr * 0.5, by - cr * 0.8), Vector2(cx + cr * 0.6, by - cr * 0.6), Vector2(cx + cr, by + 4)]), Color("#2f1f1a"))


## Nave alienígena clavada en el suelo, con el casco abierto. Llegó volando hacia la derecha, como
## el caza de Hal: el morro quedó enterrado en ese lado y detrás dejó el surco.
func _draw_wreck(g: Texture2D) -> void:
	# cráter: tierra removida, fondo quemado y reborde al que da la luna
	draw_set_transform(Vector2(-40, 14), 0.0, Vector2(1.0, 0.2))
	RigBase.mancha(self, Vector2.ZERO, 430.0, Color(0.012, 0.014, 0.022, 0.9))
	RigBase.mancha(self, Vector2(-330, 30), 260.0, Color(0.012, 0.014, 0.022, 0.75))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for d: Array in [[-372.0, 26.0, 92.0], [-250.0, 44.0, 120.0], [262.0, 40.0, 150.0], [360.0, 18.0, 90.0]]:
		var p := PackedVector2Array([Vector2(d[0] - d[2], d[1]), Vector2(d[0] - d[2] * 0.5, d[1] - 24), Vector2(d[0] + d[2] * 0.1, d[1] - 36), Vector2(d[0] + d[2] * 0.6, d[1] - 20), Vector2(d[0] + d[2], d[1])])
		draw_polygon(p, PackedColorArray([Color("#10141f"), Color("#1d2435"), Color("#28324a"), Color("#1d2435"), Color("#10141f")]))
		draw_polyline(p.slice(1, 4), Color(0.56, 0.74, 1.0, 0.34), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
	var lomo := PackedVector2Array([Vector2(-300, 8), Vector2(-250, -90), Vector2(-160, -136), Vector2(-80, -170), Vector2(20, -186), Vector2(120, -190), Vector2(200, -160), Vector2(260, -120), Vector2(320, -30), Vector2(300, 12)])
	# casco por franjas: del lomo, que recibe la luna, a la panza enterrada
	var claro := Color("#4c5b6a")
	var medio := Color("#232c36")
	var bajo := Color("#0c1016")
	for i in lomo.size() - 1:
		var a0: Vector2 = lomo[i]
		var a1: Vector2 = lomo[i + 1]
		var m0 := Vector2(a0.x * 0.97, lerpf(a0.y, 10.0, 0.42))
		var m1 := Vector2(a1.x * 0.97, lerpf(a1.y, 10.0, 0.42))
		var l0: float = 0.6 + 0.4 * clampf((150.0 - a0.x) / 400.0, 0.0, 1.0)
		var l1: float = 0.6 + 0.4 * clampf((150.0 - a1.x) / 400.0, 0.0, 1.0)
		draw_polygon(PackedVector2Array([a0, a1, m1, m0]), PackedColorArray([claro.darkened(1.0 - l0), claro.darkened(1.0 - l1), medio, medio]))
		if m0.distance_to(Vector2(a0.x * 0.97, 10)) > 2.0 or m1.distance_to(Vector2(a1.x * 0.97, 10)) > 2.0:
			draw_primitive(PackedVector2Array([m0, m1, Vector2(a1.x * 0.94, 12), Vector2(a0.x * 0.94, 12)]), PackedColorArray([medio, medio, bajo, bajo]), PackedVector2Array())
	# juntas de las planchas y remaches
	for k in 5:
		var jx: float = -210.0 + k * 96.0
		var jy: float = -112.0 - 70.0 * sin((k + 0.6) / 5.0 * PI)
		draw_polyline(PackedVector2Array([Vector2(jx, jy), Vector2(jx + 16, jy * 0.55), Vector2(jx + 10, 8)]), Color(0.01, 0.015, 0.02, 0.75), 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(jx + 4, jy), Vector2(jx + 20, jy * 0.55), Vector2(jx + 14, 8)]), Color(0.6, 0.74, 0.9, 0.12), 1.5, true)
	draw_polyline(PackedVector2Array([Vector2(-272, -62), Vector2(-150, -88), Vector2(40, -104), Vector2(210, -92), Vector2(300, -52)]), Color(0.01, 0.015, 0.02, 0.6), 4.0, true)
	draw_polyline(lomo.slice(1, 9), Color(0.62, 0.8, 1.0, 0.55), 3.0, true)
	# aleta rota, con las costillas al aire
	draw_polygon(PackedVector2Array([Vector2(160, -174), Vector2(250, -300), Vector2(280, -290), Vector2(226, -148)]), PackedColorArray([Color("#1a2129"), Color("#4c5b6a"), Color("#2b3540"), Color("#141a21")]))
	draw_polyline(PackedVector2Array([Vector2(160, -174), Vector2(250, -300), Vector2(280, -290)]), Color(0.62, 0.8, 1.0, 0.5), 2.5, true)
	for k2 in 3:
		draw_line(Vector2(262.0 - k2 * 12.0, -262.0 + k2 * 34.0), Vector2(292.0 - k2 * 6.0, -250.0 + k2 * 36.0), Color("#39444f"), 4.0, true)
	# desgarro de la escotilla: hueco con la luz de dentro y el metal doblado hacia fuera
	draw_colored_polygon(PackedVector2Array([Vector2(-60, -40), Vector2(-28, -74), Vector2(40, -70), Vector2(76, -26), Vector2(70, 10), Vector2(-70, 10)]), Color("#04070a"))
	var pulse: float = 0.55 + 0.45 * sin(t * 2.2)
	RigBase.mancha(self, Vector2(4, -18), 74.0, Color(0.3, 1.0, 0.55, 0.2 + 0.2 * pulse))
	for l: PackedVector2Array in [PackedVector2Array([Vector2(-60, -40), Vector2(-92, -66), Vector2(-28, -74)]), PackedVector2Array([Vector2(40, -70), Vector2(92, -92), Vector2(76, -26)])]:
		draw_colored_polygon(l, Color("#3a4652"))
		draw_polyline(l, Color(0.62, 0.8, 1.0, 0.4), 2.0, true)
	# vetas de energía verde que laten: resplandor ancho y nervio fino
	for seg: Array in [[Vector2(-200, -80), Vector2(-120, -120), Vector2(-60, -100)], [Vector2(60, -150), Vector2(150, -140), Vector2(220, -90)], [Vector2(-30, -60), Vector2(20, -20)]]:
		draw_polyline(PackedVector2Array(seg), Color(0.3, 1.0, 0.5, 0.2 * pulse), 14.0, true)
		draw_polyline(PackedVector2Array(seg), Color(0.6, 1.0, 0.76, 0.9 * pulse), 3.0, true)
	if g != null:
		draw_texture_rect(g, Rect2(Vector2(-260, -220), Vector2(520, 320)), false, Color(0.3, 1.0, 0.5, 0.16 * pulse))
	# humo: sube, se abre y se lo lleva el viento
	for i2 in 9:
		var k3: float = fmod(t * 0.14 + i2 / 9.0, 1.0)
		RigBase.mancha(self, Vector2(150.0 - 150.0 * k3 * k3 + 16.0 * sin(i2 * 2.4 + t * 0.7), -190.0 - k3 * 470.0), 34.0 + k3 * 110.0, Color(0.2, 0.24, 0.34, 0.42 * sin(k3 * PI)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_boulder() -> void:
	var r := _rng()
	var pts := PackedVector2Array()
	for i in 14:
		var a: float = PI + PI * float(i) / 13.0
		var rr: float = 150.0 * (0.85 + 0.25 * r.randf())
		pts.append(Vector2(cos(a) * rr * 0.75, minf(-2.0, sin(a) * rr * 2.3 * 0.62)))
	# volumen: cada cara, del canto iluminado a la base en sombra
	for i in pts.size() - 1:
		var u: float = 0.5 + 0.55 * float(i) / pts.size()
		var cara: Color = Color(0.4 * u, 0.27 * u, 0.2 * u).lerp(Color.WHITE, flash * 0.3)
		draw_primitive(PackedVector2Array([pts[i], pts[i + 1], Vector2(0, -20)]), PackedColorArray([cara, cara, cara.darkened(0.5)]), PackedVector2Array())
	draw_polyline(PackedVector2Array([pts[1], pts[2], pts[3], pts[4], pts[5]]), Color(1.0, 0.65, 0.45, 0.45), 4.0, true)
	for i in 4:
		var y: float = -40.0 - i * 60.0
		draw_line(Vector2(-90 + i * 10, y), Vector2(70 - i * 12, y + 10), Color(0.15, 0.08, 0.05, 0.6), 3.0)
	draw_line(Vector2(-20, -260), Vector2(10, -120), Color(0.1, 0.05, 0.03, 0.7), 3.0)


func _draw_debris(g: Texture2D) -> void:
	var r := _rng()
	var w: float = 30.0 + r.randf() * 30.0
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.26))
	RigBase.mancha(self, Vector2.ZERO, w * 1.7, Color(0.01, 0.01, 0.015, 0.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_polygon(PackedVector2Array([Vector2(-w, 4), Vector2(-w * 0.4, -w * 0.7), Vector2(w * 0.6, -w * 0.5), Vector2(w, 4)]), PackedColorArray([Color("#0d1116"), Color("#3a4650"), Color("#2a333b"), Color("#0d1116")]))
	draw_polyline(PackedVector2Array([Vector2(-w * 0.4, -w * 0.7), Vector2(w * 0.6, -w * 0.5)]), Color(1.0, 0.7, 0.44, 0.7), 2.0, true)
	# llama: tres lenguas que no van a la vez, brasa y un hilo de humo
	var f0: float = float(_seed % 7)
	if g != null:
		draw_texture_rect(g, Rect2(Vector2(-90, -130), Vector2(180, 170)), false, Color(1.0, 0.5, 0.2, 0.3 + 0.08 * sin(t * 9.0 + f0)))
	for i in 3:
		var f: float = 0.62 + 0.38 * sin(t * (7.0 + i * 2.3) + f0 + i * 1.9)
		var x: float = (i - 1) * w * 0.24
		var alto: float = (44.0 - absf(i - 1.0) * 14.0) * f
		var dob: float = 7.0 * sin(t * 4.0 + i + f0)
		var b0: float = -w * 0.46
		draw_polygon(PackedVector2Array([Vector2(x - 9, b0 + 6), Vector2(x - 6 + dob * 0.4, b0 - alto * 0.5), Vector2(x + dob, b0 - alto), Vector2(x + 7 + dob * 0.4, b0 - alto * 0.45), Vector2(x + 9, b0 + 6)]),
			PackedColorArray([Color(1.0, 0.42, 0.12, 0.9), Color(1.0, 0.56, 0.2, 0.75), Color(1.0, 0.4, 0.12, 0.0), Color(1.0, 0.56, 0.2, 0.75), Color(1.0, 0.42, 0.12, 0.9)]))
		RigBase.mancha(self, Vector2(x + dob * 0.2, b0 - alto * 0.18), 8.0, Color(1.0, 0.9, 0.62, 0.8))
	for i2 in 4:
		var k: float = fmod(t * 0.22 + i2 * 0.25, 1.0)
		RigBase.mancha(self, Vector2(10.0 * sin(t + i2) + 26.0 * k, -w * 0.6 - 40.0 - k * 170.0), 10.0 + k * 30.0, Color(0.2, 0.22, 0.3, 0.3 * sin(k * PI)))
