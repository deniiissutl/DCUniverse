class_name LanternPortrait
extends Control
## Retrato expresivo con su marco (equivalente al CinePortrait de Batman, en
## verde del Cuerpo). Un solo componente para todos los sitios: cinemáticas
## (152 px), radio del HUD (68 px) y Archivo del Cuerpo (128 px, PortraitFrame).
##
## Imagen: PNG de 512 px hecho fuera (ver Reparto), con
## variante por expresión y fotogramas opcionales de habla y parpadeo. Anima
## respiración, parpadeo y boca mientras el texto se escribe; corte con barrido
## verde al cambiar de interlocutor; las voces por radio llevan líneas de
## barrido e interferencias. Si falta el PNG: hueco «RETRATO PENDIENTE».
## Las caras nunca se dibujan por código.

const G := Color(0.35, 1.0, 0.55)
const G_LIGHT := Color(0.75, 1.0, 0.82)
const ABYSS := Color(0.008, 0.035, 0.02)

## Clave del retrato (nombre del PNG sin expresión: «hal», «kilowog»…).
var portrait_key: String = ""
var expression: String = "neutral"
var talking: bool = false
var radio: bool = false
var tint: Color = G
## Marco doble con emblema (Hal y los Green Lantern veteranos).
var hero: bool = false
## Expediente bloqueado: siempre hueco atenuado.
var dim: bool = false
var initials: String = ""
## Sin animación (fichas estáticas).
var still: bool = false

var _t: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 2.6
var _mouth: float = 0.0
var _swap: float = 0.0
var _mono: Font = preload("res://fonts/JetBrainsMono.ttf")
static var _emblem: Texture2D = null


## Cambia de interlocutor (`who` es la clave del guion: «HAL», «ABIN SUR»…).
func setup(who: String, expression_: String = "neutral", radio_: Variant = null) -> void:
	var c: Dictionary = Reparto.cast(who)
	var key: String = String(c.get("portrait", ""))
	if key != portrait_key:
		_swap = 1.0
		_next_blink = randf_range(1.2, 3.0)
	portrait_key = key
	expression = expression_ if expression_ != "" else "neutral"
	radio = bool(c.get("radio", false)) if radio_ == null else bool(radio_)
	tint = c.get("color", G)
	hero = bool(c.get("hero", false))
	initials = Reparto.initials(String(c.get("name", who)))
	queue_redraw()


func _process(delta: float) -> void:
	if still or not is_visible_in_tree():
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


func _draw() -> void:
	var side: float = minf(size.x, size.y)
	var half: float = side * 0.5 - 5.0
	var c: Vector2 = size * 0.5
	var rect := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	var bw: float = 3.0 if half >= 60.0 else 2.0
	var a: float = 0.5 if dim else 1.0
	# sombra y fondo
	draw_rect(rect.grow(5.0), Color(0, 0, 0, 0.5))
	draw_rect(rect, ABYSS)
	var inner: Rect2 = rect.grow(-(bw + 2.0))
	var base: String = "" if dim else Reparto.base_file(portrait_key, expression)
	if base != "":
		_draw_image(inner, base)
	else:
		_draw_missing(inner, a)
	if radio and base != "":
		_draw_radio(inner)
	if _swap > 0.0:
		# corte de plano: el nuevo retrato emerge con un barrido verde
		draw_rect(inner, Color(ABYSS.r, ABYSS.g, ABYSS.b, _swap * 0.9))
		var sy: float = inner.position.y + (1.0 - _swap) * inner.size.y
		draw_line(Vector2(inner.position.x, sy), Vector2(inner.end.x, sy), Color(G.r, G.g, G.b, _swap * 0.7), 2.0)
	# marco: borde, filete interior y escuadras en las esquinas
	draw_rect(rect, Color(G, (0.95 if hero else 0.85) * a), false, bw)
	draw_rect(rect.grow(-(bw + 1.0)), Color(G.r, G.g, G.b, 0.25 * a), false, 1.0)
	var k: float = half * 0.28
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p0: Vector2 = c + Vector2(sx * (half + 4.0), sy * (half + 4.0))
			draw_line(p0, p0 - Vector2(sx * k, 0), Color(G_LIGHT, a), bw)
			draw_line(p0, p0 - Vector2(0, sy * k), Color(G_LIGHT, a), bw)
	if hero and not dim:
		_draw_hero(rect, half, base != "")


## Imagen de 512 con respiración (encuadre que sube y baja unos píxeles),
## fotograma de habla o de parpadeo encima y luz verde del anillo.
func _draw_image(inner: Rect2, base: String) -> void:
	var tex: Texture2D = Reparto.tex(base)
	var frame_key: String = ""
	if talking and _mouth > 0.55:
		frame_key = base + "__talk"
	elif _blink > 0.0:
		frame_key = base + "__blink"
	var frame: Texture2D = Reparto.tex(frame_key) if frame_key != "" else null
	var ts: Vector2 = tex.get_size()
	var m: float = ts.x * 0.015
	var bob: float = 0.0 if still else sin(_t * 1.6) * m * 0.8
	var src := Rect2(Vector2(m, m + bob), ts - Vector2(m, m) * 2.0)
	var mod := Color(1, 1, 1)
	if expression in ["ira", "serio", "determinado"]:
		mod = Color(0.9, 0.97, 0.92)
	draw_texture_rect_region(tex, inner, src, mod)
	if frame != null:
		if RetratosAtlas.CROPS.has(frame_key):
			# recorte de boca u ojos (herramientas/retratos.py) en su posición del 512
			var k: Vector2 = inner.size / src.size
			var off: Vector2 = RetratosAtlas.CROPS[frame_key]
			draw_texture_rect(frame, Rect2(inner.position + (off - src.position) * k, frame.get_size() * k), false, mod)
		else:
			draw_texture_rect_region(frame, inner, Rect2(src.position * frame.get_size() / ts, src.size * frame.get_size() / ts), mod)
	# luz verde desde arriba y viñeta abajo
	var top := Color(G.r, G.g, G.b, 0.16)
	var clear := Color(G.r, G.g, G.b, 0.0)
	var ym: float = inner.position.y + inner.size.y * 0.45
	draw_polygon(PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), Vector2(inner.end.x, ym), Vector2(inner.position.x, ym)]), PackedColorArray([top, top, clear, clear]))
	var dark := Color(0, 0.02, 0.01, 0.6)
	var none := Color(0, 0.02, 0.01, 0.0)
	var yl: float = inner.position.y + inner.size.y * 0.7
	draw_polygon(PackedVector2Array([Vector2(inner.position.x, yl), Vector2(inner.end.x, yl), inner.end, Vector2(inner.position.x, inner.end.y)]), PackedColorArray([none, none, dark, dark]))
	if expression == "ira":
		# la voluntad arde: pulso verde en el borde
		draw_rect(inner, Color(G.r, G.g, G.b, 0.12 + 0.08 * sin(_t * 5.0)), false, 3.0)


## Hueco marcado mientras no exista el PNG: silueta neutra sin rasgos e iniciales.
func _draw_missing(inner: Rect2, a: float) -> void:
	var c: Vector2 = inner.get_center()
	var half: float = inner.size.x * 0.5
	var d := Color(G.r, G.g, G.b, 0.14 * a)
	draw_circle(c + Vector2(0, -half * 0.22), half * 0.3, d)
	var sh := PackedVector2Array()
	for i in 17:
		var t: float = PI + PI * float(i) / 16.0
		sh.append(c + Vector2(cos(t) * half * 0.66, half + sin(t) * half * 0.52))
	draw_colored_polygon(sh, d)
	var fs: int = int(half * 0.5)
	var iw: float = _mono.get_string_size(initials, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(_mono, c + Vector2(-iw * 0.5, fs * 0.1), initials, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(G_LIGHT, 0.8 * a))
	if half >= 70.0 and not dim:
		var tag := "RETRATO PENDIENTE"
		var tw: float = _mono.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(Vector2(c.x - tw * 0.5 - 6.0, inner.end.y - 24.0), Vector2(tw + 12.0, 18.0)), Color(0, 0, 0, 0.75))
		draw_string(_mono, Vector2(c.x - tw * 0.5, inner.end.y - 11.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.8, 0.35))


## Voz por radio: líneas de barrido, banda que recorre y piloto que parpadea.
func _draw_radio(inner: Rect2) -> void:
	var y: float = inner.position.y
	while y < inner.end.y:
		draw_line(Vector2(inner.position.x, y), Vector2(inner.end.x, y), Color(0, 0, 0, 0.16), 1.0)
		y += 3.0
	var band: float = inner.position.y + fposmod(_t * 60.0, inner.size.y + 20.0) - 10.0
	var bh: float = minf(10.0, inner.end.y - band)
	if bh > 0.0 and band >= inner.position.y:
		draw_rect(Rect2(inner.position.x, band, inner.size.x, bh), Color(tint.r, tint.g, tint.b, 0.07))
	if fmod(_t, 2.7) < 0.08:
		draw_rect(Rect2(inner.position.x, inner.position.y + randf() * (inner.size.y - 14.0), inner.size.x, randf_range(4, 14)), Color(tint.r, tint.g, tint.b, 0.2))
	var r: float = maxf(2.5, inner.size.x * 0.025)
	draw_circle(inner.position + Vector2(r * 2.5, r * 2.5), r, Color(tint.r, tint.g, tint.b, 0.55 + 0.45 * sin(_t * 6.0)))


## Marco de héroe: filete exterior, remaches y emblema del Cuerpo abajo a la derecha.
func _draw_hero(rect: Rect2, half: float, badge: bool) -> void:
	var outer: Rect2 = rect.grow(3.0)
	draw_rect(outer, Color(G.r, G.g, G.b, 0.4), false, 1.0)
	if half < 50.0:
		return
	for p in [outer.position, Vector2(outer.end.x, outer.position.y), Vector2(outer.position.x, outer.end.y), outer.end]:
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), G)
	if not badge:
		return
	if _emblem == null:
		_emblem = load("res://assets/art/simbolo.png")
	if _emblem != null:
		var s: float = half * 0.36
		var br := Rect2(rect.end - Vector2(s + 8.0, s + 8.0), Vector2(s, s))
		draw_rect(br.grow(3.0), Color(ABYSS.r, ABYSS.g, ABYSS.b, 0.95))
		draw_rect(br.grow(3.0), Color(G.r, G.g, G.b, 0.8), false, 1.0)
		draw_texture_rect(_emblem, br, false, G)
