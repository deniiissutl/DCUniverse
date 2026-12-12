class_name PortraitFrame
extends Control
## Marco cuadrado de retrato para la interfaz (Archivo del Cuerpo): el mismo
## contenedor que usan los diálogos del HUD. PNG de 512 px en
## res://assets/art/retratos/<key>.png; si falta, hueco «RETRATO PENDIENTE».

const G := Color(0.35, 1.0, 0.55)
const DIR := "res://assets/art/retratos/%s.png"

var key: String = ""
var initials: String = ""
var dim: bool = false
var _tex: Texture2D = null
var _mono: Font = preload("res://fonts/JetBrainsMono.ttf")


static func make(key_: String, name_: String, side: float, locked: bool = false) -> PortraitFrame:
	var p := PortraitFrame.new()
	p.key = key_
	p.dim = locked
	p.custom_minimum_size = Vector2(side, side)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ini := ""
	for w in name_.split(" ", false):
		if w.length() > 2 or ini == "":
			ini += w.substr(0, 1)
	p.initials = ini.substr(0, 2).to_upper()
	if ResourceLoader.exists(DIR % key_):
		p._tex = load(DIR % key_)
	return p


func _draw() -> void:
	var a: float = 0.5 if dim else 1.0
	var half: float = minf(size.x, size.y) * 0.5 - 5.0
	var c: Vector2 = size * 0.5
	var rect := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	var bw: float = 3.0 if half >= 60.0 else 2.0
	draw_rect(rect.grow(5.0), Color(0, 0, 0, 0.5))
	draw_rect(rect, Color(0.008, 0.035, 0.02))
	var inner: Rect2 = rect.grow(-(bw + 2.0))
	if _tex != null and not dim:
		draw_texture_rect(_tex, inner, false)
		var top := Color(0.35, 1.0, 0.55, 0.16)
		var clear := Color(0.35, 1.0, 0.55, 0.0)
		var ym: float = inner.position.y + inner.size.y * 0.45
		draw_polygon(PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), Vector2(inner.end.x, ym), Vector2(inner.position.x, ym)]), PackedColorArray([top, top, clear, clear]))
		var dark := Color(0, 0.02, 0.01, 0.6)
		var none := Color(0, 0.02, 0.01, 0.0)
		var yl: float = inner.position.y + inner.size.y * 0.7
		draw_polygon(PackedVector2Array([Vector2(inner.position.x, yl), Vector2(inner.end.x, yl), inner.end, Vector2(inner.position.x, inner.end.y)]), PackedColorArray([none, none, dark, dark]))
	else:
		var d := Color(0.35, 1.0, 0.55, 0.14 * a)
		var ic: Vector2 = inner.get_center()
		var ih: float = inner.size.x * 0.5
		draw_circle(ic + Vector2(0, -ih * 0.22), ih * 0.3, d)
		var sh := PackedVector2Array()
		for i in 17:
			var t: float = PI + PI * float(i) / 16.0
			sh.append(ic + Vector2(cos(t) * ih * 0.66, ih + sin(t) * ih * 0.52))
		draw_colored_polygon(sh, d)
		var fs: int = int(ih * 0.5)
		var iw: float = _mono.get_string_size(initials, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_mono, ic + Vector2(-iw * 0.5, fs * 0.1), initials, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.75, 1.0, 0.82, 0.8 * a))
	draw_rect(rect, Color(G, a), false, bw)
	draw_rect(rect.grow(-(bw + 1.0)), Color(0.35, 1.0, 0.55, 0.25 * a), false, 1.0)
	var k: float = half * 0.28
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p0: Vector2 = c + Vector2(sx * (half + 4.0), sy * (half + 4.0))
			draw_line(p0, p0 - Vector2(sx * k, 0), Color(0.75, 1.0, 0.82, a), bw)
			draw_line(p0, p0 - Vector2(0, sy * k), Color(0.75, 1.0, 0.82, a), bw)
