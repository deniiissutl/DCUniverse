class_name UBackdrop
extends Control
## Fondo vivo de un menú: capas con parallax (ratón o deriva lenta si se juega
## con mando o teclado), elementos sueltos (planetas, emblemas), luces
## ambientales aditivas, partículas y velos que protegen la legibilidad del
## texto (más densos a la izquierda, donde va el menú).
##
## Uso:  bd.add_layer(tex, 0.2)  ·  bd.add_layer(tex, 0.6, "floor", 110)
##       bd.add_prop(tex, Vector2(0.8, 0.3), 0.3, 0.35)  ·  bd.add_light(Vector2(0.7, 0.6), 0.5)

## Número de partículas (bájalo en equipos modestos; 0 = sin partículas).
@export var particles: int = 70:
	set(v):
		particles = maxi(0, v)
		_spawn_motes()
## Velo izquierdo: opaco hasta scrim_solid, a medias en scrim_mid y
## transparente en scrim_reach (fracciones del ancho); su opacidad máxima.
@export var scrim_solid: float = 0.24
@export var scrim_mid: float = 0.62
@export var scrim_reach: float = 0.96
@export var scrim_left_alpha: float = 0.9
## Oscurecimiento general del fondo (0..1) y del pie de pantalla.
@export var dim: float = 0.22
@export var scrim_bottom_alpha: float = 0.8
## Recorrido máximo del parallax en píxeles (para una capa de profundidad 1).
@export var parallax_px := Vector2(46, 22)

const MARGIN := 70.0

var _layers: Array = []      # {node, depth, mode, sink}
var _props: Array = []       # {node, center, h, depth, spin, bob}
var _lights: Array = []      # {center, r, col, depth, pulse}
var _motes: Array = []       # {p: Vector2 (0..1), z, ph}
var _fx: Control
var _veil: Control
var _soft: Texture2D
var _par := Vector2.ZERO
var _t: float = 0.0
var _last_mouse_ms: int = -100000


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_soft = gt
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = add
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_veil = Control.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.draw.connect(_draw_veil)
	add_child(_veil)
	_spawn_motes()
	resized.connect(_layout)
	_layout()


## Capa de fondo. mode "cover": cubre toda la pantalla; "floor": a lo ancho y
## apoyada en el borde inferior (sink = píxeles de la textura que quedan por
## debajo del borde). depth 0..1: cuánto se mueve con el parallax.
func add_layer(tex: Texture2D, depth: float, mode: String = "cover", sink: float = 0.0) -> TextureRect:
	var tr := _texrect(tex)
	add_child(tr)
	_keep_fx_on_top()
	_layers.append({"node": tr, "depth": depth, "mode": mode, "sink": sink})
	_layout()
	return tr


## Elemento suelto (planeta, emblema…): centro en fracción de pantalla, alto en
## fracción del alto de pantalla. spin en rad/s; bob = vaivén vertical en px.
func add_prop(tex: Texture2D, center: Vector2, height: float, depth: float, tint: Color = Color.WHITE, spin: float = 0.0, bob: float = 0.0) -> TextureRect:
	var tr := _texrect(tex)
	tr.modulate = tint
	add_child(tr)
	_keep_fx_on_top()
	_props.append({"node": tr, "center": center, "h": height, "depth": depth, "spin": spin, "bob": bob})
	_layout()
	return tr


## Luz ambiental aditiva (centro en fracción de pantalla, radio en fracción del alto).
func add_light(center: Vector2, radius: float, col: Color = Color(-1, 0, 0), depth: float = 0.3, pulse: float = 0.6) -> void:
	var c: Color = UKit.with_alpha(UKit.style().accent, 0.22) if col.r < 0.0 else col
	_lights.append({"center": center, "r": radius, "col": c, "depth": depth, "pulse": pulse})


func _texrect(tex: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _spawn_motes() -> void:
	_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2814
	for i in particles:
		_motes.append({"p": Vector2(rng.randf(), rng.randf()), "z": pow(rng.randf(), 1.6), "ph": rng.randf() * TAU})


func _keep_fx_on_top() -> void:
	if _fx != null:
		move_child(_fx, -1)
		move_child(_veil, -1)


func _layout() -> void:
	var vp: Vector2 = size
	if vp.x < 2.0:
		return
	for L in _layers:
		var tr: TextureRect = L["node"]
		var ts: Vector2 = tr.texture.get_size()
		var k: float
		if L["mode"] == "floor":
			k = maxf(1.0, (vp.x + MARGIN * 2.0) / ts.x)
			tr.set_meta("base", Vector2((vp.x - ts.x * k) * 0.5, vp.y - (ts.y - float(L["sink"])) * k))
		else:
			k = maxf((vp.x + MARGIN * 2.0) / ts.x, (vp.y + MARGIN * 2.0) / ts.y)
			tr.set_meta("base", (vp - ts * k) * 0.5)
		tr.size = ts * k
	for P in _props:
		var tr: TextureRect = P["node"]
		var ts: Vector2 = tr.texture.get_size()
		var h: float = vp.y * float(P["h"])
		tr.size = Vector2(h * ts.x / ts.y, h)
		tr.pivot_offset = tr.size * 0.5
		tr.set_meta("base", Vector2(vp.x, vp.y) * (P["center"] as Vector2) - tr.size * 0.5)
	_apply()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_last_mouse_ms = Time.get_ticks_msec()


func _process(delta: float) -> void:
	_t += delta
	# objetivo del parallax: el puntero si se usa el ratón; si no, deriva lenta
	var target := Vector2(sin(_t * 0.11), sin(_t * 0.083 + 1.3) * 0.6) * 0.55
	if Time.get_ticks_msec() - _last_mouse_ms < 5000 and size.x > 0.0:
		var m: Vector2 = get_local_mouse_position() / size
		target = (m - Vector2(0.5, 0.5)) * 2.0
	_par = _par.lerp(target.clamp(Vector2(-1, -1), Vector2(1, 1)), 1.0 - exp(-delta * 2.2))
	for m in _motes:
		var z: float = m["z"]
		var p: Vector2 = m["p"]
		p.y -= delta * (0.006 + 0.03 * z)
		p.x += delta * 0.004 * sin(_t * 0.6 + float(m["ph"]))
		if p.y < -0.05:
			p.y = 1.05
			p.x = fmod(p.x + 0.37, 1.0)
		m["p"] = p
	_apply()
	_fx.queue_redraw()


func _apply() -> void:
	for L in _layers:
		var tr: TextureRect = L["node"]
		tr.position = (tr.get_meta("base", Vector2.ZERO) as Vector2) - _par * parallax_px * float(L["depth"])
	for P in _props:
		var tr: TextureRect = P["node"]
		tr.position = (tr.get_meta("base", Vector2.ZERO) as Vector2) - _par * parallax_px * float(P["depth"]) + Vector2(0, sin(_t * 0.5) * float(P["bob"]))
		tr.rotation = _t * float(P["spin"])


func _draw() -> void:
	# base continua: ninguna proporción de ventana deja franjas vacías
	var ink: Color = UKit.style().ink
	UKit.draw_vgrad(self, Rect2(Vector2.ZERO, size), ink.darkened(0.3), ink.lightened(0.04))


func _draw_fx() -> void:
	var vp: Vector2 = size
	for L in _lights:
		var a: float = 1.0 - float(L["pulse"]) * 0.5 * (1.0 - sin(_t * 0.7 + float(L["center"].x) * 5.0))
		var r: float = vp.y * float(L["r"])
		var c: Vector2 = vp * (L["center"] as Vector2) - _par * parallax_px * float(L["depth"])
		var col: Color = L["col"]
		_fx.draw_texture_rect(_soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, UKit.with_alpha(col, col.a * a))
	var mc: Color = UKit.style().accent_bright
	for m in _motes:
		var z: float = m["z"]
		var s: float = lerpf(5.0, 22.0, z)
		var tw: float = 0.55 + 0.45 * sin(_t * (1.2 + z) + float(m["ph"]))
		var c: Vector2 = vp * (m["p"] as Vector2) - _par * parallax_px * (0.4 + z * 1.2)
		_fx.draw_texture_rect(_soft, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, UKit.with_alpha(mc, (0.12 + 0.4 * z) * tw))


func _draw_veil() -> void:
	var vp: Vector2 = size
	var ink: Color = UKit.style().ink.darkened(0.45)
	var clear := UKit.with_alpha(ink, 0.0)
	if dim > 0.0:
		_veil.draw_rect(Rect2(Vector2.ZERO, vp), UKit.with_alpha(ink, dim))
	# izquierda: el menú se lee sobre un velo que se disuelve hacia el centro
	var a0 := UKit.with_alpha(ink, scrim_left_alpha)
	var a1 := UKit.with_alpha(ink, scrim_left_alpha * 0.62)
	_veil.draw_rect(Rect2(0, 0, vp.x * scrim_solid, vp.y), a0)
	UKit.draw_hgrad(_veil, Rect2(vp.x * scrim_solid, 0, vp.x * (scrim_mid - scrim_solid), vp.y), a0, a1)
	UKit.draw_hgrad(_veil, Rect2(vp.x * scrim_mid, 0, vp.x * (scrim_reach - scrim_mid), vp.y), a1, clear)
	# arriba, abajo y borde derecho (viñeta)
	UKit.draw_vgrad(_veil, Rect2(0, 0, vp.x, vp.y * 0.22), UKit.with_alpha(ink, 0.55), clear)
	UKit.draw_vgrad(_veil, Rect2(0, vp.y * 0.55, vp.x, vp.y * 0.45), clear, UKit.with_alpha(ink, scrim_bottom_alpha))
	UKit.draw_hgrad(_veil, Rect2(vp.x * 0.86, 0, vp.x * 0.14, vp.y), clear, UKit.with_alpha(ink, 0.5))
