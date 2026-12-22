class_name TitleSkyline
extends Control
## Un plano del horizonte de Gotham de la portada. Todo el plano es una única
## malla con color por vértice, calculada solo al cambiar de tamaño: el degradado
## de cada fachada hacia la niebla da la profundidad sin coste por fotograma.

enum Depth { FAR, MID, NEAR }

const WARM := Color(0.86, 0.64, 0.36)
const COOL := Color(0.56, 0.68, 0.78)
const MARGIN := 80.0

var plane: Depth = Depth.FAR
## Color de la azotea y color al que se funde la base (la niebla del plano).
var top_color: Color = Color("#0c1119")
var base_color: Color = Color("#151c27")
## Línea de tejados (fracción del alto) entre la azotea más alta y la más baja.
var roof_high: float = 0.40
var roof_low: float = 0.62
var min_width: float = 60.0
var max_width: float = 130.0
var seed_value: int = 77
## Luz de luna en los cantos de la derecha.
var moon_x: float = 1834.0
var edge_light: float = 0.10

var _rng := RandomNumberGenerator.new()
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	_rng.seed = seed_value
	_points.clear()
	_colors.clear()
	_indices.clear()
	var x: float = -MARGIN
	var previous: int = -1
	while x < size.x + MARGIN:
		var w: float = _rng.randf_range(min_width, max_width)
		# la media de dos tiradas agrupa las alturas y deja pocas torres altas
		var k: float = (_rng.randf() + _rng.randf()) * 0.5
		var roof: float = size.y * lerpf(roof_high, roof_low, k)
		var kind: int = _rng.randi_range(0, 5)
		if kind == previous:
			kind = (kind + 1) % 6
		previous = kind
		_building(x, w, roof, kind)
		x += w + _rng.randf_range(-w * 0.18, w * 0.10)
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _colors)


func _building(x: float, w: float, roof: float, kind: int) -> void:
	_block(x, w, roof, size.y)
	match kind:
		0:
			_deco_tower(x, w, roof)
		1:
			_gothic_tower(x, w, roof)
		2:
			_water_tank(x, w, roof)
		3:
			_mansard(x, w, roof)
		4:
			_parapet(x, w, roof)
		_:
			_plant_room(x, w, roof)
	if plane == Depth.MID:
		_pilasters(x, w, roof)
		_windows(x, w, roof)
	elif plane == Depth.NEAR and _rng.randf() < 0.30:
		_lit_floor(x, w, roof)


## Color del plano a una altura: azotea limpia y base comida por la niebla.
func _tone(y: float) -> Color:
	var from: float = size.y * roof_high
	return top_color.lerp(base_color, clampf((y - from) / maxf(size.y - from, 1.0), 0.0, 1.0))


## Añade un polígono convexo a la malla.
func _add(pts: Array[Vector2], cols: Array[Color]) -> void:
	var first: int = _points.size()
	for i in pts.size():
		_points.append(pts[i])
		_colors.append(cols[i])
	for i in range(1, pts.size() - 1):
		_indices.append_array([first, first + i, first + i + 1])


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, light: float = 0.0) -> void:
	_add([a, b, c, d], [_tone(a.y).lightened(light), _tone(b.y).lightened(light), _tone(c.y).lightened(light), _tone(d.y).lightened(light)])


func _tri(a: Vector2, b: Vector2, c: Vector2) -> void:
	_add([a, b, c], [_tone(a.y), _tone(b.y), _tone(c.y)])


func _box(r: Rect2, col: Color) -> void:
	_add([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [col, col, col, col])


func _stroke(a: Vector2, b: Vector2, from: Color, to: Color, width: float) -> void:
	var n: Vector2 = (b - a).normalized().orthogonal() * width * 0.5
	_add([a + n, b + n, b - n, a - n], [from, to, to, from])


## Resplandor elíptico: opaco en el centro y transparente en el borde.
func _halo(r: Rect2, col: Color) -> void:
	var c: Vector2 = r.get_center()
	var none := Color(col, 0.0)
	for i in 16:
		var a: Vector2 = c + Vector2.from_angle(TAU * i / 16.0) * r.size * 0.5
		var b: Vector2 = c + Vector2.from_angle(TAU * (i + 1) / 16.0) * r.size * 0.5
		_add([c, a, b], [col, none, none])


## Cuerpo con volumen: fachada, lateral algo más claro y canto de luna.
func _block(x: float, w: float, top: float, bottom: float) -> void:
	_quad(Vector2(x, top), Vector2(x + w, top), Vector2(x + w, bottom), Vector2(x, bottom))
	if plane == Depth.NEAR:
		_moon_edge(Vector2(x, top), Vector2(x + w, top), 0.7)
		return
	var side: float = w * 0.24
	_quad(Vector2(x + w - side, top), Vector2(x + w, top), Vector2(x + w, bottom), Vector2(x + w - side, bottom), 0.018)
	_moon_edge(Vector2(x + w, top), Vector2(x + w, minf(bottom, top + 170.0)), 1.0)


## Canto iluminado: más vivo cerca de la luna y perdido hacia abajo.
func _moon_edge(a: Vector2, b: Vector2, k: float) -> void:
	var fall: float = exp(-absf(b.x - moon_x) / 620.0)
	var c := Color(0.56, 0.70, 0.77, edge_light * k * fall)
	var fade := Color(c.r, c.g, c.b, 0.0 if a.x == b.x else c.a)
	_stroke(a, b, c, fade, 1.5)


func _spire(x: float, y: float, half: float, height: float) -> void:
	_tri(Vector2(x - half, y + 1.0), Vector2(x, y - height), Vector2(x + half, y + 1.0))


func _deco_tower(x: float, w: float, roof: float) -> void:
	var step_h: float = w * _rng.randf_range(0.20, 0.32)
	var y: float = roof
	for f: float in [0.76, 0.52, 0.30]:
		_block(x + w * (1.0 - f) * 0.5, w * f, y - step_h, y + 1.0)
		y -= step_h
	_spire(x + w * 0.5, y, w * 0.045, w * _rng.randf_range(0.6, 1.0))


func _gothic_tower(x: float, w: float, roof: float) -> void:
	var peak: float = w * _rng.randf_range(0.55, 0.85)
	_tri(Vector2(x + w * 0.12, roof + 1.0), Vector2(x + w * 0.5, roof - peak), Vector2(x + w * 0.88, roof + 1.0))
	_spire(x + w * 0.5, roof - peak * 0.86, w * 0.022, w * 0.40)
	for px: float in [0.05, 0.95]:
		var cx: float = x + w * px
		_quad(Vector2(cx - w * 0.05, roof - w * 0.16), Vector2(cx + w * 0.05, roof - w * 0.16), Vector2(cx + w * 0.05, roof + 4.0), Vector2(cx - w * 0.05, roof + 4.0))
		_spire(cx, roof - w * 0.16, w * 0.06, w * 0.26)


func _water_tank(x: float, w: float, roof: float) -> void:
	_parapet(x, w, roof)
	var tw: float = clampf(w * 0.26, 14.0, 46.0)
	var cx: float = x + w * _rng.randf_range(0.28, 0.70)
	var legs: float = tw * 0.55
	var body: float = tw * 0.95
	for lx: float in [-0.40, 0.0, 0.40]:
		_stroke(Vector2(cx + tw * lx, roof - legs - 1.0), Vector2(cx + tw * lx * 1.15, roof), _tone(roof), _tone(roof), maxf(1.5, tw * 0.07))
	_block(cx - tw * 0.5, tw, roof - legs - body, roof - legs)
	_tri(Vector2(cx - tw * 0.58, roof - legs - body + 1.0), Vector2(cx, roof - legs - body - tw * 0.42), Vector2(cx + tw * 0.58, roof - legs - body + 1.0))


func _mansard(x: float, w: float, roof: float) -> void:
	var h: float = w * _rng.randf_range(0.24, 0.36)
	_quad(Vector2(x + w * 0.16, roof - h), Vector2(x + w * 0.84, roof - h), Vector2(x + w, roof + 1.0), Vector2(x, roof + 1.0))
	_moon_edge(Vector2(x + w * 0.16, roof - h), Vector2(x + w * 0.84, roof - h), 0.8)
	for f: float in [0.26, 0.68]:
		_block(x + w * f, w * 0.07, roof - h - w * 0.13, roof - h + 2.0)


func _parapet(x: float, w: float, roof: float) -> void:
	_block(x - 3.0, w + 6.0, roof - 5.0, roof + 4.0)
	if _rng.randf() < 0.5:
		var ax: float = x + w * _rng.randf_range(0.15, 0.85)
		var ah: float = _rng.randf_range(0.35, 0.75) * w
		_stroke(Vector2(ax, roof), Vector2(ax, roof - ah), _tone(roof), _tone(roof), 2.0)
		for f: float in [0.55, 0.78]:
			_stroke(Vector2(ax - 7.0 * (1.2 - f), roof - ah * f), Vector2(ax + 7.0 * (1.2 - f), roof - ah * f), _tone(roof), _tone(roof), 1.5)


func _plant_room(x: float, w: float, roof: float) -> void:
	_parapet(x, w, roof)
	var f: float = _rng.randf_range(0.10, 0.45)
	_block(x + w * f, w * 0.42, roof - w * 0.20, roof)
	_block(x + w * (f + 0.10), w * 0.10, roof - w * 0.34, roof - w * 0.18)


func _pilasters(x: float, w: float, roof: float) -> void:
	var n: int = maxi(2, int(w / 26.0))
	for i in range(1, n):
		var px: float = x + w * float(i) / float(n)
		var dark: Color = _tone(roof).darkened(0.30)
		dark.a = 0.55
		_stroke(Vector2(px, roof + 12.0), Vector2(px, roof + 260.0), dark, Color(dark, 0.0), 2.0)


## Ventanas agrupadas: una planta de oficinas, una escalera, un par de pisos
## contiguos… siempre en racimos con la misma luz y casi nunca sueltas.
func _windows(x: float, w: float, roof: float) -> void:
	var cell := Vector2(7.0, 13.0)
	var cols: int = int((w - 16.0) / cell.x)
	var rows: int = int((size.y * 0.86 - roof - 26.0) / cell.y)
	if cols < 4 or rows < 6:
		return
	for g in _rng.randi_range(1, 3):
		var stair: bool = _rng.randf() < 0.28
		var gw: int = 1 if stair else mini(_rng.randi_range(3, 9), cols)
		var gh: int = mini(_rng.randi_range(6, 12) if stair else _rng.randi_range(1, 3), rows)
		var c0: int = _rng.randi_range(0, cols - gw)
		var r0: int = _rng.randi_range(0, rows - gh)
		var light: Color = COOL if _rng.randf() < 0.22 else WARM
		var level: float = _rng.randf_range(0.13, 0.32)
		var origin := Vector2(x + 9.0 + c0 * cell.x, roof + 24.0 + r0 * cell.y)
		var extent := Vector2(gw, gh) * cell
		var halo := Rect2(origin, extent).grow(maxf(26.0, extent.x * 0.35))
		_halo(halo, Color(light.r, light.g, light.b, level * 0.16))
		for row in gh:
			for col in gw:
				if not stair and _rng.randf() < 0.24:
					continue
				var a: float = level * _rng.randf_range(0.55, 1.0)
				_box(Rect2(origin + Vector2(col, row) * cell, Vector2(4.0, 7.0)), Color(light.r, light.g, light.b, a))


## Primer plano: como mucho media planta encendida tras las persianas.
func _lit_floor(x: float, w: float, roof: float) -> void:
	var y: float = roof + _rng.randf_range(34.0, 80.0)
	var from: float = x + w * _rng.randf_range(0.12, 0.40)
	var n: int = _rng.randi_range(2, 4)
	_halo(Rect2(from - 30.0, y - 24.0, n * 17.0 + 60.0, 62.0), Color(WARM.r, WARM.g, WARM.b, 0.045))
	for i in n:
		var a: float = _rng.randf_range(0.12, 0.24)
		_box(Rect2(from + i * 17.0, y, 11.0, 15.0), Color(WARM.r, WARM.g, WARM.b, a))
		for s in 3:
			_box(Rect2(from + i * 17.0, y + 3.0 + s * 4.0, 11.0, 1.0), Color(0.02, 0.03, 0.04, 0.55))
