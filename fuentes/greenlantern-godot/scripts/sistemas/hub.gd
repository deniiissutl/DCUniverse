class_name Hub
extends RefCounted
## Sistema de HUB recorrible (Prioridad 1): zonas unidas por puertas y con vida propia.
##   Portal    · puerta a otra zona; al acercarse Hal se abre y se ofrece entrar.
##   Charla    · conversación ambiental entre personajes, en globos sobre sus cabezas.
##   Paseo     · un personaje va y viene entre puntos con pausas.
##   Despegue  · un Linterna sale de patrulla y vuelve.
##   Practica  · un Linterna dispara a una diana de luz cada pocos segundos.
## Nada de esto bloquea a Hal ni usa la radio: las charlas callan mientras haya cinemática o
## comunicaciones, y solo habla una a la vez, así que los diálogos no se solapan.
## Todo se crea con `level.decor` o en `level._decor`: `clear_stage` lo libera al salir.

const VERDE := Color(0.5, 1.0, 0.7)


## Puerta a la zona `id`: el nivel recibe el punto de interés «zona_<id>» (`on_poi`).
static func puerta(level: Node, id: String, x: float, rotulo: String, icono: String) -> Portal:
	var p := Portal.new()
	p.level = level
	p.x = x
	p.rotulo = rotulo
	p.icono = icono
	level.decor(p, x, -54)
	var poi: Prop = level.add_poi("zona_" + id, x, 40.0, "Entrar · " + rotulo)
	poi.set_meta("look", "none")
	poi.draw_shadow = false
	return p


## Conversación ambiental: `lineas` = [[índice en `gente`, texto], ...].
static func charla(level: Node, gente: Array, lineas: Array, radio: float = 620.0) -> Charla:
	var c := Charla.new()
	c.level = level
	c.gente = gente
	c.lineas = lineas
	c.radio = radio
	c.z_index = 3950
	level.world.add_child(c)
	level._decor.append(c)
	return c


## `puntos`: [[x, pausa, (mirada -1/1)], ...] en bucle.
static func paseo(level: Node, npc: Node2D, puntos: Array, vel: float = 130.0) -> Paseo:
	var p := Paseo.new()
	p.level = level
	p.npc = npc
	p.puntos = puntos
	p.vel = vel
	level.world.add_child(p)
	level._decor.append(p)
	return p


static func despegue(level: Node, npc: Node2D, cada: float = 14.0, desfase: float = 4.0) -> Despegue:
	var d := Despegue.new()
	d.level = level
	d.npc = npc
	d.cada = cada
	d.t = cada - desfase
	level.world.add_child(d)
	level._decor.append(d)
	return d


static func practica(level: Node, npc: Node2D, x: float, alt: float, cada: float = 2.6) -> Practica:
	var p := Practica.new()
	p.level = level
	p.npc = npc
	p.cada = cada
	p.t = randf() * cada
	p.wx = x
	p.wz = float(npc.get("wz"))
	p.alt = alt
	level.world.add_child(p)
	level._decor.append(p)
	return p


## Puerta de zona: arco de piedra oscura, hojas que se abren y un símbolo encima.
## ¿Entra en pantalla algo que ocupa `radio` a cada lado de `x`? Los decorados animados no se
## redibujan fuera de cuadro: el salón mide varias pantallas.
static func a_la_vista(n: Node2D, x: float, radio: float) -> bool:
	var cam: Camera2D = n.get_viewport().get_camera_2d()
	if cam == null:
		return true
	var medio: float = n.get_viewport_rect().size.x * 0.5 / maxf(cam.zoom.x, 0.01)
	return absf(cam.get_screen_center_position().x - x) < medio + radio


class Portal extends Node2D:
	const ANCHO := 118.0
	const ALTO := 330.0
	var level: Node
	var x: float = 0.0
	var rotulo: String = ""
	var icono: String = ""
	## La puerta lleva al objetivo en curso: su símbolo late más fuerte y lleva una flecha.
	var guia: bool = false
	var abre: float = 0.0
	var t: float = 0.0

	func _ready() -> void:
		var l := UI.label(rotulo, 20, Color(0.78, 1.0, 0.86), true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# los nombres largos van en dos líneas: el dintel no da para más de unas veinte letras
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(230, 64)
		l.size = Vector2(230, 64)
		l.position = Vector2(-115, -ALTO - 66.0)
		add_child(l)

	func _process(delta: float) -> void:
		t += delta
		var cerca: bool = absf(level.hal.wx - x) < 260.0 and level.hal.alt < 200.0
		abre = move_toward(abre, 1.0 if cerca else 0.0, delta * 2.6)
		if Hub.a_la_vista(self, x, 320.0):
			queue_redraw()

	func _draw() -> void:
		var w: float = ANCHO
		var h: float = ALTO
		# marco
		var marco := PackedVector2Array([Vector2(-w - 44, 0), Vector2(-w - 44, -h + 30), Vector2(-w + 10, -h - 74), Vector2(w - 10, -h - 74), Vector2(w + 44, -h + 30), Vector2(w + 44, 0)])
		draw_colored_polygon(marco, Color(0.035, 0.075, 0.065))
		draw_polyline(marco, Color(0.4, 1.0, 0.65, 0.35 + 0.35 * abre), 4.0, true)
		# interior: luz esmeralda en degradado, más fuerte al abrirse
		var luz := Color(0.35, 1.0, 0.6, 0.16 + 0.5 * abre)
		var fondo := Color(0.02, 0.07, 0.05)
		draw_primitive(PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w, 0), Vector2(-w, 0)]),
			PackedColorArray([fondo, fondo, luz, luz]), PackedVector2Array())
		# hojas
		var o: float = abre * (w - 12.0)
		for lado: float in [-1.0, 1.0]:
			var x0: float = o if lado > 0.0 else -w
			var ancho: float = w - o
			draw_rect(Rect2(x0, -h, ancho, h), Color(0.06, 0.12, 0.1))
			draw_rect(Rect2(x0 + 6.0, -h + 14.0, maxf(0.0, ancho - 12.0), h - 28.0), Color(0.045, 0.09, 0.078))
			draw_line(Vector2(lado * o, -h), Vector2(lado * o, 0), Color(0.5, 1.0, 0.7, 0.55), 3.0)
		# luz que sale al suelo
		if abre > 0.02:
			var s0 := Color(0.4, 1.0, 0.65, 0.22 * abre)
			var s1 := Color(0.4, 1.0, 0.65, 0.0)
			draw_primitive(PackedVector2Array([Vector2(-w * abre, 0), Vector2(w * abre, 0), Vector2(w * abre * 1.7, 120), Vector2(-w * abre * 1.7, 120)]),
				PackedColorArray([s0, s0, s1, s1]), PackedVector2Array())
		_simbolo(Vector2(0, -h - 98.0), Color(0.6, 1.0, 0.78, 0.75 + 0.25 * sin(t * 2.0)))
		if guia:
			var y: float = -h - 176.0 + 9.0 * sin(t * 4.0)
			var fc := Color(0.85, 1.0, 0.9, 0.95)
			RigBase.mancha(self, Vector2(0, -h - 98.0), 110.0, Color(0.4, 1.0, 0.6, 0.35 + 0.15 * sin(t * 4.0)))
			draw_polyline(PackedVector2Array([Vector2(-18, y - 12.0), Vector2(0, y + 6.0), Vector2(18, y - 12.0)]), fc, 6.0, true)

	func _simbolo(c: Vector2, col: Color) -> void:
		draw_circle(c, 34.0, Color(0.03, 0.08, 0.065))
		draw_arc(c, 34.0, 0.0, TAU, 32, Color(col, col.a * 0.7), 3.0, true)
		match icono:
			"camara":       # cinco voces en semicírculo
				for i in 5:
					var a: float = PI + (i + 0.5) * PI / 5.0
					draw_circle(c + Vector2(cos(a) * 19.0, sin(a) * 19.0 + 8.0), 4.0, col)
				draw_line(c + Vector2(-16, 14), c + Vector2(16, 14), col, 3.0, true)
			"entreno":      # diana
				draw_arc(c, 19.0, 0.0, TAU, 24, col, 3.0, true)
				draw_arc(c, 10.0, 0.0, TAU, 20, col, 3.0, true)
				draw_circle(c, 3.5, col)
			"archivo":      # cristal de memoria
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -20), c + Vector2(12, -5), c + Vector2(7, 19), c + Vector2(-7, 19), c + Vector2(-12, -5)]), Color(col, col.a * 0.6))
				draw_line(c + Vector2(0, -20), c + Vector2(0, 19), col, 2.0, true)
			"laboratorios": # átomo
				for i in 3:
					draw_set_transform(c, i * PI / 3.0, Vector2(1.0, 0.36))
					draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 28, col, 3.0, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				draw_circle(c, 4.0, col)
			"plataforma":   # despegue
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -20), c + Vector2(13, 2), c + Vector2(5, 2), c + Vector2(5, 14), c + Vector2(-5, 14), c + Vector2(-5, 2), c + Vector2(-13, 2)]), col)
				draw_line(c + Vector2(-16, 20), c + Vector2(16, 20), col, 3.0, true)
			_:              # plaza: la linterna del Cuerpo
				draw_arc(c, 11.0, 0.0, TAU, 24, col, 4.0, true)
				draw_line(c + Vector2(-15, -17), c + Vector2(15, -17), col, 4.0, true)
				draw_line(c + Vector2(-15, 17), c + Vector2(15, 17), col, 4.0, true)


## Conversación ambiental en globos. Empieza al acercarse Hal; si algo más importante habla
## (cinemática o radio), espera y sigue donde estaba.
class Charla extends Node2D:
	const ESPERA := 26.0          # hasta que puede repetirse
	const ANCHO_MAX := 360.0
	## Charla en curso en todo el hub: solo una a la vez.
	static var activa: Charla = null
	var level: Node
	var gente: Array = []
	var lineas: Array = []
	var radio: float = 620.0
	var i: int = -1
	var dichas: int = 0           # líneas dichas (para las pruebas)
	var _t: float = 0.0
	var _pausa: float = 0.8
	var _globo: PanelContainer
	var _texto: Label

	func _ready() -> void:
		_globo = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.0, 0.05, 0.03, 0.82)
		sb.border_color = Color(0.4, 1.0, 0.65, 0.45)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(12)
		_globo.add_theme_stylebox_override("panel", sb)
		_globo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_texto = UI.label("", 22, UI.TEXT)
		_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_globo.add_child(_texto)
		_globo.modulate.a = 0.0
		add_child(_globo)

	func _exit_tree() -> void:
		if activa == self:
			activa = null

	func _hablante() -> Node2D:
		if i < 0 or i >= lineas.size():
			return null
		var n: Variant = gente[int(lineas[i][0])]
		return n if is_instance_valid(n) else null

	func _cerca() -> bool:
		for n: Variant in gente:
			if is_instance_valid(n) and absf(n.wx - level.hal.wx) < radio:
				return true
		return false

	func _libre() -> bool:
		return not level.cine.active and level.hud.radio_libre() and (not is_instance_valid(activa) or activa == self)

	func _process(delta: float) -> void:
		var libre: bool = _libre()
		if i < 0:
			_globo.modulate.a = move_toward(_globo.modulate.a, 0.0, delta * 4.0)
			_pausa = maxf(0.0, _pausa - delta)
			if _pausa <= 0.0 and libre and _cerca():
				activa = self
				_decir(0)
			return
		var n: Node2D = _hablante()
		if n == null or not _cerca():
			_acabar(6.0)
			return
		_globo.modulate.a = move_toward(_globo.modulate.a, 1.0 if libre else 0.0, delta * 5.0)
		_colocar(n)
		if not libre:
			return
		_t -= delta
		if _t <= 0.0:
			if i + 1 < lineas.size():
				_decir(i + 1)
			else:
				_acabar(ESPERA)

	func _decir(k: int) -> void:
		i = k
		dichas += 1
		var txt: String = String(lineas[k][1])
		_t = maxf(2.2, txt.length() / 15.0 + 1.0)
		_globo.modulate.a = 0.0
		var f: Font = _texto.get_theme_font("font")
		var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 4.0
		_texto.custom_minimum_size.x = minf(w, ANCHO_MAX)
		_texto.text = txt
		_globo.reset_size()

	func _acabar(espera: float) -> void:
		i = -1
		_pausa = espera
		if activa == self:
			activa = null

	func _colocar(n: Node2D) -> void:
		var cabeza := Vector2(n.wx, Actor.FLOOR_Y + n.wz - n.alt - 200.0)
		var rig: Variant = n.get("rig")
		if rig is RigBase and not (rig as RigBase).J.is_empty():
			cabeza = to_local((rig as RigBase).joint_global("head")) + Vector2(0, -44.0 * (rig as RigBase).size_mul)
		# el texto con saltos de línea no conoce su altura hasta el fotograma siguiente
		_globo.reset_size()
		_globo.position = cabeza - Vector2(_globo.size.x * 0.5, _globo.size.y + 10.0)


## Ir y venir entre puntos. No empieza un tramo nuevo durante una cinemática.
class Paseo extends Node:
	var level: Node
	var npc: Node2D
	var puntos: Array = []
	var vel: float = 130.0
	var k: int = -1
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(npc) or puntos.is_empty() or level.cine.active:
			return
		if float(npc.get("_walk_t")) > 0.0:
			return
		_t -= delta
		if _t > 0.0:
			return
		k = (k + 1) % puntos.size()
		var p: Array = puntos[k]
		_t = float(p[1])
		npc.call("walk_to", float(p[0]), vel, int(p[2]) if p.size() > 2 else 0)


## Sale de patrulla (se eleva y se pierde de vista) y vuelve a tomar tierra.
class Despegue extends Node:
	const TECHO := 1150.0
	var level: Node
	var npc: Node2D
	var cada: float = 14.0
	var t: float = 0.0
	var fuera: bool = false

	func _process(delta: float) -> void:
		if not is_instance_valid(npc):
			return
		t += delta
		if t < cada:
			return
		t = 0.0
		fuera = not fuera
		var rig: RigBase = npc.get("rig")
		npc.set("hover", true)
		# el tween vive en el personaje: si la zona se cierra a medias, se va con él
		var tw: Tween = npc.create_tween()
		if fuera:
			rig.set_pose(Hal.POSES["raise"], 8.0)
			level.burst("ring", npc.wx, npc.wz, 10.0, Color(0.5, 1.0, 0.7), 0.9)
			tw.tween_property(npc, "alt", TECHO, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			rig.set_pose(Hal.POSES["hover"], 8.0)
			tw.tween_property(npc, "alt", 0.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			var quien: Node2D = npc
			tw.tween_callback(func() -> void:
				quien.set("hover", false)
				(quien.get("rig") as RigBase).set_pose(Hal.POSES["idle"], 6.0))


## Diana de luz a la que tira un Linterna; unas veces acierta y otras no.
class Practica extends Actor:
	var npc: Node2D
	var cada: float = 2.6
	var t: float = 0.0
	var luz: float = 0.0

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func _process(delta: float) -> void:
		luz = maxf(0.0, luz - delta * 1.8)
		if is_instance_valid(npc) and not level.cine.active:
			t -= delta
			if t <= 0.0:
				t = cada * randf_range(0.8, 1.3)
				_tirar()
		sync_pos()
		queue_redraw()

	func _tirar() -> void:
		# fuera de cuadro no se gastan rayos
		if absf(level.cam.position.x - wx) > 1500.0:
			return
		npc.set("facing", 1 if wx > npc.wx else -1)
		level.npc_act(npc, "cast", 0.6)
		var acierta: bool = randf() < 0.65
		var fallo: float = 0.0 if acierta else randf_range(70.0, 130.0) * (1.0 if randf() < 0.5 else -1.0)
		var de := Vector3(npc.wx + float(npc.get("facing")) * 46.0, npc.wz, npc.alt + 150.0)
		level.beam(de, Vector3(wx, wz, alt + fallo), Color(0.45, 1.0, 0.6))
		if acierta:
			luz = 1.0
			level.burst("spark", wx, wz, alt, Color(0.6, 1.0, 0.75), 0.6)

	func _draw() -> void:
		var c := Color(0.45, 1.0, 0.65)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.55, 1.0))
		draw_circle(Vector2.ZERO, 62.0, Color(c, 0.07 + 0.3 * luz))
		for r: float in [60.0, 38.0, 16.0]:
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(c, 0.45 + 0.5 * luz), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
