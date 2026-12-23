extends RefCounted
## Aeródromo de Ferris Aircraft (2007), primera zona del Capítulo 1. Lo monta y lo recoge cap01.gd
## con `Escena`; la jugabilidad (caminar, embarcar, despegar) sigue en cap01.gd.
##
## Profundidad: los planos que no cambian se dibujan una vez en textura (`Horno`) y luego solo se
## desplazan con la cámara. Lo que se mueve (luces, vehículos, soldador, gente) va en nodos
## pequeños aparte. Así pesa poco en la web.
##
## Ranuras de arte: si existe `assets/art/ferris/<nombre>.png`, sustituye al dibujo de esa pieza
## (tablas `RANURAS` y `FONDOS`, y `Objeto`). Lista y medidas en docs/ENCARGOS_CAP1_AERODROMO.md.

const K := preload("res://scripts/levels/cap06_decorado.gd")
const LETRA := preload("res://fonts/Inter-Bold.otf")
const RUIDO := preload("res://assets/art/flashback/ruido.png")
const ARTE := "res://assets/art/ferris/"

## Borde lejano de la plataforma: ahí se apoyan los edificios cercanos.
const S := Actor.FLOOR_Y - 18.0
## Dónde espera el Prototipo 7.
const CAZA_X := 2700.0
const LIMITES := Vector2(-160.0, 3380.0)

const ACERO_0 := Color("#0c0c12")
const ACERO_1 := Color("#17171f")
const ACERO_2 := Color("#262732")
const ACERO_3 := Color("#393a47")
const ACERO_4 := Color("#565562")
const AIRE := Color("#6a4048")            # neblina del ocaso: hacia ella se van los planos lejanos
const NARANJA := Color("#b8692a")          # color de la empresa, gastado
const CALIDA := Color(1.0, 0.76, 0.46)
const FRIA := Color(0.74, 0.86, 1.0)
const CONTRALUZ := Color(1.0, 0.56, 0.32)

## Piezas del plano cercano que una ilustración puede sustituir: recuadro en el mundo.
const RANURAS := {
	"deposito": Rect2(2210.0, 432.0, 280.0, 252.0),
	"hangar_2": Rect2(1420.0, 292.0, 760.0, 392.0),
	"anexo": Rect2(830.0, 382.0, 300.0, 302.0),
	"torre": Rect2(1110.0, 72.0, 260.0, 612.0),
	"hangar_1": Rect2(-660.0, 132.0, 1480.0, 552.0),
}
## Lo mismo para los planos lejanos, cada uno en su propio plano de profundidad.
const FONDOS := {
	"horizonte": Rect2(-1700.0, 400.0, 4300.0, 226.0),
	"medio": Rect2(-1400.0, 284.0, 4800.0, 364.0),
	"servicio": Rect2(-1400.0, 400.0, 7000.0, 286.0),
	"interior": Rect2(-160.0, 0.0, 1250.0, 330.0),
}
const MASTILES: Array[float] = [805.0, 1390.0, 2200.0, 3560.0]

## Puerta del hangar 1 (hueco por el que se ve el interior).
const PUERTA := Rect2(-300.0, S - 330.0, 930.0, 330.0)

## Focos de la escena que se reflejan en el asfalto: x, y de la base, semiancho, fuerza y color.
const REFLEJOS := [
	[165.0, S, 420.0, 0.62, Color(1.0, 0.72, 0.42)], [975.0, S, 70.0, 0.5, Color(1.0, 0.8, 0.52)],
	[1240.0, S, 34.0, 0.55, Color(1.0, 0.7, 0.45)], [1790.0, S, 60.0, 0.75, Color(0.62, 0.8, 1.0)],
	[805.0, S, 26.0, 0.8, Color(1.0, 0.86, 0.62)], [1390.0, S, 26.0, 0.8, Color(1.0, 0.86, 0.62)],
	[2200.0, S, 26.0, 0.8, Color(1.0, 0.86, 0.62)], [2350.0, S + 24.0, 24.0, 0.9, Color(0.86, 0.93, 1.0)],
	[3075.0, S + 24.0, 24.0, 0.9, Color(0.86, 0.93, 1.0)], [3560.0, S, 26.0, 0.8, Color(1.0, 0.86, 0.62)],
	[2700.0, S + 110.0, 330.0, 0.34, Color(0.86, 0.92, 1.0)],
]


## Trazos comunes. Van en una clase porque las clases internas no ven las funciones del archivo.
class Pinta:
	static func cam_x(n: CanvasItem) -> float:
		var c := n.get_viewport().get_camera_2d()
		return c.get_screen_center_position().x if c != null else 960.0

	static func aditivo() -> CanvasItemMaterial:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		return m

	## Cuadrilátero con un color por esquina: arriba-izq, arriba-der, abajo-der, abajo-izq.
	static func q(ci: CanvasItem, r: Rect2, a: Color, b: Color, c: Color, d: Color) -> void:
		ci.draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([a, b, c, d]), PackedVector2Array())

	## Cuerpo cilíndrico de pie, con la luz por la derecha.
	static func cilindro(ci: CanvasItem, x: float, y0: float, w: float, h: float, col: Color, luz: Color = CONTRALUZ) -> void:
		var osc: Color = col.darkened(0.55)
		var med: Color = col
		var cla: Color = col.lerp(luz, 0.3)
		q(ci, Rect2(x, y0 - h, w * 0.6, h), osc, med, med.darkened(0.2), osc.darkened(0.2))
		q(ci, Rect2(x + w * 0.6, y0 - h, w * 0.28, h), med, cla, cla.darkened(0.25), med.darkened(0.2))
		q(ci, Rect2(x + w * 0.88, y0 - h, w * 0.12, h), cla, osc, osc.darkened(0.2), cla.darkened(0.25))

	## Caja con tapa en escorzo y arista iluminada.
	static func caja(ci: CanvasItem, r: Rect2, col: Color, tapa: float = 9.0) -> void:
		K.Pinta.grad(ci, r, col, col.darkened(0.45))
		ci.draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(tapa, -tapa), Vector2(r.end.x + tapa, r.position.y - tapa), Vector2(r.end.x, r.position.y)]), col.lerp(CONTRALUZ, 0.2))
		q(ci, Rect2(r.end.x, r.position.y, tapa, r.size.y), col.lerp(CONTRALUZ, 0.4), col.lerp(CONTRALUZ, 0.25), col.darkened(0.2), col.darkened(0.3))
		ci.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(CONTRALUZ, 0.35), 1.6)

	## Sombra arrojada: el sol se pone detrás, a la derecha, así que todas caen hacia el frente y
	## la izquierda. `x0`..`x1` es la base del objeto y `h` su altura.
	static func sombra(ci: CanvasItem, x0: float, x1: float, h: float, y: float = 0.0, fuerza: float = 0.55) -> void:
		var dx: float = -h * 0.62
		var dy: float = minf(h * 0.42, 120.0)
		var c := Color(0.02, 0.015, 0.035, fuerza)
		ci.draw_primitive(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1 + dx, y + dy), Vector2(x0 + dx, y + dy)]),
			PackedColorArray([c, c, Color(c, 0.0), Color(c, 0.0)]), PackedVector2Array())
		var ancho: float = (x1 - x0) * 0.5
		ci.draw_set_transform(Vector2((x0 + x1) * 0.5, y), 0.0, Vector2(1.0, 0.16))
		RigBase.mancha(ci, Vector2.ZERO, ancho * 0.85, Color(0.01, 0.01, 0.02, fuerza))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	static func rueda(ci: CanvasItem, c: Vector2, r: float) -> void:
		ci.draw_circle(c, r, Color("#0d0d10"))
		ci.draw_circle(c, r * 0.58, Color("#4a4a52"))
		ci.draw_circle(c, r * 0.24, Color("#17171c"))
		ci.draw_arc(c, r * 0.94, -1.5, 0.2, 10, Color(CONTRALUZ, 0.4), 1.6, true)

	## Nave de techo curvo. Devuelve los puntos del arco.
	static func nave(ci: CanvasItem, x0: float, x1: float, base: float, muro: float, alza: float, izq: Color, der: Color) -> PackedVector2Array:
		var pts := PackedVector2Array([Vector2(x0, base)])
		var cols := PackedColorArray([izq.darkened(0.5)])
		for i in 25:
			var k: float = i / 24.0
			pts.append(Vector2(lerpf(x0, x1, k), base - muro - sin(PI * k) * alza))
			cols.append(izq.lerp(der, k))
		pts.append(Vector2(x1, base))
		cols.append(der.darkened(0.5))
		ci.draw_polygon(pts, cols)
		return pts.slice(1, 26)

	## Avión de caza de perfil, solo la silueta con una arista de luz (planos lejanos e interior).
	static func caza(ci: CanvasItem, p: Vector2, s: float, col: Color, luz: Color) -> void:
		ci.draw_set_transform(p, 0.0, Vector2(s, absf(s)))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-100, -50), Vector2(-140, -106), Vector2(-158, -106), Vector2(-150, -46)]), col)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(170, -30), Vector2(120, -46), Vector2(104, -52), Vector2(66, -72), Vector2(34, -68), Vector2(8, -54), Vector2(-60, -52), Vector2(-150, -46), Vector2(-150, -22), Vector2(-60, -18), Vector2(60, -18), Vector2(130, -24)]), col)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(40, -26), Vector2(-60, -2), Vector2(-96, -2), Vector2(-40, -30)]), col.lightened(0.05))
		for r: Vector2 in [Vector2(104, -8), Vector2(-14, -8)]:
			ci.draw_line(r + Vector2(0, -18), r, col, 4.0)
			ci.draw_circle(r, 8.0, col.darkened(0.4))
		ci.draw_polyline(PackedVector2Array([Vector2(170, -30), Vector2(120, -46), Vector2(104, -52), Vector2(66, -72), Vector2(34, -68), Vector2(8, -54), Vector2(-60, -52), Vector2(-104, -50), Vector2(-140, -106), Vector2(-158, -106)]), luz, 2.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Torre de celosía (grúas, antenas, focos).
	static func celosia(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color, pasos: int) -> void:
		var n: Vector2 = (b - a).orthogonal().normalized() * w * 0.5
		ci.draw_line(a - n, b - n, col, 2.5, true)
		ci.draw_line(a + n, b + n, col, 2.5, true)
		for i in pasos:
			var p: Vector2 = a.lerp(b, float(i) / pasos)
			var p2: Vector2 = a.lerp(b, float(i + 1) / pasos)
			ci.draw_line(p - n, p2 + n, col, 1.6, true)
			ci.draw_line(p + n, p2 - n, col, 1.6, true)

	## Haz de luz de borde blando: abanicos superpuestos (el perfil Bajo no usa el shader).
	static func haz(ci: CanvasItem, p: Vector2, ang: float, semi: float, largo: float, col: Color, capas: int = 5) -> void:
		if largo < 24.0:
			return   # de canto no hay polígono que dibujar
		for i in capas:
			K.Pinta.haz(ci, p, ang, semi * (1.0 - float(i) / capas), largo, Color(col, col.a / capas))

	## Charco de luz en el suelo, visto en escorzo.
	static func pozo(ci: CanvasItem, c: Vector2, r: float, col: Color, plano: float = 0.24) -> void:
		ci.draw_set_transform(c, 0.0, Vector2(1.0, plano))
		RigBase.mancha(ci, Vector2.ZERO, r, col)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Ilustración definitiva de una pieza, si ya está en la carpeta.
	static func ranura(ci: CanvasItem, nombre: String, r: Rect2) -> bool:
		var tx: Texture2D = RigBase.sprite(ARTE + nombre + ".png")
		if tx == null:
			return false
		ci.draw_texture_rect(tx, r, false)
		return true


## Fija en textura un dibujo que no cambia: miles de trazos pasan a ser unas pocas imágenes. `crear`
## devuelve el nodo que dibuja y `r` es el recuadro, en sus coordenadas, que ocupa el dibujo.
## `crear` va como función: la versión exportada no admite `Clase.new` suelto (el editor sí).
class Horno:
	## Las tarjetas de móvil no aseguran texturas de más de 4096.
	const COLUMNA := 2000.0
	static var _mezcla: CanvasItemMaterial = null

	static func fijar(crear: Callable, r: Rect2) -> Node2D:
		var esc: float = 0.5 if Game.perf() >= 2 else 1.0
		if _mezcla == null:
			# lo dibujado sobre fondo transparente queda ya multiplicado por su alfa
			_mezcla = CanvasItemMaterial.new()
			_mezcla.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		var grupo := Node2D.new()
		var x: float = r.position.x
		while x < r.end.x:
			var w: float = minf(COLUMNA, r.end.x - x)
			var vp := SubViewport.new()
			vp.size = Vector2i(ceili(w * esc), ceili(r.size.y * esc))
			vp.transparent_bg = true
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var dibujo: Node2D = crear.call()
			dibujo.scale = Vector2(esc, esc)
			dibujo.position = -Vector2(x, r.position.y) * esc
			vp.add_child(dibujo)
			grupo.add_child(vp)
			var s := Sprite2D.new()
			s.centered = false
			s.texture = vp.get_texture()
			s.position = Vector2(x, r.position.y)
			s.scale = Vector2.ONE / esc
			s.material = _mezcla
			grupo.add_child(s)
			x += w
		return grupo


# ---------------------------------------------------------------- montaje

## Todo el aeródromo. `montar` lo construye y `desmontar` lo retira entero.
class Escena extends Node2D:
	var level: LevelBase
	## Objetos macizos: x0, x1 y hasta qué profundidad (z) ocupan desde el fondo.
	var macizos: Array[Vector3] = []
	var senalero: Personal = null
	## Mecánico de la rueda de morro: se aparta antes de que el caza se mueva.
	var de_morro: Personal = null
	var _en_mundo: Array[Node] = []
	var _bajo: bool = false
	var _asfalto: ColorRect = null
	var _zona_sonora: String = ""

	func montar(lv: LevelBase) -> void:
		level = lv
		_bajo = Game.perf() >= 2
		_plano(Cielo.new(), 1.0, -97)
		if not _bajo:
			_nubes()
		_plano(Avion.new(), 1.0, -97)
		_plano(Campo.new(), 1.0, -94)
		_plano(Horno.fijar(func() -> Node2D: return Horizonte.new(), FONDOS["horizonte"]), 0.82, -93)
		_plano(Balizas.new([[624.0, 150.0, 1.5], [632.0, 190.0, 1.9]]), 0.74, -93)
		_plano(Horno.fijar(func() -> Node2D: return Medio.new(), FONDOS["medio"]), 0.58, -92)
		_plano(Giro.new(), 0.58, -92)
		_plano(Balizas.new([[650.0, 240.0, 2.6]]), 0.44, -91)
		_plano(Horno.fijar(func() -> Node2D: return Servicio.new(), FONDOS["servicio"]), 0.28, -90)
		for v: Array in [["cisterna", 74.0, 1, 0.0, 668.0], ["furgon", 118.0, -1, 2600.0, 660.0], ["remolque", 52.0, 1, 3900.0, 670.0]]:
			var m := Vehiculo.new()
			m.que = v[0]
			m.vel = float(v[1]) * float(v[2])
			m.fase = v[3]
			m.y = v[4]
			_plano(m, 0.28, -89)
		for n: String in RANURAS:
			_plano(Horno.fijar(_edificio.bind(n), RANURAS[n]), 0.0, -60)
		for x: float in MASTILES:
			var m2 := Mastil.new()
			m2.position.x = x
			m2.z_index = -60
			add_child(m2)
		_plano(Zocalo.new(), 0.0, -60)
		_interior()
		_plano(Horno.fijar(func() -> Node2D: return Rotulos.new(), Rect2(-560, 200, 1210, S - 200.0)), 0.0, -58)
		_plano(Horno.fijar(func() -> Node2D: return Rotulos.new(), Rect2(1680, S - 320.0, 240, 60)), 0.0, -58)
		_plano(Faro.new(), 0.0, -57)
		_plano(Suelo.Base.new(), 0.0, -51)
		_plano(Horno.fijar(func() -> Node2D: return Suelo.new(), Rect2(Suelo.X0, S - 6.0, Suelo.X1 - Suelo.X0, 430)), 0.0, -50)
		if not _bajo:
			_suelo_mojado()
		_luces()
		_pilotos()
		_objetos()
		_gente()
		_aire()
		_plano(Primer.new(), -0.32, 420)

	func _plano(n: Node2D, par: float, z: int) -> Node2D:
		n.z_index = z
		n.set_meta("par", par)
		add_child(n)
		return n

	## Principio y fin del suelo dibujado.
	func tramo_suelo() -> Vector2:
		return Vector2(Suelo.X0, Suelo.X1)

	func _edificio(n: String) -> Node2D:
		var e := Edificio.new()
		e.pieza = n
		return e

	func _en(n: Node) -> void:
		level.world.add_child(n)
		_en_mundo.append(n)

	func desmontar() -> void:
		for n in _en_mundo:
			if is_instance_valid(n):
				n.queue_free()
		_en_mundo.clear()
		macizos.clear()
		senalero = null
		de_morro = null
		queue_free()

	func _process(_delta: float) -> void:
		var cx: float = Pinta.cam_x(self)
		for n: Node in get_children():
			if n.has_meta("par"):
				(n as Node2D).position.x = cx * float(n.get_meta("par"))
		if _asfalto != null:
			_asfalto.position.x = cx - _asfalto.size.x * 0.5
		_sonido()

	## Junto a los hangares se oye la radio y el taller; en la pista, los motores.
	func _sonido() -> void:
		if Sfx.ambiente.tema_actual != "amb_aerodromo":
			return
		var zona: String = "taller" if level.hal.wx < 1500.0 else "pista"
		if zona == _zona_sonora:
			return
		_zona_sonora = zona
		Sfx.ambiente.forzar_capa("brillo", zona == "taller", 2.5)
		Sfx.ambiente.forzar_capa("pulso", zona == "pista", 2.5)

	func _shader(ruta: String, valores: Dictionary) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load(ruta)
		m.set_shader_parameter("ruido", RUIDO)
		for k: String in valores:
			m.set_shader_parameter(k, valores[k])
		return m

	func _banda(y: float, alto: float, par: float, z: int, tono: Color, viento: Vector2, escala := Vector2(1.0, 0.45), corte: float = 0.3) -> void:
		var n := Node2D.new()
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(4200.0, alto)
		r.position = Vector2(-2100.0, y)
		r.material = _shader("res://shaders/bruma.gdshader", {"tono": tono, "viento": viento, "escala": escala, "corte": corte})
		n.add_child(r)
		_plano(n, par, z)

	## Dos bancos de nubes: panza encendida por el sol y cuerpo en sombra por encima.
	func _nubes() -> void:
		_banda(20.0, 420.0, 1.0, -97, Color(0.09, 0.07, 0.14, 0.85), Vector2(0.0016, 0.0), Vector2(0.8, 0.5), 0.36)
		_banda(150.0, 330.0, 1.0, -97, Color(0.86, 0.36, 0.24, 0.5), Vector2(0.0024, 0.0), Vector2(1.1, 0.42), 0.42)

	func _interior() -> void:
		var hueco := Control.new()
		hueco.clip_contents = true
		hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hueco.position = PUERTA.position
		hueco.size = PUERTA.size
		hueco.z_index = -59
		add_child(hueco)
		var fondo := Deriva.new()
		fondo.add_child(Horno.fijar(func() -> Node2D: return Interior.new(), FONDOS["interior"]))
		hueco.add_child(fondo)
		var sold := Soldador.new()
		sold.position = Vector2(655.0, 236.0)
		hueco.add_child(sold)

	func _suelo_mojado() -> void:
		var luces := PackedVector4Array()
		var cols := PackedVector3Array()
		for l: Array in REFLEJOS:
			luces.append(Vector4(l[0], l[1], l[2], l[3]))
			var c: Color = l[4]
			cols.append(Vector3(c.r, c.g, c.b))
		_asfalto = ColorRect.new()
		_asfalto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_asfalto.z_index = -49
		_asfalto.size = Vector2(3600.0, 620.0)
		_asfalto.position = Vector2(0.0, S)
		_asfalto.material = _shader("res://shaders/asfalto.gdshader", {"luces": luces, "colores": cols, "n_luces": luces.size(), "fondo": S})
		add_child(_asfalto)

	## Conos de los focos y sus charcos de luz en el suelo.
	func _luces() -> void:
		var pozos := Pozos.new()
		pozos.material = Pinta.aditivo()
		_plano(pozos, 0.0, -48)
		for x: float in MASTILES:
			_cono(Vector2(x - 16.0, S - 404.0), 0.2, 470.0, 560.0, Color(1.0, 0.8, 0.52, 0.34), -47)
		for x2: float in [-90.0, 165.0, 420.0]:
			_cono(Vector2(x2, S - 372.0), 0.0, 300.0, 380.0, Color(1.0, 0.76, 0.46, 0.2), -47)
		# focos portátiles cruzados sobre el Prototipo 7
		_cono(Vector2(2366.0, S - 200.0), -1.02, 330.0, 660.0, Color(0.84, 0.92, 1.0, 0.4), -47)
		_cono(Vector2(3058.0, S - 200.0), 1.02, 330.0, 660.0, Color(0.84, 0.92, 1.0, 0.4), -47)

	func _cono(p: Vector2, giro: float, ancho: float, largo: float, col: Color, z: int) -> void:
		if _bajo:
			var h := HazSimple.new()
			h.position = p
			h.rotation = giro
			h.dim = Vector2(ancho, largo)
			h.col = col
			h.z_index = z
			add_child(h)
			return
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(ancho, largo)
		r.pivot_offset = Vector2(ancho * 0.5, 0.0)
		r.position = p - r.pivot_offset
		r.rotation = giro
		r.color = col
		r.z_index = z
		r.material = _shader("res://shaders/cono_luz.gdshader", {})
		add_child(r)

	func _pilotos() -> void:
		for d: Array in [[Vector2(1240, 84), Color(1.0, 0.16, 0.12), 0.7, 0.5, 11.0], [Vector2(1196, 128), Color(1.0, 0.16, 0.12), 0.7, 0.5, 6.0],
				[Vector2(3560, S - 438), Color(1.0, 0.16, 0.12), 0.45, 0.3, 7.0]]:
			var p := Piloto.new()
			p.position = d[0]
			p.col = d[1]
			p.ritmo = d[2]
			p.fase = d[3]
			p.radio = d[4]
			p.z_index = -56
			add_child(p)

	func _objetos() -> void:
		# [pieza, x, z, macizo]
		for d: Array in [["cajas", 700.0, 8.0, true], ["motor", 520.0, 22.0, true], ["carro", 250.0, 14.0, true], ["escalera", 1172.0, 6.0, true],
				["remolcador", 1545.0, 18.0, true], ["cajas", 1385.0, 10.0, true], ["bomberos", 2010.0, 14.0, true], ["bidones", 2262.0, 12.0, true],
				["foco", 2350.0, 6.0, false], ["foco_izq", 3075.0, 6.0, false], ["gpu", 2604.0, 32.0, false],
				["extintor", 2478.0, 190.0, false], ["cono", 2590.0, 226.0, false], ["cono", 2860.0, 226.0, false], ["cono", 3096.0, 226.0, false],
				["cartel", 3240.0, 8.0, false], ["cartel_b", 3700.0, 8.0, false], ["manga", 3420.0, 2.0, false]]:
			var o := Objeto.new()
			o.que = d[0]
			o.wx = d[1]
			o.wz = d[2]
			_en(o)
			if d[3]:
				var w: float = Objeto.ANCHO[o.que]
				macizos.append(Vector3(o.wx - w, o.wx + w, o.wz + 6.0))
		# el fuselaje del caza: se rodea por delante, no se atraviesa
		macizos.append(Vector3(CAZA_X - 300.0, CAZA_X + 330.0, 78.0))

	func _gente() -> void:
		# [oficio, papel, x, z, mira]
		for d: Array in [["mecanico", "taza", 610.0, 30.0, -1], ["mecanico", "inclinado", 412.0, 30.0, 1], ["tecnico", "paseo", 900.0, 34.0, 1],
				["tecnico", "tablilla", 1112.0, 14.0, -1], ["mecanico", "senala", 1462.0, 24.0, 1],
				["bombero", "jarras", 1822.0, 26.0, 1], ["bombero", "saluda", 2168.0, 34.0, -1],
				["tecnico", "tablilla", 2706.0, 38.0, -1], ["mecanico", "agachado", CAZA_X + 262.0, 104.0, -1],
				["senalero", "atento", CAZA_X + 480.0, 196.0, -1]]:
			var p := Personal.new()
			p.level = level
			p.oficio = d[0]
			p.papel = d[1]
			p.wx = d[2]
			p.wz = d[3]
			p.mira = d[4]
			_en(p)
			if p.papel == "atento":
				senalero = p
			elif p.papel == "agachado":
				de_morro = p

	## Lo que lleva el viento: polvo a contraluz, bruma baja y vapor del generador.
	func _aire() -> void:
		if not _bajo:
			_banda(560.0, 190.0, 0.5, -88, Color(0.72, 0.36, 0.26, 0.42), Vector2(0.01, 0.0))
			_banda(640.0, 250.0, 0.0, 330, Color(0.86, 0.56, 0.4, 0.1), Vector2(0.03, 0.0), Vector2(1.6, 0.6), 0.36)
		var polvo := _motas(Vector2(0, 640), Vector2(1300, 300), Vector2(46, -5), 16 if _bajo else 60, Color(1.0, 0.78, 0.55, 0.4), Vector2(0.012, 0.034), 7.0)
		_plano(polvo, 1.0, 340)
		if not _bajo:
			var vapor := _motas(Vector2(2246, 628), Vector2(8, 4), Vector2(34, -46), 14, Color(0.6, 0.58, 0.64, 0.16), Vector2(0.14, 0.42), 3.0, false)
			add_child(vapor)
			vapor.z_index = 60

	func _motas(pos: Vector2, zona: Vector2, dir: Vector2, cuantas: int, col: Color, tam: Vector2, vida: float, suma: bool = true) -> CPUParticles2D:
		var c := CPUParticles2D.new()
		c.position = pos
		c.amount = cuantas
		c.lifetime = vida
		c.preprocess = vida
		c.texture = load("res://assets/art/glow.png")
		c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		c.emission_rect_extents = zona
		c.direction = dir.normalized()
		c.spread = 16.0
		c.gravity = Vector2.ZERO
		c.initial_velocity_min = dir.length() * 0.4
		c.initial_velocity_max = dir.length()
		c.scale_amount_min = tam.x
		c.scale_amount_max = tam.y
		var g := Gradient.new()
		g.set_color(0, Color(col, 0.0))
		g.set_color(1, Color(col, 0.0))
		g.add_point(0.25, col)
		g.add_point(0.7, col)
		c.color_ramp = g
		if suma:
			c.material = Pinta.aditivo()
		return c

	## Hal no atraviesa lo macizo: por el lado se frena y, si entra desde el frente, resbala.
	func choca(h: Actor, x: float, antes: float) -> float:
		for m in macizos:
			var x0: float = m.x - 26.0
			var x1: float = m.y + 26.0
			if h.wz >= m.z + 10.0 or x <= x0 or x >= x1:
				continue
			if antes <= x0:
				x = x0
			elif antes >= x1:
				x = x1
			else:
				h.wz = m.z + 10.0
		return x


# ---------------------------------------------------------------- cielo y lejanía

## Baja el cielo del ocaso a un tono más grave y deja la luz solo en el horizonte.
class Cielo extends Node2D:
	func _draw() -> void:
		K.Pinta.grad(self, Rect2(-2100, -1500, 4200, 1300), Color(0.02, 0.025, 0.06, 0.94), Color(0.03, 0.035, 0.085, 0.86))
		K.Pinta.grad(self, Rect2(-2100, -200, 4200, 560), Color(0.03, 0.035, 0.085, 0.86), Color(0.1, 0.05, 0.1, 0.5))
		K.Pinta.grad(self, Rect2(-2100, 360, 4200, 260), Color(0.1, 0.05, 0.1, 0.5), Color(0.1, 0.04, 0.05, 0.12))
		var g := RandomNumberGenerator.new()
		g.seed = 2007
		for i in 70:
			var p := Vector2(g.randf_range(-1700, 1700), g.randf_range(-300, 260))
			RigBase.mancha(self, p, g.randf_range(1.6, 3.6), Color(0.86, 0.9, 1.0, g.randf_range(0.3, 1.0) * clampf((300.0 - p.y) / 400.0, 0.0, 1.0)))
		# el sol ya está bajo la línea: queda su resplandor, a la derecha
		RigBase.mancha(self, Vector2(620, 640), 640.0, Color(1.0, 0.42, 0.2, 0.3))
		RigBase.mancha(self, Vector2(620, 636), 300.0, Color(1.0, 0.62, 0.34, 0.42))
		RigBase.mancha(self, Vector2(620, 632), 120.0, Color(1.0, 0.84, 0.6, 0.5))


## Un avión que se marcha: luces de posición y estela, muy lejos.
class Avion extends Node2D:
	var t: float = 7.0

	func _process(delta: float) -> void:
		t = fmod(t + delta, 34.0)
		visible = t < 24.0
		if visible:
			queue_redraw()

	func _draw() -> void:
		var k: float = t / 24.0
		var p := Vector2(lerpf(-1500.0, 1500.0, k), lerpf(330.0, 120.0, k))
		var atras := Vector2(-230.0, 16.0)
		draw_primitive(PackedVector2Array([p, p + atras + Vector2(0, -5), p + atras + Vector2(0, 5)]), PackedColorArray([Color(1.0, 0.76, 0.62, 0.32), Color(1.0, 0.7, 0.6, 0.0), Color(1.0, 0.7, 0.6, 0.0)]), PackedVector2Array())
		draw_colored_polygon(PackedVector2Array([p + Vector2(12, 0), p + Vector2(-8, -3), p + Vector2(-15, -10), p + Vector2(-13, 2)]), Color("#1b1420"))
		if fmod(t, 1.1) < 0.12:
			RigBase.mancha(self, p, 12.0, Color(1.0, 0.95, 0.9, 0.9))
		draw_circle(p + Vector2(-13, -9), 1.8, Color(1.0, 0.3, 0.24, 0.5 + 0.5 * sin(t * 4.0)))


## Terreno llano entre la plataforma y las mesetas.
class Campo extends Node2D:
	func _draw() -> void:
		K.Pinta.grad(self, Rect2(-2200, 470, 4400, 140), Color(AIRE, 0.0), Color(AIRE, 0.72))
		K.Pinta.grad(self, Rect2(-2200, 608, 4400, 78), AIRE.darkened(0.3), Color("#1b151d"))
		draw_line(Vector2(-2200, 608), Vector2(2200, 608), Color(CONTRALUZ, 0.35), 2.0)


## Filas de balizas a distinta profundidad: son las que hacen que la pista se pierda a lo lejos.
class Balizas extends Node2D:
	var filas: Array
	var t: float = 0.0

	func _init(f: Array = []) -> void:
		filas = f

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = Pinta.cam_x(self) - position.x
		# todo con la misma textura: una sola orden de dibujo por fila entera
		for f: Array in filas:
			var y: float = f[0]
			var paso: float = f[1]
			var r: float = f[2]
			var i0: int = int(floorf((cx - 1600.0) / paso))
			var i1: int = int(ceilf((cx + 1600.0) / paso))
			# destello que corre hacia la derecha: marca el sentido del despegue
			var salto: int = int(t * 16.0) % 34
			for i in range(i0, i1 + 1):
				var p := Vector2(i * paso, y)
				var col: Color = Color(1.0, 0.9, 0.72) if posmod(i, 3) != 0 else Color(0.5, 0.7, 1.0)
				var pico: bool = posmod(i, 34) == salto
				RigBase.mancha(self, p, r * (7.0 if pico else 3.6), Color(col, 0.75 if pico else 0.3))
				RigBase.mancha(self, p, r * 1.25, col.lightened(0.3))


## Lo más lejano: otra zona de la base, casi del color del aire.
class Horizonte extends Node2D:
	func _draw() -> void:
		if Pinta.ranura(self, "horizonte", FONDOS["horizonte"]):
			return
		var g := RandomNumberGenerator.new()
		g.seed = 71
		var base: float = 622.0
		var x: float = -1700.0
		while x < 2600.0:
			var w: float = g.randf_range(90.0, 210.0)
			var h: float = g.randf_range(18.0, 46.0)
			var col: Color = Color("#2c2029").lerp(AIRE, 0.3)
			if g.randf() < 0.45:
				Pinta.nave(self, x, x + w, base, h * 0.6, h * 0.5, col, col.lerp(CONTRALUZ, 0.12))
			else:
				K.Pinta.grad(self, Rect2(x, base - h, w, h), col.lightened(0.04), col)
			for k in int(w / 34.0):
				if g.randf() < 0.55:
					draw_rect(Rect2(x + 10.0 + k * 34.0, base - h * 0.5, 5, 3), Color(1.0, 0.82, 0.56, 0.75))
			x += w + g.randf_range(20.0, 170.0)
		var sil: Color = Color("#2a1e28").lerp(AIRE, 0.2)
		for a: Array in [[-900.0, 150.0], [-120.0, 190.0], [760.0, 140.0], [1700.0, 200.0]]:
			Pinta.celosia(self, Vector2(a[0], base), Vector2(a[0], base - float(a[1])), 9.0, sil, 12)
			draw_circle(Vector2(a[0], base - float(a[1])), 2.6, Color(1.0, 0.3, 0.24, 0.9))
		# depósito de agua
		for x2: float in [330.0, 2050.0]:
			for s: float in [-18.0, 0.0, 18.0]:
				draw_line(Vector2(x2 + s, base), Vector2(x2 + s * 0.6, base - 78.0), sil, 3.0)
			draw_set_transform(Vector2(x2, base - 92.0), 0.0, Vector2(1.0, 0.72))
			draw_circle(Vector2.ZERO, 30.0, sil)
			draw_arc(Vector2.ZERO, 29.0, -1.4, 0.5, 12, Color(CONTRALUZ, 0.6), 2.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Media distancia: hangares grandes, un transporte, la grúa de la obra y mástiles.
class Medio extends Node2D:
	func _draw() -> void:
		if Pinta.ranura(self, "medio", FONDOS["medio"]):
			return
		var base: float = 644.0
		var col := Color("#211a23")
		for d: Array in [[-1300.0, 380.0, 86.0, 44.0], [-560.0, 300.0, 70.0, 36.0], [420.0, 340.0, 96.0, 50.0], [1130.0, 420.0, 104.0, 54.0], [1980.0, 330.0, 84.0, 40.0], [2700.0, 420.0, 96.0, 50.0]]:
			var x: float = d[0]
			var w: float = d[1]
			var arco: PackedVector2Array = Pinta.nave(self, x, x + w, base, d[2], d[3], col, col.lerp(CONTRALUZ, 0.2))
			draw_polyline(arco.slice(10), Color(CONTRALUZ, 0.55), 2.0, true)
			# puerta con luz dentro
			var p := Rect2(x + w * 0.3, base - float(d[2]) * 0.72, w * 0.4, float(d[2]) * 0.72)
			K.Pinta.grad(self, p, Color("#8a5630"), Color("#e0a262"))
			for k in 5:
				draw_rect(Rect2(p.position.x + p.size.x * k / 5.0, p.position.y, p.size.x / 5.0 - 3.0, p.size.y), Color(0.08, 0.05, 0.07, 0.8 if k in [0, 1, 4] else 0.2))
			RigBase.mancha(self, p.get_center(), w * 0.3, Color(1.0, 0.7, 0.4, 0.18))
		# avión de transporte aparcado: la cola asoma sobre todo
		for tx: float in [820.0, 2420.0]:
			var c: Color = col.lightened(0.05)
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 210, base - 30), Vector2(tx - 190, base - 64), Vector2(tx + 150, base - 66), Vector2(tx + 196, base - 48), Vector2(tx + 204, base - 32), Vector2(tx + 170, base - 18), Vector2(tx - 90, base - 16)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 212, base - 128), Vector2(tx - 168, base - 128), Vector2(tx - 120, base - 62), Vector2(tx - 200, base - 60)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 244, base - 132), Vector2(tx - 150, base - 132), Vector2(tx - 160, base - 124), Vector2(tx - 236, base - 124)]), c)
			draw_polyline(PackedVector2Array([Vector2(tx - 150, base - 132), Vector2(tx - 120, base - 65), Vector2(tx + 150, base - 66), Vector2(tx + 196, base - 48)]), Color(CONTRALUZ, 0.6), 2.0, true)
			for k2 in 2:
				draw_circle(Vector2(tx - 20.0 + k2 * 70.0, base - 34), 11.0, c.darkened(0.3))
			for k3 in 6:
				draw_rect(Rect2(tx - 70.0 + k3 * 30.0, base - 54, 6, 5), Color(1.0, 0.84, 0.58, 0.7))
		# grúa torre
		for gx: float in [1010.0, 3060.0]:
			var cg := Color("#2b2029")
			Pinta.celosia(self, Vector2(gx, base), Vector2(gx, base - 318), 18.0, cg, 16)
			Pinta.celosia(self, Vector2(gx - 74, base - 306), Vector2(gx + 250, base - 306), 14.0, cg, 18)
			draw_line(Vector2(gx, base - 352), Vector2(gx + 210, base - 312), cg, 2.0, true)
			draw_line(Vector2(gx, base - 352), Vector2(gx - 66, base - 312), cg, 2.0, true)
			draw_line(Vector2(gx, base - 318), Vector2(gx, base - 352), cg, 5.0)
			draw_rect(Rect2(gx - 82, base - 302, 30, 26), cg)
			draw_line(Vector2(gx + 176, base - 300), Vector2(gx + 176, base - 172), cg, 1.6)
			draw_rect(Rect2(gx + 158, base - 172, 36, 12), cg)
			for l: Vector2 in [Vector2(gx, base - 354), Vector2(gx + 250, base - 312)]:
				RigBase.mancha(self, l, 10.0, Color(1.0, 0.25, 0.2, 0.6))
				draw_circle(l, 2.6, Color(1.0, 0.4, 0.34))


## Antena de radar que gira a media distancia.
class Giro extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var col := Color("#2b212b")
		for x: float in [160.0, 1760.0]:
			var p := Vector2(x, 644.0)
			Pinta.celosia(self, p, p + Vector2(0, -172), 26.0, col, 9)
			draw_rect(Rect2(p + Vector2(-22, -184), Vector2(44, 13)), col)
			var k: float = cos(t * 0.9 + x)
			var w: float = maxf(6.0, absf(k) * 58.0)
			var c: Vector2 = p + Vector2(0, -206)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-w, -17), c + Vector2(w, -17), c + Vector2(w * 0.9, 15), c + Vector2(-w * 0.9, 15)]), col.lerp(CONTRALUZ, 0.24 * maxf(0.0, k)))
			draw_line(c + Vector2(-w, -17), c + Vector2(w, -17), Color(CONTRALUZ, 0.6), 2.0)
			draw_line(c, p + Vector2(0, -184), col, 5.0)


## Vía de servicio: cazas en fila, contenedores, vallado y mástiles de luz.
class Servicio extends Node2D:
	func _draw() -> void:
		if Pinta.ranura(self, "servicio", FONDOS["servicio"]):
			return
		var base: float = 672.0
		K.Pinta.grad(self, Rect2(-2200, base - 12, 8800, 24), Color("#2a2129"), Color("#17131a"))
		var col := Color("#1a161e")
		for x: float in [2180.0, 2440.0, 2700.0, 3600.0, 3860.0, 4120.0]:
			Pinta.caza(self, Vector2(x, base), -0.72, col, Color(CONTRALUZ, 0.6))
		# contenedores
		for d: Array in [[840.0, Color("#3a2620")], [1650.0, Color("#23303a")], [1960.0, Color("#3a2620")], [3140.0, Color("#2a2c34")], [3300.0, Color("#3a2620")]]:
			for f in 2:
				if f == 1 and float(d[0]) > 3200.0:
					continue
				var r := Rect2(float(d[0]) + f * 16.0, base - 52.0 - f * 52.0, 138, 50)
				K.Pinta.grad(self, r, (d[1] as Color).lightened(0.05 * f), (d[1] as Color).darkened(0.4))
				for k in 11:
					draw_line(r.position + Vector2(8.0 + k * 12.0, 3), r.position + Vector2(8.0 + k * 12.0, 47), Color(0, 0, 0, 0.28), 2.0)
				draw_line(r.position, Vector2(r.end.x, r.position.y), Color(CONTRALUZ, 0.45), 1.6)
		# vallado
		var vx: float = -900.0
		while vx < 5400.0:
			draw_line(Vector2(vx, base - 34), Vector2(vx, base), Color(0.06, 0.05, 0.07, 0.8), 2.0)
			vx += 46.0
		for y: float in [-33.0, -22.0, -11.0]:
			draw_line(Vector2(-900, base + y), Vector2(5400, base + y), Color(0.06, 0.05, 0.07, 0.55), 1.2)
		for mx: float in [-200.0, 760.0, 1480.0, 2320.0, 3060.0, 3760.0, 4500.0]:
			draw_line(Vector2(mx, base), Vector2(mx, base - 250), col.lightened(0.04), 5.0)
			draw_rect(Rect2(mx - 20, base - 260, 40, 12), col)
			Pinta.haz(self, Vector2(mx, base - 248), PI * 0.5, 0.42, 250.0, Color(1.0, 0.82, 0.54, 0.26))
			RigBase.mancha(self, Vector2(mx, base - 248), 26.0, Color(1.0, 0.86, 0.6, 0.6))
			for s: float in [-12.0, 0.0, 12.0]:
				draw_circle(Vector2(mx + s, base - 248), 3.0, Color(1.0, 0.95, 0.82))


## Vehículo que recorre la vía de servicio con los faros puestos.
class Vehiculo extends Node2D:
	const VUELTA := 6200.0
	var que: String = "cisterna"
	var vel: float = 80.0
	var fase: float = 0.0
	var y: float = 668.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var x: float = fposmod(fase + vel * t, VUELTA) - 1100.0
		var d: float = signf(vel)
		draw_set_transform(Vector2(x, y + 0.8 * sin(t * 9.0)), 0.0, Vector2(d, 1.0))
		var col := Color("#17141a")
		var luz := Color(CONTRALUZ, 0.6)
		match que:
			"cisterna":
				draw_colored_polygon(PackedVector2Array([Vector2(-92, -12), Vector2(-96, -34), Vector2(-86, -50), Vector2(22, -50), Vector2(30, -34), Vector2(26, -12)]), col.lightened(0.04))
				draw_line(Vector2(-86, -50), Vector2(22, -50), luz, 2.0, true)
			"furgon":
				draw_rect(Rect2(-54, -46, 84, 36), col.lightened(0.04))
				draw_line(Vector2(-54, -46), Vector2(30, -46), luz, 2.0, true)
			"remolque":
				for k in 2:
					draw_rect(Rect2(-150.0 + k * 74.0, -16, 62, 6), col)
					Pinta.caja(self, Rect2(-144.0 + k * 74.0, -36, 48, 20), Color("#2b2a30"), 4.0)
				draw_rect(Rect2(-8, -26, 40, 16), col.lightened(0.04))
		if que != "remolque":
			draw_colored_polygon(PackedVector2Array([Vector2(34, -10), Vector2(34, -46), Vector2(56, -46), Vector2(68, -28), Vector2(74, -26), Vector2(74, -10)]), col.lightened(0.02))
			draw_colored_polygon(PackedVector2Array([Vector2(40, -42), Vector2(54, -42), Vector2(63, -29), Vector2(40, -29)]), Color(0.86, 0.62, 0.44, 0.5))
		for rx: float in [-70.0, 54.0] if que != "remolque" else [-120.0, -46.0, 2.0, 24.0]:
			draw_circle(Vector2(rx, -7), 8.0 if que != "remolque" else 5.0, Color("#0a090c"))
		var f := Vector2(74, -18) if que != "remolque" else Vector2(32, -18)
		Pinta.haz(self, f, 0.09, 0.17, 230.0, Color(1.0, 0.92, 0.74, 0.5), 3)
		RigBase.mancha(self, f, 12.0, Color(1.0, 0.94, 0.8, 0.9))
		var tr := Vector2(-94, -20) if que == "cisterna" else (Vector2(-54, -22) if que == "furgon" else Vector2(-150, -14))
		RigBase.mancha(self, tr, 9.0, Color(1.0, 0.2, 0.14, 0.7))
		if que == "remolque" and fmod(t, 0.9) < 0.3:
			RigBase.mancha(self, Vector2(10, -30), 16.0, Color(1.0, 0.62, 0.2, 0.8))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- edificios cercanos

## Un edificio de la plataforma (claves de `RANURAS`).
class Edificio extends Node2D:
	var pieza: String = "hangar_1"

	func _draw() -> void:
		if RANURAS.has(pieza) and Pinta.ranura(self, pieza, RANURAS[pieza]):
			return
		match pieza:
			"deposito":
				_deposito()
			"hangar_2":
				_hangar_2()
			"anexo":
				_anexo()
			"torre":
				_torre()
			"hangar_1":
				_hangar_1()

	## Chapa ondulada: nervios verticales, juntas y chorretones de óxido.
	func _chapa(x0: float, x1: float, alto: Callable, paso: float, semilla: int) -> void:
		var x: float = x0 + paso
		while x < x1:
			var y: float = alto.call(x)
			draw_line(Vector2(x, S), Vector2(x, y), Color(0, 0, 0, 0.3), 3.0)
			draw_line(Vector2(x + 3.5, S), Vector2(x + 3.5, y), Color(1.0, 0.8, 0.7, 0.05), 2.0)
			x += paso
		var g := RandomNumberGenerator.new()
		g.seed = semilla
		for i in int((x1 - x0) / 46.0):
			var ox: float = g.randf_range(x0 + 14.0, x1 - 26.0)
			var oy: float = float(alto.call(ox)) + g.randf_range(8.0, 90.0)
			var ln: float = g.randf_range(50.0, 170.0)
			var c := Color(0.34, 0.16, 0.08, g.randf_range(0.12, 0.34)) if g.randf() < 0.5 else Color(0.02, 0.02, 0.04, 0.3)
			K.Pinta.grad(self, Rect2(ox, oy, g.randf_range(5.0, 18.0), minf(ln, S - oy)), c, Color(c, 0.0))

	func _hangar_1() -> void:
		var x0 := -620.0
		var x1 := 780.0
		var muro := 344.0
		var alza := 158.0
		var alto := func(x: float) -> float: return S - muro - sin(PI * (x - x0) / (x1 - x0)) * alza
		var arco: PackedVector2Array = Pinta.nave(self, x0, x1, S, muro, alza, Color("#1a1a22"), Color("#3a3238"))
		_chapa(x0, x1, alto, 27.0, 11)
		# costillas y remate del techo: el ocaso solo enciende la mitad derecha
		draw_polyline(arco, Color("#0c0c11"), 12.0, true)
		draw_polyline(arco.slice(0, 13), Color(0.5, 0.56, 0.72, 0.35), 2.5, true)
		draw_polyline(arco.slice(12), Color(CONTRALUZ, 0.9), 3.5, true)
		for k: float in [0.2, 0.5, 0.8]:
			var vx: float = lerpf(x0, x1, k)
			var vy: float = alto.call(vx)
			K.Pinta.grad(self, Rect2(vx - 26, vy - 26, 52, 30), ACERO_3, ACERO_0)
			draw_line(Vector2(vx - 26, vy - 26), Vector2(vx + 26, vy - 26), Color(CONTRALUZ, 0.7), 2.0)
		# frontón: franja de la empresa y placas
		var r: Rect2 = PUERTA
		K.Pinta.grad(self, Rect2(r.position.x - 60, r.position.y - 46, r.size.x + 120, 46), ACERO_2, ACERO_0)
		K.Pinta.grad(self, Rect2(r.position.x - 60, r.position.y - 52, r.size.x + 120, 9), NARANJA, NARANJA.darkened(0.45))
		draw_rect(r, Color("#0a0a0f"))
		# ventanas altas a los lados
		for s: Array in [[-560.0, 3], [672.0, 1]]:
			for k in int(s[1]):
				var v := Rect2(float(s[0]) + k * 62.0, S - 300, 48, 66)
				draw_rect(v.grow(4.0), ACERO_0)
				K.Pinta.grad(self, v, Color("#7a4c2c") if k != 1 else Color("#1c2230"), Color("#c98a4e") if k != 1 else Color("#11141c"))
				draw_line(v.position + Vector2(24, 0), v.position + Vector2(24, 66), ACERO_0, 3.0)
				draw_line(v.position + Vector2(0, 33), v.position + Vector2(48, 33), ACERO_0, 3.0)
		# puerta de personal, manguera y cuadro eléctrico a la derecha
		draw_rect(Rect2(690, S - 136, 66, 136), ACERO_0)
		K.Pinta.grad(self, Rect2(695, S - 131, 56, 131), Color("#3f3a40"), Color("#1c1a20"))
		draw_rect(Rect2(706, S - 116, 34, 26), Color(1.0, 0.8, 0.5, 0.7))
		K.Pinta.grad(self, Rect2(648, S - 112, 28, 38), Color("#7c2a22"), Color("#4a1814"))

	func _anexo() -> void:
		var r := Rect2(842, S - 176, 276, 176)
		Pinta.q(self, r, Color("#25252e"), Color("#3a3339"), Color("#1c191f"), Color("#121218"))
		draw_rect(Rect2(r.position + Vector2(-8, -12), Vector2(r.size.x + 16, 14)), ACERO_0)
		draw_line(r.position + Vector2(-8, -12), Vector2(r.end.x + 8, r.position.y - 12), Color(CONTRALUZ, 0.7), 2.5)
		# climatización y barandilla en la azotea
		for x: float in [868.0, 1010.0]:
			Pinta.caja(self, Rect2(x, S - 224, 74, 36), Color("#33333c"), 7.0)
			draw_circle(Vector2(x + 24, S - 206), 13.0, ACERO_0)
			draw_arc(Vector2(x + 24, S - 206), 12.0, 0, TAU, 18, ACERO_4, 1.5, true)
		draw_line(Vector2(1096, S - 188), Vector2(1096, S - 290), ACERO_3, 3.0)
		draw_line(Vector2(1084, S - 262), Vector2(1108, S - 262), ACERO_3, 2.0)
		# tres ventanas con persiana; en la del medio hay alguien
		for k in 2:
			var v := Rect2(858.0 + k * 46.0, S - 146, 38, 62)
			draw_rect(v.grow(4.0), ACERO_0)
			K.Pinta.grad(self, v, Color("#f0b872"), Color("#a8642f"))
			if k == 1:
				draw_circle(v.position + Vector2(19, 30), 9.0, Color("#33201a"))
				draw_rect(Rect2(v.position + Vector2(6, 38), Vector2(27, 24)), Color("#33201a"))
			for l in 6:
				draw_line(v.position + Vector2(0, 5.0 + l * 6.0), v.position + Vector2(38, 5.0 + l * 6.0), Color(0.1, 0.05, 0.04, 0.45), 2.0)
		# pizarra de vuelos iluminada: primer punto de interés de la plataforma
		var p := Rect2(952, S - 152, 136, 92)
		draw_rect(p.grow(6.0), Color("#4a3322"))
		K.Pinta.grad(self, p, Color("#24332e"), Color("#16211e"))
		draw_string(LETRA, p.position + Vector2(9, 19), "VUELOS DE PRUEBA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.9, 0.84, 0.92))
		for l2: Array in [["PROTOTIPO 7", 40.0], ["PISTA 07", 57.0], ["TECHO 12 000 m", 74.0]]:
			draw_string(LETRA, p.position + Vector2(9, float(l2[1])), l2[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.86, 0.88, 0.82, 0.72))
		draw_line(p.position + Vector2(9, 80), p.position + Vector2(104, 77), Color(1.0, 0.72, 0.4, 0.8), 2.0, true)
		draw_rect(Rect2(p.position + Vector2(38, -18), Vector2(60, 6)), ACERO_4)
		Pinta.haz(self, p.position + Vector2(68, -12), PI * 0.5, 0.66, 130.0, Color(1.0, 0.86, 0.6, 0.42))

	func _torre() -> void:
		# edificio de apoyo
		var b := Rect2(1126, S - 118, 226, 118)
		Pinta.q(self, b, Color("#22222b"), Color("#372f36"), Color("#1a171d"), Color("#111116"))
		draw_line(b.position, Vector2(b.end.x, b.position.y), Color(CONTRALUZ, 0.65), 2.5)
		draw_rect(Rect2(1206, S - 86, 68, 86), ACERO_0)
		K.Pinta.grad(self, Rect2(1212, S - 80, 56, 80), Color("#e8ae6a"), Color("#8f552b"))
		draw_line(Vector2(1240, S - 80), Vector2(1240, S), ACERO_0, 4.0)
		for k in 2:
			draw_rect(Rect2(1140.0 + k * 162.0, S - 78, 36, 30), Color("#15181f"))
		# fuste, algo más ancho abajo
		var y1: float = S - 446.0
		draw_polygon(PackedVector2Array([Vector2(1204, y1), Vector2(1276, y1), Vector2(1284, S - 118), Vector2(1196, S - 118)]),
			PackedColorArray([Color("#22232c"), Color("#4a3b3e"), Color("#322a31"), Color("#15151c")]))
		draw_line(Vector2(1276, y1), Vector2(1284, S - 118), Color(CONTRALUZ, 0.75), 2.5, true)
		for i in 7:
			var y: float = S - 160.0 - i * 42.0
			draw_line(Vector2(1200, y), Vector2(1280, y), Color(0, 0, 0, 0.35), 2.0)
			draw_rect(Rect2(1232, y - 28, 16, 18), Color(1.0, 0.8, 0.5, 0.75) if i % 3 != 1 else Color("#0f1117"))
		# escalera exterior con jaula
		for i2 in 26:
			draw_line(Vector2(1208, y1 + 12.0 + i2 * 12.0), Vector2(1220, y1 + 12.0 + i2 * 12.0), Color(0, 0, 0, 0.45), 2.0)
		# galería y cabina acristalada, que vuela hacia fuera
		draw_colored_polygon(PackedVector2Array([Vector2(1200, y1 + 4), Vector2(1280, y1 + 4), Vector2(1314, y1 - 22), Vector2(1166, y1 - 22)]), ACERO_1)
		draw_rect(Rect2(1152, y1 - 32, 176, 11), ACERO_2)
		draw_line(Vector2(1152, y1 - 32), Vector2(1328, y1 - 32), Color(CONTRALUZ, 0.6), 2.0)
		for i3 in 12:
			draw_line(Vector2(1154.0 + i3 * 15.6, y1 - 32), Vector2(1154.0 + i3 * 15.6, y1 - 56), ACERO_3, 1.6)
		var c0: float = y1 - 32.0
		var c1: float = y1 - 104.0
		draw_polygon(PackedVector2Array([Vector2(1158, c1), Vector2(1322, c1), Vector2(1306, c0), Vector2(1174, c0)]),
			PackedColorArray([Color("#5a4a3a"), Color("#8a6440"), Color("#f2bc78"), Color("#c88848")]))
		# controladores y pantallas dentro
		for hx: float in [1204.0, 1272.0]:
			draw_circle(Vector2(hx, c0 - 38), 8.0, Color("#23181a"))
			draw_colored_polygon(PackedVector2Array([Vector2(hx - 13, c0), Vector2(hx - 11, c0 - 27), Vector2(hx + 11, c0 - 27), Vector2(hx + 13, c0)]), Color("#23181a"))
		draw_rect(Rect2(1176, c0 - 14, 128, 14), Color("#2a1d1c"))
		draw_rect(Rect2(1226, c0 - 24, 24, 13), Color(0.5, 0.86, 0.74, 0.85))
		for i4 in 6:
			var u: float = i4 / 5.0
			draw_line(Vector2(lerpf(1158, 1322, u), c1), Vector2(lerpf(1174, 1306, u), c0), ACERO_0, 4.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(1206, c1), Vector2(1226, c1), Vector2(1206, c0), Vector2(1196, c0)]), Color(1, 1, 1, 0.1))
		# techo, antenas y soporte del faro
		draw_colored_polygon(PackedVector2Array([Vector2(1146, c1), Vector2(1334, c1), Vector2(1318, c1 - 16), Vector2(1162, c1 - 16)]), ACERO_1)
		draw_line(Vector2(1162, c1 - 16), Vector2(1318, c1 - 16), Color(CONTRALUZ, 0.8), 2.5)
		draw_line(Vector2(1240, c1 - 16), Vector2(1240, 86), ACERO_3, 4.0)
		draw_line(Vector2(1196, c1 - 16), Vector2(1196, 128), ACERO_3, 2.5)
		draw_line(Vector2(1300, c1 - 16), Vector2(1300, 96), ACERO_3, 2.0)
		for a in 3:
			draw_line(Vector2(1230.0 - a * 3.0, 96.0 + a * 9.0), Vector2(1250.0 + a * 3.0, 96.0 + a * 9.0), ACERO_3, 2.0)
		draw_rect(Rect2(1272, c1 - 30, 24, 14), ACERO_2)
		RigBase.mancha(self, Vector2(1240, c0 - 30), 68.0, Color(1.0, 0.72, 0.42, 0.26))

	func _hangar_2() -> void:
		var r := Rect2(1430, S - 316, 740, 316)
		# cubierta en dientes de sierra
		for k in 4:
			var x: float = r.position.x + k * 185.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y), Vector2(x + 185, r.position.y), Vector2(x + 185, r.position.y - 58)]), Color("#24232c"))
			Pinta.q(self, Rect2(x + 170, r.position.y - 52, 15, 52), Color("#6a4636"), Color("#a56a44"), Color("#5a3c30"), Color("#3a2a28"))
			draw_line(Vector2(x, r.position.y), Vector2(x + 185, r.position.y - 58), Color(CONTRALUZ, 0.5), 2.0, true)
		Pinta.q(self, r, Color("#1e1e27"), Color("#383138"), Color("#1b181e"), Color("#101015"))
		_chapa(r.position.x, r.end.x, func(_x: float) -> float: return S - 316.0, 31.0, 23)
		draw_line(r.position, Vector2(r.end.x, r.position.y), Color(CONTRALUZ, 0.55), 2.5)
		draw_line(Vector2(r.end.x, r.position.y), r.end, Color(CONTRALUZ, 0.5), 3.0)
		# portón corredero entreabierto: luz fría y el siguiente prototipo bajo una lona
		var p := Rect2(1500, S - 250, 600, 250)
		draw_rect(p.grow_individual(8, 14, 8, 0), ACERO_0)
		for k2 in 6:
			var h := Rect2(p.position.x + k2 * 100.0, p.position.y, 98, 250)
			if k2 == 2 or k2 == 3:
				continue
			Pinta.q(self, h, Color("#2a2a34"), Color("#3a363e"), Color("#201d23"), Color("#17171d"))
			draw_rect(Rect2(h.position + Vector2(12, 20), Vector2(74, 90)), Color(0, 0, 0, 0.16))
			draw_rect(Rect2(h.position + Vector2(12, 128), Vector2(74, 98)), Color(0, 0, 0, 0.16))
			draw_line(Vector2(h.end.x, h.position.y), h.end, Color(0, 0, 0, 0.6), 3.0)
		var dentro := Rect2(1700, S - 250, 198, 250)
		K.Pinta.grad(self, dentro, Color("#1b2634"), Color("#6d8aa6"))
		for k3 in 3:
			draw_rect(Rect2(1712.0 + k3 * 62.0, S - 236, 48, 5), Color(0.86, 0.94, 1.0, 0.95))
		draw_colored_polygon(PackedVector2Array([Vector2(1700, S - 24), Vector2(1700, S - 96), Vector2(1740, S - 128), Vector2(1798, S - 146), Vector2(1850, S - 118), Vector2(1898, S - 108), Vector2(1898, S - 24)]), Color("#39485a"))
		for k4 in 5:
			draw_line(Vector2(1722.0 + k4 * 36.0, S - 112.0), Vector2(1714.0 + k4 * 40.0, S - 26), Color(0.05, 0.08, 0.12, 0.4), 4.0, true)
		draw_line(Vector2(1740, S - 128), Vector2(1798, S - 146), Color(0.8, 0.9, 1.0, 0.5), 2.5, true)
		K.Pinta.grad(self, Rect2(1700, S - 26, 198, 26), Color("#2a3644"), Color("#4c6076"))
		for x2: float in [1550.0, 2040.0]:
			draw_rect(Rect2(x2 - 20, S - 276, 40, 7), ACERO_4)
			Pinta.haz(self, Vector2(x2, S - 270), PI * 0.5, 0.5, 210.0, Color(1.0, 0.8, 0.52, 0.34))
			RigBase.mancha(self, Vector2(x2, S - 268), 18.0, Color(1.0, 0.86, 0.6, 0.7))

	func _deposito() -> void:
		# muro de contención, dos tanques y tuberías
		for d: Array in [[2236.0, 96.0, 214.0], [2350.0, 110.0, 178.0]]:
			var x: float = d[0]
			var w: float = d[1]
			var h: float = d[2]
			Pinta.cilindro(self, x, S, w, h, Color("#3d3b44"))
			draw_set_transform(Vector2(x + w * 0.5, S - h), 0.0, Vector2(1.0, 0.16))
			draw_circle(Vector2.ZERO, w * 0.5, Color("#5a4c50"))
			draw_arc(Vector2.ZERO, w * 0.5, 0, TAU, 28, Color(CONTRALUZ, 0.6), 3.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for k: float in [0.33, 0.66]:
				draw_line(Vector2(x, S - h * k), Vector2(x + w, S - h * k), Color(0, 0, 0, 0.35), 2.0)
			draw_rect(Rect2(x + 2, S - h * 0.86, w - 4, 11), Color(NARANJA, 0.8))
			for s in int(h / 13.0):
				draw_line(Vector2(x + w * 0.2, S - 6.0 - s * 13.0), Vector2(x + w * 0.2 + 12.0, S - 6.0 - s * 13.0), Color(0, 0, 0, 0.5), 2.0)
		draw_rect(Rect2(2220, S - 34, 262, 34), Color("#1d1b21"))
		draw_line(Vector2(2220, S - 34), Vector2(2482, S - 34), Color(CONTRALUZ, 0.5), 2.0)
		draw_polyline(PackedVector2Array([Vector2(2332, S - 60), Vector2(2350, S - 60), Vector2(2350, S - 48), Vector2(2470, S - 48), Vector2(2470, S)]), Color("#55525c"), 6.0)
		# rombo de inflamable
		var c := Vector2(2404, S - 104)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -22), c + Vector2(22, 0), c + Vector2(0, 22), c + Vector2(-22, 0)]), Color("#9c2f22"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(7, 0), c + Vector2(4, 9), c + Vector2(-5, 9), c + Vector2(-7, 1)]), Color("#ece2d2"))


## Suciedad y oscuridad donde los edificios tocan el suelo.
class Zocalo extends Node2D:
	func _draw() -> void:
		K.Pinta.grad(self, Rect2(-700, S - 44, 3190, 46), Color(0.02, 0.015, 0.03, 0.0), Color(0.02, 0.015, 0.03, 0.72))


## Mástil de focos de la plataforma.
class Mastil extends Node2D:
	func _draw() -> void:
		var x: float = 0.0
		draw_polygon(PackedVector2Array([Vector2(x - 4, S - 420), Vector2(x + 4, S - 420), Vector2(x + 8, S), Vector2(x - 8, S)]),
			PackedColorArray([Color("#2a2932"), Color("#7a5344"), Color("#4a3a38"), Color("#15151b")]))
		draw_rect(Rect2(x - 14, S - 20, 28, 20), ACERO_1)
		draw_rect(Rect2(x - 46, S - 428, 92, 9), ACERO_1)
		for k in 4:
			var f := Vector2(x - 36.0 + k * 24.0, S - 414)
			draw_colored_polygon(PackedVector2Array([f + Vector2(-9, -8), f + Vector2(9, -8), f + Vector2(7, 8), f + Vector2(-11, 8)]), ACERO_0)
			draw_colored_polygon(PackedVector2Array([f + Vector2(-9, 4), f + Vector2(7, 4), f + Vector2(7, 9), f + Vector2(-11, 9)]), Color(1.0, 0.95, 0.82))
			RigBase.mancha(self, f + Vector2(0, 6), 26.0, Color(1.0, 0.84, 0.56, 0.5))


## El fondo del hangar se mueve menos que la puerta: así el hueco tiene profundidad.
class Deriva extends Node2D:
	func _process(_delta: float) -> void:
		position.x = (Pinta.cam_x(self) - PUERTA.get_center().x) * 0.1


## Fondo del hangar 1, visto a través de la puerta.
class Interior extends Node2D:
	func _draw() -> void:
		if Pinta.ranura(self, "interior", FONDOS["interior"]):
			return
		var y1 := 268.0        # donde la pared toca el suelo del hangar
		K.Pinta.grad(self, Rect2(-400, 0, 1800, y1), Color("#15131a"), Color("#4a3527"))
		# pilares y cerchas
		for k in 9:
			var x: float = -260.0 + k * 175.0
			Pinta.q(self, Rect2(x, 0, 14, y1), Color("#0e0d12"), Color("#3c2c24"), Color("#6a4a32"), Color("#1c1614"))
			Pinta.celosia(self, Vector2(x + 7, 20), Vector2(x + 182, 20), 22.0, Color("#0d0c10"), 7)
			# ventanal alto
			K.Pinta.grad(self, Rect2(x + 44, 48, 98, 44), Color("#5a3a3a"), Color("#8a5442"))
			for m in 3:
				draw_line(Vector2(x + 68.0 + m * 24.0, 48), Vector2(x + 68.0 + m * 24.0, 92), Color("#17130f"), 3.0)
		# estanterías, bandera de la empresa y panel de herramientas
		for x2: float in [40.0, 860.0]:
			for f in 3:
				draw_rect(Rect2(x2, 160.0 + f * 36.0, 150, 5), Color("#1b1614"))
				for b in 6:
					var h: float = 14.0 + 6.0 * float(posmod(b * 5 + f, 3))
					draw_rect(Rect2(x2 + 5.0 + b * 24.0, 160.0 + f * 36.0 - h, 19, h), [Color("#5a3a26"), Color("#33383f"), Color("#6b2f22")][posmod(b + f, 3)])
		K.Pinta.grad(self, Rect2(330, 112, 200, 58), NARANJA.darkened(0.25), NARANJA.darkened(0.5))
		draw_string(LETRA, Vector2(352, 151), "FERRIS", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.95, 0.88, 0.78, 0.85))
		# suelo pulido que recoge las lámparas
		K.Pinta.grad(self, Rect2(-400, y1, 1800, 70), Color("#6a4a30"), Color("#2c221e"))
		for lx: float in [-60.0, 200.0, 470.0, 740.0, 1000.0]:
			draw_line(Vector2(lx, 0), Vector2(lx, 26), Color("#0c0b0e"), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(lx - 9, 26), Vector2(lx + 9, 26), Vector2(lx + 26, 42), Vector2(lx - 26, 42)]), Color("#1d1a1e"))
			Pinta.haz(self, Vector2(lx, 38), PI * 0.5, 0.46, 270.0, Color(1.0, 0.78, 0.46, 0.4))
			RigBase.mancha(self, Vector2(lx, 42), 30.0, Color(1.0, 0.86, 0.6, 0.75))
			Pinta.pozo(self, Vector2(lx, y1 + 26), 90.0, Color(1.0, 0.76, 0.44, 0.34), 0.2)
		# caza en revisión, con el morro abierto y andamio
		Pinta.pozo(self, Vector2(560, 312), 330.0, Color(0.03, 0.02, 0.03, 0.75), 0.1)
		Pinta.caza(self, Vector2(560, 312), 1.7, Color("#33343c"), Color(1.0, 0.84, 0.6, 0.7))
		for k2 in 3:
			draw_line(Vector2(690.0 + k2 * 56.0, 312), Vector2(690.0 + k2 * 56.0, 186), Color("#14120f"), 4.0)
		draw_rect(Rect2(682, 236, 128, 6), Color("#14120f"))
		draw_rect(Rect2(682, 186, 128, 4), Color("#14120f"))
		# gente trabajando, a contraluz
		for d: Array in [[430.0, 312.0, 0.94, 34.0, -84.0, 52.0, -100.0], [262.0, 308.0, 0.9, 20.0, -88.0, 27.0, -64.0], [766.0, 236.0, 0.86, -22.0, -96.0, -38.0, -84.0]]:
			var p := Vector2(d[0], d[1])
			var s: float = d[2]
			var c := Color("#16110f")
			draw_circle(p + Vector2(0, -132) * s, 11.0 * s, c)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -118) * s, p + Vector2(13, -118) * s, p + Vector2(12, -66) * s, p + Vector2(8, 0) * s, p + Vector2(1, 0) * s, p + Vector2(0, -58) * s, p + Vector2(-3, 0) * s, p + Vector2(-11, 0) * s, p + Vector2(-13, -66) * s]), c)
			draw_polyline(PackedVector2Array([p + Vector2(4, -112) * s, p + Vector2(d[3], d[4]) * s, p + Vector2(d[5], d[6]) * s]), c, 8.0 * s, true)


## Soldadura al fondo del taller: destello irregular y chispas, con pausas.
class Soldador extends Node2D:
	var t: float = 0.0
	var chispas: CPUParticles2D = null

	func _ready() -> void:
		var c := CPUParticles2D.new()
		c.amount = 10 if Game.perf() >= 2 else 34
		c.lifetime = 0.7
		c.texture = load("res://assets/art/glow.png")
		c.direction = Vector2(-0.4, -1.0)
		c.spread = 60.0
		c.gravity = Vector2(0, 620)
		c.initial_velocity_min = 60.0
		c.initial_velocity_max = 230.0
		c.scale_amount_min = 0.012
		c.scale_amount_max = 0.03
		c.color = Color(1.0, 0.78, 0.42)
		c.material = Pinta.aditivo()
		add_child(c)
		chispas = c

	func _process(delta: float) -> void:
		t += delta
		position.x = 655.0 + (Pinta.cam_x(self) - PUERTA.get_center().x) * 0.1
		chispas.emitting = fmod(t, 5.2) < 2.6
		queue_redraw()

	func _draw() -> void:
		if not chispas.emitting:
			return
		var f: float = 0.55 + 0.45 * sin(t * 61.0) * sin(t * 37.0)
		RigBase.mancha(self, Vector2.ZERO, 120.0, Color(0.62, 0.8, 1.0, 0.3 * f))
		RigBase.mancha(self, Vector2.ZERO, 22.0, Color(0.92, 0.97, 1.0, f))


## Lo que va por delante del hueco: hojas del portón, rótulo de la empresa y sus lámparas.
class Rotulos extends Node2D:
	func _draw() -> void:
		var r: Rect2 = PUERTA
		if RigBase.sprite(ARTE + "hangar_1.png") == null:
			for d: Array in [[r.position.x - 6.0, 1.0], [r.end.x - 76.0, -1.0]]:
				for k in 2:
					var h := Rect2(float(d[0]) + k * 22.0 * float(d[1]) + (18.0 if float(d[1]) < 0.0 else 0.0), r.position.y, 64, r.size.y)
					Pinta.q(self, h, Color("#24242d"), Color("#3d363c"), Color("#1d1a20"), Color("#141419"))
					draw_line(h.position, Vector2(h.position.x, h.end.y), Color(0, 0, 0, 0.6), 3.0)
					draw_line(Vector2(h.end.x, h.position.y), h.end, Color(CONTRALUZ, 0.35), 2.0)
				# franjas de peligro en el canto
				for s in 7:
					var y: float = S - 100.0 + s * 14.0
					var x: float = r.position.x + 20.0 if float(d[1]) > 0.0 else r.end.x - 32.0
					draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 12, y - 8), Vector2(x + 12, y - 1), Vector2(x, y + 7)]), Color(0.78, 0.55, 0.16, 0.75))
			_rotulo(Vector2(165, S - 398), "FERRIS AIRCRAFT", 66)
			_rotulo(Vector2(-480, S - 176), "1", 130)
			for lx: float in [-90.0, 165.0, 420.0]:
				draw_polyline(PackedVector2Array([Vector2(lx, S - 340), Vector2(lx, S - 382), Vector2(lx + 5, S - 388)]), ACERO_3, 4.0, true)
				draw_colored_polygon(PackedVector2Array([Vector2(lx - 8, S - 386), Vector2(lx + 8, S - 386), Vector2(lx + 22, S - 370), Vector2(lx - 22, S - 370)]), ACERO_0)
				RigBase.mancha(self, Vector2(lx, S - 370), 26.0, Color(1.0, 0.84, 0.56, 0.7))
				RigBase.mancha(self, Vector2(lx, S - 420), 110.0, Color(1.0, 0.72, 0.42, 0.16))
		if RigBase.sprite(ARTE + "hangar_2.png") == null:
			_rotulo(Vector2(1800, S - 276), "HANGAR 2", 34)

	## Letras pintadas sobre chapa: gastadas, no de cartel nuevo.
	func _rotulo(c: Vector2, texto: String, tam: int) -> void:
		var w: float = LETRA.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(c.x - w * 0.5, c.y)
		draw_string(LETRA, p + Vector2(2, 3), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.5))
		draw_string(LETRA, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.8, 0.74, 0.68, 0.9))
		var g := RandomNumberGenerator.new()
		g.seed = texto.length() * 31 + tam
		for i in int(w / 9.0):
			var x: float = p.x + g.randf_range(0.0, w)
			var y: float = p.y - g.randf_range(0.0, tam * 0.74)
			draw_line(Vector2(x, y), Vector2(x + g.randf_range(-2, 2), y + g.randf_range(4.0, tam * 0.3)), Color(0.14, 0.13, 0.17, 0.6), g.randf_range(1.0, 2.6))


## Faro giratorio de aeródromo: blanco por un lado y verde por el otro, como los de verdad.
class Faro extends Node2D:
	const P := Vector2(1284.0, 122.0)
	var t: float = 0.0

	func _ready() -> void:
		material = Pinta.aditivo()

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var a: float = t * 0.75
		for d: Array in [[0.0, Color(1.0, 0.95, 0.82)], [PI, Color(0.36, 1.0, 0.6)]]:
			var b: float = a + float(d[0])
			var lado: float = cos(b)
			var c: Color = d[1]
			# de canto se ve el haz entero; de frente, solo el destello
			Pinta.haz(self, P, -0.05 if lado > 0.0 else PI + 0.05, 0.045 + 0.05 * (1.0 - absf(lado)), 1250.0 * absf(lado), Color(c, 0.3 * absf(lado)), 4)
			var frente: float = pow(maxf(0.0, sin(b)), 14.0)
			RigBase.mancha(self, P, 16.0 + 62.0 * frente, Color(c, 0.25 + 0.5 * frente))


# ---------------------------------------------------------------- suelo

## Plataforma, calle de rodaje y pista 07. La línea amarilla lleva del hangar al Prototipo 7.
class Suelo extends Node2D:
	const X0 := -1400.0
	const X1 := 7600.0
	const EJE := S + 78.0

	func _draw() -> void:
		var g := RandomNumberGenerator.new()
		g.seed = 707
		_losas(g)
		_pista(g)
		_umbral()
		_rodaje()
		_zona_del_caza()
		_uso(g)

	## Tono del asfalto, también por debajo de lo que se ve en una ventana 16:9.
	class Base extends Node2D:
		func _draw() -> void:
			K.Pinta.grad(self, Rect2(X0, S - 6, X1 - X0, 430), Color("#34303a"), Color("#1d1c23"))
			K.Pinta.grad(self, Rect2(X0, S + 424, X1 - X0, 500), Color("#1d1c23"), Color("#0a0a0e"))
			draw_line(Vector2(X0, S - 5), Vector2(X1, S - 5), Color(CONTRALUZ, 0.22), 2.0)

	func _losas(g: RandomNumberGenerator) -> void:
		for y: float in [128.0, 214.0, 318.0]:
			draw_line(Vector2(X0, S + y), Vector2(X1, S + y), Color(0, 0, 0, 0.3), 2.0 + y * 0.006)
			draw_line(Vector2(X0, S + y + 3), Vector2(X1, S + y + 3), Color(1, 0.9, 0.85, 0.035), 1.5)
		var x: float = X0
		while x < X1:
			draw_line(Vector2(x + 34, S + 122), Vector2(x - 60, S + 424), Color(0, 0, 0, 0.3), 3.0, true)
			for f: Array in [[128.0, 86.0], [214.0, 104.0], [318.0, 106.0]]:
				if g.randf() < 0.3:
					var y0: float = S + float(f[0])
					var h: float = f[1]
					var d: float = 34.0 - (float(f[0]) - 122.0) * 0.311
					var c := Color(0, 0, 0, 0.14) if g.randf() < 0.6 else Color(1, 0.92, 0.9, 0.028)
					draw_colored_polygon(PackedVector2Array([Vector2(x + d, y0), Vector2(x + d + 260, y0), Vector2(x + d + 260 - h * 0.311, y0 + h), Vector2(x + d - h * 0.311, y0 + h)]), c)
			x += 260.0

	func _pista(g: RandomNumberGenerator) -> void:
		var r0: float = S + 22.0
		var r1: float = S + 124.0
		K.Pinta.grad(self, Rect2(X0, r0, X1 - X0, r1 - r0), Color("#1c1a21"), Color("#16151b"))
		var x: float = X0
		while x < X1:
			# bordes pintados por tramos: unos aguantan y otros casi no se ven
			for y: float in [r0, r1]:
				draw_line(Vector2(x, y), Vector2(x + 82, y), Color(0.86, 0.83, 0.78, g.randf_range(0.18, 0.7)), 3.0 if y == r0 else 4.0)
			x += 84.0
		x = ceilf(X0 / 220.0) * 220.0
		while x < X1:
			if absf(x + 60.0 - 2330.0) > 260.0:
				draw_rect(Rect2(x, EJE - 3, 128, 6), Color(0.86, 0.83, 0.78, g.randf_range(0.35, 0.7)))
			x += 220.0
		for tx: float in [3340.0, 4100.0, 4900.0]:
			for s: float in [-30.0, -18.0, 18.0, 30.0]:
				draw_rect(Rect2(tx, EJE + s - 3.0, 190, 6), Color(0.86, 0.83, 0.78, g.randf_range(0.3, 0.55)))
		# goma de mil aterrizajes
		for i in 90:
			var gx: float = g.randf_range(2300.0, 7600.0)
			var gy: float = EJE + (-1.0 if g.randf() < 0.5 else 1.0) * g.randf_range(6.0, 30.0)
			var ln: float = g.randf_range(160.0, 620.0)
			var a: float = g.randf_range(0.1, 0.34)
			var w: float = g.randf_range(2.0, 4.5)
			Pinta.q(self, Rect2(gx, gy, ln * 0.4, w), Color(0, 0, 0, 0), Color(0, 0, 0, a), Color(0, 0, 0, a), Color(0, 0, 0, 0))
			Pinta.q(self, Rect2(gx + ln * 0.4, gy, ln * 0.6, w), Color(0, 0, 0, a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, a))

	## Años de trabajo: grietas selladas, parches, aceite y rejillas.
	func _uso(g: RandomNumberGenerator) -> void:
		for i in 60:
			var p := Vector2(g.randf_range(X0, 5200.0), S + g.randf_range(140.0, 400.0))
			var pts := PackedVector2Array([p])
			for k in g.randi_range(4, 9):
				p += Vector2(g.randf_range(18.0, 54.0), g.randf_range(-11.0, 11.0))
				pts.append(p)
			var c := Color(0, 0, 0, g.randf_range(0.3, 0.6))
			var w0: float = g.randf_range(1.5, 4.0)
			draw_polyline(pts, c, w0, true)
		for i2 in 46:
			var a := Vector2(g.randf_range(-600.0, 4200.0), S + g.randf_range(134.0, 380.0))
			var r: float = g.randf_range(14.0, 70.0)
			var ca := Color(0.01, 0.01, 0.015, g.randf_range(0.25, 0.6))
			Pinta.pozo(self, a, r, ca, 0.26)
		for i3 in 14:
			var q0 := Vector2(-500.0 + i3 * 420.0 + g.randf_range(-60.0, 60.0), S + g.randf_range(236.0, 330.0))
			var w: float = g.randf_range(110.0, 240.0)
			draw_colored_polygon(PackedVector2Array([q0, q0 + Vector2(w, 0), q0 + Vector2(w - 14, 44), q0 + Vector2(-14, 44)]), Color(0, 0, 0, 0.2))
		for x: float in [660.0, 1640.0, 3180.0]:
			draw_rect(Rect2(x, S + 262, 116, 24), Color("#08080b"))
			for k2 in 14:
				draw_line(Vector2(x + 5.0 + k2 * 8.2, S + 264), Vector2(x + 3.0 + k2 * 8.2, S + 284), Color("#45434c"), 2.6)
			draw_line(Vector2(x, S + 262), Vector2(x + 116, S + 262), Color(CONTRALUZ, 0.35), 1.5)

	## Umbral y número de pista, tumbados como se ven desde el lateral.
	func _umbral() -> void:
		for k in 9:
			draw_rect(Rect2(2100, S + 30.0 + k * 10.6, 170, 5.4), Color(0.86, 0.83, 0.78, 0.38 + 0.13 * float(posmod(k * 5, 3))))
		draw_set_transform(Vector2(2296, EJE - 32), PI * 0.5, Vector2(0.72, 1.5))
		draw_string(LETRA, Vector2.ZERO, "07", HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color(0.86, 0.83, 0.78, 0.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _rodaje() -> void:
		var am := Color(0.86, 0.64, 0.18, 0.62)
		var ln := PackedVector2Array([Vector2(X0, S + 176), Vector2(1760, S + 176)])
		# curva de entrada a la pista: lleva la mirada hasta el morro del caza
		for i in range(1, 15):
			var k: float = i / 14.0
			ln.append(Vector2(lerpf(1760.0, 2400.0, k), lerpf(S + 176.0, EJE, smoothstep(0.0, 1.0, k))))
		draw_polyline(ln, Color(0, 0, 0, 0.45), 11.0, true)
		draw_polyline(ln, am, 4.5, true)
		draw_line(Vector2(1760, S + 176), Vector2(X1, S + 176), Color(am, 0.3), 3.5)
		# salida del hangar 1
		var sal := PackedVector2Array()
		for i2 in 11:
			var k2: float = i2 / 10.0
			sal.append(Vector2(lerpf(165.0, 520.0, k2 * k2), lerpf(S, S + 176.0, sin(k2 * PI * 0.5))))
		draw_polyline(sal, Color(0, 0, 0, 0.4), 9.0, true)
		draw_polyline(sal, Color(am, 0.5), 3.5, true)
		# balizas azules del borde de la calle
		var x: float = floorf(X0 / 320.0) * 320.0
		while x < X1:
			for y: float in [S + 142.0]:
				draw_circle(Vector2(x + 60, y), 4.0, Color("#0c0f18"))
				draw_circle(Vector2(x + 60, y - 3), 2.6, Color(0.52, 0.72, 1.0))
				RigBase.mancha(self, Vector2(x + 60, y - 3), 15.0, Color(0.3, 0.52, 1.0, 0.5))
			for b: float in [S + 14.0]:
				draw_circle(Vector2(x + 220, b), 2.8, Color(1.0, 0.92, 0.74))
				RigBase.mancha(self, Vector2(x + 220, b), 14.0, Color(1.0, 0.82, 0.5, 0.5))
			x += 320.0

	## Perímetro de seguridad rojo y cable de alimentación del generador al caza.
	func _zona_del_caza() -> void:
		var rojo := Color(0.72, 0.2, 0.14, 0.55)
		var b := PackedVector2Array([Vector2(2440, S + 28), Vector2(2404, S + 246), Vector2(2996, S + 246), Vector2(3046, S + 28)])
		for i in 3:
			var n: int = 7
			for k in n:
				draw_line(b[i].lerp(b[i + 1], float(k) / n), b[i].lerp(b[i + 1], (k + 0.68) / n), rojo, 5.0, true)
		var cable := PackedVector2Array()
		for i2 in 17:
			var u: float = i2 / 16.0
			cable.append(Vector2(lerpf(2540.0, 2622.0, u) - 60.0 * sin(u * PI), lerpf(S + 48.0, S + 116.0, u) + 5.0 * sin(u * 9.0)))
		draw_polyline(cable, Color(0, 0, 0, 0.5), 9.0, true)
		draw_polyline(cable, Color("#0b0b0e"), 5.0, true)
		draw_polyline(cable, Color(1.0, 0.72, 0.5, 0.2), 1.4, true)
		# sombra del Prototipo 7 en el suelo
		Pinta.pozo(self, Vector2(CAZA_X - 30.0, S + 122.0), 350.0, Color(0.01, 0.01, 0.02, 0.72), 0.13)
		Pinta.pozo(self, Vector2(CAZA_X - 170.0, S + 158.0), 220.0, Color(0.01, 0.01, 0.02, 0.6), 0.16)


## Luz de los focos sobre el suelo (aditivo).
class Pozos extends Node2D:
	func _draw() -> void:
		Pinta.pozo(self, Vector2(165, S + 60), 560.0, Color(1.0, 0.66, 0.36, 0.34), 0.2)
		for x: float in MASTILES:
			Pinta.pozo(self, Vector2(x - 78.0, S + 128), 300.0, Color(1.0, 0.72, 0.42, 0.26), 0.26)
		Pinta.pozo(self, Vector2(975, S + 26), 130.0, Color(1.0, 0.76, 0.46, 0.3), 0.24)
		Pinta.pozo(self, Vector2(1800, S + 40), 190.0, Color(0.5, 0.7, 1.0, 0.3), 0.26)
		Pinta.pozo(self, Vector2(CAZA_X, S + 110), 520.0, Color(0.62, 0.76, 1.0, 0.3), 0.24)


# ---------------------------------------------------------------- piezas sueltas

## Cono del perfil Bajo, sin shader.
class HazSimple extends Node2D:
	var dim := Vector2(300, 400)
	var col := Color.WHITE

	func _ready() -> void:
		material = Pinta.aditivo()

	func _draw() -> void:
		Pinta.haz(self, Vector2.ZERO, PI * 0.5, atan2(dim.x * 0.42, dim.y), dim.y, Color(col, col.a * 0.7), 3)


## Luz que parpadea (obstáculo aéreo, girofaro de un vehículo).
class Piloto extends Node2D:
	var col := Color(1.0, 0.2, 0.15)
	var ritmo: float = 0.7
	var fase: float = 0.5
	var radio: float = 8.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var k: float = pow(maxf(0.0, sin(t * ritmo * TAU + fase)), 2.0)
		RigBase.mancha(self, Vector2.ZERO, radio * 3.0, Color(col, 0.1 + 0.6 * k))
		draw_circle(Vector2.ZERO, radio * 0.34, col.lerp(Color.WHITE, 0.5 * k))


## Material de la plataforma. Apoya en su origen y lleva su propia sombra arrojada.
class Objeto extends Actor:
	## Semiancho de lo macizo, para no atravesarlo.
	const ANCHO := {"cajas": 88.0, "motor": 104.0, "carro": 46.0, "escalera": 62.0, "remolcador": 88.0, "bomberos": 196.0, "bidones": 56.0, "gpu": 78.0}
	const ALTO := {"cajas": 118.0, "motor": 108.0, "carro": 82.0, "escalera": 170.0, "remolcador": 84.0, "bomberos": 176.0, "bidones": 84.0, "gpu": 100.0,
		"foco": 236.0, "foco_izq": 236.0, "extintor": 74.0, "cono": 40.0, "cartel": 72.0, "cartel_b": 72.0, "manga": 250.0}
	var que: String = "cajas"

	func _ready() -> void:
		draw_shadow = false
		sync_pos()
		var w: float = maxf(ANCHO.get(que, 0.0), 60.0)
		var h: float = ALTO[que]
		if que == "manga":
			add_child(_pieza())
		else:
			add_child(Horno.fijar(_pieza, Rect2(-w - 90.0 - h * 0.3, -h - 30.0, w * 2.0 + 160.0 + h * 0.3, h + 130.0)))
		if que == "bomberos":
			_girofaro(Vector2(72, -178), Color(1.0, 0.2, 0.12), 0.8, 0.0)
			_girofaro(Vector2(112, -178), Color(1.0, 0.55, 0.16), 0.8, PI)
		elif que == "remolcador":
			_girofaro(Vector2(-52, -92), Color(1.0, 0.6, 0.18), 1.1, 0.0)
		elif que == "gpu":
			_girofaro(Vector2(52, -70), Color(0.4, 1.0, 0.5), 0.4, 0.0)

	func _pieza() -> Node2D:
		var p := Pieza.new()
		p.que = que
		return p

	func _girofaro(p: Vector2, col: Color, ritmo: float, fase: float) -> void:
		var l := Piloto.new()
		l.position = p
		l.col = col
		l.ritmo = ritmo
		l.fase = fase
		add_child(l)


## Dibujo de cada `Objeto`, apoyado en (0, 0). Solo la manga de viento se redibuja.
class Pieza extends Node2D:
	var que: String = "cajas"
	var t: float = 0.0

	func _ready() -> void:
		set_process(que == "manga")

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = Objeto.ANCHO.get(que, 0.0)
		var h: float = Objeto.ALTO[que]
		if w > 0.0:
			Pinta.sombra(self, -w, w, h)
		else:
			Pinta.sombra(self, -14.0, 14.0, h * 0.6)
		var hueco: float = maxf(w, h * 0.5)
		if Pinta.ranura(self, "objeto_" + que, Rect2(-hueco, -h, hueco * 2.0, h)):
			return
		match que:
			"cajas":
				_cajas()
			"motor":
				_motor()
			"carro":
				_carro()
			"escalera":
				_escalera()
			"remolcador":
				_remolcador()
			"bomberos":
				_bomberos()
			"bidones":
				_bidones()
			"gpu":
				_gpu()
			"foco":
				_foco(1.0)
			"foco_izq":
				_foco(-1.0)
			"extintor":
				_extintor()
			"cono":
				_cono()
			"cartel":
				_cartel("7")
			"cartel_b":
				_cartel("6")
			"manga":
				_manga()

	func _cajas() -> void:
		Pinta.caja(self, Rect2(-88, -70, 92, 70), Color("#4c4233"))
		Pinta.caja(self, Rect2(14, -52, 66, 52), Color("#3b4238"))
		Pinta.caja(self, Rect2(-70, -112, 62, 40), Color("#54473a"), 7.0)
		for r: Rect2 in [Rect2(-88, -70, 92, 70), Rect2(14, -52, 66, 52)]:
			for k: float in [0.22, 0.78]:
				draw_line(r.position + Vector2(r.size.x * k, 0), r.position + Vector2(r.size.x * k, r.size.y), Color(0, 0, 0, 0.35), 5.0)
			draw_rect(Rect2(r.position + Vector2(r.size.x * 0.32, r.size.y * 0.3), Vector2(r.size.x * 0.36, 10)), Color(0.86, 0.8, 0.68, 0.4))
		draw_line(Vector2(-70, -92), Vector2(-8, -92), Color(NARANJA, 0.7), 4.0)

	func _motor() -> void:
		# bancada con ruedas y reactor de repuesto sin carenar
		for x: float in [-78.0, 72.0]:
			draw_line(Vector2(x, -12), Vector2(x * 0.7, -44), Color("#7c6420"), 8.0, true)
			Pinta.rueda(self, Vector2(x, -9), 9.0)
		draw_rect(Rect2(-92, -22, 180, 9), Color("#6a5520"))
		var y := -74.0
		for d: Array in [[-104.0, 52.0, 33.0, 33.0], [-52.0, 66.0, 33.0, 27.0], [14.0, 46.0, 27.0, 24.0], [60.0, 44.0, 24.0, 16.0]]:
			var x0: float = d[0]
			var x1: float = x0 + float(d[1])
			var a: float = d[2]
			var b: float = d[3]
			draw_polygon(PackedVector2Array([Vector2(x0, y - a), Vector2(x1, y - b), Vector2(x1, y), Vector2(x1, y + b), Vector2(x0, y + a), Vector2(x0, y)]),
				PackedColorArray([Color("#a98a78"), Color("#b9907a"), Color("#4a4a54"), Color("#15151a"), Color("#101014"), Color("#3c3c46")]))
			draw_line(Vector2(x1, y - b), Vector2(x1, y + b), Color(0, 0, 0, 0.5), 3.0)
		for k in 7:
			draw_line(Vector2(-46.0 + k * 9.0, y - 28.0 + k * 0.7), Vector2(-46.0 + k * 9.0, y + 27.0 - k * 0.7), Color(0, 0, 0, 0.3), 2.0)
		draw_polyline(PackedVector2Array([Vector2(-40, y + 8), Vector2(-14, y + 16), Vector2(20, y + 6), Vector2(54, y + 12)]), Color("#8a5a3a"), 3.0, true)
		# boca de la toma de aire
		draw_set_transform(Vector2(-104, y), 0.0, Vector2(0.3, 1.0))
		draw_circle(Vector2.ZERO, 33.0, Color("#0a0a0d"))
		for k2 in 10:
			draw_line(Vector2.ZERO, Vector2.from_angle(k2 * TAU / 10.0) * 30.0, Color("#3b3b45"), 5.0, true)
		draw_circle(Vector2.ZERO, 9.0, Color("#5a5560"))
		draw_arc(Vector2.ZERO, 33.0, 0, TAU, 26, Color("#8d7a70"), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _carro() -> void:
		Pinta.caja(self, Rect2(-42, -70, 80, 58), Color("#6e2a20"), 8.0)
		for k in 4:
			draw_line(Vector2(-38, -57.0 + k * 13.0), Vector2(34, -57.0 + k * 13.0), Color(0, 0, 0, 0.5), 2.0)
			draw_rect(Rect2(-14, -66.0 + k * 13.0, 24, 3), Color(0.86, 0.8, 0.76, 0.6))
		for x: float in [-32.0, 28.0]:
			Pinta.rueda(self, Vector2(x, -6), 7.0)
		draw_line(Vector2(-20, -78), Vector2(8, -82), Color("#a8a4a0"), 4.0, true)
		draw_line(Vector2(14, -80), Vector2(34, -76), Color("#8a5a2a"), 5.0, true)

	func _escalera() -> void:
		var c := Color("#8c6f28")
		for k in 9:
			var p := Vector2(-48.0 + k * 11.0, -16.0 - k * 14.0)
			draw_rect(Rect2(p, Vector2(20, 4)), c)
			draw_line(p + Vector2(20, 0), p + Vector2(20, 14), c.darkened(0.3), 2.0)
		draw_line(Vector2(-52, -6), Vector2(52, -132), c.darkened(0.2), 5.0, true)
		draw_line(Vector2(-50, -56), Vector2(48, -174), c, 3.0, true)
		draw_line(Vector2(48, -174), Vector2(62, -174), c, 3.0)
		for x: float in [44.0, 60.0]:
			draw_line(Vector2(x, -174), Vector2(x, -6), c.darkened(0.25), 4.0)
		draw_line(Vector2(-46, -10), Vector2(60, -10), c.darkened(0.3), 5.0)
		draw_line(Vector2(-10, -14), Vector2(58, -100), c.darkened(0.45), 2.5, true)
		Pinta.rueda(self, Vector2(-40, -7), 7.0)
		Pinta.rueda(self, Vector2(56, -7), 7.0)

	func _remolcador() -> void:
		draw_polygon(PackedVector2Array([Vector2(-86, -16), Vector2(-86, -46), Vector2(-20, -50), Vector2(10, -44), Vector2(84, -40), Vector2(88, -16)]),
			PackedColorArray([Color("#4a2f16"), Color("#9a6428"), Color("#a86c2c"), Color("#a86c2c"), Color("#c08040"), Color("#5a381a")]))
		draw_line(Vector2(-86, -46), Vector2(-20, -50), Color(CONTRALUZ, 0.7), 2.0, true)
		draw_line(Vector2(10, -44), Vector2(84, -40), Color(CONTRALUZ, 0.7), 2.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-60, -48), Vector2(-64, -80), Vector2(-54, -82), Vector2(-46, -56), Vector2(-18, -54), Vector2(-18, -46)]), Color("#17171b"))
		draw_line(Vector2(4, -46), Vector2(-8, -66), Color("#2a2a30"), 3.0, true)
		draw_arc(Vector2(-10, -67), 8.0, 0, TAU, 14, Color("#2a2a30"), 3.0, true)
		draw_line(Vector2(-52, -46), Vector2(-52, -92), Color("#2a2a30"), 3.0)
		for k in 4:
			draw_colored_polygon(PackedVector2Array([Vector2(66.0 - k * 14.0, -30), Vector2(73.0 - k * 14.0, -30), Vector2(67.0 - k * 14.0, -18), Vector2(60.0 - k * 14.0, -18)]), Color("#17171b"))
		for x: float in [-56.0, 52.0]:
			Pinta.rueda(self, Vector2(x, -14), 15.0)
		draw_line(Vector2(-88, -20), Vector2(-150, -8), Color("#55525c"), 5.0, true)

	func _bomberos() -> void:
		var c := Color("#7a2219")
		Pinta.q(self, Rect2(-194, -140, 250, 118), c.darkened(0.35), c, c.darkened(0.5), c.darkened(0.7))
		draw_polygon(PackedVector2Array([Vector2(56, -22), Vector2(56, -166), Vector2(138, -166), Vector2(176, -96), Vector2(194, -88), Vector2(194, -22)]),
			PackedColorArray([c.darkened(0.6), c.darkened(0.1), c.lerp(CONTRALUZ, 0.35), c.lerp(CONTRALUZ, 0.25), c.lerp(CONTRALUZ, 0.35), c.darkened(0.5)]))
		draw_line(Vector2(-194, -140), Vector2(56, -140), Color(CONTRALUZ, 0.8), 2.5)
		draw_line(Vector2(56, -166), Vector2(138, -166), Color(CONTRALUZ, 0.85), 2.5)
		# franja, cabina y armarios
		draw_rect(Rect2(-194, -78, 388, 9), Color(0.88, 0.84, 0.76, 0.75))
		draw_colored_polygon(PackedVector2Array([Vector2(72, -152), Vector2(108, -152), Vector2(108, -98), Vector2(72, -98)]), Color("#1d2733"))
		draw_colored_polygon(PackedVector2Array([Vector2(114, -152), Vector2(134, -152), Vector2(162, -98), Vector2(114, -98)]), Color("#33424f"))
		draw_colored_polygon(PackedVector2Array([Vector2(118, -150), Vector2(128, -150), Vector2(140, -98), Vector2(126, -98)]), Color(1.0, 0.72, 0.5, 0.28))
		for k in 4:
			var r := Rect2(-184.0 + k * 58.0, -132, 50, 48)
			K.Pinta.grad(self, r, Color("#8f8a88"), Color("#4a474c"))
			for l in 6:
				draw_line(r.position + Vector2(0, 5.0 + l * 8.0), r.position + Vector2(50, 5.0 + l * 8.0), Color(0, 0, 0, 0.35), 1.6)
		draw_rect(Rect2(-184, -62, 226, 30), Color(0, 0, 0, 0.25))
		# monitor de espuma, escala y puente de luces
		draw_line(Vector2(-60, -142), Vector2(-60, -160), Color("#5a565c"), 9.0)
		draw_line(Vector2(-66, -162), Vector2(-6, -176), Color("#8d8680"), 9.0, true)
		draw_line(Vector2(-186, -150), Vector2(-84, -150), Color("#8d8680"), 4.0)
		draw_rect(Rect2(58, -176, 72, 9), Color("#17171b"))
		draw_string(LETRA, Vector2(-152, -42), "RESCATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.9, 0.86, 0.78, 0.8))
		draw_rect(Rect2(-196, -28, 392, 10), Color("#121216"))
		for x: float in [-140.0, -92.0, 124.0]:
			Pinta.rueda(self, Vector2(x, -21), 23.0)
		RigBase.mancha(self, Vector2(192, -58), 20.0, Color(1.0, 0.9, 0.7, 0.75))

	func _bidones() -> void:
		for d: Array in [[-52.0, 0.0, Color("#33465a")], [-8.0, -3.0, Color("#6a3320")], [16.0, 6.0, Color("#33465a")]]:
			var x: float = d[0]
			var y: float = d[1]
			Pinta.cilindro(self, x, y, 40, 68, d[2])
			draw_set_transform(Vector2(x + 20, y - 68), 0.0, Vector2(1.0, 0.24))
			draw_circle(Vector2.ZERO, 20.0, (d[2] as Color).lerp(CONTRALUZ, 0.25))
			draw_arc(Vector2.ZERO, 19.0, 0, TAU, 20, Color(CONTRALUZ, 0.5), 2.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for k: float in [22.0, 46.0]:
				draw_line(Vector2(x, y - k), Vector2(x + 40, y - k), Color(0, 0, 0, 0.4), 3.0)

	func _gpu() -> void:
		Pinta.caja(self, Rect2(-74, -82, 142, 62), Color("#39423c"), 9.0)
		draw_rect(Rect2(-74, -44, 142, 8), Color(NARANJA, 0.9))
		for k in 8:
			draw_line(Vector2(-62.0 + k * 8.0, -74), Vector2(-62.0 + k * 8.0, -50), Color(0, 0, 0, 0.55), 3.0)
		draw_rect(Rect2(14, -74, 46, 24), Color("#101216"))
		for k2 in 3:
			draw_rect(Rect2(18.0 + k2 * 9.0, -69, 6, 6), Color(1.0, 0.72, 0.3, 0.85))
		draw_line(Vector2(-54, -90), Vector2(-54, -104), Color("#5a4a44"), 8.0)
		for x: float in [-48.0, 44.0]:
			Pinta.rueda(self, Vector2(x, -14), 14.0)
		draw_line(Vector2(-76, -18), Vector2(-118, -6), Color("#55525c"), 5.0, true)

	func _foco(d: float) -> void:
		draw_line(Vector2(0, -20), Vector2(0, -206), Color("#4a4a54"), 6.0)
		for x: float in [-34.0, 34.0]:
			draw_line(Vector2(0, -54), Vector2(x, 0), Color("#33333b"), 5.0, true)
		Pinta.caja(self, Rect2(-24, -44, 46, 34), Color("#6a5420"), 5.0)
		for y: float in [-214.0, -188.0]:
			var c := Vector2(9.0 * d, y)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-14 * d, -12), c + Vector2(10 * d, -9), c + Vector2(14 * d, 9), c + Vector2(-9 * d, 13)]), Color("#17171c"))
			draw_line(c + Vector2(10 * d, -9), c + Vector2(14 * d, 9), Color(0.96, 0.98, 1.0), 5.0, true)
			RigBase.mancha(self, c + Vector2(13 * d, 0), 44.0, Color(0.8, 0.9, 1.0, 0.6))

	func _extintor() -> void:
		Pinta.cilindro(self, -13, -8, 26, 50, Color("#8a2a1e"))
		draw_circle(Vector2(0, -58), 13.0, Color("#8a2a1e"))
		draw_line(Vector2(0, -68), Vector2(0, -76), Color("#25252b"), 6.0)
		draw_line(Vector2(-10, -8), Vector2(-26, -70), Color("#25252b"), 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(4, -72), Vector2(22, -60), Vector2(20, -30), Vector2(14, -18)]), Color("#0e0e11"), 4.0, true)
		draw_rect(Rect2(-13, -42, 26, 9), Color(0.9, 0.86, 0.78, 0.7))
		Pinta.rueda(self, Vector2(-9, -8), 8.0)

	func _cono() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 0), Vector2(15, 0), Vector2(12, -5), Vector2(-12, -5)]), Color("#5e2c12"))
		draw_polygon(PackedVector2Array([Vector2(-10, -5), Vector2(-2.5, -40), Vector2(2.5, -40), Vector2(10, -5)]), PackedColorArray([Color("#7a3614"), Color("#a84c1c"), Color("#f08a44"), Color("#d06a2a")]))
		draw_colored_polygon(PackedVector2Array([Vector2(-7.5, -16), Vector2(-5.3, -26), Vector2(5.3, -26), Vector2(7.5, -16)]), Color(0.92, 0.88, 0.8, 0.85))

	## Cartel de distancia restante de pista: miles de pies que quedan.
	func _cartel(n: String) -> void:
		for x: float in [-16.0, 16.0]:
			draw_line(Vector2(x, 0), Vector2(x, -22), Color("#2a2a30"), 4.0)
		draw_rect(Rect2(-26, -72, 52, 52), Color("#0c0c10"))
		draw_rect(Rect2(-26, -72, 52, 52), Color("#55525c"), false, 2.5)
		draw_string(LETRA, Vector2(-13, -31), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(1.0, 0.94, 0.82, 0.95))
		RigBase.mancha(self, Vector2(0, -46), 40.0, Color(1.0, 0.86, 0.6, 0.18))

	func _manga() -> void:
		draw_line(Vector2.ZERO, Vector2(0, -240), Color("#4a4650"), 5.0)
		draw_line(Vector2(2, 0), Vector2(2, -240), Color(CONTRALUZ, 0.5), 1.5)
		var p := Vector2(3, -230)
		var r0: float = 15.0
		for i in 5:
			var baja: float = 2.4 * i + 5.0 * sin(t * 1.7 + i * 0.7) * i * 0.35
			var p2: Vector2 = p + Vector2(25, baja * 0.6)
			var r1: float = r0 - 1.7
			var c: Color = Color("#c65f22") if i % 2 == 0 else Color("#d9cfc0")
			draw_polygon(PackedVector2Array([p + Vector2(0, -r0), p2 + Vector2(0, -r1), p2 + Vector2(0, r1), p + Vector2(0, r0)]), PackedColorArray([c, c, c.darkened(0.55), c.darkened(0.55)]))
			p = p2
			r0 = r1
		RigBase.mancha(self, Vector2(0, -246), 14.0, Color(1.0, 0.3, 0.22, 0.6))


## Personal de tierra: cada uno a lo suyo. Si Hal pasa cerca, quien está libre lo mira.
class Personal extends Actor:
	const PASEO := Vector2(815.0, 1290.0)
	var oficio: String = "mecanico"
	## Pose de `TecnicoRig.POSES`, o «paseo» para el que va y viene por la plataforma.
	var papel: String = "parado"
	var mira: int = 1
	var rig: TecnicoRig
	var t: float = 0.0
	var _paso: float = 0.0
	var _atento: float = 0.0
	var _destino := Vector2.ZERO

	func _ready() -> void:
		draw_shadow = false
		t = fposmod(wx * 0.37, 6.0)
		rig = TecnicoRig.new()
		rig.oficio = oficio
		rig.mano = {"tablilla": "tablilla", "paseo": "tablilla", "taza": "taza", "agachado": "linterna", "atento": "varillas"}.get(papel, "")
		rig.facing = mira
		if papel != "paseo":
			rig.set_pose(TecnicoRig.POSES[_reposo()], 100.0)
			rig.snap_pose()
		add_child(rig)
		sync_pos()

	## El que saluda espera de pie hasta que llega Hal.
	func _reposo() -> String:
		return "parado" if papel == "saluda" else papel

	## El señalero da la salida.
	func da_salida() -> void:
		papel = "salida"
		rig.set_pose(TecnicoRig.POSES["salida"], 7.0)

	## Recoge y se va andando hasta (x, z), donde se queda mirando.
	func retirarse(x: float, z: float) -> void:
		_destino = Vector2(x, z)
		papel = "retirada"
		rig.mano = ""

	func _process(delta: float) -> void:
		t += delta
		var cerca: float = level.hal.wx - wx if level != null else INF
		match papel:
			"retirada":
				_se_retira(delta)
			"paseo":
				_pasea(delta)
			"atento":
				var p: Dictionary = (TecnicoRig.POSES["atento"] as Dictionary).duplicate()
				var s: float = sin(t * 2.4) * 0.28
				p["l_sh"] = float(p["l_sh"]) + s
				p["r_sh"] = float(p["r_sh"]) - s
				rig.set_pose(p, 9.0)
			"taza", "saluda", "jarras":
				if absf(cerca) < 210.0 and not level.cine.active:
					rig.facing = 1 if cerca > 0.0 else -1
					_atento += delta
				else:
					_atento = 0.0
				var saluda: bool = papel != "jarras" and _atento > 0.0 and _atento < 1.7
				rig.set_pose(TecnicoRig.POSES["saluda" if saluda else _reposo()], 7.0)
			"tablilla", "inclinado", "senala":
				var p2: Dictionary = (TecnicoRig.POSES[papel] as Dictionary).duplicate()
				p2["r_el"] = float(p2["r_el"]) + 0.12 * sin(t * 3.1)
				p2["head"] = float(p2["head"]) + 0.1 * sin(t * 0.8)
				rig.set_pose(p2, 8.0)

	func _se_retira(delta: float) -> void:
		var falta: Vector2 = _destino - Vector2(wx, wz)
		if falta.length() < 4.0:
			papel = "jarras"
			rig.facing = -1
			rig.ritmo = 20.0
			return
		var paso: Vector2 = falta.normalized() * minf(118.0 * delta, falta.length())
		wx += paso.x
		wz += paso.y
		mira = 1 if falta.x > 0.0 else -1
		_anda(delta)

	func _pasea(delta: float) -> void:
		wx += 78.0 * delta * mira
		if wx > PASEO.y:
			mira = -1
		elif wx < PASEO.x:
			mira = 1
		_anda(delta)

	func _anda(delta: float) -> void:
		rig.facing = mira
		rig.ritmo = 40.0
		_paso += delta * 5.4
		var s: float = sin(_paso)
		rig.set_pose({"lean": 0.07, "head": 0.1, "l_hip": -s * 0.44, "r_hip": s * 0.44, "l_knee": 0.16 + maxf(0.0, s) * 0.7, "r_knee": 0.16 + maxf(0.0, -s) * 0.7,
			"l_sh": 0.08 + s * 0.36, "l_el": 0.36, "r_sh": 0.45, "r_el": 1.5, "drop": absf(cos(_paso)) * -3.0}, 18.0)
		sync_pos()

	func _draw() -> void:
		Pinta.sombra(self, -13.0, 13.0, 150.0, 0.0, 0.5)


## Tren de aterrizaje del Prototipo 7: solo existe aquí, mientras el caza toca suelo. Al despegar
## se recoge. Se dibuja detrás del fuselaje, sin tocar `jet.gd`.
class Tren extends Actor:
	var jet: Jet
	var _llama: Node2D = null

	func _ready() -> void:
		draw_shadow = false

	func _process(_delta: float) -> void:
		if not is_instance_valid(jet):
			queue_free()
			return
		position = jet.position
		scale = jet.scale
		visible = jet.alt < 130.0
		z_index = jet.z_index - 1
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(1.0 - jet.alt / 110.0, 0.0, 1.0)
		if k <= 0.0:
			return
		for d: Array in [[206.0, 34.0, 11.0], [-34.0, 28.0, 14.0], [8.0, 40.0, 15.0]]:
			var x: float = d[0]
			var y: float = lerpf(-14.0, float(d[1]), k)
			var r: float = d[2]
			draw_line(Vector2(x - 6, -12), Vector2(x, y - r), Color("#5c5a62"), 7.0, true)
			draw_line(Vector2(x + 14, -10), Vector2(x, y - r), Color("#3a3840"), 4.0, true)
			Pinta.rueda(self, Vector2(x, y - r * 0.5), r)
			# calzo delante de la rueda, hasta que se da la salida
			if not jet.engine_on:
				draw_colored_polygon(PackedVector2Array([Vector2(x + r - 1, y + r * 0.5), Vector2(x + r + 14, y + r * 0.5), Vector2(x + r + 2, y - 4)]), Color("#b8862a"))


## Chorro del reactor sobre la pista: luz en el asfalto y polvo que levanta.
class Chorro extends Node2D:
	var jet: Jet
	var t: float = 0.0
	var _polvo: CPUParticles2D

	func _ready() -> void:
		z_index = 62
		material = Pinta.aditivo()
		_polvo = CPUParticles2D.new()
		_polvo.amount = 12 if Game.perf() >= 2 else 44
		_polvo.lifetime = 1.1
		_polvo.local_coords = false
		_polvo.texture = load("res://assets/art/glow.png")
		_polvo.direction = Vector2(-1.0, -0.12)
		_polvo.spread = 14.0
		_polvo.gravity = Vector2(0, -40)
		_polvo.initial_velocity_min = 260.0
		_polvo.initial_velocity_max = 720.0
		_polvo.damping_min = 200.0
		_polvo.damping_max = 420.0
		_polvo.scale_amount_min = 0.12
		_polvo.scale_amount_max = 0.5
		_polvo.color = Color(0.5, 0.38, 0.33, 0.2)
		_polvo.emitting = false
		add_child(_polvo)

	func _process(delta: float) -> void:
		t += delta
		if not is_instance_valid(jet):
			queue_free()
			return
		position = Vector2(jet.wx, Actor.screen_y(jet.wz, 0.0))
		_polvo.position = Vector2(-330, 40)
		_polvo.emitting = jet.engine_on and jet.alt < 160.0
		visible = jet.engine_on
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(1.0 - jet.alt / 420.0, 0.0, 1.0) * (0.85 + 0.15 * sin(t * 47.0))
		Pinta.pozo(self, Vector2(-440, 44), 300.0, Color(1.0, 0.56, 0.24, 0.5 * k), 0.2)
		RigBase.mancha(self, Vector2(-340, -26.0 - jet.alt), 120.0, Color(1.0, 0.6, 0.3, 0.4))


## Primer término, casi en negro y más rápido que la cámara. No sube de la franja inferior: nunca
## tapa a Hal.
class Primer extends Node2D:
	func _ready() -> void:
		add_child(Horno.fijar(func() -> Node2D: return Bultos.new(), Rect2(80.0, 950.0, 4720.0, 176.0)))

	func _process(_delta: float) -> void:
		# en ventanas altas se ve más suelo: baja con el borde inferior del encuadre
		var c := get_viewport().get_camera_2d()
		if c != null:
			position.y = maxf(0.0, c.get_screen_center_position().y + get_viewport_rect().size.y * 0.5 / c.zoom.y - 1100.0)


class Bultos extends Node2D:
	func _draw() -> void:
		var c := Color("#050508")
		var y := 1104.0
		for x: float in [120.0, 1560.0, 2980.0, 4300.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x, y - 74), Vector2(x + 14, y - 84), Vector2(x + 150, y - 84), Vector2(x + 150, y)]), c)
			draw_line(Vector2(x + 14, y - 84), Vector2(x + 150, y - 84), Color(CONTRALUZ, 0.3), 2.0)
			draw_line(Vector2(x + 82, y - 84), Vector2(x + 82, y), Color(0.12, 0.1, 0.13), 3.0)
			for ax: float in [30.0, 104.0]:
				draw_arc(Vector2(x + ax + 14, y - 83), 11.0, PI, TAU, 10, c, 5.0, true)
			var rc := Vector2(x + 222, y - 34)
			draw_circle(rc, 50.0, c)
			draw_arc(rc, 49.0, -2.3, -0.5, 18, Color(CONTRALUZ, 0.32), 2.0, true)
			draw_arc(rc, 33.0, 0, TAU, 24, Color(0.12, 0.1, 0.13), 3.0, true)
			draw_circle(rc, 9.0, Color(0.13, 0.11, 0.14))
			draw_polyline(PackedVector2Array([rc + Vector2(34, 28), Vector2(x + 300, y - 16), Vector2(x + 372, y - 6), Vector2(x + 430, y + 4)]), c, 8.0, true)
		for x2: float in [760.0, 2240.0, 3640.0]:
			# baliza de borde muy cerca del objetivo: mancha de luz desenfocada
			RigBase.mancha(self, Vector2(x2, y - 44), 54.0, Color(0.34, 0.56, 1.0, 0.2))
			RigBase.mancha(self, Vector2(x2, y - 44), 20.0, Color(0.6, 0.78, 1.0, 0.4))
			draw_line(Vector2(x2, y - 34), Vector2(x2, y), c, 12.0)
		# matojos secos en la junta del asfalto
		var g := RandomNumberGenerator.new()
		g.seed = 5
		for m: float in [470.0, 1180.0, 1940.0, 2660.0, 3420.0]:
			for i in 16:
				var b := Vector2(m + g.randf_range(-44.0, 44.0), y)
				draw_line(b, b + Vector2(g.randf_range(-20.0, 26.0), -g.randf_range(26.0, 74.0)), c, 2.6, true)
