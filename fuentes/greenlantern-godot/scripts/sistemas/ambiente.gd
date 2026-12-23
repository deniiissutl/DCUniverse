class_name Ambiente
extends Node2D
## Luz y aire de un escenario: suelo que refleja, conos y charcos de luz, bruma, motas y siluetas de
## primer plano. Lo crea `LevelBase` una vez; cada nivel solo dice qué perfil toca
## (`perfil_ambiente`), y cambia solo al cambiar de cielo, de suelo o de fase.
##
## Las luces salen del propio decorado: cualquier nodo de `_decor` con el método `luces(cx)` devuelve
## las que hay cerca de `cx`, y su reflejo cae donde se dibujó el foco. Cada luz es
## [x, semiancho, fuerza, color, altura del foco (0 = sin cono), ancho del cono].
## Un decorado con `perfil_ambiente()` manda sobre el nivel (salas de Oa, cabina de una nave).
##
## Perfil Bajo: sin shaders; quedan los charcos de luz, unas pocas motas y el primer plano.

const RUIDO := preload("res://assets/art/flashback/ruido.png")
const SUELO := preload("res://shaders/suelo_vivo.gdshader")
const CONO := preload("res://shaders/cono_luz.gdshader")
const BRUMA := preload("res://shaders/bruma.gdshader")
const S := Actor.FLOOR_Y
const MAX_LUCES := 14
const MAX_CONOS := 7
const MAX_FOSOS := 6
const VERDE := Color(0.36, 1.0, 0.6)
const FRIO := Color(0.7, 0.82, 1.0)

## horizonte, humedad, pulido, desgaste · lejos y cerca: bruma · motas: [color, dirección, cuántas]
## primer: siluetas · sombra: hacia dónde la tira la luz dominante · contra: color de la luz de
## contorno de los personajes · cada: [paso, desfase, semiancho, fuerza, color, alto, ancho del cono]
## las que repite el suelo del escenario, además de las del decorado.
const PERFILES := {
	"oa_dia": {"horizonte": Color(0.2, 0.62, 0.5), "humedad": 0.62, "pulido": 0.85, "desgaste": 0.55,
		"lejos": Color(0.22, 0.5, 0.46, 0.4), "cerca": Color(0.4, 0.8, 0.68, 0.07), "motas": [Color(0.62, 1.0, 0.8, 0.34), Vector2(12, -14), 34],
		"primer": "oa", "sombra": Vector2(-20, 0), "contra": Color(0.5, 1.0, 0.74), "cada": [480.0, 0.0, 34.0, 0.7, VERDE, 0.0, 0.0]},
	"oa_ocaso": {"horizonte": Color(0.3, 0.46, 0.72), "humedad": 0.66, "pulido": 0.85, "desgaste": 0.55,
		"lejos": Color(0.24, 0.36, 0.52, 0.46), "cerca": Color(0.45, 0.62, 0.85, 0.08), "motas": [Color(0.62, 0.9, 1.0, 0.3), Vector2(14, -10), 34],
		"primer": "oa", "sombra": Vector2(-26, 0), "contra": Color(0.6, 0.86, 1.0), "cada": [480.0, 0.0, 38.0, 0.9, VERDE, 0.0, 0.0]},
	"oa_noche": {"horizonte": Color(0.14, 0.26, 0.5), "humedad": 0.7, "pulido": 0.85, "desgaste": 0.55,
		"lejos": Color(0.12, 0.2, 0.34, 0.5), "cerca": Color(0.3, 0.45, 0.7, 0.08), "motas": [Color(0.55, 0.9, 0.85, 0.3), Vector2(8, -9), 30],
		"primer": "oa", "sombra": Vector2(-18, 0), "contra": Color(0.46, 0.76, 1.0), "cada": [480.0, 0.0, 42.0, 1.15, VERDE, 0.0, 0.0]},
	"oa_sala": {"horizonte": Color(0.16, 0.42, 0.34), "humedad": 0.7, "pulido": 0.9, "desgaste": 0.45,
		"lejos": Color(0.18, 0.4, 0.34, 0.26), "cerca": Color(0.4, 0.75, 0.62, 0.05), "motas": [Color(0.7, 1.0, 0.85, 0.32), Vector2(5, -7), 30],
		"primer": "oa", "sombra": Vector2(0, 0), "contra": Color(0.55, 1.0, 0.78)},
	"estacion": {"horizonte": Color(0.3, 0.4, 0.5), "humedad": 0.5, "pulido": 0.6, "desgaste": 0.8,
		"lejos": Color(0.3, 0.38, 0.46, 0.24), "cerca": Color(0.5, 0.58, 0.66, 0.06), "motas": [Color(0.8, 0.88, 1.0, 0.3), Vector2(16, 4), 30],
		"primer": "tubos", "sombra": Vector2(0, 0), "contra": Color(0.7, 0.86, 1.0)},
	"nave": {"horizonte": Color(0.4, 0.42, 0.44), "humedad": 0.42, "pulido": 0.6, "desgaste": 0.9,
		"lejos": Color(0.42, 0.4, 0.4, 0.3), "cerca": Color(0.62, 0.56, 0.5, 0.09), "motas": [Color(1.0, 0.86, 0.68, 0.36), Vector2(20, -8), 40],
		"primer": "tubos", "sombra": Vector2(0, 0), "contra": Color(1.0, 0.8, 0.6)},
	"casco": {"horizonte": Color(0.3, 0.42, 0.62), "humedad": 0.4, "pulido": 0.7, "desgaste": 0.9,
		"motas": [Color(0.8, 0.88, 1.0, 0.26), Vector2(-60, 4), 22],
		"primer": "tubos", "sombra": Vector2(-34, 0), "contra": Color(0.74, 0.86, 1.0), "cada": [480.0, 120.0, 30.0, 0.8, Color(1.0, 0.6, 0.34), 0.0, 0.0]},
	"kor_calle": {"horizonte": Color(0.42, 0.4, 0.52), "humedad": 0.85, "pulido": 0.12, "desgaste": 0.9,
		"lejos": Color(0.42, 0.44, 0.58, 0.34), "cerca": Color(0.62, 0.68, 0.86, 0.09), "motas": [Color(0.78, 0.86, 1.0, 0.3), Vector2(30, 16), 46],
		"primer": "calle", "sombra": Vector2(-14, 0), "contra": Color(0.74, 0.84, 1.0)},
	"kor_azotea": {"horizonte": Color(0.34, 0.34, 0.5), "humedad": 0.8, "pulido": 0.1, "desgaste": 1.0,
		"lejos": Color(0.36, 0.38, 0.54, 0.4), "cerca": Color(0.55, 0.6, 0.8, 0.1), "motas": [Color(0.76, 0.84, 1.0, 0.3), Vector2(70, 14), 46],
		"primer": "azotea", "sombra": Vector2(-24, 0), "contra": Color(0.7, 0.8, 1.0), "cada": [840.0, 210.0, 60.0, 0.8, FRIO, 0.0, 0.0]},
	"kor_metal": {"horizonte": Color(0.36, 0.4, 0.52), "humedad": 0.66, "pulido": 0.5, "desgaste": 0.85,
		"lejos": Color(0.38, 0.4, 0.54, 0.34), "cerca": Color(0.6, 0.66, 0.84, 0.08), "motas": [Color(0.78, 0.86, 1.0, 0.28), Vector2(44, 12), 40],
		"primer": "azotea", "sombra": Vector2(-18, 0), "contra": Color(0.72, 0.82, 1.0), "cada": [560.0, 0.0, 64.0, 0.95, FRIO, 0.0, 0.0]},
	"kor_sala": {"horizonte": Color(0.3, 0.36, 0.48), "humedad": 0.62, "pulido": 0.85, "desgaste": 0.6,
		"lejos": Color(0.3, 0.36, 0.48, 0.2), "cerca": Color(0.55, 0.62, 0.8, 0.05), "motas": [Color(0.8, 0.88, 1.0, 0.26), Vector2(8, 5), 26],
		"primer": "tubos", "sombra": Vector2(0, 0), "contra": Color(0.74, 0.84, 1.0)},
	"kor_refugio": {"horizonte": Color(0.5, 0.34, 0.24), "humedad": 0.26, "pulido": 0.0, "desgaste": 1.0,
		"lejos": Color(0.5, 0.36, 0.28, 0.24), "cerca": Color(0.8, 0.6, 0.44, 0.06), "motas": [Color(1.0, 0.8, 0.56, 0.4), Vector2(6, -6), 40],
		"primer": "refugio", "sombra": Vector2(0, 0), "contra": Color(1.0, 0.78, 0.54), "cada": [620.0, 260.0, 120.0, 0.9, Color(1.0, 0.7, 0.42), 0.0, 0.0]},
	"desierto_ocaso": {"horizonte": Color(0.9, 0.46, 0.26), "humedad": 0.3, "pulido": 0.0, "desgaste": 1.0,
		"lejos": Color(0.8, 0.42, 0.28, 0.4), "cerca": Color(0.95, 0.62, 0.42, 0.1), "motas": [Color(1.0, 0.72, 0.46, 0.5), Vector2(60, -8), 60],
		"vuela": 180.0, "primer": "desierto", "sombra": Vector2(-60, 0), "contra": Color(1.0, 0.66, 0.4)},
	"desierto_noche": {"horizonte": Color(0.24, 0.36, 0.6), "humedad": 0.2, "pulido": 0.0, "desgaste": 1.0,
		"lejos": Color(0.2, 0.3, 0.48, 0.42), "cerca": Color(0.42, 0.56, 0.8, 0.1), "motas": [Color(0.7, 0.86, 1.0, 0.26), Vector2(34, -6), 44],
		"vuela": 180.0, "primer": "desierto", "sombra": Vector2(-34, 0), "contra": Color(0.56, 0.78, 1.0)},
}

var level: Node2D = null
var _vivos: Array = []   # decorado de este fotograma
var perfil: String = ""

var _d: Dictionary = {}
var _bajo: bool = false
var _suelo: ColorRect = null
var _mat: ShaderMaterial = null
var _pozos: Pozos = null
var _conos: Array[ColorRect] = []
var _bruma_l: ColorRect = null
var _bruma_c: ColorRect = null
var _motas: CPUParticles2D = null
var _primer: Primer = null
var _cx_ant: float = 0.0
var _luces: Array = []


func _ready() -> void:
	# después del nivel: la cámara y Hal ya están en su sitio de este fotograma
	process_priority = 5
	_bajo = Game.perf() >= 2
	visible = false


## Color de la luz de contorno del escenario (transparente si no hay).
## Luz de contorno de la escena, para los rigs (`RigBase`): color (alfa 0 = sin ella) y de dónde
## viene. Solo hay un `Ambiente` por nivel; al salir se apaga.
static var luz := Color(0, 0, 0, 0)
static var luz_dir := Vector2(0, -1)
const LUZ_ESPACIO := Color(0.6, 0.84, 1.0, 0.7)


func _exit_tree() -> void:
	luz = Color(0, 0, 0, 0)


func _alumbra() -> void:
	luz = Color(0, 0, 0, 0)
	luz_dir = Vector2(0.55, -0.83)
	if visible:
		luz = Color(contra(), 0.72)
		var s: float = sombra().x
		luz_dir = Vector2(-signf(s), -0.62).normalized() if absf(s) > 1.0 else Vector2(0.3, -0.95)
	else:
		var cielo: Variant = level.get("sky_mode")   # solo lo tienen los `ChapterBase`
		if level.hal.guided or (cielo is String and cielo in CieloProfundo.ESPACIO):
			luz = LUZ_ESPACIO


func contra() -> Color:
	return _d.get("contra", Color(0, 0, 0, 0)) if visible else Color(0, 0, 0, 0)


func sombra() -> Vector2:
	return _d.get("sombra", Vector2.ZERO)


func _process(_delta: float) -> void:
	if level == null or level.get("cam") == null:
		return
	_vivos = _decorado()
	var p: String = _que_toca()
	if p != perfil:
		_montar(p)
	var on: bool = perfil != "" and level._floor_visible()
	if on != visible:
		visible = on
	_alumbra()
	if not visible:
		return
	var vr: Rect2 = level._visible_rect()
	var cx: float = vr.get_center().x
	_recoge_luces(cx)
	_coloca_suelo(vr)
	_coloca_conos(cx)
	_pozos.luces = _luces
	_pozos.queue_redraw()
	if _bruma_l != null:
		_bruma_l.position.x = cx - _bruma_l.size.x * 0.5
	if _bruma_c != null:
		_bruma_c.position.x = cx - _bruma_c.size.x * 0.5
	if _motas != null:
		_motas.position = Vector2(cx, 640.0)
		if absf(cx - _cx_ant) > 1200.0:
			_motas.restart()   # la cámara saltó: las que había se quedaron en otra parte
	_cx_ant = cx
	if _primer != null:
		# plano sin fin: se dibujan unas pocas copias y se recolocan por periodos enteros
		_primer.visible = level.suelo_desde() < vr.position.x   # con el borde a la vista, sin siluetas
		var p0: float = cx * -0.32 + _ancla() * 1.32
		var per: float = Primer.PASO * 2.0
		_primer.position = Vector2(p0 + floorf((cx - p0 - 1500.0) / per) * per, maxf(0.0, vr.end.y - 1100.0))


## Desplazamiento acumulado si el nivel recoloca el mundo en marcha (caída del Capítulo 1).
func _ancla() -> float:
	var a: Variant = level.get("_ground_shift")
	return float(a) if a != null else 0.0


func _que_toca() -> String:
	for n: Variant in _vivos:
		if n.has_method(&"perfil_ambiente"):
			return n.perfil_ambiente()
	return level.perfil_ambiente()


func _decorado() -> Array:
	var d: Variant = level.get("_decor")
	return (d as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not (n as Node).is_queued_for_deletion()) if d is Array else []


# ---------------------------------------------------------------- montaje

func _montar(p: String) -> void:
	perfil = p
	for n: Node in get_children():
		n.queue_free()
	_conos.clear()
	_suelo = null
	_mat = null
	_bruma_l = null
	_bruma_c = null
	_motas = null
	_primer = null
	_d = PERFILES.get(p, {})
	if _d.is_empty():
		perfil = p if p == "" else ""
		visible = false
		return
	_pozos = Pozos.new()
	_pozos.z_index = -48
	_pozos.material = _aditivo()
	add_child(_pozos)
	if not _bajo:
		_mat = _shader(SUELO, {"horizonte": _d["horizonte"], "humedad": _d["humedad"], "pulido": _d["pulido"], "desgaste": _d["desgaste"],
			"fondo": S - 18.0, "frente": S + Actor.DEPTH + float(_d.get("vuela", 70.0))})
		_suelo = _rect(Vector2(3600, 520), -49, _mat)
		for i in MAX_CONOS:
			var c := _rect(Vector2.ZERO, -47, _shader(CONO, {}))
			c.visible = false
			_conos.append(c)
		if _d.has("lejos"):
			_bruma_l = _rect(Vector2(4200, 330), -57, _shader(BRUMA, {"tono": _d["lejos"], "viento": Vector2(0.007, 0.0)}))
			_bruma_l.position.y = S - 270.0
		if _d.has("cerca"):
			_bruma_c = _rect(Vector2(4200, 280), 330, _shader(BRUMA, {"tono": _d["cerca"], "viento": Vector2(0.024, 0.0), "escala": Vector2(1.6, 0.6), "corte": 0.36}))
			_bruma_c.position.y = S - 30.0
	_haz_motas()
	_primer = Primer.new()
	_primer.estilo = String(_d["primer"])
	_primer.luz = _d["contra"]
	_primer.z_index = 420
	add_child(_primer)


func _rect(dim: Vector2, z: int, m: Material) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = dim
	r.z_index = z
	r.material = m
	add_child(r)
	return r


static func _shader(sh: Shader, pars: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ruido", RUIDO)
	for k: String in pars:
		m.set_shader_parameter(k, pars[k])
	return m


static func _aditivo() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _haz_motas() -> void:
	var d: Array = _d["motas"]
	var col: Color = d[0]
	var dir: Vector2 = d[1]
	var c := CPUParticles2D.new()
	c.amount = maxi(6, int(float(d[2]) * Game.fx_mul()))
	c.lifetime = 7.0
	c.preprocess = 7.0
	c.texture = preload("res://assets/art/glow.png")
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(1300, 320)
	c.direction = dir.normalized()
	c.spread = 24.0
	c.gravity = Vector2.ZERO
	c.initial_velocity_min = dir.length() * 0.4
	c.initial_velocity_max = dir.length()
	c.scale_amount_min = 0.012
	c.scale_amount_max = 0.034
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 0.0))
	g.add_point(0.25, col)
	g.add_point(0.7, col)
	c.color_ramp = g
	c.material = _aditivo()
	c.z_index = 340
	add_child(c)
	_motas = c


# ---------------------------------------------------------------- luces

func _recoge_luces(cx: float) -> void:
	_luces.clear()
	for n: Variant in _vivos:
		if n.has_method(&"luces"):
			_luces.append_array(n.luces(cx))
	if level.has_method(&"luces"):
		_luces.append_array(level.luces(cx))
	if _d.has("cada"):
		var c: Array = _d["cada"]
		var paso: float = c[0]
		for i in range(int(ceilf((cx - 1300.0 - c[1]) / paso)), int(floorf((cx + 1300.0 - c[1]) / paso)) + 1):
			_luces.append([i * paso + float(c[1]), c[2], c[3], c[4], c[5], c[6]])
	var desde: float = level.suelo_desde()
	if desde > LevelBase.SIN_BORDE:
		_luces = _luces.filter(func(z: Array) -> bool: return float(z[0]) > desde)
	# si no caben todas, las más cercanas al centro del plano
	if _luces.size() > MAX_LUCES - 1:
		_luces.sort_custom(func(a: Array, b: Array) -> bool: return absf(float(a[0]) - cx) < absf(float(b[0]) - cx))
		_luces.resize(MAX_LUCES - 1)


func _coloca_suelo(vr: Rect2) -> void:
	if _suelo == null:
		return
	_mat.set_shader_parameter("ancla", _ancla())
	_suelo.position = Vector2(vr.get_center().x - 1800.0, S - 18.0)
	var l := PackedVector4Array()
	var c := PackedVector3Array()
	for z: Array in _luces:
		l.append(Vector4(z[0], S - 10.0, z[1], z[2]))
		c.append(Vector3((z[3] as Color).r, (z[3] as Color).g, (z[3] as Color).b))
	# el anillo de Hal también alumbra el suelo que pisa
	var hal: Hal = level.hal
	if hal != null and hal.has_ring and hal.suited and hal.wx > level.suelo_desde():
		var k: float = clampf(1.0 - hal.alt / 760.0, 0.0, 1.0) * (0.95 if hal.state == "attack" else 0.6)
		l.append(Vector4(hal.wx, S + hal.wz, 58.0 + hal.alt * 0.12, k))
		c.append(Vector3(VERDE.r, VERDE.g, VERDE.b))
	_mat.set_shader_parameter("luces", l)
	_mat.set_shader_parameter("colores", c)
	_mat.set_shader_parameter("n_luces", l.size())
	var f := PackedVector2Array()
	if level.suelo_desde() > LevelBase.SIN_BORDE:
		f.append(Vector2(LevelBase.SIN_BORDE, level.suelo_desde()))
	for p: Vector2 in level.pits:
		if f.size() < MAX_FOSOS:
			f.append(p)
	_mat.set_shader_parameter("n_fosos", f.size())
	if not f.is_empty():
		_mat.set_shader_parameter("fosos", f)


func _coloca_conos(cx: float) -> void:
	var i: int = 0
	for z: Array in _luces:
		if i >= _conos.size():
			break
		if float(z[4]) <= 0.0 or absf(float(z[0]) - cx) > 1400.0:
			continue
		var r: ColorRect = _conos[i]
		r.visible = true
		r.size = Vector2(z[5], z[4])
		r.position = Vector2(float(z[0]) - float(z[5]) * 0.5, S + 60.0 - float(z[4]))
		r.color = Color(z[3], 0.3 * float(z[2]))
		i += 1
	for j in range(i, _conos.size()):
		_conos[j].visible = false


## Charcos de luz en el suelo, bajo cada foco. Es lo único que alumbra en el perfil Bajo.
class Pozos extends Node2D:
	var luces: Array = []

	func _draw() -> void:
		for z: Array in luces:
			var r: float = float(z[1]) * 2.6
			draw_set_transform(Vector2(z[0], S + 36.0), 0.0, Vector2(1.0, 0.2))
			RigBase.mancha(self, Vector2.ZERO, r, Color(z[3], minf(0.24 * float(z[2]), 0.4)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Siluetas entre la cámara y la acción, por debajo del borde del suelo: dan la primera distancia
## del plano sin tapar a nadie. Se dibujan una vez; el paralaje lo pone `Ambiente`.
class Primer extends Node2D:
	const Y := 1108.0
	const PASO := 1240.0
	var estilo: String = "oa"
	var luz := Color.WHITE
	var _c := Color("#040608")

	func _draw() -> void:
		for i in 6:
			var x: float = i * PASO
			match estilo:
				"oa": _oa(x, i)
				"calle": _calle(x, i)
				"azotea": _azotea(x, i)
				"refugio": _refugio(x, i)
				"desierto": _desierto(x, i)
				_: _tubos(x, i)

	func _caja(x: float, w: float, h: float) -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(x, Y), Vector2(x, Y - h + 9), Vector2(x + 12, Y - h), Vector2(x + w, Y - h), Vector2(x + w, Y)]), _c)
		draw_line(Vector2(x + 12, Y - h), Vector2(x + w, Y - h), Color(luz, 0.3), 2.0)

	## Luz muy cerca del objetivo: una mancha desenfocada.
	func _punto(x: float, y: float, col: Color, r: float = 26.0) -> void:
		RigBase.mancha(self, Vector2(x, Y - y), r, Color(col, 0.3))
		RigBase.mancha(self, Vector2(x, Y - y), r * 0.4, Color(col.lerp(Color.WHITE, 0.4), 0.55))

	func _oa(x: float, i: int) -> void:
		# balaustrada curva con un farol entre dos pilares
		var pts := PackedVector2Array([Vector2(x, Y)])
		for k in 17:
			var u: float = float(k) / 16.0
			pts.append(Vector2(x + 620.0 * u, Y - 30.0 - 34.0 * sin(u * PI)))
		pts.append(Vector2(x + 620, Y))
		draw_colored_polygon(pts, _c)
		draw_polyline(pts.slice(1, 18), Color(luz, 0.26), 2.0, true)
		for px: float in [60.0, 540.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(x + px - 17, Y), Vector2(x + px - 10, Y - 92), Vector2(x + px + 10, Y - 92), Vector2(x + px + 17, Y)]), _c)
			draw_line(Vector2(x + px - 10, Y - 92), Vector2(x + px + 10, Y - 92), Color(luz, 0.34), 2.0)
		_punto(x + (60.0 if posmod(i, 2) == 0 else 540.0), 104.0, VERDE, 30.0)

	func _tubos(x: float, i: int) -> void:
		for k in 2:
			var y: float = Y - 16.0 - k * 30.0
			draw_line(Vector2(x - 40, y), Vector2(x + 760, y), _c, 27.0 - k * 7.0)
			draw_line(Vector2(x - 40, y - 12.0 + k * 3.0), Vector2(x + 760, y - 12.0 + k * 3.0), Color(luz, 0.16), 2.0)
		for bx: float in [70.0, 430.0]:
			draw_rect(Rect2(x + bx, Y - 66, 34, 66), _c)
			draw_line(Vector2(x + bx, Y - 66), Vector2(x + bx + 34, Y - 66), Color(luz, 0.3), 2.0)
		_caja(x + 880, 170, 74)
		if posmod(i, 2) == 0:
			_punto(x + 960, 86.0, Color(1.0, 0.56, 0.3), 24.0)

	func _calle(x: float, i: int) -> void:
		# valla de control, jardinera y bolardos con piloto
		for k in 6:
			draw_line(Vector2(x + 40.0 + k * 74.0, Y), Vector2(x + 40.0 + k * 74.0, Y - 70), _c, 8.0)
		draw_line(Vector2(x + 30, Y - 70), Vector2(x + 420, Y - 70), _c, 11.0)
		draw_line(Vector2(x + 30, Y - 76), Vector2(x + 420, Y - 76), Color(luz, 0.28), 2.0)
		draw_line(Vector2(x + 30, Y - 34), Vector2(x + 420, Y - 34), _c, 7.0)
		_caja(x + 610, 250, 50)
		for k2 in 9:
			var hx: float = x + 630.0 + k2 * 26.0
			draw_colored_polygon(PackedVector2Array([Vector2(hx - 15, Y - 46), Vector2(hx + 6.0 * sin(k2 * 2.1), Y - 84.0 - 9.0 * (k2 % 3)), Vector2(hx + 15, Y - 46)]), _c)
		draw_rect(Rect2(x + 1040, Y - 62, 22, 62), _c)
		_punto(x + 1051, 66.0, Color(0.86, 0.17, 0.21) if posmod(i, 2) == 0 else FRIO, 22.0)

	func _azotea(x: float, i: int) -> void:
		draw_line(Vector2(x - 20, Y - 20), Vector2(x + 520, Y - 20), _c, 40.0)
		draw_line(Vector2(x - 20, Y - 40), Vector2(x + 520, Y - 40), Color(luz, 0.24), 2.0)
		for k in 4:
			draw_rect(Rect2(x + 40.0 + k * 130.0, Y - 47, 18, 47), _c)
		_caja(x + 640, 210, 66)
		for k2 in 5:
			draw_line(Vector2(x + 664.0 + k2 * 36.0, Y - 54), Vector2(x + 664.0 + k2 * 36.0, Y - 14), Color(luz, 0.07), 6.0)
		draw_line(Vector2(x + 1010, Y), Vector2(x + 1010, Y - 120), _c, 7.0)
		draw_arc(Vector2(x + 1010, Y - 104), 34.0, 0.5, PI - 0.5, 14, _c, 7.0, true)
		if posmod(i, 2) == 0:
			_punto(x + 1010, 124.0, Color(0.86, 0.17, 0.21), 20.0)

	func _refugio(x: float, i: int) -> void:
		_caja(x + 20, 190, 62)
		_caja(x + 150, 120, 92)
		draw_circle(Vector2(x + 420, Y - 22), 40.0, _c)
		draw_arc(Vector2(x + 420, Y - 22), 40.0, -2.4, -0.6, 14, Color(luz, 0.3), 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(x + 520, Y - 6), Vector2(x + 610, Y - 26), Vector2(x + 720, Y - 10), Vector2(x + 860, Y - 20), Vector2(x + 980, Y)]), _c, 10.0, true)
		if posmod(i, 2) == 1:
			_punto(x + 210, 106.0, Color(1.0, 0.72, 0.42), 26.0)

	func _desierto(x: float, i: int) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 77 + posmod(i, 2)
		for k in 4:
			var w: float = r.randf_range(110.0, 240.0)
			var h: float = r.randf_range(26.0, 64.0)
			var bx: float = x + k * 300.0 + r.randf_range(-60.0, 60.0)
			var p := PackedVector2Array([Vector2(bx, Y), Vector2(bx + w * 0.12, Y - h * 0.62), Vector2(bx + w * 0.36, Y - h), Vector2(bx + w * 0.66, Y - h * 0.84), Vector2(bx + w * 0.9, Y - h * 0.4), Vector2(bx + w, Y)])
			draw_colored_polygon(p, _c)
			draw_polyline(p.slice(1, 5), Color(luz, 0.24), 2.0, true)
			# mata seca
			var mx: float = bx + w + 46.0
			for b in 7:
				var an: float = -PI * 0.5 + (float(b) - 3.0) * 0.24
				draw_line(Vector2(mx, Y), Vector2(mx, Y) + Vector2.from_angle(an) * r.randf_range(38.0, 74.0), _c, 3.0, true)
