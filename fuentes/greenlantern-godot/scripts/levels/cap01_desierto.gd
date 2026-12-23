extends RefCounted
## Desierto del Capítulo 1 (vuelo de pruebas, impacto, prueba del anillo y primer vuelo): la misma
## tarde que el aeródromo y la misma noche que el recuerdo de 2007. Todo se tiñe con la noche del
## nivel (`_night_k`) y va anclado a `_ground_shift`, para que recolocar el mundo no se note.
## Perfil Bajo: sin shaders; quedan las dunas, el tendido y el suelo dibujado.

const FONDOS := "res://assets/art/flashback/"
const RUIDO := preload("res://assets/art/flashback/ruido.png")
const S := Actor.FLOOR_Y

const AIRE := [Color(0.78, 0.43, 0.32), Color(0.13, 0.19, 0.32)]        # [ocaso, noche]
const DUNA := [Color(0.34, 0.19, 0.15), Color(0.07, 0.095, 0.15)]
const FILO := [Color(1.0, 0.66, 0.4), Color(0.56, 0.74, 1.0)]


class Paisaje extends Node2D:
	var level: Node2D = null
	var _arena: ColorRect = null
	var _ma: ShaderMaterial = null
	var _mesas: Array[ShaderMaterial] = []
	var _capas: Array[Sprite2D] = []
	var _cielo: Sprite2D = null
	var _noche: float = -1.0
	var _nodos: Array[Node2D] = []
	var _visto: Array = []
	var _parpadeo: int = -1

	func montar(lv: Node2D, capas: Array) -> void:
		level = lv
		process_priority = 5
		for d: Array in [[0.62, 34.0, -62, true], [0.0, 17.0, -51, false]]:
			var n := Dunas.new()
			n.par = d[0]
			n.alto = d[1]
			n.tendido = d[3]
			n.paisaje = self
			n.z_index = d[2]
			add_child(n)
			_nodos.append(n)
		if Game.perf() >= 2:
			return
		# la noche de 2007: la misma luna que se recuerda en el Capítulo 5
		_cielo = Sprite2D.new()
		_cielo.texture = load(FONDOS + "cielo_2007.webp")
		_cielo.z_index = -98
		_cielo.modulate.a = 0.0
		add_child(_cielo)
		_ma = ShaderMaterial.new()
		_ma.shader = preload("res://shaders/arena.gdshader")
		_ma.set_shader_parameter("suelo", load(FONDOS + "desierto_suelo.webp"))
		_ma.set_shader_parameter("ruido", RUIDO)
		_arena = ColorRect.new()
		_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena.material = _ma
		_arena.size = Vector2(4200, 1000)
		_arena.z_index = -52   # bajo `_floor` (-50): los límites de las arenas se pintan ahí
		add_child(_arena)
		for i in capas.size():
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/meseta.gdshader")
			m.set_shader_parameter("ruido", RUIDO)
			m.set_shader_parameter("lejos", 0.62 - 0.26 * i)
			_capas.append((capas[i] as Node).get_child(0) as Sprite2D)
			_mesas.append(m)

	func con_arena() -> bool:
		return _arena != null

	func noche() -> float:
		return clampf(float(level.get("_night_k")), 0.0, 1.0)

	func tono(par: Array) -> Color:
		return (par[0] as Color).lerp(par[1], noche())

	func ancla() -> float:
		return float(level.get("_ground_shift"))

	func _process(_delta: float) -> void:
		var fase: String = level.phase
		var suelo: bool = level._floor_visible()
		visible = fase != "intro"
		for i in _capas.size():
			_capas[i].material = _mesas[i] if visible else null   # el aeródromo tiene su propia luz
		if not visible:
			return
		# solo si algo cambió; la baliza del tendido (capa lejana), diez veces por segundo
		var visto: Array = [level._visible_rect(), noche(), ancla()]
		var tic: int = int(Time.get_ticks_msec() / 100.0)
		for n: Dunas in _nodos:
			n.visible = suelo
			if visto != _visto or (n.tendido and tic != _parpadeo):
				n.queue_redraw()
		_visto = visto
		_parpadeo = tic
		if _arena == null:
			return
		var vr: Rect2 = level._visible_rect()
		var c: Vector2 = vr.get_center()
		var k: float = noche()
		_arena.visible = suelo
		_arena.position = Vector2(c.x - 2100.0, S - 18.0)
		_ma.set_shader_parameter("ancla", ancla())
		var sale: float = clampf(1.0 - float(level.phase_t) / 9.0, 0.0, 1.0) if fase == "ascenso" else 1.0
		_cielo.modulate.a = k * sale
		_cielo.visible = _cielo.modulate.a > 0.01
		var e: float = maxf(vr.size.x / 2048.0, vr.size.y / 1152.0) * 1.08
		_cielo.scale = Vector2(e, e)
		_cielo.position = c + Vector2(-60.0, -40.0 + 60.0 * clampf((560.0 - c.y) / 900.0, 0.0, 1.0))
		if is_equal_approx(k, _noche):
			return
		_noche = k
		_ma.set_shader_parameter("sombra", Color(0.17, 0.085, 0.075).lerp(Color(0.035, 0.05, 0.085), k))
		_ma.set_shader_parameter("luz", Color(0.8, 0.47, 0.3).lerp(Color(0.25, 0.32, 0.46), k))
		_ma.set_shader_parameter("aire", tono(AIRE).darkened(0.12))
		for i in _mesas.size():
			_mesas[i].set_shader_parameter("lejos", 0.62 - 0.26 * i)
			_mesas[i].set_shader_parameter("aire", tono(AIRE))
			_mesas[i].set_shader_parameter("filo", tono(FILO))
			# el sol se pone a la derecha; la luna sale también por ahí, más alta
			_mesas[i].set_shader_parameter("lado", Vector2(1.0, -0.35).lerp(Vector2(0.8, -1.0), k))


## Loma baja que rompe la línea recta del horizonte. Con `tendido`, además, la línea eléctrica que
## va a la base: la única señal de que aquí trabaja alguien.
class Dunas extends Node2D:
	const PASO := 60.0
	const POSTE := 560.0
	var par: float = 0.0           # 0 = fija en el mundo · 1 = fija en pantalla
	var alto: float = 20.0
	var tendido: bool = false
	var paisaje: Paisaje = null

	func _loma(x: float) -> float:
		return alto * (0.55 + 0.3 * sin(x * 0.0031) + 0.22 * sin(x * 0.0083 + 1.7) + 0.1 * sin(x * 0.021 + par * 9.0))

	func _draw() -> void:
		var vr: Rect2 = paisaje.level._visible_rect()
		var cx: float = vr.get_center().x
		# desfase del plano: con la cámara y con el mundo recolocado
		var dx: float = cx * par + paisaje.ancla() * (1.0 - par)
		var a: float = floorf((vr.position.x - 80.0 - dx) / PASO) * PASO
		var b: float = vr.end.x + 80.0 - dx
		var base: float = S - 14.0
		var cima := PackedVector2Array()
		var x: float = a
		while x <= b + PASO:
			cima.append(Vector2(x + dx, base - _loma(x)))
			x += PASO
		var col: Color = paisaje.tono(DUNA).lerp(paisaje.tono(AIRE), 0.62 if tendido else 0.4)
		var pie: Color = paisaje.tono(DUNA).lerp(paisaje.tono(AIRE), 0.7)
		for i in cima.size() - 1:
			draw_primitive(PackedVector2Array([cima[i], cima[i + 1], Vector2(cima[i + 1].x, base + 14.0), Vector2(cima[i].x, base + 14.0)]),
				PackedColorArray([col, col, pie, pie]), PackedVector2Array())
		draw_polyline(cima, Color(paisaje.tono(FILO), 0.34), 2.0, true)
		if tendido:
			_postes(a, b, dx, base)
		else:
			_matas(a, b, dx, base)

	func _postes(a: float, b: float, dx: float, base: float) -> void:
		var c: Color = paisaje.tono(DUNA).lerp(paisaje.tono(AIRE), 0.3)
		var i: int = int(floorf(a / POSTE)) - 1
		while i * POSTE < b + POSTE:
			var p := Vector2(i * POSTE + dx, base - _loma(i * POSTE) + 6.0)
			var q := Vector2((i + 1) * POSTE + dx, base - _loma((i + 1) * POSTE) + 6.0)
			draw_line(p, p + Vector2(0, -158), c, 5.0)
			for h: float in [-150.0, -128.0]:
				draw_line(p + Vector2(-26, h), p + Vector2(26, h), c, 4.0)
				for s: float in [-22.0, 22.0]:
					var hilo := PackedVector2Array()
					for k in 9:
						var u: float = float(k) / 8.0
						hilo.append((p + Vector2(s, h - 5.0)).lerp(q + Vector2(s, h - 5.0), u) + Vector2(0, 26.0 * sin(u * PI)))
					draw_polyline(hilo, Color(c, 0.7), 1.5, true)
			if posmod(i, 3) == 0:
				var late: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0022 + i)
				RigBase.mancha(self, p + Vector2(0, -162), 13.0, Color(1.0, 0.22, 0.16, 0.16 + 0.5 * late))
			i += 1

	func _matas(a: float, b: float, dx: float, base: float) -> void:
		var c: Color = paisaje.tono(DUNA).darkened(0.35)
		var filo := Color(paisaje.tono(FILO), 0.4)
		var i: int = int(floorf(a / 330.0))
		while i * 330.0 < b:
			var h: int = absi(i * 7919 + 131) % 97
			var p := Vector2(i * 330.0 + h * 2.4 + dx, base - _loma(i * 330.0 + h * 2.4) + 9.0)
			if h % 5 == 0:
				_yuca(p, 0.8 + 0.006 * h, c, filo)
			elif h % 3 != 0:
				for k in 7:
					var an: float = -PI * 0.5 + (k - 3.0) * 0.3
					draw_line(p, p + Vector2.from_angle(an) * (16.0 + float((h * (k + 3)) % 17)), c, 2.5, true)
			else:
				var w: float = 30.0 + h * 0.4
				var pts := PackedVector2Array([p + Vector2(-w, 4), p + Vector2(-w * 0.6, -w * 0.4), p + Vector2(w * 0.1, -w * 0.56), p + Vector2(w * 0.7, -w * 0.3), p + Vector2(w, 4)])
				draw_colored_polygon(pts, c.lightened(0.06))
				draw_polyline(pts.slice(1, 4), filo, 2.0, true)
			i += 1

	## Árbol de Josué.
	func _yuca(p: Vector2, s: float, c: Color, filo: Color) -> void:
		var copa: Array[Vector2] = [Vector2(-34, -92), Vector2(-6, -128), Vector2(30, -104), Vector2(50, -70)]
		draw_line(p, p + Vector2(-2, -58) * s, c, 11.0 * s, true)
		for q: Vector2 in copa:
			var codo: Vector2 = p + Vector2(q.x * 0.4, -56) * s
			var fin: Vector2 = p + q * s
			draw_line(codo, fin, c, 7.0 * s, true)
			for k in 9:
				var an: float = -PI * 0.5 + (k - 4.0) * 0.42
				draw_line(fin, fin + Vector2.from_angle(an) * 18.0 * s, c, 3.0 * s, true)
			draw_arc(fin, 15.0 * s, -1.4, -0.1, 6, filo, 1.5, true)
