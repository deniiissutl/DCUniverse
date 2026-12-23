extends CanvasLayer
## HUD del Anillo: salud, voluntad, construcción activa (selector de 6, se
## puede tocar en móvil), objetivo, avisos de amenaza fuera de pantalla,
## comunicaciones de Kilowog, combo, anillos del circuito y barra del jefe.
## Interfaz visual y con el mínimo texto.

var level: Node
var boss: Node2D = null
var objective: String = ""
## Texto del punto de interés cercano («Investigar los restos»…).
var prompt: String = ""
## Nombre del jefe en la barra (si no es el Coloso).
var boss_name: String = ""
var _root: Control
var _lines: Array = []          # cola de [quién, texto, duración]
var _line_t: float = 0.0
var _cur: Array = []
var _hint: String = ""
var _a_hud: float = 1.0         # 0 = apartado por una cartela
var _hint_t: float = 0.0
var _adapt_t: float = 0.0
var _t: float = 0.0
var _font: Font
var _mono: Font
## Icono PNG de la barra de voluntad (el Anillo de poder); si falta, aro dibujado.
var _ring_icon: Texture2D
var _shown_will: float = 100.0
var _shown_hp: float = 100.0
## Retratos (LanternPortrait, como CinePortrait en Batman): uno para el cuadro
## de las cinemáticas y otro para la radio. Los coloca _place_portraits.
var _cine_p: LanternPortrait
var _comm_p: LanternPortrait

const CINE_HALF := 76.0   # retrato de 152 px en las cinemáticas
const CINE_AIRE := 22.0   # margen del retrato con el cuadro (el marco sobresale unos 9 px)
const CINE_BAJO := 24.0   # del cuadro al borde inferior de la pantalla
const COMM_HALF := 34.0   # retrato de 68 px en la radio

const G := Color(0.35, 1.0, 0.55)
const G_DIM := Color(0.02, 0.14, 0.07, 0.8)
## Selector de construcciones: fila compacta centrada abajo, separada del
## diálogo (abajo a la izquierda) y de los botones táctiles (abajo a la derecha).
const SLOT := 64.0
const SLOT_GAP := 8.0
const SLOT_BOTTOM := 30.0
## Cabecera sin retrato: las barras arrancan junto al margen izquierdo y sus
## iconos (+ salud, anillo voluntad) quedan a la izquierda de cada barra.
const BAR_X := 78.0
const RING_ICON := "res://assets/ui/hud/icono_anillo.png"
## Iconos PNG del selector (los genera el usuario fuera; ver
## docs/gemini_assets_cap4.md). Si falta uno, se dibuja el icono vectorial.
const ICON_DIR := "res://assets/ui/constructos/"
const ICON_SLOTS := ["puno", "espada", "escudo", "canon", "plataforma", "propulsor"]
static var _icon_cache: Dictionary = {}
var _sb_panel: StyleBoxFlat
var _sb_sel: StyleBoxFlat


func _ready() -> void:
	layer = 10
	# después del nivel y de la cinemática: el retrato y el cuadro se dibujan con el mismo
	# estado (antes, uno de los dos iba un fotograma por detrás)
	process_priority = 10
	_font = load("res://fonts/Inter-Bold.otf")
	_mono = load("res://fonts/JetBrainsMono.ttf")
	if ResourceLoader.exists(RING_ICON):
		_ring_icon = load(RING_ICON)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# iconos y retratos se dibujan muy reducidos: con mipmaps no salen dentados
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_root.draw.connect(_draw_hud)
	add_child(_root)
	_cine_p = _make_portrait("CinePortrait", CINE_HALF)
	_comm_p = _make_portrait("CommsPortrait", COMM_HALF)


func _make_portrait(n: String, half: float) -> LanternPortrait:
	var p := LanternPortrait.new()
	p.name = n
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(half, half) * 2.0 + Vector2(10, 10)
	p.visible = false
	_root.add_child(p)
	return p


## Línea de radio: `expr` es la expresión del retrato (ver Reparto.EXPRESSIONS).
func say(who: String, text: String, dur: float, expr: String = "neutral") -> void:
	_lines.append([who, text, dur, expr])


## Ni frase en pantalla ni en cola: momento de soltar un comentario prescindible.
func radio_libre() -> bool:
	return _cur.is_empty() and _lines.is_empty()


func hint(key: String) -> void:
	_hint = key
	_hint_t = 7.0


## Fase nueva: la pista de la anterior ya no enseña nada (en cinemáticas no caduca, y
## reaparecía en la escena siguiente: la del vuelo, con Hal a pie).
func quita_pista() -> void:
	_hint_t = 0.0


## Hay una cartela a la vista (título del capítulo, año, cierre). Las cartelas se apuntan al
## grupo «rotulo»; mientras dure una, se apartan objetivo, barras, ayudas y selector.
func rotulo_activo() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(&"rotulo") != null


## Vacía las comunicaciones pendientes (y la pista, si `hint`): al reintentar
## una sección o al empezar una cinemática no se arrastran mensajes viejos.
func clear_comms(hint_too: bool = true) -> void:
	_lines.clear()
	_cur = []
	_line_t = 0.0
	if hint_too:
		_hint_t = 0.0


## Cómo cambiar de construcción según el dispositivo en uso.
func switch_text() -> String:
	if Game.touch_visible() and not Controls.using_gamepad:
		return "Toca un icono o el botón de anillo para cambiar"
	if Controls.using_gamepad:
		return "Cruceta ← →: cambiar construcción"
	return "%s, rueda o 1-6: cambiar construcción" % Controls.label_for("construct_next")


func flash_adapt(_c: int) -> void:
	_adapt_t = 2.0


func _process(delta: float) -> void:
	_t += delta
	_adapt_t = maxf(0.0, _adapt_t - delta)
	var hal: Hal = level.hal
	_shown_hp = lerpf(_shown_hp, hal.hp, clampf(delta * 6.0, 0, 1))
	_shown_will = lerpf(_shown_will, hal.will, clampf(delta * 10.0, 0, 1))
	_root.queue_redraw()
	var rotulo: bool = rotulo_activo()
	_a_hud = move_toward(_a_hud, 0.0 if rotulo else 1.0, delta * 5.0)
	_root.modulate.a = 1.0 if level.cine.active else _a_hud
	# en cinemáticas y con una cartela no se dibujan ni la radio ni las pistas: quedan en espera
	if not level.cine.active and not rotulo:
		_hint_t = maxf(0.0, _hint_t - delta)
		if _line_t > 0.0:
			_line_t -= delta
		elif not _lines.is_empty():
			_cur = _lines.pop_front()
			_line_t = float(_cur[2])
		else:
			_cur = []
	_place_portraits()


## Clave del reparto para `who`: Hal sin traje usa el retrato de piloto.
func cast_key(who: String) -> String:
	if who == "HAL" and level != null and level.hal != null and not level.hal.suited:
		return "HAL_PILOTO"
	return who


## Coloca, muestra y anima los dos retratos según lo que dibuja el HUD.
func _place_portraits() -> void:
	var vp: Vector2 = _root.get_viewport_rect().size
	var cine: Cinematic = level.cine
	var show_cine: bool = not level.finished and cine.active and cine.cur_text != ""
	var show_comm: bool = not level.finished and not cine.active and not _cur.is_empty()
	_cine_p.visible = show_cine
	_comm_p.visible = show_comm
	if show_cine:
		var box: Rect2 = _dialog_box(vp, cine.cur_text)
		var key: String = cast_key(cine.cur_who)
		if key != _cine_p.get_meta("who", ""):
			_cine_p.set_meta("who", key)
			_cine_p.setup(key, cine.cur_expr)
		_cine_p.expression = cine.cur_expr
		_cine_p.talking = cine.cur_shown < 1.0
		_center(_cine_p, box.position + Vector2(CINE_AIRE + CINE_HALF, box.size.y * 0.5), CINE_HALF)
	else:
		_cine_p.set_meta("who", "")
	if show_comm:
		var box2: Rect2 = _comms_box(vp)
		var key2: String = cast_key(String(_cur[0]))
		var c: Dictionary = Reparto.cast(key2)
		if key2 != _comm_p.get_meta("who", ""):
			_comm_p.set_meta("who", key2)
			# la radio del HUD suena por radio salvo la voz de Hal y la del anillo
			_comm_p.setup(key2, String(_cur[3]), bool(c.get("radio", false)) or not bool(c.get("self", false)))
		_comm_p.expression = String(_cur[3])
		# habla mientras dura la frase (unos 15 caracteres por segundo)
		var elapsed: float = float(_cur[2]) - _line_t
		_comm_p.talking = elapsed < String(_cur[1]).length() / 15.0
		_comm_p.modulate.a = _comms_alpha()
		_center(_comm_p, box2.position + Vector2(54.0, box2.size.y * 0.5), COMM_HALF)
	else:
		_comm_p.set_meta("who", "")


func _center(p: LanternPortrait, c: Vector2, half: float) -> void:
	var side: float = half * 2.0 + 10.0
	p.size = Vector2(side, side)
	p.position = c - Vector2(side, side) * 0.5


func _input(event: InputEvent) -> void:
	# tocar un icono del selector cambia de construcción
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var p: Vector2 = (event as InputEventScreenTouch).position
		p = _root.get_global_transform_with_canvas().affine_inverse() * p
		if not _selector_visible():
			return
		var un: Array = level.hal.unlocked
		for k in un.size():
			if _slot_rect(k, un.size()).grow(SLOT_GAP * 0.5 + 2.0).has_point(p):
				level.hal.set_construct(int(un[k]))
				get_viewport().set_input_as_handled()
				return


## Casilla k de n del selector (solo se muestran las construcciones desbloqueadas).
func _slot_rect(k: int, n: int = 6) -> Rect2:
	var vp: Vector2 = _root.get_viewport_rect().size
	var total: float = n * SLOT + (n - 1) * SLOT_GAP
	var x0: float = vp.x * 0.5 - total * 0.5
	return Rect2(x0 + k * (SLOT + SLOT_GAP), vp.y - SLOT - SLOT_BOTTOM, SLOT, SLOT)


## ¿Se ve el selector de construcciones? (con anillo y fuera del vuelo guiado)
func _selector_visible() -> bool:
	return level != null and level.hal != null and level.hal.has_ring and not level.hal.guided and not level.cine.active and not rotulo_activo()


func _draw_hud() -> void:
	if level == null or level.finished:
		return
	var hal: Hal = level.hal
	var vp: Vector2 = _root.get_viewport_rect().size
	var r := _root
	var cine: Cinematic = level.cine
	if cine.bars > 0.0:
		var bh: float = 110.0 * cine.bars
		r.draw_rect(Rect2(0, 0, vp.x, bh), Color(0, 0, 0, 0.92))
		r.draw_rect(Rect2(0, vp.y - bh, vp.x, bh), Color(0, 0, 0, 0.92))
	if cine.active:
		if cine.cur_text != "":
			_dialog(vp, cine)
		return
	if not hal.has_ring:
		_draw_civil(vp)
		return
	# ---- salud y voluntad (arriba a la izquierda)
	var ox := Vector2(36, 30)
	var bx: float = BAR_X
	_bar(Vector2(bx, ox.y + 16), 380.0, 20.0, _shown_hp / hal.max_hp, Color(0.95, 0.97, 0.95) if hal.hp > 30.0 else Color(1.0, 0.35, 0.3), "+")
	_bar(Vector2(bx, ox.y + 50), 340.0, 16.0, _shown_will / hal.max_will, G, "o")
	if hal.flight_disabled:
		r.draw_string(_mono, Vector2(bx, ox.y + 96), "VUELO INHIBIDO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.3, 0.6 + 0.4 * sin(_t * 6.0)))
	# ---- objetivo (arriba centro)
	if objective != "" and (boss == null or not is_instance_valid(boss)):
		var w: float = _font.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, w + 48, 44), Color(0.0, 0.06, 0.03, 0.55))
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, 4, 44), G)
		r.draw_string(_font, Vector2(vp.x * 0.5 - w * 0.5, 57), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.9, 1.0, 0.93))
	# ---- jefe
	if boss != null and is_instance_valid(boss) and not boss.dead and boss.state != "intro":
		if boss is Coloso:
			_boss_bar(vp)
		else:
			_simple_boss_bar(vp)
	# ---- circuito: anillos
	if hal.guided:
		# total del tramo fijado al empezar (no crece a medida que aparecen)
		var seg: int = level.guided_rings_total
		var txt: String = "%d / %d" % [level.rings_taken - level.guided_rings_base, seg] if seg > 0 else "%d / %d" % [level.rings_taken, level.rings_total]
		r.draw_arc(Vector2(vp.x - 230, 64), 22.0, 0, TAU, 24, G, 6.0, true)
		r.draw_string(_font, Vector2(vp.x - 196, 76), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.9, 1.0, 0.93))
	# ---- combo
	if level.combo >= 3:
		var cs: String = "x%d" % level.combo
		var k: float = clampf(level.combo_t / 1.6, 0.0, 1.0)
		r.draw_string(_font, Vector2(vp.x - 250, 200), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(0.75, 1.0, 0.8, 0.4 + 0.6 * k))
		r.draw_rect(Rect2(vp.x - 250, 214, 160 * k, 5), G)
	# ---- selector de construcciones
	if not hal.guided:
		_draw_selector(hal)
	if prompt != "":
		_draw_prompt(vp)
	# ---- amenazas fuera de pantalla
	_threats(vp)
	# ---- comunicaciones
	if not _cur.is_empty():
		_comms(vp)
	# ---- pista de controles
	if _hint_t > 0.0:
		_draw_hint(vp)


## Selector compacto: una sola cápsula de fondo; la construcción activa con
## fondo y subrayado de acento, las demás atenuadas y sin bordes ni números.
func _draw_selector(hal: Hal) -> void:
	var r := _root
	var un: Array = hal.unlocked
	if un.is_empty():
		return
	var first: Rect2 = _slot_rect(0, un.size())
	var panel := Rect2(first.position, Vector2(_slot_rect(un.size() - 1, un.size()).end.x - first.position.x, SLOT)).grow(8.0)
	if _sb_panel == null:
		_sb_panel = StyleBoxFlat.new()
		_sb_panel.bg_color = Color(0.0, 0.05, 0.03, 0.78)
		_sb_panel.set_corner_radius_all(int(panel.size.y * 0.5))
		_sb_panel.anti_aliasing = true
		_sb_sel = StyleBoxFlat.new()
		_sb_sel.bg_color = Color(0.12, 0.6, 0.32, 0.5)
		_sb_sel.set_corner_radius_all(14)
		_sb_sel.anti_aliasing = true
	r.draw_style_box(_sb_panel, panel)
	for k in un.size():
		var i: int = int(un[k])
		var rc: Rect2 = _slot_rect(k, un.size())
		var on: bool = i == hal.construct
		if on:
			r.draw_style_box(_sb_sel, rc)
			r.draw_rect(Rect2(rc.position.x + 14.0, rc.end.y - 4.0, rc.size.x - 28.0, 3.0), G)
		draw_construct_icon(r, i, rc.get_center(), 20.0 if on else 17.5, Color(0.92, 1.0, 0.94, 1.0 if on else 0.7))
		if is_instance_valid(boss) and boss is Coloso and (boss as Coloso).adapted == i:
			r.draw_line(rc.position + Vector2(12, 12), rc.end - Vector2(12, 12), Color(0.8, 0.5, 1.0), 4.0, true)
	# nombre de la activa, pequeño y encima de su casilla
	var on_k: int = maxi(0, un.find(hal.construct))
	var orc: Rect2 = _slot_rect(on_k, un.size())
	var cname: String = Hal.CONSTRUCTS[hal.construct]
	var nw: float = _mono.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	r.draw_string(_mono, Vector2(orc.get_center().x - nw * 0.5, panel.position.y - 8.0), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 1.0, 0.9, 0.8))


func _bar(p: Vector2, w: float, h: float, k: float, col: Color, icon: String) -> void:
	var r := _root
	k = clampf(k, 0.0, 1.0)
	var skew: float = h * 0.6
	var bg := PackedVector2Array([p, p + Vector2(w, 0), p + Vector2(w - skew, h), p + Vector2(-skew, h)])
	r.draw_colored_polygon(bg, Color(0.0, 0.05, 0.02, 0.7))
	var fw: float = w * k
	if fw > 2.0:
		var fg := PackedVector2Array([p, p + Vector2(fw, 0), p + Vector2(fw - skew, h), p + Vector2(-skew, h)])
		r.draw_colored_polygon(fg, col)
		r.draw_line(p + Vector2(2, 2), p + Vector2(fw - 2, 2), Color(1, 1, 1, 0.35), 2.0)
	r.draw_polyline(bg + PackedVector2Array([bg[0]]), Color(col, 0.5), 1.5, true)
	var ic: Vector2 = p + Vector2(-26 - skew, h * 0.5)
	if icon == "+":
		r.draw_rect(Rect2(ic - Vector2(9, 3), Vector2(18, 6)), col)
		r.draw_rect(Rect2(ic - Vector2(3, 9), Vector2(6, 18)), col)
	elif _ring_icon != null:
		r.draw_texture_rect(_ring_icon, Rect2(ic - Vector2(15, 15), Vector2(30, 30)), false)
	else:
		r.draw_arc(ic, 8.0, 0, TAU, 20, col, 3.5, true)


func _boss_bar(vp: Vector2) -> void:
	var r := _root
	var w: float = minf(980.0, vp.x * 0.55)
	var x: float = vp.x * 0.5 - w * 0.5
	var y: float = 46.0
	var title: String = "COLOSO DE ENTRENAMIENTO"
	var tw: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	r.draw_string(_font, Vector2(vp.x * 0.5 - tw * 0.5, y - 10), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.9, 1.0))
	r.draw_rect(Rect2(x, y, w, 16), Color(0, 0, 0, 0.6))
	var k: float = clampf(boss.hull.hp / boss.hull.max_hp, 0.0, 1.0)
	var shielded: bool = boss.components_down() < 2
	r.draw_rect(Rect2(x, y, w * k, 16), Color(0.75, 0.45, 1.0) if not shielded else Color(0.55, 0.5, 0.65))
	r.draw_rect(Rect2(x, y, w, 16), Color(0.85, 0.7, 1.0, 0.6), false, 1.5)
	# componentes: reactor (naranja) y núcleo (violeta)
	var comps := [[boss.reactor, Color(1.0, 0.55, 0.2)], [boss.core, Color(0.7, 0.4, 1.0)]]
	for i in 2:
		var prt: Coloso.Part = comps[i][0]
		var col: Color = comps[i][1]
		var c := Vector2(x + w * 0.5 + (i * 2 - 1) * 70.0, y + 46.0)
		var kk: float = clampf(prt.hp / prt.max_hp, 0.0, 1.0)
		r.draw_circle(c, 18.0, Color(0, 0, 0, 0.6))
		if kk > 0.0:
			r.draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * kk, 32, col, 6.0, true)
			r.draw_circle(c, 8.0, col)
		else:
			r.draw_line(c - Vector2(10, 10), c + Vector2(10, 10), Color(col, 0.5), 4.0)
			r.draw_line(c + Vector2(-10, 10), c + Vector2(10, -10), Color(col, 0.5), 4.0)
	if boss.adapted >= 0:
		var ac := Vector2(x + w + 50.0, y + 8.0)
		var pulse: float = 0.6 + 0.4 * sin(_t * 8.0)
		r.draw_circle(ac, 34.0, Color(0.35, 0.15, 0.55, 0.8))
		draw_construct_icon(r, boss.adapted, ac, 20.0, Color(1, 1, 1, pulse))
		r.draw_line(ac - Vector2(24, 24), ac + Vector2(24, 24), Color(0.9, 0.6, 1.0), 5.0)
		var tk: float = clampf(boss.adapt_t / 12.0, 0.0, 1.0)
		r.draw_arc(ac, 38.0, -PI * 0.5, -PI * 0.5 + TAU * tk, 32, Color(0.9, 0.7, 1.0), 4.0, true)


func _threats(vp: Vector2) -> void:
	var cam_c: Vector2 = level.cam.get_screen_center_position()
	var half: Vector2 = vp * 0.5
	for e in level.enemies:
		if not is_instance_valid(e):
			continue
		var a: Actor = e
		var sp: Vector2 = Vector2(a.wx, Actor.screen_y(a.wz, a.alt + 100.0)) - cam_c + half
		if sp.x > 0.0 and sp.x < vp.x and sp.y > 0.0 and sp.y < vp.y:
			continue
		var c := Vector2(clampf(sp.x, 40.0, vp.x - 40.0), clampf(sp.y, 130.0, vp.y - 160.0))
		var d: Vector2 = (sp - c).normalized()
		var n: Vector2 = d.orthogonal()
		var col := Color(1.0, 0.4, 0.3, 0.85) if (e.state == "windup") else Color(1.0, 0.8, 0.3, 0.7)
		r_tri(c + d * 16.0, c - d * 10.0 + n * 14.0, c - d * 10.0 - n * 14.0, col)


func r_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_root.draw_colored_polygon(PackedVector2Array([a, b, c]), col)


func _comms_alpha() -> float:
	return clampf(_line_t * 4.0, 0.0, 1.0) * clampf((float(_cur[2]) - _line_t) * 6.0, 0.0, 1.0)


## Caja de la radio (la usan el dibujo y el retrato): abajo a la izquierda.
## No pisa el selector (si no cabe al lado, sube por encima) ni el stick
## táctil (con el mando táctil a la vista se coloca encima de él).
func _comms_box(vp: Vector2) -> Rect2:
	var sel: bool = _selector_visible()
	var sel_x0: float = _slot_rect(0, level.hal.unlocked.size()).position.x - 8.0 if sel else vp.x
	var w: float = minf(680.0, vp.x * 0.42)
	if sel:
		w = minf(w, maxf(sel_x0 - 36.0 - 24.0, 440.0))
	var lines: PackedStringArray = _wrap(String(_cur[1]), w - 130.0, 24)
	var h: float = 54.0 + lines.size() * 30.0
	var bottom: float = vp.y - SLOT_BOTTOM
	if Game.touch_visible():
		bottom = maxf(vp.y - 470.0, h + 130.0)   # el mando táctil está a la vista: encima del stick y su rótulo
	elif sel and 36.0 + w > sel_x0 - 16.0:
		bottom = vp.y - SLOT - SLOT_BOTTOM - 40.0   # encima del nombre del selector
	return Rect2(Vector2(36, bottom - h), Vector2(w, h))


func _comms(vp: Vector2) -> void:
	var r := _root
	var box: Rect2 = _comms_box(vp)
	var p: Vector2 = box.position
	var w: float = box.size.x
	var h: float = box.size.y
	var a: float = _comms_alpha()
	var c: Dictionary = Reparto.cast(cast_key(String(_cur[0])))
	var col: Color = c.get("color", G)
	var lines: PackedStringArray = _wrap(String(_cur[1]), w - 130.0, 24)
	r.draw_rect(Rect2(p, Vector2(w, h)), Color(0.0, 0.06, 0.03, 0.72 * a))
	r.draw_rect(Rect2(p, Vector2(5, h)), Color(col, a))
	# el retrato (LanternPortrait) se dibuja encima, centrado en p + (54, h / 2)
	r.draw_string(_mono, p + Vector2(104, 34), String(c["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(col, a))
	for i in lines.size():
		r.draw_string(_font, p + Vector2(104, 66 + i * 30), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.94, 1.0, 0.95, a))


## Cuadro de diálogo de las cinemáticas: retrato grande, nombre y texto que
## se escribe poco a poco.
func _dialog_box(vp: Vector2, text: String) -> Rect2:
	var w: float = minf(1320.0, vp.x - 120.0)
	var lines: PackedStringArray = _wrap(text, w - 260.0, 30)
	var h: float = maxf((CINE_HALF + CINE_AIRE) * 2.0, 104.0 + lines.size() * 38.0)
	return Rect2(vp.x * 0.5 - w * 0.5, vp.y - h - CINE_BAJO, w, h)


func _dialog(vp: Vector2, cine: Cinematic) -> void:
	var r := _root
	var box: Rect2 = _dialog_box(vp, cine.cur_text)
	var x: float = box.position.x
	var y: float = box.position.y
	var w: float = box.size.x
	var h: float = box.size.y
	var tx: float = x + CINE_AIRE * 2.0 + CINE_HALF * 2.0 + 10.0
	var lines: PackedStringArray = _wrap(cine.cur_text, w - 260.0, 30)
	var c: Dictionary = Reparto.cast(cast_key(cine.cur_who))
	var col: Color = c.get("color", G)
	# la franja de cine sube en degradado hasta el cuadro: así no se ve partido entre escena y franja
	var velo := Color(0.0, 0.0, 0.0, 0.92 * cine.bars)
	var nada := Color(0.0, 0.0, 0.0, 0.0)
	var ya: float = y - 70.0
	var yb: float = vp.y - 110.0 * cine.bars
	if yb > ya:
		r.draw_polygon(PackedVector2Array([Vector2(0, ya), Vector2(vp.x, ya), Vector2(vp.x, yb), Vector2(0, yb)]), PackedColorArray([nada, nada, velo, velo]))
	r.draw_rect(Rect2(x, y, w, h), Color(0.0, 0.05, 0.03, 0.88))
	r.draw_rect(Rect2(x, y, w, 3), Color(col, 0.8))
	# el retrato (LanternPortrait) se dibuja encima (`_place_portraits`)
	var nm: String = String(c["name"]).to_upper()
	r.draw_string(_mono, Vector2(tx, y + 50), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
	var role: String = String(c.get("role", ""))
	if role != "":
		var nw: float = _mono.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		r.draw_string(_mono, Vector2(tx + 20 + nw, y + 49), role, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.95, 0.8, 0.55))
	var total: int = int(cine.cur_text.length() * cine.cur_shown)
	var used: int = 0
	for i in lines.size():
		var ln: String = lines[i]
		var take: int = clampi(total - used, 0, ln.length())
		used += ln.length() + 1
		r.draw_string(_font, Vector2(tx, y + 96 + i * 38), ln.substr(0, take), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.95, 1.0, 0.96))
	var touch: bool = Game.touch_visible() and not Controls.using_gamepad
	var hint: String = ("Toca: continuar  ·  ESQUIVA: saltar escena" if touch else "%s / %s: continuar  ·  mantén %s: saltar escena" % [Controls.label_for("ascend"), Controls.label_for("attack_light"), Controls.label_for("pause")])
	var hw: float = _mono.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	r.draw_string(_mono, Vector2(x + w - hw - 20, y + h - 20), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.95, 0.8, 0.55 + 0.25 * sin(_t * 3.0)))
	if cine.skip_progress > 0.0:
		r.draw_rect(Rect2(x + w - hw - 20, y + h - 12, hw * cine.skip_progress, 3), G)


## HUD de Hal sin anillo (piloto): solo objetivo, salud y diálogos.
func _draw_civil(vp: Vector2) -> void:
	var r := _root
	var hal: Hal = level.hal
	_bar(Vector2(BAR_X, 46), 300.0, 18.0, _shown_hp / hal.max_hp, Color(0.95, 0.95, 0.92) if hal.hp > 30.0 else Color(1.0, 0.35, 0.3), "+")
	if objective != "":
		var w: float = _font.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, w + 48, 44), Color(0.03, 0.03, 0.02, 0.55))
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, 4, 44), Color(1.0, 0.8, 0.5))
		r.draw_string(_font, Vector2(vp.x * 0.5 - w * 0.5, 57), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.97, 0.92))
	if prompt != "":
		_draw_prompt(vp)
	if not _cur.is_empty():
		_comms(vp)
	if _hint_t > 0.0:
		_draw_hint(vp)


## El interlocutor flota a la altura del cartel: este baja por debajo de los pies.
var prompt_bajo: bool = false


## Aviso de interacción: icono del botón + acción.
func _draw_prompt(vp: Vector2) -> void:
	var r := _root
	var key: String = Controls.label_for("interact")
	var w: float = _font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var c := Vector2(vp.x * 0.5, vp.y * (0.78 if prompt_bajo else 0.62))
	var kw: float = maxf(44.0, _mono.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 20.0)
	var tw: float = kw + 16.0 + w
	var x: float = c.x - tw * 0.5
	var pulse: float = 0.75 + 0.25 * sin(_t * 5.0)
	r.draw_rect(Rect2(x - 16, c.y - 30, tw + 32, 56), Color(0.0, 0.05, 0.03, 0.7))
	r.draw_rect(Rect2(x, c.y - 21, kw, 38), Color(G, pulse), false, 2.5)
	r.draw_string(_mono, Vector2(x + kw * 0.5 - _mono.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5, c.y + 6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, G)
	r.draw_string(_font, Vector2(x + kw + 16, c.y + 8), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.95, 1.0, 0.96))


## Barra de jefe genérica (enemigos jefe que no son el Coloso).
func _simple_boss_bar(vp: Vector2) -> void:
	var r := _root
	var w: float = minf(900.0, vp.x * 0.5)
	var x: float = vp.x * 0.5 - w * 0.5
	var y: float = 46.0
	var tw: float = _font.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	r.draw_string(_font, Vector2(vp.x * 0.5 - tw * 0.5, y - 10), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.92, 0.8))
	r.draw_rect(Rect2(x, y, w, 16), Color(0, 0, 0, 0.6))
	var k: float = clampf(float(boss.get("hp")) / maxf(1.0, float(boss.get("max_hp"))), 0.0, 1.0)
	r.draw_rect(Rect2(x, y, w * k, 16), Color(0.95, 0.7, 0.3))
	r.draw_rect(Rect2(x, y, w, 16), Color(1.0, 0.85, 0.6, 0.6), false, 1.5)


func _wrap(text: String, w: float, size: int) -> PackedStringArray:
	var out := PackedStringArray()
	var cur: String = ""
	for word in text.split(" "):
		var t: String = word if cur == "" else cur + " " + word
		if _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


## Golpe fuerte (Capítulo 5 en adelante): con ratón manda el clic derecho y la tecla queda de reserva.
func _boton_fuerte() -> String:
	var boton: String = Controls.label_for("attack_heavy")
	if not Controls.using_gamepad and not Game.touch_visible():
		boton = "CLIC DERECHO (o %s)" % boton
	return boton


func gancho_text() -> String:
	return "PLATAFORMA + %s: gancho" % _boton_fuerte()


## La baliza no pide elegir PLATAFORMA (ver Hal._gancho_solo).
func baliza_text() -> String:
	return "%s: gancho a la baliza" % _boton_fuerte()


## Pistas que solo valen en vuelo guiado, y las que solo valen fuera de él.
const PISTAS_GUIADO := ["guided", "speed"]
const PISTAS_LIBRE := ["move", "walk", "fly", "crucero", "vigilancia", "bridge", "platform"]


func pista_vale() -> bool:
	if level.hal.guided:
		return _hint not in PISTAS_LIBRE
	return _hint not in PISTAS_GUIADO


func _draw_hint(vp: Vector2) -> void:
	if not pista_vale():
		return
	var touch: bool = Game.touch_visible() and not Controls.using_gamepad
	var K := func(a: String) -> String: return Controls.label_for(a)
	var stick: String = "Stick" if (touch or Controls.using_gamepad) else "WASD"
	var alt_keys: String = "Stick" if (touch or Controls.using_gamepad) else "W/S o %s/%s" % [K.call("ascend"), K.call("descend")]
	var txt: String = ""
	match _hint:
		"move":
			txt = "%s: moverte · %s: volar · %s: golpe · %s: fuerte · %s: esquiva · %s: construcción" % [stick, K.call("ascend"), K.call("attack_light"), K.call("attack_heavy"), K.call("dodge"), K.call("construct_next")]
		"switch":
			txt = switch_text()
		"heavy":
			txt = "PUÑO + %s = MARTILLO" % K.call("attack_heavy")
		"platform":
			txt = "PLATAFORMA + %s: crea un apoyo · o CAÑÓN contra el generador" % K.call("attack_light")
		"bridge":
			txt = "PLATAFORMA + %s sobre el hueco: puente de luz" % K.call("attack_light")
		"hook":
			txt = "PLATAFORMA + %s: gancho · engancha y trae a la orilla" % K.call("attack_heavy")
		"gancho":
			txt = gancho_text()
		"baliza":
			txt = baliza_text()
		"vigilancia":
			txt = "Evita la luz · %s: gancho, apaga cámaras y drones · soldados: por la espalda" % _boton_fuerte()
		"impulso":
			txt = "Columna verde: entra y te lanza al otro lado"
		"guided":
			txt = "%s: altura · %s: disparar · %s: ráfaga · %s: tonel" % [alt_keys, K.call("attack_light"), K.call("attack_heavy"), K.call("dodge")]
		"jet":
			txt = "%s: altura · %s: tonel" % [alt_keys, K.call("dodge")]
		"walk":
			txt = "%s: caminar · %s: rodar · %s: investigar" % [stick, K.call("dodge"), K.call("interact")]
		"fist":
			txt = "%s: puño de luz · %s: martillo" % [K.call("attack_light"), K.call("attack_heavy")]
		"shield":
			txt = "Mantén %s: escudo · bloquea y devuelve · suelta para contraatacar" % K.call("shield")
		"fly":
			txt = "%s: subir · %s: bajar" % [K.call("ascend"), K.call("descend")]
		"jetpack":
			txt = "PROPULSOR: %s acelerón · %s embestida" % [K.call("attack_light"), K.call("attack_heavy")]
		"cannon":
			txt = "CAÑÓN: %s disparo · %s ráfaga" % [K.call("attack_light"), K.call("attack_heavy")]
		"dodge":
			txt = "%s: esquiva" % K.call("dodge")
		"counter":
			txt = "Mantén %s y suelta tras bloquear: contraataque" % K.call("shield")
		"crucero":
			var rumbo: String = "Stick ← →" if (touch or Controls.using_gamepad) else "%s / %s" % [K.call("move_left"), K.call("move_right")]
			txt = "Mantén %s en el aire: vuelo de crucero" % rumbo
		"speed":
			var lr: String = "Stick ← →" if (touch or Controls.using_gamepad) else "%s / %s" % [K.call("move_left"), K.call("move_right")]
			txt = "%s: frenar / acelerar · %s: altura · %s: disparar" % [lr, alt_keys, K.call("attack_light")]
	if txt == "":
		return
	var a: float = clampf(_hint_t, 0.0, 1.0)
	var w: float = _mono.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	# arriba al centro, bajo el objetivo (o bajo la barra del Coloso): abajo
	# quedan el diálogo, el selector y los botones táctiles
	var y: float = 140.0   # bajo las barras de salud y voluntad (acaban en y≈96)
	if boss != null and is_instance_valid(boss) and boss is Coloso:
		y = 180.0
	_root.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 18, y - 28, w + 36, 40), Color(0.0, 0.05, 0.02, 0.6 * a))
	_root.draw_string(_mono, Vector2(vp.x * 0.5 - w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 1.0, 0.9, a))


## Iconos vectoriales de las 6 construcciones (también los usa el menú).
static func draw_construct_icon(ci: CanvasItem, i: int, c: Vector2, s: float, col: Color) -> void:
	var tex: Texture2D = construct_icon_texture(i)
	if tex != null:
		var side: float = s * 2.3
		ci.draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false, col)
		return
	match i:
		0:  # puño / martillo
			ci.draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.5), Vector2(s * 1.2, s)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.5, -s * 0.5), Vector2(s * 0.3, s * 0.75)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 1.0, -s * 0.2), Vector2(s * 0.35, s * 0.5)), col)
		1:  # espada
			ci.draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.85, -s * 0.85), col, s * 0.22, true)
			ci.draw_line(c + Vector2(-s * 0.75, s * 0.2), c + Vector2(-s * 0.2, s * 0.75), col, s * 0.18, true)
		2:  # escudo
			var pts := PackedVector2Array([c + Vector2(-s * 0.75, -s * 0.8), c + Vector2(s * 0.75, -s * 0.8), c + Vector2(s * 0.7, s * 0.1), c + Vector2(0, s * 0.9), c + Vector2(-s * 0.7, s * 0.1)])
			ci.draw_colored_polygon(pts, col)
		3:  # cañón
			ci.draw_rect(Rect2(c + Vector2(-s * 0.9, -s * 0.3), Vector2(s * 1.5, s * 0.6)), col)
			ci.draw_circle(c + Vector2(s * 0.75, 0), s * 0.35, col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.6, s * 0.3), Vector2(s * 0.3, s * 0.5)), col)
		4:  # plataforma / gancho
			ci.draw_rect(Rect2(c + Vector2(-s * 0.95, s * 0.25), Vector2(s * 1.9, s * 0.35)), col)
			ci.draw_line(c + Vector2(0, s * 0.2), c + Vector2(0, -s * 0.6), col, s * 0.16)
			ci.draw_arc(c + Vector2(s * 0.25, -s * 0.6), s * 0.25, PI, TAU, 10, col, s * 0.16)
		5:  # propulsor / vehículo
			var pj := PackedVector2Array([c + Vector2(s, 0), c + Vector2(-s * 0.2, -s * 0.35), c + Vector2(-s * 0.5, -s * 0.9), c + Vector2(-s * 0.7, -s * 0.9),
				c + Vector2(-s * 0.6, -s * 0.2), c + Vector2(-s * 0.95, -s * 0.2), c + Vector2(-s * 0.95, s * 0.2), c + Vector2(-s * 0.6, s * 0.2),
				c + Vector2(-s * 0.7, s * 0.9), c + Vector2(-s * 0.5, s * 0.9), c + Vector2(-s * 0.2, s * 0.35)])
			ci.draw_colored_polygon(pj, col)


## Icono PNG de la construcción `i` (assets/ui/constructos/icono_<ranura>.png)
## o null si aún no existe.
static func construct_icon_texture(i: int) -> Texture2D:
	if i < 0 or i >= ICON_SLOTS.size():
		return null
	if not _icon_cache.has(i):
		var path: String = ICON_DIR + "icono_%s.png" % ICON_SLOTS[i]
		_icon_cache[i] = load(path) if ResourceLoader.exists(path) else null
	return _icon_cache[i]
