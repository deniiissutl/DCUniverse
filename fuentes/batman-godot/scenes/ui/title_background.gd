class_name TitleBackground
extends Control
## Fondo de la portada, de atrás adelante: cielo y luna · batseñal · ciudad
## lejana · niebla · ciudad media · niebla · tejados cercanos · cornisa con
## Batman · humo · lluvia · viñeta. No sabe nada del menú, salvo los píxeles
## que la viñeta tiene que proteger.

const SKY := preload("res://scenes/shaders/title_sky.gdshader")
const SIGNAL := preload("res://scenes/shaders/title_signal.gdshader")
const MIST := preload("res://scenes/shaders/title_mist.gdshader")
const RIM := preload("res://scenes/shaders/title_rim.gdshader")
const VIGNETTE := preload("res://scenes/shaders/title_vignette.gdshader")

## La luna sigue al borde derecho, fuera de la columna de capítulos.
const MOON_ANCHOR := Vector2(0.955, 0.36)
## La batseñal va en el hueco fijo entre el título y los capítulos: si siguiera
## al ancho, en ultrawide se metería debajo de la lista.
const SIGNAL_X := 836.0
const SIGNAL_Y := 0.135
const SIGNAL_AREA := Vector2(900.0, 0.86)
const LEDGE_ANCHOR := Vector2(0.953, 0.70)
const RAIN_TOP := -140.0

## Destello del relámpago, 0..1 (lo marca la portada junto con el trueno).
var flash: float = 0.0:
	set(value):
		flash = value
		_apply_flash()

var _t: float = 0.0
var _materials: Array[ShaderMaterial] = []
var _mists: Array[ColorRect] = []
var _mist_bands: Array[Vector2] = []
var _planes: Array[TitleSkyline] = []
var _rain: Array[CPUParticles2D] = []
var _sky_mat: ShaderMaterial
var _signal: ColorRect
var _signal_mat: ShaderMaterial
var _rim_mat: ShaderMaterial
var _vignette_mat: ShaderMaterial
var _ledge: TitleLedge
var _drop: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_sky_mat = _shade(SKY)
	_full_rect(_sky_mat)
	_build_signal()
	_add_plane(TitleSkyline.Depth.FAR, Color("#0e141d"), Color("#1c2531"), Vector2(0.40, 0.66), Vector2(44.0, 104.0), 1931, 0.05)
	_add_mist(Vector2(0.44, 0.94), Color(0.125, 0.158, 0.205), 0.78, 0.60, 0.018, 0.0, 1.0)
	_add_plane(TitleSkyline.Depth.MID, Color("#070a10"), Color("#0f151e"), Vector2(0.52, 0.76), Vector2(78.0, 168.0), 412, 0.16)
	_add_mist(Vector2(0.62, 1.04), Color(0.118, 0.146, 0.186), 0.74, 0.52, 0.026, 11.0, 1.3)
	_add_plane(TitleSkyline.Depth.NEAR, Color("#04060a"), Color("#030407"), Vector2(0.80, 0.93), Vector2(130.0, 270.0), 88, 0.20)
	_build_ledge()
	_add_mist(Vector2(0.76, 1.06), Color(0.150, 0.180, 0.220), 0.30, 0.46, 0.045, 29.0, 2.3)
	_build_rain()
	_vignette_mat = _shade(VIGNETTE)
	_full_rect(_vignette_mat)

	resized.connect(_layout)
	_layout()
	GameState.graphics_changed.connect(_on_graphics)
	_on_graphics(GameState.low_gfx())


func _process(delta: float) -> void:
	_t += delta
	# la batseñal respira muy despacio; el viento inclina toda la lluvia a la vez
	_signal_mat.set_shader_parameter("intensity", 0.90 + 0.10 * sin(_t * 0.7) + flash * 0.25)
	var gust: float = sin(_t * 0.31) * 0.6 + sin(_t * 0.83 + 1.7) * 0.4
	for i in _rain.size():
		_rain[i].gravity = Vector2(-90.0 + gust * (110.0 + 50.0 * i), 260.0)


func _shade(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	_materials.append(m)
	return m


func _rect(m: ShaderMaterial) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = m
	add_child(r)
	return r


func _full_rect(m: ShaderMaterial) -> void:
	_rect(m).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_signal() -> void:
	_signal_mat = _shade(SIGNAL)
	_signal_mat.set_shader_parameter("logo", UIKit.logo_texture())
	_signal = _rect(_signal_mat)


## «roofs» = azoteas más alta y más baja (fracción del alto); «widths» en píxeles.
func _add_plane(kind: TitleSkyline.Depth, top: Color, base: Color, roofs: Vector2, widths: Vector2, seed_value: int, edge: float) -> void:
	var p := TitleSkyline.new()
	p.plane = kind
	p.top_color = top
	p.base_color = base
	p.roof_high = roofs.x
	p.roof_low = roofs.y
	p.min_width = widths.x
	p.max_width = widths.y
	p.seed_value = seed_value
	p.edge_light = edge
	add_child(p)
	_planes.append(p)


## «band» = franja vertical que ocupa la niebla, en fracciones del alto.
func _add_mist(band: Vector2, color: Color, density: float, crest: float, drift: float, seed_value: float, detail: float) -> void:
	var m := _shade(MIST)
	m.set_shader_parameter("mist_color", color)
	m.set_shader_parameter("density", density)
	m.set_shader_parameter("crest", crest)
	m.set_shader_parameter("drift", drift)
	m.set_shader_parameter("seed", seed_value)
	m.set_shader_parameter("detail", detail)
	_mists.append(_rect(m))
	_mist_bands.append(band)


func _build_ledge() -> void:
	var group := CanvasGroup.new()
	group.fit_margin = 12.0
	group.clear_margin = 12.0
	_rim_mat = _shade(RIM)
	group.material = _rim_mat
	add_child(group)
	_ledge = TitleLedge.new()
	group.add_child(_ledge)


## Tres cortinas: lejana (fina, lenta y apagada), media y unas pocas gotas
## cercanas, largas y desenfocadas. La opacidad varía gota a gota.
func _build_rain() -> void:
	var tint := Color(0.66, 0.75, 0.86)
	_add_rain(620, Vector2(0.30, 0.62), Vector2(1000.0, 1350.0), 2.5, Color(tint, 0.34))
	_add_rain(340, Vector2(0.70, 1.25), Vector2(1500.0, 2050.0), 3.5, Color(tint, 0.44))
	_add_rain(46, Vector2(1.70, 2.80), Vector2(2300.0, 2900.0), 5.0, Color(tint, 0.17))


func _add_rain(amount: int, scales: Vector2, speeds: Vector2, spread: float, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.amount = int(amount * clampf(get_viewport_rect().size.x / 1920.0, 1.0, 2.0))
	p.texture = _drop_texture()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(-0.13, 1.0)
	p.spread = spread
	p.initial_velocity_min = speeds.x
	p.initial_velocity_max = speeds.y
	p.scale_amount_min = scales.x
	p.scale_amount_max = scales.y
	p.particle_flag_align_y = true
	p.lifetime_randomness = 0.0
	p.preprocess = 2.0
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.25))
	ramp.set_color(1, Color(1, 1, 1, 1.0))
	p.color_initial_ramp = ramp
	add_child(p)
	_rain.append(p)


## Trazo de lluvia con los dos extremos difuminados: a escala grande, el corte
## recto de FX.streak_texture se veía como un palito.
func _drop_texture() -> GradientTexture2D:
	if _drop == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.72, Color(1, 1, 1, 1))
		_drop = GradientTexture2D.new()
		_drop.gradient = g
		_drop.width = 2
		_drop.height = 46
		_drop.fill_from = Vector2(0.0, 0.0)
		_drop.fill_to = Vector2(0.0, 1.0)
	return _drop


func _layout() -> void:
	var s: Vector2 = size
	if s.x < 1.0 or s.y < 1.0:
		return
	var moon: Vector2 = s * MOON_ANCHOR
	for m in [_sky_mat, _rim_mat, _vignette_mat]:
		(m as ShaderMaterial).set_shader_parameter("view_size", s)
	_sky_mat.set_shader_parameter("moon_pos", moon)
	_sky_mat.set_shader_parameter("moon_radius", s.y * 0.047)
	_rim_mat.set_shader_parameter("moon_pos", moon)

	var area := Vector2(SIGNAL_AREA.x, s.y * SIGNAL_AREA.y)
	_signal.position = Vector2(SIGNAL_X - area.x * 0.5, 0.0)
	_signal.size = area
	_signal_mat.set_shader_parameter("area", area)
	_signal_mat.set_shader_parameter("spot_pos", Vector2(area.x * 0.5, s.y * SIGNAL_Y))
	_signal_mat.set_shader_parameter("source_pos", Vector2(area.x * 0.5 + 118.0, s.y * 0.80))

	for p in _planes:
		p.moon_x = moon.x
		p.queue_redraw()
	for i in _mists.size():
		var band: Vector2 = _mist_bands[i] * s.y
		_mists[i].position = Vector2(0.0, band.x)
		_mists[i].size = Vector2(s.x, band.y - band.x)
		(_mists[i].material as ShaderMaterial).set_shader_parameter("area", _mists[i].size)
	_ledge.place((s * LEDGE_ANCHOR).round(), s)
	for p in _rain:
		# margen a la derecha: el viento empuja la lluvia hacia la izquierda
		p.position = Vector2(s.x * 0.5 + 140.0, RAIN_TOP)
		p.emission_rect_extents = Vector2(s.x * 0.5 + 320.0, 60.0)
		p.lifetime = (s.y - RAIN_TOP + 80.0) / p.initial_velocity_min


func _apply_flash() -> void:
	if _sky_mat == null:
		return
	_sky_mat.set_shader_parameter("flash", flash)
	_rim_mat.set_shader_parameter("flash", flash)
	for r in _mists:
		(r.material as ShaderMaterial).set_shader_parameter("flash", flash)
	# el relámpago ilumina más cuanto más lejos está el plano
	for i in _planes.size():
		var k: float = 1.0 + flash * [0.9, 0.35, 0.0][i]
		_planes[i].modulate = Color(k, k, k * (1.0 + flash * 0.05))


## Medio: menos octavas de ruido. Aula: además sin capas de niebla (overdraw).
func _on_graphics(low: bool) -> void:
	for m in _materials:
		if m.shader != RIM and m.shader != VIGNETTE:
			m.set_shader_parameter("lite", low)
	for r in _mists:
		r.visible = not GameState.aula_gfx()
