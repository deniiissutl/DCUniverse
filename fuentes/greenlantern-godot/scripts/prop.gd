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
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.25))
			draw_circle(Vector2.ZERO, 120.0, Color(0.08, 0.05, 0.04, 0.8))
			draw_circle(Vector2(30, 0), 70.0, Color(0.2, 0.9, 0.45, 0.18 + 0.08 * sin(t * 3.0)))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
	draw_colored_polygon(pts, Color("#3a2620"))
	# cara iluminada por el ocaso y estratos
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3]]), Color(1.0, 0.6, 0.4, 0.55), 4.0, true)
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


func _draw_wreck(g: Texture2D) -> void:
	# nave alienígena clavada en el suelo, con el casco abierto
	draw_set_transform(Vector2(0, 10), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 360.0, Color(0.05, 0.03, 0.02, 0.85))
	# espejada: llegó volando hacia la derecha, como el caza de Hal, y el
	# morro quedó clavado en ese lado
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
	var hull := PackedVector2Array([Vector2(-300, 10), Vector2(-250, -90), Vector2(-80, -170), Vector2(120, -190), Vector2(260, -120),
		Vector2(320, -30), Vector2(300, 14)])
	draw_colored_polygon(hull, Color("#1d2328"))
	draw_colored_polygon(PackedVector2Array([Vector2(-250, -90), Vector2(-80, -170), Vector2(120, -190), Vector2(60, -130), Vector2(-150, -70)]), Color("#2c353c"))
	draw_polyline(PackedVector2Array([Vector2(-250, -90), Vector2(-80, -170), Vector2(120, -190), Vector2(260, -120)]), Color("#56646c"), 3.0, true)
	# aleta rota y hueco de la escotilla
	draw_colored_polygon(PackedVector2Array([Vector2(160, -170), Vector2(250, -300), Vector2(280, -290), Vector2(220, -150)]), Color("#232b31"))
	draw_colored_polygon(PackedVector2Array([Vector2(-60, -40), Vector2(40, -70), Vector2(70, 10), Vector2(-70, 10)]), Color("#06090a"))
	# vetas de energía verde que laten
	var pulse: float = 0.55 + 0.45 * sin(t * 2.2)
	for seg in [[Vector2(-200, -80), Vector2(-120, -120), Vector2(-60, -100)], [Vector2(60, -150), Vector2(150, -140), Vector2(220, -90)], [Vector2(-30, -60), Vector2(20, -20)]]:
		draw_polyline(PackedVector2Array(seg), Color(0.35, 1.0, 0.55, 0.8 * pulse), 4.0, true)
	if g != null:
		draw_texture_rect(g, Rect2(Vector2(-160, -180), Vector2(320, 260)), false, Color(0.3, 1.0, 0.5, 0.25 * pulse))
	# humo
	for i in 5:
		var k: float = fmod(t * 0.25 + i * 0.2, 1.0)
		RigBase.mancha(self, Vector2(140 + i * 12.0, -200 - k * 380.0), 42.0 + k * 74.0, Color(0.23, 0.25, 0.31, 0.85 * (1.0 - k)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_boulder() -> void:
	var r := _rng()
	var pts := PackedVector2Array()
	for i in 14:
		var a: float = PI + PI * float(i) / 13.0
		var rr: float = 150.0 * (0.85 + 0.25 * r.randf())
		pts.append(Vector2(cos(a) * rr * 0.75, minf(-2.0, sin(a) * rr * 2.3 * 0.62)))
	draw_colored_polygon(pts, Color("#4a3328").lerp(Color.WHITE, flash * 0.3))
	draw_polyline(PackedVector2Array([pts[1], pts[2], pts[3], pts[4], pts[5]]), Color(1.0, 0.65, 0.45, 0.45), 4.0, true)
	for i in 4:
		var y: float = -40.0 - i * 60.0
		draw_line(Vector2(-90 + i * 10, y), Vector2(70 - i * 12, y + 10), Color(0.15, 0.08, 0.05, 0.6), 3.0)
	draw_line(Vector2(-20, -260), Vector2(10, -120), Color(0.1, 0.05, 0.03, 0.7), 3.0)


func _draw_debris(g: Texture2D) -> void:
	var r := _rng()
	var w: float = 30.0 + r.randf() * 30.0
	draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.4, -w * 0.7), Vector2(w * 0.6, -w * 0.5), Vector2(w, 0)]), Color("#22282c"))
	draw_line(Vector2(-w * 0.4, -w * 0.7), Vector2(w * 0.6, -w * 0.5), Color("#5a666c"), 2.0)
	var f: float = 0.6 + 0.4 * sin(t * 9.0 + float(_seed % 7))
	if g != null:
		draw_texture_rect(g, Rect2(Vector2(-50, -90), Vector2(100, 100)), false, Color(1.0, 0.55, 0.2, 0.35 * f))
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -w * 0.5), Vector2(0, -w * 0.5 - 26 * f), Vector2(8, -w * 0.5)]), Color(1.0, 0.7, 0.3, 0.85))
