class_name GothamMap
extends Control
## Mapa táctico de Gotham (DARK-OS · «2 Mapa de Gotham» y Bat-Ordenador).
## Fondo cartográfico generado con herramientas/mapa_gotham.py y, encima, las
## capas interactivas: iconos de los puntos de interés (ficha táctica al pasar
## el ratón o seleccionar con ←/→) y el punto azul pulsante #2E86FF con halo
## de radar en la UBICACIÓN ACTUAL del jugador.

signal poi_focused(index: int)

const MAP_TEX := "res://assets/sprites/ui/gotham_map.png"
const MAP_SIZE := Vector2(1600, 1000)
const BLUE := Color("#2E86FF")
const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")

## id, nombre, zona, posición en el mapa (px de gotham_map.png), icono, ficha
const POIS := [
	["wayne", "MANSIÓN WAYNE · BATCUEVA", "Costa Norte · Bristol", Vector2(300, 92), "bat",
		"Finca de la familia Wayne sobre los acantilados de Bristol. Bajo ella, la Batcueva: centro de operaciones, taller y archivo. Acceso por el reloj de pie del estudio."],
	["heights", "GOTHAM HEIGHTS", "Isla Norte", Vector2(690, 330), "trees",
		"Barrio residencial de casas antiguas y parques. Poca actividad criminal; buenas azoteas para cruzar la isla sin tocar el suelo."],
	["embalse", "EMBALSE DE GOTHAM", "Isla Norte", Vector2(960, 330), "drop",
		"Reserva de agua de la ciudad. Estaciones de bombeo vigiladas por la división de infraestructuras: objetivo prioritario si alguien quiere poner a Gotham de rodillas."],
	["amusement", "AMUSEMENT MILE", "Isla Norte", Vector2(1240, 330), "wheel",
		"Feria y paseo marítimo en decadencia. Atracciones cerradas, muelle de madera y almacenes donde nadie hace preguntas."],
	["torre", "TORRE WAYNE", "Isla Central · Distrito Financiero", Vector2(880, 585), "tower",
		"Sede de Empresas Wayne. Planta 52: el terminal de Lucius Fox. Ciencias Aplicadas guarda el traje de Kevlar y el Batmóvil militar."],
	["gcpd", "COMISARÍA CENTRAL · GCPD", "Isla Central", Vector2(640, 600), "badge",
		"Cuartel general del GCPD. Jim Gordon trabaja en la séptima planta; bajo el sótano, los túneles donde Enygma montó su guarida."],
	["museo", "MUSEO DE GOTHAM", "Isla Central · Distrito Cultural", Vector2(1120, 605), "museum",
		"Galerías de historia natural y arte. Enygma convirtió la Sala Central en un tablero de acertijos con bombas."],
	["callejon", "CALLEJÓN DEL CRIMEN", "Isla Central · Park Row", Vector2(745, 672), "lamp",
		"Park Row, a la salida del viejo teatro. 1990, 22:47 HRS: aquí murieron Thomas y Martha Wayne. Bruce no ha vuelto a pasar por aquí de día."],
	["eastend", "EAST END", "Isla Sur", Vector2(760, 872), "block",
		"El barrio más castigado de Gotham: almacenes, pisos baratos y tráfico de armas. La primera patrulla de Bruce, sin traje, acabó con una bala del .38."],
	["muelle", "MUELLE 14", "Isla Sur · Puerto", Vector2(1130, 885), "anchor",
		"Territorio de Oswald Cobblepot. Contenedores, grúas y la lancha del Pingüino. Punto de entrada del contrabando de armas en el East End."],
	["ace", "ACE CHEMICALS", "Isla Sur · Zona industrial", Vector2(1360, 852), "tank",
		"Planta química con la Torre de Mezclas y canales de vertidos. Escenario del enfrentamiento final con Edward Nygma."],
	["arkham", "ASILO ARKHAM", "Isla Arkham", Vector2(210, 592), "gate",
		"Hospital psiquiátrico en su propia isla, al oeste, unido a Isla Central por un único puente. Nygma espera allí su evaluación."],
]

## Ubicación por capítulo y parte: [id del punto, rótulo]; "" = fuera de Gotham.
const CHAPTER_SPOTS := {
	1: [["callejon", "CALLEJÓN DEL CRIMEN · 1990"], ["", "SANTUARIO DEL HIMALAYA"]],
	2: [["wayne", "MANSIÓN WAYNE"], ["eastend", "EAST END"], ["wayne", "BATCUEVA"]],
	3: [["torre", "TORRE WAYNE"], ["torre", "CIENCIAS APLICADAS"], ["torre", "TÚNELES BAJO LA TORRE"]],
	4: [["muelle", "MUELLE 14"], ["muelle", "MUELLE 14"], ["gcpd", "AZOTEA DEL GCPD"]],
	5: [["wayne", "BATCUEVA"], ["museo", "MUSEO DE GOTHAM"], ["museo", "SALA CENTRAL"]],
	6: [["gcpd", "COMISARÍA CENTRAL"], ["gcpd", "GUARIDA DE ENYGMA"], ["gcpd", "GUARIDA DE ENYGMA"]],
	7: [["ace", "ACE CHEMICALS"], ["ace", "TORRE DE MEZCLAS"], ["ace", "ACE CHEMICALS"]],
	8: [["wayne", "BATCUEVA"], ["wayne", "MANSIÓN WAYNE"]],
}

var tex: Texture2D
var here: int = -1          # índice en POIS (-1 = fuera del mapa)
var here_label: String = ""
var hover: int = -1
var selected: int = -1
var _t: float = 0.0


func _init() -> void:
	var spot: Array = current_spot()
	here = index_of(String(spot[0]))
	here_label = String(spot[1])


func _ready() -> void:
	tex = load(MAP_TEX)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	process_mode = Node.PROCESS_MODE_ALWAYS
	clip_contents = true
	mouse_exited.connect(func() -> void:
		hover = -1
		if selected >= 0:
			poi_focused.emit(selected))


static func index_of(id: String) -> int:
	for i in POIS.size():
		if String(POIS[i][0]) == id:
			return i
	return -1


## Dónde está el jugador: [id del punto, rótulo] según el Modo Libre, el
## capítulo y la parte activos (o el East End en el nivel de pruebas).
static func current_spot() -> Array:
	var lvl: Node = GameState.level
	if lvl != null and lvl.get("free_roam") == true:
		return ["wayne", "BATCUEVA" if String(lvl.get("zone")) == "cave" else "MANSIÓN WAYNE"]
	if lvl != null and lvl.get("is_chapter") == true:
		var spots: Array = CHAPTER_SPOTS.get(CampaignManager.current_chapter, [])
		if not spots.is_empty():
			return spots[clampi(CampaignManager.current_part, 0, spots.size() - 1)]
	return ["eastend", "EAST END"]


func map_rect() -> Rect2:
	var k: float = minf(size.x / MAP_SIZE.x, size.y / MAP_SIZE.y)
	var sz: Vector2 = MAP_SIZE * k
	return Rect2((size - sz) * 0.5, sz)


func to_screen(p: Vector2) -> Vector2:
	var r := map_rect()
	return r.position + p / MAP_SIZE * r.size


func focus_poi(i: int) -> void:
	selected = clampi(i, 0, POIS.size() - 1)
	poi_focused.emit(selected)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var best: int = -1
		var bd: float = 30.0
		for i in POIS.size():
			var dd: float = to_screen(POIS[i][3]).distance_to(event.position)
			if dd < bd:
				bd = dd
				best = i
		if best != hover:
			hover = best
			if hover >= 0:
				AudioManager.play("ui_move", Vector2.INF, -16.0, 0.0)
				poi_focused.emit(hover)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hover >= 0:
		focus_poi(hover)
		accept_event()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		focus_poi((selected + 1) % POIS.size())
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		focus_poi((selected - 1 + POIS.size()) % POIS.size())
		accept_event()


func _draw() -> void:
	var r := map_rect()
	if tex != null:
		draw_texture_rect(tex, r, false)
	var k: float = r.size.x / MAP_SIZE.x
	for i in POIS.size():
		var p: Vector2 = to_screen(POIS[i][3])
		var lit: bool = i == hover or i == selected
		var rad: float = (15.0 if lit else 12.0) * clampf(k * 1.6, 0.7, 1.4)
		draw_circle(p, rad + 3.0, Color(0, 0, 0, 0.55))
		draw_circle(p, rad, Color("#0b0f15"))
		draw_arc(p, rad, 0.0, TAU, 28, GOLD if lit else Color(STEEL.r, STEEL.g, STEEL.b, 0.7), 2.0 if lit else 1.2, true)
		_icon(String(POIS[i][4]), p, rad * 0.62, GOLD if lit else Color(0.86, 0.8, 0.62))
		if lit:
			var nm: String = String(POIS[i][1])
			var f: Font = UIKit.mono_font()
			var tw: float = f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var lp := Vector2(clampf(p.x - tw * 0.5, r.position.x + 4, r.end.x - tw - 12), p.y - rad - 26)
			draw_rect(Rect2(lp - Vector2(6, 2), Vector2(tw + 12, 20)), Color(0.02, 0.03, 0.05, 0.9))
			draw_rect(Rect2(lp - Vector2(6, 2), Vector2(tw + 12, 20)), Color(GOLD.r, GOLD.g, GOLD.b, 0.7), false, 1.0)
			draw_string(f, lp + Vector2(0, 14), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	_draw_here(r)


## Punto azul de ubicación: núcleo brillante, halo pulsante y barrido de radar.
func _draw_here(r: Rect2) -> void:
	var f: Font = UIKit.mono_font()
	if here < 0:
		# fuera de Gotham (Capítulo 1 · Himalaya): aviso en el borde del mapa
		var msg: String = "UBICACIÓN ACTUAL · FUERA DE GOTHAM · " + here_label
		var tw: float = f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var bp := Vector2(r.end.x - tw - 68, r.end.y - 54)
		draw_rect(Rect2(bp, Vector2(tw + 44, 30)), Color(0.02, 0.03, 0.05, 0.92))
		draw_rect(Rect2(bp, Vector2(tw + 44, 30)), BLUE, false, 1.5)
		draw_circle(bp + Vector2(16, 15), 5.0 + sin(_t * 4.0), BLUE)
		draw_string(f, bp + Vector2(30, 20), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.86, 1.0))
		return
	var c: Vector2 = to_screen(POIS[here][3]) + Vector2(18, 16)
	for j in 3:
		var ph: float = fposmod(_t * 0.7 + j / 3.0, 1.0)
		draw_arc(c, 8.0 + ph * 42.0, 0.0, TAU, 40, Color(BLUE.r, BLUE.g, BLUE.b, (1.0 - ph) * 0.55), 2.0, true)
	var sweep: float = fposmod(_t * 2.2, TAU)
	for j in 10:
		var a0: float = sweep - j * 0.07
		draw_line(c, c + Vector2(cos(a0), sin(a0)) * 34.0, Color(BLUE.r, BLUE.g, BLUE.b, 0.22 * (1.0 - j / 10.0)), 2.0)
	var pulse: float = 1.0 + 0.18 * sin(_t * 5.0)
	draw_circle(c, 12.0 * pulse, Color(BLUE.r, BLUE.g, BLUE.b, 0.25))
	draw_circle(c, 7.5, Color(1, 1, 1, 0.95))
	draw_circle(c, 6.0 * pulse, BLUE)
	# etiqueta
	var t1 := "UBICACIÓN ACTUAL"
	var t2: String = here_label
	var w: float = maxf(f.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 20
	var lp := c + Vector2(22, -4)
	if lp.x + w > r.end.x - 6:
		lp.x = c.x - 22 - w
	lp.y = clampf(lp.y, r.position.y + 6, r.end.y - 50)
	draw_rect(Rect2(lp, Vector2(w, 44)), Color(0.02, 0.03, 0.06, 0.92))
	draw_rect(Rect2(lp, Vector2(w, 44)), BLUE, false, 1.5)
	draw_string(f, lp + Vector2(10, 16), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.55, 0.75, 1.0))
	draw_string(UIKit.bold_font(), lp + Vector2(10, 36), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.92, 0.96, 1.0))


## Iconos vectoriales de cada punto de interés.
func _icon(kind: String, p: Vector2, s: float, col: Color) -> void:
	match kind:
		"bat":
			# murciélago genérico: alas con festón y cuerpo central
			var pts := PackedVector2Array([Vector2(0, -0.35), Vector2(0.18, -0.55), Vector2(0.3, -0.2), Vector2(0.62, -0.45), Vector2(1.1, -0.2),
				Vector2(0.95, 0.05), Vector2(0.72, 0.0), Vector2(0.55, 0.25), Vector2(0.36, 0.08), Vector2(0.2, 0.35), Vector2(0, 0.55),
				Vector2(-0.2, 0.35), Vector2(-0.36, 0.08), Vector2(-0.55, 0.25), Vector2(-0.72, 0.0), Vector2(-0.95, 0.05), Vector2(-1.1, -0.2),
				Vector2(-0.62, -0.45), Vector2(-0.3, -0.2), Vector2(-0.18, -0.55)])
			for i in pts.size():
				pts[i] = p + pts[i] * s
			draw_colored_polygon(pts, col)
		"tower":
			draw_rect(Rect2(p + Vector2(-0.28, -0.75) * s, Vector2(0.56, 1.55) * s), col)
			draw_line(p + Vector2(0, -0.75) * s, p + Vector2(0, -1.05) * s, col, 1.5)
			for j in 3:
				draw_line(p + Vector2(-0.18, -0.45 + j * 0.4) * s, p + Vector2(0.18, -0.45 + j * 0.4) * s, Color(0, 0, 0, 0.6), 1.0)
		"badge":
			var b := PackedVector2Array()
			for j in 10:
				var a: float = -PI / 2 + j * TAU / 10.0
				b.append(p + Vector2(cos(a), sin(a)) * s * (0.9 if j % 2 == 0 else 0.45))
			draw_colored_polygon(b, col)
		"museum":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.9, -0.3) * s, p + Vector2(0, -0.85) * s, p + Vector2(0.9, -0.3) * s]), col)
			for j in 4:
				draw_rect(Rect2(p + Vector2(-0.72 + j * 0.45, -0.2) * s, Vector2(0.18, 0.75) * s), col)
			draw_rect(Rect2(p + Vector2(-0.9, 0.6) * s, Vector2(1.8, 0.2) * s), col)
		"lamp":
			draw_line(p + Vector2(0, 0.9) * s, p + Vector2(0, -0.5) * s, col, 2.0)
			draw_line(p + Vector2(0, -0.5) * s, p + Vector2(0.45, -0.5) * s, col, 2.0)
			draw_circle(p + Vector2(0.45, -0.28) * s, 0.25 * s, col)
		"block":
			draw_rect(Rect2(p + Vector2(-0.8, -0.4) * s, Vector2(0.7, 1.2) * s), col)
			draw_rect(Rect2(p + Vector2(0.1, -0.8) * s, Vector2(0.7, 1.6) * s), col)
		"anchor":
			draw_line(p + Vector2(0, -0.8) * s, p + Vector2(0, 0.7) * s, col, 2.0)
			draw_line(p + Vector2(-0.4, -0.4) * s, p + Vector2(0.4, -0.4) * s, col, 2.0)
			draw_arc(p + Vector2(0, 0.15) * s, 0.6 * s, 0.2, PI - 0.2, 12, col, 2.0)
			draw_circle(p + Vector2(0, -0.85) * s, 0.16 * s, col)
		"tank":
			draw_rect(Rect2(p + Vector2(-0.8, -0.3) * s, Vector2(0.9, 1.1) * s), col)
			draw_rect(Rect2(p + Vector2(0.25, -0.95) * s, Vector2(0.3, 1.75) * s), col)
			draw_circle(p + Vector2(0.4, -1.1) * s, 0.16 * s, Color(col.r, col.g, col.b, 0.6))
		"gate":
			draw_arc(p + Vector2(0, -0.1) * s, 0.65 * s, PI, TAU, 12, col, 2.0)
			draw_line(p + Vector2(-0.65, -0.1) * s, p + Vector2(-0.65, 0.8) * s, col, 2.0)
			draw_line(p + Vector2(0.65, -0.1) * s, p + Vector2(0.65, 0.8) * s, col, 2.0)
			for j in 3:
				draw_line(p + Vector2(-0.33 + j * 0.33, -0.6) * s, p + Vector2(-0.33 + j * 0.33, 0.8) * s, col, 1.0)
		"wheel":
			draw_arc(p, 0.8 * s, 0.0, TAU, 20, col, 1.6)
			for j in 6:
				var a2: float = j * TAU / 6.0 + _t * 0.4
				draw_line(p, p + Vector2(cos(a2), sin(a2)) * 0.8 * s, col, 1.0)
		"drop":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -0.9) * s, p + Vector2(0.55, 0.15) * s, p + Vector2(0, 0.75) * s, p + Vector2(-0.55, 0.15) * s]), col)
		"trees":
			for j in 3:
				var q: Vector2 = p + Vector2(-0.55 + j * 0.55, 0.1 - (j % 2) * 0.3) * s
				draw_colored_polygon(PackedVector2Array([q + Vector2(0, -0.6) * s, q + Vector2(0.35, 0.35) * s, q + Vector2(-0.35, 0.35) * s]), col)
		_:
			draw_circle(p, s * 0.5, col)


## Bloque completo: mapa + columna con la ficha táctica del punto elegido.
static func panel(map_size: Vector2) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var m := GothamMap.new()
	m.custom_minimum_size = map_size
	h.add_child(m)
	var card := PanelContainer.new()
	var st: StyleBoxFlat = UIKit.panel_style(Color(0.56, 0.7, 0.77, 0.25), 0.9)
	st.set_content_margin_all(18.0)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(300, 0)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var here_l: Label = UIKit.label("UBICACIÓN ACTUAL", 12, Color(0.55, 0.75, 1.0), UIKit.mono_font())
	v.add_child(here_l)
	var here_n: Label = UIKit.label("", 18, Color(0.92, 0.96, 1.0), UIKit.bold_font())
	here_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(here_n)
	var sep := ColorRect.new()
	sep.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.35)
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)
	var nm: Label = UIKit.label("", 20, GOLD, UIKit.title_font())
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nm)
	var area: Label = UIKit.label("", 13, STEEL, UIKit.mono_font())
	area.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(area)
	var info: Label = UIKit.label("", 16, Color(0.8, 0.83, 0.86))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(264, 0)
	v.add_child(info)
	var tip: Label = UIKit.label("Ratón o ← → · ficha del distrito", 12, Color(0.5, 0.55, 0.6), UIKit.mono_font())
	v.add_child(tip)
	var show := func(i: int) -> void:
		nm.text = String(POIS[i][1])
		area.text = String(POIS[i][2]).to_upper()
		info.text = String(POIS[i][5])
	m.poi_focused.connect(show)
	here_n.text = m.here_label if m.here >= 0 else "FUERA DE GOTHAM · " + m.here_label
	m.focus_poi(m.here if m.here >= 0 else 0)
	h.set_meta("map", m)
	return h
