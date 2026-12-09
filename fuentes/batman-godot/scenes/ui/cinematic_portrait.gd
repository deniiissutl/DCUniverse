class_name CinePortrait
extends Control
## Retrato expresivo para el panel de diálogo cinematográfico.
## Todo el reparto usa retratos PNG de 512 px con volumen (herramientas/
## retratos.py; Batman: herramientas/retrato_batman.py): una imagen base por
## expresión y recortes de boca (habla) y ojos (parpadeo) que se superponen,
## según PortraitAtlas. Los dibujos vectoriales quedan como respaldo.
## Personajes: batman, bruce, bruce_civil, bruce_young, bruce_child, alfred,
## lucius, thomas, martha, chill, ducard, league, gordon, cobblepot, nygma,
## thug, gcpd, executive, civil_f y system (visor WayneTech, vectorial).
## Expresiones: neutral, serio, ira, analiza, sonrisa, preocupado, sarcastico, arrogante.
## Anima respiración, parpadeo y boca mientras el texto se escribe; los
## interlocutores por radio o teléfono reciben líneas de barrido e interferencia.

const ABYSS := Color("#020305")
const NIGHT := Color("#070B12")
const STEEL := Color("#8FB3C4")
const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")

var who: String = "batman"
var expression: String = "neutral"
var talking: bool = false
var radio: bool = false
var radio_tint: Color = STEEL

var _t: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 2.6
var _mouth: float = 0.0
var _o: Vector2 = Vector2.ZERO   # origen del dibujo (con respiración)
var _swap: float = 0.0            # fundido corto al cambiar de interlocutor
var _k: float = 1.0               # escala (diseñado sobre 200 × 200)


func setup(who_: String, expression_: String, radio_: bool, tint: Color) -> void:
	if who_ != who:
		_swap = 1.0
	who = who_
	expression = expression_
	radio = radio_
	radio_tint = tint
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.14
		_next_blink = randf_range(2.4, 4.6)
	_blink = maxf(0.0, _blink - delta)
	_swap = maxf(0.0, _swap - delta * 4.5)
	var goal: float = (0.35 + 0.65 * absf(sin(_t * 17.0))) if talking else 0.0
	_mouth = move_toward(_mouth, goal, delta * 9.0)
	queue_redraw()


# ------------------------------------------------------------------ utilidades

func P(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _k


func poly(pts: Array, c: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(P((p as Vector2).x, (p as Vector2).y))
	draw_colored_polygon(arr, c)


func ell(cx: float, cy: float, rx: float, ry: float, c: Color, seg: int = 28) -> void:
	var arr := PackedVector2Array()
	for i in seg:
		var a: float = TAU * i / seg
		arr.append(P(cx + cos(a) * rx, cy + sin(a) * ry))
	draw_colored_polygon(arr, c)


func ln(a: Vector2, b: Vector2, c: Color, w: float = 2.0) -> void:
	draw_line(P(a.x, a.y), P(b.x, b.y), c, w * _k, true)


func arc(cx: float, cy: float, r: float, a0: float, a1: float, c: Color, w: float = 2.0) -> void:
	draw_arc(P(cx, cy), r * _k, a0, a1, 18, c, w * _k, true)


func eyes_open() -> bool:
	return _blink <= 0.0


# ------------------------------------------------------------------ dibujo

func _draw() -> void:
	var sz: Vector2 = size
	_k = minf(sz.x, sz.y) / 200.0
	_o = Vector2(0.0, sin(_t * 1.6) * 1.2 * _k)
	# fondo con degradado y halo de luz urbana
	draw_rect(Rect2(Vector2.ZERO, sz), ABYSS)
	for i in 6:
		var a: float = 0.05 - i * 0.008
		draw_circle(sz * Vector2(0.5, 0.42), sz.x * (0.55 - i * 0.07), Color(NIGHT.r * 2.2, NIGHT.g * 2.2, NIGHT.b * 2.4, a + 0.05))
	if _draw_png(who):
		pass
	else:
		_draw_vector()
	if radio:
		_draw_radio(sz)
	if _swap > 0.0:
		# corte de plano: el nuevo retrato emerge de la penumbra con un barrido acero
		draw_rect(Rect2(Vector2.ZERO, sz), Color(ABYSS.r, ABYSS.g, ABYSS.b, _swap * 0.9))
		var sy: float = (1.0 - _swap) * sz.y
		draw_line(Vector2(0, sy), Vector2(sz.x, sy), Color(STEEL.r, STEEL.g, STEEL.b, _swap * 0.6), 2.0)
	# viñeta
	for i in 4:
		draw_rect(Rect2(Vector2(i, i), sz - Vector2(i, i) * 2.0), Color(0, 0, 0, 0.35 - i * 0.08), false, 1.0)


## Retratos de alta resolución (herramientas/generar_sprites.py): fotogramas
## base / habla / parpadeo, intercambiados como un AnimatedSprite.
static var _png_cache: Dictionary = {}


func _png(id: String) -> Texture2D:
	if not _png_cache.has(id):
		var path: String = "res://assets/sprites/portraits/%s.png" % id
		_png_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _png_cache[id]


func _draw_png(id: String) -> bool:
	var key: String = PortraitAtlas.variant(id, expression)
	if key != "" and _png(key) != null:
		_draw_atlas(key)
		return true
	var base: Texture2D = _png(id + "_base")
	if base == null:
		return false
	var tex: Texture2D = base
	if talking and _mouth > 0.55 and _png(id + "_talk") != null:
		tex = _png(id + "_talk")
	elif not eyes_open() and _png(id + "_blink") != null:
		tex = _png(id + "_blink")
	var c: Color = Color(1, 1, 1)
	if expression in ["ira", "serio"]:
		c = Color(0.92, 0.94, 1.0)
	draw_texture_rect(tex, Rect2(P(0, 0), Vector2(200, 200) * _k), false, c)
	if who == "batman":
		match expression:
			"analiza":
				# barrido táctico del visor sobre las lentes
				var sy: float = 72.0 + fposmod(_t * 20.0, 18.0)
				draw_rect(Rect2(P(64, 72), Vector2(72, 18) * _k), Color(0.56, 0.7, 0.77, 0.07))
				draw_line(P(64, sy), P(136, sy), Color(0.56, 0.7, 0.77, 0.5), 1.2 * _k)
			"ira":
				# las lentes se intensifican
				for sx in [-1.0, 1.0]:
					draw_circle(P(100.0 + sx * 17.0, 82.0), 9.0 * _k, Color(0.85, 0.93, 1.0, 0.06 + 0.03 * sin(_t * 5.0)))
	return true


## Retrato del atlas: base de la expresión + recorte de boca o de ojos.
func _draw_atlas(key: String) -> void:
	var c: Color = Color(1, 1, 1)
	if expression in ["ira", "serio"]:
		c = Color(0.92, 0.94, 1.0)
	var jit := Vector2.ZERO
	if who == "ducard" and expression == "feral":
		# espasmos del arrebato de los Pozos de Lázaro
		jit = Vector2(randf_range(-2.0, 2.0), randf_range(-1.2, 1.2)) * _k
	_o += jit
	draw_texture_rect(_png(key), Rect2(P(0, 0), Vector2(200, 200) * _k), false, c)
	var crop: String = ""
	if talking and _mouth > 0.55:
		crop = key + "__talk"
	elif not eyes_open():
		crop = key + "__blink"
	if crop != "" and PortraitAtlas.CROPS.has(crop):
		var tex: Texture2D = _png(crop)
		if tex != null:
			var off: Vector2 = PortraitAtlas.CROPS[crop]
			var u: float = 200.0 / 512.0
			draw_texture_rect(tex, Rect2(P(off.x * u, off.y * u), tex.get_size() * u * _k), false, c)
	_o -= jit
	match expression:
		"feral":
			# vapor verde de Lázaro
			for i in 3:
				var y: float = 190.0 - fmod(_t * 18.0 + i * 30.0, 90.0)
				draw_circle(P(40 + i * 60.0 + sin(_t + i) * 8.0, y), (10.0 + i * 3.0) * _k, Color(0.3, 0.9, 0.5, 0.06))
		"llanto":
			# lágrimas que caen
			for side in [-1.0, 1.0]:
				var y2: float = 100.0 + fmod(_t * 22.0 + (8.0 if side > 0 else 0.0), 26.0)
				ell(100 + side * 15.0, y2, 1.3, 2.6, Color(0.75, 0.85, 1.0, 0.7))
	if who == "cobblepot":
		# humo de la boquilla
		for i in 4:
			var y3: float = 96.0 - i * 12.0 - fmod(_t * 10.0, 12.0)
			draw_circle(P(150 + sin(_t + i) * 3.0, y3), (3.0 + i * 1.8) * _k, Color(0.7, 0.72, 0.76, 0.07 - i * 0.012))


func _draw_vector() -> void:
	match who:
		"batman":
			_draw_batman()
		"bruce":
			_draw_bruce()
		"bruce_civil":
			_draw_bruce(true)
		"alfred":
			_draw_alfred()
		"cobblepot":
			_draw_cobblepot()
		"thug":
			_draw_thug()
		"bruce_child":
			_draw_bruce_child()
		"bruce_young":
			_draw_bruce_young()
		"thomas":
			_draw_thomas()
		"martha":
			_draw_martha()
		"chill":
			_draw_chill()
		"ducard":
			_draw_ducard()
		"league":
			_draw_league()
		"gordon":
			_draw_gordon()
		"nygma":
			_draw_nygma()
		_:
			_draw_system()


func _draw_radio(sz: Vector2) -> void:
	var y: float = 0.0
	while y < sz.y:
		draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.16), 1.0)
		y += 3.0
	var band: float = fposmod(_t * 60.0, sz.y + 40.0) - 20.0
	draw_rect(Rect2(0, band, sz.x, 10), Color(radio_tint.r, radio_tint.g, radio_tint.b, 0.07))
	if fmod(_t, 2.7) < 0.08:
		draw_rect(Rect2(0, randf() * sz.y, sz.x, randf_range(4, 14)), Color(radio_tint.r, radio_tint.g, radio_tint.b, 0.2))
	draw_circle(Vector2(14, 14) * _k, 4.0 * _k, Color(radio_tint.r, radio_tint.g, radio_tint.b, 0.55 + 0.45 * sin(_t * 6.0)))


# ------------------------------------------------------------------ Batman

func _draw_batman() -> void:
	var cowl := Color("#0e131c")
	var suit := Color("#131925")
	var skin := Color("#6a5246")
	var rim := Color(STEEL.r, STEEL.g, STEEL.b, 0.5)
	# capa y hombros blindados
	poly([Vector2(0, 200), Vector2(8, 160), Vector2(52, 138), Vector2(148, 138), Vector2(192, 160), Vector2(200, 200)], Color("#0a0d13"))
	poly([Vector2(34, 200), Vector2(46, 156), Vector2(100, 146), Vector2(154, 156), Vector2(166, 200)], suit)
	# emblema (logo PNG, negro con filo de acero)
	var logo: Texture2D = load("res://assets/batman_logo.png")
	if logo != null:
		draw_texture_rect(logo, Rect2(54, 164, 92, 46).grow(2.0), false, Color(STEEL.r, STEEL.g, STEEL.b, 0.45))
		draw_texture_rect(logo, Rect2(54, 164, 92, 46), false, Color("#05070a"))
	ln(Vector2(8, 160), Vector2(52, 138), rim, 2.0)
	# cuello
	poly([Vector2(78, 118), Vector2(122, 118), Vector2(128, 150), Vector2(72, 150)], cowl)
	# orejas
	poly([Vector2(66, 64), Vector2(84, 56), Vector2(72, 12)], cowl)
	poly([Vector2(134, 64), Vector2(116, 56), Vector2(128, 12)], cowl)
	ln(Vector2(66, 64), Vector2(72, 12), rim, 1.5)
	# capucha
	ell(100, 86, 38, 46, cowl)
	# mandíbula descubierta
	poly([Vector2(70, 104), Vector2(86, 101), Vector2(100, 112), Vector2(114, 101), Vector2(130, 104),
		Vector2(126, 124), Vector2(112, 138), Vector2(88, 138), Vector2(74, 124)], skin)
	poly([Vector2(70, 104), Vector2(86, 101), Vector2(100, 112), Vector2(96, 116), Vector2(78, 112)], skin.darkened(0.35))
	# boca según expresión
	var m: float = _mouth * 5.0
	var mc := Color("#2a1d18")
	match expression:
		"ira":
			ln(Vector2(88, 126), Vector2(100, 124 - m * 0.2), mc, 2.4)
			ln(Vector2(100, 124 - m * 0.2), Vector2(112, 126), mc, 2.4)
			if m > 0.5:
				poly([Vector2(90, 125), Vector2(110, 125), Vector2(106, 126 + m), Vector2(94, 126 + m)], Color("#140c0a"))
		_:
			ln(Vector2(89, 125), Vector2(111, 125), mc, 2.2)
			if m > 0.5:
				poly([Vector2(91, 125), Vector2(109, 125), Vector2(105, 125 + m), Vector2(95, 125 + m)], Color("#140c0a"))
	# lentes blancas (más estrechas con ira o al analizar)
	var slant: float = 6.0 if expression in ["ira", "serio"] else 3.0
	var h: float = 5.0 if expression in ["ira", "analiza"] else 7.0
	var eye_c := Color(0.93, 0.96, 1.0) if expression != "analiza" else Color(0.7, 0.9, 1.0)
	if not eyes_open():
		eye_c = eye_c.darkened(0.6)
	poly([Vector2(74, 80), Vector2(94, 80 + slant), Vector2(93, 80 + slant + h), Vector2(76, 80 + h)], eye_c)
	poly([Vector2(126, 80), Vector2(106, 80 + slant), Vector2(107, 80 + slant + h), Vector2(124, 80 + h)], eye_c)
	if expression == "analiza":
		var sy: float = 70.0 + fmod(_t * 40.0, 40.0)
		ln(Vector2(62, sy), Vector2(138, sy), Color(0.6, 0.9, 1.0, 0.35), 1.5)
	# nariz de la máscara y luz de contorno
	ln(Vector2(100, 84), Vector2(100, 110), Color(STEEL.r, STEEL.g, STEEL.b, 0.18), 1.5)
	arc(100, 86, 38, PI * 0.75, PI * 1.35, rim, 2.0)


# ------------------------------------------------------------------ Bruce Wayne

func _draw_bruce(civil: bool = false) -> void:
	var skin := Color("#c09478")
	var hair := Color("#241a14")
	if civil:
		# ropa civil táctica oscura: abrigo negro de cuello alto y jersey sin blindaje
		poly([Vector2(6, 200), Vector2(20, 156), Vector2(66, 136), Vector2(134, 136), Vector2(180, 156), Vector2(194, 200)], Color("#0c0e12"))
		poly([Vector2(80, 128), Vector2(120, 128), Vector2(124, 200), Vector2(76, 200)], Color("#15171c"))
		poly([Vector2(66, 136), Vector2(84, 132), Vector2(78, 200), Vector2(50, 200)], Color("#111318"))
		poly([Vector2(134, 136), Vector2(116, 132), Vector2(122, 200), Vector2(150, 200)], Color("#111318"))
		if expression == "dolor":
			# sangre empapando el hombro izquierdo
			ell(150, 168, 26, 20, Color(0.4, 0.03, 0.04, 0.85))
	else:
		# traje, camisa y corbata
		poly([Vector2(10, 200), Vector2(24, 158), Vector2(70, 140), Vector2(130, 140), Vector2(176, 158), Vector2(190, 200)], Color("#15181f"))
		poly([Vector2(82, 140), Vector2(118, 140), Vector2(108, 200), Vector2(92, 200)], Color("#d8dbe0"))
		poly([Vector2(96, 146), Vector2(104, 146), Vector2(107, 200), Vector2(93, 200)], Color("#1d2333"))
		poly([Vector2(70, 140), Vector2(96, 146), Vector2(84, 200), Vector2(56, 200)], Color("#1b1f28"))
		poly([Vector2(130, 140), Vector2(104, 146), Vector2(116, 200), Vector2(144, 200)], Color("#1b1f28"))
	# cuello y cabeza
	poly([Vector2(84, 112), Vector2(116, 112), Vector2(114, 144), Vector2(86, 144)], skin.darkened(0.25))
	ell(100, 84, 34, 44, skin)
	poly([Vector2(68, 96), Vector2(132, 96), Vector2(126, 120), Vector2(110, 132), Vector2(90, 132), Vector2(74, 120)], skin)
	if civil:
		# disfraz de la primera noche: gorro de lana calado hasta las cejas
		var wool := Color("#17191d")
		poly([Vector2(60, 76), Vector2(62, 46), Vector2(78, 26), Vector2(100, 18), Vector2(122, 26), Vector2(138, 46), Vector2(140, 76), Vector2(126, 72), Vector2(100, 70), Vector2(74, 72)], wool)
		poly([Vector2(58, 80), Vector2(60, 64), Vector2(100, 58), Vector2(140, 64), Vector2(142, 80), Vector2(100, 76)], wool.lightened(0.07))
		for i in 9:
			var x: float = 66.0 + i * 8.5
			ln(Vector2(x, 62), Vector2(x + (x - 100.0) * 0.12, 28.0 + absf(x - 100.0) * 0.5), Color(0, 0, 0, 0.3), 1.2)
	else:
		# pelo peinado hacia atrás
		poly([Vector2(64, 78), Vector2(66, 50), Vector2(84, 36), Vector2(112, 34), Vector2(134, 48), Vector2(136, 76), Vector2(126, 58), Vector2(98, 52), Vector2(74, 60)], hair)
	var brow: float = 4.0 if expression in ["dolor", "ira", "serio"] else 0.0
	_eyes_human(Vector2(86, 84), Vector2(114, 84), Color("#2b2420"), hair, brow, brow, 0.35 if expression == "dolor" else 0.0)
	ln(Vector2(100, 88), Vector2(97, 104), skin.darkened(0.3), 1.6)
	_mouth_human(Vector2(100, 116), 14.0, skin.darkened(0.45))
	ln(Vector2(70, 110), Vector2(84, 128), Color(0, 0, 0, 0.18), 3.0)
	if civil:
		# barba de varios días
		poly([Vector2(72, 108), Vector2(128, 108), Vector2(120, 126), Vector2(108, 134), Vector2(92, 134), Vector2(80, 126)], Color(0.12, 0.09, 0.07, 0.28))
		# cicatriz falsa de látex en la mejilla izquierda
		ln(Vector2(76, 92), Vector2(90, 116), Color("#8e5a52"), 3.2)
		ln(Vector2(77, 91), Vector2(91, 115), Color(0.95, 0.75, 0.68, 0.45), 1.0)
		for i in 3:
			var m := Vector2(76, 92).lerp(Vector2(90, 116), 0.25 + i * 0.25)
			ln(m + Vector2(-4, 2.4), m + Vector2(4, -2.4), Color("#6e403a"), 1.4)
	if expression == "dolor":
		# sudor frío
		ell(70, 72, 2.2, 3.4, Color(0.8, 0.88, 0.95, 0.7), 10)
		ell(131, 92, 2.0, 3.0, Color(0.8, 0.88, 0.95, 0.6), 10)


# ------------------------------------------------------------------ Alfred Pennyworth

func _draw_alfred() -> void:
	var skin := Color("#cfa58a")
	var grey := Color("#b5b2ad")
	# frac, chaleco, camisa y corbata
	poly([Vector2(8, 200), Vector2(22, 160), Vector2(70, 142), Vector2(130, 142), Vector2(178, 160), Vector2(192, 200)], Color("#101217"))
	poly([Vector2(78, 142), Vector2(122, 142), Vector2(116, 200), Vector2(84, 200)], Color("#4a4c52"))
	poly([Vector2(88, 142), Vector2(112, 142), Vector2(104, 172), Vector2(96, 172)], Color("#e6e6e2"))
	poly([Vector2(96, 148), Vector2(104, 148), Vector2(102, 168), Vector2(98, 168)], Color("#121318"))
	# cuello y cabeza
	poly([Vector2(84, 112), Vector2(116, 112), Vector2(114, 146), Vector2(86, 146)], skin.darkened(0.25))
	ell(100, 84, 33, 43, skin)
	poly([Vector2(70, 98), Vector2(130, 98), Vector2(124, 120), Vector2(110, 130), Vector2(90, 130), Vector2(76, 120)], skin)
	# calva con pelo canoso en los lados
	poly([Vector2(66, 92), Vector2(66, 66), Vector2(74, 56), Vector2(76, 84)], grey)
	poly([Vector2(134, 92), Vector2(134, 66), Vector2(126, 56), Vector2(124, 84)], grey)
	ell(67, 88, 5, 9, skin.darkened(0.1))
	ell(133, 88, 5, 9, skin.darkened(0.1))
	# arrugas de la frente
	for i in 3:
		ln(Vector2(86, 58 + i * 6), Vector2(114, 58 + i * 6), Color(0.45, 0.3, 0.25, 0.35), 1.2)
	var brow_l: float = 0.0
	var brow_r: float = 0.0
	match expression:
		"preocupado":
			brow_l = -3.0
			brow_r = -3.0
		"sarcastico":
			brow_r = -6.0
	_eyes_human(Vector2(87, 84), Vector2(113, 84), Color("#3b3a3a"), grey.darkened(0.3), brow_l, brow_r)
	ln(Vector2(100, 88), Vector2(97, 104), skin.darkened(0.3), 1.6)
	ln(Vector2(86, 106), Vector2(80, 118), Color(0.45, 0.3, 0.25, 0.35), 1.2)
	ln(Vector2(114, 106), Vector2(120, 118), Color(0.45, 0.3, 0.25, 0.35), 1.2)
	_mouth_human(Vector2(100, 116), 13.0, skin.darkened(0.45))
	# auricular de radio con micrófono
	arc(100, 80, 38, PI * 1.05, PI * 1.95, Color("#2a2d33"), 3.0)
	ell(63, 86, 4, 7, Color("#2a2d33"))
	ln(Vector2(63, 90), Vector2(82, 118), Color("#2a2d33"), 2.0)
	ell(84, 119, 3, 3, Color("#3b3f47"))


# ------------------------------------------------------------------ Oswald Cobblepot

func _draw_cobblepot() -> void:
	var skin := Color("#d8c0ad")
	var hair := Color("#16161a")
	# abrigo con cuello de piel
	poly([Vector2(0, 200), Vector2(10, 156), Vector2(60, 136), Vector2(140, 136), Vector2(190, 156), Vector2(200, 200)], Color("#0f1014"))
	var fur: Array = []
	for i in 13:
		var x: float = 34.0 + i * 11.0
		fur.append(Vector2(x, 150.0 + (6.0 if i % 2 == 0 else -2.0)))
	fur.append(Vector2(176, 170))
	fur.append(Vector2(24, 170))
	poly(fur, Color("#3e3c3a"))
	poly([Vector2(86, 150), Vector2(114, 150), Vector2(106, 200), Vector2(94, 200)], Color("#e2ddd2"))
	# cabeza ancha
	poly([Vector2(82, 118), Vector2(118, 118), Vector2(116, 150), Vector2(84, 150)], skin.darkened(0.25))
	ell(100, 90, 40, 42, skin)
	poly([Vector2(62, 100), Vector2(138, 100), Vector2(132, 124), Vector2(114, 136), Vector2(86, 136), Vector2(68, 124)], skin)
	# pelo bajo el sombrero
	poly([Vector2(60, 70), Vector2(66, 96), Vector2(72, 70)], hair)
	poly([Vector2(140, 70), Vector2(134, 96), Vector2(128, 70)], hair)
	# chistera
	poly([Vector2(46, 62), Vector2(154, 62), Vector2(150, 70), Vector2(50, 70)], Color("#0b0b0e"))
	poly([Vector2(66, 62), Vector2(68, 8), Vector2(132, 8), Vector2(134, 62)], Color("#0b0b0e"))
	poly([Vector2(67, 50), Vector2(133, 50), Vector2(133, 58), Vector2(67, 58)], Color("#3a1414"))
	ln(Vector2(68, 8), Vector2(66, 62), Color(STEEL.r, STEEL.g, STEEL.b, 0.35), 1.5)
	# ojos entornados y cejas
	var angry: bool = expression == "ira"
	var lid: float = 0.45 if expression == "arrogante" else 0.0
	_eyes_human(Vector2(84, 86), Vector2(116, 86), Color("#1d1a18"), hair, 4.0 if angry else -2.0, 4.0 if angry else -4.0, lid)
	# monóculo con cadena dorada
	arc(116, 86, 10, 0, TAU, GOLD, 2.0)
	draw_circle(P(116, 86), 9.0 * _k, Color(0.8, 0.85, 0.9, 0.12))
	ln(Vector2(126, 90), Vector2(140, 132), Color(GOLD.r, GOLD.g, GOLD.b, 0.7), 1.2)
	# nariz afilada
	poly([Vector2(97, 88), Vector2(104, 88), Vector2(116, 112), Vector2(100, 108)], skin.darkened(0.12))
	# boca: sonrisa torcida o mueca de ira
	var m: float = _mouth * 6.0
	if angry:
		poly([Vector2(86, 120), Vector2(114, 120), Vector2(110, 124 + m), Vector2(90, 124 + m)], Color("#2a1210"))
		ln(Vector2(88, 121), Vector2(112, 121), Color("#e8e0c8"), 2.0)
	else:
		ln(Vector2(86, 122), Vector2(102, 124 + m * 0.5), Color("#4a2a22"), 2.4)
		ln(Vector2(102, 124 + m * 0.5), Vector2(116, 118), Color("#4a2a22"), 2.4)
	# boquilla de cigarrillo y humo
	ln(Vector2(112, 121), Vector2(150, 112), Color("#e8dcc0"), 3.0)
	draw_circle(P(151, 112), 2.5 * _k, Color(1.0, 0.5, 0.2, 0.7 + 0.3 * sin(_t * 5.0)))
	for i in 4:
		var y: float = 104.0 - i * 14.0 - fmod(_t * 12.0, 14.0)
		draw_circle(P(154 + sin(_t + i) * 4.0, y), (4.0 + i * 2.0) * _k, Color(0.7, 0.7, 0.72, 0.1 - i * 0.02))


# ------------------------------------------------------------------ Jim Gordon

func _draw_gordon() -> void:
	var skin := Color("#d6b096")
	var hair := Color("#7a4a2c")
	# gabardina de cuello alzado, camisa y corbata aflojada
	poly([Vector2(0, 200), Vector2(14, 156), Vector2(64, 136), Vector2(136, 136), Vector2(186, 156), Vector2(200, 200)], Color("#5e5444"))
	poly([Vector2(64, 136), Vector2(100, 150), Vector2(80, 200), Vector2(46, 188)], Color("#6f6450"))
	poly([Vector2(136, 136), Vector2(100, 150), Vector2(120, 200), Vector2(154, 188)], Color("#6f6450"))
	poly([Vector2(84, 146), Vector2(116, 146), Vector2(110, 200), Vector2(90, 200)], Color("#cfd2d4"))
	poly([Vector2(95, 150), Vector2(106, 150), Vector2(108, 196), Vector2(97, 196)], Color("#3a1d1d"))
	# cuello y cabeza robusta, mandíbula cuadrada
	poly([Vector2(82, 112), Vector2(118, 112), Vector2(116, 148), Vector2(84, 148)], skin.darkened(0.25))
	ell(100, 84, 36, 43, skin)
	poly([Vector2(64, 96), Vector2(136, 96), Vector2(132, 122), Vector2(116, 134), Vector2(84, 134), Vector2(68, 122)], skin)
	# pelo corto pelirrojo con raya lateral
	poly([Vector2(64, 78), Vector2(66, 52), Vector2(86, 38), Vector2(118, 38), Vector2(134, 52), Vector2(136, 78), Vector2(126, 60), Vector2(96, 54), Vector2(74, 62)], hair)
	# ojos tras gafas de montura metálica
	var brow: float = 3.0 if expression in ["serio", "ira", "preocupado"] else 0.0
	_eyes_human(Vector2(86, 86), Vector2(114, 86), Color("#3a4a5a"), hair.darkened(0.2), brow, brow)
	for c in [Vector2(86, 87), Vector2(114, 87)]:
		arc(c.x, c.y, 11, 0, TAU, Color("#9aa3ab"), 1.8)
		draw_circle(P(c.x, c.y), 10.0 * _k, Color(0.8, 0.88, 0.95, 0.08))
	ln(Vector2(97, 87), Vector2(103, 87), Color("#9aa3ab"), 1.6)
	# nariz y bigote poblado
	ln(Vector2(100, 90), Vector2(97, 106), skin.darkened(0.3), 1.6)
	poly([Vector2(82, 112), Vector2(100, 106), Vector2(118, 112), Vector2(116, 118), Vector2(100, 114), Vector2(84, 118)], hair.darkened(0.1))
	_mouth_human(Vector2(100, 124), 14.0, skin.darkened(0.45))
	# ojeras de muchas noches en el GCPD
	ln(Vector2(78, 98), Vector2(92, 99), Color(0.35, 0.25, 0.25, 0.35), 1.2)
	ln(Vector2(108, 99), Vector2(122, 98), Color(0.35, 0.25, 0.25, 0.35), 1.2)


# ------------------------------------------------------------------ Edward Nygma

func _draw_nygma() -> void:
	var skin := Color("#e0c3ae")
	var hair := Color("#1d1a1c")
	# traje oscuro entallado, camisa y corbata fina con alfiler
	poly([Vector2(10, 200), Vector2(24, 160), Vector2(70, 142), Vector2(130, 142), Vector2(176, 160), Vector2(190, 200)], Color("#1b1826"))
	poly([Vector2(70, 142), Vector2(100, 152), Vector2(86, 200), Vector2(58, 190)], Color("#252133"))
	poly([Vector2(130, 142), Vector2(100, 152), Vector2(114, 200), Vector2(142, 190)], Color("#252133"))
	poly([Vector2(88, 146), Vector2(112, 146), Vector2(106, 200), Vector2(94, 200)], Color("#d9dadc"))
	poly([Vector2(97, 150), Vector2(103, 150), Vector2(104, 196), Vector2(96, 196)], Color("#14121a"))
	draw_string(UIKit.bold_font(), P(122, 180), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * _k), Color(STEEL.r, STEEL.g, STEEL.b, 0.9))
	# cabeza estrecha, pómulos marcados
	poly([Vector2(86, 112), Vector2(114, 112), Vector2(112, 146), Vector2(88, 146)], skin.darkened(0.25))
	ell(100, 84, 30, 44, skin)
	poly([Vector2(72, 96), Vector2(128, 96), Vector2(122, 122), Vector2(108, 134), Vector2(92, 134), Vector2(78, 122)], skin)
	ln(Vector2(76, 104), Vector2(86, 116), skin.darkened(0.2), 1.4)
	ln(Vector2(124, 104), Vector2(114, 116), skin.darkened(0.2), 1.4)
	# pelo repeinado hacia atrás con brillo
	poly([Vector2(70, 80), Vector2(70, 54), Vector2(86, 40), Vector2(116, 38), Vector2(130, 50), Vector2(130, 80), Vector2(124, 58), Vector2(78, 58)], hair)
	ln(Vector2(84, 48), Vector2(118, 44), Color(STEEL.r, STEEL.g, STEEL.b, 0.35), 1.5)
	# ojos teatrales tras gafas rectangulares finas
	var angry: bool = expression == "ira"
	_eyes_human(Vector2(87, 86), Vector2(113, 86), Color("#2c2a30"), hair, 4.0 if angry else -4.0, 4.0 if angry else -7.0)
	for c in [Vector2(87, 87), Vector2(113, 87)]:
		var r := Rect2(P(c.x - 11, c.y - 6), Vector2(22, 12) * _k)
		draw_rect(r, Color(0.8, 0.85, 0.9, 0.07))
		draw_rect(r, Color("#6c6f78"), false, 1.4 * _k)
	ln(Vector2(98, 87), Vector2(102, 87), Color("#6c6f78"), 1.4)
	ln(Vector2(100, 90), Vector2(98, 106), skin.darkened(0.3), 1.4)
	# sonrisa de suficiencia (o mueca de ira)
	var m: float = _mouth * 5.0
	if angry:
		poly([Vector2(88, 118), Vector2(112, 118), Vector2(108, 123 + m), Vector2(92, 123 + m)], Color("#2a1212"))
	else:
		ln(Vector2(86, 116), Vector2(100, 121 + m * 0.4), Color("#4a2a28"), 2.2)
		ln(Vector2(100, 121 + m * 0.4), Vector2(116, 112), Color("#4a2a28"), 2.2)


# ------------------------------------------------------------------ matón

func _draw_thug() -> void:
	var skin := Color("#8a6a55")
	poly([Vector2(10, 200), Vector2(24, 160), Vector2(70, 142), Vector2(130, 142), Vector2(176, 160), Vector2(190, 200)], Color("#3b302a"))
	poly([Vector2(84, 112), Vector2(116, 112), Vector2(114, 146), Vector2(86, 146)], skin.darkened(0.25))
	ell(100, 88, 33, 42, skin)
	poly([Vector2(64, 76), Vector2(66, 44), Vector2(100, 32), Vector2(134, 44), Vector2(136, 76)], Color("#2b3340"))
	ln(Vector2(64, 70), Vector2(136, 70), Color("#3a4456"), 3.0)
	_eyes_human(Vector2(87, 88), Vector2(113, 88), Color("#151210"), Color("#1a1512"), 3.0, 3.0)
	poly([Vector2(68, 102), Vector2(132, 102), Vector2(126, 128), Vector2(100, 138), Vector2(74, 128)], Color("#5a1717"))


# ------------------------------------------------------------------ visor WayneTech

func _draw_system() -> void:
	var c := Vector2(100, 96)
	var hexa: Array = []
	for i in 6:
		var a: float = TAU * i / 6.0 + PI / 6.0
		hexa.append(c + Vector2(cos(a), sin(a)) * 54.0)
	poly(hexa, Color("#0c1520"))
	for i in 6:
		ln(hexa[i], hexa[(i + 1) % 6], Color(STEEL.r, STEEL.g, STEEL.b, 0.8), 2.0)
	var bat := Batarang.shape(3.2)
	var pts: Array = []
	for b in bat:
		pts.append(c + b)
	poly(pts, Color(STEEL.r, STEEL.g, STEEL.b, 0.85))
	arc(100, 96, 70, _t * 2.0, _t * 2.0 + 1.4, Color(GOLD.r, GOLD.g, GOLD.b, 0.8), 2.0)
	arc(100, 96, 76, -_t * 1.3, -_t * 1.3 + 0.8, Color(STEEL.r, STEEL.g, STEEL.b, 0.5), 1.5)
	draw_string(UIKit.mono_font(), P(52, 186), "WAYNETECH", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * _k), Color(STEEL.r, STEEL.g, STEEL.b, 0.7))


# ------------------------------------------------------------------ Capítulo 1

func _bust(coat: Color, collar: Color = Color(0, 0, 0, 0)) -> void:
	poly([Vector2(8, 200), Vector2(22, 160), Vector2(70, 142), Vector2(130, 142), Vector2(178, 160), Vector2(192, 200)], coat)
	if collar.a > 0.0:
		poly([Vector2(70, 142), Vector2(100, 150), Vector2(84, 196), Vector2(56, 186)], collar)
		poly([Vector2(130, 142), Vector2(100, 150), Vector2(116, 196), Vector2(144, 186)], collar)


func _head(skin: Color, rx: float = 33.0, ry: float = 43.0, jaw_w: float = 30.0) -> void:
	poly([Vector2(84, 112), Vector2(116, 112), Vector2(114, 146), Vector2(86, 146)], skin.darkened(0.25))
	ell(100, 84, rx, ry, skin)
	poly([Vector2(100 - jaw_w, 98), Vector2(100 + jaw_w, 98), Vector2(100 + jaw_w - 6, 120), Vector2(110, 130), Vector2(90, 130), Vector2(100 - jaw_w + 6, 120)], skin)


func _tears() -> void:
	for side in [-1.0, 1.0]:
		var y: float = 92.0 + fmod(_t * 22.0 + (8.0 if side > 0 else 0.0), 26.0)
		ell(100 + side * 13.0, y, 1.6, 3.0, Color(0.75, 0.85, 1.0, 0.75))


func _draw_bruce_child() -> void:
	var skin := Color("#dcb59a")
	var hair := Color("#2a1d15")
	_bust(Color("#1f2a44"), Color("#18213a"))
	poly([Vector2(88, 142), Vector2(112, 142), Vector2(106, 170), Vector2(94, 170)], Color("#e8e6e0"))
	_head(skin, 36.0, 42.0, 30.0)
	# flequillo infantil
	poly([Vector2(62, 84), Vector2(64, 52), Vector2(86, 38), Vector2(118, 38), Vector2(138, 54), Vector2(138, 82), Vector2(126, 62), Vector2(104, 70), Vector2(88, 60), Vector2(74, 72)], hair)
	var afraid: bool = expression in ["miedo", "llanto"]
	_eyes_human(Vector2(86, 88), Vector2(114, 88), Color("#2b3a55"), hair, -4.0 if afraid else 0.0, -4.0 if afraid else 0.0)
	ln(Vector2(100, 92), Vector2(98, 104), skin.darkened(0.25), 1.4)
	if afraid:
		ell(100, 117 + _mouth * 2.0, 5.0, 3.0 + _mouth * 3.0, Color("#3a1e18"))
	else:
		_mouth_human(Vector2(100, 116), 11.0, skin.darkened(0.45))
	if expression == "llanto":
		_tears()


func _draw_bruce_young() -> void:
	var skin := Color("#c09478")
	var hair := Color("#1e1612")
	_bust(Color("#1b1d22"))
	poly([Vector2(70, 142), Vector2(100, 160), Vector2(130, 142), Vector2(120, 140), Vector2(100, 152), Vector2(80, 140)], Color("#6b6358"))
	_head(skin, 34.0, 44.0, 32.0)
	# pelo algo largo y revuelto tras años lejos de casa
	poly([Vector2(62, 86), Vector2(62, 52), Vector2(80, 34), Vector2(114, 32), Vector2(138, 48), Vector2(140, 86), Vector2(130, 60), Vector2(112, 56), Vector2(96, 62), Vector2(78, 58)], hair)
	# barba de varios días
	poly([Vector2(70, 104), Vector2(130, 104), Vector2(124, 124), Vector2(110, 134), Vector2(90, 134), Vector2(76, 124)], Color(0.12, 0.09, 0.07, 0.45))
	var angry: bool = expression == "ira"
	_eyes_human(Vector2(87, 84), Vector2(113, 84), Color("#2b2420"), hair, 3.0 if angry or expression == "serio" else 0.0, 3.0 if angry or expression == "serio" else 0.0)
	ln(Vector2(100, 88), Vector2(97, 104), skin.darkened(0.3), 1.6)
	_mouth_human(Vector2(100, 117), 14.0, skin.darkened(0.5))
	ln(Vector2(116, 66), Vector2(124, 76), Color(0.5, 0.25, 0.2, 0.5), 1.4)


func _draw_thomas() -> void:
	var skin := Color("#d2a98a")
	var hair := Color("#2c2219")
	_bust(Color("#24262d"), Color("#1c1e24"))
	poly([Vector2(86, 142), Vector2(114, 142), Vector2(106, 176), Vector2(94, 176)], Color("#e8e6e0"))
	poly([Vector2(97, 146), Vector2(103, 146), Vector2(105, 176), Vector2(95, 176)], Color("#5a1a1a"))
	_head(skin)
	poly([Vector2(64, 80), Vector2(66, 50), Vector2(86, 36), Vector2(116, 36), Vector2(136, 52), Vector2(136, 78), Vector2(122, 56), Vector2(96, 52), Vector2(74, 60)], hair)
	_eyes_human(Vector2(87, 84), Vector2(113, 84), Color("#3a3328"), hair, -2.0 if expression == "preocupado" else 0.0, -2.0 if expression == "preocupado" else 0.0)
	ln(Vector2(100, 88), Vector2(97, 104), skin.darkened(0.3), 1.6)
	# bigote
	poly([Vector2(86, 110), Vector2(114, 110), Vector2(110, 115), Vector2(90, 115)], hair)
	_mouth_human(Vector2(100, 119), 14.0, skin.darkened(0.5))


func _draw_martha() -> void:
	var skin := Color("#e2bea4")
	var hair := Color("#5a3020")
	_bust(Color("#3b2531"), Color("#2e1d27"))
	_head(skin, 31.0, 41.0, 27.0)
	# moño
	ell(100, 40, 22, 14, hair)
	poly([Vector2(66, 90), Vector2(66, 56), Vector2(84, 40), Vector2(116, 40), Vector2(134, 56), Vector2(134, 90), Vector2(124, 62), Vector2(100, 54), Vector2(76, 62)], hair)
	_eyes_human(Vector2(88, 86), Vector2(112, 86), Color("#3b4a3a"), hair.darkened(0.2), -3.0 if expression == "miedo" else 0.0, -3.0 if expression == "miedo" else 0.0)
	ln(Vector2(100, 90), Vector2(98, 104), skin.darkened(0.25), 1.4)
	_mouth_human(Vector2(100, 116), 12.0, Color("#8a3a3a"))
	# collar de perlas
	for i in 13:
		var a: float = PI * 0.15 + i * (PI * 0.7 / 12.0)
		var p := Vector2(100, 132) + Vector2(cos(a) * 30.0, sin(a) * 18.0)
		ell(p.x, p.y, 3.4, 3.4, Color("#f1ece0"), 10)


func _draw_chill() -> void:
	var skin := Color("#b08a70")
	_bust(Color("#3b3428"), Color("#4a4133"))
	_head(skin, 32.0, 42.0, 29.0)
	# gorra plana
	poly([Vector2(62, 74), Vector2(66, 44), Vector2(100, 34), Vector2(136, 46), Vector2(140, 70)], Color("#2b2620"))
	poly([Vector2(100, 64), Vector2(150, 62), Vector2(144, 72), Vector2(96, 74)], Color("#221e19"))
	# barba sucia y ojeras
	poly([Vector2(70, 104), Vector2(130, 104), Vector2(124, 124), Vector2(110, 134), Vector2(90, 134), Vector2(76, 124)], Color(0.12, 0.09, 0.07, 0.5))
	var panic: bool = expression == "panico"
	_eyes_human(Vector2(87, 88), Vector2(113, 88), Color("#1a1612"), Color("#2a2420"), -3.0 if panic else 4.0, -3.0 if panic else 4.0)
	ln(Vector2(80, 96), Vector2(92, 97), Color(0.3, 0.2, 0.2, 0.5), 1.4)
	ln(Vector2(108, 97), Vector2(120, 96), Color(0.3, 0.2, 0.2, 0.5), 1.4)
	ln(Vector2(100, 92), Vector2(97, 106), skin.darkened(0.3), 1.6)
	if panic:
		ell(100, 120, 6.0, 4.0 + _mouth * 3.0, Color("#2a1410"))
	else:
		ln(Vector2(88, 120), Vector2(112, 118), Color("#4a2a22"), 2.4)


func _draw_ducard() -> void:
	var skin := Color("#a8846a")
	var feral: bool = expression == "feral"
	var j: Vector2 = Vector2(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5)) if feral else Vector2.ZERO
	_o += j * _k
	# túnica de cuello alto
	poly([Vector2(6, 200), Vector2(20, 156), Vector2(70, 136), Vector2(130, 136), Vector2(180, 156), Vector2(194, 200)], Color("#16181c"))
	poly([Vector2(70, 136), Vector2(100, 160), Vector2(130, 136), Vector2(124, 128), Vector2(100, 146), Vector2(76, 128)], Color("#2f4a3a"))
	# rostro demacrado y anguloso
	poly([Vector2(84, 112), Vector2(116, 112), Vector2(114, 146), Vector2(86, 146)], skin.darkened(0.3))
	poly([Vector2(70, 70), Vector2(100, 40), Vector2(130, 70), Vector2(128, 104), Vector2(114, 128), Vector2(100, 134), Vector2(86, 128), Vector2(72, 104)], skin)
	poly([Vector2(72, 96), Vector2(84, 100), Vector2(86, 116), Vector2(76, 110)], skin.darkened(0.3))
	poly([Vector2(128, 96), Vector2(116, 100), Vector2(114, 116), Vector2(124, 110)], skin.darkened(0.3))
	# pelo peinado hacia atrás
	poly([Vector2(68, 76), Vector2(70, 50), Vector2(92, 36), Vector2(114, 36), Vector2(132, 50), Vector2(132, 76), Vector2(122, 54), Vector2(100, 48), Vector2(78, 54)], Color("#1a1716"))
	# perilla y bigote
	poly([Vector2(88, 112), Vector2(112, 112), Vector2(108, 118), Vector2(92, 118)], Color("#2a2522"))
	poly([Vector2(92, 122), Vector2(108, 122), Vector2(104, 142), Vector2(100, 146), Vector2(96, 142)], Color("#2a2522"))
	# mirada gélida (verde en el arrebato de los Pozos de Lázaro)
	var iris: Color = Color("#4fd38a") if feral else Color("#2a3a34")
	_eyes_human(Vector2(87, 84), Vector2(113, 84), iris, Color("#1a1716"), 5.0, 5.0, 0.0 if feral else 0.3)
	ln(Vector2(100, 88), Vector2(98, 106), skin.darkened(0.35), 1.6)
	if feral:
		poly([Vector2(90, 117), Vector2(110, 117), Vector2(106, 121 + _mouth * 4.0), Vector2(94, 121 + _mouth * 4.0)], Color("#2a1410"))
		ln(Vector2(91, 118), Vector2(109, 118), Color("#e8e0c8"), 1.6)
	elif expression == "sonrisa":
		ln(Vector2(90, 118), Vector2(100, 120), Color("#3a2620"), 2.0)
		ln(Vector2(100, 120), Vector2(111, 115), Color("#3a2620"), 2.0)
	else:
		ln(Vector2(90, 118), Vector2(110, 118), Color("#3a2620"), 2.0)
	# vapor verde de Lázaro
	for i in 3:
		var y: float = 190.0 - fmod(_t * 18.0 + i * 30.0, 90.0)
		draw_circle(P(40 + i * 60.0 + sin(_t + i) * 8.0, y), (10.0 + i * 3.0) * _k, Color(0.3, 0.9, 0.5, 0.06))
	_o -= j * _k


func _draw_league() -> void:
	var skin := Color("#9c7a62")
	_bust(Color("#121316"))
	ell(100, 84, 40, 48, Color("#16171a"))
	poly([Vector2(74, 80), Vector2(126, 80), Vector2(126, 96), Vector2(74, 96)], skin)
	_eyes_human(Vector2(88, 88), Vector2(112, 88), Color("#141210"), Color("#0e0f12"), 3.0, 3.0)
	poly([Vector2(70, 98), Vector2(130, 98), Vector2(124, 130), Vector2(100, 140), Vector2(76, 130)], Color("#0b0c0e"))


# ------------------------------------------------------------------ rasgos humanos

func _eyes_human(l: Vector2, r: Vector2, iris: Color, brow: Color, brow_l: float = 0.0, brow_r: float = 0.0, lid: float = 0.0) -> void:
	for side in 2:
		var e: Vector2 = l if side == 0 else r
		var by: float = brow_l if side == 0 else brow_r
		if eyes_open():
			ell(e.x, e.y, 7.0, 4.2 * (1.0 - lid), Color("#e9e2d8"), 16)
			ell(e.x + 1.0, e.y, 3.2, 3.2 * (1.0 - lid * 0.6), iris, 12)
			if lid > 0.0:
				ln(e + Vector2(-7, -2), e + Vector2(7, -2), Color(0.3, 0.2, 0.18, 0.8), 2.0)
		else:
			ln(e + Vector2(-7, 0), e + Vector2(7, 0), Color(0.25, 0.18, 0.15), 1.8)
		# la ceja baja (o sube) por el lado interior según la expresión
		if side == 0:
			ln(e + Vector2(-9, -9), e + Vector2(9, -9 + by), brow, 3.0)
		else:
			ln(e + Vector2(-9, -9 + by), e + Vector2(9, -9), brow, 3.0)


func _mouth_human(c: Vector2, w: float, col: Color) -> void:
	var m: float = _mouth * 5.0
	var curve: float = 0.0
	match expression:
		"sonrisa", "sarcastico":
			curve = -3.0
		"serio", "preocupado", "ira", "dolor":
			curve = 2.0
	if expression == "sarcastico":
		ln(c + Vector2(-w * 0.5, 0), c + Vector2(w * 0.5, curve), col, 2.2)
	else:
		ln(c + Vector2(-w * 0.5, curve), c + Vector2(0, 0), col, 2.2)
		ln(c + Vector2(0, 0), c + Vector2(w * 0.5, curve), col, 2.2)
	if m > 0.5:
		poly([c + Vector2(-w * 0.35, 0.5), c + Vector2(w * 0.35, 0.5), c + Vector2(w * 0.2, 0.5 + m), c + Vector2(-w * 0.2, 0.5 + m)], Color("#2a1512"))
