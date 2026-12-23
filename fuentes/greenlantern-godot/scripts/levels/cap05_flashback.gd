extends CanvasLayer
## Prólogo del Capítulo 5: seis planos (2007-2012) a pantalla completa, por debajo del HUD, para
## que las frases de Hal se lean encima. `cap05.gd` marca los tiempos con `mostrar(i)`,
## `a_negro()` y `cerrar(dur)`.
##
## Cada plano es una `Toma`: capas con su profundidad que se separan al avanzar la cámara.
## Fondos: `assets/art/flashback/` (`herramientas/flashback_fondos.py`).
##
## Ilustraciones a mano (docs/ENCARGOS_FLASHBACK_CAP5.md): basta con dejar el PNG en `ARTE`.
##   <año>.png           · plano completo: sustituye a todo el montaje
##   <año>_<figura>.png  · una figura recortada: sustituye solo a ese personaje (tabla `FIGURAS`)

const FONDOS := "res://assets/art/flashback/"
const ARTE := "res://assets/art/flashback/arte/"
const CONSTRUCTOS := "res://assets/art/constructos/"
const ANOS: Array[String] = ["2007", "2008", "2009", "2010", "2011", "2012"]
const DURACION := 7.0              # el travelling dura más que el plano: nunca se ve pararse

## Recuadro de cada figura ilustrada, desde el centro del plano (la imagen se encaja sin
## deformarse, apoyada abajo), y punto de la imagen (0..1) del que nace su luz: el anillo o los pies.
const FIGURAS := {
	"2007_hal": [Rect2(-120, -330, 560, 680), Vector2(0.62, 0.05)],
	"2008_kilowog": [Rect2(-820, -330, 780, 680), Vector2(0.8, 0.2)],
	"2008_hal": [Rect2(180, -90, 440, 440), Vector2(0.5, 0.1)],
	"2009_sinestro": [Rect2(-60, -380, 760, 400), Vector2(0.06, 0.62)],
	"2009_hal": [Rect2(-560, -110, 900, 460), Vector2(0.06, 0.7)],
	"2010_hal": [Rect2(-380, -230, 460, 560), Vector2(0.6, 0.04)],
	"2010_civiles": [Rect2(130, -60, 800, 380), Vector2(0.5, 0.5)],
	"2011_cuerpo": [Rect2(-900, -330, 1800, 680), Vector2(0.5, 0.1)],
	"2012_hal": [Rect2(-520, -400, 640, 760), Vector2(0.7, 0.55)],
}

## Poses propias del prólogo (mismas claves que `Hal.POSES`).
const POSES := {
	"alza_anillo": {"lean": -0.06, "head": -0.34, "l_sh": -0.3, "l_el": 0.42, "r_sh": 2.98, "r_el": 0.14, "l_hip": -0.3, "l_knee": 0.12, "r_hip": 0.34, "r_knee": 0.16, "drop": 3.0},
	"martillazo": {"lean": 0.3, "head": -0.16, "l_sh": 1.5, "l_el": 0.45, "r_sh": 1.85, "r_el": 0.1, "l_hip": -0.5, "l_knee": 0.28, "r_hip": 0.62, "r_knee": 0.5, "drop": 10.0},
	"aguanta": {"lean": 0.34, "head": -0.42, "l_sh": 2.0, "l_el": 0.85, "r_sh": 2.35, "r_el": 0.5, "l_hip": 1.32, "l_knee": 1.62, "r_hip": -0.12, "r_knee": 1.5, "drop": -2.0},
	"vuelo_firme": {"lean": -0.12, "head": -0.62, "l_sh": -0.34, "l_el": 0.3, "r_sh": 0.32, "r_el": 0.5, "l_hip": -0.02, "l_knee": 0.1, "r_hip": 0.2, "r_knee": 0.62, "drop": 0.0},
	"vuelo_punta": {"lean": 0.1, "head": -0.8, "l_sh": -0.62, "l_el": 0.5, "r_sh": 2.86, "r_el": 0.12, "l_hip": -0.26, "l_knee": 0.5, "r_hip": 0.1, "r_knee": 0.16, "drop": 0.0},
	"sostiene": {"lean": -0.1, "head": -0.1, "l_sh": 1.2, "l_el": 0.28, "r_sh": 2.92, "r_el": 0.16, "l_hip": -0.42, "l_knee": 0.4, "r_hip": 0.46, "r_knee": 0.5, "drop": 8.0},
	"corre": {"lean": 0.34, "head": -0.18, "l_sh": -0.75, "l_el": 1.25, "r_sh": 0.85, "r_el": 1.45, "l_hip": -0.62, "l_knee": 0.75, "r_hip": 0.8, "r_knee": 0.62, "drop": 0.0},
	"corre_b": {"lean": 0.42, "head": -0.28, "l_sh": 0.9, "l_el": 1.5, "r_sh": -0.6, "r_el": 1.0, "l_hip": 0.92, "l_knee": 0.95, "r_hip": -0.5, "r_knee": 0.5, "drop": 0.0},
	"ayuda": {"lean": 0.16, "head": 0.06, "l_sh": 0.95, "l_el": 0.7, "r_sh": 1.25, "r_el": 0.55, "l_hip": -0.3, "l_knee": 0.3, "r_hip": 0.35, "r_knee": 0.25, "drop": 2.0},
	"mira_arriba": {"lean": -0.14, "head": -0.4, "l_sh": 0.25, "l_el": 0.5, "r_sh": 2.0, "r_el": 1.35, "l_hip": -0.2, "l_knee": 0.1, "r_hip": 0.22, "r_knee": 0.16, "drop": 0.0},
	"al_pecho": {"lean": 0.02, "head": -0.14, "l_sh": -0.2, "l_el": 0.4, "r_sh": 0.28, "r_el": 2.05, "l_hip": -0.16, "l_knee": 0.36, "r_hip": 0.16, "r_knee": 0.5, "drop": 0.0},
	# 2011: de pie o flotando sin colgar, con el peso en una pierna
	"gnort_2011": {"lean": -0.03, "head": -0.04, "l_sh": -0.16, "l_el": 0.42, "r_sh": 0.5, "r_el": 1.75, "l_hip": -0.1, "l_knee": 0.02, "r_hip": 0.12, "r_knee": 0.06, "drop": 0.0},
	"kilowog_2011": {"lean": -0.03, "head": -0.02, "l_sh": -0.3, "l_el": 1.0, "r_sh": -0.62, "r_el": 1.25, "l_hip": -0.16, "l_knee": 0.02, "r_hip": 0.18, "r_knee": 0.06, "drop": 0.0},
	"tomar_2011": {"lean": -0.02, "head": -0.04, "l_sh": -0.42, "l_el": 0.7, "r_sh": -0.24, "r_el": 0.62, "l_hip": -0.05, "l_knee": 0.08, "r_hip": 0.2, "r_knee": 0.42, "drop": 0.0},
	"katma_2011": {"lean": -0.03, "head": -0.04, "l_sh": -0.4, "l_el": 1.15, "r_sh": 0.34, "r_el": 1.9, "l_hip": -0.05, "l_knee": 0.06, "r_hip": 0.26, "r_knee": 0.52, "drop": 0.0},
	"chp_2011": {"lean": 0.05, "head": -0.04, "l_sh": -0.1, "l_el": 0.45, "r_sh": 0.4, "r_el": 0.9, "l_hip": -0.12, "l_knee": 0.4, "r_hip": 0.24, "r_knee": 0.62, "drop": 0.0},
	"vigila": {"lean": 0.02, "head": -0.12, "l_sh": -0.26, "l_el": 0.42, "r_sh": 0.24, "r_el": 0.36, "l_hip": -0.1, "l_knee": 0.22, "r_hip": 0.2, "r_knee": 0.7, "drop": 0.0},
}

const VERDE := Color(0.3, 1.0, 0.52)

var actual: int = -1
var _negro: ColorRect               # fondo: tapa el nivel
var _velo: ColorRect                # delante de los planos: el negro del cambio
var _paso: Tween
var _escena: Toma = null
var _ano: Label
var _letra: FontVariation
var _ruido: Texture2D
var _bajo: bool = false          # perfil de rendimiento bajo: sin bruma y con menos chispas


func _ready() -> void:
	layer = 8
	_bajo = Game.perf() >= 2
	_ruido = load(FONDOS + "ruido.png")
	_negro = ColorRect.new()
	_negro.color = Color.BLACK
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_negro)
	_velo = ColorRect.new()
	_velo.color = Color.BLACK
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)
	_letra = FontVariation.new()
	_letra.base_font = load("res://fonts/Inter-Regular.otf")
	_ano = UI.label("", 104, Color(0.93, 1.0, 0.96))
	_ano.add_theme_font_override("font", _letra)
	_ano.add_theme_color_override("font_shadow_color", Color(0.0, 0.03, 0.02, 0.55))
	_ano.add_theme_constant_override("shadow_offset_y", 2)
	_ano.add_theme_constant_override("shadow_outline_size", 14)
	_ano.position = Vector2(132, 142)     # bajo la franja de cine (110), fuera de toda figura
	_ano.modulate.a = 0.0
	_ano.z_index = 100
	add_child(_ano)


## Pasa al plano `i` por un negro breve. No se funden las figuras: están hechas de piezas y, a
## medio alfa, se verían unas a través de otras.
func mostrar(i: int) -> void:
	actual = i
	var habia: bool = is_instance_valid(_escena)
	_escena = Toma.new()
	_escena.vp = get_viewport().get_visible_rect().size
	_escena.position = _escena.vp * 0.5
	_escena.visible = false
	add_child(_escena)
	if not _ilustracion(ANOS[i]):
		_monta(i)
	_vineta()
	move_child(_velo, -1)
	move_child(_ano, -1)
	_nuevo_paso()
	_paso.tween_property(_velo, "color:a", 1.0, 0.3 if habia else 0.02)
	_paso.parallel().tween_property(_ano, "modulate:a", 0.0, 0.22 if habia else 0.02)
	_paso.tween_callback(_cambia)
	_paso.tween_property(_velo, "color:a", 0.0, 0.5)
	_paso.parallel().tween_property(_ano, "modulate:a", 1.0, 0.7).set_delay(0.1)
	# las cifras se separan despacio, como un rótulo de cine
	_paso.parallel().tween_method(func(k: float) -> void: _letra.spacing_glyph = int(k), 6.0, 20.0, 3.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Con la pantalla en negro: fuera el plano viejo, dentro el nuevo.
func _cambia() -> void:
	for n: Node in get_children():
		if n is Toma and n != _escena:
			n.queue_free()
	_escena.visible = true
	_ano.text = ANOS[actual]


func _nuevo_paso() -> void:
	if _paso != null:
		_paso.kill()
	_paso = create_tween()


## Apaga el último plano y deja el negro para el cartel de título.
func a_negro() -> void:
	_nuevo_paso()
	_paso.tween_property(_velo, "color:a", 1.0, 0.8)
	_paso.parallel().tween_property(_ano, "modulate:a", 0.0, 0.5)


## Cierra el prólogo: negro (si no lo estaba ya) y se abre sobre el nivel.
func cerrar(dur: float = 1.0) -> void:
	actual = -1
	_nuevo_paso()
	var tapa: float = dur * 0.25 * (1.0 - _velo.color.a)
	_paso.tween_property(_velo, "color:a", 1.0, tapa)
	_paso.parallel().tween_property(_ano, "modulate:a", 0.0, tapa)
	_paso.tween_callback(func() -> void:
		_negro.visible = false
		# al saltar el prólogo se encadenan los planos sin pasar por `_cambia`: fuera todos
		for n: Node in get_children():
			if n is Toma:
				(n as Toma).visible = false)
	_paso.tween_property(_velo, "color:a", 0.0, dur - tapa)
	_paso.tween_callback(queue_free)


# ---------------------------------------------------------------- piezas del montaje

## Ilustración completa del año, si existe.
func _ilustracion(ano: String) -> bool:
	if not ResourceLoader.exists(ARTE + ano + ".png"):
		return false
	_cielo(_escena.capa(0.6), ARTE + ano + ".png")
	return true


## Imagen que cubre toda la pantalla, con margen para el travelling.
func _cielo(p: Node2D, ruta: String, tono := Color.WHITE, x: float = 0.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ruta)
	var t: Vector2 = s.texture.get_size()
	var k: float = maxf((_escena.vp.x + 60.0 + absf(x) * 2.0) / t.x, (_escena.vp.y + 60.0) / t.y)
	s.scale = Vector2(k, k)
	s.position.x = x
	s.modulate = tono
	p.add_child(s)
	return s


## Tira de paisaje a lo ancho: `y` es su borde superior.
func _tira(p: Node2D, ruta: String, y: float, tono := Color.WHITE, x: float = 0.0, esc: float = 1.0, espejo: bool = false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ruta)
	var k: float = maxf(esc, (_escena.vp.x + 80.0 + absf(x) * 2.0) / s.texture.get_width())
	s.scale = Vector2(k, k)
	s.position = Vector2(x, y + s.texture.get_height() * k * 0.5)
	s.flip_h = espejo
	s.modulate = tono
	p.add_child(s)
	return s


func _imagen(p: Node2D, ruta: String, pos: Vector2, ancho: float, tono := Color.WHITE, giro: float = 0.0, suma: bool = false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ruta)
	s.scale = Vector2.ONE * (ancho / s.texture.get_width())
	s.position = pos
	s.rotation = giro
	s.modulate = tono
	if suma:
		s.material = _aditivo()
	p.add_child(s)
	return s


func _aditivo() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _sombreado(ruta: String, valores: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(ruta)
	if not valores.has("tono") or valores.has("viento"):
		m.set_shader_parameter("ruido", _ruido)
	for k: String in valores:
		m.set_shader_parameter(k, valores[k])
	return m


## Resplandor difuso que respira.
func _brillo(p: Node2D, pos: Vector2, radio: Vector2, col: Color, pulso: float = 0.08) -> Sprite2D:
	var s: Sprite2D = _imagen(p, "res://assets/art/glow.png", pos, radio.x * 2.0, col, 0.0, true)
	s.scale.y = radio.y * 2.0 / s.texture.get_height()
	if pulso > 0.0:
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", col.a * (1.0 - pulso), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", col.a, 1.1).set_trans(Tween.TRANS_SINE)
	return s


func _bruma(p: Node2D, y: float, alto: float, tono: Color, viento := Vector2(0.012, 0.0), corte: float = 0.3) -> void:
	if _bajo:
		return
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(_escena.vp.x + 200.0, alto)
	r.position = Vector2(-r.size.x * 0.5, y)
	r.material = _sombreado("res://shaders/bruma.gdshader", {"tono": tono, "viento": viento, "corte": corte})
	p.add_child(r)


## Haz de energía desde `origen` hacia `hasta`.
func _haz(p: Node2D, origen: Vector2, hasta: Vector2, ancho: float, valores: Dictionary = {}) -> ColorRect:
	var v: Vector2 = hasta - origen
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(ancho, v.length())
	r.pivot_offset = Vector2(ancho * 0.5, r.size.y)
	r.position = origen - r.pivot_offset
	r.rotation = v.angle() + PI * 0.5
	r.material = _sombreado("res://shaders/haz_energia.gdshader", valores)
	p.add_child(r)
	return r


## Motas (chispas del anillo, polvo, brasas): `dir` marca hacia dónde van.
func _motas(p: Node2D, pos: Vector2, zona: Vector2, dir: Vector2, cuantas: int, col: Color, tam := Vector2(0.02, 0.06), vida: float = 2.4, suma: bool = true) -> void:
	var c := CPUParticles2D.new()
	c.position = pos
	c.amount = maxi(4, cuantas / 3 if _bajo else cuantas)
	c.lifetime = vida
	c.preprocess = vida
	c.texture = load("res://assets/art/glow.png")
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = zona
	c.direction = dir.normalized()
	c.spread = 14.0
	c.gravity = Vector2.ZERO
	c.initial_velocity_min = dir.length() * 0.45
	c.initial_velocity_max = dir.length()
	c.scale_amount_min = tam.x
	c.scale_amount_max = tam.y
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 0.0))
	g.add_point(0.2, col)
	g.add_point(0.6, Color(col, col.a * 0.7))
	c.color_ramp = g
	if suma:
		c.material = _aditivo()
	p.add_child(c)


## Estela de vuelo: cintas que nacen en los pies y se curvan hacia atrás hasta salir de cuadro.
## `cola` y `comba` son relativos a los pies.
func _estela(p: Node2D, pies: Vector2, cola: Vector2, comba: Vector2, ancho: float, semilla: float) -> void:
	for j in 3:
		var l := Line2D.new()
		var k: float = [1.0, 0.46, 0.3][j]
		l.width = ancho * k
		l.texture = _ruido             # solo para que el Line2D dé coordenadas UV
		l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		var curva := Curve.new()
		curva.add_point(Vector2(0.0, 0.16))
		curva.add_point(Vector2(0.16, 0.55))
		curva.add_point(Vector2(1.0, 1.0))
		l.width_curve = curva
		var g := Gradient.new()
		var col: Color = [Color(0.12, 0.8, 0.4, 0.75), Color(0.3, 1.0, 0.55, 0.95), Color(0.5, 1.0, 0.7, 0.7)][j]
		g.set_color(0, col)
		g.set_color(1, Color(col, 0.0))
		g.add_point(0.5, Color(col, col.a * 0.5))
		l.gradient = g
		l.material = _sombreado("res://shaders/cinta_energia.gdshader", {"semilla": semilla + j * 0.31, "correr": 0.55 + 0.2 * j})
		p.add_child(l)
		var o := Ondula.new()
		o.linea = l
		o.a = pies
		o.b = pies + comba + Vector2(0, [0.0, 26.0, -34.0][j])
		o.c = pies + cola + Vector2(0, [0.0, 90.0, -80.0][j])
		o.fase = semilla * 9.0 + j * 1.7
		p.add_child(o)
	_brillo(p, pies, Vector2(ancho, ancho) * 0.55, Color(0.55, 1.0, 0.72, 0.6), 0.2)


## Personaje del reparto. Devuelve el punto del que nace su luz (articulación `luz`).
## Con ilustración en `ARTE`, la imagen ocupa su sitio.
func _figura(p: Node2D, ranura: String, kind: String, pos: Vector2, pose: Dictionary, esc: float, op: Dictionary = {}) -> Vector2:
	if FIGURAS.has(ranura) and ResourceLoader.exists(ARTE + ranura + ".png"):
		return _figura_png(p, ranura)
	var r: HalRig
	if kind == "hal":
		r = HalRig.new()
		r.suited = true
		r.wears_ring = true
	else:
		r = LanternRig.new().setup(kind)
		(r as LanternRig).flota = false   # aquí se coloca a mano
	r.cull_offscreen = false
	r.facing = int(op.get("mira", 1))
	r.expresion = String(op.get("cara", ""))
	r.size_mul = float(op.get("talla", 1.0))
	p.add_child(r)
	r.position = pos
	r.scale = Vector2(esc, esc)
	r.modulate = op.get("tono", Color.WHITE)
	r.root_rot = float(op.get("giro", 0.0))
	r.set_pose(pose, 100.0)
	r.snap_pose()
	r._compute_joints()
	if op.has("lejos"):
		var k: float = op["lejos"]
		r.material = _sombreado("res://shaders/lejania.gdshader", {"lejos": k, "desenfoque": k * 2.6, "aire": op.get("aire", Color(0.05, 0.27, 0.19))})
		r.aura = 1.0 - minf(k * 2.0, 1.0)      # el halo del anillo no compite con el del primer plano
	if bool(op.get("flota", false)):
		var tw := r.create_tween().set_loops()
		var d: float = 1.5 + fposmod(pos.x * 0.013, 0.7)
		tw.tween_property(r, "position:y", pos.y - 9.0, d).set_trans(Tween.TRANS_SINE)
		tw.tween_property(r, "position:y", pos.y + 5.0, d).set_trans(Tween.TRANS_SINE)
	return r.position + r.body_xf * (r.J[String(op.get("luz", "r_hand"))] as Vector2) * esc


func _figura_png(p: Node2D, ranura: String) -> Vector2:
	var caja: Rect2 = FIGURAS[ranura][0]
	var s := Sprite2D.new()
	s.texture = load(ARTE + ranura + ".png")
	var t: Vector2 = s.texture.get_size()
	var k: float = minf(caja.size.x / t.x, caja.size.y / t.y)
	var esquina := Vector2(caja.get_center().x - t.x * k * 0.5, caja.end.y - t.y * k)
	s.centered = false
	s.position = esquina
	s.scale = Vector2(k, k)
	p.add_child(s)
	return esquina + (FIGURAS[ranura][1] as Vector2) * t * k


## Civil a contraluz: solo la silueta, más clara cuanto más lejos (`luz` 0..1: humo de por medio).
func _silueta(p: Node2D, pos: Vector2, pose: Dictionary, esc: float, luz: float, op: Dictionary = {}) -> void:
	var r: LanternRig = LanternRig.new().setup("civil")
	r.flota = false
	r.cull_offscreen = false
	r.facing = int(op.get("mira", 1))
	r.size_mul = float(op.get("talla", 1.0))
	r.material = _sombreado("res://shaders/silueta.gdshader", {"tono": Color(0.07, 0.045, 0.055).lerp(Color(0.44, 0.22, 0.15), luz)})
	p.add_child(r)
	r.position = pos
	r.scale = Vector2(esc, esc)
	r.set_pose(pose, 100.0)
	r.snap_pose()


## Oscurece los bordes: lleva la mirada al centro y da contraste al rótulo.
func _vineta() -> void:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = _escena.vp
	r.position = -r.size * 0.5
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/atmosfera.gdshader")
	m.set_shader_parameter("vignette", 0.78)
	m.set_shader_parameter("vignette_color", Color(0.0, 0.015, 0.015))
	r.material = m
	_escena.add_child(r)


# ---------------------------------------------------------------- los seis planos

## Coordenadas desde el centro (±960 × ±540). Con las franjas y el diálogo puestos, la acción
## se lee entre y = -430 e y = 320.
func _monta(i: int) -> void:
	match i:
		0: _t2007()
		1: _t2008()
		2: _t2009()
		3: _t2010()
		4: _t2011()
		_: _t2012()


## El anillo elige: desierto de noche, Hal alza el puño y la luz sube.
func _t2007() -> void:
	var e: Toma = _escena
	_cielo(e.capa(0.15), FONDOS + "cielo_2007.webp")
	_tira(e.capa(0.35), FONDOS + "desierto_lejos.webp", -20.0)
	_bruma(e.capa(0.4), 90.0, 260.0, Color(0.42, 0.56, 0.74, 0.5))
	_tira(e.capa(0.6), FONDOS + "desierto_medio.webp", -30.0, Color.WHITE, -260.0)
	_bruma(e.capa(0.7), 130.0, 230.0, Color(0.34, 0.5, 0.62, 0.55), Vector2(-0.016, 0.0))
	var s: Node2D = e.capa(1.0)
	_tira(s, FONDOS + "desierto_suelo.webp", 205.0)
	var tras: Node2D = e.capa(1.0)
	var c: Node2D = e.capa(1.0)
	var mano: Vector2 = _figura(c, "2007_hal", "hal", Vector2(150, 318), POSES["alza_anillo"], 2.7, {"tono": Color(0.8, 0.95, 0.94), "cara": "determinado"})
	_haz(tras, mano, mano + Vector2(0, -900), 620.0, {"alcance": 0.95})
	_brillo(tras, mano, Vector2(460, 460), Color(VERDE, 0.42))
	_brillo(s, Vector2(150, 322), Vector2(620, 74), Color(VERDE, 0.5))      # la luz cae sobre la arena
	_brillo(c, mano, Vector2(74, 74), Color(0.8, 1.0, 0.88, 0.95), 0.16)
	_motas(c, mano + Vector2(0, -170), Vector2(70, 170), Vector2(0, -190), 46, Color(0.6, 1.0, 0.75, 0.9))
	_motas(c, Vector2(150, 290), Vector2(360, 26), Vector2(0, -46), 26, Color(0.45, 1.0, 0.65, 0.6))


## El primer año: Kilowog descarga el martillo y Hal aguanta bajo la cúpula.
func _t2008() -> void:
	var e: Toma = _escena
	_cielo(e.capa(0.15), FONDOS + "espacio.webp", Color(0.85, 1.0, 0.9))
	_brillo(e.capa(0.2), Vector2(60, 20), Vector2(1100, 520), Color(0.1, 0.7, 0.38, 0.3))
	_tira(e.capa(0.4), "res://assets/art/oa_lejos.png", -390.0, Color(0.55, 0.85, 0.72))
	_bruma(e.capa(0.45), 0.0, 420.0, Color(0.16, 0.62, 0.4, 0.55))
	_tira(e.capa(0.65), "res://assets/art/oa_ciudad.png", -250.0, Color(0.34, 0.55, 0.46), 380.0)
	_bruma(e.capa(0.7), 60.0, 340.0, Color(0.1, 0.42, 0.28, 0.7), Vector2(-0.014, 0.0))
	var s: Node2D = e.capa(1.0)
	_tira(s, FONDOS + "desierto_suelo.webp", 210.0, Color(0.42, 0.78, 0.56), 0.0, 1.0, true)
	var c: Node2D = e.capa(1.0)
	var golpe := Vector2(222, -62)       # donde la maza toca la cúpula
	_brillo(s, Vector2(330, 318), Vector2(620, 80), Color(VERDE, 0.5))
	_figura(c, "2008_hal", "hal", Vector2(400, 322), POSES["aguanta"], 2.2, {"mira": -1, "cara": "ira"})
	_figura(c, "2008_kilowog", "kilowog", Vector2(-390, 330), POSES["martillazo"], 2.5)
	_imagen(c, CONSTRUCTOS + "escudo.png", Vector2(380, 130), 690.0, Color(1, 1, 1, 0.92))
	_imagen(c, CONSTRUCTOS + "martillo.png", Vector2(6, -22), 460.0, Color.WHITE, -0.235)
	var imp: Sprite2D = _imagen(c, CONSTRUCTOS + "impacto_golpe.png", golpe, 400.0, Color(1, 1, 1, 0.8), 0.2, true)
	var tw := imp.create_tween()
	tw.tween_property(imp, "scale", imp.scale, 0.9).from(imp.scale * 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_brillo(c, golpe, Vector2(230, 230), Color(0.6, 1.0, 0.76, 0.42), 0.3)
	_motas(c, golpe, Vector2(60, 30), Vector2(150, 190), 26, Color(0.75, 1.0, 0.85, 0.9), Vector2(0.02, 0.06), 1.2)
	_motas(c, Vector2(330, 310), Vector2(420, 16), Vector2(0, -40), 18, Color(0.3, 0.5, 0.4, 0.4), Vector2(0.1, 0.26), 2.6, false)


## Las primeras misiones: Sinestro abre camino, Hal lo sigue.
func _t2009() -> void:
	var e: Toma = _escena
	e.deriva = Vector2(-46, 8)
	_cielo(e.capa(0.1), FONDOS + "espacio.webp", Color(0.95, 1.0, 1.05), -20.0)
	_imagen(e.capa(0.3), FONDOS + "planeta_2009.webp", Vector2(470, 170), 1180.0)
	_brillo(e.capa(0.3), Vector2(110, -140), Vector2(620, 520), Color(0.3, 0.75, 0.85, 0.16), 0.0)
	var lejos: Node2D = e.capa(0.75)
	var fl: Node2D = e.capa(0.75)
	var ps: Vector2 = _figura(fl, "2009_sinestro", "sinestro", Vector2(250, 25), POSES["vuelo_firme"], 1.75, {"giro": 1.02, "luz": "l_foot", "tono": Color(0.86, 0.95, 0.97), "flota": true})
	_estela(lejos, ps, Vector2(-1500, 330), Vector2(-560, -40), 130.0, 0.13)
	var cerca: Node2D = e.capa(1.15)
	var fc: Node2D = e.capa(1.15)
	var ph: Vector2 = _figura(fc, "2009_hal", "hal", Vector2(-150, 330), POSES["vuelo_punta"], 2.7, {"giro": 1.3, "luz": "l_foot", "cara": "determinado", "flota": true})
	_estela(cerca, ph, Vector2(-1100, 420), Vector2(-420, 20), 210.0, 0.57)
	_motas(fc, Vector2(200, 0), Vector2(1100, 480), Vector2(-420, 60), 22, Color(0.7, 1.0, 0.85, 0.6), Vector2(0.015, 0.05), 3.0)


## Para quién es el anillo: Hal sostiene un viaducto mientras la gente sale por debajo.
func _t2010() -> void:
	var e: Toma = _escena
	e.deriva = Vector2(30, 0)
	_cielo(e.capa(0.12), FONDOS + "cielo_2010.webp")
	_tira(e.capa(0.3), FONDOS + "ciudad_lejos.webp", -210.0)
	_bruma(e.capa(0.35), -40.0, 460.0, Color(0.95, 0.58, 0.34, 0.6))
	_tira(e.capa(0.55), FONDOS + "ciudad_cerca.webp", -420.0, Color(0.95, 0.9, 0.9), -120.0)
	_bruma(e.capa(0.6), -20.0, 420.0, Color(0.72, 0.38, 0.26, 0.75), Vector2(-0.015, 0.0))
	_brillo(e.capa(0.6), Vector2(400, 120), Vector2(760, 420), Color(1.0, 0.62, 0.32, 0.45), 0.0)
	var fondo: Node2D = e.capa(0.85)
	var s: Node2D = e.capa(1.0)
	var civiles: bool = not ResourceLoader.exists(ARTE + "2010_civiles.png")
	if civiles:
		_silueta(fondo, Vector2(840, 214), POSES["corre"], 1.05, 0.62)
		_silueta(fondo, Vector2(752, 218), POSES["corre_b"], 1.0, 0.7)
		_silueta(fondo, Vector2(600, 222), POSES["ayuda"], 1.15, 0.52)
		_silueta(fondo, Vector2(662, 222), POSES["corre"], 1.1, 0.52, {"talla": 0.92})
	_tira(s, FONDOS + "escombros_2010.webp", 178.0, Color.WHITE, 60.0)
	_bruma(e.capa(1.0), 110.0, 240.0, Color(0.86, 0.5, 0.32, 0.4), Vector2(0.02, 0.0))
	var tras: Node2D = e.capa(1.0)
	var c: Node2D = e.capa(1.0)
	var losa: Sprite2D = _imagen(tras, FONDOS + "losa_2010.webp", Vector2(40, -190), 1960.0, Color(1.35, 1.25, 1.25), -0.045)
	var mano: Vector2 = _figura(c, "2010_hal", "hal", Vector2(-150, 322), POSES["sostiene"], 2.35, {"tono": Color(0.98, 0.93, 0.9), "cara": "ira"})
	var techo := Vector2(mano.x + 50.0, -204.0)
	_imagen(tras, CONSTRUCTOS + "plataforma.png", techo, 860.0, Color(1, 1, 1, 0.95), -0.045).scale.y *= 0.55
	_haz(tras, mano, techo, 420.0, {"alcance": 1.0, "base": 0.05, "boca": 0.42, "fuerza": 0.95})
	_brillo(tras, techo + Vector2(0, 30), Vector2(640, 170), Color(VERDE, 0.42))
	_brillo(tras, mano, Vector2(300, 300), Color(VERDE, 0.4))
	_brillo(c, mano, Vector2(60, 60), Color(0.8, 1.0, 0.88, 0.95), 0.16)
	if civiles:
		_silueta(c, Vector2(370, 316), POSES["corre"], 1.95, 0.1)
		_silueta(c, Vector2(272, 322), POSES["corre_b"], 1.95, 0.06, {"talla": 0.66})
		_silueta(c, Vector2(610, 312), POSES["mira_arriba"], 1.85, 0.16, {"mira": -1})
	else:
		_figura_png(c, "2010_civiles")
	# el peso se nota: la losa tiembla y suelta polvo
	var tw := losa.create_tween().set_loops()
	tw.tween_property(losa, "position:y", -187.0, 0.07)
	tw.tween_property(losa, "position:y", -190.0, 0.09)
	tw.tween_interval(0.5)
	_motas(c, Vector2(0, -170), Vector2(880, 20), Vector2(0, 190), 30, Color(0.72, 0.48, 0.38, 0.5), Vector2(0.03, 0.12), 2.6, false)
	_motas(c, Vector2(200, 200), Vector2(900, 200), Vector2(60, -70), 34, Color(1.0, 0.6, 0.25, 0.9), Vector2(0.01, 0.035), 3.2)


## Uno más del Cuerpo: la formación ante la Batería Central.
func _t2011() -> void:
	var e: Toma = _escena
	_cielo(e.capa(0.1), FONDOS + "espacio.webp", Color(0.8, 1.0, 0.9))
	var luz: Node2D = e.capa(0.25)
	_haz(luz, Vector2(0, 260), Vector2(0, -760), 1500.0, {"alcance": 1.0, "base": 0.1, "boca": 0.4, "fuerza": 0.5})
	var oa: Node2D = e.capa(0.35)
	_tira(oa, "res://assets/art/oa_lejos.png", -330.0, Color(0.6, 0.95, 0.78))
	var bajo := ColorRect.new()            # en ventanas altas la ciudad sigue bajo el borde de la imagen
	bajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bajo.color = Color8(3, 21, 12)
	bajo.position = Vector2(-e.vp.x, 425.0)
	bajo.size = Vector2(e.vp.x * 2.0, e.vp.y)
	oa.add_child(bajo)
	_brillo(e.capa(0.35), Vector2(0, 40), Vector2(900, 520), Color(VERDE, 0.4))
	_bruma(e.capa(0.4), -20.0, 460.0, Color(0.2, 0.75, 0.46, 0.55))
	_tira(e.capa(0.6), "res://assets/art/oa_ciudad.png", 60.0, Color(0.2, 0.34, 0.28), 420.0)
	_bruma(e.capa(0.65), 120.0, 420.0, Color(0.08, 0.36, 0.23, 0.8), Vector2(-0.014, 0.0))
	if ResourceLoader.exists(ARTE + "2011_cuerpo.png"):
		_figura_png(e.capa(1.0), "2011_cuerpo")
		return
	# Tres planos: Hal, nítido y delante; a media distancia, Kilowog y Ch'p; al fondo, Tomar-Re, Katma y
	# G'nort. Cuanto más atrás, más arriba los pies, más pequeño, más apagado y más niebla (`lejos`).
	# `talla`: la de cada uno en el juego (G'nort y Kilowog son más grandes que sus huesos de base).
	var f2: Node2D = e.capa(0.65)
	_figura(f2, "", "tomar_re", Vector2(-318, 206), POSES["tomar_2011"], 1.8, {"tono": Color(0.72, 0.86, 0.8), "lejos": 0.44, "flota": true})
	_figura(f2, "", "katma", Vector2(262, 206), POSES["katma_2011"], 1.8, {"mira": -1, "tono": Color(0.86, 0.96, 0.92), "lejos": 0.44, "aire": Color(0.13, 0.5, 0.42), "flota": true})
	_nube(f2, Vector2(-318, 214), 250.0)
	_figura(f2, "", "gnort", Vector2(655, 200), POSES["gnort_2011"], 1.85, {"mira": -1, "talla": 1.2, "tono": Color(0.68, 0.82, 0.76), "lejos": 0.48})
	_nube(f2, Vector2(262, 214), 250.0)
	_nube(f2, Vector2(655, 204), 310.0)
	_bruma(e.capa(0.72), 40.0, 300.0, Color(0.09, 0.42, 0.28, 0.55), Vector2(0.013, 0.0))
	var f1: Node2D = e.capa(0.82)
	_figura(f1, "", "kilowog", Vector2(-650, 262), POSES["kilowog_2011"], 1.68, {"talla": 1.45, "tono": Color(0.78, 0.88, 0.83), "lejos": 0.3})
	_figura(f1, "", "chp", Vector2(445, 30), POSES["chp_2011"], 1.2, {"mira": -1, "tono": Color(0.78, 0.88, 0.83), "lejos": 0.32, "flota": true})
	_nube(f1, Vector2(-650, 266), 370.0)
	_bruma(e.capa(0.95), 110.0, 280.0, Color(0.1, 0.46, 0.3, 0.5), Vector2(-0.02, 0.0))
	var f0: Node2D = e.capa(1.15)
	_brillo(f0, Vector2(0, 80), Vector2(420, 460), Color(VERDE, 0.32))
	_figura(f0, "", "hal", Vector2(0, 322), POSES["al_pecho"], 2.65, {"flota": true, "cara": "determinado"})
	_motas(f0, Vector2(0, 160), Vector2(900, 260), Vector2(0, -60), 40, Color(0.55, 1.0, 0.72, 0.8), Vector2(0.012, 0.045), 3.4)


## Jirón de niebla a los pies de una figura: la asienta en la escena (también en el perfil bajo).
func _nube(p: Node2D, pos: Vector2, ancho: float) -> void:
	for k: Array in [[Vector2.ZERO, 1.0, 0.9], [Vector2(-0.34, 8.0), 0.7, 0.5], [Vector2(0.38, 5.0), 0.62, 0.5]]:
		var s: Sprite2D = _imagen(p, "res://assets/art/glow.png", pos + Vector2(k[0].x * ancho, k[0].y), ancho * 1.5 * float(k[1]), Color(0.1, 0.48, 0.31, k[2]))
		s.scale.y *= 0.2


## 2012: solo ante su sector, con el amanecer asomando por el borde del mundo.
func _t2012() -> void:
	var e: Toma = _escena
	e.deriva = Vector2(-20, -14)
	_cielo(e.capa(0.1), FONDOS + "espacio.webp", Color(0.82, 0.92, 1.0)).flip_h = true
	var alba := Vector2(640, 40)
	_brillo(e.capa(0.3), alba, Vector2(900, 620), Color(0.55, 0.9, 1.0, 0.34), 0.0)
	_brillo(e.capa(0.3), alba, Vector2(240, 240), Color(1.0, 0.96, 0.86, 0.95), 0.05)
	_tira(e.capa(0.35), FONDOS + "horizonte_2012.webp", 40.0)
	_brillo(e.capa(0.35), alba + Vector2(0, 8), Vector2(760, 26), Color(0.85, 1.0, 1.0, 0.8), 0.05)
	var c: Node2D = e.capa(1.1)
	_brillo(c, Vector2(-250, 0), Vector2(520, 560), Color(VERDE, 0.26))
	var mano: Vector2 = _figura(c, "2012_hal", "hal", Vector2(-250, 336), POSES["vigila"], 3.3, {"flota": true, "tono": Color(0.93, 1.0, 1.0)})
	_brillo(c, mano, Vector2(90, 90), Color(0.7, 1.0, 0.82, 0.6), 0.2)
	_motas(c, Vector2(0, 100), Vector2(1000, 420), Vector2(-26, -20), 26, Color(0.75, 1.0, 0.9, 0.7), Vector2(0.01, 0.035), 4.0)


# ---------------------------------------------------------------- clases de apoyo

## Un plano: capas que avanzan según su profundidad (0 = infinito, 1 = plano de la acción).
class Toma extends Node2D:
	var vp := Vector2(1920, 1080)
	var deriva := Vector2(-24, 0)
	var t: float = 0.0
	var _capas: Array[Node2D] = []
	var _prof: Array[float] = []

	func capa(prof: float) -> Node2D:
		var n := Node2D.new()
		add_child(n)
		_capas.append(n)
		_prof.append(prof)
		return n

	func _process(delta: float) -> void:
		if not visible:
			return
		t += delta
		var k: float = minf(t / DURACION, 1.0)
		for i in _capas.size():
			_capas[i].scale = Vector2.ONE * (1.0 + 0.07 * _prof[i] * k)
			_capas[i].position = deriva * _prof[i] * (k - 0.5)


## Mueve la cinta de una estela: curva de los pies (`a`) a la cola (`c`) pasando cerca de `b`.
class Ondula extends Node:
	const PUNTOS := 26
	var linea: Line2D
	var a: Vector2
	var b: Vector2
	var c: Vector2
	var fase: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		var pts := PackedVector2Array()
		for i in PUNTOS:
			var k: float = float(i) / float(PUNTOS - 1)
			var p: Vector2 = a.lerp(b, k).lerp(b.lerp(c, k), k)
			p.y += sin(k * 7.0 - _t * 2.6 + fase) * 26.0 * k
			pts.append(p)
		linea.points = pts
